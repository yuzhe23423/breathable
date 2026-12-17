extends GdUnitTestSuite
## Story 046: one planet terraform % fed by every site, producers that fill up while the player is away, and the
## look a site takes from the planet % with its temperature offset.
## Values come from design/gdd/mars-travel.md (rules 14-16, Formulas "Away production", acceptance criterion 6).

const TUNING_PATH := "res://src/data/tuning.json"
const FLAT_RADIUS := 120.0
const HOME_ID := "arcadia"
const SABATIER_SECONDS := 20.0
const SABATIER_MAX := 10
const FULL_SHARE := 1.0
const HALF_SHARE := 0.5
const CAP_SECONDS := 200.0
const HALF_CAP_SECONDS := 100.0
const UNCAPPED_SECONDS := 120.0
const UNCAPPED_UNITS := 6
const O2GEN_RATE := 0.008
const MINUTE := 60.0
const PLANET_PERCENT := 40.0
const COLD_OFFSET := -25.0
const FROZEN_OFFSET := -60.0

var _tuning: Dictionary


func before_test() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func test_production_sabatier_at_zero_after_200s_holds_store_max() -> void:
	# Arrange: an empty Jezero Sabatier plant on full power when the player left.
	var store := 0

	# Act
	var after := AwaySim.production(store, SABATIER_MAX, CAP_SECONDS, SABATIER_SECONDS, FULL_SHARE)

	# Assert
	assert_int(after).is_equal(SABATIER_MAX)


func test_production_far_past_the_cap_stays_at_store_max() -> void:
	# Act
	var after := AwaySim.production(0, SABATIER_MAX, CAP_SECONDS * 10.0, SABATIER_SECONDS, FULL_SHARE)

	# Assert
	assert_int(after).is_equal(SABATIER_MAX)


func test_production_100s_at_full_share_makes_five() -> void:
	# Act
	var after := AwaySim.production(0, SABATIER_MAX, HALF_CAP_SECONDS, SABATIER_SECONDS, FULL_SHARE)

	# Assert
	assert_int(after).is_equal(5)


func test_production_half_share_halves_the_units() -> void:
	# Arrange: 120 s makes 6 at full share, well under the cap.
	var full := AwaySim.production(0, SABATIER_MAX, UNCAPPED_SECONDS, SABATIER_SECONDS, FULL_SHARE)

	# Act
	var half := AwaySim.production(0, SABATIER_MAX, UNCAPPED_SECONDS, SABATIER_SECONDS, HALF_SHARE)

	# Assert
	assert_int(full).is_equal(UNCAPPED_UNITS)
	assert_int(half).is_equal(UNCAPPED_UNITS / 2)


func test_production_no_power_at_departure_makes_nothing() -> void:
	# Act
	var after := AwaySim.production(3, SABATIER_MAX, CAP_SECONDS, SABATIER_SECONDS, 0.0)

	# Assert
	assert_int(after).is_equal(3)


func test_terraform_gain_away_o2gen_for_60s_adds_rate_times_60() -> void:
	# Arrange: an O2 generator at another site, running on full power.
	var rates: Dictionary = _tuning["terraform"]["rates"]
	var away_list: Array[Dictionary] = [{"id": "o2gen", "x": 0.0, "z": 0.0, "share": FULL_SHARE}, {"id": "crate"}]

	# Act
	var gain := AwaySim.terraform_gain(AwaySim.machine_rates(away_list, rates), MINUTE)

	# Assert
	assert_float(float(rates["o2gen"])).is_equal(O2GEN_RATE)
	assert_float(gain).is_equal_approx(O2GEN_RATE * MINUTE, 1e-9)


func test_terraform_gain_stopped_machine_adds_nothing() -> void:
	# Arrange
	var away_list: Array[Dictionary] = [{"id": "o2gen", "running": false}]

	# Act
	var gain := AwaySim.terraform_gain(AwaySim.machine_rates(away_list, _tuning["terraform"]["rates"]), MINUTE)

	# Assert
	assert_float(gain).is_equal(0.0)


func test_effective_percent_cold_offset_is_lower() -> void:
	# Act
	var cold := AwaySim.effective_percent(PLANET_PERCENT, COLD_OFFSET)

	# Assert
	assert_float(cold).is_less(PLANET_PERCENT)
	assert_float(cold).is_equal(PLANET_PERCENT + COLD_OFFSET)


func test_effective_percent_very_cold_offset_never_below_zero() -> void:
	# Act
	var frozen := AwaySim.effective_percent(PLANET_PERCENT, FROZEN_OFFSET)

	# Assert
	assert_float(frozen).is_equal(0.0)


func test_effective_percent_zero_offset_is_planet_percent() -> void:
	# Act
	var home := AwaySim.effective_percent(PLANET_PERCENT, 0.0)

	# Assert
	assert_float(home).is_equal(PLANET_PERCENT)


func _site(id: String) -> SiteWorld:
	var site: SiteWorld = auto_free(SiteWorld.new())
	site.site_id = id
	site.terrain = FlatTerrain.new(_tuning["world"], FLAT_RADIUS)
	site.machines = Machines.new(_tuning["recipes"]["list"], float(_tuning["placement"]["grid"]))
	var materials: Array = _tuning["deposits"]["types"].keys() + _tuning["items"].keys()
	site.storage = Storage.new(_tuning["storage"], materials)
	site.storage.use_hold(_tuning["travel"])
	return site


func test_round_trip_200s_on_fake_clock_fills_home_sabatier_to_store_max() -> void:
	# Arrange: home has a grid with one empty Sabatier plant on full power; the clock is a fake one.
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var home := _site(HOME_ID)
	root.add_child(home)
	var grid: PowerGrid = auto_free(PowerGrid.new())
	grid.configure(_tuning["power"])
	var plant_id: String = _tuning["power"]["plant_id"]
	grid.plants.append({"entry": {"id": plant_id, "x": 20.0, "z": 20.0, "share": FULL_SHARE}, "store": 0,
		"progress": 0.0, "powered": true, "label": null})
	home.power_grid = grid
	var flat := _site(_tuning["travel"]["test_site"]["id"])
	var sites: SiteManager = auto_free(SiteManager.new())
	root.add_child(sites)
	sites.setup(home, root, null, _tuning["travel"])
	sites.add_site(flat)
	var now := [0.0]
	sites.clock = func() -> float: return now[0]

	# Act
	sites.travel(flat.site_id)
	now[0] = CAP_SECONDS
	sites.travel(HOME_ID)

	# Assert
	assert_int(int(_tuning["power"]["store_max"])).is_equal(SABATIER_MAX)
	assert_int(grid.store_of(0)).is_equal(SABATIER_MAX)
	assert_float(home.left_at).is_equal(-1.0)


func test_settle_twice_counts_each_second_once() -> void:
	# Arrange: home left at t=0 with an empty plant; settled at 100 s, then again at 100 s.
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var home := _site(HOME_ID)
	root.add_child(home)
	var grid: PowerGrid = auto_free(PowerGrid.new())
	grid.configure(_tuning["power"])
	grid.plants.append({"entry": {"id": _tuning["power"]["plant_id"], "x": 20.0, "z": 20.0, "share": FULL_SHARE},
		"store": 0, "progress": 0.0, "powered": true, "label": null})
	home.power_grid = grid
	var flat := _site(_tuning["travel"]["test_site"]["id"])
	var sites: SiteManager = auto_free(SiteManager.new())
	root.add_child(sites)
	sites.setup(home, root, null, _tuning["travel"])
	sites.add_site(flat)
	var now := [0.0]
	sites.clock = func() -> float: return now[0]
	sites.travel(flat.site_id)
	now[0] = HALF_CAP_SECONDS

	# Act
	sites.settle(home)
	sites.settle(home)

	# Assert
	assert_int(grid.store_of(0)).is_equal(5)
