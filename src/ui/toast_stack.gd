class_name ToastStack
extends Control
## Short notes stacked at top centre in the band the HUD leaves free under the compass and the objective
## banner: up to `max_visible` at once, newest at the bottom, each sliding up into its slot and fading out;
## notes beyond that wait their turn. Display only: callers push text.
##
## Implements: design/game-brief.md (Features item 5, Features item 27), stories 005 and 028.

const TOP := 160.0
const PAD := 16.0
const GAP := 6.0
const HEADER_SIZE := 14
const BODY_SIZE := 18
const LINE_HEIGHT := 22.0
const MAX_BODY_LINES := 3
const SLIDE_SECONDS := 0.35
const FADE_SECONDS := 0.45
const SLIDE_DISTANCE := 28.0
const ACCENT := Color("7fe8ff")
const GREY := Color("a89c90")

var _seconds: float = 3.5
var _max_visible: int = 3
var _max_width: float = 560.0
var _queue: Array[Dictionary] = []
var _active: Array[Dictionary] = []
var _area := Rect2()
var _slots: Array[Dictionary] = []


## `seconds` is how long each note stays on screen, `max_visible` how many show at once and `max_width` the
## widest a note's panel may be.
func setup(seconds: float, max_visible: int, max_width: float) -> void:
	_seconds = seconds
	_max_visible = max_visible
	_max_width = max_width


## Queues a note: a small `header` line (may be empty) above the `body` text.
func push(header: String, body: String) -> void:
	_queue.append({"header": header, "body": body})


## Lays the visible notes out top-down in `area` and returns the screen rectangle each covers, its slide-in
## path included. A note that does not fit above the bottom of `area` is not drawn this frame. The HUD calls
## this every frame with its free band; without a call the stack uses a default band at top centre.
func layout(area: Rect2) -> Array[Rect2]:
	_area = area
	_slots.clear()
	var font := ThemeDB.fallback_font
	var width := minf(_max_width, area.size.x)
	var y := area.position.y
	var rects: Array[Rect2] = []
	for note in _active:
		var header: String = note["header"]
		var lines := PlayerHud.wrap_lines(font, note["body"], width - 2.0 * PAD, BODY_SIZE, MAX_BODY_LINES)
		var text_width := font.get_string_size(header, HORIZONTAL_ALIGNMENT_LEFT, -1, HEADER_SIZE).x
		for line in lines:
			text_width = maxf(text_width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_SIZE).x)
		var height := 18.0 + LINE_HEIGHT * lines.size() + (18.0 if header != "" else 0.0)
		var rect := Rect2(area.get_center().x - text_width * 0.5 - PAD, y, text_width + 2.0 * PAD, height)
		if rect.end.y > area.end.y:
			break
		var age: float = note["age"]
		var slide := ease(clampf(age / SLIDE_SECONDS, 0.0, 1.0), 0.3)
		var offset := (1.0 - slide) * SLIDE_DISTANCE
		_slots.append({"rect": rect, "offset": offset, "lines": lines, "header": header,
			"alpha": minf(slide, clampf((_seconds - age) / FADE_SECONDS, 0.0, 1.0))})
		rects.append(Rect2(rect.position, rect.size + Vector2(0.0, offset)))
		y = rect.end.y + GAP
	return rects


func _process(delta: float) -> void:
	for note in _active:
		note["age"] += delta
	_active = _active.filter(func(note: Dictionary) -> bool: return note["age"] < _seconds)
	while _active.size() < _max_visible and not _queue.is_empty():
		var note: Dictionary = _queue.pop_front()
		note["age"] = 0.0
		_active.append(note)
	queue_redraw()


func _draw() -> void:
	if _area.size == Vector2.ZERO:
		layout(Rect2(size.x * 0.5 - _max_width * 0.5, TOP, _max_width, size.y * 0.5 - TOP))
	else:
		layout(_area)
	var font := ThemeDB.fallback_font
	for slot in _slots:
		var alpha: float = slot["alpha"]
		var rect: Rect2 = slot["rect"]
		rect.position.y += slot["offset"]
		draw_rect(rect, Color(PlayerHud.PANEL, PlayerHud.PANEL.a * alpha))
		draw_rect(Rect2(rect.position, Vector2(4.0, rect.size.y)), Color(ACCENT, alpha))
		var y := rect.position.y + 16.0
		if slot["header"] != "":
			PlayerHud.draw_label(self, font, Vector2(rect.position.x + PAD, y), slot["header"], Color(GREY, alpha),
				HEADER_SIZE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, alpha)
			y += 18.0
		for line: String in slot["lines"]:
			PlayerHud.draw_label(self, font, Vector2(rect.position.x + PAD, y + 6.0), line, Color(PlayerHud.INK, alpha),
				BODY_SIZE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, alpha)
			y += LINE_HEIGHT
