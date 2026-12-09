extends Node3D
## Main scene: reads tuning.json, builds the crater (terrain, habitat, deposits, sky and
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
const CLUE_TEXT_KEYS := ["nameplates", "refuel_prompt", "refuel_message", "fall_format"]
const GROUND_SHADER := preload("res://src/terraform/ground.gdshader")
const PLAYER_SCENE := preload("res://src/player/player.tscn")
const ENDING_SCENE := preload("res://src/story/ending.tscn")
## Canvas layer of the title, pause and results screens (above the HUD and the ending overlay).
const SCREENS_LAYER := 10
const REQUIRED_KEYS := {
	"player": ["walk_speed", "sprint_multiplier", "jump_speed", "gravity", "ground_accel", "air_accel",
		"step_height", "step_probe", "body_radius", "eye_height", "fov", "max_pitch_deg",
		"mouse_sensitivity", "play_radius"],
	"needs": ["o2_drain", "o2_sprint_mult", "o2_hungry_mult", "o2_refill_hab", "hunger_drain",
		"o2_low_threshold", "dispenser_range", "o2gen_refill", "o2gen_radius", "heater_refill", "heater_radius",
			"stage_relief", "warmth_refill_hab"],
	"day": ["day_seconds", "night_fraction", "start_time", "warmth_drain_day", "warmth_drain_night", "o2_night_mult",
		"drain_ramp", "sky_fade", "sun_fade", "look_epsilon", "night", "dusk_sun", "dusk_mix", "stars", "moon_distance",
		"moons", "lamp"],
	"death": ["signal_lost_seconds", "first_respawn_unit", "pickup_radius"],
	"clues": ["fall_speed", "look_range", "look_angle_deg"],
	"placement": ["grid", "reach", "ray_limit", "max_slope_spread", "terraform_boost"],
	"mining": ["interval", "range", "piece_flight_time", "spray_count"],
	"deposits": ["types", "min_spacing", "fixed", "areas", "ring", "respawn_seconds"],
	"world": ["terrain_seed", "extent", "cell", "rim_start", "rim_end", "rim_height", "pad_radius",
		"pad_blend", "basin", "mesa", "habitat", "volumetric_fog"],
	"recipes": ["cost_growth", "where_found", "list"],
	"light": ["sun_energy", "ambient_energy", "fog_density", "fog_sky_affect", "volumetric_fog_density"],
	"terraform": ["rates", "resistance", "stage_thresholds", "stage_names", "milestone_step", "look_epsilon",
		"toast_seconds", "terminal_range", "moss", "water", "keyframes"],
	"scenery": ["update_epsilon", "clear_habitat", "clear_deposit", "kinds", "patches", "nursery", "seeder"],
	"ending": ["start_delay", "length", "visor_lift", "hud_lift_px", "flash", "flash_alpha", "stand", "time_of_day",
		"camera", "head_hidden_below", "texts", "type_speed", "text_fade", "landers", "lander_height", "glow_fade",
		"dust_height", "dust_fade", "dust_spread", "eyes_dim", "eye_energy", "slump", "hold_arm_deg", "slump_arm_deg",
		"slump_head_deg", "slump_roll_deg", "slump_lean_deg", "helmet_turn_deg", "fade"],
	"title": ["orbit_radius", "orbit_height", "orbit_seconds", "look_height"],
	"storm": ["first_after", "interval", "forecast_seconds", "clearing_seconds", "ramp_seconds", "forecast_fog",
		"machine_rate_mult", "indoor_fade_seconds", "indoor_wind", "fog_color", "sky_affect", "sizes", "dust", "wall", "machine_tint", "grit", "wind"],
}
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
const DEPOSIT_KEYS := ["label", "units", "radius", "collide_radius", "height", "color"]
const RECIPE_KEYS := ["id", "label", "unlock_percent", "cost", "footprint"]
const MARKER_COLOR := Color("ff9a3c")
const MARKER_HEIGHT := 5.0
const MARKER_SPIN_SECONDS := 3.0
const SUN_DIRECTION := Vector3(0.45, 0.5, 0.75)

var _tuning: Dictionary
var _terrain: Terrain
var _habitat: Habitat
## The only generator that may affect gameplay (deposit placement and respawns).
var _rng := RandomNumberGenerator.new()
## Look-only variation (deposit shapes, scenery layout); never feeds gameplay.
var _visual_rng := RandomNumberGenerator.new()
var _respawn: DepositRespawn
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
	_build_terrain()
	_build_habitat()
	_build_sky_and_light()
	_build_water()
	_place_deposits()
	_spawn_player()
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
	for type: String in types:
		if not _tuning["recipes"]["where_found"].has(type):
			push_error("tuning.json: missing 'recipes.where_found.%s'" % type)
			return false
	for entry: Dictionary in _tuning["recipes"]["list"]:
		for key: String in RECIPE_KEYS:
			if not entry.has(key):
				push_error("tuning.json: recipe %s missing '%s'" % [entry.get("id", "?"), key])
				return false
		for material: String in entry["cost"]:
			if not types.has(material):
				push_error("tuning.json: recipe %s costs unknown material '%s'" % [entry["id"], material])
				return false
	if float(_tuning["death"]["signal_lost_seconds"]) <= 0.0 or float(_tuning["death"]["pickup_radius"]) <= 0.0:
		push_error("tuning.json: death.signal_lost_seconds and death.pickup_radius must be > 0")
		return false
	return _validate_terraform() and _validate_scenery() and _validate_day() and _validate_storm() and _load_texts()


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
	if _clue_texts["nameplates"].size() != Habitat.BUNK_ANGLES_DEG.size():
		push_error("clues.json: needs %d nameplates, one per bunk" % Habitat.BUNK_ANGLES_DEG.size())
		return false
	if float(_tuning["clues"]["fall_speed"]) <= 0.0 or float(_tuning["clues"]["look_range"]) <= 0.0:
		push_error("tuning.json: clues.fall_speed and clues.look_range must be > 0")
		return false
	var step := int(_tuning["terraform"]["milestone_step"])
	if _toast_data.get("milestones", []).size() != floori(100.0 / step) or _toast_data.get("stages", []).size() != STAGE_COUNT \
			or not _toast_data.has("complete") or not _toast_data.get("storm") is Dictionary:
		push_error("toast_notes.json: needs %d milestones, %d stages, 'complete' and 'storm'" % [floori(100.0 / step), STAGE_COUNT])
		return false
	for key: String in DustStorm.TEXT_KEYS:
		if not _toast_data["storm"].has(key):
			push_error("toast_notes.json: missing 'storm.%s'" % key)
			return false
	for id: String in _tuning["storm"]["sizes"]:
		if not _toast_data["storm"]["bodies"].has(id) or not _toast_data["storm"]["sizes"].has(id):
			push_error("toast_notes.json: storm.bodies and storm.sizes need an entry for size '%s'" % id)
			return false
	if not _terminal_logs.has("entries") or not _terminal_logs.has("title") or not _terminal_logs.has("locked_format"):
		push_error("terminal_logs.json: needs title, locked_format and entries")
		return false
	for entry: Dictionary in _terminal_logs["entries"]:
		if not (entry.has("percent") and entry.has("title") and entry.has("text")):
			push_error("terminal_logs.json: entry missing percent, title or text: %s" % entry)
			return false
	return true


func _build_terrain() -> void:
	_terrain = Terrain.new(_tuning["world"])
	var ground := MeshInstance3D.new()
	ground.mesh = _terrain.build_mesh()
	# Face colours are authored as sRGB hex; the shader converts them to linear itself (Godot does not for
	# shaders) and mixes in the moss tint, so the 0% look matches the old StandardMaterial3D.
	_ground_material = ShaderMaterial.new()
	_ground_material.shader = GROUND_SHADER
	ground.material_override = _ground_material
	add_child(ground)


func _build_habitat() -> void:
	_habitat = Habitat.new()
	add_child(_habitat)
	_habitat.setup(_tuning["world"]["habitat"], _clue_texts["nameplates"])


func _build_sky_and_light() -> void:
	var light: Dictionary = _tuning["light"]
	_sky_material = ProceduralSkyMaterial.new()
	_sky_material.sky_top_color = Color("c9925c")
	_sky_material.sky_horizon_color = Color("ebbb7c")
	_sky_material.ground_horizon_color = Color("d9a56f")
	_sky_material.ground_bottom_color = Color("a5703f")
	_sky_material.sun_angle_max = 8.0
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
	env.fog_enabled = true
	env.fog_light_color = Color("dcaa72")
	env.fog_density = light["fog_density"]
	env.fog_sky_affect = light["fog_sky_affect"]
	if _tuning["world"]["volumetric_fog"]:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = light["volumetric_fog_density"]
		env.volumetric_fog_albedo = Color("e8b985")
		env.volumetric_fog_length = 100.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.basis = Basis.looking_at(-SUN_DIRECTION.normalized())
	sun.light_color = Color("fff0dc")
	sun.light_energy = light["sun_energy"]
	sun.light_angular_distance = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 120.0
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


## Fixed deposits come back in the `deposits.ring` around the habitat; area deposits in their own area.
func _place_deposits() -> void:
	var cfg: Dictionary = _tuning["deposits"]
	_respawn = DepositRespawn.new()
	add_child(_respawn)
	_respawn.setup(cfg, _rng, _habitat, _spawn_deposit)
	for entry: Dictionary in cfg["fixed"]:
		var deposit := _spawn_deposit(entry["type"], Vector2(entry["x"], entry["z"]))
		var ring: Dictionary = cfg["ring"].duplicate()
		ring["type"] = entry["type"]
		_respawn.track(deposit, ring)
		if _first_ice == null and entry["type"] == "ice":
			_first_ice = deposit
	for area: Dictionary in cfg["areas"]:
		_respawn.fill(area)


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
	player.setup(_tuning, _terrain, _habitat, _terminal_logs)
	_build_terraform(player)
	_day_night = DayNight.new()
	add_child(_day_night)
	_day_night.setup(_tuning["day"], SUN_DIRECTION, _sun, _tuning["light"]["sun_energy"], _look, player.get_camera(),
		player.needs, player.hud, _visual_rng)
	_storm = DustStorm.new()
	add_child(_storm)
	_storm.setup(_tuning["storm"], _toast_data["storm"], _rng, _visual_rng, _look, player.needs, _terraform,
		player.get_camera())
	_storm.habitat = _habitat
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
	_unit_respawn = Respawn.new()
	add_child(_unit_respawn)
	_unit_respawn.setup(_tuning["death"], player)
	_clues = Clues.new()
	add_child(_clues)
	_clues.setup(_tuning["clues"], _clue_texts, player, _habitat, _unit_respawn)
	_placement = Placement.new()
	add_child(_placement)
	_placement.setup(player, _terrain, _habitat, _terraform, _tuning["placement"])
	_placement.growth = _tuning["scenery"]
	_apply_start_arg(player)
	_apply_needs_arg(player)
	_apply_build_args(player)
	_apply_place_args(player)
	_apply_day_args()
	_apply_storm_args()
	_apply_death_args(player)
	_apply_clue_args(player)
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
	var ending := ENDING_SCENE.instantiate() as Ending
	add_child(ending)
	ending.setup(_tuning["ending"], _ending_texts, _player, _terrain, _day_night, _unit_respawn.unit_number)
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
			player.needs.o2 = clampf(parts[0].to_float(), 0.0, Needs.MAX)
		if parts[1].is_valid_float():
			player.needs.warmth = clampf(parts[1].to_float(), 0.0, Needs.MAX)
		if parts[2].is_valid_float():
			player.needs.hunger = clampf(parts[2].to_float(), 0.0, Needs.MAX)


## Evidence/debug aids for the build menu: `-- --menu` opens it, `-- --terminal` opens the habitat log,
## `-- --terraform=<pct>` sets the terraform percent and applies the world look at once without toasts,
## `-- --carry=ice:3,iron:2` sets carried counts, `-- --built=o2gen:2` sets built copies per recipe and
## `-- --respawn=<seconds>` overrides the mined-out deposit respawn delay.
func _apply_build_args(player: Player) -> void:
	for arg in _args:
		if arg == "--menu":
			player.build_menu.set_open(true)
		elif arg == "--terminal":
			player.terminal_panel.set_open(true)
		elif arg.begins_with("--terraform="):
			_terraform.jump_to(arg.trim_prefix("--terraform=").to_float())
			player.needs.stage = _terraform.stage
		elif arg.begins_with("--carry="):
			var counts := _parse_counts(arg, "--carry=", player.carried)
			for type: String in counts:
				player.carried[type] = counts[type]
				player.hud.set_count(type, counts[type])
		elif arg.begins_with("--respawn="):
			_respawn.delay = arg.trim_prefix("--respawn=").to_float()
		elif arg.begins_with("--built="):
			var counts := _parse_counts(arg, "--built=", {})
			for id: String in counts:
				if not player.recipes.has(id):
					push_error("--built: unknown recipe '%s'" % id)
					continue
				for i in counts[id]:
					player.recipes.add_built(id)


## Evidence/debug aids for placement: `-- --place=o2gen:3:14,heater:9:14` adds machines at x:z with no
## cost or checks, `-- --select=<id>` starts with that recipe selected so its ghost is active and
## `-- --patch_age=<seconds>` makes the `--place` machines start that old (green patches and
## nursery saplings already grown).
func _apply_place_args(player: Player) -> void:
	for arg in _args:
		if arg.begins_with("--patch_age="):
			_paint.start_age = arg.trim_prefix("--patch_age=").to_float()
			_placement.start_age = _paint.start_age
	for arg in _args:
		if arg.begins_with("--place="):
			for item in arg.trim_prefix("--place=").split(",", false):
				var parts := item.split(":")
				if parts.size() != 3 or not player.recipes.has(parts[0]) or not parts[1].is_valid_float() or not parts[2].is_valid_float():
					push_error("--place needs id:x:z entries of known recipes, got: " + item)
					continue
				player.machines.add(parts[0], parts[1].to_float(), parts[2].to_float())
		elif arg.begins_with("--select="):
			var id := arg.trim_prefix("--select=")
			if player.recipes.has(id):
				player.build_menu.selected_recipe = id
			else:
				push_error("--select: unknown recipe '%s'" % id)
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
## ground (after `--start`) so the landing can catch the fall clue, and `-- --clues=bunks,refuel`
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
	target.add_child(beam)
	_beacon = [diamond, beam]
