class_name FabricatorScreen
extends Control
## The fabricator screen: the part recipes as a row of picture tiles (render, name, cost icons and time, greyed
## when the backpack and storage in range cannot cover them), the queue under them as a row of tiles with a
## progress bar on the running job. Clicking a recipe
## or pressing the confirm key on the picked one queues a job and pays for it at once; right-click or the drop
## key removes the last queued job with a full refund. While open the mouse is released (moving and looking
## stop); Esc or the interact key closes it. Display and input only; `Fabricator` owns the queue.
##
## Implements: design/gdd/inventory-crafting.md (Core Rule 8, Edge Cases); design/game-brief.md (Features item 32).

const PAD := 14.0
const GAP := 14.0
const HEADER_HEIGHT := 36.0
const FOOTER_HEIGHT := 32.0
const QUEUE_HEADER := 36.0
const TILE_GAP := 8.0
## Recipe tile height beyond its width: name and cost line under the render.
const RECIPE_EXTRA := 32.0
## Room under a recipe render for the name and cost line.
const RECIPE_TEXT := 68.0
const WRAP_SHRINK := 0.85
const MAX_RECIPE_ROWS := 3
## Narrowest the panel gets, so the header and key hint keep their room.
const MIN_WIDTH := 520.0
const BAR_HEIGHT := 6.0
const COST_ICON := 20.0
## Smallest cost icon and count size a long cost shrinks to so it stays on one line in its tile.
const MIN_COST_ICON := 12.0
const MIN_COST_SIZE := 11
const NAME_SIZE := 20
const SMALL_SIZE := 15
const PANEL := Color(0.08, 0.05, 0.04, 0.88)
const GREY := Color("a89c90")
const RULE := Color(1.0, 0.6, 0.24, 0.5)
const SELECT_FILL := Color(1.0, 0.6, 0.24, 0.22)
const BAR_BACK := Color(1.0, 1.0, 1.0, 0.12)
const WAIT_COLOR := Color("ff8a5c")
const TILE_FILL := Color(1.0, 1.0, 1.0, 0.07)
const EMPTY_FILL := Color(1.0, 1.0, 1.0, 0.025)
const QUEUED_TINT := Color(1.0, 1.0, 1.0, 0.7)

## True while the screen is showing.
var is_open: bool = false
## Index of the picked recipe (keyboard and hover).
var picked: int = 0

var _fab: Fabricator
var _hud: PlayerHud
var _available: Dictionary
var _pay: Callable
var _closed: Callable
var _cfg: Dictionary
var _labels: Dictionary = {}
var _colors: Dictionary = {}
var _rect: Rect2
var _icons: ItemIcons
var _recipe_tile: float = 150.0
var _queue_tile: float = 96.0
var _base_recipe_tile: float = 150.0
var _base_queue_tile: float = 96.0
var _min_tile: float = 48.0
var _recipe_columns: int = 1
var _max_width: float = 0.75


## Takes the fabricator, the HUD (for its layout band and messages), the material table (labels and colours),
## the player's `available` counts (backpack plus storage in range, kept current by the player), a callable
## that pays a cost the same way building does, the station's `stations` tuning block (its title and lines) and a callable run
## after the screen closes (recaptures the mouse).
func setup(fab: Fabricator, hud: PlayerHud, types: Dictionary, available: Dictionary, pay: Callable,
		cfg: Dictionary, closed: Callable) -> void:
	_fab = fab
	_hud = hud
	_available = available
	_pay = pay
	_cfg = cfg
	_closed = closed
	for type: String in types:
		_labels[type] = types[type]["label"]
		_colors[type] = Color(types[type]["color"])


## Takes the shared renders and the `grids` tuning block (`fab_tile`, `queue_tile` and `min_tile` px,
## `panel_max_width` fraction of the visor).
func use_icons(icons: ItemIcons, grids: Dictionary) -> void:
	_icons = icons
	_base_recipe_tile = float(grids["fab_tile"])
	_base_queue_tile = float(grids["queue_tile"])
	_recipe_tile = _base_recipe_tile
	_queue_tile = _base_queue_tile
	_min_tile = float(grids["min_tile"])
	_max_width = float(grids["panel_max_width"])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Opens the screen and releases the mouse.
func open() -> void:
	is_open = true
	_hud.set_screen_open(true)
	_update_rect()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	queue_redraw()


## Closes the screen (if open) and recaptures the mouse.
func close() -> void:
	if not is_open:
		return
	is_open = false
	_hud.set_screen_open(false)
	_closed.call()
	queue_redraw()


## Queues one job of part `id` when there is room and its cost is available, paying for it at once; shows
## why not otherwise. Returns true when queued.
func queue_part(id: String) -> bool:
	if _hud.terraform_percent < float(_fab.unlocks.get(id, 0.0)):
		_hud.show_message(_fab.locked_format % roundi(float(_fab.unlocks[id])))
		return false
	if _fab.is_full():
		_hud.show_message(_cfg["queue_full_message"])
		return false
	var short := _short_of(id)
	if not short.is_empty():
		var parts: Array[String] = []
		for material: String in short:
			parts.append("%d %s" % [short[material], str(_labels[material]).to_upper()])
		_hud.show_message(str(_cfg["missing_format"]) % ", ".join(parts))
		return false
	var cost := _fab.cost_of(id)
	_pay.call(cost)
	return _fab.enqueue(id, cost)


## Removes the last queued job with a refund; shows why not when the refund has nowhere to go.
func remove_last() -> void:
	if _fab.jobs.is_empty():
		return
	if not _fab.remove_last():
		_hud.show_message(_cfg["no_room_message"])


func _short_of(id: String) -> Dictionary:
	var cost := _fab.cost_of(id)
	var short := {}
	for material: String in cost:
		var lacking: int = cost[material] - int(_available.get(material, 0))
		if lacking > 0:
			short[material] = lacking
	return short


func _recipe_rows() -> int:
	return ceili(float(_fab.ids.size()) / _recipe_columns)


func _recipes_height() -> float:
	return _recipe_rows() * (_recipe_tile + RECIPE_EXTRA + TILE_GAP) - TILE_GAP


func _panel_size() -> Vector2:
	var recipes := _recipe_columns * (_recipe_tile + TILE_GAP) - TILE_GAP
	var queue := _fab.queue_size * (_queue_tile + TILE_GAP) - TILE_GAP
	return Vector2(2.0 * PAD + maxf(recipes, queue), HEADER_HEIGHT + PlayerHud.VITALS_ROW + _recipes_height()
		+ QUEUE_HEADER + _queue_tile + 8.0 + FOOTER_HEIGHT)


# Both tile sizes shrink together from `fab_tile` / `queue_tile` until the panel fits the space under the compass.
# Long recipe lists wrap onto more rows rather than shrinking the tiles below `WRAP_SHRINK` of their size.
func _update_rect() -> void:
	var area := _hud.screen_area(_max_width)
	var best_columns := maxi(_fab.ids.size(), 1)
	var best_shrink := 0.0
	for rows in range(1, MAX_RECIPE_ROWS + 1):
		_recipe_columns = maxi(ceili(float(_fab.ids.size()) / rows), 1)
		var shrink := _fitting_shrink(area)
		if shrink > best_shrink + 0.001:
			best_shrink = shrink
			best_columns = _recipe_columns
		if shrink >= WRAP_SHRINK:
			break
	_recipe_columns = best_columns
	_fitting_shrink(area)
	var panel := _panel_size()
	panel.x = maxf(panel.x, minf(MIN_WIDTH, area.size.x))
	_rect = PlayerHud.place_screen(area, panel)
	_hud.build_menu_rect = _rect


# Sets both tile sizes for the current column count and returns the scale they ended at.
func _fitting_shrink(area: Rect2) -> float:
	var shrink := 1.0
	while true:
		_recipe_tile = floorf(_base_recipe_tile * shrink)
		_queue_tile = floorf(_base_queue_tile * shrink)
		var need := _panel_size()
		if (need.x <= area.size.x and need.y <= area.size.y) or minf(_recipe_tile, _queue_tile) <= _min_tile:
			return shrink
		shrink -= 0.02
	return shrink


func _recipe_cell(i: int) -> Rect2:
	var col := i % _recipe_columns
	var row := floori(float(i) / _recipe_columns)
	return Rect2(_rect.position.x + PAD + col * (_recipe_tile + TILE_GAP),
		_rect.position.y + HEADER_HEIGHT + PlayerHud.VITALS_ROW + row * (_recipe_tile + RECIPE_EXTRA + TILE_GAP),
		_recipe_tile,
		_recipe_tile + RECIPE_EXTRA)


func _queue_top() -> float:
	return _rect.position.y + HEADER_HEIGHT + PlayerHud.VITALS_ROW + _recipes_height() + QUEUE_HEADER


func _queue_cell(i: int) -> Rect2:
	return Rect2(_rect.position.x + PAD + i * (_queue_tile + TILE_GAP), _queue_top(), _queue_tile, _queue_tile)


func _recipe_at(pos: Vector2) -> int:
	for i in _fab.ids.size():
		if _recipe_cell(i).has_point(pos):
			return i
	return -1


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed(&"release_mouse") or event.is_action_pressed(&"interact"):
		close()
	elif event.is_action_pressed(&"confirm"):
		queue_part(_fab.ids[picked])
	elif event.is_action_pressed(&"drop_stack"):
		remove_last()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left") \
			or event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"move_forward"):
		picked = posmod(picked - 1, _fab.ids.size())
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right") \
			or event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"move_back"):
		picked = posmod(picked + 1, _fab.ids.size())
	elif event is InputEventMouseMotion:
		var at := _recipe_at(event.position)
		if at >= 0:
			picked = at
		return
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and _recipe_at(event.position) >= 0:
			queue_part(_fab.ids[_recipe_at(event.position)])
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			remove_last()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if is_open:
		_update_rect()
		queue_redraw()


func _draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	draw_rect(_rect, PANEL)
	var x := _rect.position.x + PAD
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 25.0), str(_cfg["label"]).to_upper(),
		PlayerHud.INK, NAME_SIZE)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 24.0), "E / Esc close", GREY, SMALL_SIZE,
		HORIZONTAL_ALIGNMENT_RIGHT, _rect.size.x - 2.0 * PAD)
	_hud.draw_vitals(self, font, Rect2(x, _rect.position.y + HEADER_HEIGHT - 6.0, _rect.size.x - 2.0 * PAD,
		PlayerHud.VITALS_ROW))
	for i in _fab.ids.size():
		_draw_recipe(font, i)
	var queue_y := _queue_top()
	draw_rect(Rect2(x, queue_y - QUEUE_HEADER + 6.0, _rect.size.x - 2.0 * PAD, 1.0), RULE)
	PlayerHud.draw_label(self, font, Vector2(x, queue_y - 9.0), "QUEUE  %d/%d" % [_fab.jobs.size(), _fab.queue_size],
		PlayerHud.INK, NAME_SIZE)
	for i in _fab.queue_size:
		_draw_job(font, i)
	PlayerHud.draw_label(self, font, Vector2(x, _rect.end.y - 10.0),
		PlayerHud.fit_text(font, "Click / Enter queue one    A/D pick    Right-click / Q remove last (refund)",
		_rect.size.x - 2.0 * PAD, SMALL_SIZE), GREY, SMALL_SIZE)


func _draw_recipe(font: Font, i: int) -> void:
	var cell := _recipe_cell(i)
	var id: String = _fab.ids[i]
	var short := _short_of(id)
	var ink := PlayerHud.INK if short.is_empty() else GREY
	draw_rect(cell, TILE_FILL)
	if picked == i:
		draw_rect(cell, SELECT_FILL)
		draw_rect(cell, PlayerHud.MARKER_COLOR, false, 2.0)
	var art := _recipe_tile - RECIPE_TEXT + RECIPE_EXTRA
	var picture := Rect2(cell.position.x + (cell.size.x - art) * 0.5, cell.position.y + 3.0, art, art)
	var tint := Color.WHITE if short.is_empty() else QUEUED_TINT
	if _icons != null:
		_icons.draw_icon(self, _fab.item_of(id), picture, tint)
		_icons.draw_tier(self, _fab.item_of(id), picture)
	var title: String = _labels[_fab.item_of(id)] if _fab.units_of(id) == 1 else "%s x%d" % [_labels[_fab.item_of(id)], _fab.units_of(id)]
	var name_y := picture.end.y + 16.0
	PlayerHud.draw_label(self, font, Vector2(cell.position.x + 4.0, name_y),
		PlayerHud.fit_text(font, title, cell.size.x - 8.0, SMALL_SIZE + 1), ink, SMALL_SIZE + 1, HORIZONTAL_ALIGNMENT_CENTER,
		cell.size.x - 8.0)
	if _icons != null:
		var icon := COST_ICON
		var cost_size := SMALL_SIZE
		while icon > MIN_COST_ICON and _icons.cost_lines(font, _fab.cost_of(id), cell.size.x - 8.0, icon, cost_size).size() > 1:
			icon -= 2.0
			cost_size = maxi(cost_size - 1, MIN_COST_SIZE)
		_icons.draw_cost(self, font, cell.get_center().x, name_y + 22.0, cell.size.x - 8.0, _fab.cost_of(id), short,
			icon, cost_size, ink, PlayerHud.REFUSE_RED, tint)
	var time := "%s s" % String.num(_fab.seconds_of(id), 1)
	var w := font.get_string_size(time, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE - 1).x
	draw_rect(Rect2(cell.end.x - w - 9.0, cell.position.y + 3.0, w + 6.0, 17.0), ItemIcons.BADGE)
	PlayerHud.draw_label(self, font, Vector2(cell.end.x - w - 6.0, cell.position.y + 16.0), time, ink, SMALL_SIZE - 1)


func _draw_job(font: Font, i: int) -> void:
	var cell := _queue_cell(i)
	if i >= _fab.jobs.size():
		draw_rect(cell, EMPTY_FILL)
		PlayerHud.draw_label(self, font, cell.position + Vector2(5.0, 16.0), "%d" % (i + 1), Color(GREY, 0.5), SMALL_SIZE)
		return
	var id: String = _fab.jobs[i]["id"]
	draw_rect(cell, TILE_FILL)
	if _icons != null:
		_icons.draw_icon(self, _fab.item_of(id), cell.grow(-8.0), Color.WHITE if i == 0 else QUEUED_TINT)
		_icons.draw_tier(self, _fab.item_of(id), cell.grow(-8.0))
	if i > 0:
		return
	draw_rect(cell, WAIT_COLOR if _fab.waiting else PlayerHud.MARKER_COLOR, false, 2.0)
	var status := str(_cfg["waiting_message"]) if _fab.waiting \
		else "%s s" % String.num(maxf(_fab.seconds_of(id) - _fab.elapsed, 0.0), 1)
	PlayerHud.draw_label(self, font, Vector2(cell.position.x, cell.position.y - 0.0 + 16.0),
		PlayerHud.fit_text(font, status, cell.size.x - 6.0, SMALL_SIZE - 1), WAIT_COLOR if _fab.waiting else PlayerHud.INK,
		SMALL_SIZE - 1, HORIZONTAL_ALIGNMENT_RIGHT, cell.size.x - 4.0)
	var bar := Rect2(cell.position.x + 4.0, cell.end.y - BAR_HEIGHT - 4.0, cell.size.x - 8.0, BAR_HEIGHT)
	draw_rect(bar, BAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _fab.progress(), bar.size.y)),
		WAIT_COLOR if _fab.waiting else PlayerHud.MARKER_COLOR)
