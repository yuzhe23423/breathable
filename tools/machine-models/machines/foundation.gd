extends RefCounted
## A floor tile of a base: a block of cast concrete with its corners cut off, an orange band screwed round its top and inside that a
## steel plate to walk on. Its top is the floor (y 0). It reaches further down than the tile in the approved picture, over the
## steepest ground a base may stand on.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024

const CONCRETE := Color("aeaca6")
const ORANGE := Color("bb5206")
const STEEL := Color("6b6b70")
const RAIL := Color("4b4e51")

const HALF := MachineModels.PIECE_SIZE * 0.5
## The stone's top, and how far its foot and that of the footing under it lie below the floor.
const STONE := -0.035
const FOOT := -0.802
const DEEP := -1.20
## What the corners and the upper edge take off (across, down).
const CUT := 0.267
const EDGE := Vector2(0.084, 0.096)
## The seams between the parts it was cast in: how far from the middle of a side, and how deep the level one lies.
const SEAM := 0.920
const LEVEL := -0.594
const SEAM_WIDE := 0.017
## Half-widths and cut corners of the band, of the steel frame inside it and of the plate, and how deep the trough round that is.
const BAND := [Vector2(1.331, 0.188), Vector2(1.217, 0.140)]
const FRAME := [Vector2(1.209, 0.137), Vector2(1.145, 0.108)]
const PLATE := Vector2(1.040, 0.067)
const SLOPE := 0.066
const TROUGH := -0.066
const SCREW := 0.905
## The hollow in each side: half its width, its top, what its upper corners take off, and how far in its rail and its back lie.
const HOLLOW := 0.703
const HOLLOW_TOP := -0.645
const HOLLOW_CUT := Vector2(0.048, 0.055)
const RAIL_IN := 0.045
const HOLLOW_IN := 0.105
const BOLT := Vector2(0.594, -0.715)


static func build(kit: Kit) -> void:
	kit.neat = true
	_stone(kit)
	_top(kit)
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO))
		_rail(kit)
		kit.pop()
	_lines(kit)


## The underside of a concrete part with outline `plan` (x, z), seen only where the ground drops away under the base.
static func close(kit: Kit, plan: PackedVector2Array) -> void:
	kit.use(Stuff.CONCRETE, CONCRETE.darkened(0.62), 0.60, 0.40)
	kit.clean(0.45)
	kit.small()
	var points := PackedVector3Array()
	for p in plan:
		points.append(_flat(p, DEEP))
	kit.plane(points, Vector3.DOWN)
	kit.end_small()


static func _outline(half: float, cut: float) -> PackedVector2Array:
	var c := half - cut
	return PackedVector2Array([Vector2(-c, half), Vector2(c, half), Vector2(half, c), Vector2(half, -c), Vector2(c, -half), Vector2(-c, -half), Vector2(-half, -c), Vector2(-half, c)])


static func _flat(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _stone(kit: Kit) -> void:
	kit.use(Stuff.CONCRETE, CONCRETE, 0.80, 0.46)
	kit.clean(0.22)
	kit.grain = 1.6
	var plan := _outline(HALF, CUT)
	var upper := Kit.inset(plan, EDGE.x)
	var inner := _outline(BAND[0].x - 0.02, BAND[0].y)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var brow := STONE - EDGE.y
	for k in 8:
		var j := (k + 1) % 8
		var out := _flat((plan[k] + plan[j]).normalized(), 0.0)
		faces.append(PackedVector3Array([_flat(plan[k], brow), _flat(plan[j], brow), _flat(upper[j], STONE), _flat(upper[k], STONE)]))
		outs.append(out + Vector3.UP)
		faces.append(PackedVector3Array([_flat(upper[k], STONE), _flat(upper[j], STONE), _flat(inner[j], STONE), _flat(inner[k], STONE)]))
		outs.append(Vector3.UP)
		if k % 2 == 1:
			faces.append(PackedVector3Array([_flat(plan[k], FOOT), _flat(plan[j], FOOT), _flat(plan[j], brow), _flat(plan[k], brow)]))
			outs.append(out)
	# the sides, each with its hollow
	var c := HALF - CUT
	var rim := PackedVector2Array([Vector2(HOLLOW, FOOT), Vector2(HOLLOW, HOLLOW_TOP - HOLLOW_CUT.y), Vector2(HOLLOW - HOLLOW_CUT.x, HOLLOW_TOP),
		Vector2(HOLLOW_CUT.x - HOLLOW, HOLLOW_TOP), Vector2(-HOLLOW, HOLLOW_TOP - HOLLOW_CUT.y), Vector2(-HOLLOW, FOOT)])
	var side := PackedVector2Array([Vector2(-c, FOOT), Vector2(-c, brow), Vector2(c, brow), Vector2(c, FOOT)])
	side.append_array(rim)
	if Geometry2D.is_polygon_clockwise(side):
		side.reverse()
	var pieces := Geometry2D.decompose_polygon_in_convex(side)
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI * 0.5)
		for piece: PackedVector2Array in pieces:
			var face := PackedVector3Array()
			for q in piece:
				face.append(turn * Vector3(q.x, q.y, HALF))
			faces.append(face)
			outs.append(turn.z)
		for n in rim.size() - 1:
			var a := rim[n]
			var b := rim[n + 1]
			faces.append(PackedVector3Array([turn * Vector3(a.x, a.y, HALF), turn * Vector3(b.x, b.y, HALF), turn * Vector3(b.x, b.y, HALF - HOLLOW_IN), turn * Vector3(a.x, a.y, HALF - HOLLOW_IN)]))
			outs.append(turn * Vector3(-(a.x + b.x), FOOT * 2.0 - a.y - b.y, 0.0))
	kit.solid(faces, 0.012, 0.0, outs)
	kit.use(Stuff.CONCRETE, CONCRETE.darkened(0.12), 0.70, 0.40)
	kit.clean(0.45)
	kit.tiers([plan, plan], [DEEP, FOOT], 0, 0.012, 0.0)
	close(kit, plan)
	kit.small()
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI * 0.5)
		kit.plane(PackedVector3Array([turn * Vector3(-HOLLOW, FOOT, HALF), turn * Vector3(HOLLOW, FOOT, HALF), turn * Vector3(HOLLOW, FOOT, HALF - HOLLOW_IN), turn * Vector3(-HOLLOW, FOOT, HALF - HOLLOW_IN)]), Vector3.UP)
	kit.end_small()
	kit.grain = 1.0
	# knocked about its edges
	for k in 8:
		var a := plan[k]
		var b := plan[(k + 1) % 8]
		var out := _flat((a + b).normalized(), 0.0)
		for n in maxi(1, roundi(a.distance_to(b) * 1.6)):
			var at := _flat(a.lerp(b, kit.rand(0.0, 1.0)), brow)
			kit.rub(at, at + Vector3(kit.rand(-0.02, 0.02), kit.rand(-0.04, 0.0), kit.rand(-0.02, 0.02)), out + Vector3.UP * 0.5, kit.rand(0.022, 0.050), kit.rand(0.9, 1.25))
		var low := _flat(a, brow)
		if k in [0, 1, 2, 5]:
			kit.rub(low, low + Vector3.DOWN * 0.02, out + Vector3.UP * 0.4, kit.rand(0.080, 0.110), 1.45)
		var deep := _flat(a, FOOT)
		kit.rub(deep, deep, out + Vector3.DOWN * 0.4, kit.rand(0.030, 0.055), 1.2)
	# rust washed off the band and out of the hollows
	for k in 8:
		var a := _flat(_outline(BAND[0].x, BAND[0].y)[k], STONE)
		var b := _flat(_outline(BAND[0].x, BAND[0].y)[(k + 1) % 8], STONE)
		kit.stain_along(a, b, kit.rand(0.060, 0.085), kit.rand(0.70, 0.95))
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI * 0.5)
		for s: float in [-1.0, 1.0]:
			kit.stain(turn * Vector3(s * (HOLLOW - 0.01), HOLLOW_TOP - 0.10, HALF - 0.05), 0.10, 0.75)


static func _top(kit: Kit) -> void:
	kit.use(Stuff.COATED, ORANGE, 0.92, 0.34)
	kit.clean(0.30)
	kit.polish = Color(0.40, 0.27, 0.19, 0.50)
	kit.frame(_outline(BAND[0].x, BAND[0].y), _outline(BAND[1].x, BAND[1].y), STONE - 0.004, 0.0, 1, 0.004, 0.0)
	kit.polish.a = 0.0
	var rim := _outline(BAND[0].x, BAND[0].y)
	for k in 8:
		var a := _flat(rim[k], 0.0)
		var b := _flat(rim[(k + 1) % 8], 0.0)
		var out := (a + b).normalized() + Vector3.UP
		kit.scuff(a, b, out, kit.rand(0.75, 0.95), 0.008)
		kit.rub(a, a + (b - a).normalized() * 0.05, out, kit.rand(0.045, 0.070), kit.rand(1.3, 1.7))
		if k % 2 == 1:
			kit.rub(a, b, out, kit.rand(0.045, 0.062), kit.rand(1.3, 1.7))
		for n in maxi(1, roundi(a.distance_to(b) * 2.4)):
			var at := a.lerp(b, kit.rand(0.0, 1.0))
			kit.rub(at, at + (b - a).normalized() * kit.rand(0.04, 0.22), out, kit.rand(0.018, 0.048), kit.rand(1.1, 1.6))
	# the frame, the trough rusting inside it and the plate
	var gap := _outline(BAND[1].x, BAND[1].y)
	var frame := _outline(FRAME[0].x, FRAME[0].y)
	var within := _outline(FRAME[1].x, FRAME[1].y)
	var foot := _outline(PLATE.x + SLOPE, PLATE.y + SLOPE * 0.42)
	kit.use(Stuff.PAINT, STEEL, 0.10, 0.60)
	kit.clean(0.14)
	kit.polish = Color(0.80, 0.80, 0.82, 0.60)
	kit.tiers([gap, frame, frame, within, within], [STONE + 0.006, STONE + 0.006, 0.0, 0.0, TROUGH], 0, 0.004, 0.0)
	kit.use(Stuff.SPECKLED, STEEL, 0.20, 0.60)
	kit.clean(0.14)
	kit.tiers([foot, _outline(PLATE.x, PLATE.y)], [TROUGH, 0.0], 1, 0.004, 0.0)
	kit.polish.a = 0.0
	kit.use(Stuff.PAINT, Color("5b3a26"), 0.10, 0.30)
	kit.clean(0.30)
	kit.tiers([within, foot], [TROUGH, TROUGH], 0, 0.004, 0.0)
	for k in 8:
		var a := _flat(within[k], TROUGH)
		var b := _flat(within[(k + 1) % 8], TROUGH)
		kit.stain_along(a, b, kit.rand(0.085, 0.105), kit.rand(0.95, 1.20))
		if k % 2 == 1:
			kit.stain_along(a, b, 0.15, 0.85)
		var slope := _outline(PLATE.x + SLOPE * 0.6, PLATE.y + SLOPE * 0.25)
		kit.stain_along(_flat(slope[k], TROUGH * 0.6), _flat(slope[(k + 1) % 8], TROUGH * 0.6), kit.rand(0.045, 0.060), kit.rand(0.75, 1.0))


# What holds the tile while it is lifted into place: a bar let into the hollow, on two bolts.
static func _rail(kit: Kit) -> void:
	kit.use(Stuff.SPECKLED, RAIL, 0.40, 0.48)
	kit.clean(0.30)
	var w := HOLLOW - 0.006
	var top := HOLLOW_TOP - 0.004
	var lug := 0.500
	var low := -0.752
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	var outline := PackedVector2Array([Vector2(-w, -FOOT), Vector2(-w, HOLLOW_CUT.y - top), Vector2(HOLLOW_CUT.x - w, -top), Vector2(-lug, -top), Vector2(-lug, -low - 0.028), Vector2(-lug + 0.028, -low),
		Vector2(lug - 0.028, -low), Vector2(lug, -low - 0.028), Vector2(lug, -top), Vector2(w - HOLLOW_CUT.x, -top), Vector2(w, HOLLOW_CUT.y - top), Vector2(w, -FOOT)])
	kit.carve(outline, HALF - HOLLOW_IN - 0.01, HALF - RAIL_IN, 1, 0.004, 0.7)
	kit.pop()
	kit.use(Stuff.PAINT, Color("38373a"), 0.10, 0.45)
	kit.plane(PackedVector3Array([Vector3(-HOLLOW, FOOT, HALF - HOLLOW_IN), Vector3(HOLLOW, FOOT, HALF - HOLLOW_IN), Vector3(HOLLOW, HOLLOW_TOP, HALF - HOLLOW_IN), Vector3(-HOLLOW, HOLLOW_TOP, HALF - HOLLOW_IN)]), Vector3.BACK)
	var front := HALF - RAIL_IN
	kit.stain_along(Vector3(-lug, low, front), Vector3(lug, low, front), 0.040, 0.75)
	for s: float in [-1.0, 1.0]:
		var at := Vector3(BOLT.x * s, BOLT.y, front)
		kit.use(Stuff.PAINT, Color("6a6a68"), 0.30, 0.55)
		kit.clean(0.30)
		kit.drum(at, Vector3.BACK, 0.044, 0.026, 0.006, 0.8, 12)
		kit.use(Stuff.PAINT, Color("33231a"), 0.0, 0.30)
		kit.drum(at + Vector3(0.0, 0.0, 0.0255), Vector3.BACK, 0.021, 0.0012, 0.0004, 0.0, 8)
		kit.stain(at, 0.075, 0.85)


# The sealed seams, the screws in the band and what has been dragged over the plate.
static func _lines(kit: Kit) -> void:
	var tone := Color("33312e")
	var brow := STONE - EDGE.y
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO))
		for s: float in [-1.0, 1.0]:
			var x := SEAM * s
			kit.joints([PackedVector3Array([Vector3(x, STONE, BAND[0].x), Vector3(x, STONE, HALF - EDGE.x)])], Vector3.UP, tone, SEAM_WIDE)
			kit.joints([PackedVector3Array([Vector3(x, STONE, HALF - EDGE.x), Vector3(x, brow, HALF)])], Vector3(0.0, EDGE.x, EDGE.y), tone, SEAM_WIDE)
			kit.joints([PackedVector3Array([Vector3(x, brow, HALF), Vector3(x, FOOT + 0.01, HALF)])], Vector3.BACK, tone, SEAM_WIDE)
		kit.joints([PackedVector3Array([Vector3(-SEAM, LEVEL, HALF), Vector3(SEAM, LEVEL, HALF)])], Vector3.BACK, tone, SEAM_WIDE * 0.8)
		for x: float in [-SCREW, 0.0, SCREW]:
			var at := Vector3(x, 0.0, (BAND[0].x + BAND[1].x) * 0.5)
			kit.flush_screw(at, Vector3.UP, 0.026, Color("8c8074").darkened(kit.rand(0.0, 0.14)), Vector3(0.86, 0.56, 0.30), 0.40)
		# scratches and hairline cracks in the stone
		for n in 5:
			var a := Vector3(kit.rand(-1.1, 1.1), kit.rand(-0.55, -0.18), HALF)
			var way := kit.rand(-1.2, 1.2)
			var b := a + Vector3(sin(way), cos(way), 0.0) * kit.rand(0.05, 0.22)
			if b.y < brow and absf(b.x) < 1.2:
				kit.line(a, b, Vector3.BACK, Color(Color("4d463e"), kit.rand(0.10, 0.34)), kit.rand(0.0016, 0.0032))
		kit.pop()
	for n in 26:
		var a := Vector2(kit.rand(-0.95, 0.95), kit.rand(-0.95, 0.95))
		var way := kit.rand(0.0, TAU)
		var long := kit.rand(0.06, 0.34)
		for m in roundi(kit.rand(1.0, 4.0)):
			var from := a + Vector2(kit.rand(-0.03, 0.03), kit.rand(-0.03, 0.03))
			var to := from + Vector2.from_angle(way + kit.rand(-0.06, 0.06)) * long * kit.rand(0.5, 1.0)
			if maxf(absf(to.x), absf(to.y)) < 1.0:
				kit.line(_flat(from, 0.0), _flat(to, 0.0), Vector3.UP, Color(Color("c2c4ca") if n % 3 < 2 else Color("4a4a4c"), kit.rand(0.05, 0.18)), kit.rand(0.0010, 0.0020))
