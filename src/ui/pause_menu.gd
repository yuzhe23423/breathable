class_name PauseMenu
extends Control
## The pause overlay. P (`pause`) or Esc (`release_mouse`) pauses the tree while no build menu or
## terminal panel is open (Esc closes those first); paused, the same keys resume and R (`restart`)
## reloads the crater scene straight into play. Pausing frees the mouse, resuming captures it.
## Runs while the tree is paused.
##
## Implements: story 011.

const TITLE_SIZE := 44
const LINE_SIZE := 18
const DIM := Color(0.02, 0.02, 0.03, 0.6)

## False while pausing is not allowed (title, ending, results).
var enabled: bool = false

var _texts: Dictionary
var _player: Player


## `texts` is the parsed ending.json.
func setup(texts: Dictionary, player: Player) -> void:
	_texts = texts
	_player = player
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


## Pauses or resumes the game.
func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_player.capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	var toggle := event.is_action_pressed(&"pause") or event.is_action_pressed(&"release_mouse")
	if get_tree().paused:
		if toggle:
			set_paused(false)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"restart"):
			get_viewport().set_input_as_handled()
			get_tree().paused = false
			Title.next_load = Title.Load.PLAY
			get_tree().reload_current_scene()
	elif toggle and not _player.build_menu.is_open and not _player.terminal_panel.is_open:
		set_paused(true)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM)
	var font := ThemeDB.fallback_font
	var mid := size.y * 0.45
	PlayerHud.draw_label(self, font, Vector2(0.0, mid), _texts["paused"], PlayerHud.INK, TITLE_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, size.x)
	PlayerHud.draw_label(self, font, Vector2(0.0, mid + 44.0), _texts["pause_resume"], PlayerHud.CODE_GREEN, LINE_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, size.x)
	PlayerHud.draw_label(self, font, Vector2(0.0, mid + 72.0), _texts["pause_restart"], PlayerHud.CODE_GREEN, LINE_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, size.x)
