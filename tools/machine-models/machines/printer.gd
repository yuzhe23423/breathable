extends RefCounted
## The nutrient printer: a cream case between an orange plinth and an orange lid, open in front to a white chamber where the print head
## rides a rail over its tray of green paste; the jar that feeds it stands on the lid. Measured off the approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024
## The picture's units in metres.
const SCALE := 0.81

const CREAM := Color("e0d1bc")
const WHITE := Color("e2e0db")
const ORANGE := Color("b8510d")
const HEAD_ORANGE := Color("b4500e")
const PASTE := Color("8ab600")
const TRAY := Color("93ba22")
const CAP := Color("b2afab")
const DARK := Color("4a4846")
const LINE := Color("3a332b")
const CYAN := Color("02d8e4")

## The plinth: half its width and depth and what its corners take off; it stands on two feet, `ARCH` being half the gap between them at
## the floor and at its top, and how high that is; the height of its edge and of its top, and how far the slope between them goes in.
const PLINTH := Vector2(1.021, 0.777)
const PLINTH_CUT := Vector2(0.140, 0.130)
const ARCH := Vector3(0.577, 0.520, 0.099)
const PLINTH_EDGE := 0.192
const PLINTH_TOP := 0.249
const PLINTH_IN := 0.055
## The case: from `CASE_LOW`, sloping out until `CASE_EDGE`, to `CASE_TOP` under the lid.
const CASE := Vector2(0.992, 0.675)
const CASE_CUT := Vector2(0.091, 0.075)
const CASE_LOW := 0.247
const CASE_EDGE := 0.325
const CASE_IN := 0.078
const CASE_TOP := 1.941
## Its mouth: half its width at the sides, at its lower and at its upper edge, and the heights of those edges and of its lower corners.
const MOUTH_X := Vector3(0.837, 0.806, 0.800)
const MOUTH_LOW := 0.903
const MOUTH_CORNER := 0.931
const MOUTH_HIGH := 1.982
## The chamber behind it: half its width, its floor and ceiling, and where it begins and ends.
const ROOM_X := 0.795
const ROOM_FLOOR := 0.944
const ROOM_TOP := 1.878
const ROOM_FRONT := 0.613
const ROOM_BACK := -0.408
const SILL := 0.505
## The light in the front: half its length, its lower and its upper edge.
const SLIT := Vector3(0.303, 0.779, 0.827)
const LID := Vector2(1.0, 0.681)
const LID_CUT := Vector2(0.095, 0.091)
const LID_LOW := 1.937
const LID_EDGE := 2.033
const LID_TOP := 2.109
const LID_HIGH := Vector2(0.946, 0.616)
const LID_HIGH_CUT := Vector2(0.069, 0.067)
const COVER := Vector2(0.852, 0.489)
## The rail's front and back (z), its lower and upper edge.
const RAIL_Z := Vector2(0.030, -0.044)
const RAIL_Y := Vector2(1.404, 1.596)
## The print head: its left and right side, front and back, lower and upper edge.
const HEAD_X := Vector2(-0.130, 0.111)
const HEAD_Z := Vector2(0.134, -0.139)
const HEAD_Y := Vector2(1.323, 1.668)
const NOZZLE := Vector2(0.0, 0.030)
## The tray: its middle (x, z), half its size, and its rim.
const TRAY_AT := Vector2(0.018, 0.172)
const TRAY_HALF := Vector2(0.326, 0.235)
const TRAY_CUT := 0.036
const TRAY_TOP := 1.047
const JAR := Vector2(0.028, -0.033)


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.push(Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO))
	_plinth(kit)
	_case(kit)
	_panels(kit)
	_chamber(kit)
	_rail(kit)
	_head(kit)
	_tray(kit)
	_lid(kit)
	_jar(kit)
	kit.pop()


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _oct(half: Vector2, cut: Vector2) -> PackedVector2Array:
	var c := half - cut
	return PackedVector2Array([Vector2(-c.x, half.y), Vector2(c.x, half.y), Vector2(half.x, c.y), Vector2(half.x, -c.y), Vector2(c.x, -half.y), Vector2(-c.x, -half.y), Vector2(-half.x, -c.y), Vector2(-half.x, c.y)])


# The outward side of the edge from corner `k` of such a ground plan.
static func _out(plan: PackedVector2Array, k: int) -> Vector3:
	var along := plan[(k + 1) % plan.size()] - plan[k]
	return Vector3(-along.y, 0.0, along.x).normalized()


static func _corner_out(plan: PackedVector2Array, k: int) -> Vector3:
	return (_out(plan, (k + 7) % 8) + _out(plan, k)).normalized()


# Adds the upright face `outline` (x, y) at depth `z` in convex pieces.
static func _upright(outline: PackedVector2Array, z: float, out: Vector3, faces: Array[PackedVector3Array], outs: PackedVector3Array) -> void:
	for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(outline):
		var face := PackedVector3Array()
		for q in piece:
			face.append(Vector3(q.x, q.y, z))
		faces.append(face)
		outs.append(out)


# --- the plinth ---

static func _plinth(kit: Kit) -> void:
	kit.use(Stuff.SPECKLED, ORANGE, 0.62, 0.42)
	kit.clean(0.45)
	var plan := _oct(PLINTH, PLINTH_CUT)
	var high := Kit.inset(plan, PLINTH_IN)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var top := PackedVector3Array()
	var c := PLINTH.x - PLINTH_CUT.x
	for k in 8:
		var j := (k + 1) % 8
		var out := _out(plan, k)
		top.append(_at(high[k], PLINTH_TOP))
		faces.append(PackedVector3Array([_at(plan[k], PLINTH_EDGE), _at(plan[j], PLINTH_EDGE), _at(high[j], PLINTH_TOP), _at(high[k], PLINTH_TOP)]))
		outs.append(out + Vector3.UP)
		if k == 0 or k == 4:
			_upright(PackedVector2Array([Vector2(-c, 0.0), Vector2(-ARCH.x, 0.0), Vector2(-ARCH.y, ARCH.z), Vector2(ARCH.y, ARCH.z), Vector2(ARCH.x, 0.0), Vector2(c, 0.0), Vector2(c, PLINTH_EDGE), Vector2(-c, PLINTH_EDGE)]),
				plan[k].y, out, faces, outs)
		else:
			faces.append(PackedVector3Array([_at(plan[k], 0.0), _at(plan[j], 0.0), _at(plan[j], PLINTH_EDGE), _at(plan[k], PLINTH_EDGE)]))
			outs.append(out)
	faces.append(top)
	outs.append(Vector3.UP)
	var z := PLINTH.y
	for side: float in [-1.0, 1.0]:
		faces.append(PackedVector3Array([Vector3(ARCH.x * side, 0.0, z), Vector3(ARCH.y * side, ARCH.z, z), Vector3(ARCH.y * side, ARCH.z, -z), Vector3(ARCH.x * side, 0.0, -z)]))
		outs.append(Vector3(-side, -0.5, 0.0))
	faces.append(PackedVector3Array([Vector3(-ARCH.y, ARCH.z, z), Vector3(ARCH.y, ARCH.z, z), Vector3(ARCH.y, ARCH.z, -z), Vector3(-ARCH.y, ARCH.z, -z)]))
	outs.append(Vector3.DOWN)
	kit.solid(faces, 0.009, 0.0, outs)
	for k in 8:
		var j := (k + 1) % 8
		var a := plan[k]
		var b := plan[j]
		var out := _out(plan, k)
		kit.scuff(_at(a, PLINTH_EDGE), _at(b, PLINTH_EDGE), out + Vector3.UP * 0.7, 0.74, 0.0125)
		kit.stain_along(_at(high[k], PLINTH_TOP), _at(high[j], PLINTH_TOP), 0.060, 0.85)
		kit.stain_along(_at(a, 0.0), _at(b, 0.0), 0.026, 0.50)
		for n in maxi(1, roundi(a.distance_to(b) * 4.0)):
			kit.stain(_at(a.lerp(b, kit.rand(0.0, 1.0)), kit.rand(0.0, PLINTH_EDGE)), kit.rand(0.06, 0.16), kit.rand(0.35, 0.80))
		var corner := _corner_out(plan, k)
		kit.scuff(_at(a, 0.0), _at(a, PLINTH_EDGE), corner, 0.85, 0.012)
		kit.rub(_at(a, PLINTH_EDGE), _at(a, PLINTH_EDGE - 0.014), corner, 0.030, 1.25)
		kit.rub(_at(a, PLINTH_EDGE), _at(a.lerp(high[k], 0.35), PLINTH_EDGE + 0.030), corner + Vector3.UP, 0.026, 1.20)
		kit.stain(_at(a.lerp(b, kit.rand(0.05, 0.25)), kit.rand(0.03, 0.10)), 0.13, 0.90)
		kit.stain(_at(a.lerp(high[k], 0.6), PLINTH_EDGE + 0.03), 0.13, 0.85)
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			kit.scuff(Vector3(ARCH.x * side, 0.0, z * end), Vector3(ARCH.y * side, ARCH.z, z * end), Vector3(-side, -0.3, end), 0.80, 0.010)
			kit.scuff(Vector3(c * side, 0.004, z * end), Vector3(ARCH.x * side, 0.004, z * end), Vector3(0.0, 0.0, end), 0.62, 0.011)
	for end: float in [-1.0, 1.0]:
		kit.scuff(Vector3(-ARCH.y, ARCH.z, z * end), Vector3(ARCH.y, ARCH.z, z * end), Vector3(0.0, -0.5, end), 0.66, 0.010)


# --- the case ---

static func _case(kit: Kit) -> void:
	kit.use(Stuff.SPECKLED, CREAM, 0.62)
	kit.clean(0.40)
	var plan := _oct(CASE, CASE_CUT)
	var foot := Kit.inset(plan, CASE_IN)
	var front := CASE.y
	var c := CASE.x - CASE_CUT.x
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in 8:
		var j := (k + 1) % 8
		var out := _out(plan, k)
		if k == 0:
			# cut in two under the middle of the front, which is put together from two halves
			for half: Array in [[plan[0].x, 0.0, foot[0].x], [plan[1].x, 0.0, foot[1].x]]:
				faces.append(PackedVector3Array([Vector3(half[2], CASE_LOW, foot[0].y), Vector3(0.0, CASE_LOW, foot[0].y), Vector3(0.0, CASE_EDGE, front), Vector3(half[0], CASE_EDGE, front)]))
				outs.append(out + Vector3.DOWN)
			continue
		faces.append(PackedVector3Array([_at(foot[k], CASE_LOW), _at(foot[j], CASE_LOW), _at(plan[j], CASE_EDGE), _at(plan[k], CASE_EDGE)]))
		outs.append(out + Vector3.DOWN)
		faces.append(PackedVector3Array([_at(plan[k], CASE_EDGE), _at(plan[j], CASE_EDGE), _at(plan[j], CASE_TOP), _at(plan[k], CASE_TOP)]))
		outs.append(out)
	for side: float in [-1.0, 1.0]:
		_upright(PackedVector2Array([Vector2(0.0, CASE_EDGE), Vector2(c * side, CASE_EDGE), Vector2(c * side, CASE_TOP), Vector2(MOUTH_X.x * side, CASE_TOP), Vector2(MOUTH_X.x * side, MOUTH_CORNER), Vector2(MOUTH_X.y * side, MOUTH_LOW),
			Vector2(0.0, MOUTH_LOW), Vector2(0.0, SLIT.z), Vector2(SLIT.x * side, SLIT.z), Vector2(SLIT.x * side, SLIT.y), Vector2(0.0, SLIT.y)]), front, Vector3.BACK, faces, outs)
		# the sides of the mouth slope in to the chamber
		var low := Vector3(MOUTH_X.x * side, MOUTH_CORNER, front)
		var high := Vector3(MOUTH_X.x * side, CASE_TOP, front)
		var in_low := Vector3(ROOM_X * side, ROOM_FLOOR - 0.016, ROOM_FRONT)
		var in_high := Vector3(ROOM_X * side, ROOM_TOP, ROOM_FRONT)
		faces.append(PackedVector3Array([low, high, in_high, in_low]))
		outs.append(Vector3(-side, 0.0, 1.0))
		faces.append(PackedVector3Array([low, Vector3(MOUTH_X.y * side, MOUTH_LOW, front), in_low]))
		outs.append(Vector3(-side, 1.0, 1.0))
		faces.append(PackedVector3Array([high, Vector3(MOUTH_X.z * side, MOUTH_HIGH, front), in_high]))
		outs.append(Vector3(-side, -1.0, 1.0))
		faces.append(PackedVector3Array([Vector3(MOUTH_X.y * side, MOUTH_LOW, front), Vector3(0.0, MOUTH_LOW, front), Vector3(0.0, in_low.y, ROOM_FRONT), in_low]))
		outs.append(Vector3(0.0, 1.0, 1.0))
	faces.append(PackedVector3Array([Vector3(-MOUTH_X.z, MOUTH_HIGH, front), Vector3(MOUTH_X.z, MOUTH_HIGH, front), Vector3(ROOM_X, ROOM_TOP, ROOM_FRONT), Vector3(-ROOM_X, ROOM_TOP, ROOM_FRONT)]))
	outs.append(Vector3(0.0, -1.0, 1.0))
	var first := kit.corners()
	kit.solid(faces, 0.0085, 0.0, outs)
	kit.glance(first, Vector3.DOWN, Color("ffe9d6"), 1.35)
	for k in 8:
		var j := (k + 1) % 8
		var a := plan[k]
		var b := plan[j]
		var out := _out(plan, k)
		kit.scuff(_at(a, CASE_EDGE), _at(b, CASE_EDGE), out + Vector3.DOWN * 0.6, 0.86, 0.0068)
		kit.stain_along(_at(foot[k], CASE_LOW), _at(foot[j], CASE_LOW), 0.050, 0.62)
		kit.stain_along(_at(a, CASE_TOP), _at(b, CASE_TOP), 0.022, 0.55)
		var corner := _corner_out(plan, k)
		kit.scuff(_at(a, CASE_EDGE), _at(a, CASE_TOP), corner, 0.96, 0.0066)
		kit.rub(_at(a, CASE_EDGE), _at(a, CASE_EDGE + 0.03), corner, 0.014, 0.90)
		for n in 3:
			kit.stain(_at(a.lerp(b, kit.rand(0.0, 0.12)), CASE_EDGE + kit.rand(-0.03, 0.09)), kit.rand(0.06, 0.13), kit.rand(0.45, 0.80))
		for n in 2:
			kit.stain(_at(a, CASE_TOP - kit.rand(0.0, 0.10)), kit.rand(0.05, 0.11), kit.rand(0.45, 0.80))
		if k in [2, 3, 6, 7]:
			for n in 3:
				var along := _at(a.lerp(b, kit.rand(0.05, 0.95)), CASE_TOP - 0.01)
				kit.drip(along, along, kit.rand(0.35, 0.95), kit.rand(0.012, 0.030), kit.rand(0.40, 0.60))
	for side: float in [-1.0, 1.0]:
		kit.scuff(Vector3(MOUTH_X.x * side, MOUTH_CORNER, front), Vector3(MOUTH_X.x * side, CASE_TOP, front), Vector3(-side, 0.0, 1.0), 0.90, 0.0064)
		kit.scuff(Vector3(MOUTH_X.x * side, MOUTH_CORNER, front), Vector3(MOUTH_X.y * side, MOUTH_LOW, front), Vector3(-side, 1.0, 1.0), 0.95, 0.0070)
		kit.scuff(Vector3(ROOM_X * side, ROOM_FLOOR, ROOM_FRONT), Vector3(ROOM_X * side, ROOM_TOP, ROOM_FRONT), Vector3(-side, 0.0, 0.4), 0.72, 0.0056)
		kit.stain(Vector3(MOUTH_X.y * side, MOUTH_LOW, front), 0.05, 0.62)
	kit.scuff(Vector3(-MOUTH_X.y, MOUTH_LOW, front), Vector3(MOUTH_X.y, MOUTH_LOW, front), Vector3(0.0, 1.0, 1.0), 0.92, 0.0068)
	kit.scuff(Vector3(-ROOM_X, ROOM_TOP, ROOM_FRONT), Vector3(ROOM_X, ROOM_TOP, ROOM_FRONT), Vector3(0.0, -1.0, 0.4), 0.70, 0.0056)
	# the light set into the front
	const DEEP := 0.012
	kit.use(Stuff.PAINT, CREAM.darkened(0.10), 0.0, 0.5)
	kit.clean(0.3)
	var rim := PackedVector3Array([Vector3(-SLIT.x, SLIT.y, front), Vector3(SLIT.x, SLIT.y, front), Vector3(SLIT.x, SLIT.z, front), Vector3(-SLIT.x, SLIT.z, front)])
	for k in 4:
		var a := rim[k]
		var b := rim[(k + 1) % 4]
		kit.plane(PackedVector3Array([a, b, b + Vector3.FORWARD * DEEP, a + Vector3.FORWARD * DEEP]), Vector3(0.0, (SLIT.y + SLIT.z) * 0.5, 0.0) - (a + b) * 0.5 * Vector3(1.0, 1.0, 0.0))
	kit.use(Stuff.PAINT, CYAN, 0.0, 0.3)
	kit.light(0.86, 0.0)
	for k in 3:
		var from := lerpf(-SLIT.x, SLIT.x, k / 3.0)
		var to := lerpf(-SLIT.x, SLIT.x, (k + 1) / 3.0)
		kit.plane(PackedVector3Array([Vector3(from, SLIT.y, front - DEEP), Vector3(to, SLIT.y, front - DEEP), Vector3(to, SLIT.z, front - DEEP), Vector3(from, SLIT.z, front - DEEP)]), Vector3.BACK, false)


# Where its panels meet, their screws, and what the picture doesn't show: the back.
static func _panels(kit: Kit) -> void:
	var front := CASE.y
	var z := CASE.y - CASE_CUT.y - 0.006
	for side: float in [-1.0, 1.0]:
		var x := MOUTH_X.y * side
		kit.joints([PackedVector3Array([Vector3(x, CASE_EDGE + 0.003, front), Vector3(x, MOUTH_LOW - 0.003, front)])], Vector3.BACK, LINE, 0.0045)
		kit.joints([PackedVector3Array([Vector3(CASE.x * side, CASE_EDGE + 0.003, z), Vector3(CASE.x * side, CASE_TOP, z)]), PackedVector3Array([Vector3(CASE.x * side, CASE_EDGE + 0.003, -z), Vector3(CASE.x * side, CASE_TOP, -z)])], Vector3.RIGHT * side, LINE, 0.0045)
		kit.sunk_screw(Vector3(0.741 * side, 0.368, front), Vector3.BACK, 0.0195, 0.55)
		for deep: float in [-0.530, 0.515]:
			for y: float in [0.399, 1.853]:
				kit.sunk_screw(Vector3(CASE.x * side, y, deep), Vector3.RIGHT * side, 0.0195, 0.75)
	# scratches on the front, where trays have knocked against it
	kit.fine(0.0026)
	for s: Array in [[-0.560, 0.845, -1.30, 0.13], [-0.660, 0.862, -0.9, 0.022], [-0.474, 0.790, -0.85, 0.020], [0.42, 0.52, 0.75, 0.07], [0.30, 0.815, 1.02, 0.045], [0.46, 0.83, -0.40, 0.03], [-0.10, 0.60, 0.35, 0.10], [0.66, 0.70, 0.95, 0.05]]:
		kit.use(Stuff.PAINT, CREAM.darkened(kit.rand(0.18, 0.36)), 0.0, 0.4)
		kit.clean(0.3)
		var from := Vector3(s[0], s[1], front + 0.0009)
		var way := Vector3(cos(float(s[2])), sin(float(s[2])), 0.0)
		var aside := Vector3(-way.y, way.x, 0.0) * 0.0013
		var middle := from + way * float(s[3]) * 0.5
		var to := from + way * float(s[3]) + aside
		kit.plane(PackedVector3Array([from, middle - aside, middle + aside]), Vector3.BACK)
		kit.plane(PackedVector3Array([to, middle + aside, middle - aside]), Vector3.BACK)
	kit.far_off()
	kit.end_fine()
	# the back
	var rear := -CASE.y
	kit.joints([PackedVector3Array([Vector3(-0.815, CASE_EDGE + 0.003, rear), Vector3(-0.815, CASE_TOP, rear)]), PackedVector3Array([Vector3(0.815, CASE_EDGE + 0.003, rear), Vector3(0.815, CASE_TOP, rear)]),
		PackedVector3Array([Vector3(-0.815, 1.120, rear), Vector3(0.815, 1.120, rear)])], Vector3.FORWARD, LINE, 0.0045)
	for x: float in [-0.745, 0.745]:
		for y: float in [0.399, 1.050, 1.190, 1.853]:
			kit.sunk_screw(Vector3(x, y, rear), Vector3.FORWARD, 0.0195, 0.6)
	kit.plate("plate_printer", Vector3(0.500, 1.620, rear), Vector3.FORWARD, 0.260)
	kit.push(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, rear)))
	kit.fine(0.012)
	kit.use(Stuff.PAINT, Color("17130f"), 0.0, 0.3)
	kit.clean(0.3)
	for k in 9:
		kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.560 - 0.034 * k)))
		kit.prism(Kit.rounded(Vector2(0.62, 0.016), 0.0075, 3), -0.002, 0.0006, 1, 0.0005, 0.0)
		kit.pop()
	kit.far_off()
	kit.slats(PackedVector3Array([Vector3(-0.31, 0.0006, -0.849), Vector3(0.31, 0.0006, -0.849), Vector3(0.31, 0.0006, -0.543), Vector3(-0.31, 0.0006, -0.543)]), Vector3.UP, Vector3.BACK, 0.034, 0.53, 0.0080, CREAM.darkened(0.05), 0.5)
	kit.end_fine()
	kit.pop()


# --- the chamber ---

static func _chamber(kit: Kit) -> void:
	kit.use(Stuff.SPECKLED, WHITE, 0.62, 0.52)
	kit.clean(0.12)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		faces.append(PackedVector3Array([Vector3(ROOM_X * side, ROOM_FLOOR, ROOM_FRONT), Vector3(ROOM_X * side, ROOM_TOP, ROOM_FRONT), Vector3(ROOM_X * side, ROOM_TOP, ROOM_BACK), Vector3(ROOM_X * side, ROOM_FLOOR, ROOM_BACK)]))
		outs.append(Vector3.LEFT * side)
	for y: float in [ROOM_FLOOR, ROOM_TOP]:
		faces.append(PackedVector3Array([Vector3(-ROOM_X, y, ROOM_FRONT), Vector3(ROOM_X, y, ROOM_FRONT), Vector3(ROOM_X, y, ROOM_BACK), Vector3(-ROOM_X, y, ROOM_BACK)]))
		outs.append(Vector3.UP if y == ROOM_FLOOR else Vector3.DOWN)
	faces.append(PackedVector3Array([Vector3(-ROOM_X, ROOM_FLOOR, ROOM_BACK), Vector3(ROOM_X, ROOM_FLOOR, ROOM_BACK), Vector3(ROOM_X, ROOM_TOP, ROOM_BACK), Vector3(-ROOM_X, ROOM_TOP, ROOM_BACK)]))
	outs.append(Vector3.BACK)
	kit.solid(faces, 0.006, 0.0, outs)
	for x: float in [-0.728, 0.728]:
		for z: float in [-0.350, 0.455]:
			kit.sunk_screw(Vector3(x, ROOM_FLOOR, z), Vector3.UP, 0.0185, 0.15)
	# behind the header, where only who bends down sees it: the bar that lights the chamber
	kit.use(Stuff.PAINT, Color("fff3e2"), 0.0, 0.4)
	kit.light(0.9, 0.0)
	kit.block(Vector3(0.0, ROOM_TOP - 0.006, 0.520), Vector3(1.20, 0.012, 0.030), 0.002, 0.0, Basis.IDENTITY, [Vector3.UP])
	kit.lamp(Vector3(0.0, 1.790, 0.420), Color("fff1df"), 0.36, 1.35, false, 0.0)
	kit.use(Stuff.COATED, ORANGE, 0.62, 0.46)
	kit.clean(0.35)
	kit.block(Vector3(0.0, ROOM_FLOOR - 0.0065, (SILL + ROOM_FRONT) * 0.5), Vector3(ROOM_X * 2.0, 0.019, ROOM_FRONT - SILL), 0.0035, 0.0, Basis.IDENTITY, [Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT])
	kit.scuff(Vector3(-ROOM_X, ROOM_FLOOR + 0.003, ROOM_FRONT), Vector3(ROOM_X, ROOM_FLOOR + 0.003, ROOM_FRONT), Vector3(0.0, 1.0, 1.0), 0.82, 0.0085)
	kit.rub(Vector3(-0.42, ROOM_FLOOR + 0.003, ROOM_FRONT), Vector3(-0.30, ROOM_FLOOR + 0.003, ROOM_FRONT), Vector3(0.0, 1.0, 1.0), 0.014, 1.0)


# The rail is drawn aluminium, with a slot on top and two in front.
static func _rail(kit: Kit) -> void:
	const BRIGHT := Color("d2d3d2")
	kit.use(Stuff.BRUSHED, BRIGHT, 0.20, 0.50)
	kit.clean(0.35)
	var f := RAIL_Z.x
	var deep := f - 0.034
	var top := RAIL_Y.y
	var outline := PackedVector2Array([Vector2(f, RAIL_Y.x), Vector2(f, 1.445), Vector2(deep, 1.445), Vector2(deep, 1.474), Vector2(f, 1.474), Vector2(f, 1.535), Vector2(deep, 1.535), Vector2(deep, 1.565), Vector2(f, 1.565), Vector2(f, top),
		Vector2(0.004, top), Vector2(0.004, top - 0.020), Vector2(-0.016, top - 0.020), Vector2(-0.016, top), Vector2(RAIL_Z.y, top), Vector2(RAIL_Z.y, RAIL_Y.x)])
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO))
	kit.fine(0.0040)
	kit.carve(outline, -ROOM_X, ROOM_X, 0, 0.0040, 0.25)
	kit.pop()
	kit.far_off()
	# Its slots seen edge-on are thinner than a pixel: from there on they are drawn on it.
	var strips := [[RAIL_Y.x, 1.445, 1.0], [1.445, 1.474, 0.58], [1.474, 1.535, 1.0], [1.535, 1.565, 0.58], [1.565, top, 1.0]]
	for s: Array in strips:
		kit.use(Stuff.BRUSHED, BRIGHT.darkened(1.0 - float(s[2])), 0.20, 0.50)
		kit.clean(0.35)
		kit.plane(PackedVector3Array([Vector3(-ROOM_X, s[0], f), Vector3(ROOM_X, s[0], f), Vector3(ROOM_X, s[1], f), Vector3(-ROOM_X, s[1], f)]), Vector3.BACK, false)
	for y: float in [RAIL_Y.x, top]:
		kit.plane(PackedVector3Array([Vector3(-ROOM_X, y, f), Vector3(ROOM_X, y, f), Vector3(ROOM_X, y, RAIL_Z.y), Vector3(-ROOM_X, y, RAIL_Z.y)]), Vector3.UP if y == top else Vector3.DOWN, false)
	kit.end_fine()
	for k in 14:
		var x := kit.rand(-0.76, 0.70)
		var y := kit.rand(RAIL_Y.x, top)
		kit.stain_along(Vector3(x, y, f), Vector3(x + kit.rand(0.05, 0.22), y, f), kit.rand(0.012, 0.026), kit.rand(0.40, 0.70))
	for side: float in [-1.0, 1.0]:
		kit.stain(Vector3(ROOM_X * side, 1.42, f), 0.07, 0.42)


static func _head(kit: Kit) -> void:
	kit.use(Stuff.COATED, HEAD_ORANGE, 0.62, 0.50)
	kit.clean(0.20)
	var x := HEAD_X
	var z := HEAD_Z
	var y := HEAD_Y
	const SIDE := 0.016
	const D := 0.70710678
	kit.hewn([Plane(Vector3.BACK, z.x), Plane(Vector3.FORWARD, -z.y), Plane(Vector3.RIGHT, x.y), Plane(Vector3.LEFT, -x.x), Plane(Vector3.UP, y.y), Plane(Vector3.DOWN, -y.x),
		Plane(Vector3(D, 0.0, D), Vector3(x.y - SIDE, 0.0, z.x)), Plane(Vector3(-D, 0.0, D), Vector3(x.x + SIDE, 0.0, z.x)), Plane(Vector3(D, 0.0, -D), Vector3(x.y - SIDE, 0.0, z.y)), Plane(Vector3(-D, 0.0, -D), Vector3(x.x + SIDE, 0.0, z.y)),
		Plane(Vector3(0.0, 0.052, 0.072).normalized(), Vector3(0.0, 1.594, z.x)), Plane(Vector3(0.0, 0.030, -0.030).normalized(), Vector3(0.0, y.y - 0.030, z.y)),
		Plane(Vector3(0.028, 0.026, 0.0).normalized(), Vector3(x.y, y.y - 0.028, 0.0)), Plane(Vector3(-0.028, 0.026, 0.0).normalized(), Vector3(x.x, y.y - 0.028, 0.0)),
		Plane(Vector3(0.0, -0.030, 0.029).normalized(), Vector3(0.0, y.x + 0.029, z.x)), Plane(Vector3(0.020, -0.020, 0.0).normalized(), Vector3(x.y, y.x + 0.020, 0.0)), Plane(Vector3(-0.020, -0.020, 0.0).normalized(), Vector3(x.x, y.x + 0.020, 0.0))], 0.0060, 0.0)
	kit.scuff(Vector3(x.x + SIDE, 1.594, z.x), Vector3(x.y - SIDE, 1.594, z.x), Vector3(0.0, 0.7, 1.0), 0.85, 0.0060)
	kit.scuff(Vector3(x.y - SIDE, 1.36, z.x), Vector3(x.y - SIDE, 1.59, z.x), Vector3(0.5, 0.0, 1.0), 0.80, 0.0055)
	kit.scuff(Vector3(x.x + SIDE, 1.36, z.x), Vector3(x.x + SIDE, 1.59, z.x), Vector3(-0.5, 0.0, 1.0), 0.80, 0.0055)
	kit.scuff(Vector3(x.y - SIDE, y.y, 0.08), Vector3(x.y - SIDE, y.y, z.y), Vector3(0.6, 0.8, 0.0), 0.78, 0.0060)
	kit.scuff(Vector3(x.x + SIDE, y.y, 0.08), Vector3(x.y - SIDE, y.y, 0.08), Vector3(0.0, 1.0, 0.5), 0.78, 0.0060)
	kit.scuff(Vector3(x.x + SIDE, y.x + 0.029, z.x), Vector3(x.y - SIDE, y.x + 0.029, z.x), Vector3(0.0, -0.6, 1.0), 0.72, 0.0055)
	for at: float in [-0.095, 0.045]:
		kit.use(Stuff.PAINT, Color("201b17"), 0.0, 0.4)
		kit.clean(0.3)
		kit.drum(Vector3(at, 1.374, z.x), Vector3.BACK, 0.0175, 0.0010, 0.0003, 0.0, 16)
		kit.use(Stuff.BRUSHED, Color("aaa79f"), 0.10, 0.5)
		kit.clean(0.3)
		kit.drum(Vector3(at, 1.374, z.x), Vector3.BACK, 0.0145, 0.0055, 0.0014, 0.3, 16)
		kit.use(Stuff.PAINT, Color("14110e"), 0.0, 0.3)
		kit.clean(0.3)
		kit.drum(Vector3(at, 1.374, z.x + 0.0051), Vector3.BACK, 0.0078, 0.0006, 0.0001, 0.0, 6)
	kit.use(Stuff.PAINT, Color("1a130d"), 0.0, 0.3)
	kit.clean(0.3)
	for side: float in [-1.0, 1.0]:
		var face := x.y if side > 0.0 else x.x
		kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5 * side) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(face, 0.0, 0.0)))
		for high: float in [1.417, 1.445]:
			kit.push(Transform3D(Basis.IDENTITY, Vector3(-0.089 * side, 0.0, -high)))
			kit.prism(Kit.rounded(Vector2(0.070, 0.0125), 0.0055, 3), -0.002, 0.0005, 1, 0.0004, 0.0)
			kit.pop()
		kit.pop()
	# what holds it from above
	kit.use(Stuff.BRUSHED, Color("d6d7d6"), 0.08, 0.52)
	kit.clean(0.35)
	kit.polish = Color(1.0, 1.0, 1.0, 0.5)
	kit.turned = true
	kit.push(Transform3D(Basis.IDENTITY, Vector3(-0.002, 0.0, 0.020)))
	kit.prism(Kit.oct(0.080, 0.056, 0.006), y.y - 0.004, ROOM_TOP, 0, 0.0028, 0.2)
	kit.pop()
	kit.turned = false
	kit.polish.a = 0.0
	# the nozzle
	kit.push(Transform3D(Basis.IDENTITY, Vector3(NOZZLE.x, 0.0, NOZZLE.y)))
	kit.use(Stuff.PAINT, DARK, 0.15, 0.58)
	kit.clean(0.3)
	kit.polish = Color("a5a29e", 0.35)
	kit.spin(PackedVector2Array([Vector2(0.018, 1.234), Vector2(0.038, 1.234), Vector2(0.0635, 1.256), Vector2(0.0635, y.x + 0.004)]), 0.0035, 0.3, 24)
	kit.polish.a = 0.0
	kit.use(Stuff.PAINT, Color("3f5a12"), 0.0, 0.72)
	kit.clean(0.1)
	kit.spin(PackedVector2Array([Vector2(0.0, 1.186), Vector2(0.0095, 1.187), Vector2(0.0125, 1.191), Vector2(0.0185, 1.226), Vector2(0.034, 1.2365)]), 0.0015, 0.0, 18)
	kit.pop()


# --- what it prints with ---

static func _tray(kit: Kit) -> void:
	var rim := PackedVector2Array()
	for p in Kit.oct(TRAY_HALF.x * 2.0, TRAY_HALF.y * 2.0, TRAY_CUT):
		rim.append(p + TRAY_AT)
	kit.use(Stuff.PAINT, TRAY, 0.0, 0.52)
	kit.clean(0.2)
	kit.light(0.05, 0.2)
	kit.soft = 0.0
	kit.tiers([Kit.inset(rim, 0.043), Kit.inset(rim, 0.017), rim, rim, Kit.inset(rim, 0.004), Kit.inset(rim, 0.034), Kit.inset(rim, 0.038), Kit.inset(rim, 0.056)],
		[ROOM_FLOOR + 0.0005, 1.0215, 1.0225, TRAY_TOP - 0.004, TRAY_TOP, TRAY_TOP, TRAY_TOP - 0.004, 0.990], 0, 0.0035, 0.0)
	kit.use(Stuff.CONCRETE, PASTE, 0.0, 0.62)
	kit.light(0.05, 0.0)
	kit.grain = 2.2
	var half := TRAY_HALF - Vector2.ONE * 0.050
	kit.field(TRAY_AT - half, TRAY_AT + half, 30, 20, _paste)
	kit.grain = 1.0


# How the paste lies in the tray: folded round and round from where the nozzle left it, the last of it drawn up to a tip.
static func _paste(p: Vector2) -> float:
	var from := p - TRAY_AT - Vector2(0.035, -0.010)
	var r := (from * Vector2(0.80, 1.15)).length()
	var fold := sin(r * 84.0 - from.angle() * 1.0) * 0.0032 * exp(-r * 5.0) * smoothstep(0.0, 0.05, r)
	var edge := (p - TRAY_AT).abs() / (TRAY_HALF - Vector2.ONE * 0.050)
	return 1.014 + fold + 0.0075 * exp(-r * r / 0.0016) + 0.004 * exp(-r * r / 0.020) - 0.006 * smoothstep(0.80, 1.0, maxf(edge.x, edge.y))


# --- the lid and the jar on it ---

static func _lid(kit: Kit) -> void:
	kit.use(Stuff.SPECKLED, ORANGE, 0.62, 0.42)
	kit.clean(0.45)
	var plan := _oct(LID, LID_CUT)
	var high := _oct(LID_HIGH, LID_HIGH_CUT)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var top := PackedVector3Array()
	var c := LID.x - LID_CUT.x
	var front := LID.y
	# its front makes way for the mouth
	var gap := MOUTH_X.x + (MOUTH_X.x - MOUTH_X.z) * (CASE_TOP - LID_LOW) / (MOUTH_HIGH - CASE_TOP)
	for k in 8:
		var j := (k + 1) % 8
		var out := _out(plan, k)
		top.append(_at(high[k], LID_TOP))
		faces.append(PackedVector3Array([_at(plan[k], LID_EDGE), _at(plan[j], LID_EDGE), _at(high[j], LID_TOP), _at(high[k], LID_TOP)]))
		outs.append(out + Vector3.UP)
		if k == 0:
			_upright(PackedVector2Array([Vector2(-c, LID_LOW), Vector2(-gap, LID_LOW), Vector2(-MOUTH_X.z, MOUTH_HIGH), Vector2(MOUTH_X.z, MOUTH_HIGH), Vector2(gap, LID_LOW), Vector2(c, LID_LOW), Vector2(c, LID_EDGE), Vector2(-c, LID_EDGE)]), front, out, faces, outs)
		else:
			faces.append(PackedVector3Array([_at(plan[k], LID_LOW), _at(plan[j], LID_LOW), _at(plan[j], LID_EDGE), _at(plan[k], LID_EDGE)]))
			outs.append(out)
	faces.append(top)
	outs.append(Vector3.UP)
	kit.solid(faces, 0.0085, 0.0, outs)
	var under := _oct(CASE - Vector2.ONE * 0.012, CASE_CUT)
	for k in range(1, 8):
		var j := (k + 1) % 8
		kit.plane(PackedVector3Array([_at(plan[k], LID_LOW), _at(plan[j], LID_LOW), _at(under[j], LID_LOW), _at(under[k], LID_LOW)]), Vector3.DOWN)
	var back := Vector3(0.0, 0.0, CASE.y - 0.004 - front)
	var arch := PackedVector3Array([Vector3(-c, LID_LOW, front), Vector3(-gap, LID_LOW, front), Vector3(-MOUTH_X.z, MOUTH_HIGH, front), Vector3(MOUTH_X.z, MOUTH_HIGH, front), Vector3(gap, LID_LOW, front), Vector3(c, LID_LOW, front)])
	for k in 5:
		kit.plane(PackedVector3Array([arch[k], arch[k + 1], arch[k + 1] + back, arch[k] + back]), Vector3.DOWN)
	for k in 8:
		var j := (k + 1) % 8
		var a := plan[k]
		var b := plan[j]
		var out := _out(plan, k)
		kit.scuff(_at(a, LID_EDGE), _at(b, LID_EDGE), out + Vector3.UP * 0.7, 0.80, 0.0115)
		kit.scuff(_at(high[k], LID_TOP), _at(high[j], LID_TOP), out * 0.4 + Vector3.UP, 0.62, 0.0095)
		var corner := _corner_out(plan, k)
		var bare := 1.45 if k == 1 else 1.0
		kit.scuff(_at(a, LID_LOW), _at(a, LID_EDGE), corner, 0.95, 0.0125)
		kit.scuff(_at(a, LID_EDGE), _at(high[k], LID_TOP), corner + Vector3.UP, 0.85, 0.0110)
		kit.rub(_at(a, LID_EDGE), _at(a, LID_EDGE - 0.02), corner, 0.026, bare)
		kit.stain(_at(a, LID_EDGE), 0.11, 0.75)
		for n in maxi(1, roundi(a.distance_to(b) * 3.5)):
			kit.stain(_at(a.lerp(b, kit.rand(0.0, 1.0)), kit.rand(LID_LOW, LID_EDGE)), kit.rand(0.05, 0.12), kit.rand(0.36, 0.70))
	for x: float in [-1.0, 1.0]:
		kit.scuff(Vector3(gap * x, LID_LOW, front), Vector3(c * x, LID_LOW, front), Vector3(0.0, 0.0, 1.0), 0.70, 0.0095)
	kit.stain(_at(plan[3].lerp(high[3], 0.5), LID_EDGE + 0.03), 0.16, 0.85)
	# the white cover, a sheet let into the top
	kit.use(Stuff.PAINT, Color("2a1c12"), 0.0, 0.3)
	kit.clean(0.3)
	var rect := Kit.rect(COVER.x * 2.0 + 0.010, COVER.y * 2.0 + 0.010)
	kit.plane(PackedVector3Array([_at(rect[0], LID_TOP + 0.0006), _at(rect[1], LID_TOP + 0.0006), _at(rect[2], LID_TOP + 0.0006), _at(rect[3], LID_TOP + 0.0006)]), Vector3.UP)
	kit.use(Stuff.SPECKLED, CREAM.lightened(0.08), 0.45)
	kit.clean(0.55)
	kit.prism(Kit.rect(COVER.x * 2.0, COVER.y * 2.0), LID_TOP, LID_TOP + 0.0030, 1, 0.0022, 0.0)
	for n in 5:
		kit.stain(Vector3(kit.rand(-0.85, 0.85), LID_TOP, COVER.y), kit.rand(0.06, 0.14), kit.rand(0.45, 0.70))
	kit.stain_along(Vector3(-COVER.x, LID_TOP, COVER.y), Vector3(COVER.x, LID_TOP, COVER.y), 0.030, 0.55)
	for at: Vector2 in [Vector2(-0.806, 0.440), Vector2(0.790, 0.440), Vector2(0.806, -0.455), Vector2(-0.806, -0.455)]:
		kit.sunk_screw(_at(at, LID_TOP + 0.003), Vector3.UP, 0.0195, 0.35)


static func _jar(kit: Kit) -> void:
	const SIDES := 32
	kit.push(Transform3D(Basis.IDENTITY, Vector3(JAR.x, 0.0, JAR.y)))
	kit.stain(Vector3(0.0, LID_TOP, 0.0), 0.15, 0.34)
	# the thread it is screwed in by
	kit.use(Stuff.BRUSHED, DARK.lightened(0.18), 0.20, 0.50)
	kit.clean(0.4)
	var thread := PackedVector2Array()
	const TURNS := 7
	for k in TURNS:
		var y := lerpf(LID_TOP, 2.200, float(k) / TURNS)
		thread.append(Vector2(0.0835, y))
		thread.append(Vector2(0.0905, y + 0.0055))
		thread.append(Vector2(0.0905, y + 0.0080))
	thread.append(Vector2(0.0835, 2.200))
	kit.fine(0.006)
	kit.spin(thread, 0.0012, 0.2, 24)
	kit.far_off()
	kit.spin(PackedVector2Array([Vector2(0.088, LID_TOP), Vector2(0.088, 2.200)]), 0.001, 0.0, 24)
	kit.end_fine()
	for lid: Array in [[Vector2(0.080, 2.199), Vector2(0.117, 2.199), Vector2(0.144, 2.221), Vector2(0.144, 2.277), Vector2(0.121, 2.278)], [Vector2(0.121, 2.654), Vector2(0.144, 2.655), Vector2(0.144, 2.704), Vector2(0.131, 2.726), Vector2(0.0, 2.728)]]:
		kit.use(Stuff.BRUSHED, CAP, 0.12, 0.54)
		kit.clean(0.45)
		kit.polish = Color("b4b2b0", 0.40)
		kit.spin(PackedVector2Array(lid), 0.0038, 0.25, SIDES)
		kit.polish.a = 0.0
	kit.use(Stuff.CONCRETE, PASTE, 0.0, 0.62)
	kit.light(0.05, 0.0)
	kit.grain = 2.2
	kit.spin(PackedVector2Array([Vector2(0.109, 2.270), Vector2(0.109, 2.546), Vector2(0.103, 2.560), Vector2(0.082, 2.569), Vector2(0.055, 2.574), Vector2(0.034, 2.584), Vector2(0.016, 2.591), Vector2(0.0, 2.592)]), 0.004, 0.0, SIDES, 0.0, TAU, 60.0)
	kit.grain = 1.0
	kit.body("glass", Transform3D.IDENTITY, {}, "glass")
	kit.use(Stuff.PAINT, Color("3c423c"), 0.05, 0.97)
	kit.clean(0.4)
	kit.spin(PackedVector2Array([Vector2(0.124, 2.274), Vector2(0.124, 2.658)]), 0.001, 0.0, SIDES)
	kit.resume("body")
	kit.pop()
