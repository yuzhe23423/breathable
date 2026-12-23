class_name SiteTerrain
extends Terrain
## Ground of a preset landing site, built from its `terrain` block and modelled on the real place's orbital imagery.
## The landing zone sits at one real spot inside a landform far bigger than the walkable ground, so features run
## across the map instead of ringing it, and the part too big to walk continues as a far backdrop (`backdrop_arrays`).
## North is -z.
##
## - "polar" (Planum Boreum): the floor of one spiral trough. Its equator-facing wall winds along to the north,
##   climbing steeply, and shows its dusty layers over a sandy basal unit, slumped blocks at its foot; to the south
##   the pole-facing wall climbs back gently to a lower plain. The ice carries wind streaks; a buried crater pokes up
##   from the trough floor as a ragged mound.
## - "caldera" (Olympus Mons summit): the floor of one collapse pit near its scalloped wall of thin lava flows, one
##   sharp scarp cut by gullies with pale debris chutes, a talus apron at its foot and a dyke cutting it, long
##   troughs on the plateau above it; small craters, wrinkle ridges and a graben concentric with the wall cross the
##   floor; an older, higher pit overlaps it.
## - "canyon" (Candor Chasma, Valles Marineris): the cratered chasma floor under one winding spur-and-gully wall with
##   debris fans, a landslide fanning out to a lobed toe from an alcove in it, and a light-toned layered mound
##   weathered into uneven steps; the far wall stands kilometres off.
## - "delta" (Jezero): the crater floor, cracked into polygons and dotted with small craters, in front of the western
##   delta's winding, lobed front of inclined beds under flat ones, with a walkable ravine up it, wandering and
##   branching inverted channels on its top, a flat-topped layered butte (Kodiak) with a debris apron to the south,
##   patches of pale flat rock and the crater rim, breached by Neretva Vallis, on the horizon.
##
## A site may also scatter loose boulders (`boulder_spots`, from its optional `boulders` block).
##
## Layered faces everywhere vary in thickness and pinch out (`layer_vary`, `layer_break`).
##
## All keep a flat landing circle, ringed in the `pad` colour, at the landing zone, and answer the same queries as
## `Terrain`, so the player, map, machines and placement work on it unchanged.
##
## Implements: design/gdd/mars-travel.md (rule 1 ground column, rule 3, Site Looks), stories 047 and 048.
##
## Usage:
##   var ground := SiteTerrain.new(tuning["world"], preset["terrain"], Vector2.ZERO, rng.randi())
##   ground.id = "olympus"
##   ground.add_ground(site, ground_material)
##   backdrop.setup(ground.backdrop, preset["terrain"])

## Terrain kinds a preset may name.
const KINDS: Array[String] = ["polar", "caldera", "canyon", "delta"]
## Number keys every kind needs.
const KEYS: Array[String] = ["half", "tile", "cell", "play_radius", "edge_wobble", "landing_flat", "landing_blend",
	"ring_width", "noise", "noise_scale", "octaves", "tint_scale", "rise_start", "rise_height", "frost", "jitter",
	"band_height", "steep_up", "steep_blend", "backdrop_reach", "backdrop_rings", "backdrop_per_side", "haze_mult",
	"layer_vary", "layer_break", "crater_spacing", "crater_density", "crater_min", "crater_max", "crater_depth", "stones",
	"cliff_scale"]
## Keys of `KEYS` that may be 0; the rest must be > 0.
const ZERO_OK: Array[String] = ["rise_height", "frost", "jitter", "edge_wobble", "layer_vary", "layer_break",
	"crater_density", "stones"]
## Extra number keys per kind, all > 0 except the `SIGNED` positions.
const KIND_KEYS := {
	"polar": ["edge_z", "edge_curve", "lip_wobble", "bend", "bend_scale", "steep_run", "trough_depth", "trough_floor",
		"gentle_run", "slump_width", "slump_height", "mound_x", "mound_z", "mound_radius", "mound_height", "basal_frac",
		"streak_long", "streak_short", "streak_strength"],
	"caldera": ["pit_radius", "wall_z", "wall_width", "wall_height", "wall_wobble", "terraces", "terrace_riser",
		"step_wander", "scallop_length", "scallop_depth", "gully_spacing", "gully_depth", "talus_width", "talus_height",
		"pit2_x", "pit2_z", "pit2_radius", "pit2_floor", "ridge_count", "ridge_spacing", "ridge_height", "ridge_width",
		"ridge_wiggle", "graben_offset", "graben_depth", "graben_floor", "graben_wall", "graben_length", "dike_x",
		"dike_slope", "dike_width", "rim_graben_count", "rim_graben_start", "rim_graben_spacing", "rim_graben_depth",
		"rim_graben_width"],
	"canyon": ["wall_z", "wall_width", "wall_height", "wall_wobble", "bend", "bend_scale", "terraces", "terrace_riser",
		"spur_spacing", "spur_amp", "spur_vary", "fan_length", "fan_height", "slide_x", "slide_width", "slide_spread",
		"slide_length", "slide_height", "slide_groove", "alcove_depth", "mound_x", "mound_z", "mound_rx", "mound_rz",
		"mound_height", "mound_run", "mound_steps", "far_z", "far_width", "far_height", "band_c_height", "layer_height"],
	"delta": ["fan_apex_x", "top_rough", "yardang_height", "yardang_deg", "yardang_spacing", "front_x", "front_height",
		"front_width", "terraces", "terrace_riser", "lobe_length", "lobe_depth", "front_wobble", "front_min",
		"front_min_span", "bend", "bend_scale", "ramp_z", "ramp_width", "ramp_run", "foreset_dip", "topset_frac",
		"channel_count", "channel_spacing", "channel_height", "channel_width", "channel_wiggle", "channel_wavelength",
		"channel_branch", "butte_x", "butte_z", "butte_rx", "butte_rz", "butte_height", "butte_run", "butte_apron",
		"butte_face_deg", "rim_x", "rim_radius", "rim_height", "rim_width", "gap_width", "crack_scale", "crack_width",
		"slab_scale", "slab_cover"],
}
## Kind keys that are positions or angles: any number, 0 or negative included.
const SIGNED: Array[String] = ["fan_apex_x", "mound_x", "mound_z", "pit2_x", "pit2_z", "dike_x", "slide_x", "ramp_z",
	"butte_x", "butte_z", "butte_face_deg", "yardang_deg"]
## Number keys of the optional `boulders` block (all > 0, `count` a whole number): how many loose rocks to try to
## scatter, their size range in metres, the steepest ground they rest on (rise per metre) and how far past the landing
## circle they keep clear.
const BOULDER_KEYS: Array[String] = ["count", "min_size", "max_size", "max_slope", "clear"]
## How far apart, in metres, the ground is sampled to judge a boulder spot's slope, and how many tries per boulder.
const BOULDER_PROBE := 2.0
const BOULDER_TRIES := 6
## Colours of the `colors` block: two for flat ground, two for the layered steep faces, one for the landing ring.
const COLOR_KEYS: Array[String] = ["flat_a", "flat_b", "steep_a", "steep_b", "pad"]
## Extra colours per kind: the polar `trough` floor dust, sandy `basal` layers and wind `streak`s; the caldera's
## `dike`; the canyon's third wall layer `band_c`, light-toned `mound` and landslide `slide`; the delta's `fan` top,
## inverted channel `ridge`s, floor `crack`s and pale flat-rock `slab`s.
const KIND_COLOR_KEYS := {"polar": ["trough", "basal", "streak"], "caldera": ["dike"],
	"canyon": ["band_c", "mound", "slide"], "delta": ["fan", "ridge", "crack", "slab"]}
## How far inside the walkable tiles' edge, in metres, the backdrop's inner ring starts, and how far below the ground
## it sits there, so the two never fight or leave a gap.
const BACKDROP_TUCK := 4.0
const BACKDROP_DROP := 0.6
## How far the Jezero floor's polygon cracks darken it: kept faint, since at the tiles' cell size a crack covers whole
## faces and reads as mottling rather than a line.
const CRACK_STRENGTH := 0.35
## How far (a fraction of their spacing) the canyon's spurs and the caldera's scallops wander, so they don't repeat
## like a saw.
const SPACING_WANDER := 0.45
## How far out a crater's raised rim reaches, in crater radii; a crater lies within one cell of its own, so
## `crater_max` * this must fit in `crater_spacing`.
const CRATER_REACH := 1.6
## How high a crater's rim stands, as a fraction of its bowl's depth, and how wide it is, in crater radii.
const CRATER_RIM := 0.35
const CRATER_RIM_WIDTH := 0.22
## Spacing in metres, measured across the landslide's toe, of the grooves radiating down it.
const SLIDE_GROOVE := 13.0
## How far (as a fraction of a spur's cell) each spur's crest may sit off its cell's middle, so neighbouring spurs
## lean different ways instead of repeating one symmetric V; and the smaller spurs branching off each one: their
## spacing and reach as fractions of `spur_spacing` and `spur_amp`.
const SPUR_SKEW := 0.3
## How far the cusps between the caldera wall's scallops are blunted (see `_blunt_arcs`): the real wall's promontories
## are rounded, not knife edges.
const CUSP_BLUNT := 0.5
const SUB_SPUR_SPACING := 0.37
const SUB_SPUR_AMP := 0.3
## How much of a spur's reach is gone at the top of the wall: spurs stand out most at the foot and fade toward the
## rim, as in the Candor walls, instead of running unchanged up the whole wall.
const SPUR_TAPER := 0.5
## The big spurs that whole groups of gullies join into toward the foot: their spacing and reach as fractions of
## `spur_spacing` and `spur_amp`. Up the wall they fade and the small spurs take over, so the gullies branch upward.
const COARSE_SPUR_SPACING := 2.4
const COARSE_SPUR_AMP := 0.8
## How far (as a fraction of the wall's width) a stepped wall's benches (the canyon wall, the delta front) wander up
## and down it along the wall, each at its own height, so they do not run parallel to the foot.
const BENCH_WANDER := 0.22
## Past the fan's sides the front stops curving back: the least share of the fan radius's square kept under the root.
const FAN_FLOOR := 0.1
## How much of the layering on the polar trough's gentle pole-facing wall is hidden under the frost that lingers on
## it, as on the real troughs, where the equator-facing wall shows the layers.
const POLE_FROST := 0.75
## How strongly the delta top shows its flat-lying beds as height bands, where wind and the rough top cut them.
const TOP_STRATA := 0.35
## How wide (m) the rounding is where the delta front meets its `front_min` limit.
const FRONT_SOFT := 30.0
## How high up the butte's cliff its debris apron reaches, as a fraction of the butte's height.
const BUTTE_APRON_TOP := 0.8

## Mesh arrays of the far ground (`backdrop_arrays`), filled by `add_ground`.
var backdrop: Array = []

var _site: Dictionary
## Every number of `_site`, ready as a float: the ground reads them millions of times, and a call for each would take
## a third of its time.
var _k: Dictionary[String, float] = {}
var _landing: Vector2
var _kind: String
var _hash_salt: float
var _palette: Dictionary[String, Color] = {}
var _site_noise := FastNoiseLite.new()
var _crack_noise := FastNoiseLite.new()


## `world_cfg` is the home `world` block (shared surface settings), `cfg` the preset's `terrain` block, `landing`
## the landing zone and `noise_seed` the seed of this ground's own noise.
func _init(world_cfg: Dictionary, cfg: Dictionary, landing: Vector2, noise_seed: int) -> void:
	super(world_cfg)
	_site = cfg
	for key: String in cfg:
		if cfg[key] is float or cfg[key] is int:
			_k[key] = float(cfg[key])
	_landing = landing
	_kind = cfg["kind"]
	for key: String in COLOR_KEYS + Array(KIND_COLOR_KEYS[cfg["kind"]], TYPE_STRING, &"", null):
		_palette[key] = Color(cfg["colors"][key])
	_site_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_site_noise.frequency = 1.0
	_site_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_site_noise.fractal_octaves = int(cfg["octaves"])
	_site_noise.seed = noise_seed
	_crack_noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	_crack_noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	_crack_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_crack_noise.frequency = float(cfg.get("crack_scale", 0.05))
	_crack_noise.seed = noise_seed + 1
	_hash_salt = float(posmod(noise_seed, 9973))
	_carver = CliffCarver.new(world_cfg["cliffs"], noise_seed, float(cfg["cliff_scale"]))


## Problems with terrain block `cfg` of preset `id`, as readable lines (empty when it is valid).
static func validate(id: String, cfg: Variant) -> Array[String]:
	var errors: Array[String] = []
	var where := "travel.presets.%s.terrain" % id
	if not cfg is Dictionary or not KINDS.has(cfg.get("kind")):
		errors.append("%s.kind must be one of %s" % [where, ", ".join(KINDS)])
		return errors
	var keys: Array = []
	keys.append_array(KEYS)
	keys.append_array(KIND_KEYS[cfg["kind"]])
	for key: String in keys:
		var v: Variant = cfg.get(key)
		if SIGNED.has(key):
			if not (v is float or v is int):
				errors.append("%s.%s must be a number" % [where, key])
		elif not (v is float or v is int) or float(v) < 0.0 or (float(v) == 0.0 and not ZERO_OK.has(key)):
			errors.append("%s.%s must be a number > 0%s" % [where, key, " (or 0)" if ZERO_OK.has(key) else ""])
	var colors: Variant = cfg.get("colors")
	var color_keys: Array = COLOR_KEYS + Array(KIND_COLOR_KEYS[cfg["kind"]], TYPE_STRING, &"", null)
	if not colors is Dictionary or color_keys.any(func(k: String) -> bool:
			return not colors.get(k) is String or not Color.html_is_valid(colors[k])):
		errors.append("%s.colors needs colours %s" % [where, ", ".join(color_keys)])
	if errors.is_empty():
		var half := float(cfg["half"])
		if float(cfg["play_radius"]) + float(cfg["edge_wobble"]) >= half \
				or not is_zero_approx(fposmod(half * 2.0, float(cfg["tile"]))) \
				or not is_zero_approx(fposmod(float(cfg["tile"]), float(cfg["cell"]))):
			errors.append("%s: play_radius + edge_wobble must be < half, tile must divide 2 * half and cell divide tile"
				% where)
		if float(cfg["backdrop_reach"]) <= half:
			errors.append("%s.backdrop_reach must be > half" % where)
		if cfg.has("boulders"):
			var rocks: Variant = cfg["boulders"]
			if not rocks is Dictionary or BOULDER_KEYS.any(func(k: String) -> bool:
					return not (rocks.get(k) is float or rocks.get(k) is int) or float(rocks[k]) <= 0.0) \
					or not (rocks.get("color") is String and Color.html_is_valid(rocks["color"])):
				errors.append("%s.boulders needs numbers > 0 %s and a colour" % [where, ", ".join(BOULDER_KEYS)])
			elif float(rocks["min_size"]) > float(rocks["max_size"]):
				errors.append("%s.boulders.min_size must be <= max_size" % where)
		if float(cfg["crater_min"]) > float(cfg["crater_max"]) \
				or float(cfg["crater_max"]) * CRATER_REACH > float(cfg["crater_spacing"]):
			errors.append("%s: crater_min must be <= crater_max, and crater_max * %s <= crater_spacing"
				% [where, CRATER_REACH])
	return errors


## Ground height in metres at world position (x, z), near or far.
func height_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var scale := _k["noise_scale"]
	var h := _k["noise"] * _site_noise.get_noise_2d(x * scale, z * scale)
	match _kind:
		"polar":
			h += _polar(p)
		"caldera":
			h += _caldera(p)
		"canyon":
			h += _canyon(p)
		"delta":
			h += _delta(p)
	var flat := _k["landing_flat"]
	h *= smoothstep(flat, flat + _k["landing_blend"], p.distance_to(_landing))
	return h + (_k["rise_height"] * smoothstep(_k["rise_start"], _k["half"], p.length()) if edge_rise else 0.0)


## As `Terrain.stoniness_at`: the site's `stones`, none on the landing circle.
func stoniness_at(p: Vector2) -> float:
	var flat := _k["landing_flat"]
	return _k["stones"] * smoothstep(flat * 0.5, flat + _k["landing_blend"], p.distance_to(_landing))


func inside_rim(_p: Vector2) -> bool:
	return false


func rim_open_at(_p: Vector2) -> float:
	return 1.0


func region_weight_at(_index: int, _p: Vector2) -> float:
	return 0.0


## Nearest point to `at` inside the play area: a disc of `play_radius` whose edge wanders in and out by up to
## `edge_wobble` m with direction, so the limit is no perfect circle.
## The farthest the walkable ground reaches from the landing zone (its play radius plus the edge's wobble).
func play_radius() -> float:
	return _k["play_radius"] + _k["edge_wobble"]


func clamp_to_play_area(at: Vector2) -> Vector2:
	var dir := at.normalized() if at.length_squared() > 0.0 else Vector2.RIGHT
	var limit := _k["play_radius"] + _k["edge_wobble"] * _site_noise.get_noise_2d(dir.x * 1.6 + 90.0, dir.y * 1.6)
	return at.limit_length(limit)


func hollow_at(_x: float, _z: float) -> float:
	return 0.0


## Square tiles of `tile` m out to `half`, all built at `cell`.
func mesh_pieces() -> Array[Dictionary]:
	var half := _k["half"]
	var tile := _k["tile"]
	var count := roundi(half * 2.0 / tile)
	var pieces: Array[Dictionary] = []
	for tz in count:
		for tx in count:
			pieces.append({"rect": Rect2(-half + tx * tile, -half + tz * tile, tile, tile), "cell": _k["cell"],
				"tiles": Vector3i(tz, tx, tx + 1)})
	return pieces


## Loose boulders from the optional `boulders` block, as (x, z, size, yaw) with the ground's height left to the
## caller: up to `count` spots inside the play edge, clear of the landing circle by `clear` m, on ground no steeper
## than `max_slope`, sizes `min_size` to `max_size` m with small ones commoner. Drawn from their own generator seeded
## with `rock_seed`, so they never shift the deposits. Empty without the block.
func boulder_spots(rock_seed: int) -> Array[Vector4]:
	var spots: Array[Vector4] = []
	if not _site.has("boulders"):
		return spots
	var cfg: Dictionary = _site["boulders"]
	var gen := RandomNumberGenerator.new()
	gen.seed = rock_seed
	var count := int(cfg["count"])
	var keep_out := _k["landing_flat"] + float(cfg["clear"])
	var reach := _k["play_radius"]
	for i in count * BOULDER_TRIES:
		if spots.size() >= count:
			break
		var at := _landing + Vector2.from_angle(gen.randf() * TAU) * reach * sqrt(gen.randf())
		var size := lerpf(float(cfg["min_size"]), float(cfg["max_size"]), pow(gen.randf(), 2.5))
		var yaw := gen.randf() * TAU
		if at.distance_to(_landing) < keep_out or _slope_at(at) > float(cfg["max_slope"]):
			continue
		spots.append(Vector4(at.x, at.y, size, yaw))
	return spots


## The steepest rise per metre across `p`, judged `BOULDER_PROBE` m either side along x and z.
func _slope_at(p: Vector2) -> float:
	var d := BOULDER_PROBE
	var sx := absf(height_at(p.x + d, p.y) - height_at(p.x - d, p.y)) / (2.0 * d)
	var sz := absf(height_at(p.x, p.y + d) - height_at(p.x, p.y - d)) / (2.0 * d)
	return maxf(sx, sz)


## Mesh arrays of the far ground: `backdrop_rings` square rings, spaced wider with distance, from just inside the
## tiles' edge out to `backdrop_reach`, each with `backdrop_per_side` points a side, smoothly shaded and coloured like the
## tiles. Scenery only: nothing walks or builds on it.
func backdrop_arrays() -> Array:
	var per := int(_site["backdrop_per_side"])
	var rings := int(_site["backdrop_rings"])
	var inner := _k["half"] - BACKDROP_TUCK
	var reach := _k["backdrop_reach"]
	var around := per * 4
	var verts := PackedVector3Array()
	for k in rings + 1:
		var s := inner * pow(reach / inner, float(k) / rings)
		for i in around:
			var xz := _square_point(s, float(i) / per)
			verts.append(Vector3(xz.x, height_at(xz.x, xz.y) - (BACKDROP_DROP if k == 0 else 0.0), xz.y))
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	var index := PackedInt32Array()
	for k in rings:
		for i in around:
			var next := (i + 1) % around
			var a := k * around + i
			var b := k * around + next
			var c := (k + 1) * around + next
			var d := (k + 1) * around + i
			# Each cell is split along the diagonal that climbs less, so ridges and cliff edges run on instead of
			# stepping.
			var corners: Array[int] = [a, c, b, a, d, c]
			if absf(verts[a].y - verts[c].y) > absf(verts[b].y - verts[d].y):
				corners = [a, d, b, b, d, c]
			for f in range(0, 6, 3):
				var p := verts[corners[f]]
				var q := verts[corners[f + 1]]
				var r := verts[corners[f + 2]]
				var face := (p - r).cross(p - q)
				for corner in corners.slice(f, f + 3):
					normals[corner] += face
					index.append(corner)
	var colors := PackedColorArray()
	for v in verts.size():
		normals[v] = normals[v].normalized()
		var up := normals[v].y
		var apart := 2.0 * maxf(absf(verts[v].x), absf(verts[v].z)) / per
		colors.append(_color_over(verts[v], up, apart * sqrt(maxf(1.0 - up * up, 0.0)) / maxf(up, 0.1))[0])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays


func _bake_parts() -> Array:
	return super() + [_site, _landing, _site_noise.seed]


func _bake_ground() -> Dictionary:
	var baked := super()
	baked["backdrop"] = backdrop_arrays()
	return baked


func _stand(parent: Node3D, material: Material, baked: Dictionary) -> void:
	super(parent, material, baked)
	backdrop = baked["backdrop"]


# Every piece shares one cell size.
func _coarseness(_piece: Dictionary) -> int:
	return 1


## The point `t` sides of the way round the square of half-width `s` (0..4, starting at its north-west corner).
static func _square_point(s: float, t: float) -> Vector2:
	var side := floori(t)
	var f := t - side
	match side % 4:
		0:
			return Vector2(-s + 2.0 * s * f, -s)
		1:
			return Vector2(s, -s + 2.0 * s * f)
		2:
			return Vector2(s - 2.0 * s * f, s)
	return Vector2(-s, s - 2.0 * s * f)


## 1 at `t` = 0 falling smoothly to 0 at |t| = 1.
static func _bump(t: float) -> float:
	var q := clampf(1.0 - t * t, 0.0, 1.0)
	return q * q


## A row of arcs `length` m long along `s`, each bowing `depth` m out at its middle and meeting the next in a cusp:
## the plan of a scalloped wall or a lobed delta front.
static func _arcs(s: float, length: float, depth: float) -> float:
	var u := fposmod(s / length, 1.0) * 2.0 - 1.0
	return depth * sqrt(maxf(1.0 - u * u, 0.0))


## Like `_arcs`, but where two arcs meet the cusp is blunted into a rounded promontory: `blunt` (0..1) of the depth
## softens it, the arcs still bowing the full `depth` at their middles.
static func _blunt_arcs(s: float, length: float, depth: float, blunt: float) -> float:
	var f := _arcs(s, length, depth)
	var r := blunt * depth
	return (sqrt(f * f + r * r) - r) * depth / (sqrt(depth * depth + r * r) - r)


## `t` of the way across a slope (clamped to 0..1) climbed in `steps` steps whose last `riser` is the cliff.
static func _stairs(t: float, steps: float, riser: float) -> float:
	var s := clampf(t, 0.0, 1.0) * steps
	if s >= steps:
		return 1.0
	return (floorf(s) + smoothstep(1.0 - riser, 1.0, fposmod(s, 1.0))) / steps


func _terraced(t: float) -> float:
	return _stairs(t, _k["terraces"], _k["terrace_riser"])


## Alternating bands of colours `a` and `b` through `phase` (one pair per unit), firm-edged but soft enough not to
## alias across the flat-shaded faces.
static func _bands(a: Color, b: Color, phase: float) -> Color:
	return a.lerp(b, smoothstep(-0.7, 0.7, sin(phase * TAU)))


## Bands of `a` and `b` through `phase` as real layers lie: their thickness varies by up to `layer_vary` of a pair,
## and each fades toward the mean colour (pinches out) by up to `layer_break` in its own places across the ground, all of
## them by `blur`.
func _layers(a: Color, b: Color, phase: float, flat: Vector2, blur := 0.0) -> Color:
	var uneven := phase + _k["layer_vary"] * _site_noise.get_noise_2d(phase * 0.45, 200.0)
	var fade := smoothstep(0.0, 0.4, _site_noise.get_noise_2d(flat.x * 0.015 + phase * 0.35, flat.y * 0.015 + 210.0))
	return _bands(a, b, uneven).lerp(a.lerp(b, 0.5), maxf(_k["layer_break"] * fade, blur))


## A long feature's slow sideways bend at `s` along it: up to about `bend` m over `bend_scale` m, measured from its
## line at `at` so the feature stays put there.
func _bend(s: float, at: float, salt: float) -> float:
	var f := 1.0 / _k["bend_scale"]
	return _k["bend"] * (_site_noise.get_noise_2d(s * f, salt) - _site_noise.get_noise_2d(at * f, salt))


## A repeatable 0..1 value for grid cell `c` and channel `salt`, different for every seed.
func _hash(c: Vector2i, salt: float) -> float:
	return fposmod(sin(c.x * 127.1 + c.y * 311.7 + salt * 74.7 + _hash_salt * 0.173) * 43758.5453, 1.0)


## Small impact craters at `p`: in about `crater_density` of the `crater_spacing` m grid cells a bowl `crater_depth`
## of its radius deep, radius `crater_min` to `crater_max` m (small ones commoner), with a low raised rim.
func _craters(p: Vector2) -> float:
	var density := _k["crater_density"]
	if density <= 0.0:
		return 0.0
	var spacing := _k["crater_spacing"]
	var home := Vector2i(floori(p.x / spacing), floori(p.y / spacing))
	var h := 0.0
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var c := home + Vector2i(di, dj)
			if _hash(c, 1.0) > density:
				continue
			var radius := lerpf(_k["crater_min"], _k["crater_max"], pow(_hash(c, 4.0), 2.0))
			var centre := (Vector2(c) + Vector2(_hash(c, 2.0), _hash(c, 3.0))) * spacing
			var d := p.distance_to(centre) / radius
			if d >= CRATER_REACH:
				continue
			var bowl := -(1.0 - d * d) if d < 1.0 else 0.0
			var rim := exp(-pow((d - 1.0) / CRATER_RIM_WIDTH, 2.0))
			h += radius * _k["crater_depth"] * (bowl + CRATER_RIM * rim)
	return h


# --- polar ---------------------------------------------------------------------------------------------------------

## z of the foot of the trough's steep wall at x: `edge_z` m north of the landing, bowing toward it in the middle on
## a curve of `edge_curve` m (the trough winds round the pole, which lies north), bending slowly (`bend`) and
## wandering by up to `lip_wobble` m.
func _polar_foot(x: float) -> float:
	return -_k["edge_z"] - x * x / (2.0 * _k["edge_curve"]) + _bend(x, 0.0, 13.0) \
		+ _k["lip_wobble"] * _site_noise.get_noise_2d(x * 0.005, 11.0)


## z where the gentle pole-facing wall starts to climb at x: `trough_floor` m south of the landing, bending and
## wandering along the trough like the steep wall does, so it is no ruled line.
func _gentle_foot(x: float) -> float:
	return _k["trough_floor"] + 0.6 * _bend(x, 0.0, 17.0) + _k["lip_wobble"] * _site_noise.get_noise_2d(x * 0.004, 170.0)


## The trough floor at 0 round the landing. North of the foot the steep equator-facing wall climbs `trough_depth` m
## over `steep_run` m to the upper plain, slumped blocks up to `slump_height` m high littering the floor in patches
## within `slump_width` m of its foot; `trough_floor` m south of the landing the gentle pole-facing wall climbs back over
## `gentle_run` m to the lower plain beyond, `trough_depth` * (1 - `basal_frac`) up; a buried crater's mound, its
## outline worn ragged, rises from the floor.
func _polar(p: Vector2) -> float:
	var depth := _k["trough_depth"]
	var from_foot := p.y - _polar_foot(p.x)
	var h := depth * smoothstep(0.0, _k["steep_run"], -from_foot)
	var gentle_from := _gentle_foot(p.x)
	h += depth * (1.0 - _k["basal_frac"]) * smoothstep(gentle_from, gentle_from + _k["gentle_run"], p.y)
	var near := smoothstep(0.0, 10.0, from_foot) * (1.0 - smoothstep(0.3, 1.0, from_foot / _k["slump_width"])) \
		* smoothstep(0.0, 0.25, _site_noise.get_noise_2d(p.x * 0.006, 145.0))
	h += _k["slump_height"] * near * smoothstep(-0.1, 0.4, _site_noise.get_noise_2d(p.x * 0.022, p.y * 0.022 + 140.0))
	var mound := p.distance_to(Vector2(_k["mound_x"], _k["mound_z"])) / _k["mound_radius"] \
		+ 0.25 * _site_noise.get_noise_2d(p.x * 0.03, p.y * 0.03 + 160.0)
	return h + _k["mound_height"] * pow(1.0 - smoothstep(0.0, 1.0, mound), 1.5)


# --- caldera -------------------------------------------------------------------------------------------------------

## `s` m round a pit's wall: 1 in a gully's axis, falling to 0 at its sides and between gullies, which come about
## every `gully_spacing` m (wandering), cut in by different amounts and are missing about half the time.
func _gully(s: float, salt: float) -> float:
	var spacing := _k["gully_spacing"]
	var w := s / spacing + SPACING_WANDER * _site_noise.get_noise_2d(s * 0.006, salt + 90.0)
	var u := absf(fposmod(w, 1.0) * 2.0 - 1.0)
	return (1.0 - smoothstep(0.0, 0.6, u)) * smoothstep(0.4, 0.8, _hash(Vector2i(floori(w), 7), salt + 3.0))


## How far the wall's foot stands back from the pit's circle `s` m round it: arcs `scallop_length` m long bowing out
## `scallop_depth` m, a wander of up to `wall_wobble` m and gullies cutting `gully_depth` m back into it.
func _pit_recess(s: float, salt: float) -> float:
	var wander := SPACING_WANDER * _k["scallop_length"] * _site_noise.get_noise_2d(s * 0.003, salt + 5.0)
	return _blunt_arcs(s + salt + wander, _k["scallop_length"], _k["scallop_depth"], CUSP_BLUNT) \
		+ _k["wall_wobble"] * _site_noise.get_noise_2d(s * 0.004, salt) + _k["gully_depth"] * _gully(s, salt)


func _pit_s(p: Vector2, centre: Vector2, radius: float) -> float:
	var off := p - centre
	return atan2(off.x, -off.y) * radius


## How far `p` lies past the foot of the wall of the pit of radius `radius` round `centre` (negative on the floor).
func _pit_out(p: Vector2, centre: Vector2, radius: float, salt: float) -> float:
	return p.distance_to(centre) - radius - _pit_recess(_pit_s(p, centre, radius), salt)


## A talus apron `talus_height` m high over `talus_width` m at the wall's foot, then the wall: one rough scarp whose
## lava-flow ledges sit at different heights round it (`step_wander`).
func _pit_wall(out: float, s: float, salt: float) -> float:
	var apron := _k["talus_height"] * pow(smoothstep(-_k["talus_width"], 0.0, out), 2.0)
	var t := out / _k["wall_width"] + _k["step_wander"] * _site_noise.get_noise_2d(s * 0.004, salt + 33.0)
	return apron + _k["wall_height"] * _terraced(t) * smoothstep(0.0, 0.04, out / _k["wall_width"])


func _pit_centre() -> Vector2:
	return Vector2(0.0, _k["pit_radius"] - _k["wall_z"])


## The young pit's floor at 0 with its wall's foot `wall_z` m due north of the landing, an older pit overlapping it
## with its floor `pit2_floor` m higher, long troughs cut into the plateau above the young pit's rim, and on the
## young floor: small craters, wrinkle ridges (a broad arch with a narrow crest on one flank) and a
## graben concentric with the wall, `graben_offset` m inside the landing's distance from the pit's centre.
func _caldera(p: Vector2) -> float:
	var centre := _pit_centre()
	var out := _pit_out(p, centre, _k["pit_radius"], 0.0) + _pit_recess(0.0, 0.0)
	var centre2 := Vector2(_k["pit2_x"], _k["pit2_z"])
	var out2 := _pit_out(p, centre2, _k["pit2_radius"], 57.0)
	var h := minf(_pit_wall(out, _pit_s(p, centre, _k["pit_radius"]), 0.0),
		_k["pit2_floor"] + _pit_wall(out2, _pit_s(p, centre2, _k["pit2_radius"]), 57.0))
	var on_floor := 1.0 - smoothstep(-2.0 * _k["talus_width"], -_k["talus_width"], out)
	h += _craters(p) * on_floor
	var count := int(_site["ridge_count"])
	var w := _k["ridge_width"]
	for i in count:
		var dir := Vector2.from_angle(0.35 + i * 2.2)
		var d := p.dot(dir.orthogonal()) - (i - (count - 1) * 0.5) * _k["ridge_spacing"] \
			+ _k["ridge_wiggle"] * _site_noise.get_noise_2d(p.dot(dir) * 0.006, 20.0 + i * 13.0)
		h += _k["ridge_height"] * (0.65 * _bump(d / w) + 0.5 * _bump((d - w * 0.35) / (w * 0.22))) * on_floor
	var off := p - centre
	var ring := off.length() - (_landing.distance_to(centre) - _k["graben_offset"])
	var along := absf(atan2(off.x, -off.y)) * off.length()
	var length := _k["graben_length"]
	var floor_half := _k["graben_floor"]
	h -= _k["graben_depth"] * (1.0 - smoothstep(floor_half, floor_half + _k["graben_wall"], absf(ring))) \
		* (1.0 - smoothstep(length * 0.35, length * 0.5, along)) * on_floor
	return h - _rim_graben(out, _pit_s(p, centre, _k["pit_radius"]))


## How far the long troughs cut into the plateau above the main pit's rim at `out` m past the wall's foot, `s` m
## round it: `rim_graben_count` troughs `rim_graben_depth` m deep and `rim_graben_width` m wide, the first
## `rim_graben_start` m beyond the wall's top and then every `rim_graben_spacing` m, each following the rim, wavering
## and broken into segments.
func _rim_graben(out: float, s: float) -> float:
	var beyond := out - _k["wall_width"] - _k["rim_graben_start"]
	var half := _k["rim_graben_width"] * 0.5
	var cut := 0.0
	for k in int(_site["rim_graben_count"]):
		var d := beyond - k * _k["rim_graben_spacing"] + 8.0 * _site_noise.get_noise_2d(s * 0.0015, 310.0 + k * 9.0)
		var segment := smoothstep(-0.25, 0.0, _site_noise.get_noise_2d(s * 0.0012, 330.0 + k * 9.0))
		cut = maxf(cut, (1.0 - smoothstep(half * 0.6, half, absf(d))) * segment)
	return _k["rim_graben_depth"] * cut * smoothstep(_k["wall_width"], _k["wall_width"] + 10.0, out)


## `t` (0 at a wall's foot, 1 at its top) nudged by up to `BENCH_WANDER` along the wall (`along`, m), each height
## its own way, so a stepped wall's benches do not run parallel to its foot; the foot itself stays put, and the nudge
## changes slowly enough up the wall that the ground still only climbs.
func _wandering_benches(t: float, along: float) -> float:
	return t + BENCH_WANDER * smoothstep(0.0, 0.6, t) * (_site_noise.get_noise_2d(along * 0.0025, 85.0 + t)
		+ 0.5 * _site_noise.get_noise_2d(along * 0.009, 86.0 + 1.5 * t))


# --- canyon --------------------------------------------------------------------------------------------------------

func _spur_phase(x: float) -> float:
	return x / _k["spur_spacing"] + SPACING_WANDER * _site_noise.get_noise_2d(x * 0.008, 77.0)


## 0 in a gully's axis, 1 on a spur's crest, along x about every `spur_spacing` m (the spacing wanders by noise);
## each spur's crest sits off its middle by up to `SPUR_SKEW` its own way, so its two sides differ.
func _spur(x: float) -> float:
	return _leaning(_spur_phase(x) + 0.5, 13)


## A ridge profile across one cell of `phase` (0 in the gullies between cells, 1 on the crest), its crest off the
## middle by up to `SPUR_SKEW`, the way set per cell by `salt`.
func _leaning(phase: float, salt: int) -> float:
	var u := fposmod(phase, 1.0)
	var crest := 0.5 + SPUR_SKEW * (2.0 * _hash(Vector2i(floori(phase), salt), 0.0) - 1.0)
	return u / crest if u < crest else (1.0 - u) / (1.0 - crest)


## The big spurs at x that groups of gullies join into toward the wall's foot: 0 to 1, about every
## `COARSE_SPUR_SPACING` of `spur_spacing`.
func _coarse_spur(x: float) -> float:
	var spacing := _k["spur_spacing"] * COARSE_SPUR_SPACING
	return _leaning(x / spacing + SPACING_WANDER * _site_noise.get_noise_2d(x * 0.003, 83.0) + 0.5, 19)


## The smaller spurs branching off the big ones' flanks: 0 to 1 along x, about every `SUB_SPUR_SPACING` of
## `spur_spacing`, missing on about a third of them.
func _sub_spur(x: float) -> float:
	var phase := x / (_k["spur_spacing"] * SUB_SPUR_SPACING) + 0.6 * _site_noise.get_noise_2d(x * 0.02, 81.0)
	var keep := smoothstep(0.25, 0.45, _hash(Vector2i(floori(phase + 0.5), 17), 0.0))
	return absf(fposmod(phase, 1.0) - 0.5) * 2.0 * keep


## How far the spur at x reaches, 1 - `spur_vary` to 1 of `spur_amp`: each spur its own length (the value changes in
## the gullies' axes, where the spurs have no reach).
func _spur_reach(x: float) -> float:
	return 1.0 - _k["spur_vary"] * _hash(Vector2i(floori(_spur_phase(x) + 0.5), 11), 0.0)


## z of the north wall's foot at x: `wall_z` north of the landing, bending slowly (`bend`), the spurs reaching up to
## `spur_amp` m further out, cut back `alcove_depth` m round the landslide's source.
func _wall_foot(x: float) -> float:
	var alcove := _k["alcove_depth"] * _bump((x - _k["slide_x"]) / (_k["slide_width"] * 0.6))
	return -_k["wall_z"] + _bend(x, 0.0, 41.0) + _spur_offset(x) - alcove \
		+ _k["wall_wobble"] * _site_noise.get_noise_2d(x * 0.006, 50.0)


## How far (m) the spurs push the wall out at x, `up` of the way up it (0 at the foot, 1 at the rim): the big
## spurs groups of gullies join into stand out at the foot and fade upward, each spur up to `spur_amp` (times its
## reach), and the small spurs branching off between them grow upward, so from above the gullies branch.
func _spur_offset(x: float, up: float = 0.0) -> float:
	var spur := smoothstep(0.0, 1.0, _spur(x))
	var coarse := COARSE_SPUR_AMP * smoothstep(0.0, 1.0, _coarse_spur(x)) * (1.0 - up)
	var sub := SUB_SPUR_AMP * (0.5 + up) * smoothstep(0.0, 1.0, _sub_spur(x)) * (1.0 - spur) * 2.0
	return _k["spur_amp"] * (spur * _spur_reach(x) * (1.0 - 0.4 * up) + coarse + sub)


## The landslide at `p`: x its thickness factor (0 off it), y the groove offset (-1..1) across it. It pours out of the
## alcove `slide_width` m wide and spreads in a fan to a lobed toe about `slide_spread` m wide and `slide_length` m
## out, thickest toward the toe, its head broken into hummocks and its runout grooved, the grooves radiating from
## the alcove.
func _slide(p: Vector2) -> Vector2:
	var apex := Vector2(_k["slide_x"], _wall_foot(_k["slide_x"]) + _k["alcove_depth"] * 0.2)
	var v := p - apex
	if v.y <= 0.0:
		return Vector2.ZERO
	var length := _k["slide_length"]
	var r := v.length()
	var ang := atan2(v.x, v.y)
	var half_w := lerpf(_k["slide_width"] * 0.5, _k["slide_spread"] * 0.5, smoothstep(0.0, 0.7, r / length))
	var across := absf(v.x + 14.0 * _site_noise.get_noise_2d(r * 0.012, 70.0)) / half_w
	if across >= 1.0:
		return Vector2.ZERO
	var toe := length * (1.0 - 0.22 * across * across) + _arcs(ang * length, _k["slide_spread"] / 3.5, 0.1 * length) \
		+ 0.08 * length * _site_noise.get_noise_2d(ang * 4.0, 72.0)
	if r >= toe:
		return Vector2.ZERO
	var body := (1.0 - smoothstep(0.85, 1.0, across)) * (1.0 - smoothstep(toe - 26.0, toe, r)) \
		* smoothstep(0.0, 0.12, v.y / length) * (0.6 + 0.4 * smoothstep(0.3, 0.9, r / toe))
	var head := 1.0 - smoothstep(0.25, 0.5, r / length)
	body *= lerpf(1.0, 0.55 + 0.9 * smoothstep(-0.15, 0.35, _site_noise.get_noise_2d(p.x * 0.045, p.y * 0.045 + 76.0)),
		head)
	var along := ang * length + 6.0 * _site_noise.get_noise_2d(r * 0.02, ang * 3.0 + 74.0)
	var wavelength := SLIDE_GROOVE * (1.0 + 0.3 * _site_noise.get_noise_2d(ang * 6.0, 75.0))
	var patchy := smoothstep(-0.3, 0.2, _site_noise.get_noise_2d(p.x * 0.02, p.y * 0.02 + 77.0))
	var groove := sin(along / wavelength * TAU) * patchy
	return Vector2(body, groove * smoothstep(0.15, 0.5, r / length))


## How far out of the light-toned mound's outline `p` is: below 1 on it, its edge ragged at two scales.
func _mound(p: Vector2) -> float:
	var q := Vector2((p.x - _k["mound_x"]) / _k["mound_rx"], (p.y - _k["mound_z"]) / _k["mound_rz"])
	return q.length() + 0.18 * _site_noise.get_noise_2d(p.x * 0.012, p.y * 0.012 + 40.0) \
		+ 0.06 * _site_noise.get_noise_2d(p.x * 0.05, p.y * 0.05 + 45.0)


## The chasma floor at 0; the north wall `wall_z` m off climbs `wall_height` m over `wall_width` m in steps, its spurs
## and gullies running down it and a low debris cone `fan_height` m high spreading `fan_length` m out from each
## gully's mouth; a landslide `slide_height` m thick fans out south from an alcove; the light-toned mound climbs
## `mound_height` m in `mound_steps` uneven, eroded steps over `mound_run` m; the far south wall stands `far_z` m off;
## small craters dot the floor between them.
func _canyon(p: Vector2) -> float:
	var foot := _wall_foot(p.x)
	var spurs := _spur_offset(p.x)
	var up_wall := foot - spurs - p.y
	var up := clampf(up_wall / _k["wall_width"], 0.0, 1.0)
	var e := up_wall + _spur_offset(p.x, up) * (1.0 - SPUR_TAPER * smoothstep(0.0, 1.0, up))
	var from_mouth := Vector2(_spur(p.x) * 0.5 * _k["spur_spacing"], maxf(-e, 0.0)).length()
	var fan := _k["fan_height"] * pow(maxf(1.0 - from_mouth / _k["fan_length"], 0.0), 1.5) \
		* (1.0 - smoothstep(0.0, 30.0, e))
	var h := maxf(_k["wall_height"] * _terraced(_wandering_benches(e / _k["wall_width"], p.x)), fan)
	var slide := _slide(p)
	h += slide.x * (_k["slide_height"] + _k["slide_groove"] * slide.y)
	var run := _k["mound_run"] / minf(_k["mound_rx"], _k["mound_rz"])
	var rise := (1.0 - _mound(p)) / run + 0.08 * _site_noise.get_noise_2d(p.x * 0.02, p.y * 0.02 + 48.0)
	var eroded := 1.0 - 0.15 * smoothstep(0.2, 0.5, _site_noise.get_noise_2d(p.x * 0.04, p.y * 0.04 + 52.0))
	var mound := _k["mound_height"] * _stairs(rise, _k["mound_steps"], _k["terrace_riser"]) * eroded
	h += mound
	var far := _k["far_height"] * _terraced((p.y - (_k["far_z"] - _k["spur_amp"] * pow(_spur(p.x + 31.0), 1.5))) \
		/ _k["far_width"])
	var on_floor := (1.0 - smoothstep(-30.0, 0.0, e)) * (1.0 - smoothstep(0.0, 0.2, slide.x)) \
		* (1.0 - smoothstep(0.0, 2.0, mound)) * (1.0 - smoothstep(0.0, 2.0, far))
	return maxf(h, far) + _craters(p) * on_floor


# --- delta ---------------------------------------------------------------------------------------------------------

## How far east of its mean line the delta front stands at z: lobes `lobe_length` m long bowing `lobe_depth` m out,
## a slow bend (`bend`) and a wander of up to `front_wobble` m.
func _front_shape(z: float) -> float:
	var wander := SPACING_WANDER * _k["lobe_length"] * _site_noise.get_noise_2d(z * 0.002, 8.0)
	return _arcs(z + wander, _k["lobe_length"], _k["lobe_depth"]) + _bend(z, 0.0, 23.0) \
		+ _k["front_wobble"] * _site_noise.get_noise_2d(z * 0.012, 3.0)


## How far (m, 0 or less) the delta's fan shape pulls its front back west at z: the front follows a circle round the
## fan's apex at `fan_apex_x` (where the river came in), so it bulges toward the landing and curves away north and
## south of it.
func _fan(z: float) -> float:
	var radius := -_k["front_x"] - _k["fan_apex_x"]
	return sqrt(maxf(radius * radius - z * z, FAN_FLOOR * radius * radius)) - radius


## x of the delta front's foot at z: about `front_x` m west of the landing where the ravine climbs it, at `ramp_z`.
## Within `front_min_span` m of the landing (north or south) it never comes much nearer the landing than `front_min`
## m west of it, so a bend never swallows the landing or the butte; past that the limit eases off a metre per metre,
## and the headlands that would cross it are rounded off over `FRONT_SOFT` m.
func _front_foot(z: float) -> float:
	var x := -_k["front_x"] + _front_shape(z) - _front_shape(_k["ramp_z"]) + _fan(z) - _fan(_k["ramp_z"])
	var limit := -_k["front_min"] + maxf(0.0, absf(z) - _k["front_min_span"])
	return 0.5 * (x + limit - sqrt((x - limit) * (x - limit) + FRONT_SOFT * FRONT_SOFT))


## How far the front runs (m) at z: `front_width`, widening to `ramp_run` in the ravine round `ramp_z`.
func _front_run(z: float) -> float:
	return lerpf(_k["front_width"], _k["ramp_run"], _ramp(z))


func _ramp(z: float) -> float:
	return _bump((z - _k["ramp_z"]) / _k["ramp_width"])


## The channel-ridge factor at `p` on the delta top (0..1). Each of `channel_count` old channels runs out from the
## fan's apex (`fan_apex_x`), `channel_spacing` m from the next where they reach the front, wanders by up to
## `channel_wiggle` m over `channel_wavelength` m and changes width along its course; downstream (east, toward the
## front) each splits, the branch drifting `channel_branch` m away.
func _channels(p: Vector2) -> float:
	var ridge := 0.0
	var count := int(_site["channel_count"])
	var f := 1.0 / _k["channel_wavelength"]
	var spread := clampf((p.x - _k["fan_apex_x"]) / (-_k["front_x"] - _k["fan_apex_x"]), 0.0, 1.5)
	for i in count:
		var line := (i - (count - 1) * 0.5) * _k["channel_spacing"] * spread \
			+ _k["channel_wiggle"] * _site_noise.get_noise_2d(p.x * f, 90.0 + i * 7.0)
		var w := _k["channel_width"] * (0.75 + 0.35 * _site_noise.get_noise_2d(p.x * 0.01, 120.0 + i * 5.0))
		ridge = maxf(ridge, _bump((p.y - line) / w))
		var split := -_k["front_x"] - 140.0 - 90.0 * i
		var side := 1.0 if i % 2 == 0 else -1.0
		var branch := line + side * _k["channel_branch"] * smoothstep(split, split + 220.0, p.x) \
			+ 15.0 * _site_noise.get_noise_2d(p.x * 0.02, 150.0 + i * 3.0)
		ridge = maxf(ridge, _bump((p.y - branch) / (w * 0.8)) * smoothstep(split, split + 40.0, p.x))
	return ridge


## The wind-carved ridges (yardangs) on the delta top at `p`, 0..1: long ridges running along `yardang_deg` (from +x
## toward +z), about `yardang_spacing` m apart, each breaking off along its length.
func _yardangs(p: Vector2) -> float:
	var along := Vector2.from_angle(deg_to_rad(_k["yardang_deg"]))
	var a := p.dot(along)
	var across := p.dot(along.orthogonal()) + 8.0 * _site_noise.get_noise_2d(a * 0.006, 170.0)
	var crest := 1.0 - absf(fposmod(across / _k["yardang_spacing"], 1.0) * 2.0 - 1.0)
	var row := floorf(across / _k["yardang_spacing"])
	var lengthwise := smoothstep(-0.2, 0.25, _site_noise.get_noise_2d(a * 0.008, row * 7.0 + 175.0))
	return smoothstep(0.3, 1.0, crest) * lengthwise


## How far out of the butte's outline `p` is: below 1 on it, its edge frayed by noise.
func _butte(p: Vector2) -> float:
	var q := Vector2((p.x - _k["butte_x"]) / _k["butte_rx"], (p.y - _k["butte_z"]) / _k["butte_rz"])
	return q.length() + 0.12 * _site_noise.get_noise_2d(p.x * 0.02, p.y * 0.02 + 30.0)


## The butte at `p` as Kodiak stands: x its flat-topped block (0..1), whose layered cliff drops within `butte_run` m
## of the outline; y its debris apron (0..1), heaped against the side facing away from `butte_face_deg` (the bearing,
## from +x toward +z, that the bare cliff faces) and running `butte_apron` m out from the outline.
func _butte_parts(p: Vector2) -> Vector2:
	var rmin := minf(_k["butte_rx"], _k["butte_rz"])
	var inside := 1.0 - _butte(p)
	var top := smoothstep(0.0, _k["butte_run"] / rmin, inside)
	var away := (p - Vector2(_k["butte_x"], _k["butte_z"])).normalized()
	var back := smoothstep(-0.2, 0.6, -away.dot(Vector2.from_angle(deg_to_rad(_k["butte_face_deg"]))))
	var apron := pow(clampf(1.0 + inside * rmin / _k["butte_apron"], 0.0, 1.0), 1.6) * back
	return Vector2(top, apron)


## The crater floor at 0, dotted with small craters; west of the lobed front the delta climbs `front_height` m in
## steps (smoothly up the ravine) to a flat top carrying inverted channel ridges; the butte (`_butte_parts`), a
## flat-topped block with a bare layered cliff on one side and a debris apron on the other, stands `butte_height` m on
## the floor; the crater rim, of
## radius `rim_radius` with its west crest `rim_x` m off, rises `rim_height` m over `rim_width` m behind the delta,
## lowered `gap_width` m either side of the Neretva Vallis inlet due west.
func _delta(p: Vector2) -> float:
	var d := _front_foot(p.y) - p.x
	var t := d / _front_run(p.y)
	var h := _k["front_height"] * lerpf(_terraced(_wandering_benches(t, p.y)), smoothstep(0.0, 1.0, t), _ramp(p.y))
	var on_top := smoothstep(0.0, 40.0, d - _front_run(p.y))
	h += _k["channel_height"] * _channels(p) * on_top
	h += _k["top_rough"] * (_site_noise.get_noise_2d(p.x * 0.012, p.y * 0.012 + 160.0)
		+ 0.25 * _site_noise.get_noise_2d(p.x * 0.04, p.y * 0.04 + 165.0)) * on_top
	h += _k["yardang_height"] * _yardangs(p) * on_top
	var parts := _butte_parts(p)
	var butte := _k["butte_height"] * maxf(parts.x, BUTTE_APRON_TOP * parts.y)
	h += butte + _craters(p) * smoothstep(0.0, 30.0, -d) * (1.0 - _ramp(p.y)) * (1.0 - smoothstep(0.0, 2.0, butte))
	var centre := Vector2(_k["rim_radius"] - _k["rim_x"], 0.0)
	var out := p.distance_to(centre) - _k["rim_radius"]
	var gap := (1.0 - smoothstep(_k["gap_width"] * 0.5, _k["gap_width"], absf(p.y))) * (1.0 if p.x < 0.0 else 0.0)
	var crest := 0.75 + 0.25 * _site_noise.get_noise_2d(p.x * 0.003, p.y * 0.003 + 15.0)
	return h + _k["rim_height"] * smoothstep(0.0, _k["rim_width"], out) * crest * (1.0 - 0.85 * gap)


# --- colour --------------------------------------------------------------------------------------------------------

## Flat faces mix `flat_a` and `flat_b` by noise; steep faces show crisp layered bands of `steep_a` and `steep_b` every
## `band_height` m, wavering a little; each kind adds its own marks (see `KIND_COLOR_KEYS`); the landing circle's
## edge is ringed in `pad`. Alpha is 1 - frost (frost on flat faces only).
func _face_color(p: Vector3, up: float, _relief: float) -> Array:
	return _color_over(p, up, 0.0)


# As `_face_color`, for a mesh whose corners stand `spread` metres of height apart: beds thinner than that blend into
# their mean, as a few of them caught by chance would look like stains.
func _color_over(p: Vector3, up: float, spread: float) -> Array:
	var flat := Vector2(p.x, p.z)
	var blur := smoothstep(0.2, 0.7, spread / _k["band_height"])
	var scale := _k["tint_scale"]
	var c := _palette["flat_a"].lerp(_palette["flat_b"], _color_noise.get_noise_2d(p.x * scale, p.z * scale) * 0.5 + 0.5)
	var waver := 0.35 * _site_noise.get_noise_2d(p.x * 0.01, p.z * 0.01 + 60.0)
	var layered := _layers(_palette["steep_a"], _palette["steep_b"], p.y / _k["band_height"] + waver, flat, blur)
	var steep_up := _k["steep_up"]
	var level := smoothstep(steep_up - _k["steep_blend"], steep_up, up)
	var frost := _k["frost"] * level
	match _kind:
		"polar":
			var on_wall := 1.0 - smoothstep(-2.0, 0.0, p.z - _polar_foot(p.x))
			var floor_dust := (1.0 - on_wall) * (1.0 - smoothstep(_k["trough_floor"] * 0.5, _k["trough_floor"], p.z))
			c = c.lerp(_palette["trough"], floor_dust * 0.6)
			var basal := smoothstep(_k["basal_frac"] + 0.03, _k["basal_frac"], p.y / _k["trough_depth"])
			layered = layered.lerp(_palette["basal"], basal * on_wall)
			var pole_facing := smoothstep(_gentle_foot(p.x), _gentle_foot(p.x) + 40.0, p.z)
			layered = layered.lerp(c, POLE_FROST * pole_facing)
			var streak := _site_noise.get_noise_2d(p.x * _k["streak_short"], p.z * _k["streak_long"] + 300.0)
			c = c.lerp(_palette["streak"], smoothstep(0.1, 0.5, streak) * _k["streak_strength"])
			c = c.lightened(smoothstep(0.1, 0.5, -streak) * _k["streak_strength"] * 0.5)
		"caldera":
			var dike := absf(p.y - _k["dike_slope"] * (p.x - _k["dike_x"]))
			layered = layered.lerp(_palette["dike"], 1.0 - smoothstep(_k["dike_width"] * 0.35, _k["dike_width"] * 0.5, dike))
			var centre := _pit_centre()
			var out := _pit_out(flat, centre, _k["pit_radius"], 0.0) + _pit_recess(0.0, 0.0)
			var chute := _gully(_pit_s(flat, centre, _k["pit_radius"]), 0.0) \
				* smoothstep(-1.5 * _k["talus_width"], -0.5 * _k["talus_width"], out) \
				* (1.0 - smoothstep(0.8, 1.0, out / _k["wall_width"]))
			layered = layered.lightened(0.22 * chute)
			c = c.lightened(0.12 * chute)
		"canyon":
			var third := sin(p.y / _k["band_c_height"] * TAU) * 0.5 + 0.5
			layered = layered.lerp(_palette["band_c"], smoothstep(0.55, 0.9, third) * (1.0 - blur))
			var on_mound := 1.0 - smoothstep(0.97, 1.03, _mound(flat))
			var light := _layers(_palette["mound"], _palette["mound"].lightened(0.2), p.y / _k["layer_height"] + waver * 0.3,
				flat, blur)
			c = c.lerp(light.darkened(0.06), on_mound)
			layered = layered.lerp(light, on_mound)
			var slide := _slide(flat)
			var debris := _palette["slide"].darkened(0.08 * maxf(-slide.y, 0.0))
			c = c.lerp(debris, smoothstep(0.0, 0.3, slide.x))
		"delta":
			var front := _front_foot(p.z)
			var top := _k["front_height"] * (1.0 - _k["topset_frac"])
			var inclined := (p.y + _k["foreset_dip"] * (p.x - front)) / _k["band_height"]
			var butte_rise := p.y / _k["butte_height"]
			var on_butte := 1.0 - smoothstep(0.98, 1.1, _butte(flat))
			var tilt := 1.0 - smoothstep(top - 2.0, top + 2.0, p.y)
			tilt = lerpf(tilt, smoothstep(0.25, 0.32, butte_rise) * (1.0 - smoothstep(0.6, 0.67, butte_rise)), on_butte)
			var beds := lerpf(p.y / _k["band_height"], inclined, tilt)
			layered = _layers(_palette["steep_a"], _palette["steep_b"], beds + waver, flat, blur)
			var d := front - p.x
			var on_top := smoothstep(0.0, 20.0, d - _front_run(p.z))
			c = c.lerp(_palette["fan"], on_top).lerp(_palette["ridge"], _channels(flat) * on_top)
			var strata := _layers(_palette["fan"], _palette["steep_b"], p.y / _k["band_height"] + waver, flat, blur)
			c = c.lerp(strata, TOP_STRATA * on_top)
			var cell := _crack_noise.get_noise_2d(p.x, p.z) * 0.5 + 0.5
			var on_floor := 1.0 - smoothstep(-10.0, 0.0, d)
			c = c.lerp(_palette["crack"], CRACK_STRENGTH * (1.0 - smoothstep(_k["crack_width"] * 0.5, _k["crack_width"], cell)) * on_floor)
			var slab := _site_noise.get_noise_2d(p.x * _k["slab_scale"], p.z * _k["slab_scale"] + 400.0)
			var bare := 0.5 - _k["slab_cover"]
			var patch := smoothstep(0.0, 0.3, _site_noise.get_noise_2d(p.x * 0.008, p.z * 0.008 + 410.0))
			c = c.lerp(_palette["slab"], smoothstep(bare, bare + 0.08, slab) * patch * on_floor)
			var parts := _butte_parts(flat)
			var debris := parts.y * (1.0 - parts.x) * (1.0 - smoothstep(0.75, 0.8, butte_rise))
			layered = layered.lerp(c.darkened(0.06), debris)
	c = layered.lerp(c, level)
	var ring := absf(flat.distance_to(_landing) - _k["landing_flat"])
	c = c.lerp(_palette["pad"], 1.0 - smoothstep(0.0, _k["ring_width"], ring))
	var jitter := _k["jitter"] * (fposmod(sin(p.x * 12.9898 + p.z * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0)
	c = c.lightened(jitter) if jitter > 0.0 else c.darkened(-jitter)
	c.a = 1.0 - frost
	return [c, 0.0]
