extends GdUnitTestSuite
## GridSolver.group: parts within reach link into one grid, poles bridge gaps, loads join the nearest member.
## Link range comes from design/gdd/base-building.md rule 21 (15 m).

const LINK_M := 15.0


func _node(x: float, kind: GridSolver.Kind) -> Dictionary:
	return {"pos": Vector2(x, 0.0), "reach": LINK_M, "kind": kind}


func test_sources_within_reach_form_one_grid() -> void:
	# Arrange
	var nodes := [_node(0.0, GridSolver.Kind.SOURCE), _node(10.0, GridSolver.Kind.SOURCE)]

	# Act
	var ids := GridSolver.group(nodes)

	# Assert
	assert_int(ids[0]).is_equal(ids[1])


func test_sources_out_of_reach_form_separate_grids() -> void:
	# Arrange: two panels 30 m apart, twice the link range.
	var nodes := [_node(0.0, GridSolver.Kind.SOURCE), _node(LINK_M * 2.0, GridSolver.Kind.SOURCE)]

	# Act
	var ids := GridSolver.group(nodes)

	# Assert
	assert_int(ids[0]).is_not_equal(ids[1])


func test_pole_between_two_grids_joins_them() -> void:
	# Arrange: the same two panels with a pole halfway.
	var nodes := [_node(0.0, GridSolver.Kind.SOURCE), _node(LINK_M * 2.0, GridSolver.Kind.SOURCE),
		_node(LINK_M, GridSolver.Kind.POLE)]

	# Act
	var ids := GridSolver.group(nodes)

	# Assert
	assert_int(ids[0]).is_equal(ids[1])
	assert_int(ids[2]).is_equal(ids[0])


func test_load_out_of_every_reach_has_no_grid() -> void:
	# Arrange
	var nodes := [_node(0.0, GridSolver.Kind.SOURCE), _node(LINK_M + 5.0, GridSolver.Kind.LOAD)]

	# Act
	var ids := GridSolver.group(nodes)

	# Assert
	assert_int(ids[1]).is_equal(-1)


func test_load_joins_the_nearest_grid() -> void:
	# Arrange: two separate grids, a load 4 m from the second and 26 m from the first.
	var nodes := [_node(0.0, GridSolver.Kind.SOURCE), _node(LINK_M * 2.0, GridSolver.Kind.SOURCE),
		_node(26.0, GridSolver.Kind.LOAD)]

	# Act
	var ids := GridSolver.group(nodes)

	# Assert
	assert_int(ids[2]).is_equal(ids[1])
