extends RefCounted
## A roof slab of a base: a white steel frame with orange trims round a plain panel one can walk on, and hung under it a ceiling of
## four large lit panes between grey ribs, latched to a plate in the middle. The approved picture draws that hood three times as
## deep; here it leaves room to walk under it. Its height is that of the room under it: the floor lies at y 0.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024

const WHITE := Color("d6d8de")
const PANEL := Color("6c7b98")
const ORANGE := Color("b84d04")
const RIB := Color("a5a7a6")
const DARK := Color("37383b")
const PANE := Color("ffe6c0")
const LINE := Color("4a4039")
## The seams between the corner blocks and the bars, from the middle of a side.
const SEAM := 0.823

const HALF := MachineModels.PIECE_SIZE * 0.5
## The slab: its top, where its slope ends, its lower side, and the panel in it.
const TOP := 3.140
const RIM := TOP - 0.099
const LOW := TOP - 0.226
const FLOOR := TOP - 0.028
## What its corners take off, how wide the slope is and what the corners take off inside that, and half the opening with its corners.
const CUT := 0.261
const EDGE := 0.184
const EDGE_CUT := 0.175
const OPENING := Vector2(1.082, 0.171)
## A trim from the side: how far out from the middle, and over the slab's top; half its length above and below.
const TRIM: PackedVector2Array = [Vector2(1.392, -0.0292), Vector2(1.522, -0.100), Vector2(1.522, -0.240), Vector2(1.488, -0.240), Vector2(1.362, -0.040)]
const TRIM_LONG := Vector2(0.820, 0.925)
## The hood: half its width and what its corners take off where it leaves the slab, where the corners of the plate under it lie, and
## how deep.
const HOOD := Vector2(1.335, 0.300)
const PLATE := 0.840
const DEEP := LOW - 0.470
## In the hood's sides: how wide the rib round the sunk sheet is and how deep that lies. In its windows: the margin, the width of the
## frame, what the lower corners take off, and how wide and deep the way in to the pane is.
const RIB_WIDE := 0.082
const SHEET := 0.040
const MARGIN := 0.050
const FRAME := 0.072
const NOTCH := 0.150
const REVEAL := Vector2(0.040, 0.060)


static func build(kit: Kit) -> void:
	kit.neat = true
	_slab(kit)
	_hood(kit)
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO))
		_trim(kit)
		_side(kit)
		_window(kit)
		kit.pop()
	_lines(kit)


static func _flat(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _ring(half: Vector2) -> PackedVector2Array:
	return Kit.oct(half.x * 2.0, half.x * 2.0, half.y)


static func _slab(kit: Kit) -> void:
	var rim := _ring(Vector2(HALF, CUT))
	var top := _ring(Vector2(HALF - EDGE, EDGE_CUT))
	var hole := _ring(OPENING)
	var hood := _ring(HOOD - Vector2(0.02, 0.0))
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in 8:
		var j := (k + 1) % 8
		var out := _flat((rim[k] + rim[j]).normalized(), 0.0)
		faces.append(PackedVector3Array([_flat(rim[k], RIM), _flat(rim[j], RIM), _flat(top[j], TOP), _flat(top[k], TOP)]))
		faces.append(PackedVector3Array([_flat(top[k], TOP), _flat(top[j], TOP), _flat(hole[j], TOP), _flat(hole[k], TOP)]))
		faces.append(PackedVector3Array([_flat(rim[k], LOW), _flat(rim[j], LOW), _flat(rim[j], RIM), _flat(rim[k], RIM)]))
		faces.append(PackedVector3Array([_flat(rim[k], LOW), _flat(rim[j], LOW), _flat(hood[j], LOW), _flat(hood[k], LOW)]))
		faces.append(PackedVector3Array([_flat(hole[k], TOP), _flat(hole[j], TOP), _flat(hole[j], FLOOR), _flat(hole[k], FLOOR)]))
		outs.append_array([out + Vector3.UP, Vector3.UP, out, Vector3.DOWN, Vector3.UP * 0.3 - out])
	kit.use(Stuff.COATED, WHITE, 0.90, 0.42)
	kit.clean(0.24)
	kit.solid(faces, 0.009, 0.0, outs)
	kit.use(Stuff.COATED, PANEL, 0.30, 0.40)
	kit.clean(0.72)
	var sheet := PackedVector3Array()
	for q in hole:
		sheet.append(_flat(q, FLOOR))
	kit.plane(sheet, Vector3.UP)
	# paint worn off along the corner blocks' edges
	for k in 8:
		var a := _flat(rim[k], RIM)
		var b := _flat(rim[(k + 1) % 8], RIM)
		var up := _flat(top[k], TOP)
		var out := _flat(rim[k].normalized(), 0.6)
		kit.scuff(a, up, out, kit.rand(0.85, 1.1), kit.rand(0.012, 0.022))
		for low: float in [RIM, LOW]:
			var from := Vector3(a.x, low, a.z)
			var to := Vector3(b.x, low, b.z)
			if k % 2 == 0:
				kit.scuff(from, from.lerp(to, 0.13), out, kit.rand(0.85, 1.1), kit.rand(0.010, 0.017))
				kit.scuff(from.lerp(to, 0.87), to, out, kit.rand(0.85, 1.1), kit.rand(0.010, 0.017))
			else:
				kit.scuff(from, to, out, kit.rand(0.90, 1.1), kit.rand(0.011, 0.019))
		for n in 2:
			var at := a.lerp(up, kit.rand(0.1, 0.9))
			kit.rub(at, at, out, kit.rand(0.020, 0.045), kit.rand(1.0, 1.4))
		# worst where three faces meet
		kit.rub(up, up.lerp(a, 0.12), out, kit.rand(0.045, 0.078), kit.rand(1.35, 1.75))
		var on := _flat(top[(k + 1) % 8], TOP)
		if k % 2 == 1:
			kit.scuff(up, on, out, kit.rand(1.0, 1.2), kit.rand(0.013, 0.024))
		else:
			kit.scuff(up, up.lerp(on, 0.10), out, 1.1, 0.020)
			kit.scuff(on, on.lerp(up, 0.10), out, 1.1, 0.020)
	# rust and dust in the opening
	for k in 8:
		var a := _flat(hole[k], FLOOR)
		var b := _flat(hole[(k + 1) % 8], FLOOR)
		kit.stain_along(a, b, kit.rand(0.07, 0.12), kit.rand(0.70, 0.95))
		if k in [6, 7, 2, 3, 4]:
			kit.stain(a * Vector3(0.94, 1.0, 0.94), kit.rand(0.26, 0.42), kit.rand(0.75, 1.0))
	for n in 5:
		var at := _flat(hole[(n * 3 + 1) % 8], FLOOR).lerp(_flat(hole[(n * 3 + 2) % 8], FLOOR), kit.rand(0.2, 0.8))
		kit.stain(at * Vector3(0.96, 1.0, 0.96), kit.rand(0.16, 0.32), kit.rand(0.65, 0.90))


# An orange trim that lies on the slope of one side and hangs over its edge.
static func _trim(kit: Kit) -> void:
	var faces: Array[PackedVector3Array] = []
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for q in TRIM:
		var x := remap(q.x, TRIM[0].x, TRIM[1].x, TRIM_LONG.x, TRIM_LONG.y)
		left.append(Vector3(-x, TOP + q.y, q.x))
		right.append(Vector3(x, TOP + q.y, q.x))
	var outs := PackedVector3Array([Vector3(0.0, 1.0, 0.6), Vector3.BACK, Vector3.DOWN, Vector3(0.0, 1.0, -0.3), Vector3.LEFT, Vector3.RIGHT])
	for k: int in [0, 1, 2, 4]:
		var j := (k + 1) % TRIM.size()
		faces.append(PackedVector3Array([left[k], right[k], right[j], left[j]]))
	faces.append(left)
	faces.append(right)
	kit.use(Stuff.COATED, ORANGE, 0.92, 0.36)
	kit.clean(0.22)
	kit.polish = Color(0.40, 0.27, 0.19, 0.40)
	kit.solid(faces, 0.007, 0.0, outs)
	kit.polish.a = 0.0
	var brow := (left[1] + right[1]) * 0.5
	for n in 5:
		var at := brow + Vector3(kit.rand(-0.88, 0.70), 0.0, 0.0)
		kit.scuff(at, at + Vector3(kit.rand(0.05, 0.25), 0.0, 0.0), Vector3(0.0, 1.0, 1.0), kit.rand(0.85, 1.15), kit.rand(0.010, 0.022))
	# its rim is bare in places, and things dragged over it have left scrapes
	for k: int in [0, 1, 2]:
		for n in 4:
			var from := left[k].lerp(right[k], kit.rand(0.0, 0.85))
			kit.scuff(from, from + Vector3(kit.rand(0.08, 0.35), 0.0, 0.0), outs[mini(k, 1)] + outs[k], kit.rand(0.85, 1.1), kit.rand(0.010, 0.020))
	for n in 7:
		var x := clampf(kit.rand(-0.85, 0.85), -0.76, 0.76)
		var share := kit.rand(0.0, 0.45)
		var high := left[0].lerp(left[1], share)
		var low := left[0].lerp(left[1], share + kit.rand(0.25, 0.55))
		kit.rub(Vector3(x, high.y, high.z), Vector3(x + kit.rand(-0.07, 0.03), low.y, low.z), Vector3(0.0, 1.0, 0.6), kit.rand(0.010, 0.030), kit.rand(1.0, 1.5))
	for s: float in [-1.0, 1.0]:
		var end := right[1] if s > 0.0 else left[1]
		kit.rub(end, end + Vector3(-0.02 * s, -0.05, 0.0), Vector3(s, 0.5, 1.0), kit.rand(0.040, 0.062), kit.rand(1.3, 1.7))
		kit.scuff(end, right[0] if s > 0.0 else left[0], Vector3(s, 1.0, 0.0), 1.05, 0.018)
		kit.scuff(end + Vector3(0.0, -0.14, 0.0), end + Vector3(-0.3 * s, -0.14, 0.0), Vector3(0.0, -0.6, 1.0), 1.0, 0.016)
		kit.stain_along(end + Vector3(0.0, -0.13, -0.02), end + Vector3(0.0, 0.0, -0.02), 0.045, 0.85)
		var foot := Vector3(TRIM_LONG.x * s, TOP - 0.030, TRIM[0].x)
		kit.stain_along(foot, foot - Vector3(kit.rand(0.2, 0.7) * s, 0.0, 0.0), 0.030, 0.75)


# How the hood's front side lies: x along it, y out of it, z down it; it starts at the plate's corner.
static func _side_frame() -> Transform3D:
	var up := Vector3(0.0, LOW - DEEP, HOOD.x - PLATE).normalized()
	return Transform3D(Basis(Vector3.RIGHT, Vector3.RIGHT.cross(up), -up), Vector3(0.0, DEEP, PLATE))


# How the window right of that lies, from the middle of the plate's edge.
static func _window_frame() -> Transform3D:
	var along := Vector3(1.0, 0.0, -1.0).normalized()
	var foot := Vector3(PLATE * 0.5, DEEP, PLATE * 0.5)
	var up := (Vector3(HOOD.x - HOOD.y * 0.5, LOW, HOOD.x - HOOD.y * 0.5) - foot).normalized()
	return Transform3D(Basis(along, along.cross(up), -up), foot)


# The outline of a side and of a window (x along, y down), and of a window's frame, drawn in by `by`.
static func _side_plan() -> PackedVector2Array:
	var high := Vector2(LOW - DEEP, HOOD.x - PLATE).length()
	return PackedVector2Array([Vector2.ZERO, Vector2(HOOD.x - HOOD.y, -high), Vector2(HOOD.y - HOOD.x, -high)])


static func _window_plan() -> PackedVector2Array:
	var frame := _window_frame()
	var top := frame.affine_inverse() * Vector3(HOOD.x, LOW, HOOD.x - HOOD.y)
	return PackedVector2Array([Vector2(-PLATE * sqrt(0.5), 0.0), Vector2(PLATE * sqrt(0.5), 0.0), Vector2(top.x, top.z), Vector2(-top.x, top.z)])


static func _pane_plan(by: float) -> PackedVector2Array:
	var plan := Kit.inset(_window_plan(), MARGIN)
	var cut := PackedVector2Array([plan[0].move_toward(plan[1], NOTCH), plan[1].move_toward(plan[0], NOTCH), plan[1].move_toward(plan[2], NOTCH), plan[2], plan[3], plan[0].move_toward(plan[3], NOTCH)])
	return Kit.inset(cut, by) if by > 0.0 else cut


static func _hood(kit: Kit) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var plate := PackedVector3Array()
	var side := _side_plan()
	var inner := Kit.inset(side, RIB_WIDE)
	var window := _window_plan()
	var hole := _pane_plan(FRAME * 0.5)
	# the window's margin, cut in halves
	var half := PackedVector2Array([Vector2(0.0, 0.0), window[1], window[2], Vector2(0.0, window[2].y), Vector2(0.0, hole[3].y), hole[3], hole[2], hole[1], Vector2(0.0, hole[1].y)])
	if Geometry2D.is_polygon_clockwise(half):
		half.reverse()
	var pieces := Geometry2D.decompose_polygon_in_convex(half)
	for k in 4:
		var turn := Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		var at := turn * _side_frame()
		var rim := PackedVector3Array()
		var lip := PackedVector3Array()
		var deep := PackedVector3Array()
		for n in 3:
			rim.append(at * Vector3(side[n].x, 0.0, side[n].y))
			lip.append(at * Vector3(inner[n].x, 0.0, inner[n].y))
			deep.append(at * Vector3(inner[n].x, -SHEET, inner[n].y))
		Kit.between(rim, lip, at.basis.y, faces, outs)
		Kit.walls(lip, deep, at.basis.y, faces, outs)
		at = turn * _window_frame()
		for piece: PackedVector2Array in pieces:
			for s: float in [-1.0, 1.0]:
				var face := PackedVector3Array()
				for q in piece:
					face.append(at * Vector3(q.x * s, 0.0, q.y))
				faces.append(face)
				outs.append(at.basis.y)
		plate.append(turn * Vector3(0.0, DEEP, PLATE))
	faces.append(plate)
	outs.append(Vector3.DOWN)
	kit.use(Stuff.COATED, RIB, 0.70, 0.46)
	kit.clean(0.20)
	kit.solid(faces, 0.009, 0.0, outs)
	for k in 4:
		var a := plate[k]
		var b := plate[(k + 1) % 4]
		for n in 2:
			var from := a.lerp(b, kit.rand(0.2, 0.7))
			kit.scuff(from, from.lerp(b, 0.25), Vector3.DOWN + (a + b).normalized() * 0.5, kit.rand(0.8, 1.0), kit.rand(0.008, 0.015))


# What lies in a side of the hood: a sheet with a small actuator on it, and the latch at its lower corner.
static func _side(kit: Kit) -> void:
	kit.push(_side_frame())
	var inner := Kit.inset(_side_plan(), RIB_WIDE)
	var sheet := PackedVector3Array()
	for q in inner:
		sheet.append(Vector3(q.x, -SHEET, q.y))
	kit.use(Stuff.PAINT, Color("6d7787"), 0.12, 0.42)
	kit.clean(0.25)
	kit.plane(sheet, Vector3.UP)
	kit.use(Stuff.PAINT, Color("a6a8a7"), 0.20, 0.50)
	kit.clean(0.30)
	kit.block(Vector3(0.02, -SHEET + 0.035, -0.440), Vector3(0.150, 0.070, 0.120), 0.006, 0.5, Basis.IDENTITY, [Vector3.DOWN])
	kit.block(Vector3(0.185, -SHEET + 0.026, -0.500), Vector3(0.100, 0.052, 0.074), 0.006, 0.5, Basis.IDENTITY, [Vector3.DOWN])
	kit.block(Vector3(-0.105, -SHEET + 0.026, -0.380), Vector3(0.090, 0.052, 0.060), 0.006, 0.5, Basis.IDENTITY, [Vector3.DOWN])
	kit.use(Stuff.BRUSHED, Color("dfe1e2"), 0.10, 0.50)
	kit.clean(0.35)
	kit.tube(PackedVector3Array([Vector3(-0.26, -SHEET + 0.034, -0.500), Vector3(0.150, -SHEET + 0.034, -0.500)]), 0.017, 8)
	kit.tube(PackedVector3Array([Vector3(0.02, -SHEET + 0.030, -0.390), Vector3(0.02, -SHEET + 0.030, -0.255)]), 0.015, 8)
	kit.stain(Vector3(0.0, -SHEET, -0.44), 0.14, 0.60)
	for n in 3:
		kit.stain_along(sheet[n], sheet[(n + 1) % 3], 0.035, 0.75)
	# the latch
	kit.use(Stuff.PAINT, Color("2c2d2f"), 0.30, 0.50)
	kit.clean(0.30)
	kit.polish = Color(0.60, 0.61, 0.62, 0.35)
	kit.block(Vector3(0.0, 0.016, 0.004), Vector3(0.300, 0.084, 0.100), 0.010, 0.8, Basis.IDENTITY)
	kit.block(Vector3(0.0, 0.014, -0.094), Vector3(0.226, 0.056, 0.110), 0.008, 0.8, Basis.IDENTITY)
	for s: float in [-1.0, 1.0]:
		kit.block(Vector3(0.078 * s, 0.036, -0.132), Vector3(0.066, 0.092, 0.176), 0.010, 0.8, Basis.IDENTITY)
	kit.polish.a = 0.0
	kit.use(Stuff.BRUSHED, Color("c9cbcb"), 0.16, 0.48)
	kit.clean(0.30)
	kit.tube(PackedVector3Array([Vector3(-0.045, 0.052, -0.172), Vector3(0.045, 0.052, -0.172)]), 0.014, 8)
	kit.stain(Vector3(0.0, 0.0, -0.06), 0.21, 0.70)
	kit.pop()


# A window: a dark frame, the orange way in and the lit pane.
static func _window(kit: Kit) -> void:
	kit.push(_window_frame())
	kit.use(Stuff.COATED, DARK, 0.55, 0.48)
	kit.clean(0.22)
	kit.tiers([_pane_plan(0.0), _pane_plan(0.0), _pane_plan(FRAME), _pane_plan(FRAME)], [-0.002, 0.016, 0.016, -0.012], 0, 0.005, 0.0)
	kit.use(Stuff.COATED, Color("c65a0c"), 0.60, 0.42)
	kit.light(0.12, 0.2)
	kit.tiers([_pane_plan(FRAME), _pane_plan(FRAME + 0.006), _pane_plan(FRAME + REVEAL.x)], [-0.011, -0.011, -REVEAL.y], 0, 0.003, 0.0)
	kit.use(Stuff.PAINT, PANE, 0.0, 0.35)
	kit.light(1.5, 0.0)
	var pane := PackedVector3Array()
	for q in _pane_plan(FRAME + REVEAL.x):
		pane.append(Vector3(q.x, -REVEAL.y, q.y))
	kit.plane(pane, Vector3.UP)
	var rim := _pane_plan(FRAME * 0.5)
	for n in 6:
		var a := rim[n]
		var b := rim[(n + 1) % 6]
		var from := a.lerp(b, kit.rand(0.0, 0.6))
		var to := from.lerp(b, kit.rand(0.15, 0.4))
		kit.scuff(Vector3(from.x, 0.016, from.y), Vector3(to.x, 0.016, to.y), Vector3.UP, kit.rand(0.8, 1.0), kit.rand(0.008, 0.014))
	kit.pop()


static func _lines(kit: Kit) -> void:
	var slope := Vector3(0.0, EDGE, TOP - RIM).normalized()
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO))
		var x := SEAM
		for s: float in [-1.0, 1.0]:
			kit.joints([PackedVector3Array([Vector3(x * s, TOP, OPENING.x), Vector3(x * s, TOP, HALF - EDGE)])], Vector3.UP, LINE, 0.005)
			kit.joints([PackedVector3Array([Vector3(x * s, TOP, HALF - EDGE), Vector3(x * s, RIM, HALF)])], slope, LINE, 0.005)
			kit.stain_along(Vector3(x * s, TOP, OPENING.x), Vector3(x * s, TOP, HALF - EDGE), 0.016, 0.70)
			var at := Vector3(0.914 * s, TOP, 1.206)
			kit.flush_screw(at, Vector3.UP, 0.032, Color("a7a49e").darkened(kit.rand(0.0, 0.12)), Vector3(0.90, 0.52, 0.30), 0.5)
			kit.stain(at, 0.050, 0.45)
		# rust in the fold where the panel lies
		var edge := OPENING.x - OPENING.y
		kit.line(Vector3(-edge, FLOOR, OPENING.x), Vector3(edge, FLOOR, OPENING.x), Vector3.UP, Color("9c4a12", 0.80), 0.005, 0.42, 0.060)
		kit.line(Vector3(edge, FLOOR, OPENING.x), Vector3(OPENING.x, FLOOR, edge), Vector3.UP, Color("9c4a12", 0.80), 0.005, 0.50, 0.110)
		kit.pop()
	# the plate under the hood
	var ring := PackedVector3Array()
	for q: Vector2 in [Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)]:
		ring.append(_flat(q * (PLATE - 0.150), DEEP))
	kit.joints([ring], Vector3.DOWN, LINE, 0.005)
	for n in 4:
		var middle := (ring[n] + ring[n + 1]) * 0.5
		for t: float in [0.18, 0.82]:
			kit.flush_screw(ring[n].lerp(ring[n + 1], t).move_toward(Vector3(0.0, DEEP, 0.0), 0.048), Vector3.DOWN, 0.022, Color("9b9994").darkened(kit.rand(0.0, 0.12)), Vector3(0.88, 0.50, 0.30), 0.5)
		kit.stain(middle, 0.05, 0.45)
