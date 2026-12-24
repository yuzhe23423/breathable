extends RefCounted
## The assembler: a cream workbench under an orange rim with a strip of light along its front, two posts that carry a round orange beam,
## and on it a clamp with a robot arm and its gripper over the black mat. Measured off the approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024
## The picture's units in metres.
const SCALE := 1.02

const CREAM := Color("d6cfbb")
const ORANGE := Color("b14b09")
const ARM_ORANGE := Color("a84607")
const STEEL := Color("545351")
const DARK := Color("3b3a38")
const FOOT := Color("302f2e")
const ZINC := Color("807d79")
const MAT := Color("1f2022")
const GAP_TONE := Color("1f1b17")
const LINE := Color("3a332b")
const CYAN := Color("02d8e4")

## The plinth: half its width and depth, what its corners take off, its bay (half its width in front and behind, and how far back it
## goes), and the height of its edge and of its top.
const PLINTH := Vector2(1.021, 0.619)
const PLINTH_CUT := Vector2(0.202, 0.198)
const PLINTH_BAY := Vector3(0.577, 0.303, 0.346)
const PLINTH_EDGE := 0.121
const PLINTH_TOP := 0.226
const PLINTH_IN := 0.070
const ANCHOR := Vector2(0.967, 0.560)
## The cabinet on it, with a bay of its own: that one ends below the rim, at `BAY_TOP`, and its upper corners slope from `BAY_SIDE`.
const CASE := Vector2(0.968, 0.554)
const CASE_CUT := Vector2(0.151, 0.140)
const CASE_BAY := Vector3(0.592, 0.436, 0.393)
const CASE_LOW := 0.228
const CASE_EDGE := 0.251
const BAY_SIDE := 0.590
const BAY_TOP := 0.685
const BAY_SLOPE := 0.103
## The table: half its width and depth and its cut corners; the cream skirt from `SKIRT` to `SEAM`, the orange rim above it.
const TABLE := Vector2(1.0, 0.635)
const TABLE_CUT := 0.143
const SKIRT := 0.777
const SEAM := 0.853
const TOP := 0.935
const MAT_HALF := Vector2(0.922, 0.555)
const MAT_CUT := 0.102
## The light: half its length and height, and the height of its middle.
const STRIP := Vector3(0.788, 0.0162, 0.8585)
## The posts: their inner and outer face, and the outline of those faces (z, y) inside the bevel.
const POST := Vector2(0.797, 0.948)
const POST_BEVEL := 0.024
const POST_FACE: Array[Vector2] = [Vector2(-0.500, TOP), Vector2(-0.135, TOP), Vector2(-0.135, 1.020), Vector2(-0.259, 1.189), Vector2(-0.259, 1.833), Vector2(-0.124, 1.924), Vector2(-0.124, 2.124),
	Vector2(-0.213, 2.227), Vector2(-0.446, 2.227), Vector2(-0.500, 2.185)]
## The beam's middle (y, z) and radius, and the clamp on it: from where to where it goes along x, z and y.
const BEAM := Vector2(2.043, -0.306)
const BEAM_R := 0.098
const CLAMP_X := Vector2(-0.060, 0.171)
const CLAMP_Z := Vector2(-0.449, -0.181)
const CLAMP_Y := Vector2(1.906, 2.172)
const CLAMP_CUT := 0.060
## The arm: the middles (y, z) of its three joints, and the middle (x) of its upper and its lower half.
const SHOULDER := Vector2(1.778, -0.305)
const ELBOW := Vector2(1.421, -0.291)
const WRIST := Vector2(1.527, 0.076)
const UPPER_X := -0.046
const LOWER_X := 0.044
const HEAD := Vector2(0.042, 0.033)


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.push(Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO))
	_plinth(kit)
	_cabinet(kit)
	_panels(kit)
	_table(kit)
	_posts(kit)
	_beam(kit)
	_arm(kit)
	_gripper(kit)
	_pipe(kit)
	kit.pop()


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _oct(half: Vector2, cut: Vector2, inset := 0.0) -> PackedVector2Array:
	var h := half - Vector2.ONE * inset
	var c := half - cut
	return PackedVector2Array([Vector2(-c.x, h.y), Vector2(c.x, h.y), Vector2(h.x, c.y), Vector2(h.x, -c.y), Vector2(c.x, -h.y), Vector2(-c.x, -h.y), Vector2(-h.x, -c.y), Vector2(-h.x, c.y)])


# The same with a bay in its front: `bay.x` and `bay.y` are half its width in front and at its end, which is at z = `bay.z`.
static func _bayed(half: Vector2, cut: Vector2, bay: Vector3) -> PackedVector2Array:
	var c := half - cut
	return PackedVector2Array([Vector2(-c.x, half.y), Vector2(-bay.x, half.y), Vector2(-bay.y, bay.z), Vector2(bay.y, bay.z), Vector2(bay.x, half.y), Vector2(c.x, half.y), Vector2(half.x, c.y), Vector2(half.x, -c.y),
		Vector2(c.x, -half.y), Vector2(-c.x, -half.y), Vector2(-half.x, -c.y), Vector2(-half.x, c.y)])


# The outward side of the edge from corner `k` of a ground plan that goes round like the ones above.
static func _out(plan: PackedVector2Array, k: int) -> Vector3:
	var along := plan[(k + 1) % plan.size()] - plan[k]
	return Vector3(-along.y, 0.0, along.x).normalized()


# --- the plinth ---

static func _plinth(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.55, 0.42)
	kit.clean(0.45)
	var plan := _bayed(PLINTH, PLINTH_CUT, PLINTH_BAY)
	kit.bevelled(plan, 0.0, PLINTH_TOP, PLINTH_IN, PLINTH_TOP - PLINTH_EDGE, 1, 0.009, 0.0)
	var high := Kit.inset(plan, PLINTH_IN)
	var n := plan.size()
	for k in n:
		var a := plan[k]
		var b := plan[(k + 1) % n]
		var out := _out(plan, k)
		kit.scuff(_at(a, PLINTH_EDGE), _at(b, PLINTH_EDGE), out + Vector3.UP * 0.7, 0.72, 0.012)
		kit.scuff(_at(a, 0.004), _at(b, 0.004), out, 0.55, 0.011)
		kit.stain_along(_at(high[k], PLINTH_TOP - 0.01), _at(high[(k + 1) % n], PLINTH_TOP - 0.01), 0.050, 0.80)
		kit.stain_along(_at(a, 0.0), _at(b, 0.0), 0.024, 0.45)
		for j in maxi(1, roundi(a.distance_to(b) * 3.0)):
			kit.stain(_at(high[k].lerp(high[(k + 1) % n], kit.rand(0.0, 1.0)), PLINTH_TOP - 0.03), kit.rand(0.05, 0.12), kit.rand(0.45, 0.80))
		var corner := (_out(plan, (k + n - 1) % n) + out).normalized()
		if k == 2 or k == 3:
			kit.stain(_at(a, PLINTH_EDGE), 0.10, 0.62)
			continue
		var front := a.y > 0.0
		kit.scuff(_at(a, 0.0), _at(a, PLINTH_EDGE), corner, 0.85 if front else 0.65, 0.012)
		kit.rub(_at(a, PLINTH_EDGE), _at(a, PLINTH_EDGE - 0.014), corner, 0.034, 1.35 if front else 0.95)
		kit.rub(_at(a, PLINTH_EDGE), _at(a.lerp(high[k], 0.35), PLINTH_EDGE + 0.030), corner + Vector3.UP, 0.028, 1.30 if front else 0.90)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.polish = Color("a5a29e", 0.40)
			kit.anchor(Vector2(ANCHOR.x * x, ANCHOR.y * z), 0.112, FOOT, ZINC)
			kit.polish.a = 0.0


# --- the cabinet ---

static func _cabinet(kit: Kit) -> void:
	kit.use(Stuff.COATED, CREAM, 0.62)
	const HIGH := SKIRT + 0.010
	var plan := _bayed(CASE, CASE_CUT, CASE_BAY)
	var foot := Kit.inset(plan, 0.020)
	var n := plan.size()
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in n:
		var j := (k + 1) % n
		var out := _out(plan, k)
		faces.append(PackedVector3Array([_at(foot[k], CASE_LOW), _at(foot[j], CASE_LOW), _at(plan[j], CASE_EDGE), _at(plan[k], CASE_EDGE)]))
		outs.append(out + Vector3.DOWN)
		if k >= 5:
			faces.append(PackedVector3Array([_at(plan[k], CASE_EDGE), _at(plan[j], CASE_EDGE), _at(plan[j], HIGH), _at(plan[k], HIGH)]))
			outs.append(out)
	# the front, round the mouth of the bay
	var slope := CASE_BAY.x - BAY_SLOPE
	var mouth := PackedVector2Array([Vector2(-CASE.x + CASE_CUT.x, CASE_EDGE), Vector2(-CASE_BAY.x, CASE_EDGE), Vector2(-CASE_BAY.x, BAY_SIDE), Vector2(-slope, BAY_TOP), Vector2(slope, BAY_TOP), Vector2(CASE_BAY.x, BAY_SIDE),
		Vector2(CASE_BAY.x, CASE_EDGE), Vector2(CASE.x - CASE_CUT.x, CASE_EDGE), Vector2(CASE.x - CASE_CUT.x, HIGH), Vector2(-CASE.x + CASE_CUT.x, HIGH)])
	for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(mouth):
		var face := PackedVector3Array()
		for q in piece:
			face.append(Vector3(q.x, q.y, CASE.y))
		faces.append(face)
		outs.append(Vector3.BACK)
	# the bay itself
	for side: float in [-1.0, 1.0]:
		var low := Vector3(CASE_BAY.x * side, CASE_EDGE, CASE.y)
		var knee := Vector3(CASE_BAY.x * side, BAY_SIDE, CASE.y)
		var end := Vector3(CASE_BAY.y * side, BAY_TOP, CASE_BAY.z)
		faces.append(PackedVector3Array([low, knee, end, Vector3(end.x, CASE_EDGE, end.z)]))
		outs.append(Vector3(-side, 0.0, 1.0))
		faces.append(PackedVector3Array([knee, Vector3(slope * side, BAY_TOP, CASE.y), end]))
		outs.append(Vector3(-side, -1.0, 0.0))
	faces.append(PackedVector3Array([Vector3(-slope, BAY_TOP, CASE.y), Vector3(slope, BAY_TOP, CASE.y), Vector3(CASE_BAY.y, BAY_TOP, CASE_BAY.z), Vector3(-CASE_BAY.y, BAY_TOP, CASE_BAY.z)]))
	outs.append(Vector3.DOWN)
	faces.append(PackedVector3Array([Vector3(-CASE_BAY.y, CASE_EDGE, CASE_BAY.z), Vector3(CASE_BAY.y, CASE_EDGE, CASE_BAY.z), Vector3(CASE_BAY.y, BAY_TOP, CASE_BAY.z), Vector3(-CASE_BAY.y, BAY_TOP, CASE_BAY.z)]))
	outs.append(Vector3.BACK)
	kit.solid(faces, 0.0085, 0.0, outs)
	for k in n:
		var a := plan[k]
		var b := plan[(k + 1) % n]
		var out := _out(plan, k)
		kit.scuff(_at(a, CASE_EDGE), _at(b, CASE_EDGE), out + Vector3.DOWN * 0.5, 0.88, 0.0065)
		kit.stain_along(_at(a, CASE_EDGE), _at(b, CASE_EDGE), 0.030, 0.72)
		kit.stain_along(_at(a, SKIRT), _at(b, SKIRT), 0.026, 0.55)
		for j in maxi(1, roundi(a.distance_to(b) * 3.5)):
			kit.stain(_at(a.lerp(b, kit.rand(0.05, 0.95)), CASE_EDGE + kit.rand(0.0, 0.05)), kit.rand(0.05, 0.12), kit.rand(0.40, 0.66))
		if k != 2 and k != 3:
			var corner := (_out(plan, (k + n - 1) % n) + out).normalized()
			kit.scuff(_at(a, CASE_EDGE), _at(a, BAY_SIDE if k == 1 or k == 4 else SKIRT), corner, 1.0, 0.0068)
			kit.rub(_at(a, CASE_EDGE), _at(a, CASE_EDGE + 0.05), corner, 0.013, 0.78)
	for side: float in [-1.0, 1.0]:
		var knee := Vector3(CASE_BAY.x * side, BAY_SIDE, CASE.y)
		var over := Vector3(slope * side, BAY_TOP, CASE.y)
		kit.scuff(knee, over, Vector3(-side, -1.0, 1.0), 0.85, 0.0065)
		# powder and rust that the wind leaves in the corners of the bay
		var deep := Vector3(CASE_BAY.y * side, CASE_EDGE, CASE_BAY.z)
		kit.stain_along(deep, deep + Vector3.UP * 0.43, 0.070, 0.62)
		kit.stain(deep + Vector3(0.0, 0.05, 0.0), 0.15, 0.80)
		kit.stain(deep + Vector3(-0.04 * side, 0.20, 0.0), 0.15, 0.56)
		kit.stain(deep + Vector3(0.03 * side, 0.30, 0.04), 0.16, 0.54)
	kit.scuff(Vector3(-slope, BAY_TOP, CASE.y), Vector3(slope, BAY_TOP, CASE.y), Vector3(0.0, -1.0, 1.0), 0.80, 0.0065)
	kit.stain_along(Vector3(-CASE_BAY.y, CASE_EDGE, CASE_BAY.z), Vector3(CASE_BAY.y, CASE_EDGE, CASE_BAY.z), 0.060, 0.80)
	kit.stain_along(Vector3(-CASE_BAY.y, BAY_TOP, CASE_BAY.z), Vector3(CASE_BAY.y, BAY_TOP, CASE_BAY.z), 0.045, 0.60)


# A joint that goes up a face between the tabs at its foot and its head: `on` turns a place on the face (across, up) into space.
static func _tabbed(on: Callable, low: bool, high: bool, from: float, to: float) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = [PackedVector3Array([on.call(0.0, from), on.call(0.0, to)])]
	if low:
		out.append(PackedVector3Array([on.call(-0.113, CASE_EDGE + 0.004), on.call(-0.089, 0.304), on.call(0.086, 0.304), on.call(0.112, CASE_EDGE + 0.004)]))
	if high:
		out.append(PackedVector3Array([on.call(-0.112, SKIRT), on.call(-0.084, 0.698), on.call(0.090, 0.698), on.call(0.113, SKIRT)]))
	return out


# Where its panels meet, and the screws that hold them.
static func _panels(kit: Kit) -> void:
	for side: float in [-1.0, 1.0]:
		var face := func(u: float, y: float) -> Vector3: return Vector3(CASE.x * side, y, u)
		kit.joints(_tabbed(face, true, true, 0.304, 0.698), Vector3.RIGHT * side, LINE)
		for q: Vector2 in [Vector2(-0.368, 0.718), Vector2(-0.370, 0.297), Vector2(-0.048, 0.651), Vector2(0.048, 0.651), Vector2(-0.048, 0.347), Vector2(0.048, 0.347), Vector2(0.370, 0.717), Vector2(0.366, 0.300)]:
			kit.sunk_screw(face.call(q.x, q.y), Vector3.RIGHT * side, 0.0185, 0.55)
	kit.joints(_tabbed(func(u: float, y: float) -> Vector3: return Vector3(u, y, CASE_BAY.z), true, false, 0.304, BAY_TOP), Vector3.BACK, LINE)
	for x: float in [-0.050, 0.050]:
		kit.sunk_screw(Vector3(x, 0.351, CASE_BAY.z), Vector3.BACK, 0.0185, 0.55)
	for side: float in [-1.0, 1.0]:
		for y: float in [0.690, 0.292]:
			kit.sunk_screw(Vector3(0.768 * side, y, CASE.y), Vector3.BACK, 0.0185, 0.55)
	# the narrow panels on the cut corners
	var plan := _bayed(CASE, CASE_CUT, CASE_BAY)
	for k: int in [5, 7, 9, 11]:
		var a := plan[k]
		var b := plan[(k + 1) % plan.size()]
		var out := _out(plan, k)
		var along := (b - a).normalized() * 0.0050
		kit.joints([PackedVector3Array([_at(a + along, CASE_EDGE), _at(a + along, SKIRT)]), PackedVector3Array([_at(b - along, CASE_EDGE), _at(b - along, SKIRT)]), PackedVector3Array([_at(a + along, 0.301), _at(b - along, 0.301)])], out, LINE)
	# the back, which the picture doesn't show: two doors and an air vent
	var rear := func(u: float, y: float) -> Vector3: return Vector3(-u, y, -CASE.y)
	kit.joints(_tabbed(rear, true, false, 0.304, SKIRT), Vector3.FORWARD, LINE)
	for x: float in [-0.768, -0.050, 0.050, 0.768]:
		for y: float in [0.700, 0.351 if absf(x) < 0.1 else 0.300]:
			kit.sunk_screw(rear.call(x, y), Vector3.FORWARD, 0.0185, 0.5)
	kit.push(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -CASE.y)))
	kit.fine(0.010)
	kit.use(Stuff.PAINT, Color("17130f"), 0.0, 0.3)
	kit.clean(0.3)
	for k in 8:
		kit.push(Transform3D(Basis.IDENTITY, Vector3(0.42, 0.0, -0.420 - 0.026 * k)))
		kit.prism(Kit.rounded(Vector2(0.36, 0.013), 0.006, 3), -0.002, 0.0006, 1, 0.0005, 0.0)
		kit.pop()
	kit.far_off()
	kit.slats(PackedVector3Array([Vector3(0.24, 0.0006, -0.615), Vector3(0.60, 0.0006, -0.615), Vector3(0.60, 0.0006, -0.407), Vector3(0.24, 0.0006, -0.407)]), Vector3.UP, Vector3.BACK, 0.026, 0.5, 0.0065, CREAM.darkened(0.05), 0.5)
	kit.end_fine()
	kit.pop()


# --- the table ---

static func _table(kit: Kit) -> void:
	var cut := Vector2.ONE * TABLE_CUT
	kit.use(Stuff.COATED, CREAM, 0.62)
	var skirt := _oct(TABLE, cut, 0.0025)
	kit.prism(skirt, SKIRT, SEAM + 0.004, 2, 0.0085, 0.0)
	for k in 8:
		if k == 0:
			continue
		var out := _out(skirt, k)
		kit.scuff(_at(skirt[k], SKIRT), _at(skirt[(k + 1) % 8], SKIRT), out + Vector3.DOWN * 0.6, 0.90, 0.0075)
		kit.stain_along(_at(skirt[k], SEAM), _at(skirt[(k + 1) % 8], SEAM), 0.016, 0.50)
		var corner := (_out(skirt, k - 1) + out).normalized()
		kit.rub(_at(skirt[k], SKIRT), _at(skirt[k], SKIRT + 0.018), corner, 0.034, 1.5)
		kit.scuff(_at(skirt[k], SKIRT), _at(skirt[k], SEAM), corner, 0.95, 0.0075)
	kit.use(Stuff.PAINT, ORANGE, 0.63, 0.42)
	kit.clean(0.45)
	# in front the orange goes on below the light
	var front := TABLE.x - TABLE_CUT
	kit.block(Vector3(0.0, (SKIRT + SEAM) * 0.5 - 0.0005, TABLE.y - 0.030), Vector3(front * 2.0, SEAM - SKIRT, 0.060), 0.0075, 0.0, Basis.IDENTITY, [Vector3.FORWARD])
	kit.scuff(Vector3(-front, SKIRT, TABLE.y), Vector3(front, SKIRT, TABLE.y), Vector3(0.0, -0.7, 1.0), 0.80, 0.0095)
	for side: float in [-1.0, 1.0]:
		kit.rub(Vector3(front * side, SKIRT, TABLE.y), Vector3(front * side, SKIRT + 0.05, TABLE.y), Vector3(side * 0.4, 0.0, 1.0), 0.022, 1.05)
	var plan := _oct(TABLE, cut)
	kit.bevelled(plan, SEAM + 0.0015, TOP, 0.028, 0.019, 1, 0.0070, 0.0)
	var high := Kit.inset(plan, 0.028)
	for k in 8:
		var j := (k + 1) % 8
		var out := _out(plan, k)
		kit.scuff(_at(plan[k], TOP - 0.019), _at(plan[j], TOP - 0.019), out + Vector3.UP * 0.6, 0.90, 0.0105)
		kit.scuff(_at(high[k], TOP), _at(high[j], TOP), out * 0.3 + Vector3.UP, 0.60, 0.0095)
		kit.scuff(_at(plan[k], SEAM), _at(plan[j], SEAM), out, 0.70, 0.0085)
		var corner := (_out(plan, (k + 7) % 8) + out).normalized()
		var bare := 1.55 if plan[k].y > 0.0 else 1.0
		kit.rub(_at(plan[k], SEAM), _at(plan[k], TOP - 0.019), corner, 0.018, bare)
		kit.rub(_at(plan[k], TOP - 0.019), _at(plan[k], TOP - 0.030), corner, 0.036, bare)
		kit.rub(_at(plan[k], TOP - 0.019), _at(high[k], TOP), corner + Vector3.UP, 0.030, bare)
	kit.use(Stuff.PAINT, MAT, 0.10, 0.56)
	kit.clean(0.12)
	var mat := _oct(MAT_HALF, Vector2.ONE * MAT_CUT)
	_flat(kit, mat, TOP + 0.0014)
	kit.use(Stuff.PAINT, Color("24150c"), 0.0, 0.3)
	kit.clean(0.2)
	_flat(kit, Kit.inset(mat, -0.0055), TOP + 0.0007)
	_scratches(kit)
	# the light along the front
	kit.use(Stuff.RUBBER, Color("2a3233"), 0.0, 0.5)
	kit.clean(0.3)
	kit.block(Vector3(0.0, STRIP.z - 0.004, TABLE.y), Vector3(STRIP.x * 2.0 + 0.004, STRIP.y * 2.0 + 0.008, 0.0022), 0.0008, 0.0, Basis.IDENTITY, [Vector3.FORWARD])
	kit.use(Stuff.PAINT, CYAN, 0.0, 0.8)
	kit.light(0.74, 0.0)
	for k in 4:
		kit.block(Vector3(STRIP.x * (k - 1.5) * 0.5, STRIP.z, TABLE.y + 0.0012), Vector3(STRIP.x * 0.5, STRIP.y * 2.0, 0.0030), 0.0008, 0.0, Basis.IDENTITY, [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT])
	kit.use(Stuff.PAINT, LINE, 0.0, 0.3)
	kit.clean(0.4)
	for side: float in [-1.0, 1.0]:
		kit.plane(PackedVector3Array([Vector3((STRIP.x + 0.004) * side, SEAM - 0.002, TABLE.y + 0.0006), Vector3((front - 0.004) * side, SEAM - 0.002, TABLE.y + 0.0006), Vector3((front - 0.004) * side, SEAM + 0.003, TABLE.y + 0.0006), Vector3((STRIP.x + 0.004) * side, SEAM + 0.003, TABLE.y + 0.0006)]), Vector3.BACK)
	kit.lamp(Vector3(0.0, SEAM - 0.05, TABLE.y + 0.22), CYAN, 0.22, 1.7, true, 0.0)


# A flat piece `plan` facing up at height `y`.
static func _flat(kit: Kit, plan: PackedVector2Array, y: float) -> void:
	var face := PackedVector3Array()
	for p in plan:
		face.append(_at(p, y))
	kit.plane(face, Vector3.UP)


# What years of work have scored into the mat: long shallow scratches, hardly paler than it is.
static func _scratches(kit: Kit) -> void:
	kit.fine(0.0026)
	for k in 64:
		var at := Vector3(kit.rand(-0.80, 0.80), TOP + 0.0021, kit.rand(-0.40, 0.44))
		var turn := kit.rand(-0.60, 0.60) + (PI * 0.5 if k % 5 == 0 else 0.0)
		var long := kit.rand(0.05, 0.30)
		var bow := kit.rand(-0.10, 0.10)
		kit.use(Stuff.PAINT, MAT.lightened(kit.rand(0.045, 0.12)), 0.0, 0.62)
		kit.clean(0.12)
		var half := kit.rand(0.0009, 0.0016)
		var last := at
		for j in 3:
			var way := Vector3(cos(turn + bow * j), 0.0, sin(turn + bow * j))
			var next := last + way * long / 3.0
			if absf(next.x) > MAT_HALF.x - 0.10 or absf(next.z) > MAT_HALF.y - 0.03:
				break
			var side := Vector3(-way.z, 0.0, way.x)
			var from := half if j == 1 or j == 2 else half * 0.3
			var to := half if j < 2 else half * 0.3
			kit.plane(PackedVector3Array([last - side * from, next - side * to, next + side * to, last + side * from]), Vector3.UP)
			last = next
	kit.far_off()
	kit.end_fine()


# --- the posts and the beam ---

static func _posts(kit: Kit) -> void:
	var face := PackedVector2Array(POST_FACE)
	face[0].y = TOP
	var full := Kit.inset(face, -POST_BEVEL)
	var n := full.size()
	for side: float in [-1.0, 1.0]:
		kit.use(Stuff.COATED, CREAM, 0.62)
		# along x: a place in the outline is (z, y)
		var from := POST.x if side > 0.0 else -POST.y
		kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.RIGHT * from))
		var wide := POST.y - POST.x
		kit.bevelled(full, 0.0, wide, POST_BEVEL, POST_BEVEL, 3, 0.0075, 0.0)
		for k in range(1, n):
			var a := full[k]
			var b := full[(k + 1) % n]
			var p := face[k]
			var q := face[(k + 1) % n]
			for end: Array in [[0.0, POST_BEVEL, -1.0], [wide, wide - POST_BEVEL, 1.0]]:
				var out := Vector3(0.0, float(end[2]), 0.0)
				kit.scuff(Vector3(p.x, end[0], p.y), Vector3(q.x, end[0], q.y), out, 0.90, 0.0078)
				kit.scuff(Vector3(a.x, end[1], a.y), Vector3(b.x, end[1], b.y), out * 0.5 + Vector3(b.y - a.y, 0.0, a.x - b.x).normalized() * 0.5, 0.92, 0.0078)
				if k in [2, 5, 6, 7, 8]:
					var ahead := Vector3(b.y - a.y, 0.0, a.x - b.x).normalized() + Vector3(a.y - full[k - 1].y, 0.0, full[k - 1].x - a.x).normalized()
					kit.rub(Vector3(a.x, end[1], a.y), Vector3(a.x, lerpf(end[1], end[0], 0.3), a.y), out * 0.5 + ahead, kit.rand(0.018, 0.030), kit.rand(1.2, 1.7))
			if k in [2, 6, 7]:
				kit.scuff(Vector3(a.x, POST_BEVEL, a.y), Vector3(a.x, wide - POST_BEVEL, a.y), Vector3(b.y - full[k - 1].y, 0.0, full[k - 1].x - b.x).normalized(), 1.0, 0.0080)
		kit.pop()
		for z: float in [face[0].x, face[1].x + POST_BEVEL]:
			kit.stain_along(Vector3(POST.x * side, TOP + 0.012, z), Vector3(POST.y * side, TOP + 0.012, z), 0.055, 0.68)
		for x: float in [POST.x, POST.y]:
			kit.stain_along(Vector3(x * side, TOP + 0.012, face[0].x), Vector3(x * side, TOP + 0.012, face[1].x), 0.060, 0.66)
		kit.stain_along(Vector3(POST.x * side, 1.840, face[4].x + POST_BEVEL), Vector3(POST.y * side, 1.840, face[4].x + POST_BEVEL), 0.045, 0.80)
		kit.stain(Vector3(POST.x * side, BEAM.x, BEAM.y), 0.175, 0.62)
		kit.drip(Vector3(POST.x * side, BEAM.x - 0.14, BEAM.y), Vector3(POST.x * side, BEAM.x - 0.14, BEAM.y), 0.34, 0.07, 0.45)


static func _beam(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.42, 0.52)
	kit.clean(0.35)
	kit.drum(Vector3(-POST.x + 0.030, BEAM.x, BEAM.y), Vector3.RIGHT, BEAM_R, POST.x * 2.0 - 0.060, 0.002, 0.0, 36, 0)
	for side: float in [-1.0, 1.0]:
		kit.push(Transform3D(Kit.facing(Vector3.LEFT * side), Vector3(POST.x * side, BEAM.x, BEAM.y)))
		kit.use(Stuff.BRUSHED, Color("e8eaeb"), 0.08, 0.54)
		kit.clean(0.35)
		kit.spin(PackedVector2Array([Vector2(0.143, 0.0), Vector2(0.143, 0.034), Vector2(0.122, 0.058), Vector2(0.0985, 0.058)]), 0.0035, 0.2, 40)
		kit.pop()
		kit.stain(Vector3((POST.x - 0.05) * side, BEAM.x - 0.02, BEAM.y), BEAM_R * 1.35, 0.42)
	for k in 5:
		var x := kit.rand(-0.70, 0.70)
		var a := kit.rand(0.2, 1.4)
		var at := Vector3(x, BEAM.x + BEAM_R * sin(a), BEAM.y + BEAM_R * cos(a))
		kit.rub(at, at + Vector3(kit.rand(0.02, 0.09), 0.0, 0.0), at - Vector3(x, BEAM.x, BEAM.y), 0.007, 0.85)


# --- the arm ---

static func _steel(kit: Kit, tone := STEEL, gloss := 0.52) -> void:
	kit.use(Stuff.PAINT, tone, 0.20, gloss)
	kit.clean(0.30)


static func _arm(kit: Kit) -> void:
	# the clamp on the beam, and the block and plate that hang from it
	_steel(kit)
	kit.polish = Color("a5a39f", 0.30)
	var middle := Vector2((CLAMP_Z.x + CLAMP_Z.y) * 0.5, (CLAMP_Y.x + CLAMP_Y.y) * 0.5)
	var plan := Kit.oct(CLAMP_Z.y - CLAMP_Z.x, CLAMP_Y.y - CLAMP_Y.x, CLAMP_CUT)
	for k in plan.size():
		plan[k] += middle
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO))
	kit.prism(plan, CLAMP_X.x, CLAMP_X.y, 3, 0.0058, 0.2)
	kit.prism(PackedVector2Array([Vector2(-0.415, 1.874), Vector2(-0.211, 1.874), Vector2(-0.211, 1.912), Vector2(-0.415, 1.912)]), -0.034, 0.134, 3, 0.0045, 0.2)
	kit.prism(PackedVector2Array([Vector2(-0.2115, 1.880), Vector2(-0.2115, 1.745), Vector2(-0.236, 1.697), Vector2(-0.279, 1.672), Vector2(-0.333, 1.672), Vector2(-0.376, 1.697), Vector2(-0.400, 1.745), Vector2(-0.400, 1.880)]), 0.022, 0.078, 3, 0.0045, 0.2)
	kit.pop()
	kit.polish.a = 0.0
	for x: float in [-0.024, 0.134]:
		for up: float in [-1.0, 1.0]:
			for deep: float in [-1.0, 1.0]:
				var out := Vector3(0.0, up, deep).normalized()
				var at := Vector3(x, middle.y, middle.x) + Vector3(0.0, up * ((CLAMP_Y.y - CLAMP_Y.x) * 0.5 - CLAMP_CUT * 0.5), deep * ((CLAMP_Z.y - CLAMP_Z.x) * 0.5 - CLAMP_CUT * 0.5))
				_socket(kit, at, out, 0.0215)
	for x: float in [CLAMP_X.x, CLAMP_X.y]:
		kit.stain(Vector3(x, BEAM.x, BEAM.y), BEAM_R * 1.25, 0.55)
	# shoulder
	_steel(kit, DARK, 0.60)
	kit.polish = Color("8d8b87", 0.22)
	_turned(kit, Vector3(0.024, SHOULDER.x, SHOULDER.y), -1.0, [Vector2(0.074, 0.0), Vector2(0.074, 0.022), Vector2(0.091, 0.026), Vector2(0.091, 0.086), Vector2(0.071, 0.113), Vector2(0.064, 0.115)], 0.0060)
	_steel(kit, Color("5f5d5a"), 0.62)
	kit.polish = Color("b5b3ae", 0.35)
	_turned(kit, Vector3(-0.089, SHOULDER.x, SHOULDER.y), -1.0, [Vector2(0.066, 0.0), Vector2(0.066, 0.016), Vector2(0.060, 0.022), Vector2(0.034, 0.022)], 0.0035)
	kit.use(Stuff.PAINT, Color("1b1a18"), 0.0, 0.4)
	kit.clean(0.3)
	kit.drum(Vector3(-0.109, SHOULDER.x, SHOULDER.y), Vector3.LEFT, 0.036, 0.0030, 0.001, 0.0, 24)
	kit.signal_lamp("status", "status", Vector3(-0.1105, SHOULDER.x, SHOULDER.y), Vector3(0.0085, 0.0225, 0.0225))
	_cap(kit, Vector3(0.086, SHOULDER.x, SHOULDER.y), 1.0, [Vector2(0.060, 0.0), Vector2(0.080, 0.0), Vector2(0.080, 0.062), Vector2(0.073, 0.106), Vector2(0.052, 0.136), Vector2(0.025, 0.149), Vector2(0.0, 0.151)])
	_steel(kit, DARK)
	kit.drum(Vector3(0.076, SHOULDER.x, SHOULDER.y), Vector3.RIGHT, 0.066, 0.012, 0.001, 0.0, 24, 0)
	# the upper half, down to the elbow
	kit.push(Transform3D(Basis.IDENTITY, Vector3(UPPER_X, 0.0, 0.0)))
	var top := _oct(Vector2(0.047, 0.064), Vector2(0.018, 0.024))
	var low := _oct(Vector2(0.043, 0.056), Vector2(0.016, 0.022))
	for k in 8:
		top[k].y += SHOULDER.y
		low[k].y += ELBOW.y
	kit.loft(low, ELBOW.x + 0.02, top, SHOULDER.x - 0.02, 0, 0.0110, 0.2)
	kit.pop()
	_turned(kit, Vector3(-0.004, ELBOW.x, ELBOW.y), -1.0, [Vector2(0.060, 0.0), Vector2(0.084, 0.0), Vector2(0.088, 0.010), Vector2(0.088, 0.086), Vector2(0.078, 0.095)], 0.0060)
	_turned(kit, Vector3(0.008, ELBOW.x + 0.006, ELBOW.y), 1.0, [Vector2(0.060, 0.0), Vector2(0.098, 0.0), Vector2(0.108, 0.012), Vector2(0.108, 0.076), Vector2(0.090, 0.094), Vector2(0.076, 0.096)], 0.0080)
	kit.drum(Vector3(-0.010, ELBOW.x, ELBOW.y), Vector3.RIGHT, 0.074, 0.024, 0.001, 0.0, 24, 0)
	_cap(kit, Vector3(-0.099, ELBOW.x, ELBOW.y), -1.0, [Vector2(0.060, 0.0), Vector2(0.080, 0.0), Vector2(0.080, 0.014), Vector2(0.066, 0.036), Vector2(0.0, 0.038)])
	_cap(kit, Vector3(0.104, ELBOW.x + 0.006, ELBOW.y), 1.0, [Vector2(0.060, 0.0), Vector2(0.080, 0.0), Vector2(0.080, 0.012), Vector2(0.066, 0.030), Vector2(0.0, 0.032)])
	# the lower half, up to the wrist
	_steel(kit, DARK, 0.60)
	kit.polish = Color("8d8b87", 0.22)
	var way := Vector3(0.0, WRIST.x - ELBOW.x, WRIST.y - ELBOW.y)
	var long := way.length()
	way /= long
	kit.push(Transform3D(Basis(Vector3.RIGHT, way, Vector3.RIGHT.cross(way)), Vector3(LOWER_X + 0.006, ELBOW.x, ELBOW.y)))
	kit.loft(_oct(Vector2(0.046, 0.071), Vector2(0.020, 0.026)), 0.03, _oct(Vector2(0.041, 0.062), Vector2(0.018, 0.024)), long - 0.02, 0, 0.0110, 0.2)
	kit.pop()
	_turned(kit, Vector3(0.012, WRIST.x, WRIST.y), 1.0, [Vector2(0.050, 0.0), Vector2(0.074, 0.0), Vector2(0.074, 0.066), Vector2(0.050, 0.066)], 0.0045)
	kit.drum(Vector3(-0.001, WRIST.x, WRIST.y), Vector3.RIGHT, 0.058, 0.092, 0.001, 0.0, 24, 0)
	_cap(kit, Vector3(0.003, WRIST.x, WRIST.y), -1.0, [Vector2(0.050, 0.0), Vector2(0.071, 0.0), Vector2(0.071, 0.018), Vector2(0.057, 0.036), Vector2(0.0, 0.038)])
	_cap(kit, Vector3(0.087, WRIST.x, WRIST.y), 1.0, [Vector2(0.050, 0.0), Vector2(0.071, 0.0), Vector2(0.071, 0.018), Vector2(0.057, 0.036), Vector2(0.0, 0.038)])
	kit.polish.a = 0.0


# A round part of the arm along x: `profile` is (radius, metres from `at`) and goes toward `side`.
static func _turned(kit: Kit, at: Vector3, side: float, profile: Array[Vector2], lip: float) -> void:
	kit.push(Transform3D(Kit.facing(Vector3.RIGHT * side), at))
	kit.spin(PackedVector2Array(profile), lip, 0.2, 28)
	kit.pop()


# An orange lid over a joint, worn along its edge.
static func _cap(kit: Kit, at: Vector3, side: float, profile: Array[Vector2]) -> void:
	kit.polish.a = 0.0
	kit.use(Stuff.PAINT, ARM_ORANGE, 0.60, 0.46)
	kit.clean(0.5)
	_turned(kit, at, side, profile, 0.0035)
	for ring: int in [2, 3]:
		var r := profile[ring].x
		var x := at.x + profile[ring].y * side
		for k in 12:
			var a := TAU * k / 12.0
			var b := TAU * (k + 1) / 12.0
			var out := Vector3(side * 0.7, cos((a + b) * 0.5), sin((a + b) * 0.5))
			kit.scuff(Vector3(x, at.y + r * cos(a), at.z + r * sin(a)), Vector3(x, at.y + r * cos(b), at.z + r * sin(b)), out, 0.62, 0.0052)


static func _socket(kit: Kit, at: Vector3, out: Vector3, r: float) -> void:
	kit.use(Stuff.PAINT, Color("201e1c"), 0.0, 0.4)
	kit.clean(0.3)
	kit.drum(at, out, r, 0.0010, 0.0003, 0.0, 16)
	kit.use(Stuff.BRUSHED, Color("aaa7a1"), 0.12, 0.5)
	kit.clean(0.3)
	kit.drum(at, out, r * 0.80, 0.0055, 0.0016, 0.3, 16)
	kit.use(Stuff.PAINT, Color("14110e"), 0.0, 0.3)
	kit.clean(0.3)
	kit.drum(at + out * 0.0052, out, r * 0.46, 0.0006, 0.0002, 0.0, 6)
	kit.stain(at, r * 1.7, 0.45)


# --- the gripper ---

static func _gripper(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(HEAD.x, 0.0, WRIST.y)))
	_steel(kit, Color("4a4845"), 0.60)
	kit.spin(PackedVector2Array([Vector2(0.042, 1.395), Vector2(0.040, 1.430), Vector2(0.050, 1.475)]), 0.003, 0.2, 24)
	_steel(kit, Color("565451"), 0.62)
	kit.polish = Color("b9b7b2", 0.45)
	kit.spin(PackedVector2Array([Vector2(0.050, 1.366), Vector2(0.068, 1.366), Vector2(0.068, 1.408), Vector2(0.040, 1.411)]), 0.0046, 0.3, 28)
	kit.spin(PackedVector2Array([Vector2(0.063, 1.330), Vector2(0.063, 1.354), Vector2(0.050, 1.355)]), 0.0032, 0.3, 28)
	kit.polish.a = 0.0
	kit.use(Stuff.PAINT, Color("171614"), 0.0, 0.4)
	kit.clean(0.2)
	kit.drum(Vector3(0.0, 1.350, 0.0), Vector3.UP, 0.054, 0.020, 0.001, 0.0, 24, 0)
	kit.pop()
	kit.polish.a = 0.0
	kit.push(Transform3D(Basis.IDENTITY, Vector3(HEAD.x, 0.0, HEAD.y)))
	kit.use(Stuff.PAINT, ARM_ORANGE, 0.64, 0.46)
	kit.clean(0.35)
	var half := Vector2(0.105, 0.100)
	var body := _oct(half, Vector2(0.040, 0.040))
	var high := Kit.inset(body, 0.036)
	kit.tiers([body, body, high], [1.264, 1.306, 1.342], 1, 0.0060, 0.0)
	for k in 8:
		var out := _out(body, k)
		kit.scuff(_at(body[k], 1.306), _at(body[(k + 1) % 8], 1.306), out + Vector3.UP * 0.8, 1.25, 0.0085)
		kit.scuff(_at(high[k], 1.342), _at(high[(k + 1) % 8], 1.342), out * 0.4 + Vector3.UP, 0.75, 0.0062)
		kit.scuff(_at(body[k], 1.264), _at(body[k], 1.306), (_out(body, (k + 7) % 8) + out).normalized(), 0.85, 0.0065)
	kit.rub(_at(body[0], 1.306), _at(body[0].lerp(body[1], 0.3), 1.306), Vector3(-0.3, 0.8, 1.0), 0.016, 1.5)
	_steel(kit, Color("5b5956"), 0.60)
	kit.polish = Color("c5c2bc", 0.55)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.020)))
	kit.prism(_oct(Vector2(0.105, 0.108), Vector2(0.044, 0.046)), 1.244, 1.2645, 3, 0.0034, 0.3)
	kit.pop()
	# the motor at its side, and the block the fingers move in
	_steel(kit, Color("474542"), 0.56)
	kit.polish = Color("98958f", 0.26)
	kit.block(Vector3(-0.108, 1.267, 0.022), Vector3(0.064, 0.100, 0.076), 0.0090, 0.2)
	kit.block(Vector3(0.0, 1.222, 0.066), Vector3(0.074, 0.050, 0.110), 0.005, 0.3)
	kit.polish.a = 0.0
	for side: float in [-1.0, 1.0]:
		_finger(kit, side)
	kit.pop()


# One finger, seen from above: from its pivot under the head out to a knee and on to the pad at its tip.
static func _finger(kit: Kit, side: float) -> void:
	const PIVOT := Vector2(0.116, 0.116)
	kit.use(Stuff.PAINT, ARM_ORANGE, 0.62, 0.46)
	kit.clean(0.35)
	var plan := PackedVector2Array([Vector2(0.088, 0.086), Vector2(0.146, 0.086), Vector2(0.163, 0.165), Vector2(0.159, 0.212), Vector2(0.105, 0.331), Vector2(0.078, 0.331), Vector2(0.078, 0.250), Vector2(0.101, 0.204), Vector2(0.088, 0.140)])
	for k in plan.size():
		plan[k] = Vector2(plan[k].x * side, plan[k].y)
	kit.carve(plan, 1.202, 1.255, 3, 0.0038, 0.0)
	for k in plan.size():
		var a := plan[k]
		var b := plan[(k + 1) % plan.size()]
		var out := Vector3((b.y - a.y) * side, 0.0, (a.x - b.x) * side).normalized()
		for y: float in [1.202, 1.255]:
			kit.scuff(_at(a, y), _at(b, y), out + Vector3.UP * signf(y - 1.22), 0.90, 0.0055)
		kit.scuff(_at(a, 1.202), _at(a, 1.255), out, 0.70, 0.0050)
	for y: float in [1.176, 1.250]:
		kit.drum(Vector3(PIVOT.x * side, y, PIVOT.y), Vector3.UP, 0.032, 0.014, 0.003, 0.5, 20, 3)
	_steel(kit, Color("5b5956"), 0.55)
	kit.drum(Vector3(PIVOT.x * side, 1.170, PIVOT.y), Vector3.UP, 0.016, 0.098, 0.002, 0.3, 16)
	_socket(kit, Vector3(PIVOT.x * side, 1.2645, PIVOT.y), Vector3.UP, 0.0185)
	# the pad, and the rod that pulls the finger shut
	kit.use(Stuff.BRUSHED, Color("a19e99"), 0.16, 0.42)
	kit.clean(0.3)
	kit.block(Vector3(0.0585 * side, 1.2255, 0.297), Vector3(0.039, 0.066, 0.070), 0.0032, 0.5)
	_steel(kit, DARK)
	kit.tube(PackedVector3Array([Vector3(0.020 * side, 1.226, 0.106), Vector3(0.106 * side, 1.229, 0.190)]), 0.0095, 10, 0.0, 0, false, true)


# --- the pipe on its left end ---

static func _pipe(kit: Kit) -> void:
	const OUT := -1.062
	var flange := Vector3(-CASE.x, 0.411, -0.105)
	var bends := PackedVector3Array([flange + Vector3(0.02, 0.0, 0.0), Vector3(OUT, flange.y, flange.z), Vector3(OUT, 0.602, flange.z), Vector3(OUT, 0.598, -0.398), Vector3(-0.90, 0.592, -0.412)])
	kit.use(Stuff.BRUSHED, Color("e2e4e5"), 0.10, 0.58)
	kit.clean(0.35)
	kit.tube(Kit.bend(bends, 0.062, 6), 0.0265, 16, 0.0, 0, false, false)
	kit.use(Stuff.RUBBER, Color("1d1d1e"), 0.05, 0.56)
	kit.clean(0.3)
	kit.drum(flange, Vector3.LEFT, 0.048, 0.016, 0.004, 0.3, 24)
	kit.push(Transform3D(Kit.facing(Vector3.FORWARD), Vector3(OUT, 0.602, -0.205)))
	kit.spin(PackedVector2Array([Vector2(0.0265, 0.0), Vector2(0.040, 0.0), Vector2(0.040, 0.118), Vector2(0.0265, 0.118)]), 0.0045, 0.2, 24)
	kit.pop()
	kit.stain(flange, 0.075, 0.55)
	kit.drip(flange - Vector3.UP * 0.04, flange - Vector3.UP * 0.04, 0.10, 0.030, 0.45)
