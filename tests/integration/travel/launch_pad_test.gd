extends GdUnitTestSuite
## Hopper rules over plain machine entries: the hopper stands only on a launch pad, only one hopper exists, a pad with
## the hopper on it is not deconstructed, the cabin is a shelter only at its floor, and the hull, walls and ladder are
## solid, with the cabin reached through its doorway up the ladder, never from the ground.
## Values come from design/gdd/mars-travel.md rules 5, 6, 8 and its Edge Cases ("Hopper pad deconstructed").

const PAD_ID := "launch_pad"
const HOPPER_ID := "hopper"
const PAD_SIZE := 6.0
const CABIN_RADIUS := 0.7
const NEEDS_PAD := "needs a launch pad"
const ONE_HOPPER := "only one hopper"
const REMOVE_FIRST := "remove the hopper first"
const BODY_RADIUS := 0.4
const STEP := 0.55


func _cfg() -> Dictionary:
	return {"pad_recipe": PAD_ID, "hopper_recipe": HOPPER_ID, "cabin_radius": CABIN_RADIUS,
		"needs_pad_reason": NEEDS_PAD, "one_hopper_reason": ONE_HOPPER, "remove_hopper_first_reason": REMOVE_FIRST}


func _entry(id: String, x: float, z: float) -> Dictionary:
	return {"id": id, "x": x, "z": z, "turns": 0}


func test_aim_on_pad_edge_finds_that_pad() -> void:
	# Arrange: a pad centred at (10, 20); the aim lands just inside its east edge.
	var pad := _entry(PAD_ID, 10.0, 20.0)
	var list: Array[Dictionary] = [_entry("crate", 10.0, 20.0), pad]

	# Act
	var found := Hopper.pad_under(list, Vector2(10.0 + PAD_SIZE * 0.5 - 0.1, 20.0), PAD_ID, PAD_SIZE)

	# Assert
	assert_bool(is_same(found, pad)).is_true()


func test_aim_beside_pad_finds_no_pad() -> void:
	# Arrange
	var list: Array[Dictionary] = [_entry(PAD_ID, 10.0, 20.0)]

	# Act
	var found := Hopper.pad_under(list, Vector2(10.0 + PAD_SIZE * 0.5 + 0.1, 20.0), PAD_ID, PAD_SIZE)

	# Assert
	assert_bool(found.is_empty()).is_true()


func test_hopper_on_free_pad_is_allowed() -> void:
	# Arrange
	var pad := _entry(PAD_ID, 0.0, 0.0)
	var list: Array[Dictionary] = [pad]

	# Act
	var reason := Hopper.place_reason(list, pad, _cfg())

	# Assert
	assert_str(reason).is_empty()


func test_hopper_off_pad_is_refused_needs_pad() -> void:
	# Arrange: machines exist, but no pad is under the aim.
	var list: Array[Dictionary] = [_entry("crate", 4.0, 4.0)]

	# Act
	var reason := Hopper.place_reason(list, {}, _cfg())

	# Assert
	assert_str(reason).is_equal(NEEDS_PAD)


func test_second_hopper_on_another_pad_is_refused_one_hopper() -> void:
	# Arrange: one hopper already stands on the first pad; a second pad is free.
	var second := _entry(PAD_ID, 20.0, 0.0)
	var list: Array[Dictionary] = [_entry(PAD_ID, 0.0, 0.0), _entry(HOPPER_ID, 0.0, 0.0), second]

	# Act
	var reason := Hopper.place_reason(list, second, _cfg())

	# Assert
	assert_str(reason).is_equal(ONE_HOPPER)


func test_pad_with_hopper_remove_is_refused() -> void:
	# Arrange
	var pad := _entry(PAD_ID, 0.0, 0.0)
	var list: Array[Dictionary] = [pad, _entry(HOPPER_ID, 0.0, 0.0)]

	# Act
	var reason := Hopper.remove_reason(list, pad, PAD_SIZE, _cfg())

	# Assert
	assert_str(reason).is_equal(REMOVE_FIRST)


func test_empty_pad_remove_is_allowed() -> void:
	# Arrange: the hopper stands on another pad.
	var pad := _entry(PAD_ID, 0.0, 0.0)
	var list: Array[Dictionary] = [pad, _entry(PAD_ID, 20.0, 0.0), _entry(HOPPER_ID, 20.0, 0.0)]

	# Act
	var reason := Hopper.remove_reason(list, pad, PAD_SIZE, _cfg())

	# Assert
	assert_str(reason).is_empty()


func test_hopper_remove_is_allowed() -> void:
	# Arrange
	var hopper := _entry(HOPPER_ID, 0.0, 0.0)
	var list: Array[Dictionary] = [_entry(PAD_ID, 0.0, 0.0), hopper]

	# Act
	var reason := Hopper.remove_reason(list, hopper, PAD_SIZE, _cfg())

	# Assert
	assert_str(reason).is_empty()


func test_feet_on_cabin_floor_inside_radius_count_as_cabin() -> void:
	# Arrange: hopper at (5, 5) on ground 2 m high; feet on its cabin floor, just inside the radius.
	var list: Array[Dictionary] = [_entry(HOPPER_ID, 5.0, 5.0)]
	var ground := 2.0
	var at := Vector2(5.0 + CABIN_RADIUS - 0.05, 5.0)

	# Act
	var cabin := Hopper.cabin_at(list, at, _cfg())
	var on_floor := Hopper.on_cabin_floor(ground + MachineModels.HOPPER_CABIN_FLOOR, ground)

	# Assert
	assert_bool(cabin.is_empty()).is_false()
	assert_bool(on_floor).is_true()


func test_feet_on_ground_under_cabin_are_not_in_cabin() -> void:
	# Arrange
	var ground := 2.0

	# Act
	var on_floor := Hopper.on_cabin_floor(ground, ground)

	# Assert
	assert_bool(on_floor).is_false()


func test_point_outside_cabin_radius_has_no_cabin() -> void:
	# Arrange
	var list: Array[Dictionary] = [_entry(HOPPER_ID, 5.0, 5.0)]

	# Act
	var cabin := Hopper.cabin_at(list, Vector2(5.0 + CABIN_RADIUS + 0.05, 5.0), _cfg())

	# Assert
	assert_bool(cabin.is_empty()).is_true()


func test_walking_into_hull_from_ground_stops_outside_it() -> void:
	# Arrange: feet on the ground, walking from the east side straight at the hopper's centre.
	var outside := Vector2(MachineModels.HOPPER_CABIN_OUTER + BODY_RADIUS + 0.2, 0.0)
	var target := Vector2(0.2, 0.0)

	# Act
	var ends := Hopper.resolve(target, outside, BODY_RADIUS, -MachineModels.HOPPER_CABIN_FLOOR, STEP)

	# Assert
	assert_float(ends.x).is_greater_equal(MachineModels.HOPPER_CABIN_OUTER + BODY_RADIUS - 0.001)


func test_feet_on_ground_under_cabin_do_not_snap_onto_floor() -> void:
	# Arrange: feet on the ground right below the cabin's centre.
	var feet := -MachineModels.HOPPER_CABIN_FLOOR

	# Act
	var on_floor := Hopper.stands_on_floor(Vector2.ZERO, feet, STEP)

	# Assert
	assert_bool(on_floor).is_false()


func test_feet_near_top_of_ladder_step_onto_landing() -> void:
	# Arrange: feet just under the floor, over the landing outside the door.
	var landing := Vector2(0.0, MachineModels.HOPPER_CABIN_OUTER + MachineModels.HOPPER_LANDING * 0.5)

	# Act
	var on_floor := Hopper.stands_on_floor(landing, -STEP * 0.5, STEP)

	# Assert
	assert_bool(on_floor).is_true()


func test_cabin_side_wall_stops_body_inside() -> void:
	# Arrange: on the floor, walking from the middle into the east wall.
	var target := Vector2(MachineModels.HOPPER_CABIN_HALF, 0.0)

	# Act
	var ends := Hopper.resolve(target, Vector2.ZERO, BODY_RADIUS, 0.0, STEP)

	# Assert
	assert_float(ends.x).is_less_equal(MachineModels.HOPPER_CABIN_OUTER - Hopper.WALL_HALF - BODY_RADIUS + 0.001)


func test_cut_cabin_corner_stops_body_inside() -> void:
	# Arrange: on the floor, walking from the middle toward the front-right corner, which the octagon cuts off.
	var target := Vector2(0.85, 0.85)
	var diagonal := (MachineModels.HOPPER_CABIN_OUTER * 2.0 - HopperModel.CABIN_CUT) / sqrt(2.0)

	# Act
	var ends := Hopper.resolve(target, Vector2.ZERO, BODY_RADIUS, 0.0, STEP)

	# Assert: no nearer the corner wall's middle line than the body's radius.
	assert_float((ends.x + ends.y) / sqrt(2.0)).is_less_equal(diagonal - Hopper.WALL_HALF - BODY_RADIUS + 0.001)


func test_cut_cabin_corner_is_not_floor() -> void:
	# Arrange: a point inside the cabin's square but outside its octagon.
	var corner := Vector2(MachineModels.HOPPER_CABIN_OUTER - 0.05, -(MachineModels.HOPPER_CABIN_OUTER - 0.05))

	# Act / Assert
	assert_bool(Hopper.over_floor(corner)).is_false()
	assert_bool(Hopper.over_floor(Vector2(0.5, -0.5))).is_true()


func test_doorway_lets_body_walk_out_onto_landing() -> void:
	# Arrange: on the floor, walking out through the middle of the doorway.
	var inside := Vector2(0.0, 0.3)
	var target := Vector2(0.0, MachineModels.HOPPER_CABIN_OUTER + 0.2)

	# Act
	var ends := Hopper.resolve(target, inside, BODY_RADIUS, 0.0, STEP)

	# Assert
	assert_vector(ends).is_equal(target)


func test_front_wall_beside_doorway_stops_body() -> void:
	# Arrange: on the floor, walking out through the front wall well to the side of the door.
	var inside := Vector2(0.6, 0.3)
	var target := Vector2(0.6, MachineModels.HOPPER_CABIN_OUTER + 0.2)

	# Act
	var ends := Hopper.resolve(target, inside, BODY_RADIUS, 0.0, STEP)

	# Assert
	assert_bool(ends.is_equal_approx(target)).is_false()


func test_ladder_is_solid_from_ground() -> void:
	# Arrange: feet on the ground, walking from in front of the ladder into it.
	var ladder := MachineModels.HOPPER_CABIN_OUTER + MachineModels.HOPPER_LADDER_OUT
	var front := Vector2(0.0, ladder + BODY_RADIUS + 0.3)

	# Act
	var ends := Hopper.resolve(Vector2(0.0, ladder + 0.1), front, BODY_RADIUS, -MachineModels.HOPPER_CABIN_FLOOR, STEP)

	# Assert
	assert_float(ends.y).is_greater_equal(ladder + BODY_RADIUS - 0.001)


func test_body_against_ladder_is_at_ladder_and_one_beside_it_is_not() -> void:
	# Arrange
	var ladder := MachineModels.HOPPER_CABIN_OUTER + MachineModels.HOPPER_LADDER_OUT
	var against := Vector2(0.0, ladder + BODY_RADIUS)
	var beside := Vector2(MachineModels.HOPPER_CABIN_OUTER, ladder + BODY_RADIUS)

	# Act / Assert
	assert_bool(Hopper.at_ladder(against, BODY_RADIUS)).is_true()
	assert_bool(Hopper.at_ladder(beside, BODY_RADIUS)).is_false()


func test_nothing_blocks_above_the_roof() -> void:
	# Arrange: feet above the cabin roof (a jetpack), over the hopper's centre.
	var target := Vector2(0.1, 0.1)

	# Act
	var ends := Hopper.resolve(target, Vector2(2.0, 0.1), BODY_RADIUS, MachineModels.HOPPER_CABIN_ROOF + 0.1, STEP)

	# Assert
	assert_vector(ends).is_equal(target)
