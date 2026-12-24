extends GdUnitTestSuite
## Unit tests for walking on and round the outpost shelter (`Shelter`).
##
## Covers: design/game-brief.md (Features item 4: the shelter).

const RADIUS := 0.4
const STEP := 0.55
const ON_DECK := Shelter.DECK_TOP
const LOW := -0.8


func test_floor_inside_and_on_deck_is_the_deck_top() -> void:
	# Arrange
	var spots: Array[Vector2] = [Vector2.ZERO, Vector2(0.0, -2.5), Vector2(-3.6, 1.0), Vector2(0.0, Shelter.DECK_RADIUS - 0.01)]

	# Act + Assert
	for spot in spots:
		assert_float(Shelter.floor_at(spot)).is_equal(Shelter.DECK_TOP)


func test_floor_beyond_deck_is_the_steps_only_before_the_door() -> void:
	# Arrange
	var half_way := Shelter.DECK_RADIUS + Shelter.STEPS_LENGTH * 0.5

	# Act
	var steps := Shelter.floor_at(Vector2(0.3, half_way))

	# Assert
	assert_float(steps).is_equal_approx(Shelter.DECK_TOP - Shelter.STEPS_LENGTH * 0.5 * Shelter.STEPS_FALL, 0.0001)
	assert_float(Shelter.floor_at(Vector2(1.5, half_way))).is_equal(-INF)
	assert_float(Shelter.floor_at(Vector2(0.0, -half_way))).is_equal(-INF)
	assert_float(Shelter.floor_at(Vector2(0.0, Shelter.DECK_RADIUS + Shelter.STEPS_LENGTH + 0.1))).is_equal(-INF)


func test_steps_meet_the_deck_without_a_jump() -> void:
	# Act
	var beyond := Shelter.floor_at(Vector2(0.0, Shelter.DECK_RADIUS + 0.001))

	# Assert
	assert_float(beyond).is_equal_approx(Shelter.DECK_TOP, 0.001)


func test_wall_keeps_a_body_on_its_own_side() -> void:
	# Arrange
	var wall := MachineModels.SHELTER_RADIUS

	# Act
	var from_outside := Shelter.resolve(Vector2(-(wall + 0.1), 0.0), Vector2(-(wall + 0.6), 0.0), RADIUS, ON_DECK, STEP)
	var from_inside := Shelter.resolve(Vector2(-(wall - 0.1), 0.0), Vector2(-(wall - 0.6), 0.0), RADIUS, ON_DECK, STEP)

	# Assert
	assert_float(from_outside.length()).is_equal_approx(wall + RADIUS, 0.0001)
	assert_float(from_inside.length()).is_equal_approx(wall - RADIUS, 0.0001)


func test_doorway_lets_a_body_through() -> void:
	# Arrange
	var in_door := Vector2(0.2, MachineModels.SHELTER_RADIUS)

	# Act
	var passed := Shelter.resolve(in_door, in_door + Vector2(0.0, 0.3), RADIUS, ON_DECK, STEP)

	# Assert
	assert_vector(passed).is_equal(in_door)


func test_tank_on_the_deck_is_solid() -> void:
	# Arrange
	var tank := Shelter.ON_DECK[0]
	var into := Vector2(tank.x, tank.y) + Vector2(0.3, 0.3)

	# Act
	var kept := Shelter.resolve(into, into + Vector2(1.0, 1.0), RADIUS, ON_DECK, STEP)

	# Assert
	assert_float(kept.distance_to(Vector2(tank.x, tank.y))).is_equal_approx(tank.z + RADIUS, 0.0001)


func test_high_deck_edge_stops_a_body_on_the_low_ground() -> void:
	# Arrange
	var under := Vector2(-Shelter.DECK_RADIUS, 0.0)
	var before := Vector2(-(Shelter.DECK_RADIUS + 1.0), 0.0)

	# Act
	var low := Shelter.resolve(under, before, RADIUS, LOW, STEP)
	var level := Shelter.resolve(under, before, RADIUS, 0.0, STEP)

	# Assert
	assert_float(low.length()).is_equal_approx(Shelter.DECK_RADIUS + RADIUS, 0.0001)
	assert_vector(level).is_equal(under)


func test_steps_lead_from_the_low_ground_up_onto_the_deck() -> void:
	# Arrange
	var at := Vector2(0.2, Shelter.DECK_RADIUS + Shelter.STEPS_LENGTH + 1.0)

	# Act: the feet follow the ground and then the steps, as they do on every tick of a walk.
	for tick in 60:
		var feet := maxf(LOW, Shelter.floor_at(at))
		at = Shelter.resolve(at + Vector2(0.0, -0.1), at, RADIUS, feet, STEP)

	# Assert
	assert_float(at.x).is_equal_approx(0.2, 0.0001)
	assert_float(at.y).is_less(MachineModels.SHELTER_RADIUS)


func test_sides_of_the_steps_are_solid_where_they_are_too_high() -> void:
	# Arrange
	var beside := Vector2(1.4, Shelter.DECK_RADIUS + 0.45)
	var at := beside

	# Act
	for tick in 40:
		at = Shelter.resolve(at + Vector2(-0.1, 0.0), at, RADIUS, LOW, STEP)

	# Assert
	assert_float(at.x).is_equal_approx(Shelter.STEPS_HALF_WIDTH + RADIUS, 0.0001)
	assert_float(at.length()).is_greater_equal(Shelter.DECK_RADIUS + RADIUS)


func test_low_end_of_the_steps_is_stepped_on_from_the_side() -> void:
	# Arrange
	var low_end := Vector2(0.4, Shelter.DECK_RADIUS + Shelter.STEPS_LENGTH - 0.1)

	# Act
	var kept := Shelter.resolve(low_end, low_end + Vector2(0.1, 0.0), RADIUS, LOW, STEP)

	# Assert
	assert_vector(kept).is_equal(low_end)


func test_shelter_covers_all_the_room_inside_its_wall() -> void:
	# Arrange
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/tuning.json"))
	var against_wall := MachineModels.SHELTER_RADIUS - float(tuning["player"]["body_radius"])

	# Assert
	assert_float(float(tuning["shelter"]["radius"])).is_greater(against_wall)


func test_far_away_is_left_alone() -> void:
	# Arrange
	var far := Vector2(9.0, -4.0)

	# Act + Assert
	assert_vector(Shelter.resolve(far, far, RADIUS, LOW, STEP)).is_equal(far)
