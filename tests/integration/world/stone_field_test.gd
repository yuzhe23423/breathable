extends GdUnitTestSuite
## The loose stones round the camera: each stands in the ground with part of its height under it, none stands on ground
## that is built on, they follow the camera, and building something clears the ground under it.

const TUNING_PATH := "res://src/data/tuning.json"
const FLAT_RADIUS := 300.0
const EYE := Vector3(60.0, 1.7, 40.0)
const MOVED := Vector3(160.0, 1.7, -120.0)
## A circle (x, z, radius) that is built on.
const BUILT := Vector3(62.0, 44.0, 5.0)
const LONGEST_WAIT := 900

var _tuning: Dictionary
var _camera: Camera3D
var _claims: Array[Vector3] = []
## How often the field asked what is built.
var _asked := 0


func before() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func before_test() -> void:
	_claims = []


## A field on level ground with the camera at `EYE`, once every stone in reach stands.
func _field() -> StoneField:
	_camera = auto_free(Camera3D.new())
	add_child(_camera)
	_camera.position = EYE
	_camera.current = true
	var field: StoneField = auto_free(StoneField.new())
	add_child(field)
	field.setup(FlatTerrain.new(_tuning["world"], FLAT_RADIUS), SiteFrame.flat(), func(_area: Rect2) -> Array[Vector3]:
		_asked += 1
		return _claims)
	await _settle(field)
	return field


func _settle(field: StoneField) -> void:
	for i in LONGEST_WAIT:
		await get_tree().process_frame
		if field._waiting.is_empty():
			return


## Every stone standing now: [where its middle is, the lowest and the highest point of its shape].
func _standing(field: StoneField) -> Array[Array]:
	var out: Array[Array] = []
	for node: MultiMeshInstance3D in field.find_children("*", "MultiMeshInstance3D", true, false):
		if node.get_parent().is_queued_for_deletion() or not node.is_visible_in_tree():
			continue
		var rows := node.multimesh.buffer
		var box := node.multimesh.mesh.get_aabb()
		for k in range(0, rows.size(), RockRows.WIDTH):
			var form := Transform3D(Basis(Vector3(rows[k], rows[k + 4], rows[k + 8]), Vector3(rows[k + 1], rows[k + 5], rows[k + 9]),
				Vector3(rows[k + 2], rows[k + 6], rows[k + 10])), Vector3(rows[k + 3], rows[k + 7], rows[k + 11]))
			var stands := form * box
			out.append([form.origin, stands.position.y, stands.end.y])
	return out


func test_every_stone_stands_partly_in_the_ground() -> void:
	# Act
	var field: StoneField = await _field()

	# Assert
	var stones := _standing(field)
	assert_int(stones.size()).is_greater(50)
	for stone in stones:
		assert_float(stone[1]).is_less(0.0)
		assert_float(stone[2]).is_greater(0.0)


func test_no_stone_stands_on_ground_that_is_built_on() -> void:
	# Arrange
	_claims = [BUILT]

	# Act
	var field: StoneField = await _field()

	# Assert
	for stone in _standing(field):
		var at: Vector3 = stone[0]
		assert_float(Vector2(at.x, at.z).distance_to(Vector2(BUILT.x, BUILT.y))).is_greater(BUILT.z)


func test_stones_follow_the_camera() -> void:
	# Arrange
	var field: StoneField = await _field()
	var reach := float(StoneField.RINGS[-1]["reach"]) + 2.0 * float(StoneField.RINGS[-1]["patch"])

	# Act
	_camera.position = MOVED
	await _settle(field)

	# Assert
	var stones := _standing(field)
	assert_int(stones.size()).is_greater(50)
	for stone in stones:
		var at: Vector3 = stone[0]
		assert_float(maxf(absf(at.x - MOVED.x), absf(at.z - MOVED.z))).is_less(reach)


func test_building_something_clears_the_stones_under_it() -> void:
	# Arrange
	var field: StoneField = await _field()
	var middle := Vector2(BUILT.x, BUILT.y)
	var under := func(stone: Array) -> bool: return Vector2(stone[0].x, stone[0].z).distance_to(middle) < BUILT.z
	var before := _standing(field).filter(under).size()

	# Act
	_claims = [BUILT]
	field.refresh(middle, BUILT.z)
	await _settle(field)

	# Assert
	assert_int(before).is_greater(0)
	assert_int(_standing(field).filter(under).size()).is_equal(0)


func test_building_something_clears_stones_that_are_still_being_laid() -> void:
	# Arrange
	var field: StoneField = await _field()
	var under := func(stone: Array) -> bool: return Vector2(stone[0].x, stone[0].z).distance_to(Vector2(BUILT.x, BUILT.y)) < BUILT.z
	_camera.position = MOVED
	await _settle(field)

	# Act: back where it was, something is built before the stones there stand.
	_camera.position = EYE
	field._process(0.0)
	_claims = [BUILT]
	field.refresh(Vector2(BUILT.x, BUILT.y), BUILT.z)
	await _settle(field)

	# Assert
	assert_int(_standing(field).size()).is_greater(50)
	assert_int(_standing(field).filter(under).size()).is_equal(0)


func test_stepping_into_new_ground_asks_what_is_built_only_once() -> void:
	# Arrange
	var field: StoneField = await _field()
	_asked = 0

	# Act: far enough that every ring needs new patches.
	_camera.position = MOVED
	field._process(0.0)

	# Assert
	assert_int(field._waiting.size()).is_greater(StoneField.RINGS.size())
	assert_int(_asked).is_equal(1)


func test_patches_left_behind_vanish_at_once_and_are_cleared_away_a_few_per_frame() -> void:
	# Arrange
	var field: StoneField = await _field()
	var old := field.get_children()
	var before := old.size()
	var seen := func(patch: Node3D) -> bool: return patch.visible and not patch.is_queued_for_deletion()
	var going := func(patch: Node3D) -> bool: return patch.is_queued_for_deletion()

	# Act
	_camera.position = MOVED
	field._process(0.0)
	field._process(0.0)

	# Assert
	assert_int(before).is_greater(StoneField.RINGS.size())
	assert_int(old.filter(seen).size()).is_equal(0)
	assert_int(field.get_children().filter(going).size()).is_less_equal(2 * StoneField.CLEARED_PER_FRAME)
	await _settle(field)
	for i in before:
		await get_tree().process_frame
	assert_int(field._leaving.size()).is_equal(0)
	assert_int(field.get_child_count()).is_equal(field._patches.size())
