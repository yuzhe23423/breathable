extends GdUnitTestSuite
## Story 050: the three refined items made from the far sites' materials, and the one-time ×2 boosts they give a
## greenhouse (clay soil) and a seeder or nursery (sulfate fertiliser).
## Values come from design/gdd/mars-travel.md (rules 19-20).

const TUNING_PATH := "res://src/data/tuning.json"
const BOOST_MULT := 2.0
const SEEDER_RATE := 0.02
const ONE := 1
const TWO := 2

var _tuning: Dictionary


func before_test() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func _recipe(station: String, id: String) -> Dictionary:
	for recipe: Dictionary in _tuning["stations"][station]["recipes"]:
		if recipe["id"] == id:
			return recipe
	return {}


func _pack_with(item: String, count: int) -> Backpack:
	var pack := Backpack.new(int(_tuning["backpack"]["slots"]), _tuning["backpack"]["stack_limits"])
	pack.add(item, count)
	return pack


func _rules() -> Array:
	return _tuning["boosts"]["list"]


func test_basalt_fibre_is_two_basalt_at_the_smelter_in_8s() -> void:
	var recipe := _recipe("smelter", "basalt_fibre")

	assert_dict(recipe["cost"]).is_equal({"basalt": 2.0})
	assert_float(float(recipe["seconds"])).is_equal(8.0)
	assert_int(int(recipe["units"])).is_equal(ONE)


func test_clay_soil_is_two_clay_and_one_biomass_at_the_fabricator_in_6s() -> void:
	var recipe := _recipe("fabricator", "clay_soil")

	assert_dict(recipe["cost"]).is_equal({"clay": 2.0, "biomass": 1.0})
	assert_float(float(recipe["seconds"])).is_equal(6.0)


func test_fertiliser_is_two_sulfate_and_one_perchlorate_at_the_assembler_in_8s() -> void:
	var recipe := _recipe("assembler", "fertiliser")

	assert_dict(recipe["cost"]).is_equal({"sulfate": 2.0, "perchlorate": 1.0})
	assert_float(float(recipe["seconds"])).is_equal(8.0)


func test_new_items_carry_their_tiers_labels_and_sources() -> void:
	var tiers := {"basalt_fibre": 1, "clay_soil": 1, "fertiliser": 2}
	for id: String in tiers:
		var item: Dictionary = _tuning["items"][id]
		assert_int(int(item["tier"])).is_equal(tiers[id])
		assert_str(item["label"]).is_not_empty()
		assert_bool(Color.html_is_valid(item["color"])).is_true()
		assert_bool(_tuning["recipes"]["where_found"].has(id)).is_true()
		assert_int(int(_tuning["backpack"]["stack_limits"].get(id, 0))).is_greater(0)


func test_greenhouse_given_clay_soil_doubles_and_spends_one() -> void:
	# Arrange
	var greenhouse := {"id": "greenhouse", "x": 0.0, "z": 0.0}
	var pack := _pack_with("clay_soil", TWO)

	# Act
	var took := Boosts.give(greenhouse, Boosts.rule_for(_rules(), "greenhouse"), pack)

	# Assert
	assert_bool(took).is_true()
	assert_float(Boosts.mult_of(greenhouse)).is_equal(BOOST_MULT)
	assert_int(pack.count("clay_soil")).is_equal(ONE)


func test_greenhouse_takes_clay_soil_only_once() -> void:
	# Arrange: an already boosted greenhouse.
	var greenhouse := {"id": "greenhouse", "x": 0.0, "z": 0.0}
	var pack := _pack_with("clay_soil", TWO)
	var rule := Boosts.rule_for(_rules(), "greenhouse")
	Boosts.give(greenhouse, rule, pack)

	# Act
	var again := Boosts.give(greenhouse, rule, pack)

	# Assert: no second boost and nothing more spent.
	assert_bool(again).is_false()
	assert_float(Boosts.mult_of(greenhouse)).is_equal(BOOST_MULT)
	assert_int(pack.count("clay_soil")).is_equal(ONE)


func test_seeder_and_nursery_each_take_fertiliser_once() -> void:
	for id: String in ["seeder", "nursery"]:
		var machine := {"id": id, "x": 0.0, "z": 0.0}
		var pack := _pack_with("fertiliser", TWO)
		var rule := Boosts.rule_for(_rules(), id)

		assert_bool(Boosts.give(machine, rule, pack)).is_true()
		assert_bool(Boosts.give(machine, rule, pack)).is_false()
		assert_float(Boosts.mult_of(machine)).is_equal(BOOST_MULT)
		assert_int(pack.count("fertiliser")).is_equal(ONE)


func test_two_greenhouses_are_boosted_separately() -> void:
	var first := {"id": "greenhouse", "x": 0.0, "z": 0.0}
	var second := {"id": "greenhouse", "x": 10.0, "z": 0.0}
	var pack := _pack_with("clay_soil", TWO)
	var rule := Boosts.rule_for(_rules(), "greenhouse")

	assert_bool(Boosts.give(first, rule, pack)).is_true()
	assert_bool(Boosts.give(second, rule, pack)).is_true()
	assert_int(pack.count("clay_soil")).is_equal(0)


func test_greenhouse_refuses_fertiliser_and_an_empty_pack() -> void:
	var greenhouse := {"id": "greenhouse", "x": 0.0, "z": 0.0}
	var fertiliser_pack := _pack_with("fertiliser", ONE)
	var rule := Boosts.rule_for(_rules(), "greenhouse")

	assert_bool(Boosts.give(greenhouse, rule, fertiliser_pack)).is_false()
	assert_int(fertiliser_pack.count("fertiliser")).is_equal(ONE)
	assert_float(Boosts.mult_of(greenhouse)).is_equal(1.0)


func test_machines_without_a_rule_take_no_boost() -> void:
	var processor := {"id": "processor", "x": 0.0, "z": 0.0}
	var rule := Boosts.rule_for(_rules(), "processor")

	assert_dict(rule).is_empty()
	assert_bool(Boosts.give(processor, rule, _pack_with("fertiliser", ONE))).is_false()


func test_boosted_seeder_adds_twice_its_terraform_rate() -> void:
	# Arrange
	var plain := {"id": "seeder", "x": 0.0, "z": 0.0}
	var boosted := {"id": "seeder", "x": 5.0, "z": 0.0, "boost": BOOST_MULT}

	# Act
	var rates := AwaySim.machine_rates([plain, boosted], _tuning["terraform"]["rates"])

	# Assert
	assert_float(rates[0]).is_equal_approx(SEEDER_RATE, 0.0001)
	assert_float(rates[1]).is_equal_approx(SEEDER_RATE * BOOST_MULT, 0.0001)
