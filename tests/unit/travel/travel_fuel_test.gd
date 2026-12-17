extends GdUnitTestSuite
## Sites: great-circle distance on Mars, hop fuel and flight hours.
## Values come from design/gdd/mars-travel.md (rule 1 positions, rules 10-11, Formulas) and story 043.

const MARS_RADIUS_KM := 3389.5
const BASE_FUEL := 4
const KM_PER_FUEL := 250.0
const HOURS_PER_1000_KM := 1.0
const DISTANCE_TOLERANCE_KM := 1.0
const HOURS_TOLERANCE := 0.01

const HOME := {"lat": 47.0, "lon": 176.0}
const OLYMPUS := {"lat": 18.4, "lon": 226.8}
const VALLES := {"lat": -7.0, "lon": 290.0}
const POLAR := {"lat": 86.0, "lon": 0.0}
const JEZERO := {"lat": 18.4, "lon": 77.5}


func _fuel(a: Dictionary, b: Dictionary) -> int:
	return Sites.hop_fuel(Sites.distance_km(a, b, MARS_RADIUS_KM), BASE_FUEL, KM_PER_FUEL)


func test_home_to_olympus_distance_is_2971_km() -> void:
	# Arrange / Act
	var distance := Sites.distance_km(HOME, OLYMPUS, MARS_RADIUS_KM)

	# Assert
	assert_float(distance).is_equal_approx(2971.0, DISTANCE_TOLERANCE_KM)


func test_home_to_polar_distance_is_2780_km() -> void:
	# Arrange / Act
	var distance := Sites.distance_km(HOME, POLAR, MARS_RADIUS_KM)

	# Assert
	assert_float(distance).is_equal_approx(2780.0, DISTANCE_TOLERANCE_KM)


func test_home_to_jezero_distance_is_4865_km() -> void:
	# Arrange / Act
	var distance := Sites.distance_km(HOME, JEZERO, MARS_RADIUS_KM)

	# Assert
	assert_float(distance).is_equal_approx(4865.0, DISTANCE_TOLERANCE_KM)


func test_home_to_valles_distance_is_6589_km() -> void:
	# Arrange / Act
	var distance := Sites.distance_km(HOME, VALLES, MARS_RADIUS_KM)

	# Assert
	assert_float(distance).is_equal_approx(6589.0, DISTANCE_TOLERANCE_KM)


func test_home_to_olympus_hop_costs_16_fuel() -> void:
	# Arrange / Act / Assert: 4 + ceil(2971 / 250).
	assert_int(_fuel(HOME, OLYMPUS)).is_equal(16)


func test_home_to_polar_hop_costs_16_fuel() -> void:
	# Arrange / Act / Assert: 4 + ceil(2780 / 250).
	assert_int(_fuel(HOME, POLAR)).is_equal(16)


func test_home_to_jezero_hop_costs_24_fuel() -> void:
	# Arrange / Act / Assert: 4 + ceil(4865 / 250).
	assert_int(_fuel(HOME, JEZERO)).is_equal(24)


func test_home_to_valles_hop_costs_31_fuel() -> void:
	# Arrange / Act / Assert: 4 + ceil(6589 / 250).
	assert_int(_fuel(HOME, VALLES)).is_equal(31)


func test_zero_distance_hop_costs_base_fuel() -> void:
	# Arrange
	var distance := Sites.distance_km(HOME, HOME, MARS_RADIUS_KM)

	# Act
	var fuel := Sites.hop_fuel(distance, BASE_FUEL, KM_PER_FUEL)

	# Assert
	assert_float(distance).is_equal_approx(0.0, 0.000001)
	assert_int(fuel).is_equal(BASE_FUEL)


func test_distance_both_ways_is_equal() -> void:
	# Arrange
	var pairs := [[HOME, OLYMPUS], [HOME, POLAR], [JEZERO, VALLES], [POLAR, VALLES]]

	for pair: Array in pairs:
		# Act
		var there := Sites.distance_km(pair[0], pair[1], MARS_RADIUS_KM)
		var back := Sites.distance_km(pair[1], pair[0], MARS_RADIUS_KM)

		# Assert
		assert_float(there).is_equal_approx(back, 0.000001)


func test_home_to_olympus_flight_takes_about_3_game_hours() -> void:
	# Arrange
	var distance := Sites.distance_km(HOME, OLYMPUS, MARS_RADIUS_KM)

	# Act
	var hours := Sites.flight_hours(distance, HOURS_PER_1000_KM)

	# Assert: 2971 km / 1000 x 1 hour.
	assert_float(hours).is_equal_approx(2.97, HOURS_TOLERANCE)
