extends GdUnitTestSuite
## Site preset rules (story 047): preset validation, unique materials found at one site only, climate lookup, the
## storm and sky settings a site derives, and deposit scatter from a site's own generator.

const TYPES := {"ice": {}, "rock": {}, "iron": {}, "deep_ice": {}, "dry_ice": {}, "basalt": {}}
const STORM_MODES := {"none": 0.0, "rare": 3.0, "normal": 1.0}
const REQUIRED := {"ice": 2, "rock": 2}
const IDS: Array[String] = ["arcadia", "olympus", "polar"]
const HOME: Array[String] = ["ice", "rock", "iron", "deep_ice"]
const SCATTER_SEED := 5
const SCATTER_TRIES := 12


func _terrain() -> Dictionary:
	return {"kind": "polar", "half": 96.0, "tile": 48.0, "cell": 4.0, "play_radius": 70.0, "edge_wobble": 8.0,
		"landing_flat": 10.0, "landing_blend": 8.0, "ring_width": 2.0, "noise": 1.0, "noise_scale": 0.02, "octaves": 3,
		"tint_scale": 0.3, "rise_start": 70.0, "rise_height": 0.0, "frost": 0.4, "jitter": 0.05, "band_height": 1.5,
		"steep_up": 0.95, "steep_blend": 0.1, "backdrop_reach": 300.0, "backdrop_rings": 6, "backdrop_per_side": 8,
		"haze_mult": 0.3, "layer_vary": 0.5, "layer_break": 0.3, "crater_spacing": 20.0, "crater_density": 0.0, "stones": 0.2, "cliff_scale": 1.0,
		"crater_min": 2.0, "crater_max": 6.0, "crater_depth": 0.15, "edge_z": 30.0, "edge_curve": 400.0,
		"lip_wobble": 4.0, "bend": 10.0, "bend_scale": 100.0, "steep_run": 30.0, "trough_depth": 12.0,
		"trough_floor": 20.0, "gentle_run": 80.0, "slump_width": 10.0, "slump_height": 1.0, "mound_x": -10.0, "mound_z": 70.0, "mound_radius": 10.0,
		"mound_height": 3.0, "basal_frac": 0.2, "streak_long": 0.004, "streak_short": 0.06, "streak_strength": 0.2,
		"colors": {"flat_a": "f4f6f8", "flat_b": "d3dfe8", "steep_a": "9a7660", "steep_b": "e2ddd4", "pad": "b9c3cc",
			"trough": "7d6a5c", "basal": "6f7f8c", "streak": "a7a29c"}}


func _preset(unique: String) -> Dictionary:
	return {"seed": 11, "visual_seed": 12, "terrain": _terrain(), "landing": {"x": 0.0, "z": 0.0}, "landing_clear": 8.0,
		"deposit_spacing": 3.0, "unique": unique, "warmth_drain_mult": 2.5, "solar_mult": 0.5, "storm": "rare",
		"temperature_offset": -40.0, "sky_hold": [1.0, 0.0], "fog_density_mult": 1.5,
		"sky": {"sky_top": "6f8fb0", "sky_horizon": "d8dde0", "ground_horizon": "c8ccd0", "ground_bottom": "9aa4ae",
			"fog_color": "d6dce2", "fog_albedo": "e4e8ec", "ambient": "8ea4c8", "sun": "fff6ea"},
		"night": {"sky_top": "03060f"},
		"deposits": [{"type": unique, "count": 3, "x": 0.0, "z": -30.0, "radius": 10.0},
			{"type": "ice", "count": 2, "x": 30.0, "z": 0.0, "radius": 10.0},
			{"type": "rock", "count": 2, "x": -30.0, "z": 0.0, "radius": 10.0}]}


func _validate(preset: Dictionary, required: Dictionary = REQUIRED) -> Array[String]:
	return SitePresets.validate("polar", preset, TYPES, STORM_MODES, required)


func test_validate_accepts_a_complete_preset() -> void:
	assert_array(_validate(_preset("dry_ice"))).is_empty()


func test_validate_rejects_a_missing_key() -> void:
	var preset := _preset("dry_ice")
	preset.erase("solar_mult")
	assert_array(_validate(preset)).is_not_empty()


func test_validate_rejects_an_unknown_storm_mode() -> void:
	var preset := _preset("dry_ice")
	preset["storm"] = "sometimes"
	assert_array(_validate(preset)).is_not_empty()


func test_validate_rejects_an_unknown_terrain_kind() -> void:
	var preset := _preset("dry_ice")
	preset["terrain"]["kind"] = "lava"
	assert_array(_validate(preset)).is_not_empty()


func test_validate_rejects_a_unique_material_missing_from_its_own_deposits() -> void:
	var preset := _preset("dry_ice")
	preset["unique"] = "basalt"
	assert_array(_validate(preset)).is_not_empty()


func test_validate_rejects_too_few_deposits_for_a_sabatier_plant() -> void:
	var required := REQUIRED.duplicate()
	required["ice"] = int(REQUIRED["ice"]) + 1
	assert_array(_validate(_preset("dry_ice"), required)).is_not_empty()


func test_validate_all_rejects_a_preset_for_home() -> void:
	var errors := SitePresets.validate_all({"arcadia": _preset("dry_ice")}, STORM_MODES, TYPES, REQUIRED, IDS,
		"arcadia", HOME)
	assert_array(errors).is_not_empty()


func test_validate_all_accepts_two_sites_with_their_own_materials() -> void:
	var errors := SitePresets.validate_all({"polar": _preset("dry_ice"), "olympus": _preset("basalt")}, STORM_MODES,
		TYPES, REQUIRED, IDS, "arcadia", HOME)
	assert_array(errors).is_empty()


func test_unique_errors_flag_a_material_found_at_another_site() -> void:
	var olympus := _preset("basalt")
	olympus["deposits"].append({"type": "dry_ice", "count": 1, "x": 0.0, "z": 30.0, "radius": 5.0})
	assert_array(SitePresets.unique_errors({"polar": _preset("dry_ice"), "olympus": olympus}, HOME)).is_not_empty()


func test_unique_errors_flag_a_material_found_at_home() -> void:
	var home: Array[String] = HOME.duplicate()
	home.append("dry_ice")
	assert_array(SitePresets.unique_errors({"polar": _preset("dry_ice")}, home)).is_not_empty()


func test_home_types_collects_every_placed_type_but_not_the_type_table() -> void:
	var deposits := {"types": {"basalt": {}}, "fixed": [{"type": "ice"}], "areas": [{"type": "rock"}],
		"nodes": {"type": "deep_ice"}}
	assert_array(SitePresets.home_types(deposits)).contains_exactly_in_any_order(["ice", "rock", "deep_ice"])


func test_climate_reads_the_preset_factors() -> void:
	var preset := _preset("dry_ice")
	var climate := SitePresets.climate({"polar": preset}, "polar")
	assert_float(climate["warmth_mult"]).is_equal(preset["warmth_drain_mult"])
	assert_float(climate["solar_mult"]).is_equal(preset["solar_mult"])
	assert_str(climate["storm"]).is_equal(preset["storm"])
	assert_float(climate["temperature_offset"]).is_equal(preset["temperature_offset"])


func test_climate_of_home_is_todays_values() -> void:
	assert_dict(SitePresets.climate({"polar": _preset("dry_ice")}, "arcadia")).is_equal(SitePresets.DEFAULT_CLIMATE)


func test_storm_config_has_no_storm_for_a_zero_mode() -> void:
	var storm := {"first_after": [1.0, 2.0], "interval": [3.0, 4.0]}
	assert_dict(SitePresets.storm_config(storm, "none", STORM_MODES)).is_empty()


func test_storm_config_stretches_waits_for_a_rare_mode() -> void:
	var storm := {"first_after": [1.0, 2.0], "interval": [3.0, 4.0]}
	var cfg := SitePresets.storm_config(storm, "rare", STORM_MODES)
	assert_float(cfg["interval"][1]).is_equal(storm["interval"][1] * STORM_MODES["rare"])
	assert_float(cfg["first_after"][0]).is_equal(storm["first_after"][0] * STORM_MODES["rare"])


func test_look_terraform_holds_the_site_sky_at_the_first_keyframe_only() -> void:
	var preset := _preset("dry_ice")
	var terraform := {"keyframes": [{"sky_top": "#000000", "fog_density_mult": 1.0},
		{"sky_top": "#000000", "fog_density_mult": 1.0}]}
	var frames: Array = SitePresets.look_terraform(terraform, preset)["keyframes"]
	assert_str(Color(frames[0]["sky_top"]).to_html(false)).is_equal(preset["sky"]["sky_top"])
	assert_str(Color(frames[1]["sky_top"]).to_html(false)).is_equal("000000")
	assert_float(frames[0]["fog_density_mult"]).is_equal(preset["fog_density_mult"])
	assert_str(terraform["keyframes"][0]["sky_top"]).is_equal("#000000")


func test_scatter_is_fixed_by_the_seed_and_keeps_clear_of_the_landing_zone() -> void:
	var preset := _preset("dry_ice")
	var spots: Array[Array] = []
	for run in 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = SCATTER_SEED
		spots.append(SitePresets.scatter(rng, preset["deposits"], Vector2.ZERO, preset["landing_clear"],
			preset["deposit_spacing"], preset["terrain"]["play_radius"], SCATTER_TRIES))
	assert_array(spots[0]).is_equal(spots[1])
	assert_array(spots[0]).is_not_empty()
	for i in spots[0].size():
		var at: Vector2 = spots[0][i]["at"]
		assert_bool(at.length() >= float(preset["landing_clear"])).is_true()
		for j in range(i + 1, spots[0].size()):
			assert_bool(at.distance_to(spots[0][j]["at"]) >= float(preset["deposit_spacing"])).is_true()
