extends GdUnitTestSuite
## Story 051: the heavy tank fitted at the hopper raises its tank to 70, and the atmosphere factory (its T4 core from
## every far site's material) unlocks at 80%, stands outdoors, draws 20 kW and terraforms at 4× the processor.
## Runs the hopper's tank rule, the backpack, the recipe unlocks and the terraform rates against the real tuning.
## Values come from design/gdd/mars-travel.md (rules 19-20, Tuning Knobs, acceptance criterion 8).

const TUNING_PATH := "res://src/data/tuning.json"
const TANK := 40
const TANK_HEAVY := 70
const PART_FUEL := 30
const LOTS_OF_FUEL := 100
const FACTORY := "atmo_factory"
const PROCESSOR := "processor"
const FACTORY_KW := 20.0
const FACTORY_UNLOCK := 80.0
const FACTORY_RATE_MULT := 4.0

var _tuning: Dictionary


func before_test() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func _travel() -> Dictionary:
	return _tuning["travel"]


func _pack_with(item: String, count: int) -> Backpack:
	var pack := Backpack.new(int(_tuning["backpack"]["slots"]), _tuning["backpack"]["stack_limits"])
	pack.add(item, count)
	return pack


func _recipe(station: String, id: String) -> Dictionary:
	for recipe: Dictionary in _tuning["stations"][station]["recipes"]:
		if recipe["id"] == id:
			return recipe
	return {}


func test_heavy_tank_is_made_at_the_assembler_in_15s() -> void:
	var recipe := _recipe("assembler", "heavy_tank")

	assert_dict(recipe["cost"]).is_equal({"basalt_fibre": 4.0, "ptank": 2.0, "seal": 1.0})
	assert_float(float(recipe["seconds"])).is_equal(15.0)
	assert_int(int(_tuning["items"]["heavy_tank"]["tier"])).is_equal(3)


func test_fitting_a_heavy_tank_raises_the_tank_to_70() -> void:
	# Arrange: a hopper with the standard tank and one heavy tank in the backpack.
	var hopper := {"id": "hopper", "x": 0.0, "z": 0.0}
	var pack := _pack_with("heavy_tank", 1)
	assert_int(Hopper.tank_max(hopper, _travel())).is_equal(TANK)

	# Act
	var fitted := Hopper.fit_heavy(hopper, pack, _travel())

	# Assert
	assert_bool(fitted).is_true()
	assert_int(Hopper.tank_max(hopper, _travel())).is_equal(TANK_HEAVY)
	assert_int(pack.count("heavy_tank")).is_equal(0)


func test_fitted_tank_holds_70_methalox() -> void:
	# Arrange
	var hopper := {"id": "hopper", "x": 0.0, "z": 0.0}
	Hopper.fit_heavy(hopper, _pack_with("heavy_tank", 1), _travel())

	# Act
	var taken := Hopper.pour(hopper, LOTS_OF_FUEL, _travel())

	# Assert
	assert_int(taken).is_equal(TANK_HEAVY)
	assert_int(Hopper.tank_of(hopper)).is_equal(TANK_HEAVY)


func test_standard_tank_still_stops_at_40() -> void:
	var hopper := {"id": "hopper", "x": 0.0, "z": 0.0}

	assert_int(Hopper.pour(hopper, LOTS_OF_FUEL, _travel())).is_equal(TANK)


func test_fitting_keeps_the_fuel_already_in_the_tank() -> void:
	var hopper := {"id": "hopper", "x": 0.0, "z": 0.0, "tank": PART_FUEL}

	Hopper.fit_heavy(hopper, _pack_with("heavy_tank", 1), _travel())

	assert_int(Hopper.tank_of(hopper)).is_equal(PART_FUEL)


func test_a_second_heavy_tank_is_refused_and_kept() -> void:
	# Arrange
	var hopper := {"id": "hopper", "x": 0.0, "z": 0.0}
	var pack := _pack_with("heavy_tank", 2)
	Hopper.fit_heavy(hopper, pack, _travel())

	# Act
	var again := Hopper.fit_heavy(hopper, pack, _travel())

	# Assert
	assert_bool(again).is_false()
	assert_int(pack.count("heavy_tank")).is_equal(1)
	assert_int(Hopper.tank_max(hopper, _travel())).is_equal(TANK_HEAVY)


func test_no_heavy_tank_in_the_pack_fits_nothing() -> void:
	var hopper := {"id": "hopper", "x": 0.0, "z": 0.0}

	assert_bool(Hopper.fit_heavy(hopper, _pack_with("seal", 1), _travel())).is_false()
	assert_int(Hopper.tank_max(hopper, _travel())).is_equal(TANK)


func test_factory_core_needs_every_far_site_at_the_assembler_in_30s() -> void:
	var recipe := _recipe("assembler", "atmo_core")

	assert_dict(recipe["cost"]).is_equal({"reactor": 2.0, "heavy_tank": 4.0, "fertiliser": 4.0, "clay_soil": 4.0,
		"dry_ice": 6.0})
	assert_float(float(recipe["seconds"])).is_equal(30.0)
	assert_int(int(_tuning["items"]["atmo_core"]["tier"])).is_equal(4)


func test_factory_unlocks_at_80_percent() -> void:
	var recipes := Recipes.new(_tuning["recipes"])

	assert_bool(recipes.is_unlocked(FACTORY, FACTORY_UNLOCK - 0.1)).is_false()
	assert_bool(recipes.is_unlocked(FACTORY, FACTORY_UNLOCK)).is_true()


func test_factory_is_built_from_its_core_outdoors_on_20_kw() -> void:
	var cost: Dictionary = {}
	for entry: Dictionary in _tuning["recipes"]["list"]:
		if entry["id"] == FACTORY:
			cost = entry["cost"]

	assert_int(int(cost.get("atmo_core", 0))).is_equal(1)
	assert_array(_tuning["placement"]["outdoor_only"]).contains([FACTORY])
	assert_float(float(_tuning["power"]["loads"][FACTORY])).is_equal(FACTORY_KW)


func test_factory_terraforms_at_four_times_the_processor() -> void:
	# Arrange: one running processor and one running factory, both on full power.
	var list := [{"id": PROCESSOR, "x": 0.0, "z": 0.0}, {"id": FACTORY, "x": 20.0, "z": 0.0}]

	# Act
	var rates := AwaySim.machine_rates(list, _tuning["terraform"]["rates"])

	# Assert
	assert_float(rates[1]).is_equal_approx(rates[0] * FACTORY_RATE_MULT, 0.0001)
