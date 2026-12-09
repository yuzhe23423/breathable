class_name Results
extends Control
## The results screen after the ending's fade: clues caught out of the total, the unit number and
## the time played, over black. Enter (`confirm`) reloads the crater scene at the title.
##
## Implements: design/game-brief.md (Hooks, Features item 11), story 011.

const HEAD_SIZE := 30
const LINE_SIZE := 20
const BLINK := 0.6

var _lines: Array[String] = []
var _texts: Dictionary
var _clock: float = 0.0


## `texts` is the parsed ending.json; the rest are the run's figures.
func setup(texts: Dictionary, caught: int, total: int, unit: int, seconds: float) -> void:
	_texts = texts
	var whole := floori(seconds)
	_lines = [
		String(texts["clues_format"]).format({"caught": caught, "total": total}),
		String(texts["unit_format"]).format({"unit": "%02d" % unit}),
		String(texts["time_format"]).format({"minutes": whole / 60, "seconds": "%02d" % (whole % 60)}),
	]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"confirm"):
		get_viewport().set_input_as_handled()
		Title.next_load = Title.Load.TITLE
		get_tree().reload_current_scene()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var font := ThemeDB.fallback_font
	var y := size.y * 0.3
	PlayerHud.draw_label(self, font, Vector2(0.0, y), _texts["results_title"], PlayerHud.MARKER_COLOR, HEAD_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, size.x)
	y += 60.0
	for line in _lines:
		PlayerHud.draw_label(self, font, Vector2(0.0, y), line, PlayerHud.INK, LINE_SIZE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		y += 36.0
	if fposmod(_clock, BLINK * 2.0) < BLINK:
		PlayerHud.draw_label(self, font, Vector2(0.0, y + 30.0), _texts["results_prompt"], PlayerHud.CODE_GREEN, LINE_SIZE,
			HORIZONTAL_ALIGNMENT_CENTER, size.x)
