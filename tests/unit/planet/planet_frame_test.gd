extends GdUnitTestSuite
## The spherical Mars frame: directions and latitude/longitude, distances along the ground, and wrapping a site's
## local map (metres east and south of its centre) onto the sphere.
## Values come from design/gdd/walkable-planet.md (rule 3 table, Formulas) and story 052.

const RADIUS := 5000.0
## Vector3 is single precision: 5e-5 degrees is about 4 mm on the 5 km planet.
const ANGLE_TOLERANCE := 5e-5
const DISTANCE_TOLERANCE := 1.0
const WRAP_TOLERANCE := 0.001

const HOME := Vector2(47.0, 176.0)
const POLAR := Vector2(86.0, 0.0)
const OLYMPUS := Vector2(18.4, 226.8)
const JEZERO := Vector2(18.4, 77.5)
const VALLES := Vector2(-7.0, 290.0)


func _dir(site: Vector2) -> Vector3:
	return PlanetFrame.dir(site.x, site.y)


func _lon_gap(a: float, b: float) -> float:
	return absf(fposmod(a - b + 180.0, 360.0) - 180.0)


func test_dir_and_lat_lon_round_trip_over_a_5_degree_grid() -> void:
	# Arrange
	var worst := 0.0
	# Act
	for lat in range(-85, 90, 5):
		for lon in range(0, 360, 5):
			var back := PlanetFrame.lat_lon(PlanetFrame.dir(lat, lon))
			worst = maxf(worst, maxf(absf(back.x - lat), _lon_gap(back.y, lon)))
	# Assert
	assert_float(worst).is_less(ANGLE_TOLERANCE)


func test_poles_round_trip_to_their_latitude() -> void:
	# Arrange / Act
	var north := PlanetFrame.lat_lon(PlanetFrame.dir(90.0, 123.0))
	var south := PlanetFrame.lat_lon(PlanetFrame.dir(-90.0, 45.0))
	# Assert
	assert_float(north.x).is_equal_approx(90.0, ANGLE_TOLERANCE)
	assert_float(south.x).is_equal_approx(-90.0, ANGLE_TOLERANCE)


func test_axes_put_0n_0e_on_x_north_on_y_and_90e_on_minus_z() -> void:
	# Arrange / Act
	var origin := PlanetFrame.dir(0.0, 0.0)
	var pole := PlanetFrame.dir(90.0, 0.0)
	var east := PlanetFrame.dir(0.0, 90.0)
	# Assert
	assert_vector(origin).is_equal_approx(Vector3.RIGHT, Vector3.ONE * ANGLE_TOLERANCE)
	assert_vector(pole).is_equal_approx(Vector3.UP, Vector3.ONE * ANGLE_TOLERANCE)
	assert_vector(east).is_equal_approx(Vector3.FORWARD, Vector3.ONE * ANGLE_TOLERANCE)


func test_home_to_polar_cap_is_4101_m_along_the_ground() -> void:
	# Arrange / Act
	var d := PlanetFrame.ground_distance(_dir(HOME), _dir(POLAR), RADIUS)
	# Assert
	assert_float(d).is_equal_approx(4100.73, DISTANCE_TOLERANCE)


func test_home_to_olympus_is_4382_m_along_the_ground() -> void:
	# Arrange / Act
	var d := PlanetFrame.ground_distance(_dir(HOME), _dir(OLYMPUS), RADIUS)
	# Assert
	assert_float(d).is_equal_approx(4382.42, DISTANCE_TOLERANCE)


func test_home_to_jezero_is_7176_m_along_the_ground() -> void:
	# Arrange / Act
	var d := PlanetFrame.ground_distance(_dir(HOME), _dir(JEZERO), RADIUS)
	# Assert
	assert_float(d).is_equal_approx(7175.91, DISTANCE_TOLERANCE)


func test_home_to_valles_is_9719_m_along_the_ground() -> void:
	# Arrange / Act
	var d := PlanetFrame.ground_distance(_dir(HOME), _dir(VALLES), RADIUS)
	# Assert
	assert_float(d).is_equal_approx(9719.22, DISTANCE_TOLERANCE)


func test_ground_distance_is_the_same_both_ways() -> void:
	# Arrange / Act
	var there := PlanetFrame.ground_distance(_dir(OLYMPUS), _dir(JEZERO), RADIUS)
	var back := PlanetFrame.ground_distance(_dir(JEZERO), _dir(OLYMPUS), RADIUS)
	# Assert
	assert_float(there).is_equal_approx(back, 1e-6)


func test_site_wrap_round_trips_within_1_mm_up_to_800_m_from_every_site() -> void:
	# Arrange
	var worst := 0.0
	for site: Vector2 in [HOME, POLAR, OLYMPUS, JEZERO, VALLES]:
		var axes := PlanetFrame.site_axes(site.x, site.y)
		for x in range(-800, 801, 100):
			for z in range(-800, 801, 100):
				var h := float((x + z) % 7)
				# Act
				var p := PlanetFrame.site_to_world(axes, x, z, h, RADIUS)
				var back := PlanetFrame.world_to_site(axes, p, RADIUS)
				worst = maxf(worst, (back - Vector3(x, z, h)).length())
	# Assert
	assert_float(worst).is_less(WRAP_TOLERANCE)


func test_site_origin_is_its_centre() -> void:
	# Arrange
	var axes := PlanetFrame.site_axes(HOME.x, HOME.y)
	# Act
	var p := PlanetFrame.site_to_world(axes, 0.0, 0.0, 0.0, RADIUS)
	# Assert
	assert_vector(p).is_equal_approx(_dir(HOME) * RADIUS, Vector3.ONE * WRAP_TOLERANCE)


func test_100_m_east_lies_100_m_along_the_ground_due_east() -> void:
	# Arrange
	var axes := PlanetFrame.site_axes(HOME.x, HOME.y)
	var centre := _dir(HOME)
	# Act
	var p := PlanetFrame.site_to_world(axes, 100.0, 0.0, 0.0, RADIUS)
	var along := PlanetFrame.ground_distance(centre, p.normalized(), RADIUS)
	var heading := (p.normalized() - centre * p.normalized().dot(centre)).normalized()
	# Assert
	assert_float(along).is_equal_approx(100.0, WRAP_TOLERANCE)
	assert_float(heading.dot(axes["east"])).is_equal_approx(1.0, 1e-6)


func test_100_m_north_is_minus_z_in_the_local_map() -> void:
	# Arrange
	var axes := PlanetFrame.site_axes(HOME.x, HOME.y)
	# Act
	var ll := PlanetFrame.lat_lon(PlanetFrame.site_to_world(axes, 0.0, -100.0, 0.0, RADIUS).normalized())
	# Assert
	assert_float(ll.x - HOME.x).is_equal_approx(rad_to_deg(100.0 / RADIUS), ANGLE_TOLERANCE)
	assert_float(_lon_gap(ll.y, HOME.y)).is_less(ANGLE_TOLERANCE)


func test_upright_basis_points_up_away_from_the_centre_and_east_with_the_site() -> void:
	# Arrange
	var axes := PlanetFrame.site_axes(POLAR.x, POLAR.y)
	var p := PlanetFrame.site_to_world(axes, 300.0, 200.0, 2.0, RADIUS)
	# Act
	var b := PlanetFrame.site_upright(axes, p)
	# Assert
	assert_vector(b.y).is_equal_approx(p.normalized(), Vector3.ONE * 1e-6)
	assert_float(b.x.dot(axes["east"])).is_greater(0.99)
	assert_float(b.determinant()).is_equal_approx(1.0, 1e-5)
