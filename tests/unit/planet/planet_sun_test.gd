extends GdUnitTestSuite
## The planet's sun: one sun for the whole sphere, tilted 25.19° with the seasons, so each place has its own local
## time and the poles have polar day and polar night.
## Values come from design/gdd/walkable-planet.md (rule 6), docs/architecture/adr-0002-spherical-world.md (decision 7)
## and story 058.

const HOME := Vector2(47.0, 176.0)
const OLYMPUS := Vector2(18.4, 226.8)
const JEZERO := Vector2(18.4, 77.5)
const POLAR := Vector2(86.0, 0.0)
const NOON := 0.5
const HOUR_TOLERANCE := 0.05
const DEGREE_TOLERANCE := 0.05
const SAMPLES_PER_SOL := 96
const CFG := {"axial_tilt_deg": 25.19, "year_sols": 668.6, "season_start": 0.0}


## A sun whose sol 1 at midnight falls `year_fraction` of the way through the Mars year (0 = northern spring).
func _sun(year_fraction: float) -> PlanetSun:
	var cfg := CFG.duplicate()
	cfg["season_start"] = year_fraction
	return PlanetSun.new(cfg, HOME.y)


func _dir(at: Vector2) -> Vector3:
	return PlanetFrame.dir(at.x, at.y)


func test_at_home_noon_olympus_is_3_4_hours_later_and_jezero_6_6_hours_earlier() -> void:
	# Arrange
	var sun := _sun(0.0)
	# Act
	var home := sun.local_hour(_dir(HOME), NOON)
	var olympus := sun.local_hour(_dir(OLYMPUS), NOON)
	var jezero := sun.local_hour(_dir(JEZERO), NOON)
	# Assert
	assert_float(home).is_equal_approx(12.0, HOUR_TOLERANCE)
	assert_float(olympus - home).is_equal_approx(3.39, HOUR_TOLERANCE)
	assert_float(home - jezero).is_equal_approx(6.57, HOUR_TOLERANCE)


func test_at_home_noon_the_sun_stands_at_90_minus_its_latitude_plus_the_declination() -> void:
	# Arrange
	var sun := _sun(0.0)
	# Act
	var elevation := sun.elevation_deg(_dir(HOME), 1, NOON)
	# Assert
	assert_float(elevation).is_equal_approx(90.0 - HOME.x + sun.declination_deg(1, NOON), DEGREE_TOLERANCE)


func test_the_sun_is_overhead_at_noon_on_the_tropic_at_northern_midsummer() -> void:
	# Arrange
	var sun := _sun(0.25)
	# Act
	var elevation := sun.elevation_deg(_dir(Vector2(CFG["axial_tilt_deg"], HOME.y)), 1, NOON)
	# Assert
	assert_float(elevation).is_equal_approx(90.0, DEGREE_TOLERANCE)


func test_the_polar_site_has_sun_all_sol_at_northern_midsummer() -> void:
	# Arrange
	var sun := _sun(0.25)
	var lowest := INF
	# Act
	for k in SAMPLES_PER_SOL:
		lowest = minf(lowest, sun.elevation_deg(_dir(POLAR), 1, float(k) / SAMPLES_PER_SOL))
	# Assert
	assert_float(lowest).is_greater(0.0)


func test_the_polar_site_has_no_sun_all_sol_at_northern_midwinter() -> void:
	# Arrange
	var sun := _sun(0.75)
	var highest := -INF
	# Act
	for k in SAMPLES_PER_SOL:
		highest = maxf(highest, sun.elevation_deg(_dir(POLAR), 1, float(k) / SAMPLES_PER_SOL))
	# Assert
	assert_float(highest).is_less(0.0)


func test_the_seasons_turn_with_the_sols() -> void:
	# Arrange
	var sun := _sun(0.0)
	var quarter := roundi(float(CFG["year_sols"]) * 0.25)
	# Act
	var spring := sun.declination_deg(1, 0.0)
	var summer := sun.declination_deg(1 + quarter, 0.0)
	# Assert
	assert_float(spring).is_equal_approx(0.0, DEGREE_TOLERANCE)
	assert_float(summer).is_equal_approx(CFG["axial_tilt_deg"], 0.1)


func test_sun_dir_points_at_the_sub_solar_point() -> void:
	# Arrange
	var sun := _sun(0.0)
	# Act
	var d := sun.sun_dir(1, NOON)
	# Assert
	assert_vector(d).is_equal_approx(PlanetFrame.dir(sun.declination_deg(1, NOON), HOME.y), Vector3.ONE * 1e-4)
