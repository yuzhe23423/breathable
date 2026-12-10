class_name Ending
extends Node3D
## The 100% ending, about 24 s, scripted on one timeline with input locked: the visor lifts (HUD
## slides up and fades, the screen flashes bright, "RESPIRATORY SYSTEM: NOT INSTALLED"); under the
## flash the body is moved to its spot outside the pod and the camera pulls back from the head
## to show the robot holding its helmet; three landers come down with flame and dust ("DECOMMISSIONING
## UNIT nn"); the eyes dim and the robot slumps; the screen fades to black with the closing line.
## Every beat is a function of the timeline time, so `play(from)` can start anywhere.
## Times and camera keyframes: the `ending` tuning block; texts: src/data/ending.json.
##
## Implements: design/game-brief.md (Goal & fail state, Features item 11), story 011.

## Emitted once when the timeline reaches its end (the screen is black).
signal finished

const OVERLAY_LAYER := 5

var _cfg: Dictionary
var _texts: Dictionary
var _player: Player
var _terrain: Terrain
var _day_night: DayNight
var _unit: int
var _hud_controls: Array[Control] = []
var _hud_layer: CanvasLayer
var _overlay := EndingOverlay.new()
var _camera := Camera3D.new()
var _robot := EndingRobot.new()
var _landers: Array[Lander] = []
var _stand: Vector3
var _facing: Vector3
var _time: float = 0.0
var _cut: bool = false


## `cfg` is the `ending` tuning block, `texts` the parsed ending.json, `unit` the unit number shown
## in the decommission line, `stand_at` the ground spot of the sealed room the unit is in (else the
## `stand` spot by the pod's hatch).
func setup(cfg: Dictionary, texts: Dictionary, player: Player, terrain: Terrain, day_night: DayNight, unit: int,
		stand_at: Vector2 = Vector2.INF) -> void:
	_cfg = cfg
	_texts = texts
	_player = player
	_terrain = terrain
	_day_night = day_night
	_unit = unit
	_hud_layer = player.get_node("Hud")
	for child in _hud_layer.get_children():
		if child is Control:
			_hud_controls.append(child)
	var layer := CanvasLayer.new()
	layer.layer = OVERLAY_LAYER
	add_child(layer)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_overlay)
	var stand: Dictionary = cfg["stand"]
	var at := stand_at if stand_at.is_finite() else Vector2(stand["x"], stand["z"])
	_stand = Vector3(at.x, terrain.height_at(at.x, at.y), at.y)
	_facing = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(float(stand["yaw_deg"])))
	_robot.build(cfg)
	_robot.position = _stand
	_robot.rotation.y = deg_to_rad(float(stand["yaw_deg"]))
	_robot.visible = false
	add_child(_robot)
	for entry: Dictionary in cfg["landers"]:
		var lander := Lander.new()
		lander.build()
		var x: float = _stand.x + float(entry["x"])
		var z: float = _stand.z + float(entry["z"])
		lander.position = Vector3(x, terrain.height_at(x, z), z)
		lander.visible = false
		add_child(lander)
		_landers.append(lander)
	var eye := player.get_camera()
	_camera.fov = eye.fov
	_camera.near = eye.near
	_camera.far = eye.far
	add_child(_camera)


## Locks input and runs the timeline from `from` seconds (0 for the full sequence).
func play(from: float) -> void:
	_player.set_input_locked(true)
	_time = from
	_show(_time)


func _process(delta: float) -> void:
	_time += delta
	_show(_time)
	if _time >= float(_cfg["length"]):
		set_process(false)
		finished.emit()


func _show(t: float) -> void:
	var lift := _ramp(t, _cfg["visor_lift"])
	for control in _hud_controls:
		control.position.y = -float(_cfg["hud_lift_px"]) * lift
		control.self_modulate.a = 1.0 - lift
	_hud_layer.visible = lift < 1.0
	var flash: Array = _cfg["flash"]
	_overlay.flash = float(_cfg["flash_alpha"]) * (_ramp(t, [flash[0], flash[1]]) - _ramp(t, [flash[1], flash[2]]))
	if not _cut and t >= float(flash[1]):
		_cut_to_body()
	if _cut:
		_aim_camera(t)
		var slump := _ramp(t, _cfg["slump"])
		_robot.pose(slump, 1.0 - _ramp(t, _cfg["eyes_dim"]))
		for i in _landers.size():
			_show_lander(_landers[i], _cfg["landers"][i], t)
	_overlay.black = _ramp(t, _cfg["fade"])
	_overlay.time = t
	_overlay.lines.clear()
	var fade: float = _cfg["text_fade"]
	for entry: Dictionary in _cfg["texts"]:
		var from: float = entry["from"]
		var to: float = entry["to"]
		if t < from or t > to:
			continue
		_overlay.lines.append({
			"text": String(_texts[entry["id"]]).format({"unit": "%02d" % _unit}),
			"style": entry["style"],
			"alpha": minf(clampf((t - from) / fade, 0.0, 1.0), clampf((to - t) / fade, 0.0, 1.0)),
			"chars": (t - from) * float(_cfg["type_speed"]),
		})
	_overlay.queue_redraw()


## Under the flash: the body moves to its spot outside the pod, the sun to its hour, and the
## view switches to the ending camera (still at the eyes).
func _cut_to_body() -> void:
	_cut = true
	_player.place(Vector2(_stand.x, _stand.z), float(_cfg["stand"]["yaw_deg"]), 0.0)
	_day_night.time_of_day = _cfg["time_of_day"]
	_robot.visible = true
	_camera.make_current()


## Camera keyframes orbit the robot: `orbit_deg` 0 is in front of it, 180 behind; distance 0 is
## at the eyes, looking `look_ahead` metres along the facing.
func _aim_camera(t: float) -> void:
	var keys: Array = _cfg["camera"]
	var a: Dictionary = keys[0]
	var b: Dictionary = keys[0]
	for key: Dictionary in keys:
		b = key
		if float(key["t"]) >= t:
			break
		a = key
	var u := 0.0 if a == b else smoothstep(float(a["t"]), float(b["t"]), t)
	var at := {}
	for field: String in ["distance", "height", "orbit_deg", "look_height", "look_ahead"]:
		at[field] = lerpf(float(a[field]), float(b[field]), u)
	var out := _facing.rotated(Vector3.UP, deg_to_rad(at["orbit_deg"]))
	_camera.position = _stand + out * float(at["distance"]) + Vector3.UP * float(at["height"])
	var target := _stand + Vector3.UP * float(at["look_height"]) + _facing * float(at["look_ahead"])
	_camera.look_at(target)
	_robot.set_head_visible(float(at["distance"]) >= float(_cfg["head_hidden_below"]))


## Descent eases out to a stop at `land`; the flame burns until then and fades after, and the dust
## rises once the craft is below `dust_height`, spreads, and settles after touchdown.
func _show_lander(lander: Lander, entry: Dictionary, t: float) -> void:
	var start: float = entry["start"]
	var land: float = entry["land"]
	lander.visible = t >= start
	if t < start:
		return
	var height: float = _cfg["lander_height"]
	var dust_height: float = _cfg["dust_height"]
	var dust_fade: float = _cfg["dust_fade"]
	var u := clampf((t - start) / (land - start), 0.0, 1.0)
	var altitude := height * pow(1.0 - u, 2.0)
	var glow := 1.0 if t < land else clampf(1.0 - (t - land) / float(_cfg["glow_fade"]), 0.0, 1.0)
	var dust_start := start + (land - start) * (1.0 - sqrt(dust_height / height))
	var dust := 0.0
	if t >= dust_start:
		dust = 1.0 - altitude / dust_height if t < land else clampf(1.0 - (t - land) / dust_fade, 0.0, 1.0)
	var spread := float(_cfg["dust_spread"]) * clampf((t - dust_start) / (land - dust_start + dust_fade), 0.0, 1.0)
	lander.show_state(altitude, glow, dust, spread)


## 0 before `span[0]`, 1 after `span[1]`, smooth between.
func _ramp(t: float, span: Array) -> float:
	return smoothstep(float(span[0]), float(span[1]), t)
