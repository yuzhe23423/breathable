class_name Flight
extends Control
## The hop's full-screen sequence, about `travel.flight_seconds` long: a launch burn (`travel.launch_seconds`: the
## camera shakes and an orange glow rises until it fills the screen), the coast (the globe from orbit-like height
## with the great-circle arc from origin to destination and a dot moving along it) and a landing burn
## (`travel.landing_seconds`: the glow falls away over the destination while the camera shakes). On the spherical
## Mars the coast is seen in 3D instead (`HopView`, given by `use_hop_view`): the real planet below a copy of the
## hopper, with the visor's overlays hidden until the landing burn. The site switch
## (`SiteManager.travel`) and the clock's advance by the flight hours happen as the landing burn starts, behind the
## full glow. Player input is locked throughout and nothing cancels a flight once it starts. Every hopper rig in the
## tree (the real hopper and the coast's copy) takes the hop's pose (`HopperRig.flight_pose`, timed by
## `travel.hopper_motion`): door, burn and dust, folding legs, shocks, lamp and beacon.
##
## Implements: design/gdd/mars-travel.md (rule 11), story 045.

## True from `start` until the landing burn ends.
var is_flying: bool = false

var _cfg: Dictionary = {}
var _player: Player
var _sites: SiteManager
var _day_night: DayNight
var _from: Dictionary = {}
var _to: Dictionary = {}
var _target: String = ""
var _hours: float = 0.0
var _t: float = 0.0
var _switched: bool = false
var _hop_view: HopView
var _hidden_overlays: Array[CanvasItem] = []
var _motion: Dictionary = {}


## Takes the `travel` tuning block, the player (input lock, camera), the site manager and the sol clock.
func setup(cfg: Dictionary, player: Player, sites: SiteManager, day_night: DayNight) -> void:
	_cfg = cfg
	_player = player
	_sites = sites
	_day_night = day_night
	var motion: Variant = cfg.get("hopper_motion")
	if not motion is Dictionary or not (motion as Dictionary).has_all(HopperRig.MOTION_KEYS):
		push_error("tuning.json: travel.hopper_motion needs %s; the hopper keeps still in flight" % ", ".join(HopperRig.MOTION_KEYS))
		return
	_motion = motion


## Shows the coast through `view` (on the spherical Mars) instead of the drawn globe.
func use_hop_view(view: HopView) -> void:
	_hop_view = view


## Flies from globe site `from` to globe site `to` ({id, label, lat, lon}), landing on the site `target_id` (the
## id `SiteManager` knows it by) and moving the clock on by `hours`. Ignored while a flight is under way.
func start(from: Dictionary, to: Dictionary, target_id: String, hours: float) -> void:
	if is_flying:
		return
	_from = from
	_to = to
	_target = target_id
	_hours = hours
	_t = 0.0
	_switched = false
	is_flying = true
	_player.set_input_locked(true)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_flying:
		return
	_t += delta
	var total := float(_cfg["flight_seconds"])
	var launch := float(_cfg["launch_seconds"])
	var landing := float(_cfg["landing_seconds"])
	if not _switched and _t >= total - landing:
		_switched = true
		_sites.travel(_target)
		_day_night.advance_hours(_hours, float(_cfg["sol_hours"]))
	var amp := 0.0
	if _t < launch:
		amp = smoothstep(0.0, launch, _t)
	elif _t >= total - landing:
		amp = 1.0 - smoothstep(total - landing, total, _t)
	_shake(amp * float(_cfg["flight_shake"]))
	_update_hop_view(launch, total - landing)
	_pose_hoppers(HopperRig.flight_pose(_t, total, launch, landing, _motion) if not _motion.is_empty() else {})
	if _t >= total:
		is_flying = false
		_pose_hoppers(HopperRig.REST)
		_shake(0.0)
		_player.set_input_locked(false)
		_player.capture_mouse()
	queue_redraw()


# Runs the 3D coast between the end of the launch burn (`from`) and the start of the landing burn (`to`), both behind
# the full glow.
func _update_hop_view(from: float, to: float) -> void:
	if _hop_view == null:
		return
	var coasting := _t >= from and _t < to
	if coasting and not _hop_view.active:
		_hop_view.begin(PlanetFrame.dir(float(_from["lat"]), float(_from["lon"])),
			PlanetFrame.dir(float(_to["lat"]), float(_to["lon"])))
		_show_overlays(false)
	if not _hop_view.active:
		return
	if coasting:
		_hop_view.show_at((_t - from) / (to - from))
	else:
		_hop_view.end()
		_show_overlays(true)


# Puts every hopper rig in the tree in `pose` (none when there is no motion block).
func _pose_hoppers(pose: Dictionary) -> void:
	if _motion.is_empty():
		return
	for rig: Node in get_tree().get_nodes_in_group(HopperRig.GROUP):
		(rig as HopperRig).apply(pose)


# Hides (or shows again) the visor's other overlays on this layer: the coast is seen from outside the helmet.
func _show_overlays(show: bool) -> void:
	if show:
		for item in _hidden_overlays:
			if is_instance_valid(item):
				item.visible = true
		_hidden_overlays.clear()
		return
	for child in get_parent().get_children():
		if child != self and child is CanvasItem and (child as CanvasItem).visible:
			(child as CanvasItem).visible = false
			_hidden_overlays.append(child)


func _shake(amount: float) -> void:
	var camera := _player.get_camera()
	var phase := _t * float(_cfg["flight_shake_hz"]) * TAU
	camera.h_offset = amount * sin(phase)
	camera.v_offset = amount * sin(phase * 1.37 + 1.1)


func _draw() -> void:
	if not is_flying:
		return
	var font := ThemeDB.fallback_font
	var colors: Dictionary = _cfg["globe_colors"]
	var glow := Color(colors["glow"])
	var total := float(_cfg["flight_seconds"])
	var launch := float(_cfg["launch_seconds"])
	var landing := float(_cfg["landing_seconds"])
	var fade := float(_cfg["flight_fade_seconds"])
	var screen := Rect2(Vector2.ZERO, size)
	var label := ""
	var cover := 0.0
	if _t < launch:
		var p := _t / launch
		_draw_glow(glow, size.y * (0.25 + 0.75 * p), 0.35 + 0.65 * p)
		cover = smoothstep(launch - fade, launch, _t)
		label = str(_cfg["launch_text"])
	elif _t < total - landing:
		if _hop_view == null or not _hop_view.active:
			_draw_coast(font, colors, clampf((_t - launch) / (total - launch - landing), 0.0, 1.0))
		cover = maxf(1.0 - smoothstep(launch, launch + fade, _t), smoothstep(total - landing - fade, total - landing, _t))
		label = str(_cfg["coast_format"]) % _to.get("label", "")
	else:
		var p := clampf((_t - (total - landing)) / landing, 0.0, 1.0)
		_draw_glow(glow, size.y * (1.0 - 0.75 * p), 1.0 - p)
		cover = 1.0 - smoothstep(total - landing, total - landing + fade, _t)
		label = str(_cfg["landing_text"])
	if cover > 0.0:
		draw_rect(screen, Color(glow, cover))
	PlayerHud.draw_label(self, font, Vector2(0.0, 48.0), label, PlayerHud.INK, 22, HORIZONTAL_ALIGNMENT_CENTER, size.x)


# An orange glow from the bottom edge up to `height` px, `alpha` strong at the bottom and clear at its top.
func _draw_glow(glow: Color, height: float, alpha: float) -> void:
	if height < 1.0 or size.x < 1.0:
		return
	var top := size.y - height
	draw_polygon(PackedVector2Array([Vector2(0.0, top), Vector2(size.x, top), Vector2(size.x, size.y),
		Vector2(0.0, size.y)]), PackedColorArray([Color(glow, 0.0), Color(glow, 0.0), Color(glow, alpha),
		Color(glow, alpha)]))


# Space, the globe facing the arc's midpoint, the arc lifted off the surface and the hopper's dot at `progress`.
func _draw_coast(font: Font, colors: Dictionary, progress: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(colors["space"]))
	var centre := size * 0.5 + Vector2(0.0, 20.0)
	var radius := minf(size.x, size.y) * 0.36
	var mid := GlobeRules.arc_point(_from, _to, 0.5)
	var tilt_max := float(_cfg["globe_tilt_max"])
	var lon0 := float(mid["lon"])
	var tilt := clampf(float(mid["lat"]), -tilt_max, tilt_max)
	GlobeScreen.draw_globe(self, centre, radius, lon0, tilt, _cfg)
	var lift := float(_cfg["arc_lift"])
	var segments := 48
	var arc := Color(colors["arc"])
	var last := Vector3.INF
	for i in segments + 1:
		var f := float(i) / segments
		var q := GlobeRules.arc_point(_from, _to, f)
		var p := GlobeScreen.globe_point(centre, radius, q["lat"], q["lon"], lon0, tilt, 1.0 + lift * sin(PI * f))
		var shown := p.z > 0.0 or Vector2(p.x, p.y).distance_to(centre) > radius
		if shown and last.is_finite():
			draw_line(Vector2(last.x, last.y), Vector2(p.x, p.y), arc, 2.0, true)
		last = p if shown else Vector3.INF
	for end: Array in [[_from, Color(colors["current"])], [_to, Color(colors["marker"])]]:
		var site: Dictionary = end[0]
		var p := GlobeScreen.globe_point(centre, radius, float(site["lat"]), float(site["lon"]), lon0, tilt)
		if p.z > 0.0:
			draw_circle(Vector2(p.x, p.y), GlobeScreen.MARKER_RADIUS, end[1])
			PlayerHud.draw_label(self, font, Vector2(p.x, p.y) + Vector2(GlobeScreen.RING_RADIUS + 4.0, 5.0),
				str(site["label"]), PlayerHud.INK, GlobeScreen.SMALL_SIZE)
	var q := GlobeRules.arc_point(_from, _to, progress)
	var dot := GlobeScreen.globe_point(centre, radius, q["lat"], q["lon"], lon0, tilt, 1.0 + lift * sin(PI * progress))
	draw_circle(Vector2(dot.x, dot.y), GlobeScreen.MARKER_RADIUS + 2.0, Color(colors["glow"]))
	draw_arc(Vector2(dot.x, dot.y), GlobeScreen.RING_RADIUS + 2.0, 0.0, TAU, 32, Color(colors["selected"]), 2.0, true)
