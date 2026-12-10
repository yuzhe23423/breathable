class_name InventoryPanel
extends Control
## The inventory screen in two halves. Left, the Equipment character sheet: a render of the suited player with a
## slot box per body slot (tuning.json `grids.suit_slots`) joined by a leader line to its part of the figure; each box
## shows its piece's render and name, ticked when equipped, else dimmed with where to make it (and its unlock percent).
## Right, the backpack: every slot as a square tile with its material's render, count badge and a thin bar of the
## count against the stack limit; empty slots are dim tiles. The selected slot's or piece's name and state show under
## both. The inventory key opens it; while open the mouse is released (moving and looking stop). Up / down move between
## the body slots, left / right through the backpack row and across to the other half at its edge, a click selects;
## the drop key drops the selected backpack stack as a small cache at the player's feet. Enter or a click on a carried
## piece (its backpack slot or its body slot) equips it, and on an equipped body slot takes it off into the backpack.
## The inventory key or Esc closes it. Display and input only; `Player` owns the backpack and equips.
##
## Implements: design/gdd/inventory-crafting.md (Core Rules 2, 3); design/game-brief.md (Features item 32).

## Emitted when the player asks to drop slot `index`.
signal drop_requested(index: int)
## Emitted when the player asks to equip carried piece `id`.
signal equip_requested(id: String)
## Emitted when the player asks to take equipped piece `id` off.
signal unequip_requested(id: String)
## Emitted when the player picks a food stack to eat one of it.
signal eat_requested(type: String)
## Emitted when a usable item's backpack slot is used (Enter or a click).
signal use_requested(type: String)

## Render id of the suited figure in `ItemIcons`.
const FIGURE := "suit_figure"
const PAD := 14.0
const HALF_GAP := 22.0
## Figure column width as a fraction of the slot column height.
const FIGURE_ASPECT := 0.5
const LEADER := Color(1.0, 0.6, 0.24, 0.6)
const HEADER_HEIGHT := 34.0
const SECTION_HEIGHT := 30.0
const DETAIL_HEIGHT := 52.0
const FOOTER_HEIGHT := 30.0
## Equipment tile height beyond its width: name and two cost lines under the render.
const TILE_EXTRA := 24.0
## Room under an equipment render for the name and cost lines.
const TILE_TEXT := 64.0
const COST_ICON := 18.0
const MIN_WIDTH := 360.0
const TILE_GAP := 8.0
const BAR_HEIGHT := 5.0
const BADGE_SIZE := 17
const NAME_SIZE := 20
const SMALL_SIZE := 15
const TILE_NAME_SIZE := 16
const PANEL := Color(0.08, 0.05, 0.04, 0.88)
const GREY := Color("a89c90")
const SELECT_FILL := Color(1.0, 0.6, 0.24, 0.22)
const TILE_FILL := Color(1.0, 1.0, 1.0, 0.07)
const EMPTY_FILL := Color(1.0, 1.0, 1.0, 0.025)
const BAR_BACK := Color(0.0, 0.0, 0.0, 0.5)
const LOCKED_TINT := Color(0.55, 0.55, 0.55, 0.35)
const MISSING_FILL := Color(1.0, 0.25, 0.2, 0.1)

## True while the panel is showing.
var is_open: bool = false
## Index of the selection: a backpack slot below `Backpack.slot_count()`, an equipment piece from there on.
var selected: int = 0

var _backpack: Backpack
var _hud: PlayerHud
var _labels: Dictionary = {}
var _colors: Dictionary = {}
var _rect: Rect2
var _closed: Callable
var _icons: ItemIcons
var _tile: float = 104.0
var _base_tile: float = 104.0
var _min_tile: float = 48.0
var _max_width: float = 0.75
var _columns: int = 4
var _suit: Array[Dictionary] = []
var _equipment: Equipment
var _recipes: Recipes
var _carried: Dictionary = {}
## Item ids that are eaten when their backpack slot is used (the `food.foods` list).
var foods: Array = []
## Item ids used from their backpack slot (the pod's fabricator kit and O₂ canister).
var usables: Array = []


## Takes the backpack to show, the HUD (for its layout band and terraform percent), the material table (labels and
## colours), a callable run after the panel closes (recaptures the mouse), the equipment, the recipes (where materials
## are found) and the live spendable counts (backpack plus storage in range).
func setup(backpack: Backpack, hud: PlayerHud, types: Dictionary, closed: Callable, equipment: Equipment,
		recipes: Recipes, carried: Dictionary) -> void:
	_backpack = backpack
	_hud = hud
	_closed = closed
	_equipment = equipment
	_recipes = recipes
	_carried = carried
	for type: String in types:
		_labels[type] = types[type]["label"]
		_colors[type] = Color(types[type]["color"])


## Takes the shared renders and the `grids` tuning block (`slot_tile` px, `inventory_columns`, `suit_slots` list,
## `min_tile` px, `panel_max_width` fraction of the visor).
func use_icons(icons: ItemIcons, grids: Dictionary) -> void:
	_icons = icons
	_base_tile = float(grids["slot_tile"])
	_tile = _base_tile
	_min_tile = minf(float(grids["min_tile"]), _base_tile)
	_max_width = float(grids["panel_max_width"])
	_columns = int(grids["inventory_columns"])
	_suit.assign(grids["suit_slots"])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Opens or closes the panel; opening releases the mouse.
func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	_hud.set_screen_open(open)
	if open:
		selected = clampi(selected, 0, _total() - 1)
		_update_rect()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_closed.call()
	queue_redraw()


## Hides the panel without touching the HUD or the mouse, for when another panel takes over.
func yield_to_other() -> void:
	is_open = false
	queue_redraw()


func _total() -> int:
	return _backpack.slot_count() + _suit.size()


func _grid_width(columns: int) -> float:
	return columns * _tile + (columns - 1) * TILE_GAP


func _suit_rows() -> int:
	var rows := 1
	for entry in _suit:
		rows = maxi(rows, int(entry["row"]) + 1)
	return rows


func _suit_height() -> float:
	return _suit_rows() * (_tile + TILE_EXTRA) + (_suit_rows() - 1) * TILE_GAP


func _figure_width() -> float:
	return _suit_height() * FIGURE_ASPECT


func _left_width() -> float:
	return 2.0 * _tile + _figure_width() + 2.0 * TILE_GAP


func _body_top() -> float:
	return HEADER_HEIGHT + PlayerHud.VITALS_ROW + SECTION_HEIGHT


func _panel_size() -> Vector2:
	var rows := ceili(float(_backpack.slot_count()) / _columns)
	var pack := rows * _tile + (rows - 1) * TILE_GAP
	return Vector2(2.0 * PAD + _left_width() + HALF_GAP + _grid_width(_columns),
		_body_top() + maxf(_suit_height(), pack) + TILE_GAP + DETAIL_HEIGHT + FOOTER_HEIGHT)


# Slots and pieces shrink together from `slot_tile` toward `min_tile` until the panel fits the space under the compass.
func _update_rect() -> void:
	var area := _hud.screen_area(_max_width)
	_tile = _base_tile
	while _tile > _min_tile:
		var need := _panel_size()
		if need.x <= area.size.x and need.y <= area.size.y:
			break
		_tile = maxf(_tile - 2.0, _min_tile)
	var panel := _panel_size()
	panel.x = maxf(panel.x, minf(MIN_WIDTH, area.size.x))
	_rect = PlayerHud.place_screen(area, panel)
	_hud.build_menu_rect = _rect


func _figure_rect() -> Rect2:
	var h := _suit_height()
	var center := _rect.position.x + PAD + _tile + TILE_GAP + _figure_width() * 0.5
	return Rect2(center - h * 0.5, _rect.position.y + _body_top(), h, h)


## Cell `i` of the whole selection: backpack slots first, then the body slot boxes in `suit_slots` order.
func _cell(i: int) -> Rect2:
	var slots := _backpack.slot_count()
	var top := _rect.position.y + _body_top()
	if i < slots:
		var left := _rect.position.x + PAD + _left_width() + HALF_GAP
		return Rect2(left + (i % _columns) * (_tile + TILE_GAP), top + floori(float(i) / _columns) * (_tile + TILE_GAP),
			_tile, _tile)
	var entry := _suit[i - slots]
	var x := _rect.position.x + PAD
	if entry["side"] == "right":
		x += _left_width() - _tile
	return Rect2(x, top + int(entry["row"]) * (_tile + TILE_EXTRA + TILE_GAP), _tile, _tile + TILE_EXTRA)


func _slot_at(pos: Vector2) -> int:
	for i in _total():
		if _cell(i).has_point(pos):
			return i
	return -1


# Left / right: through a backpack row, from its first column to the body slots, and from a body slot to the
# backpack row level with it.
func _step_horizontal(right: bool) -> int:
	var slots := _backpack.slot_count()
	if selected >= slots:
		if not right:
			return selected
		var row := int(_suit[selected - slots]["row"])
		return mini(mini(row, ceili(float(slots) / _columns) - 1) * _columns, slots - 1)
	var column := selected % _columns
	if right:
		return mini(selected + 1, slots - 1) if column < _columns - 1 else selected
	if column > 0:
		return selected - 1
	var level := floori(float(selected) / _columns)
	var best := slots
	for k in _suit.size():
		if _suit[k]["side"] == "right" and int(_suit[k]["row"]) <= level:
			best = slots + k
	return best if best < _total() else selected


# Up / down: a backpack column, or the body slots in `suit_slots` order.
func _step_vertical(down: bool) -> int:
	var slots := _backpack.slot_count()
	if selected >= slots:
		return slots + posmod(selected - slots + (1 if down else -1), _suit.size())
	var next := selected + (_columns if down else -_columns)
	return next if next >= 0 and next < slots else selected


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory"):
		if is_open or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			set_open(not is_open)
			get_viewport().set_input_as_handled()
		return
	if not is_open:
		return
	var slots := _backpack.slot_count()
	if event.is_action_pressed(&"release_mouse"):
		set_open(false)
	elif event.is_action_pressed(&"drop_stack"):
		if selected < slots:
			drop_requested.emit(selected)
	elif event.is_action_pressed(&"confirm"):
		_use(selected)
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		selected = _step_horizontal(false)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		selected = _step_horizontal(true)
	elif event.is_action_pressed(&"ui_up"):
		selected = _step_vertical(false)
	elif event.is_action_pressed(&"ui_down"):
		selected = _step_vertical(true)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and _slot_at(event.position) >= 0:
			selected = _slot_at(event.position)
			_use(selected)
	else:
		return
	get_viewport().set_input_as_handled()


# Enter or a click on `index`: eats one of a food stack, uses a usable item, equips a carried piece from its backpack slot or onto its
# body slot, or takes an equipped piece off.
func _use(index: int) -> void:
	var slots := _backpack.slot_count()
	if index < slots:
		var type: String = _backpack.slots[index]["type"]
		if _equipment.has(type):
			equip_requested.emit(type)
		elif foods.has(type):
			eat_requested.emit(type)
		elif usables.has(type):
			use_requested.emit(type)
		return
	var id: String = _suit[index - slots]["id"]
	if id == "":
		return
	if _equipment.owns(id):
		unequip_requested.emit(id)
	elif _backpack.count(id) > 0:
		equip_requested.emit(id)


func _process(delta: float) -> void:
	if is_open:
		selected = clampi(selected, 0, _total() - 1)
		_update_rect()
		queue_redraw()


func _draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	var slots := _backpack.slot_count()
	var inner := _rect.size.x - 2.0 * PAD
	var x := _rect.position.x + PAD
	draw_rect(_rect, PANEL)
	var used := 0
	for slot: Dictionary in _backpack.slots:
		if slot["type"] != "":
			used += 1
	var pack_x := x + _left_width() + HALF_GAP
	var section_y := _rect.position.y + _body_top() - 9.0
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 25.0), "INVENTORY", PlayerHud.INK, NAME_SIZE)
	PlayerHud.draw_label(self, font, Vector2(pack_x, section_y), "BACKPACK  %d/%d" % [used, slots], PlayerHud.INK,
		SMALL_SIZE + 1)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 24.0), "Tab / Esc close", GREY, SMALL_SIZE,
		HORIZONTAL_ALIGNMENT_RIGHT, inner)
	_hud.draw_vitals(self, font, Rect2(x, _rect.position.y + HEADER_HEIGHT - 4.0, inner, PlayerHud.VITALS_ROW))
	for i in slots:
		_draw_slot(font, i)
	PlayerHud.draw_label(self, font, Vector2(x, section_y), "EQUIPMENT", PlayerHud.INK, SMALL_SIZE + 1)
	PlayerHud.draw_label(self, font, Vector2(x, section_y), _equipment.slot_text, GREY, SMALL_SIZE, HORIZONTAL_ALIGNMENT_RIGHT, _left_width())
	draw_rect(Rect2(pack_x - HALF_GAP * 0.5, section_y - 14.0, 1.0, _suit_height() + 18.0), Color(PlayerHud.MARKER_COLOR, 0.4))
	var figure := _figure_rect()
	if _icons != null:
		_icons.draw_icon(self, FIGURE, figure)
	for k in _suit.size():
		var cell := _cell(slots + k)
		var edge := Vector2(cell.end.x if _suit[k]["side"] == "left" else cell.position.x, cell.position.y + _tile * 0.4)
		var anchor := figure.position + Vector2(float(_suit[k]["anchor"][0]), float(_suit[k]["anchor"][1])) * figure.size
		draw_line(edge, anchor, LEADER, 1.5, true)
		draw_circle(anchor, 3.0, PlayerHud.MARKER_COLOR)
	for k in _suit.size():
		_draw_piece(font, k)
	var name_y := _rect.end.y - FOOTER_HEIGHT - DETAIL_HEIGHT + 24.0
	draw_rect(Rect2(x, name_y - 19.0, inner, 1.0), Color(PlayerHud.MARKER_COLOR, 0.4))
	var keys := "Arrows or click select    Q drop stack"
	if selected >= slots and _suit[selected - slots]["id"] == "":
		var entry := _suit[selected - slots]
		PlayerHud.draw_label(self, font, Vector2(x, name_y), "%s — %s" % [entry["label"], entry["empty"]], PlayerHud.INK,
			NAME_SIZE)
		PlayerHud.draw_label(self, font, Vector2(x, name_y + 22.0), "Built into the helmet; nothing to craft here yet.",
			GREY, SMALL_SIZE)
		keys = "Arrows or click select    Right to the backpack"
	elif selected >= slots:
		_draw_piece_detail(font, _suit[selected - slots]["id"], x, name_y, inner)
		keys = "Arrows or click select    Enter or click equip / take off"
	elif _equipment.has(str(_backpack.slots[selected]["type"])):
		_draw_slot_detail(font, x, name_y, inner)
		keys = "Arrows or click select    Enter or click equip    Q drop stack"
	else:
		_draw_slot_detail(font, x, name_y, inner)
	PlayerHud.draw_label(self, font, Vector2(x, _rect.end.y - 10.0), keys, GREY, SMALL_SIZE)


func _draw_slot_detail(font: Font, x: float, y: float, width: float) -> void:
	var slot: Dictionary = _backpack.slots[selected]
	var type: String = slot["type"]
	if type == "":
		PlayerHud.draw_label(self, font, Vector2(x, y), "Slot %d — empty" % (selected + 1), GREY, SMALL_SIZE)
		return
	PlayerHud.draw_label(self, font, Vector2(x, y), _labels[type], PlayerHud.INK, NAME_SIZE)
	PlayerHud.draw_label(self, font, Vector2(x, y), "%d / %d" % [slot["count"], _backpack.limit_of(type)], PlayerHud.INK,
		NAME_SIZE, HORIZONTAL_ALIGNMENT_RIGHT, width)


# The picked piece: name and state, then how to equip it, take it off or get it on the line under.
func _draw_piece_detail(font: Font, id: String, x: float, y: float, width: float) -> void:
	var owned := _equipment.owns(id)
	var carried := _backpack.count(id) > 0
	PlayerHud.draw_label(self, font, Vector2(x, y), _equipment.label_of(id), PlayerHud.INK, NAME_SIZE)
	var state := "equipped" if owned else ("in backpack" if carried else "")
	if state != "":
		PlayerHud.draw_label(self, font, Vector2(x, y), state, PlayerHud.CODE_GREEN, SMALL_SIZE,
			HORIZONTAL_ALIGNMENT_RIGHT, width)
	var why := ""
	if owned:
		why = "Equipped. Enter or click to take it off into the backpack."
	elif carried:
		why = "In the backpack. Enter or click to equip it."
	elif not _equipment.is_unlocked(id, _hud.terraform_percent):
		why = "%s — unlocks at %d%% terraform" % [_equipment.slot_text, roundi(_equipment.unlock_percent(id))]
	else:
		why = _equipment.slot_text
	PlayerHud.draw_label(self, font, Vector2(x, y + 22.0), PlayerHud.fit_text(font, why, width, SMALL_SIZE), GREY,
		SMALL_SIZE)


# One body slot box in the build menu's style: the slot name, the piece's render and name, ticked when equipped;
# otherwise dimmed, with "in backpack" or where to make it, and its unlock percent while locked.
func _draw_piece(font: Font, k: int) -> void:
	var entry := _suit[k]
	var id: String = entry["id"]
	var rect := _cell(_backpack.slot_count() + k)
	if id == "":
		draw_rect(rect, EMPTY_FILL)
		if _backpack.slot_count() + k == selected:
			draw_rect(rect, SELECT_FILL)
			draw_rect(rect, PlayerHud.MARKER_COLOR, false, 2.0)
		PlayerHud.draw_label(self, font, rect.position + Vector2(5.0, 16.0), str(entry["label"]).to_upper(), GREY,
			SMALL_SIZE - 2)
		PlayerHud.draw_label(self, font, Vector2(rect.position.x + 4.0, rect.get_center().y + 6.0), entry["empty"],
			PlayerHud.INK, TILE_NAME_SIZE, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0)
		PlayerHud.draw_label(self, font, Vector2(rect.position.x + 4.0, rect.get_center().y + 26.0), "built-in", GREY,
			SMALL_SIZE - 1, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0)
		return
	var unlocked := _equipment.is_unlocked(id, _hud.terraform_percent)
	var owned := _equipment.owns(id)
	var carried := _backpack.count(id) > 0
	draw_rect(rect, TILE_FILL if owned or carried else EMPTY_FILL)
	if _backpack.slot_count() + k == selected:
		draw_rect(rect, SELECT_FILL)
		draw_rect(rect, PlayerHud.MARKER_COLOR, false, 2.0)
	var art := _tile - TILE_TEXT + TILE_EXTRA
	var picture := Rect2(rect.position.x + (rect.size.x - art) * 0.5, rect.position.y + 3.0, art, art)
	var tint := Color.WHITE if owned else LOCKED_TINT
	if _icons != null:
		_icons.draw_icon(self, id, picture, tint)
	var ink := PlayerHud.INK if owned else GREY
	var name_y := picture.end.y + 16.0
	PlayerHud.draw_label(self, font, Vector2(rect.position.x + 4.0, name_y),
		PlayerHud.fit_text(font, _equipment.label_of(id), rect.size.x - 8.0, TILE_NAME_SIZE), ink, TILE_NAME_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0)
	if owned:
		ItemIcons.draw_tick(self, Vector2(rect.end.x - 20.0, rect.position.y + 5.0), 15.0, PlayerHud.CODE_GREEN)
	else:
		var line := "in backpack" if carried else _equipment.slot_text
		PlayerHud.draw_label(self, font, Vector2(rect.position.x + 4.0, name_y + 20.0),
			PlayerHud.fit_text(font, line, rect.size.x - 8.0, SMALL_SIZE - 1), PlayerHud.CODE_GREEN if carried else GREY,
			SMALL_SIZE - 1, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0)
	if not unlocked and not owned and not carried:
		PlayerHud.draw_label(self, font, Vector2(picture.position.x, picture.get_center().y + 8.0),
			"%d%%" % roundi(_equipment.unlock_percent(id)), PlayerHud.INK, 22, HORIZONTAL_ALIGNMENT_CENTER, picture.size.x)
	PlayerHud.draw_label(self, font, rect.position + Vector2(4.0, 13.0), str(entry["label"]).to_upper(), GREY,
		SMALL_SIZE - 3)


func _corner_tag(font: Font, right_top: Vector2, text: String, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE - 1).x
	draw_rect(Rect2(right_top.x - w - 6.0, right_top.y - 13.0, w + 6.0, 17.0), ItemIcons.BADGE)
	PlayerHud.draw_label(self, font, Vector2(right_top.x - w - 3.0, right_top.y), text, color, SMALL_SIZE - 1)


func _draw_slot(font: Font, i: int) -> void:
	var cell := _cell(i)
	var slot: Dictionary = _backpack.slots[i]
	var type: String = slot["type"]
	draw_rect(cell, EMPTY_FILL if type == "" else TILE_FILL)
	if i == selected:
		draw_rect(cell, SELECT_FILL)
		draw_rect(cell, PlayerHud.MARKER_COLOR, false, 2.0)
	if type == "":
		PlayerHud.draw_label(self, font, cell.position + Vector2(5.0, 16.0), "%d" % (i + 1), Color(GREY, 0.5), SMALL_SIZE)
		return
	if _icons != null:
		_icons.draw_icon(self, type, cell.grow(-6.0))
		_icons.draw_tier(self, type, cell.grow(-6.0))
	var limit := maxi(_backpack.limit_of(type), 1)
	var bar := Rect2(cell.position.x + 4.0, cell.end.y - BAR_HEIGHT - 3.0, cell.size.x - 8.0, BAR_HEIGHT)
	draw_rect(bar, BAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(slot["count"]) / limit, 0.0, 1.0), bar.size.y)),
		_colors[type])
	ItemIcons.draw_badge(self, font, Rect2(cell.position, cell.size - Vector2(0.0, BAR_HEIGHT + 2.0)),
		str(slot["count"]), PlayerHud.INK, BADGE_SIZE)
