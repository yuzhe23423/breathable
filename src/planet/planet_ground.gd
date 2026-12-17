class_name PlanetGround
extends RefCounted
## The spherical Mars's ground: its height in metres above the planet's radius in any direction, from NASA's MOLA
## elevation grid scaled to the planet and exaggerated by `relief`, plus a little noise for detail; and which of the
## five art-document biomes a place belongs to. Every planet system asks this one object (ADR-0002 decision 3).
##
## Inside a site added with `add_site` the ground is the site's own (its `Terrain` at the wrapped local point, raised by
## its frame's lift), faded into the real ground over a round blend past the site's core.
##
## Reads only its own data once sites are added, so worker threads may call `height`, `biome_at` and the site queries
## concurrently; add every site before any thread starts.
##
## Implements: design/gdd/walkable-planet.md (rule 2, Formulas: height), docs/architecture/adr-0002-spherical-world.md
## (decisions 3, 9), story 052.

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
	var biomes: Dictionary = cfg.get("biomes", {})
	_biome_default = StringName(biomes.get("default", ""))
	for region: Dictionary in biomes.get("regions", []):
		_biome_regions.append(region)


## Ground built from the tuning `planet` block: reads the elevation file at `elevation_path` (signed 16-bit
## little-endian metres, `elevation_width` × `elevation_height`) and the biome file at `biomes_path`.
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
	return PlanetGround.new(grid, w, h, full)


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


## Makes the ground within `core` metres (along the ground) of `frame`'s centre that of `terrain` at the wrapped local
## point, fading into the real ground over the next `blend` metres; `extra_levels` more tile levels are drawn over the
## core, and tiles there are drawn with `material` (the site's ground shader) when given.
func add_site(frame: SiteFrame, terrain: Terrain, core: float, blend: float, extra_levels: int,
		material: Material = null) -> void:
	_sites.append({"frame": frame, "terrain": terrain, "core": core, "blend": blend, "extra": extra_levels,
		"centre": frame.axes["centre"], "material": material})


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


## The site whose ground reaches direction `d`, as {frame, terrain, material, weight (1 in its core fading to 0 at the
## blend's end), local (the local point, y 0)}, or empty.
func site_at(d: Vector3) -> Dictionary:
	var u := d.normalized()
	for site in _sites:
		var along: float = acos(clampf(u.dot(site["centre"]), -1.0, 1.0)) * _radius_m
		if along >= float(site["core"]) + float(site["blend"]):
			continue
		var frame: SiteFrame = site["frame"]
		var local := frame.to_local(u * _radius_m)
		return {"frame": frame, "terrain": site["terrain"], "material": site["material"],
			"local": Vector3(local.x, 0.0, local.z),
			"weight": 1.0 - smoothstep(float(site["core"]), float(site["core"]) + float(site["blend"]), along)}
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

