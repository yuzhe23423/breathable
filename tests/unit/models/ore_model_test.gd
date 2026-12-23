extends GdUnitTestSuite
## The rebuilt deposit models (OreModel): each stands on the ground inside its mining radius, draws in a few merged
## meshes, and looks the same for the same seed but different for another.

## Every deposit type, each with its `deposits.types` colours and pick radius from tuning.json.
const TYPES := {
	"ice": {"color": "#bfe3f2", "accent": "#eef6ff", "radius": 1.0},
	"iron": {"color": "#b5502c", "accent": "#ff6a28", "radius": 1.1},
	"deep_ice": {"color": "#1f5bd8", "accent": "#3a2e28", "radius": 1.0},
	"hematite": {"color": "#5b3934", "accent": "#94504a", "radius": 1.0},
	"sulfate": {"color": "#e6ddb4", "accent": "#f7f3e2", "radius": 1.0},
	"rock": {"color": "#7d736c", "accent": "#4f4640", "radius": 1.0},
	"sulfur": {"color": "#ecd13c", "accent": "#d9cfb8", "radius": 0.9},
	"basalt": {"color": "#2d2a2b", "accent": "#6a605a", "radius": 1.0},
	"al_ore": {"color": "#a59eba", "accent": "#e6e2f2", "radius": 1.0},
	"dry_ice": {"color": "#dbe7f2", "accent": "#f8fcff", "radius": 1.1},
	"perchlorate": {"color": "#f0cdd6", "accent": "#fbf6f4", "radius": 1.0},
	"silica_sand": {"color": "#e3cfa2", "accent": "#f6ecd2", "radius": 1.1},
	"clay": {"color": "#9ba68f", "accent": "#bcc5ae", "radius": 1.1},
}
const MAX_DRAWS := 3
## A part may sink this far below the ground it stands on (crystals and blocks are planted, not stood on it).
const SINK := 0.2
## The lowest a deposit's top may be.
const MIN_TOP := 0.3


func _build(type: String, rng_seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var cfg: Dictionary = TYPES[type]
	return auto_free(OreModel.build(type, Color(cfg["color"]), Color(cfg["accent"]), rng)) as Node3D


func _meshes(root: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in root.get_children():
		if child is MeshInstance3D:
			out.append(child)
	return out


func _bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mesh in _meshes(root):
		var aabb := mesh.transform * mesh.mesh.get_aabb()
		box = aabb if first else box.merge(aabb)
		first = false
	return box


func _corners(root: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mesh in _meshes(root):
		out.append_array(mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	return out


func test_every_deposit_type_in_the_tuning_has_a_builder() -> void:
	# Arrange
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/tuning.json"))

	# Act
	var types: Array = tuning["deposits"]["types"].keys()

	# Assert
	assert_array(types).contains_exactly_in_any_order(OreModel.TYPES)
	assert_array(types).contains_exactly_in_any_order(TYPES.keys())


func test_each_type_draws_in_a_few_merged_meshes() -> void:
	for type: String in TYPES:
		# Act
		var meshes := _meshes(_build(type, 1))

		# Assert
		assert_int(meshes.size()).is_between(1, MAX_DRAWS)
		for mesh in meshes:
			assert_int(mesh.mesh.get_surface_count()).is_equal(1)


func test_each_type_stands_on_the_ground_inside_its_mining_radius() -> void:
	for type: String in TYPES:
		# Act
		var box := _bounds(_build(type, 7))
		var radius: float = TYPES[type]["radius"]

		# Assert
		assert_float(box.position.y).is_greater_equal(-SINK)
		assert_float(box.end.y).is_greater(MIN_TOP)
		for corner: float in [box.position.x, box.end.x, box.position.z, box.end.z]:
			assert_float(absf(corner)).is_less_equal(radius)


func test_same_seed_builds_the_same_model_and_another_seed_a_different_one() -> void:
	for type: String in TYPES:
		# Act
		var a := _corners(_build(type, 3))
		var b := _corners(_build(type, 3))
		var c := _corners(_build(type, 4))

		# Assert
		assert_bool(b == a).override_failure_message("%s: the second build with one seed differs" % type).is_true()
		assert_bool(c == a).override_failure_message("%s: two seeds built the same model" % type).is_false()
