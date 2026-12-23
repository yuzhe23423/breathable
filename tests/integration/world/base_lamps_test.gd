extends GdUnitTestSuite
## The lamps of a base: rooms are lit where they have a roof, however pieces come and go.

const TUNING_PATH := "res://src/data/tuning.json"
const CORNER := Vector2i(2, 3)
const SIZE := Vector2i(4, 3)

var _base: BasePieces


func before_test() -> void:
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	_base = auto_free(BasePieces.new())
	add_child(_base)
	_base.setup(tuning["base"], Terrain.new(tuning["world"]), auto_free(Node3D.new()))
	_base.build_room(CORNER, SIZE, false)


func _lamps() -> Array[Node]:
	return _base.get_children().filter(func(child: Node) -> bool: return child is OmniLight3D and not child.is_queued_for_deletion())


func test_a_room_gets_a_lamp_for_every_share_of_its_roof() -> void:
	# Act
	var lamps := _lamps()

	# Assert
	var roofs := _base.list.filter(func(entry: Dictionary) -> bool: return entry["id"] == "roof")
	assert_int(roofs.size()).is_equal(SIZE.x * SIZE.y)
	assert_int(lamps.size()).is_equal(2)
	var inside := Rect2(Vector2(CORNER) * _base.grid, Vector2(SIZE) * _base.grid)
	for lamp: OmniLight3D in lamps:
		assert_bool(inside.has_point(Vector2(lamp.position.x, lamp.position.z))).is_true()
		assert_float(lamp.position.y).is_greater(float(roofs[0]["y"]))


func test_a_room_that_loses_its_roof_goes_dark() -> void:
	# Act
	for entry: Dictionary in _base.list.duplicate():
		if entry["id"] == "roof":
			_base.remove(entry)

	# Assert
	assert_array(_lamps()).is_empty()
