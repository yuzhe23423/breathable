class_name MapScreen
extends Control
## The full-screen top-down map of the playable area, in the other screens' panel style: the ground, its rocks and what is
## built there as an orbiter would photograph them (`SitePhoto`). Where no photo is taken (without a window, or on the
## spherical Mars, whose sites are no flat ground) it shows the terrain baked into an image of `map.resolution` pixels
## square over the play disc: a rust-to-dust ramp by height with hillshade. A fog image of the same grid hides unexplored
## ground; a circle of `map.reveal_radius` clears around the pod at start and around the player every `map.reveal_step`
## metres walked.
## Icons show the pod, the base floor outline, placed machines and stations in their build-tab colour, outpost
## shelters, power poles, deposits and nodes on explored ground, pins and the player's facing arrow.
## The map key opens it centred on the player (mouse freed, walking and mining stop; the game keeps running);
## the map key or Esc closes it. The wheel zooms about the cursor, dragging pans, the centre key recentres, a
## click on empty ground drops a pin (up to `map.max_pins`) and a click on a pin removes it. Each pin is also a
## world marker on the HUD. On the spherical Mars (`use_planet`) the view key also shows the whole planet as a turning
## globe or a flat map (`PlanetMapView`). Display and input only; the map reads the world and owns nothing but the
## pins.
##
## Implements: design/game-brief.md (Features item 39); production/epics/breathable/story-040-map.md.

## Input action that opens and closes the map (added at runtime with `map.key` when the project lacks it).
const ACTION := &"map"
## Keys the `map` tuning block must hold.
const KEYS := ["key", "centre_key", "resolution", "panel_width", "reveal_radius", "reveal_step", "fog_feather",
	"zoom_min", "zoom_max", "zoom_step", "open_zoom", "drag_threshold", "max_pins", "pin_pick_px", "pin_label",
	"pin_color", "low_color", "high_color", "relief", "hillshade", "light_deg", "light_elevation_deg", "fog_color",
	"outside_color", "photo", "pod_color", "pod_label", "player_color", "floor_color", "station_color", "machine_color",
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
## A machine's square becomes a frame round its picture once it is this many times `map.icon_px` wide.
const OPEN_FROM := 1.6

## True while the map is showing.
var is_open: bool = false
## Recipe id of the outpost shelter (`shelter.recipe`), drawn as its own icon.
var outpost_id: String = ""
## Pins as ground positions (x, z), in the order they were dropped.
var pins: Array[Vector2] = []
## Takes the picture of the site; set it before `setup`, or leave it null for the baked relief.
var photo: SitePhoto

var _cfg: Dictionary
var _hud: PlayerHud
var _player: Player
var _pod: DropPod
## The site whose deposits the map shows; null shows every deposit in the tree.
var site: SiteWorld
var _terrain: Terrain
var _closed: Callable
var _world_root: Node
var _radius: float = 1.0
var _size: int = 256
var _cell: float = 1.0
var _terrain_texture: ImageTexture
# Relief textures by terrain, and the bakes still running on worker threads: terrain -> {holder, task}.
var _reliefs := {}
var _baking := {}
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
## On the spherical Mars: the whole planet's map and its views (`use_planet`); null on the flat sites.
var planet_map: PlanetMap
var planet_view: PlanetMapView
var _planet_cfg: Dictionary
var _view_key: Key = KEY_NONE
var _sun_lat_lon: Callable
var _pin_nodes: Array[Node3D] = []


## Takes the `map` tuning block, the HUD (layout band, vitals strip, pin markers), the player (position, facing,
## machines, base), the pod, the terrain, the play radius in metres (`world.boundary.radius`), the `recipes.tabs`
## list (each id's icon colour comes from its tab's entry in `map.tab_colors`), the node pins are added under, and a
## callable run after the map closes (recaptures the mouse). Without a `photo` it starts baking the terrain's relief. Reveals
## the pod's circle.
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
	if photo != null:
		add_child(photo)
	_show_relief()
	_fog_image = Image.create(_size, _size, false, Image.FORMAT_RGBA8)
	_fog_image.fill(_fog_color)
	_fog_texture = ImageTexture.create_from_image(_fog_image)
	reveal(SiteFrame.feet_of(pod), float(cfg["reveal_radius"]))


## Shows site ground `terrain` and its `pod` (null for none) after `SiteManager.site_changed`. Its relief comes from
## the bakes kept per terrain; one still baking on a worker thread (`prebake`) shows when it finishes, and a terrain
## never seen is baked then.
func set_site(pod: DropPod, terrain: Terrain) -> void:
	_pod = pod
	_terrain = terrain
	_show_relief()
	queue_redraw()


# Shows the ground's relief, at once when it is baked and else as soon as a worker thread has it. A photo needs none.
func _show_relief() -> void:
	if photo == null:
		prebake([_terrain])
		_terrain_texture = _relief_of(_terrain)


## `bake_relief` with its heights kept on disk between runs (`BakeCache`): reading them is what takes seconds.
static func kept_relief(terrain: Terrain, size: int, radius: float, cfg: Dictionary) -> Image:
	var made_for := terrain.bake_key([size, radius], ["res://src/ui/map_screen.gd"])
	var heights: Variant = BakeCache.fetch("map-" + terrain.id, made_for)
	if heights == null:
		heights = relief_heights(terrain, size, radius)
		BakeCache.store("map-" + terrain.id, made_for, heights)
	return shade_relief(heights, size, radius, cfg)


## The relief image of `terrain` over a play disc of `radius` metres, `size` pixels square (`shade_relief`). Pure: reads
## only its arguments (the terrain's heights), so it runs on a worker thread.
static func bake_relief(terrain: Terrain, size: int, radius: float, cfg: Dictionary) -> Image:
	return shade_relief(relief_heights(terrain, size, radius), size, radius, cfg)


## The heights of `terrain` at the middle of each pixel of its relief image, row by row.
static func relief_heights(terrain: Terrain, size: int, radius: float) -> PackedFloat32Array:
	var cell := 2.0 * radius / size
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for j in size:
		for i in size:
			var p := _pixel_at(i, j, radius, cell)
			heights[j * size + i] = terrain.height_at(p.x, p.y)
	return heights


## The relief image of `heights` (`relief_heights`) with the `map` tuning block `cfg`: a colour ramp from `low_color` to
## `high_color` over the play disc's height span, darkened or lit by the slope against a light from `light_deg`
## (clockwise from north) at `light_elevation_deg`.
static func shade_relief(heights: PackedFloat32Array, size: int, radius: float, cfg: Dictionary) -> Image:
	var cell := 2.0 * radius / size
	var low := INF
	var high := -INF
	for j in size:
		for i in size:
			if _pixel_at(i, j, radius, cell).length() <= radius:
				low = minf(low, heights[j * size + i])
				high = maxf(high, heights[j * size + i])
	var span := maxf(high - low, 0.001)
	var az := deg_to_rad(float(cfg["light_deg"]))
	var el := deg_to_rad(float(cfg["light_elevation_deg"]))
	var light := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	var relief := float(cfg["relief"])
	var shade_amount := float(cfg["hillshade"])
	var low_color := Color(cfg["low_color"])
	var high_color := Color(cfg["high_color"])
	var outside := Color(cfg["outside_color"])
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for j in size:
		for i in size:
			var h := heights[j * size + i]
			var dx := (heights[j * size + mini(i + 1, size - 1)] - heights[j * size + maxi(i - 1, 0)]) / (2.0 * cell)
			var dz := (heights[mini(j + 1, size - 1) * size + i] - heights[maxi(j - 1, 0) * size + i]) / (2.0 * cell)
			var normal := Vector3(-dx * relief, 1.0, -dz * relief).normalized()
			var lit := clampf(normal.dot(light) / sin(el), 0.0, 2.0)
			var c := low_color.lerp(high_color, clampf((h - low) / span, 0.0, 1.0))
			c = c * lerpf(1.0, lit, shade_amount)
			c.a = 1.0
			if _pixel_at(i, j, radius, cell).length() > radius:
				c = c.lerp(outside, 0.6)
			image.set_pixel(i, j, c)
	return image


static func _pixel_at(i: int, j: int, radius: float, cell: float) -> Vector2:
	return Vector2(-radius + (i + 0.5) * cell, -radius + (j + 0.5) * cell)


## Bakes the relief of each of `terrains` not baked yet on worker threads, so a later `set_site` to that ground shows
## its map at once (the spherical Mars changes site as the player walks).
func prebake(terrains: Array) -> void:
	for terrain: Terrain in terrains:
		if _reliefs.has(terrain) or _baking.has(terrain):
			continue
		var holder := {}
		var size := _size
		var radius := _radius
		var cfg := _cfg
		_baking[terrain] = {"holder": holder, "task": WorkerThreadPool.add_task(func() -> void:
			holder["image"] = MapScreen.kept_relief(terrain, size, radius, cfg))}


func _relief_of(terrain: Terrain) -> ImageTexture:
	return _reliefs.get(terrain) as ImageTexture


# Turns finished worker bakes into textures, showing one at once when it is the current site's.
func _collect_bakes() -> void:
	for terrain: Terrain in _baking.keys():
		var bake: Dictionary = _baking[terrain]
		if not WorkerThreadPool.is_task_completed(bake["task"]):
			continue
		WorkerThreadPool.wait_for_task_completion(bake["task"])
		_baking.erase(terrain)
		_reliefs[terrain] = ImageTexture.create_from_image(bake["holder"]["image"])
		if terrain == _terrain:
			_terrain_texture = _reliefs[terrain]
			queue_redraw()


func _exit_tree() -> void:
	for bake: Dictionary in _baking.values():
		WorkerThreadPool.wait_for_task_completion(bake["task"])
	_baking.clear()


func _pixel_world(i: int, j: int) -> Vector2:
	return _pixel_at(i, j, _radius, _cell)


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
			# The disc's edge fades over one pixel, or its steps would show.
			var past := (p.length() - _radius) / _cell + 1.0
			if past >= 1.0:
				continue
			var alpha := clampf(maxf((p.distance_to(at) - radius + feather) / feather, past), 0.0, 1.0)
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
## Adds the whole-planet views (story 060): `map` (baked by the caller), the `map.planet` block `cfg`, the globe sites
## `sites` (`travel.sites`) and `sun_lat_lon`, a callable giving the sub-solar point (degrees). The view key then
## cycles the site map, the globe and the flat map while the map is open.
func use_planet(map: PlanetMap, cfg: Dictionary, sites: Array, sun_lat_lon: Callable) -> void:
	planet_map = map
	_planet_cfg = cfg
	_sun_lat_lon = sun_lat_lon
	_view_key = OS.find_keycode_from_string(String(cfg["view_key"]))
	planet_view = PlanetMapView.new()
	add_child(planet_view)
	planet_view.setup(map, cfg, sites)


## Shows the site map (`PlanetMapView.View.SITE`), the globe or the flat map of the planet.
func show_planet_view(view: PlanetMapView.View) -> void:
	_update_rect()
	planet_view.show_view(view if is_open else PlanetMapView.View.SITE, _map_rect)
	queue_redraw()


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
	if photo != null:
		if open:
			photo.take_in(site if site != null else SiteWorld.of(_pod))
		else:
			photo.let_go()
	if planet_view != null:
		show_planet_view(planet_view.view)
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
	return _player.site_feet()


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
	elif event is InputEventKey and event.pressed and not event.echo and planet_view != null \
			and event.physical_keycode == _view_key:
		show_planet_view(((planet_view.view + 1) % PlanetMapView.View.size()) as PlanetMapView.View)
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


func _process(delta: float) -> void:
	if not _baking.is_empty():
		_collect_bakes()
	var at := _player_ground()
	if not _last_reveal.is_finite() or at.distance_to(_last_reveal) >= float(_cfg["reveal_step"]):
		_last_reveal = at
		reveal(at, float(_cfg["reveal_radius"]))
	if planet_map != null:
		var changed := planet_map.walk(_player.global_position)
		planet_view.refresh(_player.global_position, _sun_lat_lon.call(), delta, changed)
	if is_open:
		_update_rect()
		if photo != null:
			var window := get_viewport().get_final_transform().get_scale()
			photo.aim(_centre, _map_rect.size / _scale(), _map_rect.size * window)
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
	if planet_view != null and planet_view.view != PlanetMapView.View.SITE:
		draw_rect(_map_rect, Color(_cfg["outside_color"]))
		var titles: Dictionary = _planet_cfg["titles"]
		PlayerHud.draw_label(self, font, Vector2(x, _rect.end.y - 10.0),
			"%s  ·  %s" % [titles[PlanetMapView.View.keys()[planet_view.view].to_lower()], _planet_cfg["legend"]], GREY,
			SMALL_SIZE)
		return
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


# The visible part of the site's photo or baked relief, then the fog over it, each cut from its image by the view.
func _draw_ground() -> void:
	var s := _scale()
	var seen := Rect2(_to_world(_map_rect.position), _map_rect.size / s)
	var visible := seen.intersection(Rect2(-Vector2.ONE * _radius, Vector2.ONE * 2.0 * _radius))
	if visible.size.x <= 0.0 or visible.size.y <= 0.0:
		return
	var dest := Rect2(_to_screen(visible.position), visible.size * s)
	var src := Rect2((visible.position + Vector2.ONE * _radius) / _cell, visible.size / _cell)
	if photo != null:
		var share := Vector2(photo.size) / _map_rect.size
		draw_texture_rect_region(photo.get_texture(), dest, Rect2((dest.position - _map_rect.position) * share, dest.size * share))
	elif _terrain_texture != null:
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


# A square large enough to show what stands there in the photo is left open.
func _draw_square(at: Vector2, side: float, color: Color) -> void:
	var screen := _to_screen(at)
	if not _shows(screen):
		return
	var rect := Rect2(screen - Vector2(side, side) * 0.5, Vector2(side, side))
	if photo != null and side > float(_cfg["icon_px"]) * OPEN_FROM:
		draw_rect(rect, OUTLINE, false, 3.0)
		draw_rect(rect, color, false, 1.5)
		return
	draw_rect(rect, color)
	draw_rect(rect, OUTLINE, false, 1.0)


# Deposits and nodes standing on explored ground, as diamonds in their resource colour.
func _draw_deposits() -> void:
	for node in SiteWorld.group_in(site, self, &"deposits"):
		var deposit := node as Deposit
		if deposit == null or deposit.is_queued_for_deletion():
			continue
		var at := SiteFrame.feet_of(deposit)
		var screen := _to_screen(at)
		if _shows(screen) and is_revealed(at):
			var r := float(_cfg["deposit_px"]) * (1.4 if deposit is ResourceNode else 1.0)
			PlayerHud.draw_diamond(self, screen, r, deposit.color)


func _draw_pod(font: Font) -> void:
	if _pod == null:
		return
	var at := SiteFrame.feet_of(_pod)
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
