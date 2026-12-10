class_name RockScatter
extends Node3D
## Loose rocks and boulders strewn over the ground (`world.rocks`): each `sets` entry scatters small
## stones and a few larger boulders over its area (the crater floor, the open highlands, one region, or
## `paths`: either side of the regions' passes, out to `path_spread` past their clearance),
## sized and coloured by the set, as one MultiMeshInstance3D per rock shape. They are look only, with no
## collision (the player walks on `Terrain.height_at`), and none lies within its clearance of the
## habitat, a deposit, a resource node or the basin, on a rim gap's floor or in a region's pass;
## boulders also keep off every deposit area (the habitat's ring included) and out of the band just
## outside the rim where machines are built. Each rock darkens toward its underside (`underside_dark`).
##
## Implements: design/game-brief.md (Features 24, Look and references), story 025.

const KEYS: Array[String] = ["habitat_clear", "deposit_clear", "node_clear", "gap_open", "pass_clear", "machine_band",
	"shapes", "segments", "rings", "jitter", "tilt", "stretch", "roughness", "tries", "path_spread", "underside_dark", "sets"]
const SET_KEYS: Array[String] = ["area", "count", "size", "boulders", "boulder_size", "squash", "sink", "max_slope", "colors"]
const SLOPE_PROBE := 0.75

var _cfg: Dictionary
var _world: Dictionary
var _regions: Array
var _terrain: Terrain
var _rng: RandomNumberGenerator
## Keep-clear circles as (x, z, radius).
var _clear: Array[Vector3] = []
## Keep-clear circles for boulders only (the deposit areas), as (x, z, radius).
var _boulder_clear: Array[Vector3] = []


## Scatters every set. `cfg` is the `world.rocks` block, `world` and `deposits` the matching tuning
## blocks, `nodes` and `placed` the resource nodes' and deposits' ground positions; draws only from `rng`
## (the look-only generator).
func setup(cfg: Dictionary, world: Dictionary, deposits: Dictionary, nodes: PackedVector2Array, placed: PackedVector2Array,
		terrain: Terrain, rng: RandomNumberGenerator) -> void:
	_cfg = cfg
	_world = world
	_regions = world["regions"]
	_terrain = terrain
	_rng = rng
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
	var shapes: Array[ArrayMesh] = []
	for k in int(cfg["shapes"]):
		shapes.append(_rock_mesh())
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = cfg["roughness"]
	for entry: Dictionary in cfg["sets"]:
		_scatter_set(entry, shapes, material)


## A lumpy low-poly rock about 1 m across: a coarse sphere whose corners are pushed in or out by up to
## `jitter`, shaded flat, its vertex colour darkening toward the bottom.
func _rock_mesh() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = int(_cfg["segments"])
	sphere.rings = int(_cfg["rings"])
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var moved := {}
	for i in verts.size():
		var key := verts[i].snapped(Vector3.ONE * 0.001)
		if not moved.has(key):
			moved[key] = verts[i] * (1.0 + _rng.randf_range(-1.0, 1.0) * float(_cfg["jitter"]))
		verts[i] = moved[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var dark: float = _cfg["underside_dark"]
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		st.set_color(Color.WHITE.darkened(dark * (1.0 - smoothstep(-0.5, 0.25, verts[i].y))))
		st.add_vertex(verts[i])
	st.generate_normals()
	return st.commit()


func _scatter_set(entry: Dictionary, shapes: Array[ArrayMesh], material: Material) -> void:
	var placed: Array[Transform3D] = []
	var tints: Array[Color] = []
	var kinds := PackedInt32Array()
	var count := int(entry["count"])
	var palette: Array = entry["colors"]
	var stretch: Array = _cfg["stretch"]
	for k in count + int(entry["boulders"]):
		var boulder := k >= count
		var at := _spot(entry, boulder)
		if not at.is_finite():
			continue
		var span: Array = entry["boulder_size"] if boulder else entry["size"]
		var across := lerpf(span[0], span[1], _rng.randf())
		var tall := across * float(entry["squash"])
		var tilt := Basis(Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU), _rng.randf() * float(_cfg["tilt"]))
		var form := tilt * Basis(Vector3.UP, _rng.randf() * TAU) \
			* Basis.from_scale(Vector3(across * _rng.randf_range(stretch[0], stretch[1]), tall, across))
		placed.append(Transform3D(form, Vector3(at.x, _terrain.height_at(at.x, at.y) - tall * float(entry["sink"]), at.y)))
		tints.append(Color(palette[_rng.randi() % palette.size()]))
		kinds.append(_rng.randi() % shapes.size())
	for s in shapes.size():
		var picks: Array[int] = []
		for k in kinds.size():
			if kinds[k] == s:
				picks.append(k)
		if picks.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shapes[s]
		mm.instance_count = picks.size()
		for k in picks.size():
			mm.set_instance_transform(k, placed[picks[k]])
			mm.set_instance_color(k, tints[picks[k]])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mm
		instance.material_override = material
		add_child(instance)


## A random spot in the set's area that `_fits`, or Vector2.INF after `tries` misses.
func _spot(entry: Dictionary, boulder: bool) -> Vector2:
	var area: String = entry["area"]
	var centre := Vector2.ZERO
	var radius: float = _world["boundary"]["radius"]
	var index := -1
	if area == "crater":
		radius = _world["rim_end"]
	elif area != "highlands":
		for k in _regions.size():
			if _regions[k]["id"] == area:
				index = k
		centre = Vector2(_regions[index]["cap_x"], _regions[index]["cap_z"])
		radius = _regions[index]["cap_radius"]
	for t in int(_cfg["tries"]):
		var p := _beside_path() if area == "paths" else centre + Vector2.from_angle(_rng.randf() * TAU) * radius * sqrt(_rng.randf())
		if _in_area(p, area, index) and _fits(p, entry, boulder):
			return p
	return Vector2.INF


## A random spot beside a random region's pass, from the rim to the pass's end, just outside its clearance.
func _beside_path() -> Vector2:
	var region: Dictionary = _regions[_rng.randi() % _regions.size()]
	var dir := Vector2(region["cap_x"], region["cap_z"]).normalized()
	var along := _rng.randf_range(_world["rim_start"], region["pass_end"])
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var out := float(region["pass_half_width"]) + float(_cfg["pass_clear"]) + _rng.randf() * float(_cfg["path_spread"])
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
	return 1.0 - _normal_at(p).y <= float(entry["max_slope"])


func _normal_at(p: Vector2) -> Vector3:
	var dx := _terrain.height_at(p.x - SLOPE_PROBE, p.y) - _terrain.height_at(p.x + SLOPE_PROBE, p.y)
	var dz := _terrain.height_at(p.x, p.y - SLOPE_PROBE) - _terrain.height_at(p.x, p.y + SLOPE_PROBE)
	return Vector3(dx, 2.0 * SLOPE_PROBE, dz).normalized()
