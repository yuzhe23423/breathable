extends GdUnitTestSuite
## Rooms.compute: a room is sealed when every outer edge is closed, every cell is roofed and one edge is an
## airlock. Cases follow design/gdd/base-building.md rule 6 and acceptance criteria 2-3.

const ROOM_CELLS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]


func _set_of(cells: Array[Vector2i]) -> Dictionary:
	var out := {}
	for cell in cells:
		out[cell] = true
	return out


# Every outer edge of `cells` closed with a wall, except the first one found, which is an airlock.
func _closed_edges(cells: Array[Vector2i]) -> Dictionary:
	var foundations := _set_of(cells)
	var edges := {}
	for cell in cells:
		for pair: Array in Rooms.cell_edges(cell):
			if not foundations.has(pair[1]):
				edges[pair[0]] = Rooms.Edge.WALL
	edges[edges.keys()[0]] = Rooms.Edge.AIRLOCK
	return edges


func test_two_by_two_with_walls_roofs_and_airlock_is_sealed() -> void:
	# Arrange: acceptance criterion 2, 4 foundations, 8 closed outer edges with one airlock, 4 roofs.
	var rooms: Rooms = Rooms.new()
	var edges := _closed_edges(ROOM_CELLS)

	# Act
	rooms.compute(_set_of(ROOM_CELLS), edges, _set_of(ROOM_CELLS))

	# Assert
	assert_int(edges.size()).is_equal(8)
	assert_int(rooms.list.size()).is_equal(1)
	assert_int(rooms.list[0]["status"]).is_equal(Rooms.Status.SEALED)
	assert_bool(rooms.is_sealed(ROOM_CELLS[0])).is_true()


func test_removing_one_wall_unseals_the_room() -> void:
	# Arrange: acceptance criterion 3, the sealed room above with one wall taken away.
	var rooms: Rooms = Rooms.new()
	var edges := _closed_edges(ROOM_CELLS)
	var wall: String = edges.keys()[1]
	edges.erase(wall)

	# Act
	rooms.compute(_set_of(ROOM_CELLS), edges, _set_of(ROOM_CELLS))

	# Assert
	assert_int(rooms.list[0]["status"]).is_equal(Rooms.Status.MISSING_WALL)
	assert_array(rooms.list[0]["open_edges"]).contains([wall])
	assert_bool(rooms.is_sealed(ROOM_CELLS[0])).is_false()


func test_missing_roof_is_reported_after_walls() -> void:
	# Arrange: every edge closed, one cell without a roof.
	var rooms: Rooms = Rooms.new()
	var roofs := _set_of(ROOM_CELLS)
	roofs.erase(ROOM_CELLS[3])

	# Act
	rooms.compute(_set_of(ROOM_CELLS), _closed_edges(ROOM_CELLS), roofs)

	# Assert
	assert_int(rooms.list[0]["status"]).is_equal(Rooms.Status.MISSING_ROOF)


func test_room_with_only_walls_reports_no_airlock() -> void:
	# Arrange: the airlock replaced by a plain wall.
	var rooms: Rooms = Rooms.new()
	var edges := _closed_edges(ROOM_CELLS)
	for key: String in edges.keys():
		edges[key] = Rooms.Edge.WALL

	# Act
	rooms.compute(_set_of(ROOM_CELLS), edges, _set_of(ROOM_CELLS))

	# Assert
	assert_int(rooms.list[0]["status"]).is_equal(Rooms.Status.NO_AIRLOCK)


func test_separate_foundations_form_separate_rooms() -> void:
	# Arrange: two single cells with a gap between them.
	var rooms: Rooms = Rooms.new()
	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(2, 0)]

	# Act
	rooms.compute(_set_of(cells), {}, {})

	# Assert
	assert_int(rooms.list.size()).is_equal(2)
