extends GdUnitTestSuite
## The rebuilt item models (ItemModel) for the menu icons: each stands on the ground at about item size, draws in a
## few merged meshes, and its glowing parts use the self-lit material.

## Rebuilt items, each with its `items` colour from tuning.json.
const TYPES := {
	"boots": "#e0742a",
	"tank": "#e8e4dc",
	"methalox": "#9fd8ff",
	"iron_plate": "#a3adb8",
	"co2": "#c9d3dc",
	"biomass": "#5ea84a",
	"al_sheet": "#cfcfdc",
	"seal": "#3d3d46",
	"solar_cell": "#2b4c9a",
	"ptank": "#e8e4dc",
	"o2_canister": "#9fd8ff",
	"atmo_core": "#7fe8ff",
	"brick": "#a8644a",
	"circuit": "#2f8f55",
	"fabricator_kit": "#e8e4dc",
	"fertiliser": "#d9cf9a",
	"glass_panel": "#6fd6c0",
	"heavy_tank": "#e8e4dc",
	"jetpack": "#5d5e66",
	"motor": "#5d6b7a",
	"nozzle": "#8a8f99",
	"nutrient_pack": "#c8ccd2",
	"rack": "#e0742a",
	"reactor": "#7dffb0",
	"sulfur_concrete": "#c4a46a",
	"wire": "#d9773a",
	"polymer": "#e8e0c0",
	"paste": "#b9c46a",
	"basalt_fibre": "#4a4650",
	"clay_soil": "#8a5a3c",
}
## Items with a glowing band, light, screen or core.
const GLOWING := ["tank", "co2", "solar_cell", "o2_canister", "atmo_core", "fabricator_kit", "heavy_tank", "jetpack",
	"motor", "nutrient_pack", "reactor"]
const MAX_DRAWS := 3
## How far below the ground a part may reach.
const SINK := 0.02
## The most an item may reach out from its centre line, and the tallest it may be.
const MAX_REACH := 0.9
const MAX_HEIGHT := 1.6


func _build(id: String) -> Node3D:
	return auto_free(ItemModel.build(id, Color(TYPES[id]))) as Node3D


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


func test_builds_every_rebuilt_item_and_no_other() -> void:
	# Act / Assert
	for id: String in TYPES:
		assert_bool(ItemModel.builds(id)).is_true()
	assert_bool(ItemModel.builds("smelter")).is_false()


func test_each_item_draws_in_a_few_merged_meshes() -> void:
	for id: String in TYPES:
		# Act
		var meshes := _meshes(_build(id))

		# Assert
		assert_int(meshes.size()).is_between(1, MAX_DRAWS)
		for mesh in meshes:
			assert_int(mesh.mesh.get_surface_count()).is_equal(1)


func test_each_item_stands_on_the_ground_at_item_size() -> void:
	for id: String in TYPES:
		# Act
		var box := _bounds(_build(id))

		# Assert
		assert_float(box.position.y).is_greater_equal(-SINK)
		assert_float(box.end.y).is_less_equal(MAX_HEIGHT)
		for corner: float in [box.position.x, box.end.x, box.position.z, box.end.z]:
			assert_float(absf(corner)).is_less_equal(MAX_REACH)


func test_glowing_parts_use_the_self_lit_material() -> void:
	for id: String in GLOWING:
		# Act
		var glow := _build(id).get_node_or_null(^"glow") as MeshInstance3D

		# Assert
		assert_object(glow).is_not_null()
		assert_object(glow.material_override).is_instanceof(ShaderMaterial)


func test_items_share_one_kept_material_per_class_so_no_icon_recompiles_a_shader() -> void:
	# Arrange
	var first := {}
	for id: String in TYPES:
		var model := ItemModel.build(id, Color(str(TYPES[id])))
		for mesh: MeshInstance3D in model.get_children():
			if not first.has(mesh.name):
				first[mesh.name] = mesh.material_override.get_instance_id()
		model.free()

	# Act / Assert
	for id: String in TYPES:
		for mesh: MeshInstance3D in _build(id).get_children():
			assert_int(mesh.material_override.get_instance_id()).is_equal(first[mesh.name])
