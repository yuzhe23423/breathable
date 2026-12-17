class_name TransferScreen
extends Control
## The storage transfer screen: the backpack on the left, the open crate or locker on the right, each as a grid
## of picture tiles (render, count badge, fill bar) with as many rows as fit above the needs panel; the hovered
## slot's name shows under the grids. Clicking a slot moves that whole stack to the other side, as much as fits; Shift-click moves
## every stack of that material; the confirm key moves everything that fits from the backpack into storage.
## While open the mouse is released (moving and looking stop); Esc or the interact key closes it. Display and
## input only; `Storage` owns the units and the moves.
##
## Implements: design/gdd/inventory-crafting.md (Core Rule 6, Edge Cases); design/game-brief.md (Features item 32).

const PAD := 14.0
const GAP := 18.0
const HEADER_HEIGHT := 36.0
const NAME_HEIGHT := 30.0
const FOOTER_HEIGHT := 32.0
const TILE_GAP := 8.0
const BAR_HEIGHT := 4.0
const BADGE_SIZE := 15
const NAME_SIZE := 20
const SMALL_SIZE := 15
const PANEL := Color(0.08, 0.05, 0.04, 0.88)
const GREY := Color("a89c90")
const RULE := Color(1.0, 0.6, 0.24, 0.5)
const SELECT_FILL := Color(1.0, 0.6, 0.24, 0.22)
const TILE_FILL := Color(1.0, 1.0, 1.0, 0.07)
const EMPTY_FILL := Color(1.0, 1.0, 1.0, 0.025)
const BAR_BACK := Color(0.0, 0.0, 0.0, 0.5)
const CLOSE_TEXT := "E / Esc close"
const FOOTER_TEXT := "Click move stack    Shift-click move all of it    Enter all into storage"

## True while the screen is showing.
var is_open: bool = false
## The storage unit shown on the right (see `Storage.units`); empty while closed.
var unit: Dictionary = {}

var _backpack: Backpack
var _hud: PlayerHud
var _labels: Dictionary = {}
var _colors: Dictionary = {}
var _closed: Callable
var _pack_full: String
var _store_full: String
var _rect: Rect2
var _hover := Vector2i(-1, -1)
var _icons: ItemIcons
var _tile: float = 84.0
var _base_tile: float = 84.0
var _min_tile: float = 48.0
var _max_width: float = 0.75
var _columns: Array[int] = [2, 4]


## Takes the backpack, the HUD (for its layout band and messages), the material table (labels and colours),
## the lines shown when the backpack or the storage has no room, and a callable run after the screen closes
## (recaptures the mouse).
func setup(backpack: Backpack, hud: PlayerHud, types: Dictionary, pack_full: String, store_full: String,
		closed: Callable) -> void:
	_backpack = backpack
	_hud = hud
	_pack_full = pack_full
	_store_full = store_full
	_closed = closed
	for type: String in types:
		_labels[type] = types[type]["label"]
		_colors[type] = Color(types[type]["color"])


## Takes the shared renders and the `grids` tuning block (`transfer_tile` px, `min_tile` px, `panel_max_width`
## fraction of the visor).
func use_icons(icons: ItemIcons, grids: Dictionary) -> void:
	_icons = icons
	_base_tile = float(grids["transfer_tile"])
	_tile = _base_tile
	_min_tile = minf(float(grids["min_tile"]), _base_tile)
	_max_width = float(grids["panel_max_width"])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Opens the screen on storage unit `target` and releases the mouse.
func open(target: Dictionary) -> void:
	unit = target
	is_open = true
	_hover = Vector2i(-1, -1)
	_hud.set_screen_open(true)
	_update_rect()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	queue_redraw()


## Closes the screen (if open) and recaptures the mouse.
func close() -> void:
	if not is_open:
		return
	is_open = false
	unit = {}
	_hud.set_screen_open(false)
	_closed.call()
	queue_redraw()


func _box() -> Backpack:
	return unit["box"]


func _header() -> float:
	return HEADER_HEIGHT + PlayerHud.VITALS_ROW


# As many rows as fit under the compass; the columns follow, and the tiles shrink from `transfer_tile` toward
# `min_tile` while the two grids are wider than the space.
func _update_rect() -> void:
	var area := _hud.screen_area(_max_width)
	var fixed := _header() + NAME_HEIGHT + FOOTER_HEIGHT
	var top := _store_top()
	_tile = _base_tile
	var panel := Vector2.ZERO
	while true:
		var pitch := _tile + TILE_GAP
		var rows := maxi(floori((area.size.y - fixed + TILE_GAP) / pitch), 1)
		var store_rows := maxi(floori((area.size.y - fixed - top + TILE_GAP) / pitch), 1)
		_columns = [ceili(float(_backpack.slot_count()) / rows), ceili(float(_box().slot_count()) / store_rows)]
		var used := maxf(ceili(float(_backpack.slot_count()) / _columns[0]) * pitch,
			top + ceili(float(_box().slot_count()) / _columns[1]) * pitch)
		panel = Vector2(2.0 * PAD + (_columns[0] + _columns[1]) * pitch - 2.0 * TILE_GAP + GAP, fixed + used)
		if _tile <= _min_tile or (panel.x <= area.size.x and panel.y <= area.size.y):
			break
		_tile = maxf(_tile - 2.0, _min_tile)
	# A small store (the pod's 8-slot locker) leaves the grids narrower than the header and footer text.
	var font := ThemeDB.fallback_font
	var store_header := "%s  %d/%d" % [str(unit["label"]).to_upper(), _box().slot_count(), _box().slot_count()]
	var header_end := PAD + _columns[0] * (_tile + TILE_GAP) - TILE_GAP + GAP \
		+ font.get_string_size(store_header, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x + GAP \
		+ font.get_string_size(CLOSE_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x + PAD
	var footer_end := 2.0 * PAD + font.get_string_size(_footer(), HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x
	panel.x = minf(maxf(panel.x, maxf(header_end, footer_end)), area.size.x)
	_rect = PlayerHud.place_screen(area, panel)
	_hud.build_menu_rect = _rect


## Pixels kept free above the storage grid, under the header; a subclass draws there.
func _store_top() -> float:
	return 0.0


## The help line along the bottom.
func _footer() -> String:
	return FOOTER_TEXT


func _store_x() -> float:
	return _rect.position.x + PAD + _columns[0] * (_tile + TILE_GAP) - TILE_GAP + GAP


## Cell of backpack slot `i` (side 0) or storage slot `i` (side 1).
func _cell(side: int, i: int) -> Rect2:
	var pitch := _tile + TILE_GAP
	var x := _rect.position.x + PAD if side == 0 else _store_x()
	var col := i % _columns[side]
	var top := _rect.position.y + _header() + (_store_top() if side == 1 else 0.0)
	return Rect2(x + col * pitch, top + floori(float(i) / _columns[side]) * pitch, _tile, _tile)


## (side, slot) under `pos`, or (-1, -1).
func _slot_at(pos: Vector2) -> Vector2i:
	for i in _backpack.slot_count():
		if _cell(0, i).has_point(pos):
			return Vector2i(0, i)
	for i in _box().slot_count():
		if _cell(1, i).has_point(pos):
			return Vector2i(1, i)
	return Vector2i(-1, -1)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed(&"release_mouse") or event.is_action_pressed(&"interact"):
		close()
	elif event.is_action_pressed(&"confirm"):
		if _backpack_used() > 0 and Storage.move_all(_backpack, _box()) == 0:
			_hud.show_message(_store_full)
	elif event is InputEventMouseMotion:
		_hover = _slot_at(event.position)
		return
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_click(_slot_at(event.position), event.shift_pressed)
	else:
		return
	get_viewport().set_input_as_handled()


func _click(at: Vector2i, every: bool) -> void:
	if at.x < 0:
		return
	var from := _backpack if at.x == 0 else _box()
	var to := _box() if at.x == 0 else _backpack
	var type: String = from.slots[at.y]["type"]
	if type == "":
		return
	var moved := Storage.move_type(from, type, to) if every else Storage.move_slot(from, at.y, to)
	if moved == 0:
		_hud.show_message(_store_full if at.x == 0 else _pack_full)


func _backpack_used() -> int:
	var used := 0
	for slot: Dictionary in _backpack.slots:
		if slot["type"] != "":
			used += 1
	return used


func _process(_delta: float) -> void:
	if is_open:
		_update_rect()
		queue_redraw()


func _draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	var box := _box()
	draw_rect(_rect, PANEL)
	var store_x := _store_x()
	draw_rect(Rect2(store_x - GAP * 0.5 - 1.0, _rect.position.y + _header() - 2.0, 2.0,
		_rect.size.y - FOOTER_HEIGHT - NAME_HEIGHT - _header() + 2.0), RULE)
	var used := 0
	for slot: Dictionary in box.slots:
		if slot["type"] != "":
			used += 1
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 25.0),
		PlayerHud.fit_text(font, "BACKPACK  %d/%d" % [_backpack_used(), _backpack.slot_count()], store_x - _rect.position.x - PAD - GAP,
		NAME_SIZE), PlayerHud.INK, NAME_SIZE)
	PlayerHud.draw_label(self, font, Vector2(store_x, _rect.position.y + 25.0),
		"%s  %d/%d" % [str(unit["label"]).to_upper(), used, box.slot_count()], PlayerHud.INK, NAME_SIZE)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 24.0), CLOSE_TEXT, GREY, SMALL_SIZE,
		HORIZONTAL_ALIGNMENT_RIGHT, _rect.size.x - 2.0 * PAD)
	_hud.draw_vitals(self, font, Rect2(_rect.position.x + PAD, _rect.position.y + HEADER_HEIGHT - 6.0,
		_rect.size.x - 2.0 * PAD, PlayerHud.VITALS_ROW))
	for i in _backpack.slot_count():
		_draw_slot(font, 0, i, _backpack)
	for i in box.slot_count():
		_draw_slot(font, 1, i, box)
	var name_y := _rect.end.y - FOOTER_HEIGHT - 6.0
	if _hover.x >= 0:
		var hovered: Backpack = _backpack if _hover.x == 0 else box
		var slot: Dictionary = hovered.slots[_hover.y]
		var type: String = slot["type"]
		var text := "Slot %d — empty" % (_hover.y + 1) if type == "" \
			else "%s  %d / %d" % [_labels[type], slot["count"], hovered.limit_of(type)]
		PlayerHud.draw_label(self, font, Vector2(_cell(_hover.x, 0).position.x, name_y), text,
			GREY if type == "" else PlayerHud.INK, NAME_SIZE)
	PlayerHud.draw_label(self, font, Vector2(_rect.position.x + PAD, _rect.end.y - 10.0),
		PlayerHud.fit_text(font, _footer(),
		_rect.size.x - 2.0 * PAD, SMALL_SIZE), GREY, SMALL_SIZE)


func _draw_slot(font: Font, side: int, i: int, box: Backpack) -> void:
	var cell := _cell(side, i)
	var slot: Dictionary = box.slots[i]
	var type: String = slot["type"]
	draw_rect(cell, EMPTY_FILL if type == "" else TILE_FILL)
	if _hover == Vector2i(side, i):
		draw_rect(cell, SELECT_FILL)
		draw_rect(cell, PlayerHud.MARKER_COLOR, false, 2.0)
	if type == "":
		PlayerHud.draw_label(self, font, cell.position + Vector2(4.0, 15.0), "%d" % (i + 1), Color(GREY, 0.5), SMALL_SIZE - 2)
		return
	if _icons != null:
		_icons.draw_icon(self, type, cell.grow(-4.0))
		_icons.draw_tier(self, type, cell.grow(-4.0))
	var limit := maxi(box.limit_of(type), 1)
	var bar := Rect2(cell.position.x + 3.0, cell.end.y - BAR_HEIGHT - 2.0, cell.size.x - 6.0, BAR_HEIGHT)
	draw_rect(bar, BAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(slot["count"]) / limit, 0.0, 1.0), bar.size.y)),
		_colors[type])
	ItemIcons.draw_badge(self, font, Rect2(cell.position, cell.size - Vector2(0.0, BAR_HEIGHT + 1.0)),
		str(slot["count"]), PlayerHud.INK, BADGE_SIZE)
