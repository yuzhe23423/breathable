class_name TerminalPanel
extends Control
## The habitat terminal's log panel: four entries that unlock at set terraform percentages, the
## locked ones showing what is required. E or Esc closes it; Esc is consumed so it does not
## release the mouse. Display only; `Player` opens it.
##
## Implements: design/game-brief.md (Hooks), story 005.

const WIDTH := 760.0
const TOP := 106.0
const PAD := 16.0
const HEADER_HEIGHT := 40.0
const ENTRY_HEIGHT := 112.0
const FOOTER_HEIGHT := 14.0
const TITLE_SIZE := 18
const BODY_SIZE := 15
const PANEL := Color(0.08, 0.05, 0.04, 0.9)
const GREY := Color("a89c90")
const ACCENT := Color("7fe8ff")

## True while the panel is showing.
var is_open: bool = false

var _hud: PlayerHud
var _title: String
var _locked_format: String
var _entries: Array = []
var _rect: Rect2


## `logs` is the parsed terminal_logs.json; the HUD supplies the live terraform percent.
func setup(logs: Dictionary, hud: PlayerHud) -> void:
	_hud = hud
	_title = logs["title"]
	_locked_format = logs["locked_format"]
	_entries = logs["entries"]
	_rect = Rect2(Vector2(0.0, TOP), Vector2(WIDTH, HEADER_HEIGHT + ENTRY_HEIGHT * _entries.size() + FOOTER_HEIGHT))


## Opens or closes the panel.
func set_open(open: bool) -> void:
	is_open = open
	_hud.set_build_menu_open(open)
	if open:
		_rect.position.x = (size.x - WIDTH) * 0.5
		_hud.build_menu_rect = _rect
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"release_mouse"):
		set_open(false)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"build_menu"):
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if is_open:
		queue_redraw()


func _draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	draw_rect(_rect, PANEL)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 26.0), _title, PlayerHud.INK, TITLE_SIZE)
	PlayerHud.draw_label(self, font, _rect.position + Vector2(PAD, 25.0), "E / Esc close", GREY, BODY_SIZE,
		HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - 2.0 * PAD)
	for i in _entries.size():
		var entry: Dictionary = _entries[i]
		var top := _rect.position.y + HEADER_HEIGHT + i * ENTRY_HEIGHT
		var open := _hud.terraform_percent >= float(entry["percent"])
		draw_line(Vector2(_rect.position.x + PAD, top), Vector2(_rect.end.x - PAD, top), GREY, 1.0)
		if open:
			PlayerHud.draw_label(self, font, Vector2(_rect.position.x + PAD, top + 26.0), entry["title"], ACCENT, TITLE_SIZE)
			draw_multiline_string(font, Vector2(_rect.position.x + PAD, top + 50.0), entry["text"],
				HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 2.0 * PAD, BODY_SIZE, 3, PlayerHud.INK)
		else:
			PlayerHud.draw_label(self, font, Vector2(_rect.position.x + PAD, top + 26.0),
				_locked_format % int(entry["percent"]), GREY, TITLE_SIZE)
