extends GdUnitTestSuite
## GridSolver.step: life support first, a shared remainder for other loads, batteries cover gaps and take surplus.
## Values come from design/gdd/base-building.md rules 17-20 and acceptance criteria 8-9.

const SOLAR_NOON_KW := 4.0
const SMELTER_KW := 4.0
const ASSEMBLER_KW := 2.0
const LIFE_SUPPORT_KW := 1.0
const BATTERY_KWH := 40.0
const BATTERY_RATE_KW := 10.0
const ONE_HOUR := 1.0


func _no_batteries() -> Array[float]:
	var charges: Array[float] = []
	return charges


func test_two_stations_on_one_panel_share_supply_equally() -> void:
	# Arrange: acceptance criterion 8, a smelter and an assembler on one solar panel at noon, no battery.
	var demand := SMELTER_KW + ASSEMBLER_KW

	# Act
	var result := GridSolver.step(SOLAR_NOON_KW, 0.0, demand, _no_batteries(), BATTERY_KWH, BATTERY_RATE_KW, ONE_HOUR)

	# Assert: each runs at 4/6 speed.
	assert_float(result["share"]).is_equal_approx(SOLAR_NOON_KW / demand, 0.0001)


func test_life_support_is_fully_served_before_other_loads() -> void:
	# Arrange: acceptance criterion 9, a sealed room and a smelter on 2 kW of supply.
	var supply := 2.0

	# Act
	var result := GridSolver.step(supply, LIFE_SUPPORT_KW, SMELTER_KW, _no_batteries(), BATTERY_KWH,
		BATTERY_RATE_KW, ONE_HOUR)

	# Assert: life support gets all it needs, the smelter gets the 1 kW left, a quarter speed.
	assert_float(result["life_share"]).is_equal(1.0)
	assert_bool(result["life_short"]).is_false()
	assert_float(result["share"]).is_equal_approx((supply - LIFE_SUPPORT_KW) / SMELTER_KW, 0.0001)


func test_life_support_short_when_supply_below_its_demand() -> void:
	# Arrange: only half of one room's life support can be covered.
	var supply := LIFE_SUPPORT_KW * 0.5

	# Act
	var result := GridSolver.step(supply, LIFE_SUPPORT_KW, SMELTER_KW, _no_batteries(), BATTERY_KWH,
		BATTERY_RATE_KW, ONE_HOUR)

	# Assert: life support is short and nothing is left for the smelter.
	assert_bool(result["life_short"]).is_true()
	assert_float(result["life_share"]).is_equal_approx(0.5, 0.0001)
	assert_float(result["share"]).is_equal(0.0)


func test_surplus_charges_an_empty_battery_at_its_rate() -> void:
	# Arrange: 12 kW of supply, no load, one empty battery limited to 10 kW.
	var charges: Array[float] = [0.0]

	# Act
	var result := GridSolver.step(12.0, 0.0, 0.0, charges, BATTERY_KWH, BATTERY_RATE_KW, ONE_HOUR)

	# Assert: the battery takes 10 kW for one hour, not the full 12.
	assert_float(result["battery_kw"]).is_equal_approx(BATTERY_RATE_KW, 0.0001)
	assert_float(charges[0]).is_equal_approx(BATTERY_RATE_KW * ONE_HOUR, 0.0001)


func test_battery_covers_shortfall_at_night() -> void:
	# Arrange: no solar, a smelter running, one half-charged battery.
	var charges: Array[float] = [20.0]

	# Act
	var result := GridSolver.step(0.0, 0.0, SMELTER_KW, charges, BATTERY_KWH, BATTERY_RATE_KW, ONE_HOUR)

	# Assert: the smelter runs at full speed and the battery drains by its draw.
	assert_float(result["share"]).is_equal(1.0)
	assert_float(result["battery_kw"]).is_equal_approx(-SMELTER_KW, 0.0001)
	assert_float(charges[0]).is_equal_approx(20.0 - SMELTER_KW * ONE_HOUR, 0.0001)


func test_full_battery_takes_no_more_charge() -> void:
	# Arrange
	var charges: Array[float] = [BATTERY_KWH]

	# Act
	var result := GridSolver.step(SOLAR_NOON_KW, 0.0, 0.0, charges, BATTERY_KWH, BATTERY_RATE_KW, ONE_HOUR)

	# Assert
	assert_float(result["battery_kw"]).is_equal(0.0)
	assert_float(charges[0]).is_equal(BATTERY_KWH)
