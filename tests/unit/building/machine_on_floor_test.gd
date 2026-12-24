extends GdUnitTestSuite
## Unit tests for machines placed inside a base: they stand on its floor and its lamps light them, and no lamp shines
## through a wall onto what stands outside.
##
## Covers: design/game-brief.md (Features item 4; Look and references).

const CORNER := Vector2i(2, 3)
const SIZE := Vector2i(3, 3)
const MACHINES: Array[String] = ["heater", "greenhouse"]

var _tuning: Dictionary
var _terrain: Terrain
var _base: BasePieces
var _placement: Placement


func before() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/tuning.json"))
	_terrain = Terrain.new(_tuning["world"])


func before_test() -> void:
	_base = auto_free(BasePieces.new())
	add_child(_base)
	_base.setup(_tuning["base"], _terrain, auto_free(Node3D.new()))
	_base.build_room(CORNER, SIZE, false)
	_placement = auto_free(Placement.new())
	add_child(_placement)
	_placement.base = _base
	_placement.growth = _tuning["scenery"]
	_placement._terrain = _terrain
	# Only `Placement.setup` takes the ghost in.
	auto_free(_placement._ghost)


func _middle() -> Vector2:
	return (Vector2(CORNER) + Vector2(SIZE) * 0.5) * _base.grid


func _stand(id: String, at: Vector2) -> Machine:
	_placement.add_machine_node({"id": id, "x": at.x, "z": at.y, "turns": 0})
	return _placement.get_child(_placement.get_child_count() - 1) as Machine


func _parts(root: Node, type: String) -> Array[Node]:
	return root.find_children("*", type, true, false)


func test_machine_in_a_room_stands_on_the_floor() -> void:
	for id in MACHINES:
		# Act
		var machine := _stand(id, _middle())

		# Assert
		assert_float(float(machine.entry["y"])).is_equal_approx(_base.floor_top(_middle()), 0.0001)
		assert_float(machine.position.y).is_equal_approx(_base.floor_top(_middle()), 0.0001)


func test_machine_outside_stands_on_the_ground() -> void:
	# Arrange
	var outside := Vector2(CORNER) * _base.grid - Vector2(9.0, 9.0)

	# Act
	var machine := _stand("greenhouse", outside)

	# Assert
	assert_float(machine.position.y).is_equal_approx(_terrain.height_at(outside.x, outside.y), 0.0001)


func test_room_lamps_light_the_machines_inside_and_none_outside() -> void:
	# Arrange
	var lamp := RoomLamp.make(_tuning["base"]["lamp"], false)
	var outside := Vector2(CORNER) * _base.grid - Vector2(9.0, 9.0)

	for id in MACHINES:
		# Act
		var inside := _stand(id, _middle())
		var outdoors := _stand(id, outside)

		# Assert
		for part: VisualInstance3D in _parts(inside, "MeshInstance3D"):
			assert_int(part.layers & lamp.light_cull_mask).is_not_equal(0)
		for part: VisualInstance3D in _parts(outdoors, "MeshInstance3D"):
			assert_int(part.layers & lamp.light_cull_mask).is_equal(0)
	lamp.free()


func test_lamp_inside_a_case_lights_the_room_but_not_the_case_or_the_ground() -> void:
	# Act
	var heater := _stand("heater", _middle())

	# Assert
	var lights := _parts(heater, "Light3D")
	assert_int(lights.size()).is_equal(1)
	var falls_on := (lights[0] as Light3D).light_cull_mask
	assert_int(falls_on & 1).is_equal(0)
	for part: VisualInstance3D in _parts(heater, "MeshInstance3D"):
		assert_int(falls_on & part.layers).is_equal(0)
	for piece in _base.list:
		for part: VisualInstance3D in _parts(piece["node"], "MeshInstance3D"):
			assert_int(falls_on & part.layers).is_not_equal(0)


func test_fire_of_a_station_stays_inside_the_room() -> void:
	# Arrange
	var station: Node3D = auto_free(BakedMachines.build("smelter"))

	# Act
	RoomLamp.reach(station)

	# Assert
	var lights := _parts(station, "Light3D")
	assert_int(lights.size()).is_greater(0)
	for light: Light3D in lights:
		assert_int(light.light_cull_mask & 1).is_equal(0)
		assert_int(light.light_cull_mask & RoomLamp.INDOORS).is_not_equal(0)
