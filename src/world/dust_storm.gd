class_name DustStorm
extends Node3D
## Dust storms: seeded weather fronts of three sizes. A forecast comes first (toast, HUD line, a dust
## wall rising on the horizon, fog creeping up), then the storm ramps in over `ramp_seconds`, holds
## and ramps out; then a Clearing spell leaves machines at reduced rate and dusty until it ends.
## While it blows `WorldLook` thickens and tints the fog, `Needs` drains warmth faster, dust streaks
## blow past the camera, the visor gathers grit and the wind roars. Machines add only
## `machine_rate_mult` of their terraform rate through Active and Clearing and wear a dust layer.
## Time stands still with the tree (title, pause menu: the Halted state); `stop` clears everything at
## once for good (the ending: Over). All numbers come from the `storm` tuning block and all texts from
## the `storm` entry of toast_notes.json. The node never touches UI: it emits signals for the toast,
## the HUD line and the visor grit.
##
## Implements: design/gdd/dust-storms.md, story 013 (grown from story 012).

## Emitted when a forecast starts; `size` is the storm's size id.
signal forecast_started(size: String)
## Emitted when the storm arrives and starts to ramp in.
signal storm_started
## Emitted when the Active spell ends and the dust is gone (the "STORM PASSED" moment).
signal storm_ended
## Emitted when Clearing ends and machines are back to full.
signal cleared
## Emitted when `strength` changes.
signal strength_changed(value: float)
## Emitted when the visor grit amount (0..1) changes: storm strength, faded out under the dome.
signal grit_changed(value: float)
## Emitted when the HUD storm line changes; a blank `line` hides it, `alert` marks the active storm.
signal status_changed(line: String, alert: bool)
## Emitted when a toast should be shown.
signal toast_requested(header: String, body: String)

## Storm states. `HALTED` is the tree's pause (title, pause menu): the node stops with it and reports
## it from `get_state`, then carries on from the state it left.
enum State { CALM, FORECAST, ACTIVE, CLEARING, HALTED, OVER }

## Allowed state changes. Anything else is refused. `ACTIVE` straight from `CALM` is the debug start.
const TRANSITIONS := {
	State.CALM: [State.FORECAST, State.ACTIVE, State.OVER],
	State.FORECAST: [State.ACTIVE, State.OVER],
	State.ACTIVE: [State.CLEARING, State.OVER],
	State.CLEARING: [State.CALM, State.OVER],
	State.OVER: [],
}
## Keys `storm.dust` must carry.
const DUST_KEYS: Array[String] = ["amount", "lifetime", "box", "speed", "spread_deg", "wind_deg", "size", "color", "alpha"]
## Keys every entry of `storm.sizes` must carry.
const SIZE_KEYS: Array[String] = ["weight", "duration", "warmth_mult", "fog_density_mult", "volumetric_density_mult",
	"dust_alpha_mult"]
## Keys of the `storm` entry of toast_notes.json.
const TEXT_KEYS: Array[String] = ["header", "bodies", "passed_header", "passed", "sizes", "line_forecast", "line_active"]

## Storm strength now, 0 (clear) to 1 (full storm).
var strength: float = 0.0
## Seconds of play until the next storm arrives; counts down while calm and in the forecast.
var until_next: float
## The drop pod. While the camera is inside it the storm's fog, dust and grit fade out and the
## wind is muffled; Warmth and machines are unaffected (the pod's refill is the shelter).
var pod: DropPod
## Optional `func(p: Vector2) -> bool`, true under any shelter (the pod or an outpost shelter); when set it
## replaces the pod check for the indoor fade.
var sheltered: Callable

## The site's frame: the storm reads where the camera is in the local map, bends its wall onto the curve and stands
## its dust upright to the local up.
var frame := SiteFrame.flat()
var _cfg: Dictionary
var _texts: Dictionary
## Storm timing generator, seeded once from the gameplay generator so the same seed gives the same
## storm times and sizes whatever else draws from it later.
var _rng := RandomNumberGenerator.new()
var _look: WorldLook
var _needs: Needs
var _terraform: Terraform
var _camera: Camera3D
var _wall := DustWall.new()
var _wind := StormWind.new()
var _dust := CPUParticles3D.new()
var _dust_material := StandardMaterial3D.new()
var _dust_alpha: float
var _state: State = State.CALM
## Size id of the storm that is scheduled, forecast or blowing.
var _size: String
var _forecast_len: float = 1.0
## How far the forecast had got (0..1) when the storm arrived; it carries the fog and wind over.
var _forecast_done: float = 0.0
var _age: float = 0.0
var _clearing_left: float = 0.0
var _line: String = ""
var _line_alert: bool = false
## How far the view is sheltered: 0 outside, 1 under the dome, eased over `indoor_fade_seconds`.
var _indoor: float = 0.0


## `cfg` is the `storm` block, `texts` the `storm` entry of toast_notes.json. `rng` is the gameplay
## generator (storm times and sizes), `visual_rng` the look-only one (dust, wall, grit, gusts). The
## storm writes `needs`, `terraform` and the world `look`; the dust follows `camera`.
func setup(cfg: Dictionary, texts: Dictionary, rng: RandomNumberGenerator, visual_rng: RandomNumberGenerator,
		look: WorldLook, needs: Needs, terraform: Terraform, camera: Camera3D) -> void:
	_cfg = cfg
	_texts = texts
	_rng.seed = rng.randi()
	_schedule(cfg["first_after"])
	_look = look
	_needs = needs
	_terraform = terraform
	_camera = camera
	var tint: Dictionary = cfg["machine_tint"]
	Machine.setup_dust(Color(tint["color"]), tint["max_alpha"])

	# Thin wide billboards blown along the wind in world space: they read as sideways streaks.
	var dust: Dictionary = cfg["dust"]
	_dust_alpha = dust["alpha"]
	_dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_material.vertex_color_use_as_albedo = true
	_dust_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_dust_material.albedo_color = Color(Color(dust["color"]), 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(dust["size"][0], dust["size"][1])
	quad.material = _dust_material
	var wind := deg_to_rad(dust["wind_deg"])
	_dust.mesh = quad
	_dust.amount = dust["amount"]
	_dust.lifetime = dust["lifetime"]
	_dust.preprocess = dust["lifetime"]
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(dust["box"][0], dust["box"][1], dust["box"][2])
	_dust.direction = Vector3(sin(wind), 0.0, -cos(wind))
	_dust.spread = dust["spread_deg"]
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = dust["speed"][0]
	_dust.initial_velocity_max = dust["speed"][1]
	_dust.use_fixed_seed = true
	_dust.seed = visual_rng.randi()
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.emitting = false
	add_child(_dust)

	add_child(_wall)
	_wall.frame = frame
	_wall.setup(cfg["wall"], dust["wind_deg"], visual_rng)
	add_child(_wind)
	_wind.setup(cfg["wind"], visual_rng)


## The state now: `HALTED` while the tree is paused (title or pause menu), else the storm's own.
func get_state() -> State:
	if is_inside_tree() and get_tree().paused and _state != State.OVER:
		return State.HALTED
	return _state


## Size id (`light`, `normal` or `heavy`) of the scheduled, forecast or blowing storm.
func get_size() -> String:
	return _size


## Debug: makes the scheduled storm `size` instead of the one drawn. False when `size` is unknown.
func set_next_size(size: String) -> bool:
	if not _cfg["sizes"].has(size):
		return false
	_size = size
	return true


## Starts a storm `age` seconds in, with no forecast: 0 rolls in from clear, `ramp_seconds` is full
## strength at once. Ignored once a storm is blowing or after the ending.
func start(age: float) -> void:
	if _state in [State.ACTIVE, State.CLEARING, State.OVER]:
		return
	_age = age
	_enter(State.ACTIVE)


## Clears any storm at once and stops storms for good (the ending).
func stop() -> void:
	if _state == State.OVER:
		return
	_enter(State.OVER)
	set_process(false)


func _process(delta: float) -> void:
	var cam := frame.to_local(_camera.global_position)
	var at := Vector2(cam.x, cam.z)
	var inside: bool = sheltered.call(at) if sheltered.is_valid() else pod != null and pod.contains(at)
	_indoor = move_toward(_indoor, 1.0 if inside else 0.0, delta / float(_cfg["indoor_fade_seconds"]))
	match _state:
		State.CALM:
			if _terraform.percent >= Terraform.MAX:
				return
			until_next -= delta
			if until_next <= 0.0:
				_age = 0.0
				_enter(State.ACTIVE)
			elif until_next <= float(_cfg["forecast_seconds"]):
				_forecast_len = until_next
				_enter(State.FORECAST)
		State.FORECAST:
			until_next -= delta
			if until_next <= 0.0:
				_age = 0.0
				_enter(State.ACTIVE)
			else:
				_update_forecast()
		State.ACTIVE:
			_age += delta
			if _age >= _duration():
				_enter(State.CLEARING)
			else:
				_update_active()
		State.CLEARING:
			_clearing_left -= delta
			if _clearing_left <= 0.0:
				_enter(State.CALM)
			else:
				Machine.set_dust(_clearing_left / float(_cfg["clearing_seconds"]))


func _enter(next: State) -> void:
	if not next in TRANSITIONS[_state]:
		push_error("DustStorm: no transition %s -> %s" % [State.keys()[_state], State.keys()[next]])
		return
	_state = next
	match next:
		State.FORECAST:
			_update_forecast()
			toast_requested.emit(_texts["header"], _texts["bodies"][_size])
			forecast_started.emit(_size)
		State.ACTIVE:
			var entry: Dictionary = _cfg["sizes"][_size]
			_needs.storm_warmth_mult = entry["warmth_mult"]
			_terraform.machine_rate_mult = _cfg["machine_rate_mult"]
			_dust.emitting = true
			_update_active()
			storm_started.emit()
		State.CLEARING:
			_clearing_left = _cfg["clearing_seconds"]
			_dust.emitting = false
			_set_strength(0.0)
			_push_look(0.0)
			_wall.set_state(0.0, 0.0, _look.get_daylight())
			_wind.set_wind(0.0, 0.0)
			_set_line("", false)
			Machine.set_dust(1.0)
			toast_requested.emit(_texts["passed_header"], _texts["passed"])
			storm_ended.emit()
		State.CALM:
			Machine.set_dust(0.0)
			_terraform.machine_rate_mult = 1.0
			_forecast_done = 0.0
			_schedule(_cfg["interval"])
			cleared.emit()
		State.OVER:
			_dust.emitting = false
			_set_strength(0.0)
			_push_look(0.0)
			_wall.set_state(0.0, 0.0, _look.get_daylight())
			_wind.set_wind(0.0, 0.0)
			_set_line("", false)
			Machine.set_dust(0.0)
			_terraform.machine_rate_mult = 1.0
			_needs.storm = 0.0


## Forecast: the wall climbs, fog and distant wind build and the HUD counts down.
func _update_forecast() -> void:
	_forecast_done = clampf(1.0 - until_next / _forecast_len, 0.0, 1.0)
	_push_look(_forecast_done * float(_cfg["forecast_fog"]))
	_wall.set_state(smoothstep(0.0, 1.0, _forecast_done), 1.0, _look.get_daylight())
	_wind.set_wind(_forecast_done * _wind_shelter(), 0.0)
	var left := ceili(until_next)
	_set_line(_texts["line_forecast"] % ["%d:%02d" % [left / 60, left % 60], _texts["sizes"][_size]], false)


## Active: strength follows the 4 s ramps. The fog starts from where the forecast left it and the
## machine dust only rises; it fades in Clearing.
func _update_active() -> void:
	var ramp := float(_cfg["ramp_seconds"])
	var ramp_in := smoothstep(0.0, ramp, _age)
	var ramp_out := smoothstep(0.0, ramp, _duration() - _age)
	_set_strength(minf(ramp_in, ramp_out))
	_push_look(lerpf(_forecast_done * float(_cfg["forecast_fog"]), 1.0, ramp_in) * ramp_out)
	_wall.set_state(1.0, (1.0 - ramp_in) * ramp_out, _look.get_daylight())
	_wind.set_wind(_forecast_done * ramp_out * _wind_shelter(), strength * _wind_shelter())
	_refresh_view()
	Machine.set_dust(ramp_in)
	var eye := _camera.global_position
	_dust.global_transform = Transform3D(frame.basis_at(frame.to_local(eye)), eye)
	_set_line(_texts["line_active"] % _texts["sizes"][_size], true)


func _duration() -> float:
	return _cfg["sizes"][_size]["duration"]


## Draws the next arrival in `span` seconds from the storm generator, then its size.
func _schedule(span: Array) -> void:
	until_next = _rng.randf_range(span[0], span[1])
	var total := 0.0
	for id: String in _cfg["sizes"]:
		total += float(_cfg["sizes"][id]["weight"])
	var pick := _rng.randf() * total
	for id: String in _cfg["sizes"]:
		_size = id
		pick -= float(_cfg["sizes"][id]["weight"])
		if pick < 0.0:
			break


func _push_look(amount: float) -> void:
	var entry: Dictionary = _cfg["sizes"][_size]
	_look.set_storm(amount * (1.0 - _indoor), entry["fog_density_mult"], entry["volumetric_density_mult"])


## Wind loudness factor: 1 outside, `indoor_wind` under the dome.
func _wind_shelter() -> float:
	return lerpf(1.0, float(_cfg["indoor_wind"]), _indoor)


## Dust streak opacity and visor grit for the current strength, faded out under the dome.
func _refresh_view() -> void:
	var seen := strength * (1.0 - _indoor)
	_dust_material.albedo_color.a = _dust_alpha * float(_cfg["sizes"][_size]["dust_alpha_mult"]) * seen
	grit_changed.emit(seen)


func _set_strength(value: float) -> void:
	if value == strength:
		return
	strength = value
	_needs.storm = value
	_refresh_view()
	strength_changed.emit(value)


func _set_line(line: String, alert: bool) -> void:
	if line == _line and alert == _line_alert:
		return
	_line = line
	_line_alert = alert
	status_changed.emit(line, alert)
