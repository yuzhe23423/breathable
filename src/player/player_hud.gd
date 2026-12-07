class_name PlayerHud
extends Control
## Minimal first-person overlay: aiming ticks, carried counts, and the screen marker
## that points at a world target (the first ice outcrop). Needs and the visor are story 002.
##
## Implements: design/game-brief.md (First minute: marker, carried counts).

const MARGIN := 48.0
const TEXT_SIZE := 18
const INK := Color("fff1dc")
const SHADOW := Color(0.1, 0.05, 0.03, 0.8)
const PANEL := Color(0.08, 0.05, 0.04, 0.6)
const MARKER_COLOR := Color("ff9a3c")
const MARKER_SIZE := 11.0

## World node the marker points at; no marker is drawn once it is freed.
var marker_target: Node3D
## Text shown beside the marker distance.
var marker_label: String = ""
## Camera used to project the marker.
var camera: Camera3D

var _order: Array[String] = []
var _labels: Dictionary = {}
var _colors: Dictionary = {}
var _counts: Dictionary = {}


## Takes the deposit type table so counts show each material's name and colour.
func setup(types: Dictionary) -> void:
	for type: String in types:
		_order.append(type)
		_labels[type] = types[type]["label"]
		_colors[type] = Color(types[type]["color"])
		_counts[type] = 0


## Updates one carried count.
func set_count(type: String, count: int) -> void:
	_counts[type] = count


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var center := size * 0.5
	for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(center + dir * 6.0, center + dir * 12.0, SHADOW, 4.0)
		draw_line(center + dir * 6.0, center + dir * 12.0, INK, 2.0)
	var panel_pos := Vector2(MARGIN - 16.0, MARGIN - 26.0)
	draw_rect(Rect2(panel_pos, Vector2(170.0, 28.0 * _order.size() + 14.0)), PANEL)
	var y := MARGIN
	for type in _order:
		_draw_diamond(Vector2(MARGIN, y - 6.0), 9.0, _colors[type])
		var text := "%s  %d" % [_labels[type], _counts[type]]
		draw_string_outline(font, Vector2(MARGIN + 18.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, 4, SHADOW)
		draw_string(font, Vector2(MARGIN + 18.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, INK)
		y += 28.0
	if is_instance_valid(marker_target) and camera != null:
		_draw_marker(font)


func _draw_marker(font: Font) -> void:
	var world := marker_target.global_position + Vector3.UP * 5.0
	var screen := camera.unproject_position(world)
	var center := size * 0.5
	if camera.is_position_behind(world):
		screen = center - (screen - center)
	screen = screen.clamp(Vector2(MARGIN, MARGIN), size - Vector2(MARGIN, MARGIN))
	_draw_diamond(screen, MARKER_SIZE, MARKER_COLOR)
	var meters := camera.global_position.distance_to(marker_target.global_position)
	var text := "%s  %d m" % [marker_label, roundi(meters)]
	var at := screen + Vector2(-60.0, MARKER_SIZE + 22.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120.0, TEXT_SIZE, 4, SHADOW)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120.0, TEXT_SIZE, INK)


func _draw_diamond(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([
		at + Vector2(0.0, -radius), at + Vector2(radius * 0.7, 0.0),
		at + Vector2(0.0, radius), at + Vector2(-radius * 0.7, 0.0)])
	draw_colored_polygon(points, color)
	draw_polyline(points + PackedVector2Array([points[0]]), SHADOW, 2.0)
