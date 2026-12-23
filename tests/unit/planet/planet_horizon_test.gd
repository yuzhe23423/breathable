extends GdUnitTestSuite
## Where the planet's sky puts the horizon (`PlanetView.horizon_up`): level on the ground, whatever that ground's height,
## and dipping to the edge of the whole planet from high up, as design/gdd/walkable-planet.md (rule 9) asks of the view.

const RADIUS := 5000.0
const WHOLE_FROM := 800.0
const EYE := 1.7
const PLATEAU := 500.0


func _seen_from(height: float, ground: float = 0.0) -> float:
	return PlanetView.horizon_up(RADIUS + ground + height, height, RADIUS, WHOLE_FROM)


func test_the_horizon_is_level_with_the_ground() -> void:
	assert_float(_seen_from(0.0)).is_equal_approx(0.0, 0.0001)


func test_the_horizon_of_a_person_standing_dips_by_a_degree_or_two() -> void:
	assert_float(rad_to_deg(asin(-_seen_from(EYE)))).is_between(1.0, 2.0)


func test_the_horizon_on_a_plateau_is_that_of_the_plateau() -> void:
	assert_float(_seen_from(EYE, PLATEAU)).is_equal_approx(_seen_from(EYE), 0.005)


func test_the_horizon_from_high_up_is_the_edge_of_the_planet() -> void:
	# Arrange
	var height := RADIUS
	# Act
	var up := _seen_from(height)
	# Assert: twice as far from the centre as the ground is, the planet's edge stands 60 degrees below level.
	assert_float(up).is_equal_approx(-sin(deg_to_rad(60.0)), 0.0001)


func test_the_horizon_only_sinks_on_the_way_up() -> void:
	# Arrange
	var before := 0.001
	# Act / Assert
	for height in range(0, 9000, 50):
		var up := _seen_from(height)
		assert_float(up).is_less(before)
		before = up


func test_a_camera_under_the_ground_sees_a_level_horizon() -> void:
	assert_float(PlanetView.horizon_up(RADIUS - 3.0, 0.0, RADIUS, WHOLE_FROM)).is_equal(0.0)
