class_name RockScatter
extends Node3D
## Loose rocks and boulders strewn over the ground (`world.rocks`): each `sets` entry scatters
## stones and a few larger boulders over its area (the crater floor, the open highlands, one region, or
## `paths`: either side of the regions' passes, out to `path_spread` past their clearance),
## sized and coloured by the set, and `fallen` drops blocks of the cliffs' own rock at their feet. They are look only,
## with no collision (the player walks on `Terrain.height_at`), and none lies within its clearance of the
## pod, a deposit, a resource node or the basin, on a rim gap's floor or in a region's pass;
## boulders also keep off every deposit area (the pod's ring included) and out of the band just
## outside the rim where machines are built. The smallest stones are not placed here: `StoneField` stands them round
## the camera.
##
## The rocks are gathered by patch of ground and by size (`RockPatches`), worked out on the worker threads the first time
## and kept on disk (`BakeCache`).
##
## Implements: design/game-brief.md (Features 24, Look and references), story 025.

const KEYS: Array[String] = ["habitat_clear", "deposit_clear", "node_clear", "gap_open", "pass_clear", "machine_band",
	"tilt", "stretch", "tries", "path_spread", "fallen", "sets"]
const SET_KEYS: Array[String] = ["area", "count", "size", "boulders", "boulder_size", "squash", "sink", "max_slope", "colors"]
## Keys of the `fallen` block: how many blocks lie at the cliffs' feet, their size across, how far out they roll and how
## deep they sit.
const FALLEN_KEYS: Array[String] = ["count", "size", "reach", "sink"]
const SLOPE_PROBE := 0.75
const BAKED_BY: Array[String] = ["res://src/world/rock_scatter.gd", "res://src/look/rock_patches.gd", "res://src/look/rock_rows.gd",
	"res://src/look/rock_shapes.gd"]

var _cfg: Dictionary
var _world: Dictionary
var _regions: Array
var _terrain: Terrain
## Keep-clear circles as (x, z, radius).
var _clear: Array[Vector3] = []
## Keep-clear circles for boulders only (the deposit areas), as (x, z, radius).
var _boulder_clear: Array[Vector3] = []


## Scatters every set. `cfg` is the `world.rocks` block, `world` and `deposits` the matching tuning
## blocks, `nodes` and `placed` the resource nodes' and deposits' ground positions; takes one draw from `rng`
## (the look-only generator).
func setup(cfg: Dictionary, world: Dictionary, deposits: Dictionary, nodes: PackedVector2Array, placed: PackedVector2Array,
		terrain: Terrain, rng: RandomNumberGenerator) -> void:
	_cfg = cfg
	_world = world
	_regions = world["regions"]
	_terrain = terrain
	var deposit_clear: float = cfg["deposit_clear"]
	_clear.append(Vector3(0.0, 0.0, cfg["habitat_clear"]))
	for entry: Dictionary in deposits["fixed"]:
		_clear.append(Vector3(entry["x"], entry["z"], deposit_clear))
	for at in placed:
		_clear.append(Vector3(at.x, at.y, deposit_clear))
	for area: Dictionary in deposits["areas"] + [deposits["ring"]]:
		_boulder_clear.append(Vector3(area["x"], area["z"], float(area["radius"]) + deposit_clear))
	for at in nodes:
		_clear.append(Vector3(at.x, at.y, cfg["node_clear"]))
	_clear.append(Vector3(world["basin"]["x"], world["basin"]["z"], world["basin"]["radius"]))
	var rock_seed := rng.randi()
	# The fallen blocks are kept in the ground's tone, so what it makes of a colour is part of the key.
	var tone := Surfaces.ground_tone(Color(0.7, 0.4, 0.2))
	var made_for := terrain.bake_key([_clear, _boulder_clear, rock_seed, tone], BAKED_BY)
	var baked: Variant = BakeCache.fetch("rocks-home", made_for)
	if baked == null:
		baked = _strew(rock_seed)
		BakeCache.store("rocks-home", made_for, baked)
	RockPatches.stand(self, baked)


# Every rock of every set and the fallen blocks, as `RockPatches.rows` gives them.
func _strew(rock_seed: int) -> Array:
	var sets: Array = _cfg["sets"]
	var heaps: Array[RockPatches] = []
	for k in sets.size() + 1:
		heaps.append(RockPatches.new())
	var job := func(k: int) -> void:
		var gen := RandomNumberGenerator.new()
		gen.seed = rock_seed + k
		if k < sets.size():
			_scatter_set(sets[k], gen, heaps[k])
		else:
			_drop_fallen(_cfg["fallen"], gen, heaps[k])
	BakeCache.for_each(heaps.size(), job)
	for k in range(1, heaps.size()):
		heaps[0].join(heaps[k])
	return heaps[0].rows()


func _scatter_set(entry: Dictionary, gen: RandomNumberGenerator, heap: RockPatches) -> void:
	var count := int(entry["count"])
	var colors: Array[Color] = []
	for color: String in entry["colors"]:
		colors.append(Color(color))
	for k in count + int(entry["boulders"]):
		var boulder := k >= count
		var at := _spot(entry, boulder, gen)
		if not at.is_finite():
			continue
		var span: Array = entry["boulder_size"] if boulder else entry["size"]
		var across := lerpf(float(span[0]), float(span[1]), pow(gen.randf(), 2.2))
		var tall := across * float(entry["squash"]) * gen.randf_range(0.8, 1.35)
		var tint := colors[gen.randi() % colors.size()]
		# Now and then a paler one, dusted or freshly broken.
		tint = tint.lightened(gen.randf_range(0.08, 0.20) if gen.randf() < 0.2 else gen.randf_range(0.0, 0.06))
		_put(at, across, tall, float(entry["sink"]), tint, gen, heap)


# Blocks of the cliffs' own rock at their feet: most lie close in, the big ones closest.
func _drop_fallen(cfg: Dictionary, gen: RandomNumberGenerator, heap: RockPatches) -> void:
	var feet := _terrain.feet
	if feet.is_empty():
		return
	var span: Array = cfg["size"]
	for k in int(cfg["count"]):
		var foot := feet[gen.randi() % feet.size()]
		var big := pow(gen.randf(), 3.2)
		var across := lerpf(float(span[0]), float(span[1]), big)
		var out := Vector2.from_angle(foot.z + gen.randf_range(-0.6, 0.6)) * float(cfg["reach"]) * absf(gen.randfn(0.0, 0.5)) * (1.2 - big)
		var at := Vector2(foot.x, foot.y) + out
		if not _is_clear(at, across > RockPatches.ACROSS[1]) or _normal_at(at).y < 0.7:
			continue
		var tint := Surfaces.ground_tone(_terrain.face_look(Vector3(foot.x, 0.0, foot.y), Terrain.ROCK_UP, 0.0)[0] as Color)
		tint = tint.lightened(gen.randf_range(0.0, 0.14)) if gen.randf() < 0.7 else tint.darkened(gen.randf_range(0.0, 0.18))
		_put(at, across, across * gen.randf_range(0.55, 0.95), float(cfg["sink"]), Color(tint, 1.0), gen, heap)


# Adds a rock `across` metres wide and `tall` metres high to `heap`, `sink` of its height in the ground at `at`.
func _put(at: Vector2, across: float, tall: float, sink: float, tint: Color, gen: RandomNumberGenerator, heap: RockPatches) -> void:
	var stretch: Array = _cfg["stretch"]
	var tilt := Basis(Vector3.RIGHT.rotated(Vector3.UP, gen.randf() * TAU), gen.randf() * float(_cfg["tilt"]))
	var form := tilt * Basis(Vector3.UP, gen.randf() * TAU) \
		* Basis.from_scale(Vector3(across * gen.randf_range(float(stretch[0]), float(stretch[1])), tall, across))
	var ground := _terrain.height_at(at.x, at.y)
	var lift := tall * (0.42 - sink)
	var dust: Color = _terrain.face_look(Vector3(at.x, ground, at.y), 1.0, 0.0)[0]
	heap.add(Transform3D(form, Vector3(at.x, ground + lift, at.y)), across, gen.randi(), tint, dust, -lift)


## A random spot in the set's area that `_fits`, or Vector2.INF after `tries` misses.
func _spot(entry: Dictionary, boulder: bool, gen: RandomNumberGenerator) -> Vector2:
	var area: String = entry["area"]
	var centre := Vector2.ZERO
	var radius: float = _world["boundary"]["radius"]
	var index := -1
	if area == "crater":
		radius = _world["rim_end"]
	elif area != "highlands":
		for k in _regions.size():
			if String(_regions[k]["id"]) == area:
				index = k
		centre = Vector2(_regions[index]["cap_x"], _regions[index]["cap_z"])
		radius = _regions[index]["cap_radius"]
	for t in int(_cfg["tries"]):
		var p := _beside_path(gen) if area == "paths" else centre + Vector2.from_angle(gen.randf() * TAU) * radius * sqrt(gen.randf())
		if _in_area(p, area, index) and _fits(p, entry, boulder):
			return p
	return Vector2.INF


## A random spot beside a random region's pass, from the rim to the pass's end, just outside its clearance.
func _beside_path(gen: RandomNumberGenerator) -> Vector2:
	var region: Dictionary = _regions[gen.randi() % _regions.size()]
	var dir := Vector2(region["cap_x"], region["cap_z"]).normalized()
	var along := gen.randf_range(_world["rim_start"], region["pass_end"])
	var side := 1.0 if gen.randf() < 0.5 else -1.0
	var out := float(region["pass_half_width"]) + float(_cfg["pass_clear"]) + gen.randf() * float(_cfg["path_spread"])
	return dir * along + Vector2(-dir.y, dir.x) * side * out


func _in_area(p: Vector2, area: String, index: int) -> bool:
	match area:
		"paths":
			return true
		"crater":
			return _terrain.inside_rim(p)
		"highlands":
			if _terrain.inside_rim(p):
				return false
			for k in _regions.size():
				if _terrain.region_weight_at(k, p) > 0.0:
					return false
			return true
	return _terrain.region_weight_at(index, p) >= 0.5


func _fits(p: Vector2, entry: Dictionary, boulder: bool) -> bool:
	return _is_clear(p, boulder) and 1.0 - _normal_at(p).y <= float(entry["max_slope"])


# True where no keep-clear circle, rim gap or pass is in the way at `p`.
func _is_clear(p: Vector2, boulder: bool) -> bool:
	for c: Vector3 in _clear + (_boulder_clear if boulder else [] as Array[Vector3]):
		if p.distance_to(Vector2(c.x, c.y)) < c.z:
			return false
	var r := p.length()
	var rim_end: float = _world["rim_end"]
	var wobble: float = _world["rim_shape"]["radius_wobble"]
	if r > float(_world["rim_start"]) and r < rim_end + wobble + float(_world["highlands"]["fall"]) \
			and _terrain.rim_open_at(p) > float(_cfg["gap_open"]):
		return false
	if boulder and r > rim_end and r < rim_end + wobble + float(_cfg["machine_band"]):
		return false
	for region: Dictionary in _regions:
		var dir := Vector2(region["cap_x"], region["cap_z"]).normalized()
		var along := p.dot(dir)
		if along > float(_world["rim_start"]) and along < float(region["pass_end"]) \
				and absf(dir.cross(p)) < float(region["pass_half_width"]) + float(_cfg["pass_clear"]):
			return false
	return true


func _normal_at(p: Vector2) -> Vector3:
	var dx := _terrain.height_at(p.x - SLOPE_PROBE, p.y) - _terrain.height_at(p.x + SLOPE_PROBE, p.y)
	var dz := _terrain.height_at(p.x, p.y - SLOPE_PROBE) - _terrain.height_at(p.x, p.y + SLOPE_PROBE)
	return Vector3(dx, 2.0 * SLOPE_PROBE, dz).normalized()
