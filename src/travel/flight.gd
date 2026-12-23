class_name Flight
extends Control
## The hop's full-screen sequence, about `travel.flight_seconds` long: a launch burn (`travel.launch_seconds`: the
## camera shakes and an orange glow rises until it fills the screen), the coast (Mars seen from space, turning below, with
## the great-circle arc from origin to destination and a dot moving along it) and a landing burn
## (`travel.landing_seconds`: the glow falls away over the destination while the camera shakes). On the spherical
## Mars the coast is seen in 3D instead (`HopView`, given by `use_hop_view`): the real planet below a copy of the
## hopper, with the visor's overlays hidden until the landing burn. The site switch
## (`SiteManager.travel`) and the clock's advance by the flight hours happen as the landing burn starts, behind the
## full glow. The first hop to a site waits for its ground to be worked out (`SiteManager.prepare`): the coast slows down
## toward its end until it is there. Player input is locked throughout and nothing cancels a flight once it starts. Every hopper rig in the
## tree (the real hopper and the coast's copy) takes the hop's pose (`HopperRig.flight_pose`, timed by
## `travel.hopper_motion`): door, burn and dust, folding legs, shocks, lamp and beacon.
##
## Implements: design/gdd/mars-travel.md (rule 11), story 045.

## Share of the coast, before its end, over which it slows down while the ground is not ready.
const SLOWING := 0.5
## The coast's globe: its radius as a share of the screen's shorter side, and the point of the arc it faces, each at the
## coast's start and end.
const COAST_SIZE := Vector2(0.41, 0.47)
const COAST_FACES := Vector2(0.2, 0.8)
## Where the title's text stands, in pixels from the top: over the coast, and under the compass during the burns.
const TITLE_Y := 48.0
const BURN_TITLE_Y := PlayerHud.COMPASS_TOP + PlayerHud.COMPASS_HEIGHT + PlayerHud.COMPASS_POINTER + 28.0
## How far up its height a burn's light turns from white-hot to orange.
const HOT := 0.4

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
var _mars: MarsGlobe
var _hidden_overlays: Array[CanvasItem] = []
var _motion: Dictionary = {}


## Takes the `travel` and `planet` tuning blocks, the player (input lock, camera), the site manager and the sol clock.
func setup(cfg: Dictionary, planet: Dictionary, player: Player, sites: SiteManager, day_night: DayNight) -> void:
	_cfg = cfg
	_mars = MarsGlobe.new(planet, cfg)
	add_child(_mars)
	_player = player
	_sites = sites
	_day_night = day_night
	var motion: Variant = cfg.get("hopper_motion")
	if not motion is Dictionary or not (motion as Dictionary).has_all(HopperRig.MOTION_KEYS):
		push_error("tuning.json: travel.hopper_motion needs %s; the hopper keeps still in flight" % ", ".join(HopperRig.MOTION_KEYS))
		return
	_motion = motion


## Shows the coast through `view` (on the spherical Mars) instead of the globe.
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
	_sites.prepare(target_id)
	_player.set_input_locked(true)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_flying:
		return
	var total := float(_cfg["flight_seconds"])
	var launch := float(_cfg["launch_seconds"])
	var landing := float(_cfg["landing_seconds"])
	if _switched or _sites.is_prepared(_target):
		_t += delta
	else:
		_t += held_step(_t, delta, launch, total - landing - float(_cfg["flight_fade_seconds"]))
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
	_turn_globe(launch, total - landing)
	_pose_hoppers(HopperRig.flight_pose(_t, total, launch, landing, _motion) if not _motion.is_empty() else {})
	if _t >= total:
		is_flying = false
		_pose_hoppers(HopperRig.REST)
		_shake(0.0)
		_player.set_input_locked(false)
		_player.capture_mouse()
	queue_redraw()


## How far the flight's clock moves in `delta` seconds at `t` while the ground to land on is still being worked out. The
## coast began at `from`; over its last `SLOWING` it moves ever slower, so that it never gets to `until`, where the glow
## of the landing starts to cover it.
static func held_step(t: float, delta: float, from: float, until: float) -> float:
	var slowing := (until - from) * SLOWING
	return minf(delta, maxf(until - t, 0.0) * minf(delta / slowing, 0.5))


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
	var total := float(_cfg["flight_seconds"])
	var launch := float(_cfg["launch_seconds"])
	var landing := float(_cfg["landing_seconds"])
	var fade := float(_cfg["flight_fade_seconds"])
	var label := ""
	var label_y := BURN_TITLE_Y
	var cover := 0.0
	if _t < launch:
		var p := _t / launch
		_draw_burn(size.y * (0.25 + 0.75 * p), Vector3(0.35 + 0.65 * p, 0.25 + 0.5 * p, 0.0))
		cover = smoothstep(launch - fade, launch, _t)
		label = str(_cfg["launch_text"])
	elif _t < total - landing:
		if _hop_view == null or not _hop_view.active:
			_draw_coast(font, colors, _progress(launch, total - landing))
		cover = maxf(1.0 - smoothstep(launch, launch + fade, _t), smoothstep(total - landing - fade, total - landing, _t))
		label = str(_cfg["coast_format"]) % _to.get("label", "")
		label_y = TITLE_Y
	else:
		var p := clampf((_t - (total - landing)) / landing, 0.0, 1.0)
		_draw_burn(size.y * (1.0 - 0.75 * p), Vector3(1.0 - p, 0.75 - 0.75 * p, 0.0))
		cover = 1.0 - smoothstep(total - landing, total - landing + fade, _t)
		label = str(_cfg["landing_text"])
	if cover > 0.0:
		_draw_burn(size.y, Vector3(cover, cover, cover))
	PlayerHud.draw_label(self, font, Vector2(0.0, label_y), label, PlayerHud.INK, 22, HORIZONTAL_ALIGNMENT_CENTER, size.x)


# The engine's light from the bottom edge up to `height` px: white-hot below, orange above and dark at its top, as strong
# there as `strength` says (x at the bottom, y in between, z at the top).
func _draw_burn(height: float, strength: Vector3) -> void:
	if height < 1.0 or size.x < 1.0:
		return
	var colors: Dictionary = _cfg["globe_colors"]
	var glow := Color(colors["glow"])
	var rows: Array[Vector2] = [Vector2(size.y, strength.x), Vector2(size.y - height * HOT, strength.y), Vector2(size.y - height, strength.z)]
	var tones: Array[Color] = [Color(colors["flare"]), glow, glow.darkened(0.5)]
	for k in 2:
		var below := Color(tones[k], rows[k].y)
		var above := Color(tones[k + 1], rows[k + 1].y)
		draw_polygon(PackedVector2Array([Vector2(0.0, rows[k + 1].x), Vector2(size.x, rows[k + 1].x), Vector2(size.x, rows[k].x),
			Vector2(0.0, rows[k].x)]), PackedColorArray([above, above, below, below]))


# How much of the coast, which runs between `from` and `to` on the flight's clock, is over (0..1).
func _progress(from: float, to: float) -> float:
	return clampf((_t - from) / (to - from), 0.0, 1.0)


# How the coast's globe stands at `progress`: its centre, its radius, and the longitude and latitude it faces.
func _globe_at(progress: float) -> Dictionary:
	var eased := smoothstep(0.0, 1.0, progress)
	var faced := GlobeRules.arc_point(_from, _to, lerpf(COAST_FACES.x, COAST_FACES.y, eased))
	var tilt_max := float(_cfg["globe_tilt_max"])
	return {"centre": size * 0.5 + Vector2(0.0, 20.0), "radius": minf(size.x, size.y) * lerpf(COAST_SIZE.x, COAST_SIZE.y, progress),
		"lon": float(faced["lon"]), "tilt": clampf(float(faced["lat"]), -tilt_max, tilt_max)}


# Shows the globe over the whole screen during the coast (`from` to `to` on the flight's clock), unless it is seen in 3D.
func _turn_globe(from: float, to: float) -> void:
	if _hop_view != null or _t < from or _t >= to:
		_mars.hide()
		return
	var globe := _globe_at(_progress(from, to))
	_mars.show_in(Rect2(Vector2.ZERO, size), globe["centre"], globe["radius"], globe["lon"], globe["tilt"])


# The arc over the globe, bright where it is flown, and the hopper's dot at `progress`.
func _draw_coast(font: Font, colors: Dictionary, progress: float) -> void:
	var globe := _globe_at(progress)
	var centre: Vector2 = globe["centre"]
	var radius: float = globe["radius"]
	var lon0: float = globe["lon"]
	var tilt: float = globe["tilt"]
	var lift := float(_cfg["arc_lift"])
	var segments := 48
	var last := Vector3.INF
	for i in segments + 1:
		var f := float(i) / segments
		var q := GlobeRules.arc_point(_from, _to, f)
		var p := GlobeScreen.globe_point(centre, radius, q["lat"], q["lon"], lon0, tilt, 1.0 + lift * sin(PI * f))
		var shown := p.z > 0.0 or Vector2(p.x, p.y).distance_to(centre) > radius
		if shown and last.is_finite():
			draw_line(Vector2(last.x, last.y), Vector2(p.x, p.y), Color(colors["arc"], 1.0 if f <= progress else 0.35), 2.0, true)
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
