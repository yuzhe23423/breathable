class_name Title
extends Control
## The title screen: "BREATHABLE", a short line and a blinking "Press Enter to begin" over a slow
## orbit of the crater. Runs while the tree is paused; Enter (`confirm`) removes it and its camera
## and emits `started`. Also holds what the next load of the crater scene should open with.
##
## Implements: design/game-brief.md (Pitch), story 011.

## Emitted when the player presses Enter to begin.
signal started

## How the crater scene opens on its next load.
enum Load {
	LAUNCH, ## First load: launch args decide (no args or `--title` shows the title).
	TITLE, ## Back from the results screen: the title, ignoring launch args.
	PLAY, ## Restart from pause: straight into play, ignoring launch args.
}

const TITLE_SIZE := 64
const LINE_SIZE := 18
const BLINK := 0.6
const BAND := Color(0.05, 0.03, 0.02, 0.55)

## Set before reloading the crater scene; the crater reads it once and resets it to `LAUNCH`.
static var next_load: Load = Load.LAUNCH
## Launch arguments the next crater load reads in place of the command line's (tests that need start-up arguments);
## the crater reads them once and clears them.
static var next_args := PackedStringArray()

var _cfg: Dictionary
var _texts: Dictionary
var _camera := Camera3D.new()
var _angle: float = 0.0


## `cfg` is the `title` tuning block, `texts` the parsed ending.json; the orbit camera is added
## to `world` and made current.
func setup(cfg: Dictionary, texts: Dictionary, world: Node3D) -> void:
	_cfg = cfg
	_texts = texts
	process_mode = Node.PROCESS_MODE_ALWAYS
	_camera.process_mode = Node.PROCESS_MODE_ALWAYS
	_camera.far = 600.0
	world.add_child(_camera)
	_camera.make_current()
	_orbit()


func _process(delta: float) -> void:
	_angle += TAU * delta / float(_cfg["orbit_seconds"])
	_orbit()
	queue_redraw()


func _orbit() -> void:
	var radius: float = _cfg["orbit_radius"]
	_camera.position = Vector3(sin(_angle) * radius, float(_cfg["orbit_height"]), cos(_angle) * radius)
	_camera.look_at(Vector3.UP * float(_cfg["look_height"]))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"confirm"):
		get_viewport().set_input_as_handled()
		_camera.queue_free()
		queue_free()
		started.emit()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var mid := size.y * 0.42
	draw_rect(Rect2(0.0, mid - 90.0, size.x, 190.0), BAND)
	PlayerHud.draw_label(self, font, Vector2(0.0, mid), _texts["title"], PlayerHud.INK, TITLE_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, size.x)
	draw_rect(Rect2(size.x * 0.5 - 120.0, mid + 16.0, 240.0, 3.0), PlayerHud.MARKER_COLOR)
	PlayerHud.draw_label(self, font, Vector2(0.0, mid + 50.0), _texts["tagline"], ToastStack.GREY, LINE_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if fposmod(_angle * float(_cfg["orbit_seconds"]) / TAU, BLINK * 2.0) < BLINK:
		PlayerHud.draw_label(self, font, Vector2(0.0, mid + 84.0), _texts["title_prompt"], PlayerHud.CODE_GREEN,
			LINE_SIZE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
