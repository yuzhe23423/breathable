extends GdUnitTestSuite
## Valles and Jezero site rules (story 048): canyon and delta presets validate, a site may own several unique
## materials (hematite and sulfate in Valles, clay at Jezero) found nowhere else, the climate each applies, and
## hematite's two iron per hit.

const TYPES := {"ice": {}, "rock": {}, "iron": {}, "deep_ice": {}, "dry_ice": {}, "hematite": {}, "sulfate": {},
	"clay": {}}
const STORM_MODES := {"none": 0.0, "rare": 3.0, "normal": 1.0}
const REQUIRED := {"ice": 2, "rock": 2}
const IDS: Array[String] = ["arcadia", "polar", "valles", "jezero"]
const HOME: Array[String] = ["ice", "rock", "iron", "deep_ice"]
const HEMATITE := {"units": 4, "yield": {"item": "iron", "units": 2}}


func _common(kind: String) -> Dictionary:
	return {"kind": kind, "half": 96.0, "tile": 48.0, "cell": 4.0, "play_radius": 70.0, "edge_wobble": 8.0,
		"landing_flat": 10.0, "landing_blend": 8.0, "ring_width": 2.0, "noise": 1.0, "noise_scale": 0.02, "octaves": 3,
		"tint_scale": 0.3, "rise_start": 70.0, "rise_height": 0.0, "frost": 0.0, "jitter": 0.05, "band_height": 5.0,
		"steep_up": 0.9, "steep_blend": 0.15, "backdrop_reach": 300.0, "backdrop_rings": 6, "backdrop_per_side": 8,
		"haze_mult": 0.25, "layer_vary": 0.5, "layer_break": 0.3, "crater_spacing": 20.0, "crater_density": 0.3, "stones": 0.2, "cliff_scale": 1.0,
		"crater_min": 2.0, "crater_max": 6.0, "crater_depth": 0.15}


func _canyon() -> Dictionary:
	var cfg := _common("canyon")
	cfg.merge({"wall_z": 50.0, "wall_width": 80.0, "wall_height": 300.0, "wall_wobble": 5.0, "bend": 10.0,
		"bend_scale": 100.0, "terraces": 5, "terrace_riser": 0.5, "spur_spacing": 30.0, "spur_amp": 8.0,
		"spur_vary": 0.5, "fan_length": 15.0, "fan_height": 3.0, "slide_x": 40.0, "slide_width": 30.0,
		"slide_spread": 60.0, "slide_length": 50.0, "slide_height": 4.0, "slide_groove": 0.5,
		"alcove_depth": 15.0, "mound_x": -40.0, "mound_z": 50.0, "mound_rx": 30.0, "mound_rz": 20.0,
		"mound_height": 20.0, "mound_run": 15.0, "mound_steps": 5, "far_z": 250.0, "far_width": 100.0,
		"far_height": 200.0, "band_c_height": 23.0, "layer_height": 5.0,
		"colors": {"flat_a": "8a5236", "flat_b": "a0643f", "steep_a": "b0704a", "steep_b": "5c3427", "pad": "a08070",
			"band_c": "d2b08a", "mound": "c9a98a", "slide": "7a4a33"}})
	return cfg


func _delta() -> Dictionary:
	var cfg := _common("delta")
	cfg.merge({"front_x": 40.0, "front_height": 20.0, "front_width": 20.0, "terraces": 3, "terrace_riser": 0.7,
		"lobe_length": 40.0, "lobe_depth": 8.0, "front_wobble": 4.0, "front_min": 30.0, "front_min_span": 100.0, "fan_apex_x": -400.0, "top_rough": 2.0, "yardang_height": 1.0, "yardang_deg": 30.0, "yardang_spacing": 10.0, "bend": 10.0, "bend_scale": 100.0, "ramp_z": -20.0, "ramp_width": 10.0,
		"ramp_run": 50.0, "foreset_dip": 0.45, "topset_frac": 0.3, "channel_count": 2, "channel_spacing": 30.0,
		"channel_height": 1.0, "channel_width": 5.0, "channel_wiggle": 8.0, "channel_wavelength": 60.0,
		"channel_branch": 10.0,
		"butte_x": -10.0, "butte_z": 50.0, "butte_rx": 12.0, "butte_rz": 8.0, "butte_height": 10.0, "butte_run": 4.0, "butte_apron": 8.0, "butte_face_deg": -75.0,
		"rim_x": 250.0, "rim_radius": 800.0, "rim_height": 40.0, "rim_width": 60.0, "gap_width": 40.0,
		"crack_scale": 0.05, "crack_width": 0.025, "slab_scale": 0.05, "slab_cover": 0.1,
		"colors": {"flat_a": "8c7464", "flat_b": "a08572", "steep_a": "c4ae92", "steep_b": "7a6252", "pad": "9a8f86",
			"fan": "bfa98c", "ridge": "6f5b4d", "crack": "5e4a3e", "slab": "c4b49c"}})
	return cfg


func _preset(terrain: Dictionary, unique: Variant, warmth: float, solar: float) -> Dictionary:
	var deposits: Array = [{"type": "ice", "count": 2, "x": 30.0, "z": 0.0, "radius": 10.0},
		{"type": "rock", "count": 2, "x": -30.0, "z": 0.0, "radius": 10.0}]
	for type: String in (unique if unique is Array else [unique]):
		deposits.append({"type": type, "count": 3, "x": 0.0, "z": -30.0, "radius": 10.0})
	return {"seed": 21, "visual_seed": 22, "terrain": terrain, "landing": {"x": 0.0, "z": 0.0}, "landing_clear": 8.0,
		"deposit_spacing": 3.0, "unique": unique, "warmth_drain_mult": warmth, "solar_mult": solar, "storm": "normal",
		"temperature_offset": 0.0, "sky_hold": [0.85, 0.5], "fog_density_mult": 1.0,
		"sky": {"sky_top": "8e5a3e", "sky_horizon": "d9a070", "ground_horizon": "b47a52", "ground_bottom": "6a4030",
			"fog_color": "c08860", "fog_albedo": "d09a70", "ambient": "8a7a8c", "sun": "ffe6c8"},
		"night": {"sky_top": "050304"}, "deposits": deposits}


func _valles() -> Dictionary:
	return _preset(_canyon(), ["hematite", "sulfate"], 0.8, 0.7)


func _jezero() -> Dictionary:
	return _preset(_delta(), "clay", 1.0, 1.0)


func _validate_all(presets: Dictionary) -> Array[String]:
	return SitePresets.validate_all(presets, STORM_MODES, TYPES, REQUIRED, IDS, "arcadia", HOME)


func test_validate_accepts_the_canyon_and_delta_presets() -> void:
	assert_array(SitePresets.validate("valles", _valles(), TYPES, STORM_MODES, REQUIRED)).is_empty()
	assert_array(SitePresets.validate("jezero", _jezero(), TYPES, STORM_MODES, REQUIRED)).is_empty()


func test_validate_rejects_a_canyon_without_its_wall_height() -> void:
	var preset := _valles()
	preset["terrain"].erase("wall_height")
	assert_array(SitePresets.validate("valles", preset, TYPES, STORM_MODES, REQUIRED)).is_not_empty()


func test_validate_rejects_a_delta_without_its_fan_colour() -> void:
	var preset := _jezero()
	preset["terrain"]["colors"].erase("fan")
	assert_array(SitePresets.validate("jezero", preset, TYPES, STORM_MODES, REQUIRED)).is_not_empty()


func test_validate_rejects_a_listed_unique_missing_from_the_deposits() -> void:
	var preset := _valles()
	preset["unique"] = ["hematite", "sulfate", "clay"]
	assert_array(SitePresets.validate("valles", preset, TYPES, STORM_MODES, REQUIRED)).is_not_empty()


func test_uniques_of_reads_one_type_or_a_list() -> void:
	assert_array(SitePresets.uniques_of(_valles())).contains_exactly(["hematite", "sulfate"])
	assert_array(SitePresets.uniques_of(_jezero())).contains_exactly(["clay"])
	assert_array(SitePresets.uniques_of({"unique": 3})).is_empty()


func test_validate_all_accepts_valles_and_jezero_with_their_own_materials() -> void:
	assert_array(_validate_all({"valles": _valles(), "jezero": _jezero()})).is_empty()


func test_sulfate_found_at_jezero_too_is_rejected() -> void:
	var jezero := _jezero()
	jezero["deposits"].append({"type": "sulfate", "count": 1, "x": 0.0, "z": 30.0, "radius": 5.0})
	assert_array(_validate_all({"valles": _valles(), "jezero": jezero})).is_not_empty()


func test_hematite_found_at_home_is_rejected() -> void:
	var home := HOME.duplicate()
	home.append("hematite")
	assert_array(SitePresets.unique_errors({"valles": _valles()}, home)).is_not_empty()


func test_clay_found_in_valles_too_is_rejected() -> void:
	var valles := _valles()
	valles["deposits"].append({"type": "clay", "count": 1, "x": 0.0, "z": 30.0, "radius": 5.0})
	assert_array(SitePresets.unique_errors({"valles": valles, "jezero": _jezero()}, HOME)).is_not_empty()


func test_climate_of_valles_is_sheltered() -> void:
	var climate := SitePresets.climate({"valles": _valles(), "jezero": _jezero()}, "valles")
	assert_float(climate["warmth_mult"]).is_equal(0.8)
	assert_float(climate["solar_mult"]).is_equal(0.7)
	assert_str(climate["storm"]).is_equal("normal")


func test_climate_of_jezero_is_homes() -> void:
	var climate := SitePresets.climate({"valles": _valles(), "jezero": _jezero()}, "jezero")
	assert_float(climate["warmth_mult"]).is_equal(1.0)
	assert_float(climate["solar_mult"]).is_equal(1.0)
	assert_str(climate["storm"]).is_equal("normal")


func test_hematite_gives_two_iron_per_hit() -> void:
	assert_dict(Deposit.yield_of("hematite", HEMATITE)).is_equal({"item": "iron", "units": 2})


func test_a_deposit_without_a_yield_gives_one_of_itself() -> void:
	assert_dict(Deposit.yield_of("clay", {"units": 4})).is_equal({"item": "clay", "units": 1})
