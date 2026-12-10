extends Node3D
## Main scene: reads tuning.json, builds the crater (terrain, drop pod, deposits, sky and
## light), spawns the player and points a marker at the first ice outcrop.
##
## Implements: design/game-brief.md (First minute, Look and references).

const TUNING_PATH := "res://src/data/tuning.json"
const TOAST_NOTES_PATH := "res://src/data/toast_notes.json"
const TERMINAL_LOGS_PATH := "res://src/data/terminal_logs.json"
const CLUES_PATH := "res://src/data/clues.json"
const ENDING_PATH := "res://src/data/ending.json"
const ENDING_TEXT_KEYS := ["not_installed", "decommission", "final", "results_title", "clues_format", "unit_format",
	"time_format", "results_prompt", "title", "tagline", "title_prompt", "paused", "pause_resume", "pause_restart"]
## Keys of the `pod` tuning block (the drop pod, its supply locker, starter kit and the kit and canister items).
const POD_KEYS := ["radius", "height", "door_half_width", "door_height", "cradle_z", "ramp_length", "scorch_radius",
	"locker_slots", "starter_kit", "stencil_format", "manifest_text", "refuel_text", "kit_id", "canister_id",
	"canister_o2", "canister_message", "kit_pod_message", "kit_room_message", "kit_reason", "kit_taken_message"]
const CLUE_TEXT_KEYS := ["refuel_prompt", "refuel_message", "fall_format"]
const GROUND_SHADER := preload("res://src/terraform/ground.gdshader")
const PLAYER_SCENE := preload("res://src/player/player.tscn")
const ENDING_SCENE := preload("res://src/story/ending.tscn")
## Canvas layer of the title, pause and results screens (above the HUD and the ending overlay).
const SCREENS_LAYER := 10
const REQUIRED_KEYS := {
	"pod": POD_KEYS,
	"base": BasePieces.CFG_KEYS,
	"map": MapScreen.KEYS,
	"player": ["walk_speed", "sprint_multiplier", "jump_speed", "gravity", "ground_accel", "air_accel",
		"step_height", "step_probe", "body_radius", "eye_height", "fov", "max_pitch_deg",
		"mouse_sensitivity"],
	"needs": ["o2_drain", "o2_sprint_mult", "o2_hungry_mult", "o2_refill_pod", "hunger_drain",
		"o2_low_threshold", "dispenser_range", "o2gen_refill", "o2gen_radius", "heater_refill", "heater_radius",
			"stage_relief", "warmth_refill_pod"],
	"day": ["day_seconds", "night_fraction", "start_time", "warmth_drain_day", "warmth_drain_night", "o2_night_mult",
		"drain_ramp", "sky_fade", "sun_fade", "look_epsilon", "night", "dusk_sun", "dusk_mix", "stars", "moon_distance",
		"moons", "lamp"],
	"death": ["signal_lost_seconds", "first_respawn_unit", "pickup_radius"],
	"shelter": ["recipe", "radius"],
	"effects": ["machines", "shelter", "foot_dust", "mining", "jetpack"],
	"clues": ["fall_speed", "look_range", "look_angle_deg"],
	"placement": ["grid", "reach", "ray_limit", "max_slope_spread", "terraform_boost", "off_node_reason",
		"inside_rim_reason"],
	"mining": ["interval", "range", "piece_flight_time", "spray_count"],
	"deposits": ["types", "min_spacing", "fixed", "areas", "ring", "respawn_seconds", "nodes", "after_nodes_seed_offset"],
	"world": ["terrain_seed", "cell", "rim_start", "rim_end", "rim_height", "pad_radius",
		"pad_blend", "basin", "mesa", "volumetric_fog", "regions",
		"rim_shape", "highlands", "boundary"],
	"recipes": ["cost_growth", "where_found", "list"],
	"light": ["sun_energy", "ambient_energy", "exposure", "fog_density", "fog_sky_affect", "fog_aerial_perspective",
		"fog_sun_scatter", "volumetric_fog_density", "volumetric_fog_length", "volumetric_fog_anisotropy", "sky_curve",
		"sun_curve", "sun_angle_max", "sun_angular_distance", "shadow_max_distance", "shadow_splits"],
	"terraform": ["rates", "resistance", "stage_thresholds", "stage_names", "milestone_step", "look_epsilon",
		"toast_seconds", "terminal_range", "moss", "water", "keyframes"],
	"scenery": ["update_epsilon", "clear_habitat", "clear_deposit", "kinds", "patches", "nursery", "seeder"],
	"ending": ["start_delay", "length", "visor_lift", "hud_lift_px", "flash", "flash_alpha", "stand", "time_of_day",
		"camera", "head_hidden_below", "texts", "type_speed", "text_fade", "landers", "lander_height", "glow_fade",
		"dust_height", "dust_fade", "dust_spread", "eyes_dim", "eye_energy", "slump", "hold_arm_deg", "slump_arm_deg",
		"slump_head_deg", "slump_roll_deg", "slump_lean_deg", "helmet_turn_deg", "fade"],
	"north_cap": NorthCap.KEYS,
	"items": [],
	"power": PowerGrid.KEYS,
	"deconstruct": Placement.DECONSTRUCT_KEYS,
	"equipment": Equipment.KEYS,
	"backpack": Backpack.KEYS,
	"stations": [],
	"producers": Producers.KEYS,
	"food": ["foods", "restore", "auto_below", "eaten_format", "not_hungry_message", "bioreactor"],
	"title": ["orbit_radius", "orbit_height", "orbit_seconds", "look_height"],
	"storm": ["first_after", "interval", "forecast_seconds", "clearing_seconds", "ramp_seconds", "forecast_fog",
		"machine_rate_mult", "indoor_fade_seconds", "indoor_wind", "fog_color", "sky_affect", "sizes", "dust", "wall", "machine_tint", "grit", "wind"],
}
const REGION_KEYS := ["id", "kind", "toast", "warmth_mult", "cap_x", "cap_z", "cap_radius", "cap_blend",
	"cap_height", "cap_relief", "pass_start", "pass_end", "pass_half_width", "pass_wall", "cap_blend_in", "cap_warp", "cap_swell",
	"cap_dither"]
## Keys of `world.rim_shape` (the rim crest's wander, gaps and outcrops), each of its `gaps`,
## `world.highlands` (the ground outside the rim) and `world.boundary` (the map's edge and ground pieces).
const RIM_KEYS := ["radius_wobble", "height_wobble", "frequency", "region_clear", "gap_shoulder_deg", "gap_jitter_deg",
	"gaps", "outcrop_height", "outcrop_frequency", "outcrop_threshold", "outcrop_sharpness", "outcrop_reach"]
## Keys of each `effects` block (machine animations, shelter lamp, foot dust, mining spray, jetpack flame)
## and of `effects.machines.steam`.
const EFFECT_KEYS := {
	"machines": ["fan_speed", "blink_period", "blink_on", "light_color", "light_energy", "steam"],
	"shelter": ["lamp_color", "lamp_energy", "lamp_range", "lamp_height"],
	"foot_dust": ["amount", "lifetime", "min_speed", "speed", "size", "spread", "color", "alpha", "sprint_scale"],
	"mining": ["chip_size", "shade", "dust_amount", "dust_lifetime", "dust_speed", "dust_size", "dust_spread", "dust_alpha"],
	"jetpack": ["amount", "lifetime", "speed", "size", "spread", "colors", "light_color", "light_energy", "light_range",
		"nozzles"],
}
const STEAM_KEYS := ["amount", "lifetime", "speed", "size", "spread", "color", "alpha"]
const GAP_KEYS := ["deg", "half_width_deg", "depth"]
const HIGHLAND_KEYS := ["height", "amplitude", "fall", "frequency", "octaves", "warp", "warp_frequency"]
const BOUNDARY_KEYS := ["radius", "rise_start", "rise_height", "mesh_half", "fine_half", "coarse_cell", "tile"]
const SURFACE_KEYS := ["macro_frequency", "macro_amount", "flat_up", "flat_dust", "hollow_dust", "dust_max", "relief_reach",
	"steep_from", "steep_to", "steep_dark", "jitter", "normal_soften", "detail_amount", "detail_scale", "detail_far", "macro_outside", "colors"]
const ICE_KEYS := ["apron_reach", "apron_height", "apron_warp", "flow_count", "flow_height", "scarp_height",
	"scarp_width", "ice_band", "knob_frequency", "knob_height", "colors", "cliffs", "outline_noise", "outline_frequency",
	"apron_sprawl", "band_gaps"]
const ICE_COLOR_KEYS := ["dust", "furrow", "rock", "rock_light", "ice", "ice_blue"]
## Keys of a plains region's `plains` look block, its colours and its `moss` range.
const PLAINS_KEYS := ["lobe_frequency", "lobe_warp", "lobe_overlap", "flow_layers", "front_height", "front_width", "hollow_width",
	"hollow_depth", "dust_frequency", "dust_stretch", "dust_threshold", "dust_amount", "hollow_dust", "colors", "moss",
	"puddles", "olympus"]
const PLAINS_COLOR_KEYS := ["basalt", "basalt_light", "basalt_blue", "front", "dust"]
const CLIFF_KEYS := ["x", "z", "length", "width", "height", "shape", "angle", "roundness", "skew"]
const MOSS_KEYS := ["start", "strength", "color_dark", "color_light"]
const WATER_KEYS := ["visible_from", "color", "alpha", "radius_scale"]
const SCENERY_KEYS := {
	"patches": ["machines", "radius", "grow_seconds", "repaint_seconds", "strength"],
	"nursery": ["sapling_interval", "sapling_grow_seconds"],
	"seeder": ["puff_seconds", "amount", "speed_min", "speed_max", "spread", "color"],
}
const STAGE_COUNT := 4
const WATER_HEIGHT := 0.04
const WATER_SEGMENTS := 28
const WATER_ROUGHNESS := 0.15
const DEPOSIT_KEYS := ["label", "units", "radius", "collide_radius", "height", "color", "accent"]
const RECIPE_KEYS := ["id", "label", "unlock_percent", "cost", "footprint"]
const MARKER_COLOR := Color("ff9a3c")
const MARKER_HEIGHT := 5.0
const MARKER_SPIN_SECONDS := 3.0
const SUN_DIRECTION := Vector3(0.45, 0.5, 0.75)
## Directional shadow mode for each `light.shadow_splits` count the sun supports.
const SHADOW_MODES := {1: DirectionalLight3D.SHADOW_ORTHOGONAL, 2: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
	4: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS}

var _tuning: Dictionary
var _terrain: Terrain
var _pod: DropPod
## The only generator that may affect gameplay (deposit placement and respawns).
var _rng := RandomNumberGenerator.new()
## Look-only variation (deposit shapes, scenery layout); never feeds gameplay.
var _visual_rng := RandomNumberGenerator.new()
var _respawn: DepositRespawn
## Places and respawns the `after_nodes` deposit areas with its own generator, so they never shift a gameplay draw.
var _late_respawn: DepositRespawn
var _first_ice: Deposit
var _env: Environment
var _sky_material: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _ground_material: ShaderMaterial
var _water: MeshInstance3D
var _toast_data: Dictionary
var _terminal_logs: Dictionary
var _terraform: Terraform
var _paint: TerrainPaint
var _placement: Placement
var _power_grid: PowerGrid
var _bioreactors: Bioreactors
var _player: Player
var _look: WorldLook
var _day_night: DayNight
var _storm: DustStorm
var _unit_respawn: Respawn
var _clue_texts: Dictionary
var _clues: Clues
var _ending_texts: Dictionary
## User launch args; empty when the scene was reloaded from the results or pause screen.
var _args: PackedStringArray
## Seconds of play (not counting title, pause or ending), for the results screen.
var _play_seconds: float = 0.0
var _playing: bool = false
var _screens := CanvasLayer.new()
var _pause_menu := PauseMenu.new()
## The first-ice beacon's diamond and pole, hidden for the ending.
var _beacon: Array[Node3D] = []


func _ready() -> void:
	var load_as := Title.next_load
	Title.next_load = Title.Load.LAUNCH
	_args = OS.get_cmdline_user_args() if load_as == Title.Load.LAUNCH else PackedStringArray()
	if not _load_tuning():
		get_tree().quit(1)
		return
	_rng.seed = int(_tuning["seed"])
	_visual_rng.seed = int(_tuning["seed"]) + 1000
	Machine.setup_effects(_tuning["effects"])
	_build_terrain()
	_build_pod()
	_build_sky_and_light()
	_build_water()
	_place_deposits()
	_spawn_player()
	_place_resource_nodes()
	for entry: Dictionary in _player.machines.list:
		_placement.claim_node(entry)
	_scatter_rocks()
	_build_map(_player)
	_build_screens(load_as == Title.Load.TITLE or (load_as == Title.Load.LAUNCH and (_args.is_empty() or _args.has("--title"))))


func _process(delta: float) -> void:
	if _playing:
		_play_seconds += delta


func _load_tuning() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	if not parsed is Dictionary:
		push_error("tuning.json is missing or not a JSON object: " + TUNING_PATH)
		return false
	_tuning = parsed
	if not _tuning.has("seed"):
		push_error("tuning.json: missing 'seed'")
		return false
	for section: String in REQUIRED_KEYS:
		if not _tuning.get(section) is Dictionary:
			push_error("tuning.json: missing section '%s'" % section)
			return false
		for key: String in REQUIRED_KEYS[section]:
			if not _tuning[section].has(key):
				push_error("tuning.json: missing '%s.%s'" % [section, key])
				return false
	var types: Dictionary = _tuning["deposits"]["types"]
	for type: String in types:
		for key: String in DEPOSIT_KEYS:
			if not types[type].has(key):
				push_error("tuning.json: missing 'deposits.types.%s.%s'" % [type, key])
				return false
	for entry: Dictionary in _tuning["deposits"]["fixed"] + _tuning["deposits"]["areas"]:
		if not types.has(entry.get("type", "")):
			push_error("tuning.json: deposit entry with unknown type: %s" % entry)
			return false
	if not _tuning["deposits"]["fixed"].any(func(entry: Dictionary) -> bool: return entry["type"] == "ice"):
		push_error("tuning.json: 'deposits.fixed' needs an ice entry (the first-minute marker target)")
		return false
	if not _validate_resource_nodes():
		return false
	if not _validate_deposit_regions():
		return false
	if not _validate_items():
		return false
	if not _validate_pod():
		return false
	var items: Dictionary = _tuning["items"]
	for type: String in types.keys() + items.keys():
		if not _tuning["recipes"]["where_found"].has(type):
			push_error("tuning.json: missing 'recipes.where_found.%s'" % type)
			return false
	for entry: Dictionary in _tuning["recipes"]["list"]:
		for key: String in RECIPE_KEYS:
			if not entry.has(key):
				push_error("tuning.json: recipe %s missing '%s'" % [entry.get("id", "?"), key])
				return false
		for material: String in entry["cost"]:
			if not types.has(material) and not items.has(material):
				push_error("tuning.json: recipe %s costs unknown material '%s'" % [entry["id"], material])
				return false
	if float(_tuning["death"]["signal_lost_seconds"]) <= 0.0 or float(_tuning["death"]["pickup_radius"]) <= 0.0:
		push_error("tuning.json: death.signal_lost_seconds and death.pickup_radius must be > 0")
		return false
	return _validate_power() and _validate_equipment() and _validate_backpack() and _validate_storage() and _validate_stations() and _validate_producers() and _validate_food() and _validate_world() and _validate_surface() and _validate_north_cap() and _validate_terraform() and _validate_scenery() and _validate_day() and _validate_light() and _validate_storm() and _validate_shelter() and _validate_effects() and _validate_hud() and _validate_build() and _validate_base() and _validate_grids() and _validate_map() and _load_texts()


## The map's keys name real keys, its counts and sizes are positive, the zoom range is ordered, every colour is
## valid, a `tab_colors` entry names a `recipes.tabs` label, and the pin label and pins line take their numbers.
func _validate_map() -> bool:
	var cfg: Dictionary = _tuning["map"]
	for key: String in ["key", "centre_key"]:
		if OS.find_keycode_from_string(str(cfg[key])) == KEY_NONE:
			push_error("tuning.json: map.%s must name a key, got '%s'" % [key, cfg[key]])
			return false
	for key: String in ["resolution", "max_pins"]:
		if int(cfg[key]) < 1:
			push_error("tuning.json: map.%s must be >= 1" % key)
			return false
	for key: String in ["panel_width", "reveal_radius", "reveal_step", "fog_feather", "zoom_min", "drag_threshold",
			"pin_pick_px", "relief", "light_elevation_deg", "icon_px", "pole_px", "deposit_px", "arrow_px"]:
		if float(cfg[key]) <= 0.0:
			push_error("tuning.json: map.%s must be > 0" % key)
			return false
	if float(cfg["panel_width"]) > 1.0 or float(cfg["hillshade"]) < 0.0 or float(cfg["hillshade"]) > 1.0:
		push_error("tuning.json: map.panel_width must be in (0, 1] and map.hillshade in [0, 1]")
		return false
	if float(cfg["zoom_step"]) <= 1.0 or float(cfg["zoom_max"]) < float(cfg["zoom_min"]) \
			or float(cfg["open_zoom"]) < float(cfg["zoom_min"]) or float(cfg["open_zoom"]) > float(cfg["zoom_max"]):
		push_error("tuning.json: map needs zoom_step > 1 and zoom_min <= open_zoom <= zoom_max")
		return false
	if not cfg["tab_colors"] is Dictionary:
		push_error("tuning.json: map.tab_colors must be an object of recipes.tabs label -> colour")
		return false
	var labels: Array = _tuning["recipes"]["tabs"].map(func(tab: Dictionary) -> String: return tab["label"])
	var colors: Array = ["pin_color", "low_color", "high_color", "fog_color", "outside_color", "pod_color",
		"player_color", "floor_color", "station_color", "machine_color", "pole_color", "outpost_color"].map(
			func(key: String) -> Variant: return cfg[key])
	for label: String in cfg["tab_colors"]:
		if not labels.has(label):
			push_error("tuning.json: map.tab_colors.%s is not a recipes.tabs label" % label)
			return false
		colors.append(cfg["tab_colors"][label])
	for value: Variant in colors:
		if not value is String or not Color.html_is_valid(value):
			push_error("tuning.json: map colour '%s' is not a valid colour" % [value])
			return false
	if str(cfg["pin_label"]).count("%d") != 1 or str(cfg["pins_format"]).count("%d") != 2:
		push_error("tuning.json: map.pin_label needs one %d and map.pins_format two")
		return false
	return true


## Every `effects` block and key is present; particle counts are at least 1, times and energies positive,
## ranges [min, max] pairs with 0 <= min <= max, colours valid, and each jetpack nozzle an [x, y, z] offset.
func _validate_effects() -> bool:
	var cfg: Dictionary = _tuning["effects"]
	var errors: Array[String] = []
	for block: String in EFFECT_KEYS:
		if not cfg[block] is Dictionary:
			errors.append("'effects.%s' must be an object" % block)
			continue
		for key: String in EFFECT_KEYS[block]:
			if not cfg[block].has(key):
				errors.append("missing 'effects.%s.%s'" % [block, key])
	if errors.is_empty() and not cfg["machines"]["steam"] is Dictionary:
		errors.append("'effects.machines.steam' must be an object")
	if errors.is_empty():
		for key: String in STEAM_KEYS:
			if not cfg["machines"]["steam"].has(key):
				errors.append("missing 'effects.machines.steam.%s'" % key)
	if not errors.is_empty():
		push_error("tuning.json: effects: " + "; ".join(errors))
		return false
	var machines: Dictionary = cfg["machines"]
	var emitters := {"machines.steam": machines["steam"], "foot_dust": cfg["foot_dust"], "jetpack": cfg["jetpack"]}
	for name: String in emitters:
		var block: Dictionary = emitters[name]
		if int(block["amount"]) < 1 or float(block["lifetime"]) <= 0.0:
			errors.append("%s.amount must be >= 1 and lifetime > 0" % name)
		for key: String in ["speed", "size"]:
			if not _is_range(block[key]):
				errors.append("%s.%s must be [min, max] with 0 <= min <= max" % [name, key])
	var mining: Dictionary = cfg["mining"]
	for key: String in ["chip_size", "dust_speed", "dust_size"]:
		if not _is_range(mining[key]):
			errors.append("mining.%s must be [min, max] with 0 <= min <= max" % key)
	if int(mining["dust_amount"]) < 1 or float(mining["dust_lifetime"]) <= 0.0 or not (float(mining["shade"]) >= 0.0 and float(mining["shade"]) <= 1.0):
		errors.append("mining.dust_amount must be >= 1, dust_lifetime > 0 and shade within 0..1")
	if float(machines["fan_speed"]) < 0.0 or float(machines["blink_period"]) <= 0.0 \
			or not (float(machines["blink_on"]) > 0.0 and float(machines["blink_on"]) < float(machines["blink_period"])):
		errors.append("machines.fan_speed must be >= 0 and blink_on between 0 and blink_period")
	var shelter: Dictionary = cfg["shelter"]
	if float(shelter["lamp_energy"]) <= 0.0 or float(shelter["lamp_range"]) <= 0.0 \
			or not (float(shelter["lamp_height"]) > 0.0 and float(shelter["lamp_height"]) < MachineModels.SHELTER_RADIUS):
		errors.append("shelter.lamp_energy and lamp_range must be > 0 and lamp_height inside the dome")
	var jet: Dictionary = cfg["jetpack"]
	if float(jet["light_energy"]) <= 0.0 or float(jet["light_range"]) <= 0.0 or float(machines["light_energy"]) <= 0.0:
		errors.append("jetpack.light_energy, jetpack.light_range and machines.light_energy must be > 0")
	var colors: Array = [machines["light_color"], machines["steam"]["color"], shelter["lamp_color"], cfg["foot_dust"]["color"],
		jet["light_color"]]
	if not jet["colors"] is Array or jet["colors"].size() < 2:
		errors.append("jetpack.colors needs at least two colours")
	else:
		colors.append_array(jet["colors"])
	for color: Variant in colors:
		if not color is String or not Color.html_is_valid(color):
			errors.append("'%s' is not a colour" % [color])
	if not jet["nozzles"] is Array or jet["nozzles"].is_empty():
		errors.append("jetpack.nozzles needs at least one [x, y, z] offset")
	else:
		for nozzle: Variant in jet["nozzles"]:
			if not nozzle is Array or nozzle.size() != 3 or nozzle.any(func(v: Variant) -> bool: return not v is float):
				errors.append("jetpack.nozzles entry %s is not [x, y, z]" % [nozzle])
	if not errors.is_empty():
		push_error("tuning.json: effects: " + "; ".join(errors))
		return false
	return true


func _is_range(value: Variant) -> bool:
	return value is Array and value.size() == 2 and value[0] is float and value[1] is float \
		and 0.0 <= value[0] and value[0] <= value[1]


## Every `hud` layout key is present; paddings and widths positive, banner lines and visible toasts at
## least 1, and the message, prompt and placement rows fractions of the height in that order within (0.3, 0.9).
func _validate_hud() -> bool:
	var cfg: Dictionary = _tuning["hud"]
	for key: String in PlayerHud.LAYOUT_KEYS:
		if not cfg.has(key):
			push_error("tuning.json: missing 'hud.%s'" % key)
			return false
	for key: String in ["visor_padding", "band_gap", "banner_max_width", "toast_max_width"]:
		if float(cfg[key]) <= 0.0:
			push_error("tuning.json: hud.%s must be > 0" % key)
			return false
	if int(cfg["banner_max_lines"]) < 1 or int(cfg["toast_max_visible"]) < 1:
		push_error("tuning.json: hud.banner_max_lines and hud.toast_max_visible must be >= 1")
		return false
	var rows: Array[float] = [float(cfg["message_y"]), float(cfg["prompt_y"]), float(cfg["placement_y"])]
	if rows[0] <= 0.3 or rows[0] > rows[1] or rows[1] > rows[2] or rows[2] >= 0.9:
		push_error("tuning.json: hud.message_y <= prompt_y <= placement_y must lie within (0.3, 0.9)")
		return false
	return true


## The shelter's recipe must be a listed outside-the-rim recipe, and its refill radius must be positive and
## inside the dome wall.
func _validate_shelter() -> bool:
	var cfg: Dictionary = _tuning["shelter"]
	var found := false
	for entry: Dictionary in _tuning["recipes"]["list"]:
		if entry["id"] == cfg["recipe"]:
			found = entry.get("outside_rim", false)
	if not found:
		push_error("tuning.json: shelter.recipe '%s' must be a recipe with \"outside_rim\": true" % cfg["recipe"])
		return false
	if float(cfg["radius"]) <= 0.0 or float(cfg["radius"]) >= MachineModels.SHELTER_RADIUS:
		push_error("tuning.json: shelter.radius must be > 0 and < the dome wall (%.1f m)" % MachineModels.SHELTER_RADIUS)
		return false
	return true


## Equipment needs one entry per `Equipment.IDS` id with a known-material cost, positive effect values, a
## tank at least the base capacity and a jetpack fuel that is a made item.
func _validate_equipment() -> bool:
	var cfg: Dictionary = _tuning["equipment"]
	var errors: Array[String] = []
	var ids: Array[String] = []
	for entry: Dictionary in cfg["list"]:
		for key: String in Equipment.ENTRY_KEYS:
			if not entry.has(key):
				errors.append("entry %s missing '%s'" % [entry.get("id", "?"), key])
		if not entry.has("id") or not entry.get("cost") is Dictionary:
			continue
		ids.append(entry["id"])
		for material: String in entry["cost"]:
			if not _tuning["deposits"]["types"].has(material) and not _tuning["items"].has(material):
				errors.append("%s costs unknown material '%s'" % [entry["id"], material])
	if ids != Equipment.IDS:
		errors.append("list must hold exactly %s in that order" % [Equipment.IDS])
	if not cfg["jetpack"] is Dictionary:
		errors.append("missing 'jetpack' block")
	else:
		for key: String in Equipment.JETPACK_KEYS:
			if not cfg["jetpack"].has(key):
				errors.append("missing 'jetpack.%s'" % key)
		if errors.is_empty():
			for key: String in ["thrust", "max_seconds", "seconds_per_fuel"]:
				if float(cfg["jetpack"][key]) <= 0.0:
					errors.append("jetpack.%s must be > 0" % key)
			if not _tuning["items"].has(cfg["jetpack"]["fuel"]):
				errors.append("jetpack.fuel '%s' is not in 'items'" % cfg["jetpack"]["fuel"])
	if float(cfg["boots_walk_speed"]) <= 0.0 or float(cfg["install_seconds"]) <= 0.0:
		errors.append("boots_walk_speed and install_seconds must be > 0")
	if float(cfg["tank_o2_max"]) < Needs.MAX:
		errors.append("tank_o2_max must be at least %d" % Needs.MAX)
	if int(cfg["rack_slots"]) <= 0:
		errors.append("rack_slots must be > 0")
	if float(cfg["craft_seconds"]) <= 0.0:
		errors.append("craft_seconds must be > 0")
	for key: String in ["slot_text", "owned_message", "rack_busy_message", "locked_format"]:
		if not cfg[key] is String or str(cfg[key]).is_empty():
			errors.append("%s must be a non-empty string" % key)
	for id: String in Equipment.IDS:
		if not _tuning["items"].has(id) or int(_tuning["backpack"]["stack_limits"].get(id, 0)) != 1:
			errors.append("piece '%s' must be an item with backpack stack limit 1" % id)
	if not errors.is_empty():
		push_error("tuning.json: equipment: " + "; ".join(errors))
		return false
	return true


## The backpack needs a positive slot count, a positive whole stack limit for every deposit type and made
## item (and none for unknown materials) and a full-backpack line.
func _validate_backpack() -> bool:
	var cfg: Dictionary = _tuning["backpack"]
	var errors: Array[String] = []
	if int(cfg["slots"]) <= 0:
		errors.append("slots must be > 0")
	if not cfg["stack_limits"] is Dictionary:
		errors.append("stack_limits must be an object")
	else:
		var limits: Dictionary = cfg["stack_limits"]
		var known: Array = _tuning["deposits"]["types"].keys() + _tuning["items"].keys()
		for type: String in known:
			if not limits.has(type) or int(limits[type]) <= 0:
				errors.append("stack_limits.%s must be > 0" % type)
		for type: String in limits:
			if not known.has(type):
				errors.append("stack_limits names unknown material '%s'" % type)
	if not cfg["full_message"] is String or cfg["full_message"] == "":
		errors.append("full_message must be a non-empty string")
	if not errors.is_empty():
		push_error("tuning.json: backpack: " + "; ".join(errors))
		return false
	return true


## Slot counts, the stack limit and the ranges must be positive, the crate recipe must exist and the
## strings must be set (the formats with one `%s`).
## The build tabs name every recipe exactly once; the deconstruct hold, reach and aim height are positive and its
## texts are format strings with one `%s`.
func _validate_build() -> bool:
	var errors: Array[String] = []
	var tabs: Variant = _tuning["recipes"].get("tabs")
	var seen: Dictionary = {}
	if not tabs is Array or tabs.is_empty():
		errors.append("recipes.tabs must be a non-empty list")
	else:
		for entry: Variant in tabs:
			if not entry is Dictionary or not entry.get("label") is String or not entry.get("ids") is Array:
				errors.append("each recipes.tabs entry needs a 'label' string and an 'ids' list")
				continue
			for id: Variant in entry["ids"]:
				if seen.has(id):
					errors.append("recipe '%s' is in more than one tab" % id)
				seen[id] = true
				if not _tuning["recipes"]["list"].any(func(recipe: Dictionary) -> bool: return recipe["id"] == id):
					errors.append("tab '%s' names unknown recipe '%s'" % [entry["label"], id])
	for recipe: Dictionary in _tuning["recipes"]["list"]:
		if not seen.has(recipe["id"]):
			errors.append("recipe '%s' is in no tab" % recipe["id"])
	var cfg: Dictionary = _tuning["deconstruct"]
	for key: String in ["hold_seconds", "reach", "aim_height"]:
		if not (cfg[key] is float or cfg[key] is int) or float(cfg[key]) <= 0.0:
			errors.append("deconstruct.%s must be a number > 0" % key)
	for key: String in ["prompt_format", "done_format"]:
		if not cfg[key] is String or str(cfg[key]).count("%s") != 1:
			errors.append("deconstruct.%s must be a string with one %%s" % key)
	if not errors.is_empty():
		push_error("tuning.json: " + "; ".join(errors))
		return false
	return true


## Checks `grids`: the render size and the menus' tile sizes in px, and their column counts.
## `base`: the grid cell and the numbers > 0, the texts strings, and every base piece a recipe in the tab list.
func _validate_base() -> bool:
	var errors: Array[String] = []
	var cfg: Dictionary = _tuning["base"]
	for key: String in BasePieces.CFG_KEYS:
		var value: Variant = cfg[key]
		if key.ends_with("_text") or key.ends_with("_reason"):
			if not value is String or str(value).is_empty():
				errors.append("base.%s must be a non-empty string" % key)
		elif not (value is float or value is int) or float(value) <= 0.0:
			errors.append("base.%s must be a number > 0" % key)
	if errors.is_empty() and (float(cfg["grid"]) < 2.5 or float(cfg["grid"]) > 4.0):
		errors.append("base.grid must lie within 2.5-4 m (the cradle fits one cell)")
	for id: String in BasePieces.STATION_KINDS:
		if BasePieces.STATION_KINDS[id] == "queue" and not _tuning["stations"].has(id):
			errors.append("crafted station '%s' needs a 'stations.%s' block for its queue" % [id, id])
	for id: String in BasePieces.ROLES:
		if not _tuning["recipes"]["list"].any(func(recipe: Dictionary) -> bool: return recipe["id"] == id):
			errors.append("base piece '%s' must be a recipe" % id)
	if not errors.is_empty():
		push_error("tuning.json: " + "; ".join(errors))
		return false
	return true


func _validate_grids() -> bool:
	var cfg: Variant = _tuning.get("grids")
	if not cfg is Dictionary:
		push_error("tuning.json: missing section 'grids'")
		return false
	var errors: Array[String] = []
	for key: String in ["icon_px", "build_tile", "slot_tile", "transfer_tile", "fab_tile", "queue_tile", "min_tile"]:
		var value: Variant = cfg.get(key)
		if not (value is float or value is int) or float(value) < 32.0 or float(value) > 512.0:
			errors.append("grids.%s must be a number of px in 32..512" % key)
	for key: String in ["build_columns", "inventory_columns"]:
		var value: Variant = cfg.get(key)
		if not (value is float or value is int) or int(value) != float(value) or int(value) < 1 or int(value) > 8:
			errors.append("grids.%s must be a whole number in 1..8" % key)
	var fraction: Variant = cfg.get("panel_max_width")
	if not (fraction is float or fraction is int) or float(fraction) < 0.3 or float(fraction) > 1.0:
		errors.append("grids.panel_max_width must be a fraction of the visor width in 0.3..1.0")
	var pieces := Equipment.new(_tuning["equipment"])
	var suit: Variant = cfg.get("suit_slots")
	if not suit is Array or (suit as Array).is_empty():
		errors.append("grids.suit_slots must be a non-empty list")
	else:
		for entry: Variant in suit:
			if not entry is Dictionary or not entry.get("slot") is String or not entry.get("label") is String \
					or not entry.get("id") is String or not entry.get("side") in ["left", "right"] \
					or not (entry.get("row") is float or entry.get("row") is int) or int(entry["row"]) < 0 \
					or int(entry["row"]) > 3 or not entry.get("anchor") is Array or entry["anchor"].size() != 2:
				errors.append("grids.suit_slots: each entry needs slot, label, id, side left/right, row 0..3, anchor [x, y]")
				continue
			for v: Variant in entry["anchor"]:
				if not (v is float or v is int) or float(v) < 0.0 or float(v) > 1.0:
					errors.append("grids.suit_slots.%s: anchor values must be fractions 0..1" % entry["slot"])
			if entry["id"] == "" and not entry.get("empty") is String:
				errors.append("grids.suit_slots.%s: an empty slot needs an 'empty' label" % entry["slot"])
			elif entry["id"] != "" and not pieces.has(entry["id"]):
				errors.append("grids.suit_slots.%s: unknown equipment '%s'" % [entry["slot"], entry["id"]])
	if not errors.is_empty():
		push_error("tuning.json: " + "; ".join(errors))
		return false
	return true


func _validate_storage() -> bool:
	var cfg: Dictionary = _tuning["storage"]
	var errors: Array[String] = []
	for key: String in Storage.KEYS:
		if not cfg.has(key):
			errors.append("missing '%s'" % key)
	if not errors.is_empty():
		push_error("tuning.json: storage: " + "; ".join(errors))
		return false
	for key: String in ["crate_slots", "locker_slots", "stack_limit"]:
		if int(cfg[key]) <= 0:
			errors.append("%s must be > 0" % key)
	for key: String in ["pull_range", "interact_range"]:
		if float(cfg[key]) <= 0.0:
			errors.append("%s must be > 0" % key)
	if not _tuning["recipes"]["list"].any(func(entry: Dictionary) -> bool: return entry["id"] == cfg["crate_recipe"]):
		errors.append("crate_recipe '%s' is not a recipe" % cfg["crate_recipe"])
	for key: String in ["crate_label", "locker_label", "full_message"]:
		if not cfg[key] is String or cfg[key] == "":
			errors.append("%s must be a non-empty string" % key)
	for key: String in ["prompt_format", "from_storage_format"]:
		if not cfg[key] is String or cfg[key].count("%s") != 1:
			errors.append("%s must be a string with one %%s" % key)
	if not errors.is_empty():
		push_error("tuning.json: storage: " + "; ".join(errors))
		return false
	return true


## `stations` holds the fabricator and maps each station id to its block; each must pass `_validate_station`.
func _validate_stations() -> bool:
	if not _tuning["stations"] is Dictionary or not _tuning["stations"].has("fabricator"):
		push_error("tuning.json: stations must be an object with a 'fabricator' entry")
		return false
	for station: String in _tuning["stations"]:
		if not _validate_station(station):
			return false
	return true


## Every key present, a crafted queue station, a positive queue size, interact range and per-recipe time
## and units, unique recipe ids each making an item from `items` (`makes`, else the id) for a positive whole
## cost in deposit materials or items, and the lines set (the missing format with one `%s`).
func _validate_station(station: String) -> bool:
	var cfg: Dictionary = _tuning["stations"][station]
	var errors: Array[String] = []
	if BasePieces.STATION_KINDS.get(station, "") != "queue":
		errors.append("not a crafted queue station in BasePieces.STATION_KINDS")
	for key: String in Fabricator.KEYS:
		if not cfg.has(key):
			errors.append("missing '%s'" % key)
	if not errors.is_empty():
		push_error("tuning.json: stations.%s: " % station + "; ".join(errors))
		return false
	if int(cfg["queue_size"]) <= 0:
		errors.append("queue_size must be > 0")
	if float(cfg["interact_range"]) <= 0.0:
		errors.append("interact_range must be > 0")
	for key: String in ["label", "prompt", "waiting_message", "queue_full_message", "no_room_message"]:
		if not cfg[key] is String or cfg[key] == "":
			errors.append("%s must be a non-empty string" % key)
	if not cfg["missing_format"] is String or cfg["missing_format"].count("%s") != 1:
		errors.append("missing_format must be a string with one %s")
	if not cfg["recipes"] is Array or cfg["recipes"].is_empty():
		errors.append("recipes must be a non-empty list")
	else:
		var ids: Array[String] = []
		for entry: Variant in cfg["recipes"]:
			if not entry is Dictionary or not Fabricator.RECIPE_KEYS.all(func(key: String) -> bool: return entry.has(key)):
				errors.append("each recipe needs %s" % ", ".join(Fabricator.RECIPE_KEYS))
				continue
			var id: String = entry["id"]
			if ids.has(id):
				errors.append("recipe id '%s' is used twice" % id)
			ids.append(id)
			if not _tuning["items"].has(entry.get("makes", id)):
				errors.append("recipe '%s' does not make an item in 'items'" % id)
			if float(entry["seconds"]) <= 0.0 or int(entry["units"]) <= 0:
				errors.append("recipe '%s': seconds and units must be > 0" % id)
			if not entry["cost"] is Dictionary or entry["cost"].is_empty():
				errors.append("recipe '%s': cost must be a non-empty object" % id)
				continue
			for material: String in entry["cost"]:
				if not (_tuning["deposits"]["types"].has(material) or _tuning["items"].has(material)) \
						or int(entry["cost"][material]) <= 0:
					errors.append("recipe '%s': cost '%s' must be a material or item with a positive amount" % [id, material])
	if not errors.is_empty():
		push_error("tuning.json: stations.%s: " % station + "; ".join(errors))
		return false
	return true


## Every key present, a positive collect range and font size, the formats set, and each entry a recipe
## machine making an item from `items`, with positive seconds per unit, store size and label height.
func _validate_producers() -> bool:
	var cfg: Dictionary = _tuning["producers"]
	var errors: Array[String] = []
	for key: String in Producers.KEYS:
		if not cfg.has(key):
			errors.append("missing '%s'" % key)
	if errors.is_empty():
		if float(cfg["collect_range"]) <= 0.0 or int(cfg["label_font_size"]) <= 0:
			errors.append("collect_range and label_font_size must be > 0")
		for key: String in ["store_format", "full_format", "prompt_format", "collected_format"]:
			if not cfg[key] is String or cfg[key] == "":
				errors.append("%s must be a non-empty string" % key)
		var ids: Array = _tuning["recipes"]["list"].map(func(entry: Dictionary) -> String: return entry["id"])
		for entry: Variant in cfg["list"]:
			if not entry is Dictionary or not Producers.ENTRY_KEYS.all(func(key: String) -> bool: return entry.has(key)):
				errors.append("each list entry needs %s" % ", ".join(Producers.ENTRY_KEYS))
				continue
			if not ids.has(entry["machine"]):
				errors.append("machine '%s' is not a recipe" % entry["machine"])
			if not _tuning["items"].has(entry["item"]):
				errors.append("item '%s' is not in 'items'" % entry["item"])
			if float(entry["seconds_per_unit"]) <= 0.0 or int(entry["store_max"]) <= 0 or float(entry["label_height"]) <= 0.0:
				errors.append("'%s': seconds_per_unit, store_max and label_height must be > 0" % entry["machine"])
	if not errors.is_empty():
		push_error("tuning.json: producers: " + "; ".join(errors))
		return false
	return true


## Foods are items, the restore and auto-eat threshold lie within (0, 100], the eat message takes a name and a
## whole number, and the bioreactor block holds every `Bioreactors.KEYS` key: a crafted station of kind
## "bioreactor", positive whole inputs of materials or items, an item made, positive units, seconds, store and
## sizes, and its formats and lines set.
func _validate_food() -> bool:
	var cfg: Dictionary = _tuning["food"]
	var errors: Array[String] = []
	if not cfg["foods"] is Array or cfg["foods"].is_empty() \
			or not cfg["foods"].all(func(id: Variant) -> bool: return _tuning["items"].has(str(id))):
		errors.append("foods must be a non-empty list of items")
	for key: String in ["restore", "auto_below"]:
		if not (cfg[key] is float or cfg[key] is int) or float(cfg[key]) <= 0.0 or float(cfg[key]) > Needs.MAX:
			errors.append("%s must be a number within (0, %d]" % [key, int(Needs.MAX)])
	if not cfg["eaten_format"] is String or cfg["eaten_format"].count("%s") != 1 or cfg["eaten_format"].count("%d") != 1:
		errors.append("eaten_format must be a string with one %s and one %d")
	if not cfg["not_hungry_message"] is String or cfg["not_hungry_message"] == "":
		errors.append("not_hungry_message must be a non-empty string")
	var bio: Variant = cfg["bioreactor"]
	if not bio is Dictionary or not Bioreactors.KEYS.all(func(key: String) -> bool: return bio.has(key)):
		errors.append("bioreactor needs %s" % ", ".join(Bioreactors.KEYS))
	else:
		if BasePieces.STATION_KINDS.get(str(bio["id"]), "") != "bioreactor":
			errors.append("bioreactor.id must be a crafted station of kind 'bioreactor'")
		if not _tuning["items"].has(str(bio["item"])):
			errors.append("bioreactor.item must be in 'items'")
		if not bio["inputs"] is Dictionary or bio["inputs"].is_empty():
			errors.append("bioreactor.inputs must be a non-empty object")
		else:
			for material: String in bio["inputs"]:
				if not (_tuning["deposits"]["types"].has(material) or _tuning["items"].has(material)) \
						or int(bio["inputs"][material]) <= 0:
					errors.append("bioreactor.inputs.%s must be a material or item with a positive amount" % material)
		for key: String in ["units", "seconds", "store_max", "label_height", "label_font_size", "collect_range"]:
			if not (bio[key] is float or bio[key] is int) or float(bio[key]) <= 0.0:
				errors.append("bioreactor.%s must be a number > 0" % key)
		if errors.is_empty() and int(bio["units"]) > int(bio["store_max"]):
			errors.append("bioreactor.units must not exceed store_max")
		for key: String in ["store_format", "full_format"]:
			if not bio[key] is String or bio[key].count("%s") != 1 or bio[key].count("%d") != 2:
				errors.append("bioreactor.%s must be a string with one %%s and two %%d" % key)
		for key: String in ["prompt_format", "collected_format"]:
			if not bio[key] is String or bio[key].count("%s") != 1 or bio[key].count("%d") != 1:
				errors.append("bioreactor.%s must be a string with one %%d and one %%s" % key)
		for key: String in ["needs_text", "no_power_text"]:
			if not bio[key] is String or bio[key] == "":
				errors.append("bioreactor.%s must be a non-empty string" % key)
	if not errors.is_empty():
		push_error("tuning.json: food: " + "; ".join(errors))
		return false
	return true


## Positive pod sizes (the door narrower than the pod, the cradle inside it), locker slots and canister O₂; every
## text set (the stencil format with one integer slot); the kit and canister ids made items; a starter kit of
## known materials or items in positive whole counts that fits the locker.
func _validate_pod() -> bool:
	var cfg: Dictionary = _tuning["pod"]
	var errors: Array[String] = []
	for key: String in ["radius", "height", "door_half_width", "door_height", "ramp_length", "scorch_radius", "canister_o2"]:
		if not (cfg[key] is float or cfg[key] is int) or float(cfg[key]) <= 0.0:
			errors.append("%s must be a number > 0" % key)
	if errors.is_empty():
		if float(cfg["door_half_width"]) >= float(cfg["radius"]) or float(cfg["door_height"]) >= float(cfg["height"]):
			errors.append("the door must be narrower and lower than the pod")
		if float(cfg["scorch_radius"]) <= float(cfg["radius"]):
			errors.append("scorch_radius must be wider than radius")
		if not (cfg["cradle_z"] is float or cfg["cradle_z"] is int) or absf(float(cfg["cradle_z"])) >= float(cfg["radius"]):
			errors.append("cradle_z must be a number inside the pod")
	if int(cfg["locker_slots"]) <= 0:
		errors.append("locker_slots must be > 0")
	for key: String in ["manifest_text", "refuel_text", "canister_message", "kit_pod_message", "kit_room_message",
			"kit_reason", "kit_taken_message"]:
		if not cfg[key] is String or cfg[key] == "":
			errors.append("%s must be a non-empty string" % key)
	if not cfg["stencil_format"] is String or cfg["stencil_format"].count("%") != 1 or not "d" in cfg["stencil_format"]:
		errors.append("stencil_format must be a string with one %d")
	for key: String in ["kit_id", "canister_id"]:
		if not _tuning["items"].has(cfg[key]):
			errors.append("%s '%s' is not in items" % [key, cfg[key]])
	var kit = cfg["starter_kit"]
	if not kit is Dictionary or kit.size() > int(cfg["locker_slots"]):
		errors.append("starter_kit must be an object with at most locker_slots entries")
	else:
		for item: String in kit:
			if not _tuning["items"].has(item) and not _tuning["deposits"]["types"].has(item):
				errors.append("starter_kit: unknown item '%s'" % item)
			elif not (kit[item] is float or kit[item] is int) or int(kit[item]) != float(kit[item]) or int(kit[item]) <= 0 \
					or int(kit[item]) > int(_tuning["backpack"]["stack_limits"].get(item, _tuning["storage"]["stack_limit"])):
				errors.append("starter_kit.%s must be a whole count > 0 within its stack limit" % item)
	if not errors.is_empty():
		push_error("tuning.json: pod: " + "; ".join(errors))
		return false
	return true


## Made items need a label, colour and tier (0 to 3) and must not share a name with a deposit type.
func _validate_items() -> bool:
	for item: String in _tuning["items"]:
		if _tuning["deposits"]["types"].has(item):
			push_error("tuning.json: item '%s' is also a deposit type" % item)
			return false
		for key: String in ["label", "color", "tier"]:
			if not _tuning["items"][item] is Dictionary or not _tuning["items"][item].has(key):
				push_error("tuning.json: missing 'items.%s.%s'" % [item, key])
				return false
		if int(_tuning["items"][item]["tier"]) < 0 or int(_tuning["items"][item]["tier"]) > 3:
			push_error("tuning.json: items.%s.tier must be 0 to 3" % item)
			return false
	return true


## The power block names a node-only plant recipe, a made item, solar, battery and pole recipes, source and load
## recipes (stations for station loads) and positive numbers; storm factors lie in 0..1.
func _validate_power() -> bool:
	var cfg: Dictionary = _tuning["power"]
	var ids: Array = _tuning["recipes"]["list"].map(func(entry: Dictionary) -> String: return entry["id"])
	var errors: Array[String] = []
	for key: String in ["plant_id", "solar_id", "battery_id", "pole_id"]:
		if not ids.has(cfg[key]):
			errors.append("power.%s '%s' must be a recipe id" % [key, cfg[key]])
	for block: String in ["sources", "loads"]:
		for id: String in cfg[block]:
			if not ids.has(id) or float(cfg[block][id]) <= 0.0:
				errors.append("power.%s.%s must be a recipe id with kW > 0" % [block, id])
	for id: String in cfg["station_loads"]:
		if not _tuning["stations"].has(id) or float(cfg["station_loads"][id]) <= 0.0:
			errors.append("power.station_loads.%s must be a station with kW > 0" % id)
	for id: String in cfg["placed_station_loads"]:
		if not BasePieces.STATION_KINDS.has(id) or float(cfg["placed_station_loads"][id]) < 0.0:
			errors.append("power.placed_station_loads.%s must be a crafted station with kW >= 0" % id)
	for id: String in BasePieces.STATION_KINDS:
		if not cfg["placed_station_loads"].has(id):
			errors.append("power.placed_station_loads needs crafted station '%s'" % id)
	if not cfg["sources"].has(cfg["solar_id"]):
		errors.append("power.sources must give power.solar_id its full-sun kW")
	for size: String in cfg["storm_factor"]:
		if not _tuning["storm"]["sizes"].has(size) or float(cfg["storm_factor"][size]) < 0.0 or float(cfg["storm_factor"][size]) > 1.0:
			errors.append("power.storm_factor.%s must be a storm size with a factor in 0..1" % size)
	for key: String in ["seconds_per_unit", "store_max", "collect_range", "label_font_size", "link_range",
			"hours_per_sol", "cell_kw", "battery_kwh", "battery_kw", "life_support_kw"]:
		if float(cfg[key]) <= 0.0:
			errors.append("power.%s must be > 0" % key)
	if errors.is_empty() and not _tuning["recipes"]["list"][ids.find(cfg["plant_id"])].get("on_node", false):
		errors.append("recipe '%s' (power.plant_id) needs \"on_node\": true" % cfg["plant_id"])
	if not _tuning["items"].has(cfg["item"]):
		errors.append("power.item '%s' is not in 'items'" % cfg["item"])
	for error in errors:
		push_error("tuning.json: " + error)
	return errors.is_empty()


## Per-area `respawn_seconds` must be > 0, and a type marked `cap_only` (deep ice) may appear
## only in areas lying wholly inside one region's disc (`world.regions`), never among the fixed
## deposits (those respawn in the pod ring).
func _validate_deposit_regions() -> bool:
	var deposits: Dictionary = _tuning["deposits"]
	var errors: Array[String] = []
	if float(deposits["respawn_seconds"]) <= 0.0:
		errors.append("deposits.respawn_seconds must be > 0")
	for type: String in deposits["types"]:
		if int(deposits["types"][type]["units"]) < 1:
			errors.append("deposits.types.%s.units must be >= 1" % type)
		if int(deposits["types"][type].get("tier", -1)) < 0 or int(deposits["types"][type].get("tier", -1)) > 3:
			errors.append("deposits.types.%s.tier must be 0 to 3" % type)
	for entry: Dictionary in deposits["fixed"]:
		if deposits["types"][entry["type"]].get("cap_only", false):
			errors.append("deposits.fixed: '%s' is cap_only and cannot be a fixed deposit" % entry["type"])
	for area: Dictionary in deposits["areas"]:
		var area_name: String = area.get("name", "?")
		if area.has("respawn_seconds") and float(area["respawn_seconds"]) <= 0.0:
			errors.append("deposits.areas '%s': respawn_seconds must be > 0" % area_name)
		if int(area["count"]) < 1 or float(area["radius"]) <= 0.0:
			errors.append("deposits.areas '%s': count must be >= 1 and radius > 0" % area_name)
		if deposits["types"][area["type"]].get("cap_only", false) and _region_of(area, true) < 0:
			errors.append("deposits.areas '%s': '%s' is cap_only, so the area must lie wholly inside a region's disc" % [area_name, area["type"]])
	for error in errors:
		push_error("tuning.json: " + error)
	return errors.is_empty()


## Index in `world.regions` of the region whose disc holds `area`'s centre (with `whole`, the whole
## area), or -1 for none (the crater).
func _region_of(area: Dictionary, whole: bool = false) -> int:
	var regions: Array = _tuning["world"]["regions"]
	var centre := Vector2(area["x"], area["z"])
	for i in regions.size():
		var reach := centre.distance_to(Vector2(regions[i]["cap_x"], regions[i]["cap_z"])) + (float(area["radius"]) if whole else 0.0)
		if reach <= float(regions[i]["cap_radius"]):
			return i
	return -1


## Missing keys of a plains region's `plains` block and its colours, moss, puddles and olympus blocks.
func _missing_plains_keys(region: Dictionary) -> Array[String]:
	var prefix := "world.regions '%s'.plains" % region["id"]
	var missing: Array[String] = []
	if not region.get("plains") is Dictionary:
		return [prefix]
	var plains: Dictionary = region["plains"]
	for key: String in PLAINS_KEYS:
		if not plains.has(key):
			missing.append(prefix + "." + key)
	if not missing.is_empty():
		return missing
	var blocks := {"colors": PLAINS_COLOR_KEYS, "moss": ["from", "to"], "puddles": NorthCap.PUDDLE_KEYS, "olympus": Olympus.KEYS}
	for block: String in blocks:
		for key: String in blocks[block]:
			if not plains[block].has(key):
				missing.append("%s.%s.%s" % [prefix, block, key])
	return missing


## Range errors in a plains region's `plains` block: walkable flow fronts and hollows, sane noise and
## dust numbers, puddle and moss ranges, and Olympus Mons wholly outside the region and its blend
## (so never reachable) yet inside `camera_far`, with flanks gentle enough to read as a shield.
func _plains_errors(region: Dictionary) -> Array[String]:
	var plains: Dictionary = region["plains"]
	var prefix := "world.regions '%s'.plains" % region["id"]
	var step: float = _tuning["player"]["step_height"]
	var errors: Array[String] = []
	if float(plains["front_height"]) <= 0.0 or float(plains["hollow_depth"]) < 0.0 \
			or float(plains["front_height"]) + float(plains["hollow_depth"]) >= step:
		errors.append("%s: front_height must be > 0, hollow_depth >= 0 and together under player.step_height" % prefix)
	if not (float(plains["lobe_overlap"]) >= 0.0 and float(plains["lobe_overlap"]) <= 1.0):
		errors.append("%s: lobe_overlap must be in [0, 1]" % prefix)
	if float(plains["lobe_frequency"]) <= 0.0 or int(plains["flow_layers"]) < 1 or float(plains["lobe_warp"]) < 0.0 \
			or not (float(plains["front_width"]) > 0.0 and float(plains["hollow_width"]) > 0.0
				and float(plains["front_width"]) + float(plains["hollow_width"]) < 1.0):
		errors.append("%s: lobe_frequency > 0, flow_layers >= 1, lobe_warp >= 0, front_width and hollow_width > 0 and together under 1" % prefix)
	if float(plains["dust_frequency"]) <= 0.0 or float(plains["dust_stretch"]) <= 0.0 \
			or not (float(plains["dust_amount"]) >= 0.0 and float(plains["dust_amount"]) <= 1.0):
		errors.append("%s: dust_frequency and dust_stretch must be > 0, dust_amount in 0..1" % prefix)
	if float(plains["moss"]["to"]) <= float(plains["moss"]["from"]):
		errors.append("%s.moss: from must be < to" % prefix)
	var puddles: Dictionary = plains["puddles"]
	if int(puddles["count"]) < 0 or int(puddles["tries"]) < 1 or float(puddles["grow"]) <= 0.0 \
			or float(puddles["to"]) - float(puddles["from"]) < float(puddles["grow"]) or puddles["colors"].is_empty() \
			or not (float(puddles["min_hollow"]) > 0.0 and float(puddles["min_hollow"]) <= 1.0):
		errors.append("%s.puddles: count >= 0, tries >= 1, colors, min_hollow in (0, 1] and a from..to range at least 'grow' (> 0) wide" % prefix)
	var mons: Dictionary = plains["olympus"]
	var cap := Vector2(region["cap_x"], region["cap_z"])
	var summit := Vector2(mons["x"], mons["z"])
	var radius: float = mons["radius"]
	var slope_deg := rad_to_deg(atan(float(mons["height"]) / radius))
	if cap.distance_to(summit) - radius <= float(region["cap_radius"]) + float(region["cap_blend"]) + float(region["cap_warp"]):
		errors.append("%s.olympus must lie wholly beyond the region and its blend" % prefix)
	if float(mons["camera_far"]) <= cap.distance_to(summit) + float(region["cap_radius"]):
		errors.append("%s.olympus.camera_far must reach the summit from anywhere in the region" % prefix)
	if slope_deg <= 0.0 or slope_deg > 15.0 or float(mons["caldera_radius"]) <= 0.0 or float(mons["caldera_radius"]) >= radius \
			or int(mons["segments"]) < 3 or int(mons["rings"]) < 1:
		errors.append("%s.olympus: height / radius must give a mean slope in (0, 15] degrees, caldera_radius in (0, radius), segments >= 3, rings >= 1" % prefix)
	if not (float(mons["alpha"]) > 0.0 and float(mons["alpha"]) <= 1.0 and float(mons["haze"]) >= 0.0 and float(mons["haze"]) <= 1.0) \
			or float(mons["fade_power"]) < 0.0:
		errors.append("%s.olympus: alpha in (0, 1], haze in 0..1, fade_power >= 0" % prefix)
	return errors


## The `deposits.nodes` block: every key present, a known deposit type, a count (>= 0) for every
## region and no other, sane sizes, and the placement disc inside every region's play bounds so a
## dome never sits past the edge.
func _validate_resource_nodes() -> bool:
	var cfg: Dictionary = _tuning["deposits"]["nodes"]
	for key: String in ResourceNode.KEYS:
		if not cfg.has(key):
			push_error("tuning.json: missing 'deposits.nodes.%s'" % key)
			return false
	var errors: Array[String] = []
	if not _tuning["deposits"]["types"].has(cfg["type"]):
		errors.append("type '%s' is not in deposits.types" % cfg["type"])
	if int(cfg["tries"]) < 1 or int(cfg["shards"]) < 0:
		errors.append("tries must be >= 1, shards >= 0")
	var counts: Dictionary = cfg["counts"]
	var ids: Array = _tuning["world"]["regions"].map(func(region: Dictionary) -> String: return region["id"])
	for id: String in ids:
		if int(counts.get(id, -1)) < 0:
			errors.append("counts needs a count >= 0 for region '%s'" % id)
	for id: String in counts:
		if not ids.has(id):
			errors.append("counts names unknown region '%s'" % id)
	var bounds := INF
	for region: Dictionary in _tuning["world"]["regions"]:
		bounds = minf(bounds, float(region["cap_radius"]))
	if float(cfg["seconds_per_unit"]) <= 0.0:
		errors.append("seconds_per_unit must be > 0")
	if float(cfg["dome_radius"]) <= 0.0 or float(cfg["dome_height"]) <= 0.0 or float(cfg["sink"]) < 0.0:
		errors.append("dome_radius and dome_height must be > 0, sink >= 0")
	if float(cfg["pick_radius"]) <= 0.0 or float(cfg["collide_radius"]) <= 0.0 \
			or float(cfg["collide_radius"]) > float(cfg["dome_radius"]):
		errors.append("pick_radius must be > 0 and collide_radius in (0, dome_radius]")
	if float(cfg["min_spacing"]) < 2.0 * float(cfg["dome_radius"]) or float(cfg["clearance"]) < 0.0:
		errors.append("min_spacing must be >= 2 * dome_radius and clearance >= 0")
	if float(cfg["place_radius"]) <= 0.0 \
			or float(cfg["place_radius"]) + float(cfg["dome_radius"]) > bounds:
		errors.append("place_radius must be > 0 and place_radius + dome_radius <= every region's cap_radius")
	if int(cfg["captions"]) < 0:
		errors.append("captions must be >= 0")
	if float(cfg["glow"]) < 0.0 or float(cfg["light_energy"]) < 0.0 or float(cfg["light_range"]) <= 0.0:
		errors.append("glow and light_energy must be >= 0, light_range > 0")
	if not errors.is_empty():
		push_error("tuning.json: deposits.nodes: " + "; ".join(errors))
		return false
	return true


## The rim, the highlands, the outer boundary and the `world.regions` blocks: every key present, the
## rim low and opened by gaps (one across each region's pass direction), the boundary's rise outside
## the crater and inside the hold radius, the ground pieces on lattices that meet without cracks,
## unique region ids, each region outside the rim and inside the boundary, regions (with their lobed
## blends) apart, and every resource node and deposit area short of the boundary's rise.
func _validate_world() -> bool:
	var world: Dictionary = _tuning["world"]
	var regions: Array = world["regions"]
	var cell: float = world["cell"]
	var errors: Array[String] = []
	var ids: Array[String] = []
	for block: String in ["rim_shape", "highlands", "boundary"]:
		var keys: Array = RIM_KEYS if block == "rim_shape" else HIGHLAND_KEYS if block == "highlands" else BOUNDARY_KEYS
		for key: String in keys:
			if not world[block].has(key):
				push_error("tuning.json: missing 'world.%s.%s'" % [block, key])
				return false
	var rim: Dictionary = world["rim_shape"]
	var land: Dictionary = world["highlands"]
	var bound: Dictionary = world["boundary"]
	if float(rim["radius_wobble"]) < 0.0 or not (float(rim["height_wobble"]) >= 0.0 and float(rim["height_wobble"]) < 1.0) \
			or float(rim["frequency"]) <= 0.0 or float(rim["region_clear"]) <= 0.0:
		errors.append("rim_shape: radius_wobble >= 0, height_wobble in [0, 1), frequency and region_clear > 0")
	if float(world["rim_height"]) <= 0.0 or float(world["rim_end"]) <= float(world["rim_start"]):
		errors.append("rim_height must be > 0 and rim_end past rim_start")
	if float(rim["gap_shoulder_deg"]) <= 0.0 or float(rim["gap_jitter_deg"]) < 0.0:
		errors.append("rim_shape: gap_shoulder_deg > 0, gap_jitter_deg >= 0")
	if float(rim["outcrop_height"]) < 0.0 or float(rim["outcrop_frequency"]) <= 0.0 or float(rim["outcrop_sharpness"]) <= 0.0 \
			or float(rim["outcrop_reach"]) <= 0.0 or absf(float(rim["outcrop_threshold"])) >= 1.0:
		errors.append("rim_shape: outcrop_height >= 0, outcrop_frequency, outcrop_sharpness and outcrop_reach > 0, outcrop_threshold in (-1, 1)")
	for gap in rim["gaps"]:
		if not (gap is Dictionary and GAP_KEYS.all(func(key: String) -> bool: return gap.has(key))):
			push_error("tuning.json: each 'world.rim_shape.gaps' entry needs %s" % [GAP_KEYS])
			return false
		if absf(float(gap["deg"])) > 180.0 or float(gap["half_width_deg"]) <= 0.0 or not (float(gap["depth"]) > 0.0 and float(gap["depth"]) <= 1.0):
			errors.append("rim_shape.gaps: deg in [-180, 180], half_width_deg > 0, depth in (0, 1]")
	if float(land["amplitude"]) < 0.0 or float(land["fall"]) <= 0.0 or float(land["frequency"]) <= 0.0 or int(land["octaves"]) < 1 \
			or float(land["warp"]) < 0.0 or float(land["warp_frequency"]) <= 0.0:
		errors.append("highlands: amplitude and warp >= 0, fall, frequency and warp_frequency > 0, octaves >= 1")
	var crest := float(world["rim_end"]) + float(rim["radius_wobble"])
	if not (crest < float(bound["rise_start"]) and float(bound["rise_start"]) < float(bound["radius"]) and float(bound["radius"]) < float(bound["mesh_half"])):
		errors.append("boundary: the rim crest (rim_end + radius_wobble) < rise_start < radius < mesh_half")
	if float(bound["rise_height"]) < 0.0:
		errors.append("boundary: rise_height must be >= 0")
	var coarse: float = bound["coarse_cell"]
	var on_lattice := func(value: float, step: float) -> bool: return step > 0.0 and absf(value / step - roundf(value / step)) < 0.001
	var tile: float = bound["tile"]
	if not (on_lattice.call(coarse, cell) and on_lattice.call(tile, coarse) and on_lattice.call(float(bound["fine_half"]), tile) \
			and on_lattice.call(float(bound["mesh_half"]), tile)):
		errors.append("boundary: coarse_cell a whole number of cells, tile of coarse_cell, fine_half and mesh_half of tile")
	if not (float(bound["fine_half"]) >= crest and float(bound["fine_half"]) < float(bound["mesh_half"])):
		errors.append("boundary: fine_half must cover the rim crest and stay inside mesh_half")
	var nodes: Dictionary = _tuning["deposits"]["nodes"]
	for region: Dictionary in regions:
		for key: String in REGION_KEYS:
			if not region.has(key):
				push_error("tuning.json: missing 'world.regions[].%s'" % key)
				return false
	for region: Dictionary in regions:
		var id: String = region["id"]
		if ids.has(id):
			errors.append("region id '%s' is used twice" % id)
		ids.append(id)
		var cap := Vector2(region["cap_x"], region["cap_z"])
		var reach := float(region["cap_radius"]) + float(region["cap_blend"]) + float(region["cap_warp"])
		if cap.length() <= float(world["rim_end"]) + float(region["cap_radius"]):
			errors.append("'%s': the region area (cap_x, cap_z, cap_radius) must lie outside the rim (rim_end)" % id)
		if cap.length() + float(region["cap_radius"]) > float(bound["radius"]):
			errors.append("'%s': the region area must lie inside boundary.radius" % id)
		if cap.length() + float(nodes["place_radius"]) + float(nodes["dome_radius"]) > float(bound["rise_start"]):
			errors.append("'%s': its resource nodes (deposits.nodes.place_radius) must stay short of boundary.rise_start" % id)
		if not (float(region["pass_start"]) < float(world["rim_start"]) and float(region["pass_end"]) > float(world["rim_end"])):
			errors.append("'%s': pass_start must be inside rim_start and pass_end past rim_end" % id)
		var heading := rad_to_deg(cap.angle())
		if not rim["gaps"].any(func(gap: Dictionary) -> bool: return absf(wrapf(heading - float(gap["deg"]), -180.0, 180.0)) <= float(gap["half_width_deg"])):
			errors.append("'%s': its pass direction (%.0f deg) must fall inside one of rim_shape.gaps" % [id, heading])
		if float(region["pass_wall"]) <= 0.0 or float(region["cap_blend"]) <= 0.0:
			errors.append("'%s': pass_wall and cap_blend must be > 0" % id)
		if float(region["cap_blend_in"]) < 0.0 or float(region["cap_blend_in"]) >= float(region["cap_radius"]) or float(region["cap_warp"]) < 0.0 \
				or float(region["cap_swell"]) < 0.0 or not (float(region["cap_dither"]) >= 0.0 and float(region["cap_dither"]) <= 1.0):
			errors.append("'%s': cap_blend_in must be in [0, cap_radius), cap_warp and cap_swell >= 0, cap_dither in [0, 1]" % id)
		if not region["kind"] in ["mountains", "plains"]:
			errors.append("'%s': kind must be 'mountains' or 'plains'" % id)
		if float(region["warmth_mult"]) <= 0.0 or (region["kind"] == "mountains" and region.get("shard_colors", []).is_empty()):
			errors.append("'%s': warmth_mult must be > 0 and a mountains region needs shard_colors" % id)
		for other: Dictionary in regions:
			if other != region and cap.distance_to(Vector2(other["cap_x"], other["cap_z"])) < reach + float(other["cap_radius"]) + float(other["cap_blend"]) + float(other["cap_warp"]):
				errors.append("'%s' and '%s': regions (with their blends) must not overlap" % [id, other["id"]])
	for area: Dictionary in _tuning["deposits"]["areas"]:
		if Vector2(area["x"], area["z"]).length() + float(area["radius"]) > float(bound["rise_start"]):
			errors.append("deposits.areas '%s' must stay short of boundary.rise_start" % area.get("name", "?"))
	for error in errors:
		push_error("tuning.json: world: " + error)
	return errors.is_empty()


## Each region's look block (`world.regions[].ice`) and the shared `north_cap` block: every key
## present, sane ranges, and every massif in its own region, clear of the deposit areas in that region
## so no deposit spawns inside one.
func _validate_north_cap() -> bool:
	var cfg: Dictionary = _tuning["north_cap"]
	var missing: Array[String] = []
	for region: Dictionary in _tuning["world"]["regions"]:
		if region["kind"] == "plains":
			missing.append_array(_missing_plains_keys(region))
			continue
		var prefix := "world.regions '%s'.ice" % region["id"]
		if not region.get("ice") is Dictionary:
			missing.append(prefix)
			continue
		for key: String in ICE_KEYS:
			if not region["ice"].has(key):
				missing.append(prefix + "." + key)
		for key: String in ICE_COLOR_KEYS:
			if not region["ice"].get("colors", {}).has(key):
				missing.append(prefix + ".colors." + key)
		for cliff: Dictionary in region["ice"].get("cliffs", []):
			for key: String in CLIFF_KEYS:
				if not cliff.has(key):
					missing.append(prefix + ".cliffs[].%s" % key)
	for block: String in ["thaw", "channels", "shards"]:
		var keys: Array[String] = {"thaw": NorthCap.THAW_KEYS, "channels": NorthCap.CHANNEL_KEYS, "shards": NorthCap.SHARD_KEYS}[block]
		for key: String in keys:
			if not cfg[block].has(key):
				missing.append("north_cap.%s.%s" % [block, key])
	if not missing.is_empty():
		push_error("tuning.json: missing '%s'" % "', '".join(missing))
		return false
	var errors: Array[String] = []
	var regions: Array = _tuning["world"]["regions"]
	for index in regions.size():
		var region: Dictionary = regions[index]
		if region["kind"] == "plains":
			errors.append_array(_plains_errors(region))
			continue
		var ice: Dictionary = region["ice"]
		var prefix := "world.regions '%s'.ice" % region["id"]
		if float(ice["apron_reach"]) <= 0.0 or float(ice["scarp_width"]) <= 0.0 or int(ice["flow_count"]) < 1 \
				or float(ice["apron_height"]) < float(ice["scarp_height"]) or not (float(ice["ice_band"]) > 0.0 and float(ice["ice_band"]) < 1.0):
			errors.append("%s: apron_reach and scarp_width must be > 0, flow_count >= 1, apron_height >= scarp_height, ice_band in (0, 1)" % prefix)
		if float(ice["scarp_height"]) >= float(_tuning["player"]["step_height"]) or float(ice["flow_height"]) >= float(_tuning["player"]["step_height"]):
			errors.append("%s: scarp_height and flow_height must stay under player.step_height so the aprons can be climbed" % prefix)
		if float(ice["outline_noise"]) < 0.0 or float(ice["outline_frequency"]) <= 0.0 or float(ice["apron_sprawl"]) < 0.0 \
				or not (float(ice["band_gaps"]) >= 0.0 and float(ice["band_gaps"]) < 1.0):
			errors.append("%s: outline_noise and apron_sprawl must be >= 0, outline_frequency > 0, band_gaps in [0, 1)" % prefix)
		var cap := Vector2(region["cap_x"], region["cap_z"])
		for cliff: Dictionary in ice["cliffs"]:
			var at := Vector2(cliff["x"], cliff["z"])
			if not String(cliff["shape"]) in ["knob", "ridge", "mesa"] or float(cliff["width"]) > float(cliff["length"]) \
					or not (float(cliff["roundness"]) >= 0.0 and float(cliff["roundness"]) <= 1.0) or absf(float(cliff["skew"])) > 1.0:
				errors.append("%s cliff at %s: shape must be knob, ridge or mesa, width <= length, roundness in [0, 1], skew in [-1, 1]" % [prefix, at])
			if at.distance_to(cap) + float(cliff["length"]) * 0.5 > float(region["cap_radius"]) or at.is_equal_approx(cap):
				errors.append("%s cliff at %s must lie in the region, off its centre" % [prefix, at])
			for area: Dictionary in _tuning["deposits"]["areas"]:
				if _region_of(area) == index \
						and at.distance_to(Vector2(area["x"], area["z"])) < float(area["radius"]) + float(cliff["length"]) * 0.5:
					errors.append("%s cliff at %s overlaps deposit area '%s'" % [prefix, at, area.get("name", "?")])
	var thaw: Dictionary = cfg["thaw"]
	var channels: Dictionary = cfg["channels"]
	if float(cfg["exit_margin"]) < 0.0 or float(thaw["to"]) <= float(thaw["from"]):
		errors.append("north_cap: exit_margin must be >= 0 and thaw.from < thaw.to")
	if int(channels["segments"]) < 1 or float(channels["grow"]) <= 0.0 \
			or float(channels["to"]) - float(channels["from"]) < float(channels["grow"]) or channels["colors"].is_empty():
		errors.append("north_cap.channels needs segments >= 1, colors and a from..to range at least 'grow' (> 0) wide")
	for error in errors:
		push_error("tuning.json: " + error)
	return errors.is_empty()


func _validate_terraform() -> bool:
	var cfg: Dictionary = _tuning["terraform"]
	if cfg["stage_names"].size() != STAGE_COUNT or cfg["stage_thresholds"].size() != STAGE_COUNT - 1:
		push_error("tuning.json: terraform needs %d stage_names and %d stage_thresholds" % [STAGE_COUNT, STAGE_COUNT - 1])
		return false
	for entry: Dictionary in _tuning["recipes"]["list"]:
		if not cfg["rates"].has(entry["id"]):
			push_error("tuning.json: missing 'terraform.rates.%s'" % entry["id"])
			return false
	for key: String in MOSS_KEYS:
		if not cfg["moss"].has(key):
			push_error("tuning.json: missing 'terraform.moss.%s'" % key)
			return false
	for key: String in WATER_KEYS:
		if not cfg["water"].has(key):
			push_error("tuning.json: missing 'terraform.water.%s'" % key)
			return false
	if cfg["keyframes"].size() < 2:
		push_error("tuning.json: terraform.keyframes needs at least two entries")
		return false
	for frame: Dictionary in cfg["keyframes"]:
		for key: String in WorldLook.KEYFRAME_KEYS:
			if not frame.has(key):
				push_error("tuning.json: terraform keyframe at %s missing '%s'" % [frame.get("at", "?"), key])
				return false
	return true


func _validate_scenery() -> bool:
	var cfg: Dictionary = _tuning["scenery"]
	for block: String in SCENERY_KEYS:
		for key: String in SCENERY_KEYS[block]:
			if not cfg[block].has(key):
				push_error("tuning.json: missing 'scenery.%s.%s'" % [block, key])
				return false
	for name: String in cfg["kinds"]:
		var kind: Dictionary = cfg["kinds"][name]
		for key: String in Growables.KIND_KEYS:
			if not kind.has(key):
				push_error("tuning.json: missing 'scenery.kinds.%s.%s'" % [name, key])
				return false
		if not Growables.SHAPES.has(kind["shape"]) or not Growables.WHERE_KEYS.has(kind["where"]):
			push_error("tuning.json: scenery.kinds.%s has an unknown shape or where" % name)
			return false
		for key: String in Growables.WHERE_KEYS[kind["where"]]:
			if not kind.has(key):
				push_error("tuning.json: missing 'scenery.kinds.%s.%s' (needed by where '%s')" % [name, key, kind["where"]])
				return false
		if kind["colors"].is_empty() or float(kind["to"]) - float(kind["from"]) < float(kind["grow"]):
			push_error("tuning.json: scenery.kinds.%s needs colors and a from..to range at least 'grow' wide" % name)
			return false
	return true


func _validate_day() -> bool:
	var cfg: Dictionary = _tuning["day"]
	if float(cfg["day_seconds"]) <= 0.0 or float(cfg["night_fraction"]) <= 0.0 or float(cfg["night_fraction"]) >= 1.0:
		push_error("tuning.json: day.day_seconds must be > 0 and day.night_fraction between 0 and 1")
		return false
	var blocks := {"night": WorldLook.NIGHT_KEYS, "stars": DayNight.STAR_KEYS, "lamp": DayNight.LAMP_KEYS}
	for block: String in blocks:
		for key: String in blocks[block]:
			if not cfg[block].has(key):
				push_error("tuning.json: missing 'day.%s.%s'" % [block, key])
				return false
	for moon: Dictionary in cfg["moons"]:
		for key: String in DayNight.MOON_KEYS:
			if not moon.has(key):
				push_error("tuning.json: day.moons entry %s missing '%s'" % [moon.get("name", "?"), key])
				return false
	return true


## The `light` block: positive energies, exposure and fog density, fractions within 0..1, a sky glow
## wider than the sun disc and a shadow split count the sun supports.
func _validate_light() -> bool:
	var cfg: Dictionary = _tuning["light"]
	var errors: Array[String] = []
	if float(cfg["sun_energy"]) <= 0.0 or float(cfg["ambient_energy"]) < 0.0 or float(cfg["exposure"]) <= 0.0:
		errors.append("sun_energy and exposure must be > 0, ambient_energy >= 0")
	if float(cfg["fog_density"]) <= 0.0 or float(cfg["volumetric_fog_density"]) < 0.0 or float(cfg["volumetric_fog_length"]) <= 0.0:
		errors.append("fog_density and volumetric_fog_length must be > 0, volumetric_fog_density >= 0")
	for key: String in ["fog_sky_affect", "fog_aerial_perspective", "fog_sun_scatter"]:
		if float(cfg[key]) < 0.0 or float(cfg[key]) > 1.0:
			errors.append("%s must be within 0..1" % key)
	if float(cfg["sky_curve"]) <= 0.0 or float(cfg["sky_curve"]) > 1.0 or float(cfg["sun_curve"]) <= 0.0 or float(cfg["sun_curve"]) > 1.0:
		errors.append("sky_curve and sun_curve must be within (0, 1]")
	if absf(float(cfg["volumetric_fog_anisotropy"])) > 0.9:
		errors.append("volumetric_fog_anisotropy must be within -0.9..0.9")
	if float(cfg["sun_angular_distance"]) < 0.0 or float(cfg["sun_angle_max"]) <= float(cfg["sun_angular_distance"]):
		errors.append("sun_angular_distance must be >= 0 and sun_angle_max greater than it")
	var splits: float = cfg["shadow_splits"]
	if float(cfg["shadow_max_distance"]) <= 0.0 or splits != floorf(splits) or not SHADOW_MODES.has(int(splits)):
		errors.append("shadow_max_distance must be > 0 and shadow_splits one of %s" % [SHADOW_MODES.keys()])
	for error: String in errors:
		push_error("tuning.json: light." + error)
	return errors.is_empty()


func _validate_storm() -> bool:
	var cfg: Dictionary = _tuning["storm"]
	var blocks := {"dust": DustStorm.DUST_KEYS, "wall": DustWall.KEYS, "grit": VisorGrit.KEYS, "wind": StormWind.KEYS,
		"machine_tint": ["color", "max_alpha"]}
	for block: String in blocks:
		for key: String in blocks[block]:
			if not cfg[block].has(key):
				push_error("tuning.json: missing 'storm.%s.%s'" % [block, key])
				return false
	for key: String in ["first_after", "interval"]:
		if cfg[key].size() != 2 or float(cfg[key][0]) <= 0.0 or float(cfg[key][0]) > float(cfg[key][1]):
			push_error("tuning.json: storm.%s needs [min, max] with 0 < min <= max" % key)
			return false
	for key: String in ["forecast_seconds", "clearing_seconds", "ramp_seconds"]:
		if float(cfg[key]) <= 0.0:
			push_error("tuning.json: storm.%s must be > 0" % key)
			return false
	if float(cfg["forecast_fog"]) < 0.0 or float(cfg["forecast_fog"]) > 1.0 or float(cfg["machine_rate_mult"]) < 0.0 \
			or float(cfg["machine_rate_mult"]) > 1.0:
		push_error("tuning.json: storm.forecast_fog and storm.machine_rate_mult must be within 0..1")
		return false
	if float(cfg["indoor_fade_seconds"]) <= 0.0 or float(cfg["indoor_wind"]) < 0.0 or float(cfg["indoor_wind"]) > 1.0:
		push_error("tuning.json: storm.indoor_fade_seconds must be > 0 and storm.indoor_wind within 0..1")
		return false
	var total := 0.0
	if not cfg["sizes"] is Dictionary or cfg["sizes"].is_empty():
		push_error("tuning.json: storm.sizes needs at least one size")
		return false
	for id: String in cfg["sizes"]:
		for key: String in DustStorm.SIZE_KEYS:
			if not cfg["sizes"][id].has(key):
				push_error("tuning.json: missing 'storm.sizes.%s.%s'" % [id, key])
				return false
		if float(cfg["sizes"][id]["weight"]) < 0.0 or float(cfg["sizes"][id]["duration"]) < 2.0 * float(cfg["ramp_seconds"]):
			push_error("tuning.json: storm.sizes.%s needs weight >= 0 and a duration of at least twice storm.ramp_seconds" % id)
			return false
		total += float(cfg["sizes"][id]["weight"])
	if total <= 0.0:
		push_error("tuning.json: storm.sizes weights are all zero")
		return false
	return true


func _load_texts() -> bool:
	var notes: Variant = JSON.parse_string(FileAccess.get_file_as_string(TOAST_NOTES_PATH))
	var logs: Variant = JSON.parse_string(FileAccess.get_file_as_string(TERMINAL_LOGS_PATH))
	var clues: Variant = JSON.parse_string(FileAccess.get_file_as_string(CLUES_PATH))
	var ending: Variant = JSON.parse_string(FileAccess.get_file_as_string(ENDING_PATH))
	if not notes is Dictionary or not logs is Dictionary or not clues is Dictionary or not ending is Dictionary:
		push_error("toast_notes.json / terminal_logs.json / clues.json / ending.json missing or not JSON objects")
		return false
	_ending_texts = ending
	for key: String in ENDING_TEXT_KEYS:
		if not _ending_texts.has(key):
			push_error("ending.json: missing '%s'" % key)
			return false
	for entry: Dictionary in _tuning["ending"]["texts"]:
		if not _ending_texts.has(entry.get("id", "")):
			push_error("tuning.json: ending.texts entry with unknown id: %s" % entry)
			return false
	_toast_data = notes
	_terminal_logs = logs
	_clue_texts = clues
	for key: String in CLUE_TEXT_KEYS:
		if not _clue_texts.has(key):
			push_error("clues.json: missing '%s'" % key)
			return false
	if float(_tuning["clues"]["fall_speed"]) <= 0.0 or float(_tuning["clues"]["look_range"]) <= 0.0:
		push_error("tuning.json: clues.fall_speed and clues.look_range must be > 0")
		return false
	var step := int(_tuning["terraform"]["milestone_step"])
	if _toast_data.get("milestones", []).size() != floori(100.0 / step) or _toast_data.get("stages", []).size() != STAGE_COUNT \
			or not _toast_data.has("complete") or not _toast_data.get("storm") is Dictionary \
			or not _toast_data.get("home") is Dictionary:
		push_error("toast_notes.json: needs %d milestones, %d stages, 'complete', 'storm' and 'home'" % [floori(100.0 / step), STAGE_COUNT])
		return false
	for key: String in DustStorm.TEXT_KEYS:
		if not _toast_data["storm"].has(key):
			push_error("toast_notes.json: missing 'storm.%s'" % key)
			return false
	for id: String in _tuning["storm"]["sizes"]:
		if not _toast_data["storm"]["bodies"].has(id) or not _toast_data["storm"]["sizes"].has(id):
			push_error("toast_notes.json: storm.bodies and storm.sizes need an entry for size '%s'" % id)
			return false
	var toast_keys: Array = ["home"] + _tuning["world"]["regions"].map(func(region: Dictionary) -> String: return region["toast"])
	for toast: String in toast_keys:
		if not (_toast_data.get(toast) is Dictionary and _toast_data[toast].has("header") and _toast_data[toast].has("body")):
			push_error("toast_notes.json: '%s' needs 'header' and 'body'" % toast)
			return false
	for id: String in Equipment.IDS:
		if not _toast_data.get("equipment", {}).get(id) is String:
			push_error("toast_notes.json: missing 'equipment.%s' (the install line)" % id)
			return false
	if not _terminal_logs.has("entries") or not _terminal_logs.has("title") or not _terminal_logs.has("locked_format"):
		push_error("terminal_logs.json: needs title, locked_format and entries")
		return false
	for entry: Dictionary in _terminal_logs["entries"]:
		if not (entry.has("percent") and entry.has("title") and entry.has("text")):
			push_error("terminal_logs.json: entry missing percent, title or text: %s" % entry)
			return false
	return true


## `world.surface` (the ground's colour and shading pass) and `world.rocks` (the scattered rocks).
func _validate_surface() -> bool:
	var world: Dictionary = _tuning["world"]
	for block: String in ["surface", "rocks"]:
		if not world.get(block) is Dictionary:
			push_error("tuning.json: missing 'world.%s'" % block)
			return false
	var surface: Dictionary = world["surface"]
	var rocks: Dictionary = world["rocks"]
	for key: String in SURFACE_KEYS:
		if not surface.has(key):
			push_error("tuning.json: missing 'world.surface.%s'" % key)
			return false
	for key: String in RockScatter.KEYS:
		if not rocks.has(key):
			push_error("tuning.json: missing 'world.rocks.%s'" % key)
			return false
	var errors: Array[String] = []
	var html := func(value: Variant) -> bool: return value is String and Color.html_is_valid(value)
	var span := func(value: Variant) -> bool: return value is Array and value.size() == 2 and float(value[0]) > 0.0 and float(value[0]) <= float(value[1])
	if not (surface["colors"] is Dictionary and html.call(surface["colors"].get("umber")) and html.call(surface["colors"].get("dust"))):
		errors.append("surface.colors needs html colours 'umber' and 'dust'")
	for key: String in ["macro_frequency", "relief_reach", "detail_scale", "detail_far"]:
		if float(surface[key]) <= 0.0:
			errors.append("surface.%s must be > 0" % key)
	for key: String in ["macro_amount", "macro_outside", "flat_dust", "dust_max", "steep_dark", "jitter", "normal_soften", "detail_amount"]:
		if float(surface[key]) < 0.0 or float(surface[key]) > 1.0:
			errors.append("surface.%s must be in 0..1" % key)
	if float(surface["hollow_dust"]) < 0.0 or not (float(surface["flat_up"]) >= 0.0 and float(surface["flat_up"]) < 1.0) \
			or not (float(surface["steep_from"]) >= 0.0 and float(surface["steep_from"]) < float(surface["steep_to"]) and float(surface["steep_to"]) <= 1.0):
		errors.append("surface: hollow_dust >= 0, flat_up in [0, 1), 0 <= steep_from < steep_to <= 1")
	for key: String in ["habitat_clear", "deposit_clear", "node_clear", "pass_clear", "machine_band", "tilt", "path_spread"]:
		if float(rocks[key]) < 0.0:
			errors.append("rocks.%s must be >= 0" % key)
	if not (float(rocks["gap_open"]) > 0.0 and float(rocks["gap_open"]) <= 1.0) or int(rocks["shapes"]) < 1 or int(rocks["segments"]) < 3 \
			or int(rocks["rings"]) < 1 or not (float(rocks["jitter"]) >= 0.0 and float(rocks["jitter"]) < 0.5) or int(rocks["tries"]) < 1 \
			or not span.call(rocks["stretch"]) or not (float(rocks["roughness"]) >= 0.0 and float(rocks["roughness"]) <= 1.0) \
			or not (float(rocks["underside_dark"]) >= 0.0 and float(rocks["underside_dark"]) <= 1.0):
		errors.append("rocks: gap_open in (0, 1], shapes >= 1, segments >= 3, rings >= 1, jitter in [0, 0.5), tries >= 1, stretch [min, max] > 0, roughness and underside_dark in 0..1")
	var areas: Array[String] = ["crater", "highlands", "paths"]
	for region: Dictionary in world["regions"]:
		areas.append(region["id"])
	if not rocks["sets"] is Array:
		push_error("tuning.json: 'world.rocks.sets' must be a list")
		return false
	for entry in rocks["sets"]:
		if not (entry is Dictionary and RockScatter.SET_KEYS.all(func(key: String) -> bool: return entry.has(key))):
			push_error("tuning.json: each 'world.rocks.sets' entry needs %s" % [RockScatter.SET_KEYS])
			return false
		var label := str(entry.get("name", entry["area"]))
		if not areas.has(entry["area"]):
			errors.append("rocks.sets '%s': area must be one of %s" % [label, areas])
		if int(entry["count"]) < 0 or int(entry["boulders"]) < 0 or not span.call(entry["size"]) or not span.call(entry["boulder_size"]):
			errors.append("rocks.sets '%s': count and boulders >= 0, size and boulder_size [min, max] > 0" % label)
		if float(entry["squash"]) <= 0.0 or not (float(entry["sink"]) >= 0.0 and float(entry["sink"]) <= 1.0) \
				or not (float(entry["max_slope"]) > 0.0 and float(entry["max_slope"]) <= 1.0):
			errors.append("rocks.sets '%s': squash > 0, sink in 0..1, max_slope in (0, 1]" % label)
		if not (entry["colors"] is Array and not entry["colors"].is_empty() and entry["colors"].all(html)):
			errors.append("rocks.sets '%s': colors must be a non-empty list of html colours" % label)
	for error in errors:
		push_error("tuning.json: world." + error)
	return errors.is_empty()


## Strews the rocks and boulders (`world.rocks`) last of all the setup draws from the look-only generator,
## clear of the resource nodes and deposits as placed.
func _scatter_rocks() -> void:
	var nodes := PackedVector2Array()
	for node in _player.hud.node_targets:
		nodes.append(Vector2(node.position.x, node.position.z))
	var placed := PackedVector2Array()
	for child in get_children():
		if child is Deposit:
			placed.append(Vector2(child.position.x, child.position.z))
	var rocks := RockScatter.new()
	add_child(rocks)
	rocks.setup(_tuning["world"]["rocks"], _tuning["world"], _tuning["deposits"], nodes, placed, _terrain, _visual_rng)


func _build_terrain() -> void:
	_terrain = Terrain.new(_tuning["world"])
	# Face colours are authored as sRGB hex; the shader converts them to linear itself (Godot does not for
	# shaders) and mixes in the moss tint, so the 0% look matches the old StandardMaterial3D.
	_ground_material = ShaderMaterial.new()
	_ground_material.shader = GROUND_SHADER
	for key: String in ["detail_amount", "detail_scale", "detail_far"]:
		_ground_material.set_shader_parameter(key, _tuning["world"]["surface"][key])
	for mesh in _terrain.build_meshes(_terrain.mesh_pieces()):
		var ground := MeshInstance3D.new()
		ground.mesh = mesh
		ground.material_override = _ground_material
		add_child(ground)


func _build_pod() -> void:
	_pod = DropPod.new()
	add_child(_pod)
	_pod.setup(_tuning["pod"])


func _build_sky_and_light() -> void:
	var light: Dictionary = _tuning["light"]
	_sky_material = ProceduralSkyMaterial.new()
	_sky_material.sky_top_color = Color("c9925c")
	_sky_material.sky_horizon_color = Color("ebbb7c")
	_sky_material.ground_horizon_color = Color("d9a56f")
	_sky_material.ground_bottom_color = Color("a5703f")
	_sky_material.sky_curve = light["sky_curve"]
	_sky_material.sun_curve = light["sun_curve"]
	_sky_material.sun_angle_max = light["sun_angle_max"]
	var sky := Sky.new()
	sky.sky_material = _sky_material
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a93ad")
	env.ambient_light_energy = light["ambient_energy"]
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = light["exposure"]
	env.fog_enabled = true
	env.fog_light_color = Color("dcaa72")
	env.fog_density = light["fog_density"]
	env.fog_sky_affect = light["fog_sky_affect"]
	env.fog_aerial_perspective = light["fog_aerial_perspective"]
	env.fog_sun_scatter = light["fog_sun_scatter"]
	if _tuning["world"]["volumetric_fog"]:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = light["volumetric_fog_density"]
		env.volumetric_fog_albedo = Color("e8b985")
		env.volumetric_fog_length = light["volumetric_fog_length"]
		env.volumetric_fog_anisotropy = light["volumetric_fog_anisotropy"]
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.basis = Basis.looking_at(-SUN_DIRECTION.normalized())
	sun.light_color = Color("fff0dc")
	sun.light_energy = light["sun_energy"]
	sun.light_angular_distance = light["sun_angular_distance"]
	sun.shadow_enabled = true
	sun.directional_shadow_mode = SHADOW_MODES[int(light["shadow_splits"])]
	sun.directional_shadow_max_distance = light["shadow_max_distance"]
	add_child(sun)


## The teal water disc in the crater basin; `WorldLook` raises it with the terraform meter.
func _build_water() -> void:
	var basin: Dictionary = _tuning["world"]["basin"]
	var cfg: Dictionary = _tuning["terraform"]["water"]
	var disc := CylinderMesh.new()
	disc.top_radius = float(basin["radius"]) * float(cfg["radius_scale"])
	disc.bottom_radius = disc.top_radius
	disc.height = WATER_HEIGHT
	disc.radial_segments = WATER_SEGMENTS
	disc.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(Color(cfg["color"]), float(cfg["alpha"]))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = WATER_ROUGHNESS
	_water = MeshInstance3D.new()
	_water.mesh = disc
	_water.material_override = mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.position = Vector3(basin["x"], 0.0, basin["z"])
	_water.visible = false
	add_child(_water)


## Fixed deposits come back in the `deposits.ring` around the pod; area deposits in their own area.
## Areas in the crater and the first region are drawn here; later regions' areas are drawn with
## their nodes (`_place_resource_nodes`), so appending a region never moves an earlier layout. Areas
## marked `after_nodes` are drawn after every node from their own generator (`_late_respawn`), so adding one
## never moves a node, a deposit or any later gameplay draw.
func _place_deposits() -> void:
	var cfg: Dictionary = _tuning["deposits"]
	_respawn = DepositRespawn.new()
	add_child(_respawn)
	_respawn.setup(cfg, _rng, _pod, _spawn_deposit)
	var late_rng := RandomNumberGenerator.new()
	late_rng.seed = int(_tuning["seed"]) + int(cfg["after_nodes_seed_offset"])
	_late_respawn = DepositRespawn.new()
	add_child(_late_respawn)
	_late_respawn.setup(cfg, late_rng, _pod, _spawn_deposit)
	for entry: Dictionary in cfg["fixed"]:
		var deposit := _spawn_deposit(entry["type"], Vector2(entry["x"], entry["z"]))
		var ring: Dictionary = cfg["ring"].duplicate()
		ring["type"] = entry["type"]
		_respawn.track(deposit, ring)
		if _first_ice == null and entry["type"] == "ice":
			_first_ice = deposit
	for area: Dictionary in cfg["areas"]:
		if _region_of(area) <= 0 and not area.get("after_nodes", false):
			_respawn.fill(area)


## Each region's resource nodes (`deposits.nodes.counts`), region by region in `world.regions` order
## after every other setup draw from the gameplay generator, each with a HUD marker. A region after
## the first draws its deposit areas just before its nodes.
func _place_resource_nodes() -> void:
	var cfg: Dictionary = _tuning["deposits"]["nodes"]
	var type_cfg: Dictionary = _tuning["deposits"]["types"][cfg["type"]]
	var regions: Array = _tuning["world"]["regions"]
	var early: Array = _tuning["deposits"]["areas"].filter(func(area: Dictionary) -> bool: return not area.get("after_nodes", false))
	for index in regions.size():
		var region: Dictionary = regions[index]
		if index > 0:
			for area: Dictionary in _tuning["deposits"]["areas"]:
				if _region_of(area) == index and not area.get("after_nodes", false):
					_respawn.fill(area)
		var count := int(cfg["counts"][region["id"]])
		if count == 0:
			continue
		var spots := ResourceNode.pick_spots(cfg, region, count, early, _rng)
		if spots.size() < count:
			push_warning("deposits.nodes: placed only %d of %d nodes in '%s'; loosen spacing or clearance" % [spots.size(), count, region["id"]])
		for at in spots:
			var node := ResourceNode.new()
			node.position = Vector3(at.x, ResourceNode.ground_height(_terrain, at, float(cfg["dome_radius"])), at.y)
			add_child(node)
			node.setup_node(cfg, type_cfg, _visual_rng)
			_player.hud.node_targets.append(node)
	for area: Dictionary in _tuning["deposits"]["areas"]:
		if area.get("after_nodes", false):
			_late_respawn.fill(area)
	_player.hud.node_label = cfg["label"]
	_player.hud.node_captions = int(cfg["captions"])


func _spawn_deposit(type: String, at: Vector2) -> Deposit:
	var deposit := Deposit.new()
	deposit.position = Vector3(at.x, _terrain.height_at(at.x, at.y), at.y)
	add_child(deposit)
	deposit.setup(type, _tuning["deposits"]["types"][type], _visual_rng)
	return deposit


func _spawn_player() -> void:
	var player := PLAYER_SCENE.instantiate() as Player
	_player = player
	add_child(player)
	player.setup(_tuning, _terrain, _pod, _terminal_logs)
	player.install_lines = _toast_data["equipment"]
	_build_terraform(player)
	_day_night = DayNight.new()
	add_child(_day_night)
	_day_night.setup(_tuning["day"], SUN_DIRECTION, _sun, _tuning["light"]["sun_energy"], _look, player.get_camera(),
		player.needs, player.hud, _visual_rng)
	_storm = DustStorm.new()
	add_child(_storm)
	_storm.setup(_tuning["storm"], _toast_data["storm"], _rng, _visual_rng, _look, player.needs, _terraform,
		player.get_camera())
	_storm.pod = _pod
	_storm.sheltered = player.is_sheltered_at
	var grit := VisorGrit.new()
	grit.set_anchors_preset(Control.PRESET_FULL_RECT)
	grit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grit.setup(_tuning["storm"]["grit"], _visual_rng)
	var hud_layer := player.get_node("Hud")
	hud_layer.add_child(grit)
	hud_layer.move_child(grit, player.get_node("Hud/VisorFrame").get_index() + 1)
	_storm.grit_changed.connect(grit.set_amount)
	_storm.toast_requested.connect(player.toasts.push)
	_storm.status_changed.connect(func(line: String, alert: bool) -> void:
		player.hud.storm_line = line
		player.hud.storm_line_alert = alert)
	_respawn.machines = player.machines
	_late_respawn.machines = player.machines
	_unit_respawn = Respawn.new()
	add_child(_unit_respawn)
	_unit_respawn.setup(_tuning["death"], player)
	_unit_respawn.shelter_id = _tuning["shelter"]["recipe"]
	_pod.set_unit(_unit_respawn.unit_number)
	_unit_respawn.unit_respawned.connect(_pod.set_unit)
	_clues = Clues.new()
	add_child(_clues)
	_clues.setup(_tuning["clues"], _clue_texts, player, _pod, _unit_respawn)
	_placement = Placement.new()
	add_child(_placement)
	_placement.setup(player, _terrain, _pod, _terraform, _tuning["placement"], _tuning["deconstruct"])
	_placement.growth = _tuning["scenery"]
	var base := BasePieces.new()
	add_child(base)
	base.setup(_tuning["base"], _terrain, player)
	player.base = base
	base.piece_added.connect(player.on_piece_added)
	base.piece_removed.connect(player.on_piece_removed)
	player.needs.room_o2_refill = float(_tuning["base"]["o2_refill"])
	player.needs.room_warmth_refill = float(_tuning["base"]["warmth_refill"])
	_placement.base = base
	_power_grid = PowerGrid.new()
	add_child(_power_grid)
	_power_grid.setup(_tuning["power"], _tuning["items"], player, _terraform, _terrain, _pod, _day_night, _storm,
		_tuning["day"])
	for arg in _args:
		if arg.begins_with("--battery="):
			_power_grid.battery_start = arg.trim_prefix("--battery=").to_float()
	var producers := Producers.new()
	add_child(producers)
	producers.setup(_tuning["producers"], _tuning["items"], player, _terraform, _terrain)
	_bioreactors = Bioreactors.new()
	add_child(_bioreactors)
	_bioreactors.setup(_tuning["food"]["bioreactor"], _tuning["items"], player, base)
	player.stack_dropped.connect(_unit_respawn.drop_stack)
	_apply_start_arg(player)
	_apply_equip_args(player)
	_apply_needs_arg(player)
	_apply_build_args(player)
	_apply_place_args(player)
	_apply_day_args()
	_apply_storm_args()
	_apply_death_args(player)
	_apply_clue_args(player)
	for region: Dictionary in _tuning["world"]["regions"]:
		var cap := NorthCap.new()
		add_child(cap)
		cap.setup(_tuning["north_cap"], region, _toast_data[region["toast"]], _toast_data["home"], _terrain, _visual_rng,
			_terraform, player, _ground_material)
		if region["kind"] == "plains":
			var mons := Olympus.new()
			add_child(mons)
			mons.setup(region["plains"]["olympus"], _env, _tuning["light"]["fog_density"])
			player.get_camera().far = maxf(player.get_camera().far, float(region["plains"]["olympus"]["camera_far"]))
	player.hud.marker_target = _first_ice
	player.hud.marker_label = "Ice"
	_add_marker_beacon(_first_ice)


func _build_terraform(player: Player) -> void:
	_look = WorldLook.new()
	_look.setup(_tuning["terraform"], _tuning["light"], _tuning["day"], _tuning["storm"], _env, _sky_material, _sun,
		_ground_material, _water)
	_terraform = Terraform.new()
	add_child(_terraform)
	_terraform.setup(_tuning["terraform"], player.machines, player.hud, _look)
	_terraform.stage_changed.connect(_on_stage_changed)
	_terraform.milestone_reached.connect(_on_milestone_reached)
	_terraform.completed.connect(_on_terraform_completed)
	var growables := Growables.new()
	add_child(growables)
	growables.setup(_tuning["scenery"], _tuning["world"], _tuning["deposits"], _terrain, _visual_rng, _terraform,
		player.machines)
	_paint = TerrainPaint.new()
	add_child(_paint)
	_paint.setup(_tuning["scenery"]["patches"], player.machines, _ground_material)


func _on_stage_changed(stage: int) -> void:
	_player.needs.stage = stage
	_player.toasts.push("STAGE %d OF %d - %s" % [stage, STAGE_COUNT - 1, _terraform.stage_name(stage)],
		_toast_data["stages"][stage])


func _on_milestone_reached(percent: int) -> void:
	var step := int(_tuning["terraform"]["milestone_step"])
	_player.toasts.push("TERRAFORM %d%%" % percent, _toast_data["milestones"][floori(percent / float(step)) - 1])


func _on_terraform_completed() -> void:
	_player.toasts.push("", _toast_data["complete"])
	await get_tree().create_timer(float(_tuning["ending"]["start_delay"]), false).timeout
	if _unit_respawn.is_dead:
		await _unit_respawn.unit_respawned
	_start_ending(0.0)


## The screens layer with the pause overlay, then the title (tree paused, player camera and HUD
## off) or straight into play, then the ending and results debug args.
func _build_screens(show_title: bool) -> void:
	_screens.layer = SCREENS_LAYER
	add_child(_screens)
	_pause_menu.setup(_ending_texts, _player)
	_add_screen(_pause_menu)
	if show_title:
		var title := Title.new()
		_add_screen(title)
		title.setup(_tuning["title"], _ending_texts, self)
		title.started.connect(_on_title_started)
		_player.get_node("Hud").visible = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = true
	else:
		_playing = true
		_pause_menu.enabled = true
	_apply_flow_args()


func _add_screen(screen: Control) -> void:
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screens.add_child(screen)


func _on_title_started() -> void:
	get_tree().paused = false
	_player.get_camera().make_current()
	_player.get_node("Hud").visible = true
	_player.capture_mouse()
	_playing = true
	_pause_menu.enabled = true


## Runs the ending from `from` seconds into its timeline; no pausing from here on.
func _start_ending(from: float) -> void:
	_playing = false
	_pause_menu.enabled = false
	_storm.stop()
	# The beacon goes with the ice deposit once that is mined out.
	if is_instance_valid(_first_ice):
		for part: Node3D in _beacon:
			part.visible = false
	_player.hud.marker_target = null
	_player.hud.cache_target = null
	_player.hud.node_targets.clear()
	var ending := ENDING_SCENE.instantiate() as Ending
	add_child(ending)
	var feet := Vector2(_player.position.x, _player.position.z)
	var in_room := _player.base != null and _player.base.sealed_at(feet, _player.position.y)
	ending.setup(_tuning["ending"], _ending_texts, _player, _terrain, _day_night, _unit_respawn.unit_number,
		feet if in_room else Vector2.INF)
	ending.finished.connect(_show_results)
	ending.play(from)


func _show_results() -> void:
	_playing = false
	_pause_menu.enabled = false
	var results := Results.new()
	_add_screen(results)
	results.setup(_ending_texts, _clues.caught_count(), _clues.total(), _unit_respawn.unit_number, _play_seconds)


## Evidence/debug aids for story 011: `-- --ending` sets terraform to 100 (no toasts) and runs the
## ending at once, `-- --ending_t=<seconds>` does the same from that point of the timeline,
## `-- --results` shows the results screen and `-- --paused` starts paused (`-- --title` is read in
## `_ready`).
func _apply_flow_args() -> void:
	for arg in _args:
		if arg == "--ending" or arg.begins_with("--ending_t="):
			_terraform.jump_to(Terraform.MAX)
			_player.needs.stage = _terraform.stage
			_start_ending(arg.trim_prefix("--ending_t=").to_float() if arg.begins_with("--ending_t=") else 0.0)
		elif arg == "--results":
			_show_results()
		elif arg == "--paused" and _pause_menu.enabled:
			_pause_menu.set_paused(true)


## Evidence/debug aid: `-- --start=<x>,<z>,<yaw_deg>[,<pitch_deg>]` places the player
## there instead of the cradle. Yaw 0 faces -z, 180 faces +z (out of the door).
func _apply_start_arg(player: Player) -> void:
	for arg in _args:
		if not arg.begins_with("--start="):
			continue
		var parts := arg.trim_prefix("--start=").split_floats(",")
		if parts.size() < 3:
			push_error("--start needs <x>,<z>,<yaw_deg>[,<pitch_deg>], got: " + arg)
			return
		player.place(Vector2(parts[0], parts[1]), parts[2], parts[3] if parts.size() > 3 else 0.0)


## Evidence/debug aid: `-- --needs=<o2>,<warmth>,<hunger>` sets the starting needs (0..100);
## a blank entry keeps its default.
func _apply_needs_arg(player: Player) -> void:
	for arg in _args:
		if not arg.begins_with("--needs="):
			continue
		var parts := arg.trim_prefix("--needs=").split(",")
		if parts.size() != 3:
			push_error("--needs needs <o2>,<warmth>,<hunger>, got: " + arg)
			return
		if parts[0].is_valid_float():
			player.needs.o2 = clampf(parts[0].to_float(), 0.0, player.needs.o2_max)
		if parts[1].is_valid_float():
			player.needs.warmth = clampf(parts[1].to_float(), 0.0, Needs.MAX)
		if parts[2].is_valid_float():
			player.needs.hunger = clampf(parts[2].to_float(), 0.0, Needs.MAX)


## Evidence/debug aids for the equipment: `-- --equip=boots,tank,jetpack` starts with those pieces owned
## (no cost, no install line; the tank starts full), `-- --craft=<id>` crafts that piece at start with
## its cost and install line, as if picked in the Equipment list, `-- --hold_jump=<seconds>` presses
## and holds jump after that many seconds (a jump, then jetpack thrust while airborne) and
## `-- --hold_mine=<seconds>` presses and holds mine after that many seconds and `-- --hold_x=<seconds>` presses and
## holds deconstruct after that many seconds.
func _apply_equip_args(player: Player) -> void:
	for arg in _args:
		if arg.begins_with("--equip="):
			for id: String in arg.trim_prefix("--equip=").split(",", false):
				if player.equipment.has(id):
					player.grant_equipment(id)
				else:
					push_error("--equip: unknown equipment '%s'" % id)
			player.needs.refill()
		elif arg.begins_with("--hold_jump="):
			get_tree().create_timer(arg.trim_prefix("--hold_jump=").to_float(), false).timeout.connect(
				func() -> void: Input.action_press(&"jump"))
		elif arg.begins_with("--hold_mine="):
			get_tree().create_timer(arg.trim_prefix("--hold_mine=").to_float(), false).timeout.connect(
				func() -> void: Input.action_press(&"mine"))
		elif arg.begins_with("--hold_x="):
			get_tree().create_timer(arg.trim_prefix("--hold_x=").to_float(), false).timeout.connect(
				func() -> void: Input.action_press(&"deconstruct"))
	for arg in _args:
		if arg.begins_with("--craft="):
			var id := arg.trim_prefix("--craft=")
			if not player.equipment.has(id):
				push_error("--craft: unknown equipment '%s'" % id)
			else:
				get_tree().process_frame.connect(func() -> void: player.equip(id), CONNECT_ONE_SHOT)


## The full-screen map over the play disc, on the player's HUD layer above the other screens, then its debug
## arguments.
func _build_map(player: Player) -> void:
	var map := MapScreen.new()
	map.set_anchors_preset(Control.PRESET_FULL_RECT)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.get_node("Hud").add_child(map)
	player.map_screen = map
	map.outpost_id = _tuning["shelter"]["recipe"]
	map.setup(_tuning["map"], player.hud, player, _pod, _terrain, float(_tuning["world"]["boundary"]["radius"]),
		_tuning["recipes"]["tabs"], self, player._on_inventory_closed)
	_apply_map_args(map)


## Evidence/debug aids for the map: `-- --reveal=<m>` clears the fog that far around the start, `-- --reveal_all`
## clears it all, `-- --pins=x:z,x:z` drops pins, `-- --open=map` opens the map, then `-- --map_zoom=<n>` and
## `-- --map_centre=<x>,<z>` set its view.
func _apply_map_args(map: MapScreen) -> void:
	for arg in _args:
		if arg.begins_with("--reveal="):
			map.reveal(Vector2(_player.position.x, _player.position.z), arg.trim_prefix("--reveal=").to_float())
		elif arg == "--reveal_all":
			map.reveal_all()
		elif arg.begins_with("--pins="):
			for item in arg.trim_prefix("--pins=").split(",", false):
				var parts := item.split(":")
				if parts.size() != 2 or not parts[0].is_valid_float() or not parts[1].is_valid_float():
					push_error("--pins needs x:z entries, got: " + item)
					continue
				map.add_pin(Vector2(parts[0].to_float(), parts[1].to_float()))
	if _args.has("--open=map"):
		map.set_open(true)
	for arg in _args:
		if arg.begins_with("--map_zoom="):
			map.set_view(map.view_centre(), arg.trim_prefix("--map_zoom=").to_float())
		elif arg.begins_with("--map_centre="):
			var parts := arg.trim_prefix("--map_centre=").split_floats(",")
			if parts.size() != 2:
				push_error("--map_centre needs <x>,<z>, got: " + arg)
				continue
			map.set_view(Vector2(parts[0], parts[1]), map.view_zoom())


## Evidence/debug aids for the build menu: `-- --menu` or `-- --open=build` opens it, `-- --build_tab=<n>` shows its
## n-th tab (from 0), `-- --terminal` opens the terminal log, `-- --unit=<n>` makes the unit in use number n,
## `-- --open=inventory` opens the backpack panel,
## `-- --terraform=<pct>` sets the terraform percent and applies the world look at once without toasts,
## `-- --carry=ice:3,iron:2` sets carried counts (as much as fits in the backpack), `-- --built=o2gen:2` sets built copies per recipe and
## `-- --respawn=<seconds>` overrides the mined-out deposit respawn delay in every area.
func _apply_build_args(player: Player) -> void:
	for arg in _args:
		if arg == "--menu" or arg == "--open=build":
			player.build_menu.set_open(true)
		elif arg.begins_with("--build_tab="):
			player.build_menu.set_tab(arg.trim_prefix("--build_tab=").to_int())
		elif arg == "--terminal":
			player.terminal_panel.set_open(true)
		elif arg.begins_with("--unit="):
			_unit_respawn.unit_number = arg.trim_prefix("--unit=").to_int()
			_pod.set_unit(_unit_respawn.unit_number)
		elif arg == "--open=inventory":
			player.inventory_panel.set_open(true)
		elif arg.begins_with("--terraform="):
			_terraform.jump_to(arg.trim_prefix("--terraform=").to_float())
			player.needs.stage = _terraform.stage
		elif arg.begins_with("--carry="):
			var counts := _parse_counts(arg, "--carry=", player.carried)
			for type: String in counts:
				player.backpack.set_amount(type, counts[type])
		elif arg.begins_with("--respawn="):
			_respawn.delay_override = arg.trim_prefix("--respawn=").to_float()
		elif arg.begins_with("--built="):
			var counts := _parse_counts(arg, "--built=", {})
			for id: String in counts:
				if not player.recipes.has(id):
					push_error("--built: unknown recipe '%s'" % id)
					continue
				for i in counts[id]:
					player.recipes.add_built(id)


## Evidence/debug aids for placement: `-- --place=o2gen:3:14,heater:9:14` adds machines at x:z with no
## cost or checks, `-- --select=<id>` starts with that recipe selected so its ghost is active (and the menu on its
## tab), `-- --rotate=<n>` turns the ghost n quarter turns and
## `-- --patch_age=<seconds>` makes the `--place` machines start that old (green patches and
## nursery saplings already grown) and `-- --plant_store=<n>` starts every placed Sabatier plant with n in store, `-- --bio_store=<n>` every placed bioreactor; `-- --battery=<kWh>` pre-charges
## every placed battery bank.
## `-- --store=locker:iron:30,ice:10` or `-- --store=crate0:iron:6` fills the locker or the n-th placed crate
## (as much as fits) and `-- --open=transfer` opens the transfer screen on the nearest storage.
## `-- --pod_fab` fits the fabricator kit in the pod, `-- --fab_queue=iron_plate,glass_panel` queues pod fabricator jobs at no cost and `-- --open=fabricator` (or any
## other station id: `smelter`, `assembler`) opens that station's screen.
func _apply_place_args(player: Player) -> void:
	for arg in _args:
		if arg.begins_with("--patch_age="):
			_paint.start_age = arg.trim_prefix("--patch_age=").to_float()
			_placement.start_age = _paint.start_age
		elif arg == "--pod_fab":
			player.add_pod_fabricator()
	for arg in _args:
		if arg.begins_with("--place="):
			for item in arg.trim_prefix("--place=").split(",", false):
				var parts := item.split(":")
				if parts.size() != 3 or not player.recipes.has(parts[0]) or not parts[1].is_valid_float() or not parts[2].is_valid_float():
					push_error("--place needs id:x:z entries of known recipes, got: " + item)
					continue
				if BasePieces.is_piece(parts[0]):
					var spot := player.base.snap(parts[0], Vector3(parts[1].to_float(), 0.0, parts[2].to_float()), _placement.turns)
					if player.base.check(spot) != "":
						push_error("--place: %s refused: %s" % [item, player.base.check(spot)])
						continue
					player.base.add(spot)
					player.recipes.add_built(parts[0])
					continue
				player.machines.add(parts[0], parts[1].to_float(), parts[2].to_float())
		elif arg.begins_with("--room="):
			var parts := arg.trim_prefix("--room=").split(",")
			if parts.size() < 4 or not (parts[0].is_valid_float() and parts[1].is_valid_float() and parts[2].is_valid_int() and parts[3].is_valid_int()):
				push_error("--room needs <x>,<z>,<w>,<d>[,open] (metres, then cells), got: " + arg)
				continue
			var corner := player.base.cell_at(parts[0].to_float(), parts[1].to_float())
			for id in player.base.build_room(corner, Vector2i(parts[2].to_int(), parts[3].to_int()), parts.size() > 4 and parts[4] == "open"):
				player.recipes.add_built(id)
		elif arg.begins_with("--select="):
			var id := arg.trim_prefix("--select=")
			if player.recipes.has(id):
				player.build_menu.selected_recipe = id
				player.build_menu.focus_recipe(id)
			else:
				push_error("--select: unknown recipe '%s'" % id)
		elif arg.begins_with("--rotate="):
			for i in arg.trim_prefix("--rotate=").to_int():
				_placement.rotate_ghost()
	for arg in _args:
		if arg.begins_with("--bio_store="):
			_bioreactors.set_store(arg.trim_prefix("--bio_store=").to_int())
		if arg.begins_with("--plant_store="):
			for i in _power_grid.plants.size():
				_power_grid.set_store(i, arg.trim_prefix("--plant_store=").to_int())
	for arg in _args:
		if arg.begins_with("--store="):
			var body := arg.trim_prefix("--store=")
			var target := body.get_slice(":", 0)
			var crates := player.storage.crates()
			var unit := player.storage.locker() if target == "locker" else {}
			if target.begins_with("crate") and target.trim_prefix("crate").is_valid_int() \
					and target.trim_prefix("crate").to_int() < crates.size():
				unit = crates[target.trim_prefix("crate").to_int()]
			if unit.is_empty():
				push_error("--store needs locker or crate<n> of a placed crate, got: " + target)
				continue
			var counts := _parse_counts(body.substr(target.length() + 1), "", player.carried)
			for type: String in counts:
				unit["box"].set_amount(type, counts[type])
	for arg in _args:
		if arg == "--open=transfer":
			player.refresh_available()
			var unit := player.storage.nearest(Vector2(player.position.x, player.position.z), INF)
			if not unit.is_empty():
				player.transfer_screen.open(unit)
		elif arg.begins_with("--fab_queue="):
			for id in arg.trim_prefix("--fab_queue=").split(",", false):
				if player.fabricator == null or not player.fabricator.ids.has(id) or not player.fabricator.enqueue(id, {}):
					push_error("--fab_queue: unknown part or queue full: " + id)
		elif arg.begins_with("--station_queue="):
			var parts := arg.trim_prefix("--station_queue=").split(":")
			var entry := player.nearest_placed(parts[0])
			for id in (parts[1].split(",", false) if parts.size() > 1 else PackedStringArray()):
				if entry.is_empty() or not player.stations.has(entry["key"]) or not player.stations[entry["key"]].enqueue(id, {}):
					push_error("--station_queue: no placed %s queue, unknown part or queue full: %s" % [parts[0], id])
		elif arg.begins_with("--open=") and player.open_placed(arg.trim_prefix("--open=")):
			pass
		elif arg.begins_with("--open=") and player.station_screens.has(arg.trim_prefix("--open=")):
			player.refresh_available()
			player.station_screens[arg.trim_prefix("--open=")].open()
	_paint.start_age = 0.0
	_placement.start_age = 0.0


## Evidence/debug aids for the sol clock: `-- --time=<0..1>` sets the time of day at start
## (0 = midnight, 0.5 = noon) and `-- --day_seconds=<s>` overrides the length of a sol.
func _apply_day_args() -> void:
	for arg in _args:
		if arg.begins_with("--time="):
			_day_night.time_of_day = fposmod(arg.trim_prefix("--time=").to_float(), 1.0)
		elif arg.begins_with("--day_seconds="):
			var seconds := arg.trim_prefix("--day_seconds=").to_float()
			if seconds > 0.0:
				_day_night.day_seconds = seconds
			else:
				push_error("--day_seconds needs a positive number, got: " + arg)


## Evidence/debug aids for the dust storms: `-- --storm` starts with a storm at full strength,
## `-- --storm_in=<seconds>` makes the next storm arrive after that many seconds (a forecast shorter
## than its 45 s if under) and `-- --storm_size=light|normal|heavy` sets the size of the next storm.
func _apply_storm_args() -> void:
	for arg in _args:
		if arg.begins_with("--storm_size="):
			if not _storm.set_next_size(arg.trim_prefix("--storm_size=")):
				push_error("--storm_size needs one of %s, got: %s" % [_tuning["storm"]["sizes"].keys(), arg])
		elif arg.begins_with("--storm_in="):
			_storm.until_next = arg.trim_prefix("--storm_in=").to_float()
	for arg in _args:
		if arg == "--storm":
			_storm.start(float(_tuning["storm"]["ramp_seconds"]))


## Evidence/debug aids for death: `-- --die_in=<seconds>` empties oxygen after that many seconds (the
## signal-lost screen, then the next unit) and `-- --cache=<x>,<z>,ice:3,iron:2` starts with a cache
## lying on the ground at x, z.
func _apply_death_args(player: Player) -> void:
	for arg in _args:
		if arg.begins_with("--die_in="):
			get_tree().create_timer(arg.trim_prefix("--die_in=").to_float(), false).timeout.connect(
				func() -> void: player.needs.o2 = 0.0)
		elif arg.begins_with("--cache="):
			var parts := arg.trim_prefix("--cache=").split(",", true, 2)
			if parts.size() != 3 or not parts[0].is_valid_float() or not parts[1].is_valid_float():
				push_error("--cache needs <x>,<z>,name:count[,name:count...], got: " + arg)
				continue
			var counts := _parse_counts(parts[2], "", player.carried)
			if not counts.is_empty():
				var at := Vector2(parts[0].to_float(), parts[1].to_float())
				_unit_respawn.drop_cache(Vector3(at.x, _terrain.height_at(at.x, at.y), at.y), counts)


## Evidence/debug aids for the clues: `-- --fall=<height_m>` lifts the player that far above the
## ground (after `--start`) so the landing can catch the fall clue, and `-- --clues=manifest,refuel`
## starts with those clues already caught.
func _apply_clue_args(player: Player) -> void:
	for arg in _args:
		if arg.begins_with("--fall="):
			player.position.y += arg.trim_prefix("--fall=").to_float()
		elif arg.begins_with("--clues="):
			for id: String in arg.trim_prefix("--clues=").split(",", false):
				if Clues.IDS.has(id):
					_clues.catch(id)
				else:
					push_error("--clues: unknown clue '%s'" % id)


## Parses `name:count,name:count` after `prefix`; names in `known` (when not empty) must exist.
func _parse_counts(arg: String, prefix: String, known: Dictionary) -> Dictionary:
	var counts := {}
	for pair in arg.trim_prefix(prefix).split(",", false):
		var parts := pair.split(":")
		if parts.size() != 2 or not parts[1].is_valid_int() or (not known.is_empty() and not known.has(parts[0])):
			push_error("%s needs name:count pairs of known names, got: %s" % [prefix.trim_suffix("="), arg])
			return {}
		counts[parts[0]] = parts[1].to_int()
	return counts


func _add_marker_beacon(target: Deposit) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = MARKER_COLOR
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	var diamond := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radial_segments = 4
	shape.rings = 2
	shape.radius = 0.5
	shape.height = 1.0
	diamond.mesh = FlatMesh.flatten(shape)
	diamond.material_override = material
	diamond.scale = Vector3(1.0, 1.6, 1.0)
	diamond.position.y = MARKER_HEIGHT
	diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target.add_child(diamond)
	diamond.create_tween().set_loops().tween_property(diamond, "rotation:y", TAU, MARKER_SPIN_SECONDS).from(0.0)
	var beam := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.04
	rod.bottom_radius = 0.04
	rod.height = MARKER_HEIGHT - 1.0
	rod.radial_segments = 4
	rod.rings = 1
	beam.mesh = rod
	beam.material_override = material
	beam.position.y = (MARKER_HEIGHT - 1.0) * 0.5 + 1.2
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target.add_child(beam)
	_beacon = [diamond, beam]
