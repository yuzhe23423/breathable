extends GdUnitTestSuite
## Unit tests for the ground machines take up (`Machines`): the square they keep free and the square that must be level.
##
## Covers: design/game-brief.md (Features item 4).

## A machine's foot is what reaches down to within this many metres of the ground; it may stick out of the footprint by this many,
## and its corners may lie this far from the circle its height is taken from.
const FOOT_HIGH := 0.05
const FOOT_SLACK := 0.03
const CIRCLE_SLACK := 0.2

var _recipes: Array
var _grid: float


func before() -> void:
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/tuning.json"))
	_recipes = tuning["recipes"]["list"]
	_grid = tuning["placement"]["grid"]


# The corners of machine `id` that are down on the ground, seen from above.
func _foot(id: String) -> PackedVector2Array:
	var model: Node3D = auto_free(BakedMachines.build(id))
	var foot := PackedVector2Array()
	for corner: Vector3 in (model.get_node("Body") as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if corner.y < FOOT_HIGH:
			foot.append(Vector2(corner.x, corner.z))
	return foot


func test_every_machine_stands_on_its_footprint_and_is_raised_by_the_ground_under_its_corners() -> void:
	# Arrange
	var machines := Machines.new(_recipes, _grid)

	for id: String in BakedMachines.STANDS_OVER:
		# Act
		var out := 0.0
		var reach := 0.0
		for corner in _foot(id):
			out = maxf(out, maxf(absf(corner.x), absf(corner.y)))
			reach = maxf(reach, corner.length())

		# Assert
		assert_float(out).override_failure_message("%s stands %.3f m out, its footprint is %.3f m" % [id, out, machines.size_of(id) * 0.5]) \
			.is_less_equal(machines.size_of(id) * 0.5 + FOOT_SLACK)
		assert_float(reach).override_failure_message("%s stands on ground up to %.3f m off, STANDS_OVER says %.3f" % [id, reach, BakedMachines.STANDS_OVER[id]]) \
			.is_equal_approx(BakedMachines.STANDS_OVER[id], CIRCLE_SLACK)


func test_nearest_free_spot_by_a_shelter_is_clear_of_its_deck() -> void:
	# Arrange
	var machines := Machines.new(_recipes, _grid)
	machines.add("shelter", 0.0, 0.0)
	var nearest := 0.0

	# Act
	while machines.overlaps("heater", Vector2(nearest, 0.0)):
		nearest += _grid

	# Assert
	assert_float(nearest - BakedMachines.STANDS_OVER["heater"]).is_greater_equal(BakedMachines.STANDS_OVER["shelter"])


func test_level_ground_is_the_footprint_unless_the_recipe_says_less() -> void:
	# Arrange
	var machines := Machines.new([{"id": "plain", "footprint": 2.0}, {"id": "decked", "footprint": 4.5, "level": 3.0}], 2.0)

	# Assert
	assert_float(machines.level_of("plain")).is_equal(4.0)
	assert_float(machines.level_of("decked")).is_equal(6.0)
	assert_float(machines.size_of("decked")).is_equal(9.0)
