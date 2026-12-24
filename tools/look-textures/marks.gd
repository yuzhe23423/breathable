extends SceneTree
## Draws the printed and engraved marks machines carry (data plates, dials, warning signs, solar cells, screens), two slices of
## the skins `MachineSkins` lists. It draws, so it needs a window:
##   godot --path . --script tools/look-textures/marks.gd -- <folder>      (writes marks_a.png, marks_n.png and the same of
## marksb there; the canvas of the seams is cut from the canvas_a.png that skins.c has left there)
## Where each mark lies is `CELLS` on the first sheet and `CELLS_B` on the second, which machine_kit.gd reads.

const SIDE := 1024
## Each mark's place on the sheet, in pixels.
const CELLS := {
	"plate_smelter": Rect2i(0, 0, 256, 176), "plate_shelter": Rect2i(256, 0, 256, 176),
	"plate_heater": Rect2i(512, 0, 256, 176), "plate_o2gen": Rect2i(768, 0, 256, 176),
	"dial": Rect2i(0, 176, 192, 192), "hot": Rect2i(192, 176, 192, 192), "volts": Rect2i(384, 176, 192, 192),
	"cell": Rect2i(576, 176, 192, 192), "oxygen": Rect2i(768, 176, 256, 128), "code": Rect2i(768, 304, 256, 64),
	"stripes": Rect2i(0, 368, 512, 64), "small_a": Rect2i(512, 368, 256, 96), "small_b": Rect2i(768, 368, 256, 96),
	"airlock": Rect2i(0, 432, 512, 96), "dial_b": Rect2i(512, 464, 192, 192), "lift": Rect2i(704, 464, 160, 160),
	"seam": Rect2i(0, 528, 512, 64), "tube": Rect2i(0, 592, 512, 32),
	"window": Rect2i(0, 656, 256, 256), "pane": Rect2i(768, 656, 256, 256), "screen_a": Rect2i(256, 656, 256, 192), "screen_b": Rect2i(512, 656, 256, 192),
}
const CELLS_B := {
	"cell_mono": Rect2i(0, 0, 384, 176),
	"plate_battery": Rect2i(0, 352, 192, 128), "plate_melter": Rect2i(192, 352, 192, 128), "plate_co2x": Rect2i(384, 352, 192, 82),
	"plate_fabricator": Rect2i(576, 352, 192, 128), "plate_mirror": Rect2i(768, 352, 192, 96),
	"plate_seeder": Rect2i(0, 480, 192, 100), "plate_pole": Rect2i(192, 480, 192, 128), "plate_power": Rect2i(384, 480, 192, 128),
	"plate_sabatier": Rect2i(576, 480, 192, 128), "plate_processor": Rect2i(768, 480, 192, 128),
	"plate_solar": Rect2i(0, 608, 192, 128), "plate_assembler": Rect2i(192, 608, 192, 128), "plate_printer": Rect2i(384, 608, 192, 128),
	"plate_bioreactor": Rect2i(576, 608, 192, 128), "plate_atmo": Rect2i(768, 608, 192, 128),
	"plate_greenhouse": Rect2i(0, 736, 192, 128), "plate_nursery": Rect2i(192, 736, 192, 128), "plate_locker": Rect2i(384, 736, 192, 128),
	"plate_cradle": Rect2i(576, 736, 192, 128), "plate_pad": Rect2i(768, 736, 192, 128),
	"label": Rect2i(0, 176, 256, 144), "mesh": Rect2i(256, 176, 128, 64), "blank": Rect2i(960, 352, 64, 128),
	"map": Rect2i(384, 0, 480, 344), "graph": Rect2i(864, 0, 160, 116), "keys": Rect2i(0, 864, 400, 136), "leds": Rect2i(0, 320, 256, 32),
}
## A white height means this many pixels (millimetres) of relief.
const RELIEF := 2.2
## The canvas skin's repeat, in pixels of this sheet.
const CANVAS_TILE := 384.0
const INK := Color("d9d4c8")
const PLATE := Color("23211f")


class Sheet:
	extends Control
	var finish := false
	# Draws only what stands proud, white the highest.
	var height := false
	# Draws the second sheet.
	var second := false
	var font: Font
	var canvas: Texture2D
	var _land: Texture2D

	# `color` when the colours are drawn; how rough and how metal when the finish is.
	func ink(color: Color, rough: float, metal: float) -> Color:
		return Color(0.502, 0.502, rough, 1.0) if finish and metal < 0.0 else (Color(rough, metal, 0.0) if finish else color)

	func say(text: String, at: Vector2, size: int, color: Color, rough := 0.55, metal := 0.0, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		draw_string(font, at, text, align, width, size, ink(color, rough, metal))

	func box(r: Rect2, color: Color, rough: float, metal: float) -> void:
		draw_rect(r, ink(color, rough, metal))

	func data_plate(cell: Rect2, title: String, lines: Array, right: Array) -> void:
		box(cell, Color("8d8a84"), 0.42, 0.9)
		box(cell.grow(-7.0), PLATE, 0.50, 0.25)
		var x := cell.position.x + 20.0
		var y := cell.position.y + 40.0
		say(title, Vector2(x, y), 25, INK)
		box(Rect2(x, y + 9.0, cell.size.x - 40.0, 2.5), INK, 0.55, 0.0)
		for k in lines.size():
			say(lines[k], Vector2(x, y + 36.0 + k * 25.0), 18, INK)
			var tall := y + 22.0 + k * 25.0
			box(Rect2(cell.end.x - 108.0, tall, 88.0, 18.0), Color("a9a59b"), 0.45, 0.6)
			say(right[k], Vector2(cell.end.x - 102.0, tall + 15.0), 16, Color("1d1b19"), 0.6, 0.0)
		for corner: Vector2 in [Vector2(13, 13), Vector2(cell.size.x - 13, 13), Vector2(13, cell.size.y - 13), Vector2(cell.size.x - 13, cell.size.y - 13)]:
			draw_circle(cell.position + corner, 4.5, ink(Color("a7a39b"), 0.35, 0.95))
			draw_circle(cell.position + corner, 1.8, ink(Color("2a2826"), 0.7, 0.2))

	func dial(cell: Rect2, turn: float, unit: String) -> void:
		var c := cell.get_center()
		var r := cell.size.x * 0.5
		box(cell, Color("6d6963"), 0.35, 0.95)
		draw_circle(c, r - 4.0, ink(Color("d6d2c4"), 0.30, 0.0))
		draw_arc(c, r * 0.72, deg_to_rad(330.0), deg_to_rad(405.0), 24, ink(Color("a8261a"), 0.3, 0.0), 9.0, true)
		for k in 28:
			var a := deg_to_rad(135.0 + 270.0 * k / 27.0)
			var big := k % 3 == 0
			draw_line(c + Vector2.from_angle(a) * (r * (0.62 if big else 0.70)), c + Vector2.from_angle(a) * (r * 0.80), ink(Color("1c1a18"), 0.3, 0.0), 4.0 if big else 2.0, true)
		for k in 4:
			var a := deg_to_rad(135.0 + 90.0 * k)
			say(str(k * 2), c + Vector2.from_angle(a) * r * 0.46 + Vector2(-20, 8), 24, Color("1c1a18"), 0.3, 0.0, 40.0, HORIZONTAL_ALIGNMENT_CENTER)
		say(unit, c + Vector2(-40, 50), 19, Color("1c1a18"), 0.3, 0.0, 80.0, HORIZONTAL_ALIGNMENT_CENTER)
		var hand := Vector2.from_angle(deg_to_rad(135.0 + 270.0 * turn))
		draw_line(c - hand * r * 0.18, c + hand * r * 0.68, ink(Color("8f1d12"), 0.3, 0.0), 6.0, true)
		draw_circle(c, 11.0, ink(Color("1c1a18"), 0.3, 0.3))

	func triangle(cell: Rect2) -> PackedVector2Array:
		var c := cell.get_center() + Vector2(0, 16)
		var r := cell.size.x * 0.44
		return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.88, r * 0.52), c + Vector2(-r * 0.88, r * 0.52)])

	func warning(cell: Rect2) -> Vector2:
		box(cell, Color("c58a1c"), 0.5, 0.0)
		var t := triangle(cell)
		t.append(t[0])
		draw_polyline(t, ink(Color("16130f"), 0.5, 0.0), 11.0, true)
		return cell.get_center() + Vector2(0, 14)

	func _cell(id: String) -> Rect2:
		return Rect2((CELLS_B if second else CELLS)[id] as Rect2i)

	# A plate of bare metal with its lettering engraved and filled dark, drawn at three quarters of the size it is laid out.
	func small_plate(id: String, title: String, lines: Array, right: Array, metal := Color("aaa8a2")) -> void:
		draw_set_transform(_cell(id).position, 0.0, Vector2(0.75, 0.728))
		var dark := metal.darkened(0.80)
		box(Rect2(0, 0, 256, 176), metal, 0.46, 0.45)
		if not finish:
			var rng := RandomNumberGenerator.new()
			rng.seed = id.hash()
			for k in 70:
				var rim := Vector2(rng.randf() * 256.0, rng.randf() * 176.0)
				rim[k % 2] = (0.0 if rng.randf() < 0.5 else [256.0, 176.0][k % 2]) + rng.randf_range(-10.0, 10.0)
				draw_circle(rim, rng.randf_range(10.0, 34.0), Color(0.16, 0.12, 0.09, 0.035))
			for k in 46:
				draw_circle(Vector2(rng.randf() * 256.0, rng.randf() * 176.0), rng.randf_range(0.6, 2.2), Color(0.12, 0.10, 0.08, rng.randf_range(0.15, 0.5)))
		say(title, Vector2(28, 41), 25, dark, 0.6, 0.0, 200.0, HORIZONTAL_ALIGNMENT_CENTER)
		for k in lines.size():
			var y := 55.0 + k * 26.0
			say(lines[k], Vector2(24, y + 17.0), 18, dark, 0.6)
			box(Rect2(118, y, 116, 21), dark, 0.6, 0.0)
			box(Rect2(119.5, y + 1.5, 113, 18), metal.darkened(0.16), 0.46, 0.45)
			say(right[k], Vector2(126, y + 16.5), 16, dark, 0.6, 0.0)
		for corner: Vector2 in [Vector2(13, 13), Vector2(243, 13), Vector2(13, 163), Vector2(243, 163)]:
			draw_circle(corner, 8.5, ink(dark, 0.7, 0.0), true, -1.0, true)
			draw_circle(corner, 7.0, ink(Color("c9c6bf"), 0.36, 0.7), true, -1.0, true)
			draw_circle(corner, 3.0, ink(Color("1a1816"), 0.7, 0.2), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)

	# A low plate: its title over two rows of two. With a `field` the plate is printed in that colour round its bare lettering.
	func low_plate(id: String, title: String, pairs: Array, metal := Color("aaa8a2"), field := Color.TRANSPARENT) -> void:
		var cell := _cell(id)
		var s := cell.size.y / 108.0
		var wide := cell.size.x / s
		draw_set_transform(cell.position, 0.0, Vector2(s, s))
		var letters := metal if field.a > 0.0 else metal.darkened(0.80)
		box(Rect2(0, 0, wide, 108), metal, 0.44, 0.45)
		if field.a > 0.0:
			box(Rect2(4, 4, wide - 8.0, 100), field, 0.52, 0.1)
		elif not finish:
			var rng := RandomNumberGenerator.new()
			rng.seed = id.hash()
			for k in 50:
				var rim := Vector2(rng.randf() * wide, rng.randf() * 108.0)
				rim[k % 2] = (0.0 if rng.randf() < 0.5 else [wide, 108.0][k % 2]) + rng.randf_range(-8.0, 8.0)
				draw_circle(rim, rng.randf_range(8.0, 26.0), Color(0.16, 0.12, 0.09, 0.04))
		say(title, Vector2(26, 34), 24, letters, 0.5, 0.0, wide - 52.0, HORIZONTAL_ALIGNMENT_CENTER)
		box(Rect2(26, 43, wide - 52.0, 2), letters, 0.5, 0.0)
		for k in 4:
			var at := Vector2(20.0 + (k % 2) * (wide - 26.0) * 0.5, 64.0 + (k / 2) * 22.0)
			say(pairs[k][0], at, 12, letters, 0.5)
			say(pairs[k][1], at + Vector2(44, 0), 14, letters, 0.5)
		for corner: Vector2 in [Vector2(12, 12), Vector2(wide - 12.0, 12), Vector2(12, 96), Vector2(wide - 12.0, 96)]:
			draw_circle(corner, 7.0, ink(Color("1d1b19"), 0.7, 0.0), true, -1.0, true)
			draw_circle(corner, 5.8, ink(Color("c9c6bf"), 0.36, 0.7), true, -1.0, true)
			draw_circle(corner, 2.4, ink(Color("1a1816"), 0.7, 0.2), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)

	# The land round the base seen from above: height lines and craters, a grid, the base and the ways from it.
	func map(cell: Rect2) -> void:
		box(cell, Color("031417"), 0.10, 0.0)
		if finish:
			return
		var wide := int(cell.size.x)
		var tall := int(cell.size.y)
		var noise := FastNoiseLite.new()
		noise.seed = 7
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.0052
		noise.fractal_octaves = 4
		var high := PackedFloat32Array()
		for y in tall + 1:
			for x in wide + 1:
				var h := 0.5 + 0.55 * noise.get_noise_2d(x, y)
				h += 0.34 * smoothstep(0.52, 0.60, h)
				for c: Array in [[Vector2(116, 92), 44.0], [Vector2(372, 262), 58.0], [Vector2(420, 74), 22.0], [Vector2(214, 288), 17.0], [Vector2(300, 60), 12.0]]:
					var d := Vector2(x, y).distance_to(c[0]) / float(c[1])
					if d < 1.9:
						h += (-0.34 * smoothstep(1.0, 0.25, d) + 0.17 * exp(-pow((d - 1.0) / 0.20, 2.0))) * minf(1.0, float(c[1]) / 34.0)
				high.append(h)
		var land := Image.create(wide, tall, false, Image.FORMAT_RGB8)
		for y in tall:
			for x in wide:
				var h := high[y * (wide + 1) + x]
				var dx := high[y * (wide + 1) + x + 1] - h
				var dy := high[(y + 1) * (wide + 1) + x] - h
				var steep := sqrt(dx * dx + dy * dy)
				var line := 0.0
				for q: Vector2 in [Vector2(16.0, 0.42), Vector2(4.0, 0.80)]:
					line = maxf(line, q.y * (1.0 - smoothstep(0.35, 1.25, absf(fposmod(h * q.x + 0.5, 1.0) - 0.5) / maxf(steep * q.x, 0.004))))
				var c := Color("0a4248").lerp(Color("137b80"), clampf(h, 0.0, 1.0)) * clampf(0.86 + (dx + dy) * 16.0, 0.45, 1.7)
				c = c.lerp(Color("35dfe2"), clampf(line + 9.0 * maxf(steep - 0.012, 0.0), 0.0, 0.92))
				land.set_pixel(x, y, Color(c.r, c.g, c.b))
		_land = ImageTexture.create_from_image(land)
		draw_texture(_land, cell.position)
		var pale := Color("a8fbfa")
		var red := Color("ff6a52")
		for k in range(1, 6):
			draw_rect(Rect2(cell.position + Vector2(k * 80.0, 14), Vector2(1, cell.size.y - 28.0)), Color(pale, 0.16))
			say("%02d" % (k * 2 + 10), cell.position + Vector2(k * 80.0 + 4.0, 27), 12, Color(pale, 0.75))
		for k in range(1, 5):
			draw_rect(Rect2(cell.position + Vector2(14, k * 70.0), Vector2(cell.size.x - 28.0, 1)), Color(pale, 0.16))
			say("%02d" % (48 - k * 2), cell.position + Vector2(17, k * 70.0 - 4.0), 12, Color(pale, 0.75))
		var home := cell.position + Vector2(246, 168)
		for way: Array in [[Vector2(116, 92), Vector2(190, 118)], [Vector2(372, 262), Vector2(300, 236)], [Vector2(420, 74), Vector2(330, 110)]]:
			var last := home
			for k in range(1, 25):
				var t := k / 24.0
				var next := home.lerp(cell.position + (way[1] as Vector2), t).lerp((cell.position + (way[1] as Vector2)).lerp(cell.position + (way[0] as Vector2), t), t)
				if k % 2 == 1:
					draw_line(last, next, Color(pale, 0.9), 1.6, true)
				last = next
			draw_circle(last, 3.4, red, true, -1.0, true)
			draw_arc(last, 8.0, 0.0, TAU, 20, red, 1.6, true)
		draw_arc(home, 30.0, 0.0, TAU, 40, Color(pale, 0.55), 1.2, true)
		draw_arc(home, 15.0, 0.0, TAU, 32, pale, 1.8, true)
		draw_colored_polygon(PackedVector2Array([home + Vector2(0, -8), home + Vector2(8, 0), home + Vector2(0, 8), home + Vector2(-8, 0)]), Color.WHITE)
		var frame := cell.grow(-9.0)
		draw_rect(frame, Color(pale, 0.7), false, 1.4)
		for k in 4:
			var at := frame.position + Vector2(frame.size.x * (k % 2), frame.size.y * (k / 2))
			var to := Vector2(1.0 - 2.0 * (k % 2), 1.0 - 2.0 * (k / 2))
			draw_line(at, at + Vector2(16.0 * to.x, 0), pale, 3.0)
			draw_line(at, at + Vector2(0, 16.0 * to.y), pale, 3.0)
		var scale := frame.position + Vector2(24, frame.size.y - 22.0)
		draw_rect(Rect2(scale - Vector2(8, 18), Vector2(136, 30)), Color(0.0, 0.10, 0.11, 0.8))
		for k in 4:
			draw_rect(Rect2(scale + Vector2(k * 26.0, 2), Vector2(26, 5)), pale if k % 2 == 0 else Color("0b4a50"))
		say("0", scale + Vector2(-3, -3), 12, pale)
		say("2 km", scale + Vector2(92, -3), 12, pale)

	# A growth curve on a lit screen.
	func graph(cell: Rect2) -> void:
		box(cell, Color("0f7f8a"), 0.12, 0.0)
		if finish:
			return
		for k in 12:
			draw_rect(cell.grow(-2.0 * k), Color(0.30, 0.95, 0.98, 0.05))
		var pale := Color("d9ffff")
		var foot := cell.position + Vector2(18, 96)
		draw_rect(Rect2(foot - Vector2(3, 78), Vector2(4, 82)), pale)
		draw_rect(Rect2(foot, Vector2(84, 4)), pale)
		var line := PackedVector2Array()
		for q: Vector2 in [Vector2(8, 22), Vector2(15, 48), Vector2(21, 26), Vector2(27, 40), Vector2(34, 24), Vector2(41, 40), Vector2(47, 32), Vector2(54, 50), Vector2(60, 44), Vector2(68, 62), Vector2(75, 60), Vector2(82, 76)]:
			line.append(foot + q * Vector2(1, -1))
		draw_polyline(line, pale, 3.6, true)
		for k in 3:
			draw_rect(Rect2(cell.position + Vector2(108, 16 + k * 14.0), Vector2([38.0, 30.0, 35.0][k], 7)), pale)
		say("87 %", cell.position + Vector2(106, 98), 19, pale)

	# A keyboard of five rows, fifteen keys wide.
	func keys(cell: Rect2) -> void:
		if not height:
			box(cell, Color("121416"), 0.62, 0.0)
		var unit := (cell.size - Vector2(4, 4)) / Vector2(15, 5)
		for j in 5:
			var x := 0.0
			for w: float in [[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2], [1.5, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.5], [1.75, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2.25],
					[2.25, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.75, 1], [1.25, 1.25, 1.25, 6.25, 1.25, 1.25, 1.25, 1.25]][j]:
				var key := Rect2(cell.position + Vector2(2, 2) + Vector2(x, j) * unit, Vector2(w, 1) * unit).grow(-1.4)
				x += w
				if height:
					for k in 5:
						draw_rect(key.grow(-1.0 * k), Color.WHITE * lerpf(0.10, 0.95, k / 4.0))
				else:
					box(key, Color("2a3032"), 0.55, 0.0)
					box(key.grow_individual(-3.6, -2.4, -3.6, -4.4), Color("434d50"), 0.50, 0.0)

	# A row of small lamps behind a clear cover.
	func leds(cell: Rect2) -> void:
		box(cell, Color(0.40, 0.40, 0.40), 0.25, 0.0)
		if finish:
			return
		for k in 16:
			var at := cell.position + Vector2(8.0 + k * 16.0, 16.0)
			for q in 7:
				draw_circle(at, 14.0 - q * 1.7, Color(1.0, 1.0, 1.0, 0.13), true, -1.0, true)
			draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color.WHITE)

	# Half a silicon cell with its corners cut, behind glass: silver fingers across, three bright strips down.
	func cell_mono(cell: Rect2) -> void:
		box(cell, Color("c4d3df"), 0.14, 0.0)
		var r := cell.grow_individual(-3.0, -3.0, -3.0, -3.0)
		var cut := 36.0
		var plan := PackedVector2Array()
		for q: Array in [[Vector2(r.position.x, r.position.y), 0.0], [Vector2(r.end.x, r.position.y), 90.0], [r.end, 180.0], [Vector2(r.position.x, r.end.y), 270.0]]:
			var turn := deg_to_rad(q[1])
			for p: Vector2 in [Vector2(0.0, cut), Vector2(cut * 0.20, cut * 0.62), Vector2(cut * 0.56, cut * 0.24), Vector2(cut, 0.0)]:
				plan.append((q[0] as Vector2) + p.rotated(turn))
		draw_colored_polygon(plan, ink(Color("1d3050"), 0.13, 0.0))
		if finish:
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = 23
		for k in 26:
			var wide := rng.randf_range(40.0, 170.0)
			var at := Vector2(rng.randf_range(cut, r.size.x - cut - wide), rng.randf_range(4.0, r.size.y - 26.0))
			draw_rect(Rect2(r.position + at, Vector2(wide, 22.0)), Color(0.28, 0.42, 0.62, 0.05))
		for k in 40:
			var y := r.position.y + 3.0 + k * 4.2
			var inset := maxf(0.0, cut - minf(y - r.position.y, r.end.y - y)) * 0.9
			if y < r.end.y - 2.0:
				draw_rect(Rect2(r.position.x + inset + 1.0, y, r.size.x - 2.0 * inset - 2.0, 1.0), Color(0.44, 0.57, 0.74, 0.20))
		for k in 3:
			var x := r.position.x + r.size.x * (k + 1) / 4.0
			draw_rect(Rect2(x - 1.5, cell.position.y, 3.0, cell.size.y), Color("dfe4ea"))

	# A sticker with a code to scan.
	func label(cell: Rect2) -> void:
		box(cell, Color("c6c1b4"), 0.5, 0.0)
		for k in 4:
			var long := Vector2(cell.size.x - 20.0, 2.0) if k % 2 == 0 else Vector2(2.0, cell.size.y - 20.0)
			box(Rect2(cell.position + ([Vector2(10, 4), Vector2(4, 10), Vector2(10, cell.size.y - 6.0), Vector2(cell.size.x - 6.0, 10)][k] as Vector2), long), Color("3b3832"), 0.5, 0.0)
			draw_circle(cell.position + Vector2(9.0 if k % 2 == 0 else cell.size.x - 9.0, 9.0 if k < 2 else cell.size.y - 9.0), 3.4, Color("55524a"))
		box(Rect2(cell.position + Vector2(10, 40), Vector2(cell.size.x - 20.0, 2.0)), Color("1b1916"), 0.5, 0.0)
		say("PANEL W-3 / 70 kPa", cell.position + Vector2(12, 31), 21, Color("1b1916"), 0.5)
		for k in 4:
			say(["FRAME  AL 7075", "SKIN  2 x 1.6 mm", "CORE  AEROGEL", "LOT  0417-22"][k], cell.position + Vector2(12, 62 + k * 21), 14, Color("26231f"), 0.5)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var x := cell.position.x + 148.0
		while x < cell.end.x - 14.0:
			var w := float(rng.randi_range(1, 3)) * 1.5
			box(Rect2(x, cell.position.y + 52.0, w, 62.0), Color("17150f"), 0.5, 0.0)
			x += w + float(rng.randi_range(1, 3)) * 1.6
		say("7 70417 22061 4", cell.position + Vector2(148, 130), 12, Color("17150f"), 0.5)

	# Woven wire, twice as wide as it is high.
	func mesh(cell: Rect2) -> void:
		box(cell, Color("8d8579"), 0.42, 0.7)
		for k in 32:
			var at := cell.position + Vector2(k % 8, k / 8) * 16.0 + Vector2.ONE * 3.0
			box(Rect2(at - Vector2.ONE, Vector2.ONE * 12.0), Color("4d463d"), 0.55, 0.6)
			box(Rect2(at, Vector2.ONE * 10.0), Color("0d0b09"), 0.9, 0.0)

	func _draw_second() -> void:
		if height:
			draw_rect(Rect2(0, 0, SIDE, SIDE), Color.BLACK)
			keys(_cell("keys"))
			return
		box(Rect2(0, 0, SIDE, SIDE), Color("55524d"), 0.5, 0.8)
		cell_mono(_cell("cell_mono"))
		label(_cell("label"))
		mesh(_cell("mesh"))
		box(_cell("blank"), Color.WHITE, 0.14, 0.0)
		map(_cell("map"))
		graph(_cell("graph"))
		keys(_cell("keys"))
		leds(_cell("leds"))
		small_plate("plate_battery", "CELL BANK", ["TYPE", "HOLDS", "PEAK", "NO."], ["CB-2", "40 kWh", "10 kW", "0291"])
		small_plate("plate_melter", "ICE MELTER", ["TYPE", "BOWL", "LOAD", "NO."], ["IM-3", "1.6 m³", "3.0 kW", "0135"])
		low_plate("plate_co2x", "CO₂ EXTRACTOR", [["TYPE", "CX-5"], ["FLOW", "42 kg/h"], ["LOAD", "2.0 kW"], ["NO.", "0308"]], Color("c9c7c1"), Color("3d3c39"))
		small_plate("plate_fabricator", "FABRICATOR", ["TYPE", "BED", "LOAD", "NO."], ["FB-1", "1.2 m", "1.0 kW", "0052"])
		low_plate("plate_mirror", "HELIOSTAT", [["TYPE", "HS-8"], ["AREA", "8.2 m²"], ["WIND", "30 m/s"], ["NO.", "0660"]])
		low_plate("plate_seeder", "SEEDER", [["TYPE", "SD-2"], ["FEED", "ALGAE"], ["REACH", "12 m"], ["NO.", "0184"]], Color("a88c50"))
		small_plate("plate_pole", "GRID POLE", ["TYPE", "LINE", "SPAN", "NO."], ["GP-4", "600 V", "24 m", "0417"])
		small_plate("plate_power", "REACTOR", ["TYPE", "HEAT", "POWER", "NO."], ["KP-30", "120 kWt", "30 kWe", "0007"])
		small_plate("plate_sabatier", "SABATIER", ["TYPE", "FEED", "BED", "NO."], ["SR-6", "CO₂+H₂", "400 °C", "0023"])
		small_plate("plate_processor", "PROCESSOR", ["TYPE", "FLOW", "LOAD", "NO."], ["AP-9", "310 kg/h", "5.0 kW", "0016"])
		small_plate("plate_solar", "SOLAR PANEL", ["TYPE", "CELLS", "PEAK", "NO."], ["SP-4", "32", "4.0 kW", "0142"])
		small_plate("plate_assembler", "ASSEMBLER", ["TYPE", "REACH", "LOAD", "NO."], ["AS-2", "1.4 m", "2.0 kW", "0031"])
		small_plate("plate_printer", "NUTRIENTS", ["TYPE", "FEED", "LOAD", "NO."], ["NP-3", "ALGAE", "1.0 kW", "0088"])
		small_plate("plate_bioreactor", "BIOREACTOR", ["TYPE", "HOLDS", "LOAD", "NO."], ["BR-6", "180 l", "2.0 kW", "0061"])
		small_plate("plate_atmo", "ATMOSPHERE", ["TYPE", "FLOW", "LOAD", "NO."], ["AF-20", "2.4 t/h", "20 kW", "0003"])
		small_plate("plate_greenhouse", "GREENHOUSE", ["TYPE", "BEDS", "AIR", "NO."], ["GH-2", "2 x 4 m", "35 kPa", "0077"])
		small_plate("plate_nursery", "TREE NURSERY", ["TYPE", "BED", "WATER", "NO."], ["TN-1", "2.6 m²", "9 l/sol", "0019"])
		small_plate("plate_locker", "STORES", ["TYPE", "SHELVES", "LOAD", "NO."], ["SL-4", "4", "80 kg", "0210"])
		small_plate("plate_cradle", "UNIT CRADLE", ["TYPE", "FITS", "LOAD", "NO."], ["UC-1", "UNIT 02+", "1.0 kW", "0002"])
		small_plate("plate_pad", "LAUNCH PAD", ["TYPE", "BEARS", "THRUST", "NO."], ["LP-6", "38 t", "120 kN", "0005"])

	# A lapped canvas seam, sewn down both sides; it repeats along its length.
	func seam(r: Rect2) -> void:
		if height:
			for y in int(r.size.y):
				var t := absf(y + 0.5 - r.size.y * 0.5) / (r.size.y * 0.5)
				var row := absf(t - 0.56)
				draw_rect(Rect2(r.position.x, r.position.y + y, r.size.x, 1.0), Color.WHITE * (0.62 * smoothstep(1.0, 0.86, t) - 0.30 * smoothstep(0.16, 0.0, row)))
		elif finish:
			draw_rect(r, Color(0.93, 0.0, 0.0))
		else:
			for k in ceili(r.size.x / CANVAS_TILE):
				var w := minf(CANVAS_TILE, r.size.x - k * CANVAS_TILE)
				draw_texture_rect_region(canvas, Rect2(r.position + Vector2(k * CANVAS_TILE, 0), Vector2(w, r.size.y)), Rect2(0, 300, 1024.0 * w / CANVAS_TILE, 1024.0 * r.size.y / CANVAS_TILE))
			for y in int(r.size.y):
				var t := absf(y + 0.5 - r.size.y * 0.5) / (r.size.y * 0.5)
				var dark := 0.42 * smoothstep(0.82, 1.0, t) + 0.42 * smoothstep(0.24, 0.0, absf(t - 0.56)) + 0.34 * smoothstep(0.07, 0.0, t)
				draw_rect(Rect2(r.position.x, r.position.y + y, r.size.x, 1.0), Color(0.24, 0.15, 0.08, dark))
		for side: float in [-1.0, 1.0]:
			var y := r.get_center().y + side * 0.56 * r.size.y * 0.5
			for k in 32:
				var x := r.position.x + k * 16.0
				if height:
					draw_line(Vector2(x + 3.5, y), Vector2(x + 12.5, y), Color.WHITE * 0.80, 4.0, true)
				elif not finish:
					draw_circle(Vector2(x + 1.0, y), 3.0, Color(0.09, 0.05, 0.03, 0.9))
					draw_line(Vector2(x + 2.5, y), Vector2(x + 13.5, y), Color("4a3524"), 5.4, true)
					draw_line(Vector2(x + 4.0, y - 1.3), Vector2(x + 12.0, y - 1.3), Color("7d6246"), 1.5, true)

	# A lit tube behind its cover; dim at the ends.
	func tube(r: Rect2) -> void:
		for y in int(r.size.y):
			var t := absf(y + 0.5 - r.size.y * 0.5) / (r.size.y * 0.5)
			var bright := 0.42 + 0.58 * smoothstep(1.0, 0.15, t)
			box(Rect2(r.position.x, r.position.y + y, r.size.x, 1.0), Color(bright, bright, bright), 0.25, 0.0)
		for k in 14:
			for x: float in [r.position.x + k, r.end.x - 1.0 - k]:
				if not finish:
					draw_rect(Rect2(x, r.position.y, 1.0, r.size.y), Color(0.05, 0.04, 0.03, 1.0 - k / 14.0))

	# A lit room seen through frosted glass.
	# A frosted diffuser: paler in the middle, dust in its corners, wiped by hand.
	func pane(cell: Rect2) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		for k in 40:
			var t := k / 39.0
			box(cell.grow(-cell.size.x * 0.5 * t * 0.45), Color("b9ab94").lerp(Color("f4eee2"), smoothstep(0.0, 0.8, t)), 0.62, 0.0)
		for k in 14:
			var from := cell.position + Vector2(rng.randf_range(30.0, 220.0), rng.randf_range(30.0, 220.0))
			draw_arc(from, rng.randf_range(26.0, 70.0), rng.randf_range(0.0, 3.0), rng.randf_range(3.2, 5.0), 18, ink(Color(1.0, 0.98, 0.93, 0.10), 0.5, 0.0), rng.randf_range(4.0, 10.0), true)
		for q in [[Vector2(0, 0), 1.0], [Vector2(256, 0), 0.8], [Vector2(0, 256), 1.4], [Vector2(256, 256), 1.2]]:
			for k in 8:
				draw_circle(cell.position + (q[0] as Vector2).clamp(Vector2(4, 4), Vector2(252, 252)), (46.0 - k * 5.0) * float(q[1]) * 0.6, ink(Color(0.55, 0.42, 0.30, 0.05), 0.8, 0.0))

	func window(r: Rect2) -> void:
		if finish:
			draw_rect(r, Color(0.16, 0.0, 0.0))
			return
		for y in 128:
			for x in 128:
				var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / 128.0
				var edge := minf(minf(p.x, 1.0 - p.x), minf(p.y, 1.0 - p.y))
				var glow := smoothstep(0.0, 0.42, edge) * 0.62 + 0.40 - 0.30 * smoothstep(0.45, 1.0, p.y)
				glow += 0.16 * exp(-pow((p.x - 0.60) / 0.22, 2.0)) * smoothstep(1.0, 0.3, p.y) - 0.10 * exp(-pow((p.x - 0.26) / 0.09, 2.0)) - 0.10 * exp(-pow((p.y - 0.78) / 0.08, 2.0))
				var c := Color(1.0, 0.56, 0.06).lerp(Color(1.0, 0.76, 0.20), clampf(glow, 0.0, 1.0)) * clampf(0.42 + glow * 0.75, 0.0, 1.0)
				draw_rect(Rect2(r.position + Vector2(x, y) * 2.0, Vector2(2, 2)), Color(c.r, c.g, c.b))

	func screen(r: Rect2, rows: Array) -> void:
		box(r, Color("05080b"), 0.12, 0.0)
		if finish:
			return
		var cyan := Color("7fe0f0")
		var amber := Color("f0b04a")
		for k in rows.size():
			var y := r.position.y + 30.0 + k * 27.0
			say(rows[k][0], Vector2(r.position.x + 12.0, y), 17, cyan.darkened(0.25))
			say(rows[k][1], Vector2(r.position.x + 66.0, y), 19, INK if k != 1 else amber)
			draw_rect(Rect2(r.position.x + 12.0, y + 6.0, 116.0, 1.0), cyan.darkened(0.7))
		var graph := Rect2(r.position + Vector2(158, 16), Vector2(88, 74))
		draw_rect(graph, cyan.darkened(0.82))
		var line := PackedVector2Array()
		for k in 24:
			line.append(graph.position + Vector2(k * graph.size.x / 23.0, graph.size.y * (0.55 - 0.22 * sin(k * 0.55) - 0.10 * sin(k * 1.7))))
		draw_polyline(line, cyan, 2.0, true)
		for k in 9:
			var tall := 14.0 + 34.0 * absf(sin(k * 1.31 + 0.4))
			draw_rect(Rect2(r.position + Vector2(158 + k * 9.8, 172 - tall), Vector2(7, tall)), amber if k == 6 else cyan.darkened(0.35))

	func _draw() -> void:
		if second:
			_draw_second()
			return
		if height:
			draw_rect(Rect2(0, 0, SIDE, SIDE), Color.BLACK)
			seam(_cell("seam"))
			return
		box(Rect2(0, 0, SIDE, SIDE), Color("55524d"), 0.5, 0.8)
		data_plate(_cell("plate_smelter"), "SMELTER", ["TYPE", "MAX", "LOAD", "NO."], ["SM-2", "1650 °C", "4.0 kW", "0417"])
		data_plate(_cell("plate_shelter"), "SHELTER", ["CREW", "HOLDS", "SKIN", "NO."], ["2", "70 kPa", "6 PLY", "0112"])
		data_plate(_cell("plate_heater"), "HEATER", ["TYPE", "RODS", "LOAD", "NO."], ["HT-4", "4 x 800 W", "3.2 kW", "0233"])
		data_plate(_cell("plate_o2gen"), "OXYGEN GEN.", ["TYPE", "FEED", "LOAD", "NO."], ["OG-7", "ICE", "2.0 kW", "0078"])
		dial(_cell("dial"), 0.56, "bar")
		dial(_cell("dial_b"), 0.34, "kPa")
		var hot := warning(_cell("hot"))
		for k in 3:
			var x := hot.x - 26.0 + 26.0 * k
			var wave := PackedVector2Array()
			for s in 15:
				wave.append(Vector2(x + sin(s * 0.62) * 7.0, hot.y - 26.0 + s * 4.6))
			draw_polyline(wave, ink(Color("16130f"), 0.5, 0.0), 8.0, true)
		var volts := warning(_cell("volts"))
		draw_colored_polygon(PackedVector2Array([volts + Vector2(8, -44), volts + Vector2(-20, 6), volts + Vector2(-2, 6), volts + Vector2(-10, 42),
			volts + Vector2(20, -8), volts + Vector2(2, -8)]), ink(Color("16130f"), 0.5, 0.0))
		var cell: Rect2 = _cell("cell")
		box(cell, Color("8f9296"), 0.35, 0.8)
		box(cell.grow(-3.0), Color("22315a"), 0.16, 0.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		if not finish:
			for k in 90:
				var p := cell.position + Vector2(rng.randf(), rng.randf()) * (cell.size - Vector2(44, 44)) + Vector2(6, 6)
				var shard := PackedVector2Array()
				for q in 5:
					shard.append(p + Vector2(18, 16) + Vector2.from_angle(TAU * q / 5.0 + rng.randf() * 0.7) * rng.randf_range(8.0, 19.0))
				draw_colored_polygon(shard, Color(Color("22315a").lerp(Color("4a5f98"), rng.randf()), 0.55))
		for k in 24:
			box(Rect2(cell.position.x + 4.0, cell.position.y + 7.0 + k * 7.6, cell.size.x - 8.0, 1.0), Color(0.62, 0.66, 0.74, 0.50) if not finish else Color("55628a"), 0.3, 0.5)
		for k in 3:
			box(Rect2(cell.position.x + 30.0 + k * 63.0, cell.position.y + 3.0, 5.0, cell.size.y - 6.0), Color("c9cdd2"), 0.3, 0.6)
		var o2: Rect2 = _cell("oxygen")
		box(o2, Color("b9b4a8"), 0.45, 0.0)
		say("O", o2.position + Vector2(62, 96), 104, Color("20301f"), 0.45)
		say("2", o2.position + Vector2(144, 110), 62, Color("20301f"), 0.45)
		var code: Rect2 = _cell("code")
		box(code, Color("c4bfb2"), 0.5, 0.0)
		var x := code.position.x + 14.0
		while x < code.end.x - 14.0:
			var w := float(rng.randi_range(1, 4)) * 1.5
			box(Rect2(x, code.position.y + 8.0, w, 34.0), Color("17150f"), 0.5, 0.0)
			x += w + float(rng.randi_range(1, 3)) * 1.7
		say("4 0 1 7 7 0 2 6 1", code.position + Vector2(38, 58), 14, Color("17150f"), 0.5)
		var stripes: Rect2 = _cell("stripes")
		box(stripes, Color("bd6a22"), 0.5, 0.0)
		for k in 9:
			var s := stripes.position + Vector2(k * 64.0 - 32.0, 0)
			var bar := PackedVector2Array([s + Vector2(0, 64), s + Vector2(32, 64), s + Vector2(96, 0), s + Vector2(64, 0)])
			for q in 4:
				bar[q].x = clampf(bar[q].x, 0.0, 512.0)
			draw_colored_polygon(bar, ink(Color("1b1917"), 0.5, 0.0))
		for pair: Array in [["small_a", "CAUTION", "KEEP VENTS CLEAR"], ["small_b", "SERVICE", "EVERY 90 SOLS"]]:
			var r: Rect2 = _cell(pair[0])
			box(r, Color("8d8a84"), 0.40, 0.9)
			box(r.grow(-5.0), PLATE if pair[0] == "small_b" else Color("8b2a17"), 0.5, 0.1)
			say(pair[1], r.position + Vector2(16, 44), 32, INK)
			say(pair[2], r.position + Vector2(16, 74), 21, INK)
		var door: Rect2 = _cell("airlock")
		box(door, Color("2a2826"), 0.5, 0.1)
		say("AIRLOCK", door.position + Vector2(20, 68), 62, INK)
		say("CLOSE OUTER", door.position + Vector2(310, 42), 24, INK)
		say("DOOR FIRST", door.position + Vector2(310, 72), 24, INK)
		var lift: Rect2 = _cell("lift")
		box(lift, Color("c4bfb2"), 0.5, 0.0)
		var up := lift.get_center()
		draw_colored_polygon(PackedVector2Array([up + Vector2(0, -56), up + Vector2(42, -6), up + Vector2(16, -6), up + Vector2(16, 52), up + Vector2(-16, 52),
			up + Vector2(-16, -6), up + Vector2(-42, -6)]), ink(Color("17150f"), 0.5, 0.0))
		seam(_cell("seam"))
		tube(_cell("tube"))
		window(_cell("window"))
		pane(_cell("pane"))
		screen(_cell("screen_a"), [["O2", "20.9 %"], ["CO2", "0.41 %"], ["PRES", "70.1 kPa"], ["TEMP", "21.4 C"], ["CREW", "1 / 2"]])
		screen(_cell("screen_b"), [["LOAD", "2.4 kW"], ["BATT", "87 %"], ["WIND", "11 m/s"], ["DUST", "TAU 0.6"], ["SOL", "0417"]])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var canvas := Image.load_from_file(folder.path_join("canvas_a.png"))
	canvas.convert(Image.FORMAT_RGB8)
	canvas.generate_mipmaps()
	_canvas = ImageTexture.create_from_image(canvas)
	await _sheet(folder.path_join("marks"), false)
	await _sheet(folder.path_join("marksb"), true)
	quit()


func _sheet(to: String, second: bool) -> void:
	var colours := await _picture(false, false, second)
	var finish := await _picture(true, false, second)
	var height := await _picture(false, true, second)
	height.convert(Image.FORMAT_L8)
	# Colours keep an even wear value in alpha; the finish becomes flat normals with rough in blue and metal in alpha.
	colours.convert(Image.FORMAT_RGBA8)
	var a := colours.get_data()
	var f := finish.get_data()
	var h := height.get_data()
	var n := PackedByteArray()
	n.resize(a.size())
	for i in range(0, a.size(), 4):
		var k := i >> 2
		var x := k % SIDE
		var dx := (h[k + 1 if x < SIDE - 1 else k] - h[k - 1 if x > 0 else k]) / 255.0 * RELIEF * 0.5
		var dy := (h[mini(k + SIDE, h.size() - 1)] - h[maxi(k - SIDE, 0)]) / 255.0 * RELIEF * 0.5
		var lean := 1.0 / sqrt(1.0 + dx * dx + dy * dy)
		a[i + 3] = 128
		n[i] = roundi(127.5 - 127.5 * dx * lean)
		n[i + 1] = roundi(127.5 - 127.5 * dy * lean)
		n[i + 2] = f[i]
		n[i + 3] = f[i + 1]
	Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, a).save_png(to + "_a.png")
	Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, n).save_png(to + "_n.png")


var _canvas: Texture2D


func _picture(finish: bool, height: bool, second: bool) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIDE, SIDE)
	vp.msaa_2d = Viewport.MSAA_4X
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var sheet := Sheet.new()
	sheet.finish = finish
	sheet.height = height
	sheet.second = second
	sheet.canvas = _canvas
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sheet.font = ThemeDB.fallback_font
	sheet.size = Vector2(SIDE, SIDE)
	vp.add_child(sheet)
	root.add_child(vp)
	for k in 4:
		await RenderingServer.frame_post_draw
	var out := vp.get_texture().get_image()
	out.convert(Image.FORMAT_RGBA8)
	vp.queue_free()
	return out
