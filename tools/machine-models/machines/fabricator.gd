extends RefCounted
## The fabricator: a cream cabinet with an orange table top and a dark work mat, two posts that carry an orange beam, and on the
## beam the print head over the mat. Two lamp tubes light the work from behind. Measured off the approved picture, a tenth larger.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024

const CREAM := Color("ddd5c4")
const ORANGE := Color("b8510d")
const HEAD := Color("342d2b")
const HEAD_DARK := Color("1f1b1a")
const NICKEL := Color("b9b5af")
const MAT := Color("2b2724")
const GAP_TONE := Color("2a231b")
const LAMP := Color("ffd9a3")
const WARM := Color("ffb068")
const SHEET := Color("9d9384")
const CAP_TONE := Color("8d847b")

## The cabinet: half its width, how far it reaches to the front and to the back, and its cut corners in front.
const CASE := Vector2(0.773, 0.485)
const CASE_BACK := -0.414
const CASE_CUT := 0.072
## The table: the same, then the heights of its lower edge, of the bevel round its top and of the top, and how far the bevel
## draws in.
const TABLE := Vector2(0.825, 0.543)
const TABLE_BACK := -0.448
const TABLE_CUT := 0.095
const BACK_CUT := 0.014
const TABLE_LOW := 0.768
const TABLE_BEVEL := 0.8275
const TABLE_TOP := 0.846
const BEVEL := 0.013
## The door in the front: half its width and its height.
const DOOR := Vector2(0.660, 0.696)
const MAT_HALF := 0.720
const MAT_BACK := -0.300
const MAT_FRONT := 0.464
const MAT_CUT := 0.040
const MAT_TOP := 0.853
## The posts: from where to where they reach sideways and back to front, their cut corners, the heights where the foot begins to
## lean out and where it stands upright again, how far forward it comes, and the heights of the top's bevel and the top.
const POST := Vector2(0.683, 0.792)
const POST_BACK := -0.347
const POST_FRONT := -0.161
const POST_CUT := 0.0185
const KNEE := 1.052
const TOE := 0.890
const TOE_FRONT := -0.027
const POST_BEVEL := 1.778
const POST_TOP := 1.795
## The sheet behind the work.
const SHEET_TOP := 1.430
const SHEET_THICK := 0.016
## The beam: half its length, its heights and its depth.
const BEAM := 0.857
const BEAM_LOW := 1.5015
const BEAM_TOP := 1.692
const BEAM_BACK := -0.284
const BEAM_FRONT := -0.084
const BEAM_CUT := 0.026
## The print head: the middle of it, and for each of its levels half its width, its cut corners and its height.
const HEAD_AT := Vector2(-0.0385, 0.059)
const CROWN := Vector3(0.068, 0.0, 1.712)
const SHOULDER := Vector3(0.134, 0.066, 1.648)
const WAIST := Vector3(0.134, 0.066, 1.507)
const NECK := Vector3(0.100, 0.041, 1.465)
const CHIN := Vector3(0.100, 0.041, 1.301)
const TIP := Vector3(0.086, 0.029, 1.280)
## The lamp tubes: height, depth and radius.
const LOW_LAMP := Vector3(0.8845, -0.309, 0.0205)
const HIGH_LAMP := Vector3(1.4575, -0.205, 0.0195)
const CAP := 0.036


static func build(kit: Kit) -> void:
	kit.neat = true
	_case(kit)
	_door(kit)
	_rear(kit)
	_table(kit)
	_sheet(kit)
	for side: float in [-1.0, 1.0]:
		_post(kit, side)
	_beam(kit)
	_head(kit)
	for lamp: Vector3 in [LOW_LAMP, HIGH_LAMP]:
		_tube(kit, lamp)
	kit.lamp(Vector3(0.0, 1.10, -0.06), Color("ffb56b"), 0.30, 1.7, false, 0.0)


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


# A ground plan from `back` to `front`, `half` wide to each side, with its corners cut off: by `cut` in front, a little behind.
static func _plan(half: float, front: float, back: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-half + cut, front), Vector2(half - cut, front), Vector2(half, front - cut), Vector2(half, back + BACK_CUT), Vector2(half - BACK_CUT, back), Vector2(-half + BACK_CUT, back),
		Vector2(-half, back + BACK_CUT), Vector2(-half, front - cut)])


# Chips every edge of the ground plan `plan` at height `y`, facing outward and by `up` upward.
static func _chip_round(kit: Kit, plan: PackedVector2Array, y: float, up: float, power: float, reach := 0.011) -> void:
	for k in plan.size():
		var a := _at(plan[k], y)
		var b := _at(plan[(k + 1) % plan.size()], y)
		kit.scuff(a, b, ((a + b) * Vector3(1.0, 0.0, 1.0)).normalized() + Vector3.UP * up, power, reach)


# --- the cabinet ---

static func _case(kit: Kit) -> void:
	var plan := _plan(CASE.x, CASE.y, CASE_BACK, CASE_CUT)
	kit.use(Stuff.PAINT, CREAM, 0.14)
	kit.prism(plan, 0.0, TABLE_LOW + 0.004, 0, 0.008, 0.0)
	for k in plan.size():
		var a := _at(plan[k], 0.0)
		var b := _at(plan[(k + 1) % plan.size()], 0.0)
		var out := a.normalized()
		kit.scuff(a, a + Vector3.UP * TABLE_LOW, out, 1.15, 0.008)
		kit.rub(a, a + Vector3.UP * 0.10, out, 0.016, 0.9)
		kit.stain_along(a, b, 0.075, 0.55)
		kit.stain_along(a + Vector3.UP * TABLE_LOW, b + Vector3.UP * TABLE_LOW, 0.060, 0.85)
		for j in 3:
			kit.stain(a.lerp(b, kit.rand(0.0, 1.0)) + Vector3.UP * kit.rand(0.0, 0.04), kit.rand(0.07, 0.17), 0.42)
	for k in 5:
		var x := kit.rand(-0.70, 0.70)
		kit.drip(Vector3(x, TABLE_LOW, CASE.y), Vector3(x, TABLE_LOW, CASE.y), kit.rand(0.10, 0.26), 0.012, 0.30)
	for z: float in [-0.20, 0.05, 0.28]:
		kit.drip(Vector3(-CASE.x, TABLE_LOW, z), Vector3(-CASE.x, TABLE_LOW, z), kit.rand(0.12, 0.30), 0.012, 0.32)


# The door in the front, flush in its gap, with the maker's plate.
static func _door(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, CASE.y)))
	var leaf := func(by: float, cut: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(DOOR.x + by, 0.004), Vector2(DOOR.x + by, -DOOR.y - by + cut), Vector2(DOOR.x + by - cut, -DOOR.y - by), Vector2(-DOOR.x - by + cut, -DOOR.y - by), Vector2(-DOOR.x - by, -DOOR.y - by + cut), Vector2(-DOOR.x - by, 0.004)])
	kit.fine(0.0045)
	_gap(kit, leaf.call(0.0055, 0.014), leaf.call(-0.002, 0.010), 2, GAP_TONE)
	kit.far_off()
	_gap(kit, leaf.call(0.0115, 0.014), leaf.call(-0.002, 0.010), 1, CREAM.darkened(0.42))
	kit.end_fine()
	kit.use(Stuff.PAINT, CREAM, 0.12)
	kit.prism(leaf.call(0.0, 0.012), 0.0, 0.0032, 1, 0.0030, 0.0)
	kit.pop()
	var z := CASE.y + 0.0032
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(DOOR.x * side, 0.0, z)
		kit.stain_along(foot, foot + Vector3.UP * DOOR.y, 0.020, 0.50)
		kit.scuff(foot, foot + Vector3.UP * DOOR.y, Vector3.BACK, 0.75, 0.007)
	kit.stain_along(Vector3(-DOOR.x, DOOR.y, z), Vector3(DOOR.x, DOOR.y, z), 0.024, 0.60)
	kit.stain_along(Vector3(-DOOR.x, 0.0, z), Vector3(DOOR.x, 0.0, z), 0.060, 0.50)
	for k in 7:
		kit.stain(Vector3(kit.rand(-0.62, 0.62), kit.rand(0.0, 0.05), z), kit.rand(0.05, 0.12), 0.40)
	kit.plate("plate_fabricator", Vector3(-0.451, 0.118, z), Vector3.BACK, 0.238)
	kit.stain(Vector3(-0.451, 0.040, z), 0.09, 0.35)


# The dark line between ground plans `outer` and `inner`, open below; every side cut into `parts`.
static func _gap(kit: Kit, outer: PackedVector2Array, inner: PackedVector2Array, parts: int, tone: Color) -> void:
	kit.use(Stuff.PAINT, tone, 0.0, 0.3)
	kit.clean(0.4)
	for k in outer.size() - 1:
		for j in parts:
			var from := float(j) / parts
			var to := (j + 1.0) / parts
			kit.plane(PackedVector3Array([_at(outer[k].lerp(outer[k + 1], from), 0.0006), _at(outer[k].lerp(outer[k + 1], to), 0.0006), _at(inner[k].lerp(inner[k + 1], to), 0.0006), _at(inner[k].lerp(inner[k + 1], from), 0.0006)]), Vector3.UP)


# The back, which the picture doesn't show: a panel held by screws, with the air vent for the drives in it.
static func _rear(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, CASE_BACK)))
	kit.use(Stuff.PAINT, CREAM.darkened(0.02), 0.13)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.385)))
	kit.prism(Kit.oct(1.24, 0.60, 0.030), 0.0, 0.006, 1, 0.0035, 0.5)
	for q: Vector2 in [Vector2(-0.585, -0.265), Vector2(0.0, -0.265), Vector2(0.585, -0.265), Vector2(-0.585, 0.265), Vector2(0.0, 0.265), Vector2(0.585, 0.265)]:
		kit.sunk_screw(Vector3(q.x, 0.006, q.y), Vector3.UP, 0.015)
	kit.pop()
	kit.push(Transform3D(Basis.IDENTITY, Vector3(-0.300, 0.0, -0.400)))
	kit.use(Stuff.PAINT, Color("6e6d69"), 0.30, 0.44)
	kit.frame(Kit.oct(0.390, 0.270, 0.018), Kit.oct(0.340, 0.220, 0.008), 0.004, 0.020, 1, 0.003, 0.6)
	kit.use(Stuff.PAINT, Color("191715"), 0.0, 0.3)
	kit.plane(PackedVector3Array([Vector3(-0.172, 0.007, -0.112), Vector3(0.172, 0.007, -0.112), Vector3(0.172, 0.007, 0.112), Vector3(-0.172, 0.007, 0.112)]), Vector3.UP)
	kit.fine(0.012)
	kit.use(Stuff.PAINT, Color("4a4946"), 0.25, 0.42)
	for k in 7:
		var z := -0.093 + k * 0.031
		kit.solid([PackedVector3Array([Vector3(-0.171, 0.009, z - 0.010), Vector3(0.171, 0.009, z - 0.010), Vector3(0.171, 0.019, z + 0.008), Vector3(-0.171, 0.019, z + 0.008)]),
			PackedVector3Array([Vector3(-0.171, 0.019, z + 0.008), Vector3(0.171, 0.019, z + 0.008), Vector3(0.171, 0.009, z + 0.012), Vector3(-0.171, 0.009, z + 0.012)])], 0.0015, 0.4, PackedVector3Array([Vector3.UP, Vector3.BACK]))
	kit.far_off()
	kit.slats(PackedVector3Array([Vector3(-0.171, 0.014, -0.110), Vector3(0.171, 0.014, -0.110), Vector3(0.171, 0.014, 0.110), Vector3(-0.171, 0.014, 0.110)]), Vector3.UP, Vector3.BACK, 0.031, 0.62, -0.103, Color("4a4946"), 0.42)
	kit.end_fine()
	kit.pop()
	kit.pop()
	kit.stain(Vector3(0.300, 0.46, CASE_BACK), 0.24, 0.30)


static func _table(kit: Kit) -> void:
	var full := _plan(TABLE.x, TABLE.y, TABLE_BACK, TABLE_CUT)
	var low := _plan(TABLE.x - 0.007, TABLE.y - 0.007, TABLE_BACK + 0.007, TABLE_CUT - 0.003)
	var top := _plan(TABLE.x - BEVEL, TABLE.y - BEVEL, TABLE_BACK + BEVEL, TABLE_CUT - 0.005)
	kit.use(Stuff.PAINT, ORANGE, 0.60, 0.55)
	kit.tiers([low, full, full, top], [TABLE_LOW, TABLE_LOW + 0.007, TABLE_BEVEL, TABLE_TOP], 3, 0.007, 0.0)
	_chip_round(kit, full, TABLE_BEVEL, 0.7, 0.62)
	_chip_round(kit, top, TABLE_TOP, 2.0, 0.42)
	_chip_round(kit, full, TABLE_LOW + 0.007, -0.6, 0.66)
	for k in full.size():
		var a := _at(full[k], TABLE_BEVEL)
		var out := a.normalized()
		var front := 1.2 if a.z > 0.0 else 0.85
		kit.rub(a, a - Vector3.UP * (TABLE_BEVEL - TABLE_LOW), out, 0.019, front)
		if k % 2 == 0:
			var b := _at(full[(k + 1) % full.size()], TABLE_BEVEL)
			var other := _at(full[(k + full.size() - 1) % full.size()], TABLE_BEVEL)
			var near := b if a.distance_to(b) < a.distance_to(other) else other
			kit.rub(a, near, out + Vector3.UP, 0.024, front * 1.05)
			kit.rub(a - Vector3.UP * 0.055, near - Vector3.UP * 0.055, out, 0.014, front * 0.9)
	kit.use(Stuff.PAINT, MAT, 0.10, 0.50)
	kit.clean(0.5)
	var plan := PackedVector2Array([Vector2(-MAT_HALF, MAT_BACK), Vector2(MAT_HALF, MAT_BACK), Vector2(MAT_HALF, MAT_FRONT - MAT_CUT), Vector2(MAT_HALF - MAT_CUT, MAT_FRONT), Vector2(-MAT_HALF + MAT_CUT, MAT_FRONT), Vector2(-MAT_HALF, MAT_FRONT - MAT_CUT)])
	var first := kit.corners()
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in plan.size():
		if k > 0:
			var k2 := (k + 1) % plan.size()
			faces.append(PackedVector3Array([_at(plan[k], TABLE_TOP - 0.001), _at(plan[k2], TABLE_TOP - 0.001), _at(plan[k2], MAT_TOP), _at(plan[k], MAT_TOP)]))
			outs.append(_at(Vector2(plan[k2].y - plan[k].y, plan[k].x - plan[k2].x), 0.0))
	var rows := PackedFloat32Array([MAT_BACK, -0.24, -0.17, -0.06, 0.12, MAT_FRONT - MAT_CUT])
	for j in rows.size() - 1:
		faces.append(PackedVector3Array([Vector3(-MAT_HALF, MAT_TOP, rows[j]), Vector3(MAT_HALF, MAT_TOP, rows[j]), Vector3(MAT_HALF, MAT_TOP, rows[j + 1]), Vector3(-MAT_HALF, MAT_TOP, rows[j + 1])]))
		outs.append(Vector3.UP)
	faces.append(PackedVector3Array([_at(plan[2], MAT_TOP), _at(plan[3], MAT_TOP), _at(plan[4], MAT_TOP), _at(plan[5], MAT_TOP)]))
	outs.append(Vector3.UP)
	kit.solid(faces, 0.0030, 0.5, outs)
	_glow(kit, first, LOW_LAMP, 3.0, 0.5)
	for k in range(1, plan.size()):
		kit.stain_along(_at(plan[k], TABLE_TOP), _at(plan[(k + 1) % plan.size()], TABLE_TOP), 0.016, 0.45)
	# the strip of the table behind the mat, right under the lamp
	kit.use(Stuff.PAINT, ORANGE, 0.10, 0.55)
	first = kit.corners()
	for z: Vector2 in [Vector2(POST_BACK, LOW_LAMP.y), Vector2(LOW_LAMP.y, MAT_BACK)]:
		for x: Vector2 in [Vector2(-POST.x, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, POST.x)]:
			kit.plane(PackedVector3Array([Vector3(x.x, TABLE_TOP + 0.0008, z.x), Vector3(x.y, TABLE_TOP + 0.0008, z.x), Vector3(x.y, TABLE_TOP + 0.0008, z.y), Vector3(x.x, TABLE_TOP + 0.0008, z.y)]), Vector3.UP)
	_glow(kit, first, LOW_LAMP)


# --- what stands on it ---

# The light of `lamp` on what was added since there were `first` corners.
static func _glow(kit: Kit, first: int, lamp: Vector3, power := 1.7, sheen := 0.0) -> void:
	kit.shine(first, Vector3(-POST.x + CAP, lamp.x, lamp.y), Vector3(POST.x - CAP, lamp.x, lamp.y), WARM, power, sheen)


# The sheet behind the work, cut up so that the lamps' glow can shade across it.
static func _sheet(kit: Kit) -> void:
	const COLUMNS: Array[float] = [-POST.y, -0.56, 0.56, POST.y]
	const ROWS: Array[float] = [TABLE_TOP - 0.004, 0.866, LOW_LAMP.x, 0.904, 0.928, 0.962, 1.010, 1.080, 1.180, 1.280, 1.360, SHEET_TOP]
	var front := POST_BACK
	var back := front - SHEET_THICK
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for j in ROWS.size() - 1:
		for i in COLUMNS.size() - 1:
			faces.append(PackedVector3Array([Vector3(COLUMNS[i], ROWS[j], front), Vector3(COLUMNS[i + 1], ROWS[j], front), Vector3(COLUMNS[i + 1], ROWS[j + 1], front), Vector3(COLUMNS[i], ROWS[j + 1], front)]))
			outs.append(Vector3.BACK)
	faces.append(PackedVector3Array([Vector3(-POST.y, ROWS[0], back), Vector3(POST.y, ROWS[0], back), Vector3(POST.y, SHEET_TOP, back), Vector3(-POST.y, SHEET_TOP, back)]))
	outs.append(Vector3.FORWARD)
	for side: float in [-1.0, 1.0]:
		faces.append(PackedVector3Array([Vector3(POST.y * side, ROWS[0], back), Vector3(POST.y * side, ROWS[0], front), Vector3(POST.y * side, SHEET_TOP, front), Vector3(POST.y * side, SHEET_TOP, back)]))
		outs.append(Vector3.RIGHT * side)
	faces.append(PackedVector3Array([Vector3(-POST.y, SHEET_TOP, front), Vector3(POST.y, SHEET_TOP, front), Vector3(POST.y, SHEET_TOP, back), Vector3(-POST.y, SHEET_TOP, back)]))
	outs.append(Vector3.UP)
	kit.use(Stuff.PAINT, SHEET, 0.12)
	var first := kit.corners()
	kit.solid(faces, 0.004, 0.5, outs)
	_glow(kit, first, LOW_LAMP)
	_glow(kit, first, HIGH_LAMP)
	kit.stain_along(Vector3(-POST.y, TABLE_TOP, back), Vector3(POST.y, TABLE_TOP, back), 0.045, 0.60)
	for side: float in [-1.0, 1.0]:
		kit.stain_along(Vector3(POST.x * side, TABLE_TOP, front), Vector3(POST.x * side, SHEET_TOP, front), 0.016, 0.22)
	for k in 6:
		kit.stain(Vector3(kit.rand(-0.6, 0.6), kit.rand(0.95, 1.35), front), kit.rand(0.05, 0.13), 0.22)
	# what holds it to the posts, seen from behind
	for side: float in [-1.0, 1.0]:
		for y: float in [0.910, 1.140, 1.375]:
			kit.sunk_screw(Vector3(0.738 * side, y, back), Vector3.FORWARD, 0.014)


# A post of the frame: its foot leans forward over the table, its head stands above the beam.
static func _post(kit: Kit, side: float) -> void:
	var levels: Array[Vector2] = [Vector2(TABLE_TOP - 0.004, TOE_FRONT), Vector2(TOE, TOE_FRONT), Vector2(KNEE, POST_FRONT), Vector2(1.180, POST_FRONT), Vector2(1.310, POST_FRONT), Vector2(1.400, POST_FRONT), Vector2(1.460, POST_FRONT), Vector2(POST_BEVEL, POST_FRONT), Vector2(POST_TOP, POST_FRONT)]
	var plan := func(level: Vector2, inset: float) -> PackedVector2Array:
		var c := POST_CUT
		var a := Vector2(POST.x + inset, POST_BACK + inset)
		var b := Vector2(POST.y - inset, level.y - inset)
		var q := PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])
		for k in q.size():
			q[k].x *= side
		return q
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for j in levels.size() - 1:
		var low: PackedVector2Array = plan.call(levels[j], 0.0)
		var high: PackedVector2Array = plan.call(levels[j + 1], 0.0175 if j == levels.size() - 2 else 0.0)
		for k in 8:
			var k2 := (k + 1) % 8
			faces.append(PackedVector3Array([_at(low[k], levels[j].x), _at(low[k2], levels[j].x), _at(high[k2], levels[j + 1].x), _at(high[k], levels[j + 1].x)]))
			outs.append(Vector3((low[k].y - low[k2].y) * -side, 0.0, (low[k].x - low[k2].x) * side))
	var top: PackedVector2Array = plan.call(levels[-1], 0.0175)
	var cap := PackedVector3Array()
	for q in top:
		cap.append(_at(q, POST_TOP))
	faces.append(cap)
	outs.append(Vector3.UP)
	kit.use(Stuff.PAINT, CREAM, 0.14)
	var first := kit.corners()
	kit.solid(faces, 0.005, 0.0, outs)
	_glow(kit, first, LOW_LAMP)
	_glow(kit, first, HIGH_LAMP)
	for k: int in [2, 3, 4, 5, 6]:
		for j in levels.size() - 2:
			var a: PackedVector2Array = plan.call(levels[j], 0.0)
			var b: PackedVector2Array = plan.call(levels[j + 1], 0.0)
			kit.scuff(_at(a[k], levels[j].x), _at(b[k], levels[j + 1].x), _at(a[k] - Vector2(0.7375 * side, -0.25), 0.0).normalized(), 1.25, 0.0065)
	for k in 8:
		var a: PackedVector2Array = plan.call(levels[-2], 0.0)
		kit.scuff(_at(a[k], POST_BEVEL), _at(a[(k + 1) % 8], POST_BEVEL), _at((a[k] + a[(k + 1) % 8]) * 0.5 - Vector2(0.7375 * side, -0.25), 0.02).normalized() + Vector3.UP * 0.3, 1.20, 0.0065)
		var foot: PackedVector2Array = plan.call(levels[0], 0.0)
		kit.stain_along(_at(foot[k], TABLE_TOP), _at(foot[(k + 1) % 8], TABLE_TOP), 0.026, 0.62)
	kit.stain_along(Vector3(POST.x * side, KNEE, POST_FRONT), Vector3(POST.y * side, KNEE, POST_FRONT), 0.024, 0.55)
	kit.stain_along(Vector3(POST.x * side, BEAM_TOP, BEAM_FRONT - 0.076), Vector3(POST.y * side, BEAM_TOP, BEAM_FRONT - 0.076), 0.030, 0.50)


static func _beam(kit: Kit) -> void:
	var middle := Vector2(BEAM_LOW + BEAM_TOP, BEAM_BACK + BEAM_FRONT) * 0.5
	var size := Vector2(BEAM_FRONT - BEAM_BACK, BEAM_TOP - BEAM_LOW)
	var full := Kit.oct(size.x, size.y, BEAM_CUT)
	var end := Kit.oct(size.x - BEAM_CUT * 2.0, size.y - BEAM_CUT * 2.0, BEAM_CUT * 0.25)
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(0.0, middle.x, middle.y)))
	kit.use(Stuff.PAINT, ORANGE, 0.60, 0.55)
	kit.tiers([end, full, full, end], [-BEAM, -BEAM + BEAM_CUT, BEAM - BEAM_CUT, BEAM], 3, 0.007, 0.0)
	for k in full.size():
		var a := full[k]
		var b := full[(k + 1) % full.size()]
		var out := _at(a, 0.0).normalized()
		kit.scuff(_at(a, -BEAM + BEAM_CUT), _at(a, BEAM - BEAM_CUT), out, 0.60)
		for y: float in [-1.0, 1.0]:
			var edge := Vector3.UP * (BEAM - BEAM_CUT) * y
			kit.scuff(_at(a, 0.0) + edge, _at(b, 0.0) + edge, _at((a + b) * 0.5, 0.0).normalized() + Vector3.UP * y * 0.7, 0.70, 0.012)
			if a.x > 0.05:
				kit.rub(_at(a, 0.0) + edge, _at(b, 0.0) + edge, _at((a + b) * 0.5, 0.0).normalized() + Vector3.UP * y * 0.7, 0.030, 0.95)
			kit.rub(_at(a, 0.0) + edge, _at(a, 0.0) + edge * 0.94, out, 0.017, 0.85)
	kit.pop()
	for x: float in [-0.758, 0.758]:
		_socket_screw(kit, Vector3(x, 1.597, BEAM_FRONT), Vector3.BACK)
	# the lower lamp's light doesn't reach it, the upper one's lies under it
	kit.stain_along(Vector3(-0.8, BEAM_LOW + 0.03, BEAM_FRONT), Vector3(0.8, BEAM_LOW + 0.03, BEAM_FRONT), 0.024, 0.35)


# A large screw sunk in the beam: the dark ring round it, its pale head and the socket.
static func _socket_screw(kit: Kit, at: Vector3, axis: Vector3) -> void:
	kit.small()
	kit.use(Stuff.PAINT, Color("211e1b"), 0.0, 0.3)
	kit.clean(0.3)
	kit.drum(at - axis * 0.004, axis, 0.0245, 0.0046, 0.0, 0.0, 20, 1)
	kit.use(Stuff.BRUSHED, NICKEL, 0.15, 0.45)
	kit.clean(0.3)
	kit.drum(at, axis, 0.0205, 0.0040, 0.0022, 0.4, 20, 1)
	kit.use(Stuff.PAINT, Color("1b1917"), 0.0, 0.3)
	kit.clean(0.3)
	kit.drum(at + axis * 0.0040, axis, 0.0090, 0.0003, 0.0, 0.0, 6, 1)
	kit.end_small()
	kit.stain(at, 0.050, 0.45)


# --- the print head ---

static func _level(level: Vector3) -> PackedVector2Array:
	var plan := Kit.oct(level.x * 2.0, level.x * 2.0, maxf(level.y, 0.0012))
	for k in plan.size():
		plan[k] += HEAD_AT
	return plan


static func _head(kit: Kit) -> void:
	kit.use(Stuff.PAINT, HEAD_DARK, 0.2, 0.5)
	kit.block(Vector3(HEAD_AT.x, 1.580, (BEAM_FRONT + HEAD_AT.y - SHOULDER.x) * 0.5), Vector3(0.170, 0.110, 0.040), 0.004, 0.4)
	kit.use(Stuff.RUBBER, HEAD, 0.05, 0.60)
	kit.clean(0.6)
	kit.polish = Color("a89f9a", 0.42)
	var first := kit.corners()
	_stack(kit, [CROWN, SHOULDER, WAIST, NECK], 1, 0.0032)
	kit.use(Stuff.RUBBER, HEAD.darkened(0.12), 0.05, 0.58)
	kit.clean(0.6)
	kit.polish.a = 0.26
	_stack(kit, [NECK, CHIN, TIP], 2, 0.0028)
	kit.polish.a = 0.0
	_glow(kit, first, HIGH_LAMP)
	kit.push(Transform3D(Basis.IDENTITY, _at(HEAD_AT, 0.0)))
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO))
		_clamp(kit)
		kit.pop()
	kit.use(Stuff.BRUSHED, Color("8c8985"), 0.25, 0.48)
	kit.clean(0.5)
	kit.spin(PackedVector2Array([Vector2(0.058, 1.246), Vector2(0.066, 1.247), Vector2(0.0685, 1.251), Vector2(0.0685, 1.278), Vector2(0.066, 1.283)]), 0.002, 0.6, 24)
	kit.use(Stuff.RUBBER, Color("2b2725"), 0.05, 0.72)
	kit.clean(0.5)
	kit.spin(PackedVector2Array([Vector2(0.0, 1.176), Vector2(0.010, 1.176), Vector2(0.012, 1.166), Vector2(0.031, 1.166), Vector2(0.036, 1.171), Vector2(0.0625, 1.242), Vector2(0.0625, 1.248)]), 0.002, 0.5, 24)
	kit.pop()


# The head's faces from level to level; `caps` 1 closes the first (the crown), 2 the last.
static func _stack(kit: Kit, levels: Array[Vector3], caps: int, lip: float) -> void:
	var plans: Array[PackedVector2Array] = []
	var heights := PackedFloat32Array()
	for level in levels:
		plans.append(_level(level))
		heights.append(level.z)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for t in levels.size() - 1:
		for k in 8:
			var k2 := (k + 1) % 8
			var a := _at(plans[t][k], heights[t])
			var b := _at(plans[t][k2], heights[t])
			var c := _at(plans[t + 1][k2], heights[t + 1])
			var d := _at(plans[t + 1][k], heights[t + 1])
			faces.append(PackedVector3Array([a, b, c, d]))
			outs.append((a + b + c + d) * 0.25 - _at(HEAD_AT, (heights[t] + heights[t + 1]) * 0.5) + Vector3.UP * (0.02 if levels[t].x < levels[t + 1].x else (-0.02 if levels[t].x > levels[t + 1].x else 0.0)))
	for end: Array in [[1, 0, Vector3.UP], [2, levels.size() - 1, Vector3.DOWN]]:
		if caps & int(end[0]):
			var cap := PackedVector3Array()
			for q in plans[end[1]]:
				cap.append(_at(q, heights[end[1]]))
			faces.append(cap)
			outs.append(end[2])
	kit.solid(faces, lip, 0.0, outs)


# A clamp on the neck's side at +z: a nickel block with slanting ends and a screw in each of its three faces.
static func _clamp(kit: Kit) -> void:
	const HALF := 0.0315
	const PROUD := 0.037
	const ENDS := Vector2(1.3155, 1.4485)
	const FLAT := Vector2(1.3475, 1.4135)
	var z := NECK.x
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO))
	kit.use(Stuff.BRUSHED, NICKEL, 0.20, 0.50)
	kit.clean(0.4)
	kit.prism(PackedVector2Array([Vector2(z - 0.001, ENDS.x), Vector2(z + PROUD, FLAT.x), Vector2(z + PROUD, FLAT.y), Vector2(z - 0.001, ENDS.y)]), -HALF, HALF, 3, 0.0024, 0.6)
	kit.pop()
	var slope := Vector3(0.0, PROUD, ENDS.y - FLAT.y).normalized()
	for spot: Array in [[Vector3(0.0, (ENDS.y + FLAT.y) * 0.5, z + PROUD * 0.5), slope], [Vector3(0.0, (FLAT.x + FLAT.y) * 0.5, z + PROUD), Vector3.BACK], [Vector3(0.0, (ENDS.x + FLAT.x) * 0.5, z + PROUD * 0.5), Vector3(0.0, -slope.y, slope.z)]]:
		var at: Vector3 = spot[0]
		var axis: Vector3 = spot[1]
		kit.small()
		kit.use(Stuff.PAINT, Color("121110"), 0.0, 0.35)
		kit.clean(0.3)
		kit.drum(at - axis * 0.002, axis, 0.0145, 0.0024, 0.0, 0.0, 16, 1)
		kit.use(Stuff.PAINT, Color("3f3b38"), 0.0, 0.62)
		kit.clean(0.3)
		kit.drum(at, axis, 0.0112, 0.0022, 0.0012, 0.4, 16, 1)
		kit.use(Stuff.PAINT, Color("0b0a0a"), 0.0, 0.3)
		kit.drum(at + axis * 0.0022, axis, 0.0062, 0.0002, 0.0, 0.0, 6, 1)
		kit.end_small()
	kit.stain_along(Vector3(-HALF, ENDS.x, z), Vector3(-HALF, ENDS.y, z), 0.012, 0.5)
	kit.stain_along(Vector3(HALF, ENDS.x, z), Vector3(HALF, ENDS.y, z), 0.012, 0.5)


# --- the lamps ---

static func _tube(kit: Kit, lamp: Vector3) -> void:
	var y := lamp.x
	var z := lamp.y
	var r := lamp.z
	kit.use(Stuff.PAINT, LAMP, 0.0, 0.6)
	kit.light(1.9, 0.0)
	kit.drum(Vector3(-POST.x + CAP - 0.002, y, z), Vector3.RIGHT, r, (POST.x - CAP + 0.002) * 2.0, 0.0, 0.0, 14, 0)
	for side: float in [-1.0, 1.0]:
		kit.use(Stuff.PAINT, CAP_TONE, 0.1, 0.55)
		kit.clean(0.5)
		kit.drum(Vector3((POST.x + 0.002) * side, y, z), Vector3.LEFT * side, r + 0.0012, CAP + 0.002, 0.0025, 0.5, 16, 1)
