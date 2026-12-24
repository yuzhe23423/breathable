extends RefCounted
## A wall panel of a base with a window: the posts and beams of the plain wall, and between them a cream shell that bulges out over and
## under a wide pane of green glass in a dark steel frame. It looks the same from both sides. Measured off the approved picture, whose
## widths are drawn in to the grid.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Wall := preload("res://tools/machine-models/machines/wall.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024
## Its feet reach below the floor and are as dark there as on it.
const SUNK := true

const STEEL := Color("48494d")
const PIPE := Color("8b8c8f")
## What the glass leaves of white light, and what lies in the window's lower corners.
const GLASS := Color("6fb087")
const SILT := Color("8a5636")
const LINE := Color("4a3222")
const RUST := Color("8d4f2c")

## Across, in the picture's units: where the frame ends and the shell does, and where those lie in metres.
const FRAME_END := 1.493
const END := 1.981
const FRAME_AT := 1.070
## The shell from the side (how far out, the picture's height): over the window, and under it.
const FIELD := 0.130
const OVER: PackedVector2Array = [Vector2(0.082, 2.885), Vector2(0.182, 2.745), Vector2(0.182, 2.537), Vector2(FIELD, 2.497)]
const UNDER: PackedVector2Array = [Vector2(FIELD, 0.466), Vector2(0.214, 0.354), Vector2(0.214, 0.110)]
const SILL := Vector2(0.228, 0.121)
## The frame: its outline (right half, from the top down), and from the side how wide its front is, how far that stands out, how much the
## edge inside it slopes, where the gasket lies and how wide that is.
const RIM: PackedVector2Array = [Vector2(1.308, 2.423), Vector2(FRAME_END, 2.222), Vector2(FRAME_END, 0.800), Vector2(1.290, 0.602)]
const FRONT := 0.036
const PROUD := 0.152
const BEVEL := 0.014
const GASKET := Vector2(0.016, 0.022)
## The seams: across the shell over and under the frame, down beside it, and level from it.
const SEAM_TOP := 1.224
const SEAM_FOOT := 1.148
const SEAM_DOWN := 1.600
const SEAM_UPPER := 2.215
const SEAM_LOWER := 1.036


static func build(kit: Kit) -> void:
	kit.neat = true
	for side: float in [-1.0, 1.0]:
		Wall.post(kit, side, true)
		_slits(kit, side)
	Wall.beams(kit, Wall.up(SILL.y), SILL.x, Wall.up(OVER[0].y) - 0.004)
	kit.use(Stuff.PAINT, Color("8d8a8b"), 0.16, 0.52)
	kit.clean(0.25)
	kit.block(Vector3(0.0, Wall.up(1.51), 0.0), Vector3(0.076, Wall.up(2.40) - Wall.up(0.62), 0.104), 0.006, 0.4, Basis.IDENTITY, [Vector3.UP, Vector3.DOWN])
	for k in 2:
		kit.push(Transform3D(Basis(Vector3.UP, k * PI), Vector3.ZERO))
		_shell(kit)
		_frame(kit)
		_fittings(kit)
		_lines(kit)
		_age(kit)
		kit.pop()
	_glass(kit)


# A place across the picture in metres: the window keeps more of its width than the shell beside it.
static func _across(x: float) -> float:
	var far := absf(x)
	return signf(x) * (far * FRAME_AT / FRAME_END if far <= FRAME_END else remap(far, FRAME_END, END, FRAME_AT, Wall.HALF - Wall.POST))


static func _at(x: float, y: float, z := FIELD) -> Vector3:
	return Vector3(_across(x), Wall.up(y), z)


# The frame's outline in metres, drawn in by `by`, all the way round.
static func _rim(by: float) -> PackedVector2Array:
	var plan := PackedVector2Array()
	for q in RIM:
		plan.append(Vector2(_across(q.x), -Wall.up(q.y)))
	for k in range(RIM.size() - 1, -1, -1):
		plan.append(Vector2(-_across(RIM[k].x), -Wall.up(RIM[k].y)))
	return Kit.inset(plan, by) if by != 0.0 else plan


static func _shell(kit: Kit) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var hole := _rim(0.012)
	for s: float in [-1.0, 1.0]:
		var end := _across(END) * s
		_folds(OVER, 0.0, end, faces, outs)
		# the flat part, round the window
		var plan := PackedVector2Array([Vector2(0.0, Wall.up(OVER[3].y)), Vector2(absf(end), Wall.up(OVER[3].y)), Vector2(absf(end), Wall.up(UNDER[0].y)), Vector2(0.0, Wall.up(UNDER[0].y)), Vector2(0.0, -hole[3].y)])
		for k in range(3, -1, -1):
			plan.append(Vector2(hole[k].x, -hole[k].y))
		plan.append(Vector2(0.0, -hole[0].y))
		if Geometry2D.is_polygon_clockwise(plan):
			plan.reverse()
		for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(plan):
			var face := PackedVector3Array()
			for q in piece:
				face.append(Vector3(q.x * s, q.y, FIELD))
			faces.append(face)
			outs.append(Vector3.BACK)
	var top := Wall.up(OVER[0].y)
	faces.append(PackedVector3Array([Vector3(-_across(END), top, OVER[0].x), Vector3(_across(END), top, OVER[0].x), Vector3(_across(END), top, 0.0), Vector3(-_across(END), top, 0.0)]))
	outs.append(Vector3.UP)
	kit.use(Stuff.COATED, Wall.CREAM, 0.80, 0.42)
	kit.clean(0.16)
	kit.solid(faces, 0.009, 0.0, outs)
	faces.clear()
	outs.clear()
	_folds(UNDER, -_across(END), _across(END), faces, outs)
	kit.clean(0.80)
	kit.solid(faces, 0.009, 0.0, outs)


# The faces of a sheet folded along `run` (how far out, the picture's height), from x `from` to `to`.
static func _folds(run: PackedVector2Array, from: float, to: float, faces: Array[PackedVector3Array], outs: PackedVector3Array) -> void:
	for k in run.size() - 1:
		var a := run[k]
		var b := run[k + 1]
		faces.append(PackedVector3Array([Vector3(from, Wall.up(a.y), a.x), Vector3(to, Wall.up(a.y), a.x), Vector3(to, Wall.up(b.y), b.x), Vector3(from, Wall.up(b.y), b.x)]))
		outs.append(Vector3(0.0, b.x - a.x, Wall.up(a.y) - Wall.up(b.y)))


# The steel round the window: its front, the slope inside that, the deep reveal and the black gasket the glass sits in.
static func _frame(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.use(Stuff.COATED, STEEL, 0.45, 0.52)
	kit.clean(0.22)
	kit.polish = Color(0.50, 0.51, 0.53, 0.30)
	kit.tiers([_rim(0.0), _rim(0.0), _rim(FRONT), _rim(FRONT + BEVEL), _rim(FRONT + BEVEL)], [FIELD - 0.002, PROUD, PROUD, PROUD - BEVEL * 1.6, GASKET.x], 0, 0.004, 0.0)
	kit.polish.a = 0.0
	kit.use(Stuff.RUBBER, Color("17181a"), 0.0, 0.55)
	kit.clean(0.20)
	kit.tiers([_rim(FRONT + BEVEL), _rim(FRONT + BEVEL + GASKET.y), _rim(FRONT + BEVEL + GASKET.y)], [GASKET.x, GASKET.x, 0.0], 0, 0.003, 0.0)
	kit.pop()


static func _glass(kit: Kit) -> void:
	kit.body("glass", Transform3D.IDENTITY, {}, "tinted")
	kit.use(Stuff.PAINT, GLASS, 0.10, 0.985)
	kit.clean(0.55)
	var pane := PackedVector3Array()
	for q in _rim(FRONT + BEVEL + GASKET.y - 0.004):
		pane.append(Vector3(q.x, -q.y, 0.0))
	kit.plane(pane, Vector3.BACK)
	kit.resume("body")


# A lamp in the slim middle of a post, front and back, and the weld over its foot.
static func _slits(kit: Kit, side: float) -> void:
	var out := Wall.WAIST + (Wall.SWELL if side < 0.0 else 0.0)
	var x := side * Wall.HALF
	var y := Wall.up(1.494)
	for s: float in [-1.0, 1.0]:
		for part: Array in [[Vector2(0.089, 0.030), 0.0012, Color("2a1c14"), 0.0], [Vector2(0.084, 0.0235), 0.0022, Color("1a4fd0"), 0.50], [Vector2(0.077, 0.0095), 0.0030, Color("4f9bff"), 0.85]]:
			var half: Vector2 = part[0]
			var z := s * (out + float(part[1]))
			kit.use(Stuff.PAINT, part[2], 0.0, 0.5)
			kit.clean(0.1)
			if float(part[3]) > 0.0:
				kit.light(part[3], 0.0)
			kit.plane(PackedVector3Array([Vector3(x - half.x, y - half.y, z), Vector3(x + half.x, y - half.y, z), Vector3(x + half.x, y + half.y, z), Vector3(x - half.x, y + half.y, z)]), Vector3(0.0, 0.0, s))
		var path := PackedVector3Array()
		for k in 9:
			path.append(Vector3(x + lerpf(-0.090, 0.090, k / 8.0), Wall.up(0.632), s * (out + 0.002)))
		kit.bead(path, PackedVector3Array([Vector3(0.0, 0.5, s).normalized()]), 0.0175, 0.80, false, Wall.ORANGE, true)


# Lamps, vents and a grab handle on each side of the window.
static func _fittings(kit: Kit) -> void:
	var slope := Vector3(0.0, OVER[1].x - OVER[0].x, Wall.up(OVER[0].y) - Wall.up(OVER[1].y)).normalized()
	var down := slope.cross(Vector3.RIGHT)
	var foot := (Wall.up(OVER[0].y) + Wall.up(OVER[1].y)) * 0.5
	for s: float in [-1.0, 1.0]:
		Wall.lamp(kit, _at(1.803 * s, 2.638, OVER[1].x), 0.86, 0.62, 14, Color("17c23f"))
		_vent(kit, Vector3(_across(1.795) * s, foot, (OVER[0].x + OVER[1].x) * 0.5) + slope * 0.0012, slope, down, Vector2(0.152, 0.098), 4, Color("7c7e82"), Color("0e0f10"))
		_vent(kit, _at(1.740 * s, 0.226, UNDER[1].x + 0.0012), Vector3.BACK, Vector3.DOWN, Vector2(0.168, 0.118), 4, Color("a8a296"), Color("3a332c"))
		_vent(kit, _at(1.730 * s, 0.626, FIELD + 0.0012), Vector3.BACK, Vector3.DOWN, Vector2(0.182, 0.190), 5, Wall.CREAM.darkened(0.03), Color("4c3a2b"), false)
		var x := _across(1.7165) * s
		var high := Wall.up(2.388)
		var low := Wall.up(2.050)
		kit.use(Stuff.PAINT, PIPE, 0.14, 0.62)
		kit.clean(0.25)
		var path := PackedVector3Array([Vector3(x, high, FIELD), Vector3(x, high, FIELD + 0.074), Vector3(x, low, FIELD + 0.074), Vector3(x, low, FIELD)])
		kit.tube(Kit.bend(path, 0.040, 3), 0.0245, 9, 0.0, 0, false, false)
		for y: float in [high, low]:
			kit.drum(Vector3(x, y, FIELD), Vector3.BACK, 0.042, 0.013, 0.004, 0.6, 14)


# A louvre `size` across and high seen from `out`: `count` slats one under the other along `down`, each leaning out over the gap below
# it, on a sheet of the colour `deep`; in a dark rim if it is `rimmed`. Further off it is drawn flat.
static func _vent(kit: Kit, at: Vector3, out: Vector3, down: Vector3, size: Vector2, count: int, tone: Color, deep: Color, rimmed := true) -> void:
	var a := Vector3.RIGHT * size.x * 0.5
	var b := down * size.y * 0.5
	var pitch := size.y / count
	var lean := out * pitch * 0.30
	var rim := PackedVector3Array([at - a - b, at + a - b, at + a + b, at - a + b])
	kit.fine(0.010)
	if rimmed:
		kit.use(Stuff.PAINT, deep, 0.0, 0.4)
		kit.clean(0.3)
		kit.plane(rim, out)
	for k in count:
		var high := at - b + down * pitch * (k + 0.06)
		var low := high + down * pitch * (0.62 if rimmed else 0.70)
		kit.use(Stuff.PAINT, tone, 0.10, 0.50)
		kit.clean(0.45)
		kit.plane(PackedVector3Array([high - a * 0.97, high + a * 0.97, low + a * 0.97 + lean, low - a * 0.97 + lean]), out - down * 0.4)
		kit.use(Stuff.PAINT, tone.darkened(0.35), 0.0, 0.4)
		for s: float in [-1.0, 1.0]:
			kit.plane(PackedVector3Array([high + a * 0.97 * s, low + a * 0.97 * s + lean, low + a * 0.97 * s]), Vector3(s, 0.0, 0.0))
		kit.use(Stuff.PAINT, deep, 0.0, 0.4)
		kit.plane(PackedVector3Array([low - a * 0.97 + lean, low + a * 0.97 + lean, low + a * 0.97 + down * pitch * 0.10, low - a * 0.97 + down * pitch * 0.10]), down + out * 0.2)
	kit.far_off()
	kit.slats(rim, out, down, pitch, 0.62 if rimmed else 0.80, down.dot(at - b) + pitch * 0.06, tone, 0.45)
	kit.end_fine()
	if not rimmed:
		for k in count:
			var under := at - b + down * pitch * (k + 0.90) + out * 0.0002
			kit.line(under - a * 0.97, under + a * 0.97, out, deep, 0.0055, 0.40, 0.016)
	else:
		rim.append(rim[0])
		for k in rim.size():
			rim[k] += out * 0.0002
		kit.joints([rim], out, Color("241f1b"), 0.0060)


static func _lines(kit: Kit) -> void:
	var wide := 0.0050
	var slope := Vector3(0.0, OVER[1].x - OVER[0].x, Wall.up(OVER[0].y) - Wall.up(OVER[1].y))
	var brow := Vector3(0.0, UNDER[1].x - UNDER[0].x, Wall.up(UNDER[0].y) - Wall.up(UNDER[1].y))
	var over := OVER[1].x
	var under := UNDER[1].x
	for s: float in [-1.0, 1.0]:
		kit.joints([PackedVector3Array([_at(SEAM_TOP * s, 2.423), _at(SEAM_TOP * s, OVER[3].y)]), PackedVector3Array([_at(SEAM_FOOT * s, 0.602), _at(SEAM_FOOT * s, UNDER[0].y)]),
			PackedVector3Array([_at(SEAM_DOWN * s, OVER[3].y), _at(SEAM_DOWN * s, SEAM_LOWER)]), PackedVector3Array([_at(FRAME_END * s, SEAM_UPPER), _at(SEAM_DOWN * s, SEAM_UPPER)]),
			PackedVector3Array([_at(SEAM_DOWN * s, 1.923), _at(1.805 * s, 1.923), _at(1.876 * s, 1.790), _at(END * s, 1.790)]),
			PackedVector3Array([_at(FRAME_END * s, SEAM_LOWER), _at(1.660 * s, SEAM_LOWER), _at(1.703 * s, 0.953), _at(END * s, 0.953)])], Vector3.BACK, LINE, wide)
		kit.joints([PackedVector3Array([_at(SEAM_TOP * s, OVER[0].y, OVER[0].x), _at(SEAM_TOP * s, OVER[1].y, over)])], slope, LINE, wide)
		kit.joints([PackedVector3Array([_at(SEAM_TOP * s, OVER[1].y, over), _at(SEAM_TOP * s, OVER[2].y, over)]), PackedVector3Array([_at(SEAM_FOOT * s, UNDER[1].y, under), _at(SEAM_FOOT * s, UNDER[2].y, under)])], Vector3.BACK, LINE, wide)
		kit.joints([PackedVector3Array([_at(SEAM_FOOT * s, UNDER[0].y), _at(SEAM_FOOT * s, UNDER[1].y, under)])], brow, LINE, wide)
		for q: Vector2 in [Vector2(1.5385, 2.265), Vector2(1.543, 2.160), Vector2(1.268, 2.461), Vector2(1.176, 2.461), Vector2(1.546, 1.083), Vector2(1.543, 0.980), Vector2(1.195, 0.540), Vector2(1.100, 0.540),
				Vector2(1.648, 1.872), Vector2(1.906, 1.838), Vector2(1.907, 1.738), Vector2(1.648, 1.083), Vector2(1.907, 1.000), Vector2(1.907, 0.902)]:
			kit.flush_screw(_at(q.x * s, q.y), Vector3.BACK, 0.0165, Color("a59f95").darkened(kit.rand(0.0, 0.15)), Vector3(0.80, 0.52, 0.32), 0.45)
	# dust the wind has banked up in the lower corners of the pane
	var pane := _rim(FRONT + BEVEL + GASKET.y)
	for s: float in [-1.0, 1.0]:
		var low := Vector3(pane[2].x * s, -pane[2].y, 0.004)
		var foot := Vector3(pane[3].x * s, -pane[3].y, 0.004)
		var past := (low - foot).normalized() * 0.25
		kit.line(low + past, foot - past, Vector3.BACK, Color(SILT, 0.70), 0.004, 0.95, 0.230)
		kit.line(foot + Vector3(0.25 * s, 0.0, 0.0), Vector3(0.0, foot.y, 0.004), Vector3.BACK, Color(SILT, 0.55), 0.004, 0.9, 0.120)
	# rust in the fold under the window, worked out over both faces
	var fold := Vector3(_across(END), Wall.up(UNDER[0].y), FIELD)
	kit.line(Vector3(-fold.x, fold.y, fold.z), fold, Vector3.BACK, Color(RUST, 0.85), 0.005, 0.62, 0.034)
	kit.line(Vector3(-fold.x, fold.y, fold.z), fold, brow.normalized(), Color(RUST, 0.85), 0.005, 0.70, 0.060)
	# the hatch over the window and the empty name plate under it
	kit.joints([PackedVector3Array([_at(-0.180, OVER[2].y, over), _at(-0.142, 2.604, over), _at(0.142, 2.604, over), _at(0.180, OVER[2].y, over)])], Vector3.BACK, LINE, wide)
	kit.joints([PackedVector3Array([_at(-0.125, 0.240, under), _at(0.125, 0.240, under), _at(0.125, 0.172, under), _at(-0.125, 0.172, under), _at(-0.125, 0.240, under)])], Vector3.BACK, Color("5d5348"), 0.0040)


# Dust and rust gather under the window and where the shell meets its posts; paint is knocked off along its edges.
static func _age(kit: Kit) -> void:
	var far := _across(END)
	var crease := Wall.up(OVER[1].y)
	kit.stain_along(Vector3(-far, Wall.up(UNDER[0].y), FIELD), Vector3(far, Wall.up(UNDER[0].y), FIELD), 0.085, 0.62)
	kit.stain_along(Vector3(-far, Wall.up(OVER[3].y), FIELD), Vector3(far, Wall.up(OVER[3].y), FIELD), 0.020, 0.75)
	kit.stain_along(Vector3(-far, Wall.up(SILL.y), UNDER[1].x), Vector3(far, Wall.up(SILL.y), UNDER[1].x), 0.030, 0.85)
	kit.stain_along(Vector3(-far, Wall.up(OVER[0].y), OVER[0].x), Vector3(far, Wall.up(OVER[0].y), OVER[0].x), 0.040, 0.80)
	for s: float in [-1.0, 1.0]:
		kit.stain_along(Vector3(far * s, Wall.up(OVER[3].y), FIELD), Vector3(far * s, Wall.up(UNDER[0].y), FIELD), 0.052, 0.62)
		kit.stain(Vector3(far * s, Wall.up(0.47), FIELD), 0.120, 1.0)
		kit.stain(Vector3(far * s, Wall.up(2.49), FIELD), 0.075, 0.85)
		# washed off the frame's lower corners, and lying in them
		var low := _rim(0.0)
		kit.stain_along(Vector3(low[2].x * s, -low[2].y, FIELD), Vector3(low[3].x * s, -low[3].y, FIELD), 0.040, 0.90)
		var deep := _rim(FRONT + BEVEL)
		kit.stain_along(Vector3(deep[2].x * s, -deep[2].y, 0.05), Vector3(deep[3].x * s, -deep[3].y, 0.05), 0.085, 1.05)
		kit.stain_along(Vector3(deep[3].x * s, -deep[3].y, 0.05), Vector3(deep[3].x * s * kit.rand(0.3, 0.7), -deep[3].y, 0.05), 0.060, 0.90)
		kit.stain(Vector3(0.0, -deep[3].y, 0.05), 0.090, 0.85)
		for q: Vector3 in [Vector3(1.6485, 1.05, 0.03), Vector3(1.703, 0.953, 0.03), Vector3(1.876, 1.790, 0.03)]:
			kit.stain(_at(q.x * s, q.y), q.z, 0.75)
	for n in 15:
		var x := kit.rand(-1.25, 1.25)
		var y: float = [crease, Wall.up(OVER[2].y), Wall.up(UNDER[1].y)][n % 3]
		var z := UNDER[1].x if n % 3 == 2 else OVER[1].x
		kit.scuff(Vector3(x, y, z), Vector3(x + kit.rand(0.02, 0.15), y, z), Vector3(0.0, 0.4 if n % 3 != 1 else -0.4, 1.0), kit.rand(0.9, 1.1), kit.rand(0.013, 0.026))
	# paint flaked off in clusters of specks, most of them by an edge
	for n in 9:
		var low := n % 3 == 0
		var at := Vector3(kit.rand(-1.22, 1.22), crease - kit.rand(0.0, 0.05), OVER[1].x)
		if low:
			at = Vector3(at.x, Wall.up(UNDER[1].y) - kit.rand(0.0, 0.06), UNDER[1].x)
		elif n % 3 == 1:
			at = Vector3(signf(at.x) * kit.rand(_across(SEAM_DOWN) + 0.03, far - 0.03), kit.rand(0.9, 1.7), FIELD)
		for m in 5:
			var on := at + Vector3(kit.rand(-0.045, 0.045), kit.rand(-0.02, 0.02), 0.0)
			kit.rub(on, on + Vector3(kit.rand(0.004, 0.012), 0.0, 0.0), Vector3.BACK, kit.rand(0.0085, 0.015), kit.rand(0.95, 1.25))
