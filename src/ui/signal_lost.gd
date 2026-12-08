class_name SignalLost
extends Control
## Full-screen visor static shown while a suit unit's signal is lost: dark overlay, rolling
## scanlines, noise blocks, a flickering "SIGNAL LOST" and a bar counting down to the next unit.
## Look only; its noise uses its own generator.
##
## Implements: design/game-brief.md (Goal & fail state).

const BACK := Color(0.02, 0.02, 0.03, 0.94)
const SCANLINE := Color(0.5, 0.9, 1.0, 0.06)
const SCANLINE_STEP := 4.0
const ROLL_SPEED := 40.0
const NOISE_BLOCKS := 160
const NOISE_MAX := Vector2(36.0, 3.0)
const BAND_COLOR := Color(0.8, 0.9, 1.0, 0.12)
const TITLE := "SIGNAL LOST"
const TITLE_SIZE := 44
const FLICKER_STEP := 0.07
const FLICKER_DIM := 0.35
const SUB_SIZE := 16
const BAR_WIDTH := 220.0

var _rng := RandomNumberGenerator.new()
var _seconds: float = 1.0
var _left: float = 0.0
var _flicker_clock: float = 0.0
var _title_alpha: float = 1.0
var _title_shift: float = 0.0


func _ready() -> void:
	visible = false


## Shows the static for `seconds`; it hides itself when they run out.
func show_for(seconds: float) -> void:
	_seconds = seconds
	_left = seconds
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	if _left <= 0.0:
		visible = false
		return
	_flicker_clock -= delta
	if _flicker_clock <= 0.0:
		_flicker_clock = FLICKER_STEP
		_title_alpha = FLICKER_DIM if _rng.randf() < 0.25 else 1.0
		_title_shift = _rng.randf_range(-6.0, 6.0) if _rng.randf() < 0.3 else 0.0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	for i in NOISE_BLOCKS:
		var at := Vector2(_rng.randf() * size.x, _rng.randf() * size.y)
		var grey := _rng.randf_range(0.3, 1.0)
		draw_rect(Rect2(at, Vector2(_rng.randf() * NOISE_MAX.x + 1.0, NOISE_MAX.y)), Color(grey, grey, grey, _rng.randf_range(0.1, 0.5)))
	var roll := fposmod((_seconds - _left) * ROLL_SPEED, SCANLINE_STEP)
	var y := roll
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), SCANLINE, 1.0)
		y += SCANLINE_STEP
	var band := fposmod((_seconds - _left) * size.y * 0.6, size.y)
	draw_rect(Rect2(0.0, band, size.x, 18.0), BAND_COLOR)
	var font := ThemeDB.fallback_font
	var center := size * 0.5
	var ink := Color(PlayerHud.REFUSE_RED, _title_alpha)
	PlayerHud.draw_label(self, font, Vector2(_title_shift, center.y), TITLE, ink, TITLE_SIZE,
		HORIZONTAL_ALIGNMENT_CENTER, size.x)
	PlayerHud.draw_label(self, font, Vector2(0.0, center.y + 34.0), "RECONNECTING", PlayerHud.INK,
		SUB_SIZE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var bar := Rect2(center.x - BAR_WIDTH * 0.5, center.y + 50.0, BAR_WIDTH, 6.0)
	draw_rect(bar, PlayerHud.BAR_BACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * (1.0 - _left / _seconds), bar.size.y)), PlayerHud.CODE_GREEN)
