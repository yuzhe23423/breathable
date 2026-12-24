extends GdUnitTestSuite
## Unit tests for the machines built offline (`BakedMachines`): what is saved, how they stand and what shows under them.
##
## Covers: design/game-brief.md (Look and references; Features item 4).

const SLOPE := 0.25
## How far, in metres, the bounds of a machine's shade may differ from those of its body.
const SHADE_SLACK := 0.08
## The most of a machine's triangles that its shade may have.
const SHADE_MOST := 0.4


## Ground that rises by `rise` for each metre toward +x.
class Slope:
	extends Terrain
	var rise := 0.0

	func _init(world: Dictionary, metres_up: float) -> void:
		super(world)
		rise = metres_up

	func height_at(x: float, _z: float) -> float:
		return x * rise


var _world: Dictionary


func before() -> void:
	_world = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/tuning.json"))["world"]


func _slope(rise: float) -> Slope:
	return Slope.new(_world, rise)


func test_every_baked_machine_has_its_model_and_mask() -> void:
	for id in BakedMachines.IDS:
		# Act
		var model: Node3D = auto_free(BakedMachines.build(id))

		# Assert
		assert_bool(ResourceLoader.exists("%s/%s_mask.png" % [BakedMachines.FOLDER, id])).is_true()
		assert_object(model.get_node_or_null("Body")).is_not_null()


func test_fans_and_status_lights_are_marked_for_the_game() -> void:
	# Arrange
	var fans := {"heater": 1, "o2gen": 2}
	for id: String in fans:
		# Act
		var model: Node3D = auto_free(BakedMachines.build(id))
		var spins := model.get_children().filter(func(child: Node) -> bool: return child.has_meta(MachineModels.SPIN_META))
		var lights := model.get_children().filter(func(child: Node) -> bool: return child.has_meta(MachineModels.BLINK_META))

		# Assert
		assert_int(spins.size()).is_equal(fans[id])
		assert_int(lights.size()).is_equal(1)


func test_machine_without_a_wide_base_stands_on_its_middle() -> void:
	# Act
	var footing := BakedMachines.footing("smelter", Vector2(2.0, 0.0), _slope(SLOPE))

	# Assert
	assert_vector(footing).is_equal(Vector2(2.0 * SLOPE, 0.0))


func test_machine_on_a_slope_stands_on_the_highest_ground_under_it() -> void:
	# Arrange
	var reach := BakedMachines.STANDS_OVER["o2gen"]

	# Act
	var footing := BakedMachines.footing("o2gen", Vector2.ZERO, _slope(SLOPE))

	# Assert
	assert_float(footing.x).is_equal_approx(reach * SLOPE, 0.0001)
	assert_float(footing.y).is_equal_approx(2.0 * reach * SLOPE, 0.0001)


func test_machine_is_never_raised_more_than_the_most() -> void:
	# Act
	var footing := BakedMachines.footing("shelter", Vector2.ZERO, _slope(1.0))

	# Assert
	assert_float(footing.x).is_equal_approx(BakedMachines.LIFT_MOST, 0.0001)


func test_legs_show_only_where_the_ground_falls_away() -> void:
	# Arrange
	var model: Node3D = auto_free(BakedMachines.build("o2gen"))
	var under := model.get_node(BakedMachines.UNDER) as Node3D

	# Act + Assert
	assert_bool(under.visible).is_false()
	BakedMachines.show_under(model, 0.3)
	assert_bool(under.visible).is_true()
	BakedMachines.show_under(model, 0.0)
	assert_bool(under.visible).is_false()


func test_shadows_come_from_a_plainer_shape_the_size_of_the_machine() -> void:
	for id in BakedMachines.IDS:
		# Act
		var model: Node3D = auto_free(BakedMachines.build(id))
		var body := model.get_node("Body") as MeshInstance3D
		var shade := model.get_node(BakedMachines.SHADE) as MeshInstance3D

		# Assert
		assert_int(body.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		assert_int(shade.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		assert_float(float(_triangles(shade))).is_less(_triangles(body) * SHADE_MOST)
		assert_vector(shade.get_aabb().size).is_equal_approx(body.get_aabb().size, Vector3.ONE * SHADE_SLACK)
		assert_vector(shade.get_aabb().get_center()).is_equal_approx(body.get_aabb().get_center(), Vector3.ONE * SHADE_SLACK)


func test_ghost_of_a_machine_never_shows_its_shade() -> void:
	# Arrange
	var glass: StandardMaterial3D = auto_free(StandardMaterial3D.new())
	for id in BakedMachines.IDS:
		# Act
		var ghost: Node3D = auto_free(MachineModels.build(id, glass))

		# Assert
		assert_bool((ghost.get_node(BakedMachines.SHADE) as MeshInstance3D).visible).is_false()
		assert_bool((ghost.get_node("Body") as MeshInstance3D).visible).is_true()


func _triangles(node: MeshInstance3D) -> int:
	@warning_ignore("integer_division")
	return (node.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
