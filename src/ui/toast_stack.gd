class_name ToastStack
extends Control
## Short notes that slide in at top centre under the compass, one at a time; notes that arrive
## while one is showing wait their turn. Display only: callers push text.
##
## Implements: design/game-brief.md (Features item 5), story 005.

const TOP := 160.0
const PAD := 16.0
const HEADER_SIZE := 14
const BODY_SIZE := 18
const SLIDE_SECONDS := 0.35
const FADE_SECONDS := 0.45
const SLIDE_DISTANCE := 28.0
const ACCENT := Color("7fe8ff")
const GREY := Color("a89c90")
const MAX_WIDTH := 760.0

var _seconds: float = 3.5
var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _age: float = 0.0


## `seconds` is how long each note stays on screen.
func setup(seconds: float) -> void:
	_seconds = seconds


## Queues a note: a small `header` line (may be empty) above the `body` text.
func push(header: String, body: String) -> void:
	_queue.append({"header": header, "body": body})


func _process(delta: float) -> void:
	if _current.is_empty():
		if _queue.is_empty():
			return
		_current = _queue.pop_front()
		_age = 0.0
	_age += delta
	if _age >= _seconds:
		_current = {}
	modulate.a = minf(ease(clampf(_age / SLIDE_SECONDS, 0.0, 1.0), 0.3), clampf((_seconds - _age) / FADE_SECONDS, 0.0, 1.0))
	queue_redraw()


func _draw() -> void:
	if _current.is_empty():
		return
	var slide := ease(clampf(_age / SLIDE_SECONDS, 0.0, 1.0), 0.3)
	var font := ThemeDB.fallback_font
	var header: String = _current["header"]
	var body: String = _current["body"]
	var width := minf(font.get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_SIZE).x, MAX_WIDTH)
	var height := 40.0 + (18.0 if header != "" else 0.0)
	var rect := Rect2(size.x * 0.5 - width * 0.5 - PAD, TOP - (1.0 - slide) * SLIDE_DISTANCE, width + 2.0 * PAD, height)
	draw_rect(rect, PlayerHud.PANEL)
	draw_rect(Rect2(rect.position, Vector2(4.0, rect.size.y)), ACCENT)
	var y := rect.position.y + 16.0
	if header != "":
		PlayerHud.draw_label(self, font, Vector2(rect.position.x + PAD, y), header, GREY, HEADER_SIZE)
		y += 18.0
	PlayerHud.draw_label(self, font, Vector2(rect.position.x + PAD, y + 6.0), body, PlayerHud.INK, BODY_SIZE,
		HORIZONTAL_ALIGNMENT_LEFT, MAX_WIDTH)
