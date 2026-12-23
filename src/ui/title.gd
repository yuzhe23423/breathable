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
## The dark behind the name, as black as the loading card's sky, so it only dims the planet there.
const BAND := Color(0.027, 0.02, 0.047, 0.62)
## Where the name's baseline stands, as a share of the screen's height; how far its letters stand apart; how far the dark
## behind it reaches above and below the baseline, and the line under it, in pixels.
const NAME_AT := 0.42
const NAME_SPACING := 16
const BAND_ABOVE := 190.0
const BAND_BELOW := 210.0
const RULE := Vector2(240.0, 3.0)
const RULE_BELOW := 16.0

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


## Draws the game's `text` on the canvas item `item` of a screen of `area` pixels, over a soft dark band, and under it a
## line filled as far as `share` (0..1).
static func draw_name(item: RID, area: Vector2, text: String, share: float) -> void:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.spacing_glyph = NAME_SPACING
	var mid := area.y * NAME_AT
	var clear := Color(BAND, 0.0)
	for edge: float in [mid - BAND_ABOVE, mid + BAND_BELOW]:
		RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([Vector2(0.0, edge), Vector2(area.x, edge),
			Vector2(area.x, mid), Vector2(0.0, mid)]), PackedColorArray([clear, clear, BAND, BAND]))
	font.draw_string_outline(item, Vector2(0.0, mid), text, HORIZONTAL_ALIGNMENT_CENTER, area.x, TITLE_SIZE, 4, PlayerHud.SHADOW)
	font.draw_string(item, Vector2(0.0, mid), text, HORIZONTAL_ALIGNMENT_CENTER, area.x, TITLE_SIZE, PlayerHud.INK)
	var rule := Rect2(Vector2(area.x * 0.5 - RULE.x * 0.5, mid + RULE_BELOW), RULE)
	RenderingServer.canvas_item_add_rect(item, rule, Color(PlayerHud.INK, 0.25))
	RenderingServer.canvas_item_add_rect(item, Rect2(rule.position, Vector2(RULE.x * share, RULE.y)), PlayerHud.MARKER_COLOR)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var mid := size.y * NAME_AT
	draw_name(get_canvas_item(), size, _texts["title"], 1.0)
	PlayerHud.draw_label(self, font, Vector2(0.0, mid + 50.0), _texts["tagline"], Color(PlayerHud.INK, 0.9), LINE_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if fposmod(_angle * float(_cfg["orbit_seconds"]) / TAU, BLINK * 2.0) < BLINK:
		PlayerHud.draw_label(self, font, Vector2(0.0, mid + 84.0), _texts["title_prompt"], PlayerHud.CODE_GREEN,
			LINE_SIZE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
