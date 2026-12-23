extends GdUnitTestSuite
## Ceiling lamps: how a room is shared out between them, and what their light falls on.

const LAMP := {"color": "#ffffff", "energy": 1.5, "range": 9.0, "height": 2.2}
const DEFAULT_LAYER := 1


## Every cell of a rectangle `size` cells big, starting at `corner`.
func _cells(corner: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in size.x:
		for y in size.y:
			cells.append(corner + Vector2i(x, y))
	return cells


func _sizes(shares: Array[Array]) -> Array[int]:
	var sizes: Array[int] = []
	for share in shares:
		sizes.append(share.size())
	return sizes


func test_a_room_no_wider_than_a_lamps_span_has_one_lamp() -> void:
	# Arrange
	var room := _cells(Vector2i(-2, 5), Vector2i(RoomLamp.SPAN, RoomLamp.SPAN))

	# Act
	var shares := RoomLamp.shares(room)

	# Assert
	assert_array(_sizes(shares)).is_equal([room.size()])


func test_a_wider_room_is_shared_out_evenly() -> void:
	# Arrange
	var across := RoomLamp.SPAN + 1
	var room := _cells(Vector2i(-3, -1), Vector2i(across, across))

	# Act
	var shares := RoomLamp.shares(room)

	# Assert
	var quarter := room.size() / 4
	assert_array(_sizes(shares)).is_equal([quarter, quarter, quarter, quarter])


func test_every_cell_of_a_crooked_room_is_lit_by_one_lamp() -> void:
	# Arrange: an L with a long and a short leg.
	var room := _cells(Vector2i.ZERO, Vector2i(7, 2)) + _cells(Vector2i(0, 2), Vector2i(1, 4))

	# Act
	var shares := RoomLamp.shares(room)

	# Assert
	var lit: Array[Vector2i] = []
	for share in shares:
		lit.append_array(share)
	assert_array(lit).contains_exactly_in_any_order(room)


func test_nothing_roofed_needs_no_lamp() -> void:
	# Act / Assert
	assert_array(RoomLamp.shares([])).is_empty()


func test_a_lamp_without_shadows_lights_only_what_stands_indoors() -> void:
	# Arrange
	var model: Node3D = auto_free(Node3D.new())
	var part := MeshInstance3D.new()
	model.add_child(part)

	# Act
	RoomLamp.reach(model)
	var lamp: OmniLight3D = auto_free(RoomLamp.make(LAMP, false))

	# Assert
	assert_int(lamp.light_cull_mask & part.layers).is_not_equal(0)
	assert_int(lamp.light_cull_mask & DEFAULT_LAYER).is_equal(0)
	assert_int(part.layers & DEFAULT_LAYER).is_equal(DEFAULT_LAYER)


func test_a_lamp_with_shadows_lights_all_around_it() -> void:
	# Act
	var lamp: OmniLight3D = auto_free(RoomLamp.make(LAMP, true))

	# Assert
	assert_bool(lamp.shadow_enabled).is_true()
	assert_int(lamp.light_cull_mask & DEFAULT_LAYER).is_equal(DEFAULT_LAYER)


func test_a_lamp_that_stands_in_for_more_panels_is_brighter() -> void:
	# Act
	var one: OmniLight3D = auto_free(RoomLamp.make(LAMP, false, 1))
	var nine: OmniLight3D = auto_free(RoomLamp.make(LAMP, false, 9))

	# Assert
	assert_float(one.light_energy).is_equal_approx(float(LAMP["energy"]), 0.001)
	assert_float(nine.light_energy).is_greater(one.light_energy)
