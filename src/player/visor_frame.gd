class_name VisorFrame
extends Control
## Scuffed-glass visor border over the view. Drawn once (and again only if the window is
## resized), never per frame; the scuffs use their own fixed-seed generator.
##
## Implements: design/game-brief.md (Look and references: the visor).

const TOP := 36.0
const SIDE := 36.0
const BOTTOM := 44.0
const CHAMFER := 40.0
const FRAME := Color(0.03, 0.03, 0.04, 0.82)
const EDGE := Color(0.7, 0.85, 0.9, 0.55)
const GLARE := Color(1.0, 1.0, 1.0, 0.05)
const SCUFF_COUNT := 70
const SCUFF_SEED := 11


## The eight corners of the visor's inner opening for a view of `view_size`, clockwise from the top left.
static func ring_points(view_size: Vector2) -> PackedVector2Array:
	var w := view_size.x
	var h := view_size.y
	return PackedVector2Array([
		Vector2(SIDE + CHAMFER, TOP), Vector2(w - SIDE - CHAMFER, TOP),
		Vector2(w - SIDE, TOP + CHAMFER), Vector2(w - SIDE, h - BOTTOM - CHAMFER),
		Vector2(w - SIDE - CHAMFER, h - BOTTOM), Vector2(SIDE + CHAMFER, h - BOTTOM),
		Vector2(SIDE, h - BOTTOM - CHAMFER), Vector2(SIDE, TOP + CHAMFER)])


func _draw() -> void:
	var w := size.x
	var h := size.y
	var o := [Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)]
	var ring := ring_points(size)
	# Each outer corner owns the triangle to its two neighbouring ring points; each side a quad.
	var pieces: Array[PackedVector2Array] = []
	for i in 4:
		var next := (i + 1) % 4
		pieces.append(PackedVector2Array([o[i], o[next], ring[i * 2 + 1], ring[i * 2]]))
		pieces.append(PackedVector2Array([o[next], ring[(i * 2 + 2) % 8], ring[i * 2 + 1]]))
	for piece in pieces:
		draw_colored_polygon(piece, FRAME)
	draw_polyline(ring + PackedVector2Array([ring[0]]), EDGE, 2.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(w * 0.12, TOP), Vector2(w * 0.2, TOP), Vector2(w * 0.08, h * 0.5), Vector2(w * 0.05, h * 0.5)]), GLARE)
	var rng := RandomNumberGenerator.new()
	rng.seed = SCUFF_SEED
	for i in SCUFF_COUNT:
		var from := Vector2(rng.randf() * w, rng.randf() * h)
		var to := from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8.0, 45.0)
		draw_line(from, to, Color(1.0, 1.0, 1.0, rng.randf_range(0.06, 0.2)), 1.0)
