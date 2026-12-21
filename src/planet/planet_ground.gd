class_name PlanetGround
extends RefCounted
## The spherical Mars's ground: its height in metres above the planet's radius in any direction, from NASA's MOLA
## elevation grid scaled to the planet and exaggerated by `relief`, plus a little noise for detail; its colour, from the
## Viking colour mosaic of Mars; and which of the five art-document biomes a place belongs to. Every planet system asks this one object (ADR-0002 decision 3).
##
## Inside a site added with `add_site` the ground is the site's own (its `Terrain` at the wrapped local point, raised by
## its frame's lift), faded into the real ground over a round blend past the site's core; its colours fade over the
## same blend but along a ragged edge (`site_edge_ragged`); toward the core's edge the site's colours take the tone of the real ground round it
## (`site_color_match`), so from above a site reads as part of the planet rather than a disc of another colour.
##
## Reads only its own data once sites are added, so worker threads may call `height`, `biome_at` and the site queries
## concurrently; add every site before any thread starts.
##
## Implements: design/gdd/walkable-planet.md (rule 2, Formulas: height), docs/architecture/adr-0002-spherical-world.md
## (decisions 3, 4, 9), story 052.

## Grid points each side of the centre, and ring points, sampled for a site's tone (`_tone_ratio`).
const _TONE_GRID := 8
const _TONE_RING := 36
## Darkest mean channel a tone ratio divides by, and the most a channel may be scaled up or down.
const _TONE_FLOOR := 0.02
const _TONE_LIMIT := 4.0

var _grid: PackedFloat32Array
var _width: int
var _height: int
var _scale: float
var _radius_m: float
var _detail := FastNoiseLite.new()
var _detail_amplitude := 0.0
var _fine_amplitude := 0.0
var _biome_default: StringName = &""
var _biome_regions: Array[Dictionary] = []
var _sites: Array[Dictionary] = []
var _colors := PackedByteArray()
var _color_width := 0
var _color_height := 0
var _tint := Color.WHITE
var _edge := FastNoiseLite.new()
var _edge_ragged := 0.0
var _match := 0.0
var _match_from := 1.0


## Ground over an elevation grid `grid` of `width` × `height` metres (row 0 the northernmost band, column 0 starting at
## 0°E, eastward). `cfg` is the tuning `planet` block: `radius`, `mars_radius_m` and `relief` scale the metres; the
## optional `detail_*` keys add noise; `biomes` (the parsed biomes file) sets the regions.
func _init(grid: PackedFloat32Array, width: int, height: int, cfg: Dictionary) -> void:
	_grid = grid
	_width = width
	_height = height
	_radius_m = float(cfg["radius"])
	_scale = _radius_m / float(cfg["mars_radius_m"]) * float(cfg["relief"])
	_detail_amplitude = float(cfg.get("detail_amplitude", 0.0))
	_fine_amplitude = float(cfg.get("detail_fine_amplitude", 0.0))
	_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_detail.frequency = float(cfg.get("detail_frequency", 0.02))
	_detail.fractal_octaves = int(cfg.get("detail_octaves", 4))
	_detail.seed = int(cfg.get("detail_seed", 0))
	_edge_ragged = float(cfg.get("site_edge_ragged", 0.0))
	_edge.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_edge.frequency = 1.0 / float(cfg.get("site_edge_noise_m", 1.0))
	_edge.seed = int(cfg.get("detail_seed", 0)) + 1
	_match = float(cfg.get("site_color_match", 0.0))
	_match_from = float(cfg.get("site_color_match_from", 1.0))
	var biomes: Dictionary = cfg.get("biomes", {})
	_biome_default = StringName(biomes.get("default", ""))
	for region: Dictionary in biomes.get("regions", []):
		_biome_regions.append(region)


## Ground built from the tuning `planet` block: reads the elevation file at `elevation_path` (signed 16-bit
## little-endian metres, `elevation_width` × `elevation_height`), the colour file at `color_path` (8-bit sRGB triples,
## `color_width` × `color_height`, laid out like the elevation grid, each channel scaled by `color_tint`) and the biome
## file at `biomes_path`.
static func from_config(cfg: Dictionary) -> PlanetGround:
	var w := int(cfg["elevation_width"])
	var h := int(cfg["elevation_height"])
	var bytes := FileAccess.get_file_as_bytes(String(cfg["elevation_path"]))
	if bytes.size() != w * h * 2:
		push_error("planet elevation file %s holds %d bytes, expected %d" % [cfg["elevation_path"], bytes.size(), w * h * 2])
	var grid := PackedFloat32Array()
	grid.resize(w * h)
	for i in mini(w * h, bytes.size() / 2):
		grid[i] = bytes.decode_s16(i * 2)
	var full := cfg.duplicate()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(cfg.get("biomes_path", ""))))
	full["biomes"] = parsed if parsed is Dictionary else {}
	var ground := PlanetGround.new(grid, w, h, full)
	var cw := int(cfg["color_width"])
	var ch := int(cfg["color_height"])
	var colors := FileAccess.get_file_as_bytes(String(cfg["color_path"]))
	if colors.size() != cw * ch * 3:
		push_error("planet colour file %s holds %d bytes, expected %d" % [cfg["color_path"], colors.size(), cw * ch * 3])
	else:
		var tint: Array = cfg["color_tint"]
		ground.set_colors(colors, cw, ch, Color(float(tint[0]), float(tint[1]), float(tint[2])))
	return ground


## Uses `colors` (8-bit sRGB triples, `width` × `height`, row 0 the northernmost band, column 0 starting at 0°E),
## each channel scaled by `tint`, as the ground's colour.
func set_colors(colors: PackedByteArray, width: int, height: int, tint := Color.WHITE) -> void:
	_colors = colors
	_color_width = width
	_color_height = height
	_tint = tint


## Real Mars elevation in metres at `lat`, `lon` (degrees), bilinear between cell centres; longitude wraps, latitude
## clamps at the poles.
func elevation_m(lat: float, lon: float) -> float:
	var fx := fposmod(lon, 360.0) * _width / 360.0 - 0.5
	var fy := clampf((90.0 - lat) * _height / 180.0 - 0.5, 0.0, _height - 1.0)
	var x0 := floori(fx)
	var y0 := mini(floori(fy), _height - 1)
	var y1 := mini(y0 + 1, _height - 1)
	var tx := fx - x0
	var ty := fy - y0
	var xa := posmod(x0, _width)
	var xb := posmod(x0 + 1, _width)
	var top := lerpf(_grid[y0 * _width + xa], _grid[y0 * _width + xb], tx)
	var bottom := lerpf(_grid[y1 * _width + xa], _grid[y1 * _width + xb], tx)
	return lerpf(top, bottom, ty)


## Real Mars colour (sRGB, scaled by the tint) in direction `d`, bilinear between cell centres of the colour grid;
## longitude wraps, latitude clamps at the poles. Black when no colour grid is set.
func color_at(d: Vector3) -> Color:
	if _colors.is_empty():
		return Color.BLACK
	var ll := PlanetFrame.lat_lon(d)
	var fx := fposmod(ll.y, 360.0) * _color_width / 360.0 - 0.5
	var fy := clampf((90.0 - ll.x) * _color_height / 180.0 - 0.5, 0.0, _color_height - 1.0)
	var x0 := floori(fx)
	var y0 := mini(floori(fy), _color_height - 1)
	var y1 := mini(y0 + 1, _color_height - 1)
	var xa := posmod(x0, _color_width)
	var xb := posmod(x0 + 1, _color_width)
	var top := _color_cell(xa, y0).lerp(_color_cell(xb, y0), fx - x0)
	var bottom := _color_cell(xa, y1).lerp(_color_cell(xb, y1), fx - x0)
	return top.lerp(bottom, fy - y0) * _tint


func _color_cell(x: int, y: int) -> Color:
	var k := (y * _color_width + x) * 3
	return Color8(_colors[k], _colors[k + 1], _colors[k + 2])


## Makes the ground within `core` metres (along the ground) of `frame`'s centre that of `terrain` at the wrapped local
## point, fading into the real ground over the next `blend` metres; `extra_levels` more tile levels are drawn over the
## core, and tiles there are drawn with `material` (the site's ground shader) when given.
func add_site(frame: SiteFrame, terrain: Terrain, core: float, blend: float, extra_levels: int,
		material: Material = null) -> void:
	_sites.append({"frame": frame, "terrain": terrain, "core": core, "blend": blend, "extra": extra_levels,
		"centre": frame.axes["centre"], "material": material, "ratio": _tone_ratio(frame, terrain, core, blend)})


# Per channel, the real ground's mean colour on the ring where the site's blend ends over the site's own mean colour
# across its core: what the site's colours are multiplied by to take the real ground's tone.
func _tone_ratio(frame: SiteFrame, terrain: Terrain, core: float, blend: float) -> Color:
	var own := Color(0.0, 0.0, 0.0, 0.0)
	var count := 0
	var step := core / _TONE_GRID
	for i in range(-_TONE_GRID, _TONE_GRID + 1):
		for j in range(-_TONE_GRID, _TONE_GRID + 1):
			var x := i * step
			var z := j * step
			if Vector2(x, z).length() <= core:
				own += terrain.face_look(Vector3(x, terrain.height_at(x, z), z), 1.0, 0.0)[0]
				count += 1
	own /= maxi(count, 1)
	var real := Color(0.0, 0.0, 0.0, 0.0)
	for k in _TONE_RING:
		var bearing := TAU * k / _TONE_RING
		real += color_at(frame.to_world(Vector3(sin(bearing), 0.0, -cos(bearing)) * (core + blend)))
	real /= _TONE_RING
	return Color(_ratio(real.r, own.r), _ratio(real.g, own.g), _ratio(real.b, own.b))


func _ratio(want: float, have: float) -> float:
	return clampf(want / maxf(have, _TONE_FLOOR), 1.0 / _TONE_LIMIT, _TONE_LIMIT)


## Height in metres above the planet's radius in direction `d`: a site's ground inside it (`add_site`), else the real
## ground (`real_height`), blended between the two.
func height(d: Vector3) -> float:
	var u := d.normalized()
	var h := real_height(u)
	var site := site_at(u)
	if site.is_empty():
		return h
	var local: Vector3 = site["local"]
	var frame: SiteFrame = site["frame"]
	var own: float = site["terrain"].height_at(local.x, local.z) + frame.lift
	return lerpf(h, own, float(site["weight"]))


## The site whose ground reaches direction `d`, as {frame, terrain, material, weight (how much of its height: 1 in its
## core fading to 0 at the blend's end), color_weight (how much of its colour: as `weight` but ending sooner along a
## ragged edge), tone (what the site's colours there are multiplied by: white from the
## centre to `site_color_match_from` of the core, then toward the real ground's tone), local (the local point, y 0)},
## or empty.
func site_at(d: Vector3) -> Dictionary:
	var u := d.normalized()
	for site in _sites:
		var along: float = acos(clampf(u.dot(site["centre"]), -1.0, 1.0)) * _radius_m
		var core := float(site["core"])
		var blend := float(site["blend"])
		if along >= core + blend:
			continue
		# The colour fade ends early by up to `site_edge_ragged` of the blend, by noise round the edge; the shift grows
		# from nothing at the core so the walkable core is never faded. Heights keep the round fade: a narrower one
		# would steepen the ground walked into the site.
		var into := clampf((along - core) / blend, 0.0, 1.0)
		var shift := (_edge.get_noise_3dv(u * _radius_m) * 0.5 + 0.5) * _edge_ragged * blend * into
		var frame: SiteFrame = site["frame"]
		var local := frame.to_local(u * _radius_m)
		var toward := smoothstep(core * _match_from, core, along) * _match
		return {"frame": frame, "terrain": site["terrain"], "material": site["material"],
			"local": Vector3(local.x, 0.0, local.z),
			"weight": 1.0 - smoothstep(core, core + blend, along),
			"color_weight": 1.0 - smoothstep(core, core + blend, along + shift),
			"tone": Color.WHITE.lerp(site["ratio"], toward)}
	return {}


## How many extra tile levels are drawn at direction `d` (inside a site's core), else 0.
func extra_levels_at(d: Vector3) -> int:
	var u := d.normalized()
	for site in _sites:
		if acos(clampf(u.dot(site["centre"]), -1.0, 1.0)) * _radius_m < float(site["core"]):
			return int(site["extra"])
	return 0


## Real ground height in metres above the planet's radius in direction `d`: scaled elevation plus detail noise.
func real_height(d: Vector3) -> float:
	var u := d.normalized()
	var ll := PlanetFrame.lat_lon(u)
	var h := elevation_m(ll.x, ll.y) * _scale
	if _detail_amplitude != 0.0 or _fine_amplitude != 0.0:
		var p := u * _radius_m
		h += _detail_amplitude * _detail.get_noise_3dv(p) + _fine_amplitude * _detail.get_noise_3dv(p * 4.0)
	return h


## Biome id at direction `d`: the first region of the biome file whose latitude and longitude box holds it, else the
## file's default.
func biome_at(d: Vector3) -> StringName:
	var ll := PlanetFrame.lat_lon(d)
	for r: Dictionary in _biome_regions:
		if ll.x >= float(r["lat_min"]) and ll.x <= float(r["lat_max"]) \
				and ll.y >= float(r["lon_min"]) and ll.y < float(r["lon_max"]):
			return StringName(r["biome"])
	return _biome_default

