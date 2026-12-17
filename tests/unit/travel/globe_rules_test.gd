extends GdUnitTestSuite
## GlobeRules: which globe sites can be confirmed for a hop, and the globe projection.
## Values come from design/gdd/mars-travel.md (rules 9-11) and story 045 (home to Valles costs 31 methalox).

const HOP_FUEL := 31
const FULL_TANK := 40
const SHORT_TANK := 20
const SHORT_BY := 11
const TOLERANCE := 0.0001
const HOME := {"lat": 47.0, "lon": 176.0}
const OLYMPUS := {"lat": 18.4, "lon": 226.8}


func test_can_fly_tank_covers_hop_is_ok() -> void:
	# Arrange / Act
	var result := GlobeRules.can_fly(FULL_TANK, HOP_FUEL, false, true)

	# Assert
	assert_bool(result["ok"]).is_true()
	assert_str(result["reason"]).is_empty()
	assert_int(result["short_by"]).is_equal(0)


func test_can_fly_tank_exactly_hop_fuel_is_ok() -> void:
	# Arrange / Act
	var result := GlobeRules.can_fly(HOP_FUEL, HOP_FUEL, false, true)

	# Assert
	assert_bool(result["ok"]).is_true()
	assert_int(result["short_by"]).is_equal(0)


func test_can_fly_tank_short_is_refused_with_amount_missing() -> void:
	# Arrange / Act
	var result := GlobeRules.can_fly(SHORT_TANK, HOP_FUEL, false, true)

	# Assert
	assert_bool(result["ok"]).is_false()
	assert_str(result["reason"]).is_equal(GlobeRules.REASON_SHORT)
	assert_int(result["short_by"]).is_equal(SHORT_BY)


func test_can_fly_one_short_is_refused() -> void:
	# Arrange / Act
	var result := GlobeRules.can_fly(HOP_FUEL - 1, HOP_FUEL, false, true)

	# Assert
	assert_bool(result["ok"]).is_false()
	assert_int(result["short_by"]).is_equal(1)


func test_can_fly_current_site_is_refused_even_with_fuel() -> void:
	# Arrange / Act
	var result := GlobeRules.can_fly(FULL_TANK, HOP_FUEL, true, true)

	# Assert
	assert_bool(result["ok"]).is_false()
	assert_str(result["reason"]).is_equal(GlobeRules.REASON_CURRENT)


func test_can_fly_unsurveyed_site_is_refused_even_with_fuel() -> void:
	# Arrange / Act
	var result := GlobeRules.can_fly(FULL_TANK, HOP_FUEL, false, false)

	# Assert
	assert_bool(result["ok"]).is_false()
	assert_str(result["reason"]).is_equal(GlobeRules.REASON_UNSURVEYED)


func test_can_fly_unsurveyed_and_short_reports_unsurveyed_and_shortfall() -> void:
	# Arrange / Act
	var result := GlobeRules.can_fly(SHORT_TANK, HOP_FUEL, false, false)

	# Assert
	assert_str(result["reason"]).is_equal(GlobeRules.REASON_UNSURVEYED)
	assert_int(result["short_by"]).is_equal(SHORT_BY)


func test_view_of_point_at_view_centre_faces_viewer() -> void:
	# Arrange / Act
	var v := GlobeRules.view_of(0.0, 90.0, 90.0, 0.0)

	# Assert
	assert_vector(v).is_equal_approx(Vector3(0.0, 0.0, 1.0), Vector3.ONE * TOLERANCE)


func test_view_of_far_side_point_is_behind() -> void:
	# Arrange / Act
	var v := GlobeRules.view_of(0.0, 270.0, 90.0, 0.0)

	# Assert
	assert_float(v.z).is_less(0.0)


func test_arc_point_ends_are_the_sites() -> void:
	# Arrange / Act
	var start := GlobeRules.arc_point(HOME, OLYMPUS, 0.0)
	var end := GlobeRules.arc_point(HOME, OLYMPUS, 1.0)

	# Assert
	assert_float(start["lat"]).is_equal_approx(HOME["lat"], TOLERANCE)
	assert_float(start["lon"]).is_equal_approx(HOME["lon"], TOLERANCE)
	assert_float(end["lat"]).is_equal_approx(OLYMPUS["lat"], TOLERANCE)
	assert_float(end["lon"]).is_equal_approx(OLYMPUS["lon"], TOLERANCE)
