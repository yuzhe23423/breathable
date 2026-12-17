class_name SitePresets
extends RefCounted
## Landing-site preset rules with no scene access, so they can be tested on plain data: preset validation, the rule
## that a site's unique material is found at that site only, the climate a site applies (Warmth drain, solar,
## storms, temperature offset), the storm and sky settings a site derives from the home blocks, and where its
## deposits fall. Every number comes from the `travel` block of tuning.json (`travel.presets.<id>`).
##
## Implements: design/gdd/mars-travel.md (rules 1-3, 16; Dust storms interaction), story 047.

## Keys every `travel.presets` entry holds.
const KEYS: Array[String] = ["seed", "visual_seed", "terrain", "landing", "landing_clear", "deposit_spacing",
	"deposits", "unique", "warmth_drain_mult", "solar_mult", "storm", "temperature_offset", "sky", "sky_hold",
	"fog_density_mult", "night"]
## Keys of each `deposits` area: a deposit type, how many, and the circle (x, z, radius) they fall in.
const AREA_KEYS: Array[String] = ["type", "count", "x", "z", "radius"]
## Terraform keyframe colours a preset's `sky` block sets.
const SKY_KEYS: Array[String] = ["sky_top", "sky_horizon", "ground_horizon", "ground_bottom", "fog_color",
	"fog_albedo", "ambient", "sun"]
## Climate of a site without a preset (home): today's values.
const DEFAULT_CLIMATE := {"warmth_mult": 1.0, "solar_mult": 1.0, "storm": "normal", "temperature_offset": 0.0}


## Problems with every entry of `presets` (the `travel.presets` block) as readable lines, empty when all are valid:
## each is a globe site of `ids` other than `home_id`, passes `validate`, and its unique material is found at no
## other site and not at home (`home`, the deposit types home and the debug site use).
static func validate_all(presets: Variant, storm_modes: Variant, deposit_types: Dictionary, required: Variant,
		ids: Array[String], home_id: String, home: Array[String]) -> Array[String]:
	var errors: Array[String] = []
	if not presets is Dictionary:
		errors.append("travel.presets must be an object")
		return errors
	if not storm_modes is Dictionary or storm_modes.is_empty() or storm_modes.values().any(func(v: Variant) -> bool:
			return not _number(v) or float(v) < 0.0):
		errors.append("travel.storm_modes must map storm modes to interval multipliers >= 0 (0: no storms)")
		return errors
	if not required is Dictionary or required.keys().any(func(t: Variant) -> bool:
			return not deposit_types.has(t) or not _number(required[t])):
		errors.append("travel.preset_required must map deposit types to counts")
		return errors
	for id: String in presets:
		if not ids.has(id) or id == home_id:
			errors.append("travel.presets.%s must be a travel.sites id other than home" % id)
		errors.append_array(validate(id, presets[id], deposit_types, storm_modes, required))
	if errors.is_empty():
		errors.append_array(unique_errors(presets, home))
	return errors


## Problems with preset `preset` of site `id`, as readable lines (empty when it is valid). `deposit_types` is
## `deposits.types`, `storm_modes` the `travel.storm_modes` map and `required` the `travel.preset_required` map of
## deposit type to the fewest deposits every site holds (enough to build a Sabatier plant there).
static func validate(id: String, preset: Variant, deposit_types: Dictionary, storm_modes: Dictionary,
		required: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not preset is Dictionary:
		errors.append("travel.presets.%s must be an object" % id)
		return errors
	for key: String in KEYS:
		if not preset.has(key):
			errors.append("travel.presets.%s needs '%s'" % [id, key])
	if not errors.is_empty():
		return errors
	for key: String in ["seed", "visual_seed", "landing_clear", "deposit_spacing", "warmth_drain_mult", "solar_mult",
			"fog_density_mult"]:
		if not _number(preset[key]) or float(preset[key]) <= 0.0:
			errors.append("travel.presets.%s.%s must be a number > 0" % [id, key])
	if not _number(preset["temperature_offset"]):
		errors.append("travel.presets.%s.temperature_offset must be a number" % id)
	if not storm_modes.has(preset["storm"]):
		errors.append("travel.presets.%s.storm must be one of %s" % [id, ", ".join(storm_modes.keys())])
	errors.append_array(SiteTerrain.validate(id, preset["terrain"]))
	var landing: Variant = preset["landing"]
	if not landing is Dictionary or not _number(landing.get("x")) or not _number(landing.get("z")):
		errors.append("travel.presets.%s.landing must be {x, z} numbers" % id)
	var sky: Variant = preset["sky"]
	if not sky is Dictionary or SKY_KEYS.any(func(k: String) -> bool: return not _colour(sky.get(k))):
		errors.append("travel.presets.%s.sky needs colours %s" % [id, ", ".join(SKY_KEYS)])
	var night: Variant = preset["night"]
	if not night is Dictionary or night.values().any(func(v: Variant) -> bool: return not _colour(v)):
		errors.append("travel.presets.%s.night must map night look keys to colours" % id)
	var hold: Variant = preset["sky_hold"]
	if not hold is Array or hold.size() != 2 or hold.any(func(v: Variant) -> bool:
			return not _number(v) or float(v) < 0.0 or float(v) > 1.0):
		errors.append("travel.presets.%s.sky_hold must be [first, last] within 0..1" % id)
	var counts := deposit_counts(preset)
	var areas: Variant = preset["deposits"]
	if not areas is Array or areas.is_empty() or areas.any(func(area: Variant) -> bool:
			return not area is Dictionary or not AREA_KEYS.all(func(k: String) -> bool: return area.has(k)) \
				or not deposit_types.has(area["type"]) or not _number(area["count"]) or float(area["count"]) < 1.0 \
				or not _number(area["x"]) or not _number(area["z"]) or not _number(area["radius"]) \
				or float(area["radius"]) <= 0.0):
		errors.append("travel.presets.%s.deposits must be a list of {type (a deposit type), count >= 1, x, z, radius > 0}" % id)
		return errors
	var uniques := uniques_of(preset)
	if uniques.is_empty() or uniques.any(func(t: String) -> bool: return not deposit_types.has(t) or not counts.has(t)):
		errors.append("travel.presets.%s.unique must be a deposit type in its own deposits, or a list of them" % id)
	for type: String in required:
		if int(counts.get(type, 0)) < int(required[type]):
			errors.append("travel.presets.%s needs at least %d %s deposits" % [id, int(required[type]), type])
	return errors


## Lines for each preset of `presets` with a unique material also found at home (`home_types`) or in another
## preset's deposits; empty when every unique material exists at its own site only.
static func unique_errors(presets: Dictionary, home_types: Array[String]) -> Array[String]:
	var errors: Array[String] = []
	for id: String in presets:
		for unique in uniques_of(presets[id]):
			if home_types.has(unique):
				errors.append("travel.presets.%s.unique '%s' is also found at home" % [id, unique])
			for other: String in presets:
				if other != id and deposit_counts(presets[other]).has(unique):
					errors.append("travel.presets.%s.unique '%s' is also in travel.presets.%s.deposits" % [id, unique, other])
	return errors


## The unique materials of `preset`: its `unique` entry, a deposit type or a list of them; empty when it is neither.
static func uniques_of(preset: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var unique: Variant = preset.get("unique")
	for each: Variant in (unique if unique is Array else [unique]):
		if each is String and not each.is_empty():
			found.append(each)
	return found


## Deposit type to total count over the `deposits` areas of `preset`.
static func deposit_counts(preset: Dictionary) -> Dictionary:
	var counts := {}
	var areas: Variant = preset.get("deposits", [])
	if not areas is Array:
		return counts
	for area: Variant in areas:
		if area is Dictionary and area.get("type") is String and _number(area.get("count")):
			counts[area["type"]] = int(counts.get(area["type"], 0)) + int(area["count"])
	return counts


## Every deposit type named by a `type` entry anywhere in the `deposits` tuning block outside `deposits.types` (the
## fixed deposits, areas, ring and resource nodes home generates).
static func home_types(deposits_cfg: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for key: String in deposits_cfg:
		if key != "types":
			_collect_types(deposits_cfg[key], found)
	return found


## The climate of a site built from `preset`: {warmth_mult, solar_mult, storm (a `travel.storm_modes` key),
## temperature_offset}; `DEFAULT_CLIMATE` for an empty preset (home).
static func climate_of(preset: Dictionary) -> Dictionary:
	if preset.is_empty():
		return DEFAULT_CLIMATE.duplicate()
	return {"warmth_mult": float(preset.get("warmth_drain_mult", DEFAULT_CLIMATE["warmth_mult"])),
		"solar_mult": float(preset.get("solar_mult", DEFAULT_CLIMATE["solar_mult"])),
		"storm": str(preset.get("storm", DEFAULT_CLIMATE["storm"])),
		"temperature_offset": float(preset.get("temperature_offset", DEFAULT_CLIMATE["temperature_offset"]))}


## The climate of site `id` from `presets` (`travel.presets`); home and unknown ids get `DEFAULT_CLIMATE`.
static func climate(presets: Dictionary, id: String) -> Dictionary:
	return climate_of(presets.get(id, {}))


## The `storm` block a site with storm mode `mode` runs: empty when `modes[mode]` is 0 (no storms there), else a
## copy with `first_after` and `interval` stretched by that multiplier.
static func storm_config(storm_cfg: Dictionary, mode: String, modes: Dictionary) -> Dictionary:
	var mult := float(modes.get(mode, 1.0))
	if mult <= 0.0:
		return {}
	var cfg := storm_cfg.duplicate(true)
	for key: String in ["first_after", "interval"]:
		cfg[key] = [float(cfg[key][0]) * mult, float(cfg[key][1]) * mult]
	return cfg


## A copy of the `terraform` block whose keyframe colours are pulled towards the preset's `sky` colours, by
## `sky_hold[0]` at the first keyframe down to `sky_hold[1]` at the last, and whose `fog_density_mult` is scaled by
## the preset's; a site keeps its own sky as the planet greens.
static func look_terraform(terraform: Dictionary, preset: Dictionary) -> Dictionary:
	var cfg := terraform.duplicate(true)
	var frames: Array = cfg["keyframes"]
	var hold: Array = preset["sky_hold"]
	for i in frames.size():
		var amount := lerpf(float(hold[0]), float(hold[1]), float(i) / maxf(frames.size() - 1, 1))
		for key: String in preset["sky"]:
			if frames[i].has(key):
				frames[i][key] = "#" + Color(frames[i][key]).lerp(Color(preset["sky"][key]), amount).to_html(false)
		frames[i]["fog_density_mult"] = float(frames[i].get("fog_density_mult", 1.0)) * float(preset["fog_density_mult"])
	return cfg


## A copy of the `day` block with the preset's `night` colours over `day.night`.
static func look_day(day: Dictionary, preset: Dictionary) -> Dictionary:
	var cfg := day.duplicate(true)
	(cfg["night"] as Dictionary).merge(preset["night"], true)
	return cfg


## Where the deposits of `areas` fall, drawn from `rng` (the site's own generator): each area's `count` points at
## random in its circle, kept `clear` m from `landing`, `spacing` m from each other and within `limit` m of the
## centre; a point is retried up to `tries` times, then dropped. Returns [{type, at: Vector2}] in area order.
static func scatter(rng: RandomNumberGenerator, areas: Array, landing: Vector2, clear: float, spacing: float,
		limit: float, tries: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for area: Dictionary in areas:
		var centre := Vector2(float(area["x"]), float(area["z"]))
		for i in int(area["count"]):
			for attempt in tries:
				var at := centre + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * float(area["radius"])
				if at.distance_to(landing) < clear or at.length() > limit \
						or out.any(func(d: Dictionary) -> bool: return d["at"].distance_to(at) < spacing):
					continue
				out.append({"type": area["type"], "at": at})
				break
	return out


static func _collect_types(value: Variant, found: Array[String]) -> void:
	if value is Dictionary:
		if value.get("type") is String and not found.has(value["type"]):
			found.append(value["type"])
		for each: Variant in value.values():
			_collect_types(each, found)
	elif value is Array:
		for each: Variant in value:
			_collect_types(each, found)


static func _number(v: Variant) -> bool:
	return v is float or v is int


static func _colour(v: Variant) -> bool:
	return v is String and Color.html_is_valid(v)
