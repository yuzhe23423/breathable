class_name GlobeScreen
extends Control
## The globe screen, opened by FLY on the hopper screen: a full-screen panel in the map's style with a Mars globe
## drawn in 2D (an orthographic sphere: a rust disc shaded to a dark limb, darker albedo patches and the north polar
## cap, all from the `travel` tuning block) that turns slowly by itself and turns under a drag. Each globe site in
## `travel.sites` has a marker on the front face, the hopper's site in its own colour. Hovering a marker, or
## Left/Right (`ui_left`/`ui_right`, which also turns the globe to face it), selects it: its name, distance from
## here, the hop's fuel against the tank and the flight hours. A hop the tank can't cover shows its fuel in red and
## how much more methalox it needs; the current site and sites not surveyed yet can't be confirmed either.
## Enter (`ui_accept`) or CONFIRM asks the caller to fly; Esc closes. Display and input only: `GlobeRules` owns the
## pick rule, `Sites` the numbers and the caller spends the fuel and flies.
##
## Implements: design/gdd/mars-travel.md (rule 9), story 045.

## Keys this screen and `Flight` add to the `travel` tuning block.
const KEYS := ["globe_title", "globe_legend", "globe_panel_width", "globe_info_width", "globe_spin_deg_s",
	"globe_tilt_deg", "globe_tilt_max", "globe_drag_deg_px", "globe_drag_threshold", "globe_pick_px",
	"globe_shade_steps", "globe_light", "globe_cap_deg", "globe_patches", "globe_colors", "pick_hint_text",
	"distance_format", "fuel_format", "hours_format", "here_text", "not_surveyed_text", "short_format", "confirm_text",
	"flight_seconds", "launch_seconds", "landing_seconds", "flight_fade_seconds", "flight_shake", "flight_shake_hz",
	"arc_lift", "sol_hours", "launch_text", "coast_format", "landing_text"]
## Keys of `travel.globe_colors`.
const COLOR_KEYS := ["space", "base", "limb", "patch", "cap", "haze", "marker", "current", "selected", "arc", "glow"]
const PAD := 14.0
const HEADER_HEIGHT := 34.0
const FOOTER_HEIGHT := 30.0
const LINE := 28.0
const BUTTON_HEIGHT := 36.0
const NAME_SIZE := 20
const SMALL_SIZE := 15
const MARKER_RADIUS := 5.0
const RING_RADIUS := 10.0
const GLOBE_FILL := 0.92
const PANEL := Color(0.08, 0.05, 0.04, 0.88)
const GREY := Color("a89c90")
const BUTTON_FILL := Color(1.0, 0.6, 0.24, 0.22)
const DISABLED_FILL := Color(1.0, 1.0, 1.0, 0.05)
const DISABLED_EDGE := Color(0.66, 0.61, 0.56, 0.45)

## True while the screen is shown.
var is_open: bool = false
## The `travel.sites` id the hopper stands at (set by the caller before `open`).
var here_id: String = ""

var _cfg: Dictionary = {}
var _hud: PlayerHud
var _surveyed: Callable
var _confirm: Callable
var _closed: Callable
var _entry: Dictionary = {}
var _rect: Rect2
var _globe_rect: Rect2
var _info_rect: Rect2
var _lon0: float = 0.0
var _tilt: float = 0.0
var _selected: int = -1
var _pressing: bool = false
var _dragging: bool = false
var _press_at := Vector2.ZERO
var _over_confirm: bool = false
var _notice: String = ""
var _notice_left: float = 0.0


## Takes the `travel` tuning block, the HUD (layout band, vitals strip), `surveyed` (site id -> bool: the site has
## a buildable preset), `confirm` (called with the site id, its `plan_for` dictionary and the hopper entry after a
## confirmed pick; the screen is closed by then) and a callable run after the screen closes (recaptures the mouse).
func setup(cfg: Dictionary, hud: PlayerHud, surveyed: Callable, confirm: Callable, closed: Callable) -> void:
	_cfg = cfg
	_hud = hud
	_surveyed = surveyed
	_confirm = confirm
	_closed = closed
	_tilt = float(cfg["globe_tilt_deg"])


## Opens the globe for the hopper machine entry `entry` (its tank pays the hop), facing the current site.
func open(entry: Dictionary) -> void:
	_entry = entry
	is_open = true
	_selected = -1
	_pressing = false
	_dragging = false
	_notice_left = 0.0
	_tilt = float(_cfg["globe_tilt_deg"])
	var here := Sites.find(_cfg["sites"], here_id)
	_lon0 = float(here.get("lon", 0.0))
	_hud.set_screen_open(true)
	_update_rect()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	queue_redraw()


## Closes the screen (if open) and recaptures the mouse.
func close() -> void:
	if not is_open:
		return
	is_open = false
	_entry = {}
	_hud.set_screen_open(false)
	_closed.call()
	queue_redraw()


## Selects the marker of site `site_id` and turns the globe to face it. False when there is no such site.
func pick(site_id: String) -> bool:
	var sites: Array = _cfg["sites"]
	for i in sites.size():
		if sites[i]["id"] == site_id:
			_select(i, true)
			return true
	return false


## The id of the selected site, or "" when none is.
func selected_id() -> String:
	return str(_cfg["sites"][_selected]["id"]) if _selected >= 0 else ""


## The hop from here to `site`: {site, distance (km), fuel, hours, check (`GlobeRules.can_fly` result)}.
func plan_for(site: Dictionary) -> Dictionary:
	var here := Sites.find(_cfg["sites"], here_id)
	var distance := Sites.distance_km(here, site, float(_cfg["mars_radius_km"])) if not here.is_empty() else 0.0
	var fuel := Sites.hop_fuel(distance, int(_cfg["base_fuel"]), float(_cfg["km_per_fuel"]))
	var check := GlobeRules.can_fly(Hopper.tank_of(_entry), fuel, site["id"] == here_id, _surveyed.call(site["id"]))
	return {"site": site, "distance": distance, "fuel": fuel,
		"hours": Sites.flight_hours(distance, float(_cfg["hours_per_1000_km"])), "check": check}


## Confirms the selected site: a refused pick shows its reason over CONFIRM and returns false; an allowed one closes
## the screen, hands the hop to the caller's `confirm` and returns true.
func confirm() -> bool:
	if _selected < 0:
		return false
	var site: Dictionary = _cfg["sites"][_selected]
	var plan := plan_for(site)
	if not plan["check"]["ok"]:
		_notice = _reason_text(plan["check"])
		_notice_left = PlayerHud.MESSAGE_SECONDS
		queue_redraw()
		return false
	var entry := _entry
	close()
	_confirm.call(str(site["id"]), plan, entry)
	return true


## Draws a Mars globe of `radius` px at `centre` on `canvas` (call only from its draw), its view centre at
## longitude `lon0` and latitude `tilt` in degrees: a shaded rust disc, the albedo patches, the north polar cap and
## a haze rim, from `cfg` (the `travel` tuning block).
static func draw_globe(canvas: CanvasItem, centre: Vector2, radius: float, lon0: float, tilt: float,
		cfg: Dictionary) -> void:
	var colors: Dictionary = cfg["globe_colors"]
	var base := Color(colors["base"])
	var limb := Color(colors["limb"])
	var lit := base.lightened(0.18)
	var light := Vector2(float(cfg["globe_light"][0]), float(cfg["globe_light"][1]))
	var steps := maxi(int(cfg["globe_shade_steps"]), 1)
	for i in steps:
		var f := float(i) / steps
		var r := radius * sqrt(1.0 - f)
		var offset := (light * radius * f).limit_length(radius - r)
		var color := limb.lerp(base, minf(f * 1.6, 1.0)).lerp(lit, clampf((f - 0.625) / 0.375, 0.0, 1.0))
		canvas.draw_circle(centre + offset, r, color)
	var patch := Color(colors["patch"])
	for spot: Array in cfg["globe_patches"]:
		_draw_spot(canvas, centre, radius, float(spot[0]), float(spot[1]), float(spot[2]), lon0, tilt, patch)
	_draw_spot(canvas, centre, radius, 90.0, 0.0, float(cfg["globe_cap_deg"]), lon0, tilt, Color(colors["cap"]))
	canvas.draw_arc(centre, radius, 0.0, TAU, 96, Color(colors["haze"]), 2.0, true)


## Screen position of the point at `lat`, `lon` on a globe drawn by `draw_globe`, `lift` times the radius from the
## centre; `z` of the result's view vector says whether it is in front (> 0).
static func globe_point(centre: Vector2, radius: float, lat: float, lon: float, lon0: float, tilt: float,
		lift: float = 1.0) -> Vector3:
	var v := GlobeRules.view_of(lat, lon, lon0, tilt) * lift
	return Vector3(centre.x + v.x * radius, centre.y - v.y * radius, v.z)


# A circle of `angle_deg` around `lat`, `lon` on the sphere, drawn as the ellipse it projects to (squashed along the
# radial direction by its depth) and faded out towards the limb.
static func _draw_spot(canvas: CanvasItem, centre: Vector2, radius: float, lat: float, lon: float, angle_deg: float,
		lon0: float, tilt: float, color: Color) -> void:
	var v := GlobeRules.view_of(lat, lon, lon0, tilt)
	if v.z <= 0.0:
		return
	var a := deg_to_rad(angle_deg)
	var dir := Vector2(v.x, -v.y)
	canvas.draw_set_transform(centre + dir * radius * cos(a), dir.angle() if dir.length() > 0.001 else 0.0,
		Vector2(maxf(v.z, 0.05), 1.0))
	canvas.draw_circle(Vector2.ZERO, radius * sin(a), Color(color, color.a * smoothstep(0.0, 0.3, v.z)))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _select(index: int, face: bool) -> void:
	_selected = index
	if face and index >= 0:
		_lon0 = float(_cfg["sites"][index]["lon"])
	queue_redraw()


# Left/Right: the previous or next site in the catalogue, skipping the current one.
func _step(direction: int) -> void:
	var sites: Array = _cfg["sites"]
	var at := _selected
	for i in sites.size():
		at = posmod(at + direction if at >= 0 else (0 if direction > 0 else sites.size() - 1), sites.size())
		if sites[at]["id"] != here_id:
			_select(at, true)
			return


func _reason_text(check: Dictionary) -> String:
	match check["reason"]:
		GlobeRules.REASON_CURRENT:
			return str(_cfg["here_text"])
		GlobeRules.REASON_UNSURVEYED:
			return str(_cfg["not_surveyed_text"])
		GlobeRules.REASON_SHORT:
			return str(_cfg["short_format"]) % int(check["short_by"])
	return ""


func _update_rect() -> void:
	var area := _hud.screen_area(float(_cfg["globe_panel_width"]))
	_rect = PlayerHud.place_screen(area, area.size)
	_hud.build_menu_rect = _rect
	var top := HEADER_HEIGHT + PlayerHud.VITALS_ROW + 6.0
	var content := Rect2(_rect.position + Vector2(PAD, top),
		(_rect.size - Vector2(2.0 * PAD, top + FOOTER_HEIGHT)).max(Vector2.ONE))
	var info_width := content.size.x * float(_cfg["globe_info_width"])
	_globe_rect = Rect2(content.position, Vector2(content.size.x - info_width - PAD, content.size.y))
	_info_rect = Rect2(Vector2(_globe_rect.end.x + PAD, content.position.y), Vector2(info_width, content.size.y))


func _radius() -> float:
	return minf(_globe_rect.size.x, _globe_rect.size.y) * 0.5 * GLOBE_FILL


func _confirm_rect() -> Rect2:
	return Rect2(_info_rect.position.x, _info_rect.end.y - BUTTON_HEIGHT, _info_rect.size.x, BUTTON_HEIGHT)


func _marker_at(at: Vector2) -> int:
	var sites: Array = _cfg["sites"]
	var best := -1
	var best_distance := float(_cfg["globe_pick_px"])
	for i in sites.size():
		var p := globe_point(_globe_rect.get_center(), _radius(), float(sites[i]["lat"]), float(sites[i]["lon"]),
			_lon0, _tilt)
		var d := Vector2(p.x, p.y).distance_to(at)
		if p.z > 0.0 and d <= best_distance:
			best = i
			best_distance = d
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed(&"release_mouse") or event.is_action_pressed(&"ui_cancel"):
		close()
	elif event.is_action_pressed(&"ui_left"):
		_step(-1)
	elif event.is_action_pressed(&"ui_right"):
		_step(1)
	elif event.is_action_pressed(&"ui_accept"):
		confirm()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _confirm_rect().has_point(event.position):
			confirm()
		elif event.pressed:
			_pressing = _globe_rect.has_point(event.position)
			_dragging = false
			_press_at = event.position
		elif _pressing:
			_pressing = false
			if not _dragging:
				_select(_marker_at(event.position), false)
			_dragging = false
	elif event is InputEventMouseMotion:
		_over_confirm = _confirm_rect().has_point(event.position)
		if _pressing:
			if not _dragging and event.position.distance_to(_press_at) >= float(_cfg["globe_drag_threshold"]):
				_dragging = true
			if _dragging:
				var step := float(_cfg["globe_drag_deg_px"])
				var tilt_max := float(_cfg["globe_tilt_max"])
				_lon0 = fposmod(_lon0 - event.relative.x * step, 360.0)
				_tilt = clampf(_tilt + event.relative.y * step, -tilt_max, tilt_max)
		else:
			var hit := _marker_at(event.position)
			if hit >= 0:
				_select(hit, false)
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_open:
		return
	_notice_left = maxf(_notice_left - delta, 0.0)
	if not _dragging and _selected < 0:
		_lon0 = fposmod(_lon0 + float(_cfg["globe_spin_deg_s"]) * delta, 360.0)
	_update_rect()
	queue_redraw()


func _draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	var inner := _rect.size.x - 2.0 * PAD
	var x := _rect.position.x + PAD
	var colors: Dictionary = _cfg["globe_colors"]
	draw_rect(_rect, PANEL)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 25.0), str(_cfg["globe_title"]), PlayerHud.INK,
		NAME_SIZE)
	_hud.draw_vitals(self, font, Rect2(x, _rect.position.y + HEADER_HEIGHT - 4.0, inner, PlayerHud.VITALS_ROW))
	draw_rect(_globe_rect, Color(colors["space"]))
	var centre := _globe_rect.get_center()
	var radius := _radius()
	draw_globe(self, centre, radius, _lon0, _tilt, _cfg)
	_draw_markers(font, centre, radius)
	draw_rect(_globe_rect, Color(PlayerHud.MARKER_COLOR, 0.4), false, 1.0)
	_draw_info(font)
	PlayerHud.draw_label(self, font, Vector2(x, _rect.end.y - 10.0),
		PlayerHud.fit_text(font, str(_cfg["globe_legend"]), inner, SMALL_SIZE), GREY, SMALL_SIZE)


func _draw_markers(font: Font, centre: Vector2, radius: float) -> void:
	var colors: Dictionary = _cfg["globe_colors"]
	var sites: Array = _cfg["sites"]
	for i in sites.size():
		var site: Dictionary = sites[i]
		var p := globe_point(centre, radius, float(site["lat"]), float(site["lon"]), _lon0, _tilt)
		if p.z <= 0.0:
			continue
		var at := Vector2(p.x, p.y)
		var color := Color(colors["current"]) if site["id"] == here_id else Color(colors["marker"])
		draw_circle(at, MARKER_RADIUS, color)
		if i == _selected:
			draw_arc(at, RING_RADIUS, 0.0, TAU, 32, Color(colors["selected"]), 2.0, true)
		elif site["id"] == here_id:
			draw_arc(at, RING_RADIUS, 0.0, TAU, 32, color, 1.5, true)
		PlayerHud.draw_label(self, font, at + Vector2(RING_RADIUS + 4.0, 5.0), str(site["label"]),
			PlayerHud.INK if i == _selected else GREY, SMALL_SIZE)


func _draw_info(font: Font) -> void:
	var colors: Dictionary = _cfg["globe_colors"]
	var x := _info_rect.position.x
	var w := _info_rect.size.x
	var y := _info_rect.position.y + 18.0
	var tank := Hopper.tank_of(_entry)
	PlayerHud.draw_label(self, font, Vector2(x, y),
		PlayerHud.fit_text(font, str(_cfg["tank_format"]) % [tank, Hopper.tank_max(_entry, _cfg)], w, SMALL_SIZE), GREY, SMALL_SIZE)
	y += LINE + 8.0
	var can_go := false
	if _selected < 0:
		PlayerHud.draw_label(self, font, Vector2(x, y), PlayerHud.fit_text(font, str(_cfg["pick_hint_text"]), w,
			SMALL_SIZE), GREY, SMALL_SIZE)
	else:
		var site: Dictionary = _cfg["sites"][_selected]
		var plan := plan_for(site)
		var check: Dictionary = plan["check"]
		can_go = check["ok"]
		PlayerHud.draw_label(self, font, Vector2(x, y), PlayerHud.fit_text(font, str(site["label"]), w, NAME_SIZE),
			PlayerHud.INK, NAME_SIZE)
		y += LINE + 4.0
		if check["reason"] == GlobeRules.REASON_CURRENT:
			PlayerHud.draw_label(self, font, Vector2(x, y), str(_cfg["here_text"]), Color(colors["current"]), SMALL_SIZE)
		else:
			var short: bool = int(check["short_by"]) > 0
			var rows := [[str(_cfg["distance_format"]) % roundi(plan["distance"]), PlayerHud.INK],
				[str(_cfg["fuel_format"]) % [plan["fuel"], tank], PlayerHud.REFUSE_RED if short else PlayerHud.INK],
				[str(_cfg["hours_format"]) % plan["hours"], PlayerHud.INK]]
			for row: Array in rows:
				PlayerHud.draw_label(self, font, Vector2(x, y), PlayerHud.fit_text(font, row[0], w, SMALL_SIZE + 1),
					row[1], SMALL_SIZE + 1)
				y += LINE
			if short:
				PlayerHud.draw_label(self, font, Vector2(x, y), PlayerHud.fit_text(font,
					str(_cfg["short_format"]) % int(check["short_by"]), w, SMALL_SIZE + 1), PlayerHud.REFUSE_RED,
					SMALL_SIZE + 1)
				y += LINE
			if check["reason"] == GlobeRules.REASON_UNSURVEYED:
				PlayerHud.draw_label(self, font, Vector2(x, y), PlayerHud.fit_text(font, str(_cfg["not_surveyed_text"]),
					w, SMALL_SIZE + 1), PlayerHud.MARKER_COLOR, SMALL_SIZE + 1)
	var button := _confirm_rect()
	draw_rect(button, BUTTON_FILL if can_go else DISABLED_FILL)
	draw_rect(button, PlayerHud.MARKER_COLOR if can_go and _over_confirm else (TransferScreen.RULE if can_go else
		DISABLED_EDGE), false, 2.0 if can_go and _over_confirm else 1.0)
	PlayerHud.draw_label(self, font, Vector2(button.position.x, button.end.y - 11.0), str(_cfg["confirm_text"]),
		PlayerHud.INK if can_go else GREY, SMALL_SIZE + 1, HORIZONTAL_ALIGNMENT_CENTER, button.size.x)
	if _notice_left > 0.0:
		draw_rect(button, PANEL)
		draw_rect(button, PlayerHud.REFUSE_RED, false, 2.0)
		PlayerHud.draw_label(self, font, Vector2(button.position.x, button.end.y - 11.0),
			PlayerHud.fit_text(font, _notice, button.size.x - 8.0, SMALL_SIZE), PlayerHud.REFUSE_RED, SMALL_SIZE,
			HORIZONTAL_ALIGNMENT_CENTER, button.size.x)
