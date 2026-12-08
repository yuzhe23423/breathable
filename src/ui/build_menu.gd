class_name BuildMenu
extends Control
## The build menu: lists every recipe with its cost, lit when buildable and greyed with a
## missing-item hint otherwise. Opens with Tab or B, keys 1-8 pick a recipe. It also raises the
## "NEW RECIPE" objective hint when terraform progress unlocks a recipe, until the menu is opened.
## It displays state only; `Placement` acts on the selected recipe.
##
## Implements: design/game-brief.md (Features item 3, First minute).

## Emitted when a recipe row is picked with keys 1-8 (buildable or not). Picking the
## selected recipe again clears the selection.
signal recipe_picked(id: String)

const RECIPE_ACTIONS: Array[StringName] = [
	&"recipe_1", &"recipe_2", &"recipe_3", &"recipe_4", &"recipe_5", &"recipe_6", &"recipe_7", &"recipe_8"]
const WIDTH := 680.0
const TOP := 106.0
const PAD := 14.0
const HEADER_HEIGHT := 30.0
const ROW_HEIGHT := 36.0
const FOOTER_HEIGHT := 50.0
const NAME_X := 40.0
const COST_X := 250.0
const NAME_SIZE := 18
const SMALL_SIZE := 14
const BUILT_WIDTH := 70.0
const PANEL := Color(0.08, 0.05, 0.04, 0.88)
const GREY := Color("a89c90")
const SELECT_FILL := Color(1.0, 0.6, 0.24, 0.22)

## Id of the recipe last picked, or "" before any pick. Stays set after the menu closes.
var selected_recipe: String = ""
## True while the menu is showing.
var is_open: bool = false

var _recipes: Recipes
var _carried: Dictionary
var _hud: PlayerHud
var _labels: Dictionary = {}
var _colors: Dictionary = {}
var _known_unlocked: Dictionary = {}
var _fresh: Array[String] = []
var _rect: Rect2


## Takes the recipes, the player's live carried counts, the HUD to drive and the deposit types.
func setup(recipes: Recipes, carried: Dictionary, hud: PlayerHud, types: Dictionary) -> void:
	_recipes = recipes
	_carried = carried
	_hud = hud
	for type: String in types:
		_labels[type] = types[type]["label"]
		_colors[type] = Color(types[type]["color"])
	for id in recipes.ids:
		_known_unlocked[id] = recipes.is_unlocked(id, hud.terraform_percent)
	_rect = Rect2(PlayerHud.INSET, TOP, WIDTH, HEADER_HEIGHT + ROW_HEIGHT * recipes.ids.size() + FOOTER_HEIGHT)


## Opens or closes the menu; opening clears the new-recipe flag and hides the counts panel.
func set_open(open: bool) -> void:
	is_open = open
	_hud.set_build_menu_open(open)
	if open:
		_fresh.clear()
		_hud.build_menu_rect = _rect
		_update_hint()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"build_menu"):
		if is_open or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			set_open(not is_open)
			get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"release_mouse"):
		set_open(false)
		get_viewport().set_input_as_handled()
	elif is_open:
		for i in mini(_recipes.ids.size(), RECIPE_ACTIONS.size()):
			if event.is_action_pressed(RECIPE_ACTIONS[i]):
				selected_recipe = "" if selected_recipe == _recipes.ids[i] else _recipes.ids[i]
				recipe_picked.emit(_recipes.ids[i])
				get_viewport().set_input_as_handled()
				return


func _process(_delta: float) -> void:
	for id in _recipes.ids:
		if not _known_unlocked[id] and _recipes.is_unlocked(id, _hud.terraform_percent):
			_known_unlocked[id] = true
			_fresh.append(id)
	if is_open:
		_fresh.clear()
	_update_hint()
	if is_open:
		queue_redraw()


func _update_hint() -> void:
	if _fresh.is_empty():
		_hud.objective_hint = ""
		return
	var names: Array[String] = []
	for id in _fresh:
		names.append(_recipes.label_of(id))
	_hud.objective_hint = "NEW RECIPE%s: %s — press B" % ["S" if names.size() > 1 else "", ", ".join(names)]


func _draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	draw_rect(_rect, PANEL)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 22.0), "BUILD MENU", PlayerHud.INK, NAME_SIZE)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 21.0), "1-8 pick    Tab / B close",
		GREY, SMALL_SIZE, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - 2.0 * PAD)
	for i in _recipes.ids.size():
		_draw_row(font, _recipes.ids[i], i)
	var footer := Vector2(_rect.position.x + PAD, _rect.end.y - FOOTER_HEIGHT + 20.0)
	var detail := "Press 1-8 to pick a recipe."
	if selected_recipe != "":
		var why := reason(selected_recipe, -1.0)
		detail = "%s — %s" % [_recipes.label_of(selected_recipe), why if why != "" else "ready to build."]
	draw_multiline_string(font, footer, detail, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 2.0 * PAD, SMALL_SIZE, 2, PlayerHud.INK)


func _draw_row(font: Font, id: String, index: int) -> void:
	var row := Rect2(_rect.position.x + 4.0, _rect.position.y + HEADER_HEIGHT + index * ROW_HEIGHT, WIDTH - 8.0, ROW_HEIGHT - 2.0)
	var lit := _recipes.can_build(id, _hud.terraform_percent, _carried)
	var color := PlayerHud.INK if lit else GREY
	if id == selected_recipe:
		draw_rect(row, SELECT_FILL)
		draw_rect(Rect2(row.position, Vector2(4.0, row.size.y)), PlayerHud.MARKER_COLOR)
	var x := _rect.position.x
	var base := row.position.y + 16.0
	PlayerHud.draw_label(self, font, Vector2(x + PAD, base), str(index + 1), color, NAME_SIZE)
	PlayerHud.draw_label(self, font, Vector2(x + NAME_X, base), _recipes.label_of(id), color, NAME_SIZE)
	var cost := _recipes.cost_of(id)
	var cursor := x + COST_X
	for material: String in cost:
		PlayerHud.draw_diamond(self, Vector2(cursor + 8.0, base - 6.0), 8.0, _colors[material])
		var text := "%s %d" % [_labels[material], cost[material]]
		PlayerHud.draw_label(self, font, Vector2(cursor + 20.0, base), text, color, NAME_SIZE)
		cursor += 20.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x + 16.0
	var note := PlayerHud.CODE_GREEN
	var line := "ready to build"
	if not lit:
		note = GREY
		line = reason(id, WIDTH - NAME_X - PAD - BUILT_WIDTH)
	PlayerHud.draw_label(self, font, Vector2(x + NAME_X, base + 15.0), line, note, SMALL_SIZE)
	if _recipes.built_count(id) > 0:
		PlayerHud.draw_label(self, font, Vector2(x + PAD, base + 15.0), "built %d" % _recipes.built_count(id),
			PlayerHud.INK, SMALL_SIZE, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - 2.0 * PAD)


## Why `id` cannot be built (locked or missing materials), or "" when it can. Missing materials are listed with where they are
## found; when `max_width` is positive, as many as fit on one line are shown and the rest counted.
func reason(id: String, max_width: float) -> String:
	if not _recipes.is_unlocked(id, _hud.terraform_percent):
		return "unlocks at %d%% terraform" % roundi(_recipes.unlock_percent(id))
	var short := _recipes.missing(id, _carried)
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
