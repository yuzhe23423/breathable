extends GdUnitTestSuite
## Unit tests for what a base puts up by itself (`BasePieces.fillers`: piers under the corners of floors, caps over those of
## roofs, a step outside an airlock), for its sliding doors and for how floors and roofs are turned.
##
## Covers: design/gdd/base-building.md (rules 5-10, Edge Cases); design/game-brief.md (Features item 34).

const CELL := Vector2i(2, 3)
## How deep the ground lies beyond the ledge, in metres: one that a pier alone reaches, and one that takes more.
const SHALLOW := 0.6
const DEEP := 4.0
const NEAR := 0.0001


## Level ground that lies `deep` metres lower from x = `edge` on.
class Ledge:
	extends Terrain
	var edge := INF
	var deep := 0.0

	func height_at(x: float, _z: float) -> float:
		return 0.0 if x < edge else -deep


var _tuning: Dictionary
var _ground: Ledge
var _watch: Node3D
var _base: BasePieces


func before() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/tuning.json"))


func before_test() -> void:
	_ground = Ledge.new(_tuning["world"])
	_watch = auto_free(Node3D.new())
	add_child(_watch)
	_base = auto_free(BasePieces.new())
	add_child(_base)
	_base.setup(_tuning["base"], _ground, _watch)


# Adds piece `id` to `cell`; an edge piece goes to the side of it that lies `toward`.
func _put(id: String, cell: Vector2i, toward := Vector2.ZERO) -> Dictionary:
	var at := (Vector2(cell) + Vector2.ONE * 0.5 + toward * 0.4) * _base.grid
	return _base.add(_base.snap(id, Vector3(at.x, 0.0, at.y), 0 if toward.x == 0.0 else 1))


# Where the parts `id` stand now, in order.
func _places(id: String) -> Array[String]:
	var places: Array[String] = []
	for key: String in _base.fillers:
		if key.begins_with(id + "@"):
			places.append(key.trim_prefix(id + "@"))
	places.sort()
	return places


func _body(id: String) -> AABB:
	var model: Node3D = auto_free(BakedMachines.build(id))
	return (model.get_node("Body") as MeshInstance3D).get_aabb()


func test_a_floor_alone_on_level_ground_needs_no_pier() -> void:
	# Act
	_put("foundation", CELL)

	# Assert
	assert_array(_places(BasePieces.PIER)).is_empty()


func test_floors_that_meet_share_a_pier_at_each_common_corner() -> void:
	# Act
	_put("foundation", CELL)
	_put("foundation", CELL + Vector2i.RIGHT)

	# Assert
	assert_array(_places(BasePieces.PIER)).is_equal(["3,3", "3,4"])


func test_a_wall_gets_a_pier_under_each_end() -> void:
	# Act
	_put("foundation", CELL)
	_put("wall", CELL, Vector2.UP)

	# Assert
	assert_array(_places(BasePieces.PIER)).is_equal(["2,3", "3,3"])


func test_roofs_that_meet_share_a_cap_and_one_alone_has_none() -> void:
	# Act
	_put("foundation", CELL)
	_put("roof", CELL)
	var alone := _places(BasePieces.CAP)
	_put("foundation", CELL + Vector2i.DOWN)
	_put("roof", CELL + Vector2i.DOWN)

	# Assert
	assert_array(alone).is_empty()
	assert_array(_places(BasePieces.CAP)).is_equal(["2,4", "3,4"])


func test_taking_a_piece_away_takes_its_piers_and_caps_along() -> void:
	# Arrange
	_put("foundation", CELL)
	_put("roof", CELL)
	var floor_piece := _put("foundation", CELL + Vector2i.RIGHT)
	var roof_piece := _put("roof", CELL + Vector2i.RIGHT)

	# Act
	_base.remove(roof_piece)
	_base.remove(floor_piece)

	# Assert
	assert_dict(_base.fillers).is_empty()


func test_an_airlock_gets_a_step_on_the_side_without_a_floor() -> void:
	# Arrange
	var middle := _body(BasePieces.STEP).get_center()
	for toward: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var floor_piece := _put("foundation", CELL)

		# Act
		var door := _put("airlock", CELL, toward)

		# Assert
		var steps := _places(BasePieces.STEP)
		assert_int(steps.size()).is_equal(1)
		var place: Transform3D = _base.fillers[BasePieces.STEP + "@" + steps[0]]["place"]
		var out := place * middle - Vector3(door["x"], door["y"], door["z"])
		assert_float(Vector2(out.x, out.z).normalized().dot(toward)).is_greater(0.99)
		_base.remove(door)
		_base.remove(floor_piece)
	assert_dict(_base.fillers).is_empty()


func test_an_airlock_between_two_floors_needs_no_step() -> void:
	# Act
	_put("foundation", CELL)
	_put("airlock", CELL, Vector2.DOWN)
	_put("foundation", CELL + Vector2i.DOWN)

	# Assert
	assert_array(_places(BasePieces.STEP)).is_empty()


func test_piers_reach_down_to_ground_that_drops_away() -> void:
	# Arrange
	_ground.edge = (CELL.x + 0.9) * _base.grid
	for deep: float in [SHALLOW, DEEP]:
		_ground.deep = deep

		# Act
		var tile := _put("foundation", CELL)

		# Assert
		var foot := float(tile["y"]) - BasePieces.PIER_DEEP
		if foot <= -deep:
			assert_array(_places(BasePieces.PIER)).is_empty()
		else:
			assert_array(_places(BasePieces.PIER)).is_equal(["3,3", "3,4"])
			var legs := (_base.fillers[BasePieces.PIER + "@3,3"]["legs"] as Node3D).get_child_count()
			assert_float(foot - legs * BasePieces.PIER_TALL).is_less_equal(-deep)
			assert_float(foot - (legs - 1) * BasePieces.PIER_TALL).is_greater(-deep)
		_base.remove(tile)


func test_pier_numbers_are_those_of_its_model() -> void:
	# Act
	var box := _body(BasePieces.PIER)

	# Assert
	assert_float(box.position.y).is_equal_approx(-BasePieces.PIER_DEEP, 0.001)
	assert_float(maxf(-box.position.x, box.end.x)).is_equal_approx(BasePieces.PIER_HALF, 0.001)
	assert_float(box.size.y).is_greater_equal(BasePieces.PIER_TALL)


func test_piers_and_caps_are_lit_with_the_room_and_the_doorstep_is_not() -> void:
	# Arrange
	_base.build_room(CELL, Vector2i(2, 2), false)
	var lamp: OmniLight3D = auto_free(RoomLamp.make(_tuning["base"]["lamp"], false))

	for key: String in _base.fillers:
		# Act
		var body := (_base.fillers[key]["node"] as Node3D).get_node("Body") as MeshInstance3D

		# Assert
		assert_bool(body.layers & lamp.light_cull_mask != 0).is_equal(not key.begins_with(BasePieces.STEP))


func test_door_slides_aside_when_someone_comes_near_and_shuts_behind_them() -> void:
	# Arrange
	_put("foundation", CELL)
	var entry := _put("airlock", CELL, Vector2.DOWN)
	var leaf: Node3D = (entry["node"] as Node3D).get_children().filter(
		func(child: Node) -> bool: return child.has_meta(MachineModels.DOOR_META))[0]
	var travel := float(leaf.get_meta(MachineModels.DOOR_META))
	var seconds := 1.0 / float(_tuning["base"]["door_speed"])

	# Act + Assert
	_watch.position = Vector3(entry["x"], entry["y"], float(entry["z"]) + float(_tuning["base"]["door_range"]) * 0.5)
	_base._process(seconds * 0.5)
	assert_float(leaf.position.x).is_equal_approx(travel * 0.5, NEAR)
	_base._process(seconds)
	assert_float(leaf.position.x).is_equal_approx(travel, NEAR)
	_watch.position.z += float(_tuning["base"]["door_range"]) * 2.0
	_base._process(seconds)
	assert_float(leaf.position.x).is_equal_approx(0.0, NEAR)


func test_an_open_door_leaves_room_for_the_player() -> void:
	# Arrange
	var model: Node3D = auto_free(BakedMachines.build("airlock"))
	var body := float(_tuning["player"]["body_radius"])

	for leaf: Node in model.get_children().filter(func(child: Node) -> bool: return child.has_meta(MachineModels.DOOR_META)):
		# Act
		var box := (leaf.get_node("Door") as MeshInstance3D).get_aabb()
		var travel := float(leaf.get_meta(MachineModels.DOOR_META))

		# Assert
		assert_float(box.position.x).is_less(-body)
		assert_float(box.end.x).is_greater(body)
		assert_float(box.end.x + travel).is_less(-body)


func test_floors_and_roofs_lie_in_quarter_turns_fixed_by_their_cell() -> void:
	# Arrange
	var seen := {}

	for i in 6:
		for j in 6:
			# Act
			var yaw := BasePieces.yaw_of({"id": "foundation", "cell": Vector2i(i, j)})

			# Assert
			assert_float(fposmod(yaw, PI * 0.5)).is_equal_approx(0.0, NEAR)
			assert_float(BasePieces.yaw_of({"id": "roof", "cell": Vector2i(i, j)})).is_equal(yaw)
			seen[roundi(yaw / (PI * 0.5))] = true
	assert_int(seen.size()).is_equal(4)
