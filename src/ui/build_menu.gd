class_name BuildMenu
extends Control
## The construction menu: recipes grouped in tabs (tuning.json `recipes.tabs`), each shown as a picture tile
## (render, name, cost) marked ready, missing materials or greyed with its unlock percent, and the picked tile's
## full cost and missing-item hint under the grid. B opens and closes it and shows the mouse; a click on a tab
## header, Tab / Shift-Tab or the number keys pick a tab, the arrow keys or WASD move through the grid, and
## Enter or a click on a tile selects that recipe and closes the menu so `Placement` shows its ghost. It also raises the
## "NEW RECIPE" objective hint when terraform progress unlocks a recipe, until the menu is opened.
## It displays state only; `Placement` acts on the selected recipe.
##
## Implements: design/game-brief.md (Features items 3, 31, 32); design/gdd/expansion.md (Core Rule 8);
## design/gdd/inventory-crafting.md (Core Rule 10).

## Emitted when a recipe tile is selected with Enter or a click (buildable or not).
signal recipe_picked(id: String)

const PAD := 14.0
const TITLE_HEIGHT := 34.0
const TAB_HEIGHT := 32.0
const TAB_GAP := 4.0
const TILE_GAP := 8.0
## Tile height beyond its width: name and two cost lines under the render.
const TILE_EXTRA := 24.0
## Room under the render for the name and cost lines.
const TILE_TEXT := 64.0
const DETAIL_HEIGHT := 74.0
const DETAIL_LINE := 21.0
const NAME_SIZE := 20
const TILE_NAME_SIZE := 17
const COST_SIZE := 16
const SMALL_SIZE := 15
const COST_ICON := 20.0
const DETAIL_ICON := 22.0
const CHIP_GAP := 14.0
const PANEL := Color(0.08, 0.05, 0.04, 0.88)
const GREY := Color("a89c90")
const SELECT_FILL := Color(1.0, 0.6, 0.24, 0.22)
const TAB_FILL := Color(1.0, 1.0, 1.0, 0.06)
const TILE_FILL := Color(1.0, 1.0, 1.0, 0.05)
const LOCKED_TINT := Color(0.55, 0.55, 0.55, 0.35)
const MISSING_FILL := Color(1.0, 0.25, 0.2, 0.1)

## Id of the recipe last selected, or "" before any pick. Stays set after the menu closes.
var selected_recipe: String = ""
## True while the menu is showing.
var is_open: bool = false
## The backpack's own counts, for telling how much of a cost would come from nearby storage.
var backpack_counts: Dictionary = {}
## Appended to "ready to build" / "ready to craft" with what storage would supply ("2 iron").
var from_storage_format: String = ""
## Index of the shown tab in the recipe list.
var tab: int = 0
## Index of the picked tile in the shown grid.
var row: int = 0

var _recipes: Recipes
var _closed: Callable
var _tabs: Array[Dictionary] = []
var _carried: Dictionary
var _hud: PlayerHud
var _icons: ItemIcons
var _labels: Dictionary = {}
var _known_unlocked: Dictionary = {}
var _fresh: Array[String] = []
var _rect: Rect2
var _tiles: Array[Rect2] = []
var _tile: float = 150.0
var _base_tile: float = 150.0
var _min_tile: float = 48.0
var _max_width: float = 0.75
var _columns: int = 5


## Takes the recipes, the player's live spendable counts (backpack plus storage in range), the HUD to drive, the deposit
## types, the `recipes.tabs` tuning list ({label, ids}) and a callable run when the menu closes (recaptures the mouse).
func setup(recipes: Recipes, carried: Dictionary, hud: PlayerHud, types: Dictionary, tabs: Array,
		closed: Callable) -> void:
	_recipes = recipes
	_closed = closed
	_carried = carried
	_hud = hud
	for entry: Dictionary in tabs:
		_tabs.append(entry)
	for type: String in types:
		_labels[type] = types[type]["label"]
	for id in recipes.ids:
		_known_unlocked[id] = recipes.is_unlocked(id, hud.terraform_percent)
	_update_rect()


## Takes the shared renders and the `grids` tuning block (`build_tile` px, `build_columns`, `min_tile` px,
## `panel_max_width` fraction of the visor).
func use_icons(icons: ItemIcons, grids: Dictionary) -> void:
	_icons = icons
	_base_tile = float(grids["build_tile"])
	_tile = _base_tile
	_min_tile = minf(float(grids["min_tile"]), _base_tile)
	_max_width = float(grids["panel_max_width"])
	_columns = int(grids["build_columns"])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_update_rect()


## Shows tab `index` (wrapped into range) with its first tile picked.
func set_tab(index: int) -> void:
	tab = posmod(index, _tabs.size())
	row = 0
	_update_rect()
	queue_redraw()


## Shows the tab holding recipe `id` with its tile picked; unknown ids leave the menu as it is.
func focus_recipe(id: String) -> void:
	for i in _tabs.size():
		var ids: Array = _tabs[i]["ids"]
		if ids.has(id):
			tab = i
			row = ids.find(id)
			return


## Ids shown in the grid: the shown tab's recipes.
func shown_ids() -> Array[String]:
	var out: Array[String] = []
	if not _tabs.is_empty():
		out.assign(_tabs[tab]["ids"])
	return out


## Width of the panel: `build_columns` tiles and the gaps between them.
func panel_width() -> float:
	return 2.0 * PAD + _columns * _tile + (_columns - 1) * TILE_GAP


func _head() -> float:
	return TITLE_HEIGHT + PlayerHud.VITALS_ROW + TAB_HEIGHT + TAB_GAP


func _panel_size(count: int) -> Vector2:
	var rows := maxi(ceili(float(count) / _columns), 1)
	return Vector2(panel_width(), _head() + rows * (_tile + TILE_EXTRA + TILE_GAP) + DETAIL_HEIGHT)


# The tiles shrink from `build_tile` toward `min_tile` until the panel fits the space under the compass.
func _update_rect() -> void:
	var count := shown_ids().size()
	var area := _hud.screen_area(_max_width)
	_tile = _base_tile
	while _tile > _min_tile:
		var need := _panel_size(count)
		if need.x <= area.size.x and need.y <= area.size.y:
			break
		_tile = maxf(_tile - 2.0, _min_tile)
	_rect = PlayerHud.place_screen(area, _panel_size(count))
	var top := _rect.position.y + _head()
	var height := _tile + TILE_EXTRA
	_tiles.clear()
	for i in count:
		var x := _rect.position.x + PAD + (i % _columns) * (_tile + TILE_GAP)
		_tiles.append(Rect2(x, top + floori(float(i) / _columns) * (height + TILE_GAP), _tile, height))
	row = clampi(row, 0, maxi(count - 1, 0))


## Opens or closes the menu. Opening shows the mouse, clears the new-recipe flag, hides the counts panel and
## shows the selected recipe's tab; closing runs the close callable.
func set_open(open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	_hud.set_screen_open(open)
	if open:
		_fresh.clear()
		if selected_recipe != "":
			focus_recipe(selected_recipe)
		_update_rect()
		_hud.build_menu_rect = _rect
		_update_hint()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _closed.is_valid():
		_closed.call()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"build_menu"):
		if is_open or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			set_open(not is_open)
			get_viewport().set_input_as_handled()
		return
	if not is_open:
		return
	var count := shown_ids().size()
	var number := _number_key(event)
	if event.is_action_pressed(&"release_mouse"):
		set_open(false)
	elif event.is_action_pressed(&"inventory"):
		set_tab(tab - 1 if event is InputEventKey and event.shift_pressed else tab + 1)
	elif number >= 1 and number <= _tabs.size():
		set_tab(number - 1)
	elif count > 0 and (event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left")):
		row = posmod(row - 1, count)
	elif count > 0 and (event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right")):
		row = posmod(row + 1, count)
	elif count > 0 and (event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"move_forward")):
		if row >= _columns:
			row -= _columns
	elif count > 0 and (event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"move_back")):
		if row + _columns < count:
			row += _columns
		elif floori(float(row) / _columns) < floori(float(count - 1) / _columns):
			row = count - 1
	elif count > 0 and event.is_action_pressed(&"confirm"):
		_pick(row)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not _rect.has_point(event.position):
			set_open(false)
		elif _tab_at(event.position) >= 0:
			set_tab(_tab_at(event.position))
		elif _tile_at(event.position) >= 0:
			row = _tile_at(event.position)
			_pick(row)
	elif event is InputEventMouseMotion and _tile_at(event.position) >= 0:
		row = _tile_at(event.position)
	else:
		return
	queue_redraw()
	get_viewport().set_input_as_handled()


## 1-9 for a pressed number key (top row or keypad), 0 otherwise.
func _number_key(event: InputEvent) -> int:
	if not event is InputEventKey or not event.pressed or event.echo:
		return 0
	var key: Key = event.keycode
	if key >= KEY_1 and key <= KEY_9:
		return key - KEY_0
	if key >= KEY_KP_1 and key <= KEY_KP_9:
		return key - KEY_KP_0
	return 0


func _pick(index: int) -> void:
	var id := shown_ids()[index]
	selected_recipe = id
	recipe_picked.emit(id)
	set_open(false)


func _tab_rect(i: int) -> Rect2:
	var width := (_rect.size.x - 2.0 * PAD) / _tabs.size()
	return Rect2(_rect.position.x + PAD + i * width, _rect.position.y + TITLE_HEIGHT + PlayerHud.VITALS_ROW, width - TAB_GAP,
		TAB_HEIGHT)


func _tab_at(pos: Vector2) -> int:
	for i in _tabs.size():
		if _tab_rect(i).has_point(pos):
			return i
	return -1


func _tile_at(pos: Vector2) -> int:
	for i in _tiles.size():
		if _tiles[i].has_point(pos):
			return i
	return -1


func _process(_delta: float) -> void:
	for id in _recipes.ids:
		if not _known_unlocked[id] and _recipes.is_unlocked(id, _hud.terraform_percent):
			_known_unlocked[id] = true
			_fresh.append(id)
	if is_open:
		_fresh.clear()
	_update_hint()
	if is_open:
		_update_rect()
		_hud.build_menu_rect = _rect
		queue_redraw()


func _update_hint() -> void:
	if _fresh.is_empty():
		_hud.objective_hint = ""
		_hud.objective_hint_short = ""
		return
	var names: Array[String] = []
	for id in _fresh:
		names.append(_recipes.label_of(id))
	var plural := "S" if names.size() > 1 else ""
	_hud.objective_hint = "NEW RECIPE%s: %s — press B" % [plural, ", ".join(names)]
	_hud.objective_hint_short = "NEW RECIPE%s (%d) — press B" % [plural, names.size()]


func _draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	var ids := shown_ids()
	var width := _rect.size.x
	draw_rect(_rect, PANEL)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 24.0), "BUILD", PlayerHud.INK, NAME_SIZE)
	_hud.draw_vitals(self, font, Rect2(_rect.position.x + PAD, _rect.position.y + TITLE_HEIGHT - 4.0, width - 2.0 * PAD,
		PlayerHud.VITALS_ROW))
	var keys := "Tab / 1-%d tab    WASD pick    Enter build    B close" % _tabs.size()
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 23.0), keys, GREY, SMALL_SIZE,
		HORIZONTAL_ALIGNMENT_RIGHT, width - 2.0 * PAD)
	for i in _tabs.size():
		var rect := _tab_rect(i)
		draw_rect(rect, SELECT_FILL if i == tab else TAB_FILL)
		if i == tab:
			draw_rect(Rect2(rect.position.x, rect.end.y - 3.0, rect.size.x, 3.0), PlayerHud.MARKER_COLOR)
		var label := PlayerHud.fit_text(font, "%d %s" % [i + 1, str(_tabs[i]["label"]).to_upper()], rect.size.x - 8.0,
			SMALL_SIZE)
		PlayerHud.draw_label(self, font, Vector2(rect.position.x + 4.0, rect.position.y + 22.0), label,
			PlayerHud.INK if i == tab else GREY, SMALL_SIZE, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0)
	for i in ids.size():
		_draw_tile(font, ids[i], i)
	var x := _rect.position.x + PAD
	var y := _rect.end.y - DETAIL_HEIGHT + 18.0
	draw_rect(Rect2(x, y - 16.0, width - 2.0 * PAD, 1.0), Color(PlayerHud.MARKER_COLOR, 0.4))
	if ids.is_empty():
		PlayerHud.draw_label(self, font, Vector2(x, y + 4.0), "Nothing here yet.", GREY, SMALL_SIZE)
		return
	_draw_detail(font, ids[row], x, y + 4.0, width - 2.0 * PAD)


## The picked entry under the grid: name and state, full cost with names, and what is missing or where to find it.
func _draw_detail(font: Font, id: String, x: float, y: float, width: float) -> void:
	var cost: Dictionary = _recipes.cost_of(id)
	var lit := _recipes.can_build(id, _hud.terraform_percent, _carried)
	var state := _ready_line("ready to build", cost) if lit else ""
	PlayerHud.draw_label(self, font, Vector2(x, y), _recipes.label_of(id), PlayerHud.INK, NAME_SIZE)
	if state != "":
		PlayerHud.draw_label(self, font, Vector2(x, y), PlayerHud.fit_text(font, state, width * 0.66, SMALL_SIZE),
			PlayerHud.CODE_GREEN if lit else PlayerHud.INK, SMALL_SIZE, HORIZONTAL_ALIGNMENT_RIGHT, width)
	var short: Dictionary = _recipes.missing(id, _carried)
	var cx := x
	var cy := y + DETAIL_LINE + 2.0
	for material: String in cost:
		var text := "%s %d" % [_labels[material], int(cost[material])]
		var w := DETAIL_ICON + 4.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, COST_SIZE).x
		if cx + w > x + width:
			break
		if _icons != null:
			_icons.draw_icon(self, material, Rect2(cx, cy - DETAIL_ICON + 4.0, DETAIL_ICON, DETAIL_ICON))
		PlayerHud.draw_label(self, font, Vector2(cx + DETAIL_ICON + 4.0, cy), text,
			PlayerHud.REFUSE_RED if short.has(material) else PlayerHud.INK, COST_SIZE)
		cx += w + CHIP_GAP
	var why := reason(id, width)
	if why == "":
		why = "Enter or click to place it."
	PlayerHud.draw_label(self, font, Vector2(x, cy + DETAIL_LINE), PlayerHud.fit_text(font, why, width, SMALL_SIZE),
		GREY, SMALL_SIZE)


## One tile: frame, render, name and cost, with its state mark (ready tick, "missing", unlock percent).
func _draw_tile(font: Font, id: String, index: int) -> void:
	var rect := _tiles[index]
	var unlocked := _recipes.is_unlocked(id, _hud.terraform_percent)
	var lit := _recipes.can_build(id, _hud.terraform_percent, _carried)
	var short: Dictionary = {} if not unlocked else _recipes.missing(id, _carried)
	draw_rect(rect, TILE_FILL)
	if unlocked and not lit:
		draw_rect(rect, MISSING_FILL)
	if index == row:
		draw_rect(rect, SELECT_FILL)
		draw_rect(rect, PlayerHud.MARKER_COLOR, false, 2.0)
	elif unlocked and not lit:
		draw_rect(rect, Color(PlayerHud.REFUSE_RED, 0.55), false, 1.0)
	var art := _tile - TILE_TEXT + TILE_EXTRA
	var picture := Rect2(rect.position.x + (rect.size.x - art) * 0.5, rect.position.y + 3.0, art, art)
	var tint := Color.WHITE if unlocked else LOCKED_TINT
	if _icons != null:
		_icons.draw_icon(self, id, picture, tint)
	var ink := PlayerHud.INK if unlocked else GREY
	var name_y := picture.end.y + 16.0
	PlayerHud.draw_label(self, font, Vector2(rect.position.x + 4.0, name_y),
		PlayerHud.fit_text(font, _recipes.label_of(id), rect.size.x - 8.0, TILE_NAME_SIZE), ink, TILE_NAME_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0)
	if _icons != null:
		_icons.draw_cost(self, font, rect.get_center().x, name_y + 21.0, rect.size.x - 8.0, _recipes.cost_of(id), short,
			COST_ICON, SMALL_SIZE, ink, PlayerHud.REFUSE_RED, tint)
	var corner := Vector2(rect.end.x - 4.0, rect.position.y + 16.0)
	if not unlocked:
		PlayerHud.draw_label(self, font, Vector2(picture.position.x, picture.get_center().y + 8.0),
			"%d%%" % roundi(_recipes.unlock_percent(id)), PlayerHud.INK, 24, HORIZONTAL_ALIGNMENT_CENTER, picture.size.x)
	elif lit:
		ItemIcons.draw_tick(self, Vector2(rect.end.x - 20.0, rect.position.y + 5.0), 15.0, PlayerHud.CODE_GREEN)
	else:
		_corner_tag(font, corner, "missing", PlayerHud.REFUSE_RED)
	var built := _recipes.built_count(id)
	if built > 0:
		PlayerHud.draw_label(self, font, rect.position + Vector2(5.0, 16.0), "x%d" % built, GREY, SMALL_SIZE)


func _corner_tag(font: Font, right_top: Vector2, text: String, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE - 1).x
	draw_rect(Rect2(right_top.x - w - 6.0, right_top.y - 13.0, w + 6.0, 17.0), ItemIcons.BADGE)
	PlayerHud.draw_label(self, font, Vector2(right_top.x - w - 3.0, right_top.y), text, color, SMALL_SIZE - 1)


## `word`, plus how much of `cost` the backpack lacks and nearby storage would supply.
func _ready_line(word: String, cost: Dictionary) -> String:
	var parts: Array[String] = []
	for material: String in cost:
		var extra: int = int(cost[material]) - int(backpack_counts.get(material, 0))
		if extra > 0:
			parts.append("%d %s" % [extra, str(_labels[material]).to_lower()])
	if parts.is_empty() or from_storage_format == "":
		return word
	return word + from_storage_format % ", ".join(parts)


## Why `id` cannot be built (locked or missing materials), or "" when it can. Missing materials are listed with where they are
## found; when `max_width` is positive, as many as fit on one line are shown and the rest counted.
func reason(id: String, max_width: float) -> String:
	if not _recipes.is_unlocked(id, _hud.terraform_percent):
		return "unlocks at %d%% terraform" % roundi(_recipes.unlock_percent(id))
	var short: Dictionary = _recipes.missing(id, _carried)
	var parts: Array[String] = []
	for material: String in short:
		parts.append("%d %s: %s" % [short[material], str(_labels[material]).to_lower(), _recipes.where_found(material)])
	var text := "needs " + "; ".join(parts) if not parts.is_empty() else ""
	if max_width <= 0.0:
		return text
	var font := ThemeDB.fallback_font
	var shown := parts.size()
	while shown > 1 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x > max_width:
		shown -= 1
		text = "needs %s (+%d more)" % ["; ".join(parts.slice(0, shown)), parts.size() - shown]
	return text
