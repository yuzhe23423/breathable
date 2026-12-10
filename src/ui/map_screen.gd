class_name MapScreen
extends Control
## The full-screen top-down map of the playable area, in the other screens' panel style. At setup it bakes the
## terrain once into an image (`map.resolution` pixels square over the play disc): a rust-to-dust ramp by height
## with hillshade so the crater rim reads. A fog image of the same grid hides unexplored ground; a circle of
## `map.reveal_radius` clears around the pod at start and around the player every `map.reveal_step` metres walked.
## Icons show the pod, the base floor outline, placed machines and stations in their build-tab colour, outpost
## shelters, power poles, deposits and nodes on explored ground, pins and the player's facing arrow.
## The map key opens it centred on the player (mouse freed, walking and mining stop; the game keeps running);
## the map key or Esc closes it. The wheel zooms about the cursor, dragging pans, the centre key recentres, a
## click on empty ground drops a pin (up to `map.max_pins`) and a click on a pin removes it. Each pin is also a
## world marker on the HUD. Display and input only; the map reads the world and owns nothing but the pins.
##
## Implements: design/game-brief.md (Features item 39); production/epics/breathable/story-040-map.md.

## Input action that opens and closes the map (added at runtime with `map.key` when the project lacks it).
const ACTION := &"map"
## Keys the `map` tuning block must hold.
const KEYS := ["key", "centre_key", "resolution", "panel_width", "reveal_radius", "reveal_step", "fog_feather",
	"zoom_min", "zoom_max", "zoom_step", "open_zoom", "drag_threshold", "max_pins", "pin_pick_px", "pin_label",
	"pin_color", "low_color", "high_color", "relief", "hillshade", "light_deg", "light_elevation_deg", "fog_color",
	"outside_color", "pod_color", "pod_label", "player_color", "floor_color", "station_color", "machine_color",
	"pole_color", "outpost_color", "tab_colors", "icon_px", "pole_px", "deposit_px", "arrow_px", "title",
	"legend", "pins_format", "full_text"]
const PAD := 14.0
const HEADER_HEIGHT := 34.0
const FOOTER_HEIGHT := 30.0
const NAME_SIZE := 20
const SMALL_SIZE := 15
const PANEL := Color(0.08, 0.05, 0.04, 0.88)
const GREY := Color("a89c90")
const OUTLINE := Color(0.0, 0.0, 0.0, 0.85)

## True while the map is showing.
var is_open: bool = false
## Recipe id of the outpost shelter (`shelter.recipe`), drawn as its own icon.
var outpost_id: String = ""
## Pins as ground positions (x, z), in the order they were dropped.
var pins: Array[Vector2] = []

var _cfg: Dictionary
var _hud: PlayerHud
var _player: Player
var _pod: DropPod
var _terrain: Terrain
var _closed: Callable
var _world_root: Node
var _radius: float = 1.0
var _size: int = 256
var _cell: float = 1.0
var _terrain_texture: ImageTexture
var _fog_image: Image
var _fog_texture: ImageTexture
var _fog_color: Color
var _last_reveal := Vector2.INF
var _rect: Rect2
var _map_rect: Rect2
var _centre := Vector2.ZERO
var _zoom: float = 1.0
var _pressing: bool = false
var _dragging: bool = false
var _press_at := Vector2.ZERO
var _centre_key: Key = KEY_NONE
var _tab_of: Dictionary = {}
var _pin_nodes: Array[Node3D] = []


## Takes the `map` tuning block, the HUD (layout band, vitals strip, pin markers), the player (position, facing,
## machines, base), the pod, the terrain, the play radius in metres (`world.boundary.radius`), the `recipes.tabs`
## list (each id's icon colour comes from its tab's entry in `map.tab_colors`), the node pins are added under, and a
## callable run after the map closes (recaptures the mouse). Bakes the terrain and reveals the pod's circle.
func setup(cfg: Dictionary, hud: PlayerHud, player: Player, pod: DropPod, terrain: Terrain, play_radius: float,
		tabs: Array, world_root: Node, closed: Callable) -> void:
	_cfg = cfg
	_hud = hud
	_player = player
	_pod = pod
	_terrain = terrain
	_radius = play_radius
	_world_root = world_root
	_closed = closed
	_size = int(cfg["resolution"])
	_cell = 2.0 * _radius / _size
	_fog_color = Color(cfg["fog_color"])
	_centre_key = OS.find_keycode_from_string(str(cfg["centre_key"]))
	for tab: Dictionary in tabs:
		for id: String in tab["ids"]:
			_tab_of[id] = tab["label"]
	if not InputMap.has_action(ACTION):
		InputMap.add_action(ACTION)
		var key := InputEventKey.new()
		key.physical_keycode = OS.find_keycode_from_string(str(cfg["key"]))
		InputMap.action_add_event(ACTION, key)
	hud.pin_color = Color(cfg["pin_color"])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bake_terrain()
	_fog_image = Image.create(_size, _size, false, Image.FORMAT_RGBA8)
	_fog_image.fill(_fog_color)
	_fog_texture = ImageTexture.create_from_image(_fog_image)
	reveal(Vector2(pod.global_position.x, pod.global_position.z), float(cfg["reveal_radius"]))


# Heights on the grid, then a colour ramp from `low_color` to `high_color` over the play disc's height span,
# darkened or lit by the slope against a light from `light_deg` (clockwise from north) at `light_elevation_deg`.
func _bake_terrain() -> void:
	var heights := PackedFloat32Array()
	heights.resize(_size * _size)
	var low := INF
	var high := -INF
	for j in _size:
		for i in _size:
			var p := _pixel_world(i, j)
			var h := _terrain.height_at(p.x, p.y)
			heights[j * _size + i] = h
			if p.length() <= _radius:
				low = minf(low, h)
				high = maxf(high, h)
	var span := maxf(high - low, 0.001)
	var az := deg_to_rad(float(_cfg["light_deg"]))
	var el := deg_to_rad(float(_cfg["light_elevation_deg"]))
	var light := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	var relief := float(_cfg["relief"])
	var shade_amount := float(_cfg["hillshade"])
	var low_color := Color(_cfg["low_color"])
	var high_color := Color(_cfg["high_color"])
	var outside := Color(_cfg["outside_color"])
	var image := Image.create(_size, _size, false, Image.FORMAT_RGBA8)
	for j in _size:
		for i in _size:
			var h := heights[j * _size + i]
			var dx := (heights[j * _size + mini(i + 1, _size - 1)] - heights[j * _size + maxi(i - 1, 0)]) / (2.0 * _cell)
			var dz := (heights[mini(j + 1, _size - 1) * _size + i] - heights[maxi(j - 1, 0) * _size + i]) / (2.0 * _cell)
			var normal := Vector3(-dx * relief, 1.0, -dz * relief).normalized()
			var lit := clampf(normal.dot(light) / sin(el), 0.0, 2.0)
			var c := low_color.lerp(high_color, clampf((h - low) / span, 0.0, 1.0))
			c = c * lerpf(1.0, lit, shade_amount)
			c.a = 1.0
			if _pixel_world(i, j).length() > _radius:
				c = c.lerp(outside, 0.6)
			image.set_pixel(i, j, c)
	_terrain_texture = ImageTexture.create_from_image(image)


func _pixel_world(i: int, j: int) -> Vector2:
	return Vector2(-_radius + (i + 0.5) * _cell, -_radius + (j + 0.5) * _cell)


func _world_pixel(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x + _radius) / _cell), floori((p.y + _radius) / _cell))


## Clears the fog in a circle of `radius` metres around ground position `at` (x, z), with a soft
## `map.fog_feather` edge; ground outside the play disc stays dark.
func reveal(at: Vector2, radius: float) -> void:
	var feather := maxf(float(_cfg["fog_feather"]), _cell)
	var lo := _world_pixel(at - Vector2.ONE * radius)
	var hi := _world_pixel(at + Vector2.ONE * radius)
	for j in range(maxi(lo.y, 0), mini(hi.y + 1, _size)):
		for i in range(maxi(lo.x, 0), mini(hi.x + 1, _size)):
			var p := _pixel_world(i, j)
			if p.length() > _radius:
				continue
			var alpha := clampf((p.distance_to(at) - radius + feather) / feather, 0.0, 1.0)
			var old := _fog_image.get_pixel(i, j)
			if alpha < old.a:
				_fog_image.set_pixel(i, j, Color(_fog_color, alpha))
	_fog_texture.update(_fog_image)


## Clears the fog over the whole play disc.
func reveal_all() -> void:
	reveal(Vector2.ZERO, _radius + float(_cfg["fog_feather"]))


## True when the ground at `p` (x, z) has been explored.
func is_revealed(p: Vector2) -> bool:
	var px := _world_pixel(p)
	if px.x < 0 or px.y < 0 or px.x >= _size or px.y >= _size:
		return false
	return _fog_image.get_pixelv(px).a < 0.5


## Drops a pin at ground position `at`; false when `map.max_pins` are already down.
func add_pin(at: Vector2) -> bool:
	if pins.size() >= int(_cfg["max_pins"]):
		return false
	pins.append(_terrain.clamp_to_play_area(at))
	_sync_pins()
	return true


## Removes pin `index`.
func remove_pin(index: int) -> void:
	pins.remove_at(index)
	_sync_pins()


# One world node per pin at its ground height, handed to the HUD as markers labelled "PIN n".
func _sync_pins() -> void:
	while _pin_nodes.size() < pins.size():
		var node := Node3D.new()
		_world_root.add_child(node)
		_pin_nodes.append(node)
	while _pin_nodes.size() > pins.size():
		_pin_nodes.pop_back().queue_free()
	_hud.pin_targets.clear()
	for k in pins.size():
		_pin_nodes[k].global_position = Vector3(pins[k].x, _terrain.height_at(pins[k].x, pins[k].y), pins[k].y)
		_hud.pin_targets.append([_pin_nodes[k], str(_cfg["pin_label"]) % (k + 1)])
	queue_redraw()


## Opens or closes the map; opening centres it on the player at `map.open_zoom` and releases the mouse.
func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	_hud.set_screen_open(open)
	_pressing = false
	_dragging = false
	if open:
		_update_rect()
		_zoom = clampf(float(_cfg["open_zoom"]), float(_cfg["zoom_min"]), float(_cfg["zoom_max"]))
		recentre()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_closed.call()
	queue_redraw()


## Centres the view on the player.
func recentre() -> void:
	set_view(_player_ground(), _zoom)


## Shows ground position `centre` at zoom `zoom` (clamped to `map.zoom_min`..`map.zoom_max` and the play area).
func set_view(centre: Vector2, zoom: float) -> void:
	_zoom = clampf(zoom, float(_cfg["zoom_min"]), float(_cfg["zoom_max"]))
	_centre = centre.clamp(-Vector2.ONE * _radius, Vector2.ONE * _radius)
	queue_redraw()


## Ground position (x, z) at the centre of the view.
func view_centre() -> Vector2:
	return _centre


## The view's zoom.
func view_zoom() -> float:
	return _zoom


func _player_ground() -> Vector2:
	return Vector2(_player.global_position.x, _player.global_position.z)


func _update_rect() -> void:
	var area := _hud.screen_area(float(_cfg["panel_width"]))
	_rect = PlayerHud.place_screen(area, area.size)
	_hud.build_menu_rect = _rect
	var top := HEADER_HEIGHT + PlayerHud.VITALS_ROW + 6.0
	_map_rect = Rect2(_rect.position + Vector2(PAD, top),
		(_rect.size - Vector2(2.0 * PAD, top + FOOTER_HEIGHT)).max(Vector2.ONE))


func _scale() -> float:
	return minf(_map_rect.size.x, _map_rect.size.y) / (2.0 * _radius) * _zoom


func _to_screen(p: Vector2) -> Vector2:
	return _map_rect.get_center() + (p - _centre) * _scale()


func _to_world(screen: Vector2) -> Vector2:
	return _centre + (screen - _map_rect.get_center()) / _scale()


func _pin_at(screen: Vector2) -> int:
	for k in pins.size():
		if _to_screen(pins[k]).distance_to(screen) <= float(_cfg["pin_pick_px"]):
			return k
	return -1


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION):
		if is_open or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			set_open(not is_open)
			get_viewport().set_input_as_handled()
		return
	if not is_open:
		return
	if event.is_action_pressed(&"release_mouse"):
		set_open(false)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == _centre_key:
		recentre()
	elif event is InputEventMouseButton:
		_mouse_button(event)
	elif event is InputEventMouseMotion and _pressing:
		if not _dragging and event.position.distance_to(_press_at) >= float(_cfg["drag_threshold"]):
			_dragging = true
		if _dragging:
			set_view(_centre - event.relative / _scale(), _zoom)
	else:
		return
	get_viewport().set_input_as_handled()


# Wheel zooms keeping the ground under the cursor still; a left press and release without dragging is a click.
func _mouse_button(event: InputEventMouseButton) -> void:
	if event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var step := float(_cfg["zoom_step"])
		var anchor := _to_world(event.position)
		var zoom := clampf(_zoom * (step if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / step),
			float(_cfg["zoom_min"]), float(_cfg["zoom_max"]))
		_zoom = zoom
		set_view(anchor - (event.position - _map_rect.get_center()) / _scale(), zoom)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressing = _map_rect.has_point(event.position)
			_dragging = false
			_press_at = event.position
		elif _pressing:
			_pressing = false
			if not _dragging:
				var hit := _pin_at(event.position)
				if hit >= 0:
					remove_pin(hit)
				else:
					add_pin(_to_world(event.position))


func _process(_delta: float) -> void:
	var at := _player_ground()
	if not _last_reveal.is_finite() or at.distance_to(_last_reveal) >= float(_cfg["reveal_step"]):
		_last_reveal = at
		reveal(at, float(_cfg["reveal_radius"]))
	if is_open:
		_update_rect()
		queue_redraw()


func _draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	var inner := _rect.size.x - 2.0 * PAD
	var x := _rect.position.x + PAD
	draw_rect(_rect, PANEL)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 25.0), str(_cfg["title"]), PlayerHud.INK, NAME_SIZE)
	var count := str(_cfg["pins_format"]) % [pins.size(), int(_cfg["max_pins"])]
	if pins.size() >= int(_cfg["max_pins"]):
		count += "  " + str(_cfg["full_text"])
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 24.0), count, GREY, SMALL_SIZE,
		HORIZONTAL_ALIGNMENT_RIGHT, inner)
	_hud.draw_vitals(self, font, Rect2(x, _rect.position.y + HEADER_HEIGHT - 4.0, inner, PlayerHud.VITALS_ROW))
	draw_rect(_map_rect, Color(_cfg["outside_color"]))
	_draw_ground()
	_draw_base()
	_draw_machines()
	_draw_deposits()
	_draw_pod(font)
	_draw_pins(font)
	_draw_player()
	draw_rect(_map_rect, Color(PlayerHud.MARKER_COLOR, 0.4), false, 1.0)
	PlayerHud.draw_label(self, font, Vector2(x, _rect.end.y - 10.0), str(_cfg["legend"]), GREY, SMALL_SIZE)


# The visible part of the baked terrain, then the fog over it, both cut from their images by the view.
func _draw_ground() -> void:
	var s := _scale()
	var seen := Rect2(_to_world(_map_rect.position), _map_rect.size / s)
	var visible := seen.intersection(Rect2(-Vector2.ONE * _radius, Vector2.ONE * 2.0 * _radius))
	if visible.size.x <= 0.0 or visible.size.y <= 0.0:
		return
	var dest := Rect2(_to_screen(visible.position), visible.size * s)
	var src := Rect2((visible.position + Vector2.ONE * _radius) / _cell, visible.size / _cell)
	draw_texture_rect_region(_terrain_texture, dest, src)
	draw_texture_rect_region(_fog_texture, dest, src)


func _shows(screen: Vector2) -> bool:
	return _map_rect.size.x > 4.0 and _map_rect.size.y > 4.0 and _map_rect.grow(-2.0).has_point(screen)


# Each foundation cell's edges that border no other foundation, so a floor reads as one outline; stations on it
# as small squares.
func _draw_base() -> void:
	var base := _player.base
	if base == null:
		return
	var cells: Dictionary = {}
	for entry: Dictionary in base.list:
		if entry["id"] == "foundation":
			cells[entry["cell"]] = true
	var g := base.grid
	var floor_color := Color(_cfg["floor_color"])
	for cell: Vector2i in cells:
		var corner := _to_screen(Vector2(cell) * g)
		var side := g * _scale()
		if not _map_rect.intersects(Rect2(corner, Vector2(side, side))):
			continue
		draw_rect(Rect2(corner, Vector2(side, side)).intersection(_map_rect), Color(floor_color, 0.25))
		var corners := [corner, corner + Vector2(side, 0.0), corner + Vector2(side, side), corner + Vector2(0.0, side)]
		var sides := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
		for k in 4:
			if not cells.has(cell + sides[k]) and _shows(corners[k]) and _shows(corners[(k + 1) % 4]):
				draw_line(corners[k], corners[(k + 1) % 4], floor_color, 2.0)
	for entry: Dictionary in base.list:
		if BasePieces.ROLES.get(entry["id"], "") == "station":
			_draw_square(Vector2(entry["x"], entry["z"]), float(_cfg["icon_px"]), Color(_cfg["station_color"]))


# Machines in their build tab's colour (at least `icon_px`, else their footprint), poles as dots, shelters as
# outlined triangles.
func _draw_machines() -> void:
	var colors: Dictionary = _cfg["tab_colors"]
	for entry: Dictionary in _player.machines.list:
		var id: String = entry["id"]
		var at := Vector2(entry["x"], entry["z"])
		var screen := _to_screen(at)
		if not _shows(screen):
			continue
		if id == "pole":
			draw_circle(screen, float(_cfg["pole_px"]), Color(_cfg["pole_color"]))
			draw_circle(screen, float(_cfg["pole_px"]), OUTLINE, false, 1.0)
		elif id == outpost_id:
			var r := float(_cfg["icon_px"])
			var tri := PackedVector2Array([screen + Vector2(0.0, -r), screen + Vector2(r, r * 0.8), screen + Vector2(-r, r * 0.8)])
			draw_colored_polygon(tri, Color(_cfg["outpost_color"]))
			draw_polyline(tri + PackedVector2Array([tri[0]]), OUTLINE, 1.5)
		else:
			var color := Color(colors.get(_tab_of.get(id, ""), _cfg["machine_color"]))
			_draw_square(at, maxf(float(_cfg["icon_px"]), _player.machines.size_of(id) * _scale()), color)


func _draw_square(at: Vector2, side: float, color: Color) -> void:
	var screen := _to_screen(at)
	if not _shows(screen):
		return
	var rect := Rect2(screen - Vector2(side, side) * 0.5, Vector2(side, side))
	draw_rect(rect, color)
	draw_rect(rect, OUTLINE, false, 1.0)


# Deposits and nodes standing on explored ground, as diamonds in their resource colour.
func _draw_deposits() -> void:
	for node in get_tree().get_nodes_in_group(&"deposits"):
		var deposit := node as Deposit
		if deposit == null or deposit.is_queued_for_deletion():
			continue
		var at := Vector2(deposit.global_position.x, deposit.global_position.z)
		var screen := _to_screen(at)
		if _shows(screen) and is_revealed(at):
			var r := float(_cfg["deposit_px"]) * (1.4 if deposit is ResourceNode else 1.0)
			PlayerHud.draw_diamond(self, screen, r, deposit.color)


func _draw_pod(font: Font) -> void:
	var at := Vector2(_pod.global_position.x, _pod.global_position.z)
	var screen := _to_screen(at)
	if not _shows(screen):
		return
	var r := maxf(_pod.get_radius() * _scale(), float(_cfg["icon_px"]))
	draw_circle(screen, r, Color(Color(_cfg["pod_color"]), 0.35))
	draw_circle(screen, r, Color(_cfg["pod_color"]), false, 2.0)
	PlayerHud.draw_label(self, font, screen + Vector2(r + 4.0, -r), str(_cfg["pod_label"]), Color(_cfg["pod_color"]),
		SMALL_SIZE - 2)


func _draw_pins(font: Font) -> void:
	var color := Color(_cfg["pin_color"])
	for k in pins.size():
		var screen := _to_screen(pins[k])
		if not _shows(screen):
			continue
		PlayerHud.draw_diamond(self, screen, PlayerHud.MARKER_SIZE, color)
		PlayerHud.draw_label(self, font, screen + Vector2(PlayerHud.MARKER_SIZE + 3.0, 5.0), "%d" % (k + 1), color,
			SMALL_SIZE)


# A dart pointing along the compass heading (clockwise from north, -z); north is up.
func _draw_player() -> void:
	var screen := _to_screen(_player_ground())
	if not _shows(screen):
		return
	var heading := deg_to_rad(_hud.heading_deg)
	var ahead := Vector2(sin(heading), -cos(heading))
	var side := Vector2(-ahead.y, ahead.x)
	var r := float(_cfg["arrow_px"])
	var dart := PackedVector2Array([screen + ahead * r, screen - ahead * r * 0.8 + side * r * 0.6,
		screen - ahead * r * 0.4, screen - ahead * r * 0.8 - side * r * 0.6])
	draw_colored_polygon(dart, Color(_cfg["player_color"]))
	draw_polyline(dart + PackedVector2Array([dart[0]]), OUTLINE, 2.0)
