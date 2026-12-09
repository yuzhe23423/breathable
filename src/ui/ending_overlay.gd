class_name EndingOverlay
extends Control
## The ending's screen layer: the bright flash as the visor lifts, the fade to black, system lines
## in the visor's green code style (typed out, with a cursor) and the closing line in plain white.
## Display only; `Ending` sets the fields every frame.
##
## Implements: design/game-brief.md (Features item 11), story 011.

const FLASH := Color(1.0, 0.97, 0.9)
const CODE_SIZE := 22
const FINAL_SIZE := 26
const CODE_Y := 0.24
const CURSOR_BLINK := 0.5

## Flash brightness, 0..1.
var flash: float = 0.0
## Black fade, 0..1.
var black: float = 0.0
## Lines to draw: each `{text, style ("code" or "final"), alpha, chars}`, `chars` the count typed so far.
var lines: Array[Dictionary] = []
## Timeline seconds, for the cursor blink.
var time: float = 0.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(FLASH, flash))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, black))
	var font := ThemeDB.fallback_font
	for line: Dictionary in lines:
		var text: String = line["text"]
		var alpha: float = line["alpha"]
		if line["style"] == "final":
			PlayerHud.draw_label(self, font, Vector2(0.0, size.y * 0.5), text, Color(PlayerHud.INK, alpha), FINAL_SIZE,
				HORIZONTAL_ALIGNMENT_CENTER, size.x)
			continue
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, CODE_SIZE).x
		var at := Vector2(size.x * 0.5 - width * 0.5, size.y * CODE_Y)
		draw_rect(Rect2(at + Vector2(-16.0, -28.0), Vector2(width + 32.0, 40.0)), Color(PlayerHud.PANEL, PlayerHud.PANEL.a * alpha))
		var typed := text.left(int(line["chars"]))
		var cursor := "_" if fposmod(time, CURSOR_BLINK * 2.0) < CURSOR_BLINK else ""
		PlayerHud.draw_label(self, font, at, typed + cursor, Color(PlayerHud.CODE_GREEN, alpha), CODE_SIZE)
