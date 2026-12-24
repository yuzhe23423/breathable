extends RefCounted
## The cradle a new unit wakes in: an orange tub on a black plinth, low at its sides and foot where one climbs out, a steel deck with a
## dark mat and a drain along each side, and at its head an arch that carries the lights. Measured off the approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024
## The picture's units in metres.
const SCALE := 0.875

const ORANGE := Color("b94c0b")
const CREAM := Color("e0d1bc")
const STEEL := Color("5d5b59")
const LINE := Color("3a332b")
const CYAN := Color("02d8e4")
## The line hands and boots have worn along every edge of the orange paint.
const WORN := Color(0.40, 0.27, 0.19, 0.50)

## The plinth: half its width and length, what its corners take off, its height.
const PLINTH := Vector2(1.0, 1.400)
const PLINTH_CUT := Vector2(0.152, 0.152)
const PLINTH_TOP := 0.130
## The steel band the tub stands on; it ends with the tub, before the arch.
const BAND := Vector2(0.945, 1.357)
const BAND_CUT := Vector2(0.176, 0.169)
const BAND_TOP := 0.222
## The tub: half its width and where its foot end is, what its front corners take off, and the same inside.
const TUB := Vector2(0.931, 1.343)
const TUB_CUT := Vector2(0.177, 0.170)
const TUB_IN := Vector2(0.839, 1.251)
const TUB_IN_CUT := Vector2(0.240, 0.238)
const TUB_END := -1.095
## Above `CREASE` its walls lean in, by so much of their height there: at the front, and at the back.
const CREASE := 0.552
const LEAN := 0.244
const LEAN_BACK := 0.160
## Its rim: high at the corners, lower in the middle of the foot end, lowest at the sides, highest beside the head.
const RIM := 0.634
const RIM_FOOT := 0.588
const RIM_SIDE := 0.533
const RIM_HEAD := 0.677
## Along the foot end: half of the low part, and where the slopes from it reach the high ones.
const FOOT_X := Vector2(0.397, 0.468)
## Along the sides, from front to back: where the slope down begins and ends, where the slope up does, where the rim is cut off, and the
## height it is cut down to at `TUB_END`.
const DOWN_Z := Vector2(0.485, 0.384)
const UP_Z := Vector2(-0.275, -0.385)
const CUT_Z := -1.020
const CUT_Y := 0.586
## The deck, and what lies on it: all of that sits a little to the left, as in the picture.
const DECK := 0.272
const OFF := -0.058
const DRAIN_LEFT := Vector2(-0.778, -0.593)
const DRAIN_RIGHT := Vector2(0.469, 0.654)
const DRAIN_Z := Vector2(-1.102, 1.070)
const GRATE := 0.208
const MAT := Vector2(0.465, 0.932)
const MAT_BACK := -1.120
const MAT_TOP := 0.282
const PLATE_TOP := 0.2915
## The arch: its front, the panel in it, its back, how deep the slope round its front is.
const FRONT := -1.145
const PANEL := -1.223
const BACK := -1.342
const SLOPE := 0.033
## Half its width up to where its corner is cut (x, y), and where that cut meets its top: of its front face, of its body, of its opening.
const FACE := Vector2(0.800, 1.459)
const FACE_TOP := Vector2(0.6287, 1.626)
const BODY := Vector2(0.850, 1.486)
const BODY_TOP := Vector2(0.653, 1.678)
const OPEN := Vector2(0.646, 1.399)
const OPEN_TOP := Vector2(0.566, 1.484)
## The console that hangs into the opening: half its width above and below, and its lower edge.
const CONSOLE := Vector3(0.243, 0.159, 1.331)
const LAMP := Vector3(0.0, 1.417, FRONT)
## The lights: half their length, then from where to where.
const FACE_LIGHT := Vector3(0.400, 1.565, 1.598)
const TOP_LIGHT := Vector3(0.418, -1.309, -1.219)
const HEAD_LIGHT := Vector3(0.141, -1.117, -1.081)
const FOOT_LIGHT := Vector3(0.141, 0.878, 0.908)


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.push(Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO))
	_plinth(kit)
	_tub(kit)
	_side_panels(kit)
	_deck(kit)
	_mat(kit)
	_arch(kit)
	_panel(kit)
	_behind(kit)
	kit.pop()


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _oct(half: Vector2, cut: Vector2) -> PackedVector2Array:
	var c := half - cut
	return PackedVector2Array([Vector2(-c.x, half.y), Vector2(c.x, half.y), Vector2(half.x, c.y), Vector2(half.x, -c.y), Vector2(c.x, -half.y), Vector2(-c.x, -half.y), Vector2(-half.x, -c.y), Vector2(-half.x, c.y)])


# Adds the flat face `outline` in convex pieces; `place` says where its points are.
static func _sheet(outline: PackedVector2Array, place: Callable, out: Vector3, faces: Array[PackedVector3Array], outs: PackedVector3Array) -> void:
	var plan := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(plan):
		plan.reverse()
	for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(plan):
		var face := PackedVector3Array()
		for q in piece:
			face.append(place.call(q))
		faces.append(face)
		outs.append(out)


static func _face(points: Array[Vector3], out: Vector3, faces: Array[PackedVector3Array], outs: PackedVector3Array) -> void:
	faces.append(PackedVector3Array(points))
	outs.append(out)


# Chips the edge `a`-`b` as `scuff` does, and knocks bigger pieces out of it here and there.
static func _chip(kit: Kit, a: Vector3, b: Vector3, out: Vector3, power: float, reach: float) -> void:
	kit.scuff(a, b, out, power, reach)
	for n in ceili(a.distance_to(b) * 3.2):
		var at := a.lerp(b, kit.rand(0.0, 1.0))
		kit.rub(at, at.lerp(b, kit.rand(0.0, 0.06)), out, kit.rand(0.011, 0.021), kit.rand(1.0, 1.55))


# The outline `points` with its corners rounded by `r` metres, in `steps` steps each.
static func _rounded(points: PackedVector2Array, r: float, steps := 2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for k in n:
		var p := points[k]
		var before := points[(k + n - 1) % n]
		var after := points[(k + 1) % n]
		var reach := minf(r, minf(p.distance_to(before), p.distance_to(after)) * 0.45)
		var a := p + (before - p).normalized() * reach
		var b := p + (after - p).normalized() * reach
		for s in steps + 1:
			var t := float(s) / steps
			out.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	return out


# A strip of light from `a` to `b` lying on a flat face seen from `out`, `wide` across: palest in the middle.
static func _light(kit: Kit, a: Vector3, b: Vector3, out: Vector3, wide: float) -> void:
	const PARTS := 8
	kit.use(Stuff.PAINT, CYAN, 0.0, 0.3)
	kit.light(0.60, 0.0)
	var aside := (b - a).normalized().cross(out) * wide * 0.5
	var first := kit.corners()
	kit.small()
	for k in PARTS:
		var from := a.lerp(b, float(k) / PARTS)
		var to := a.lerp(b, (k + 1.0) / PARTS)
		kit.plane(PackedVector3Array([from - aside, to - aside, to + aside, from + aside]), out, false)
	kit.end_small()
	kit.spray(first, a.lerp(b, 0.42), a.distance_to(b) * SCALE * 0.40, Color("52ecf4"), 0.35)


# --- what it stands on ---

static func _plinth(kit: Kit) -> void:
	var plan := _oct(PLINTH, PLINTH_CUT)
	kit.use(Stuff.PAINT, Color("2a2c33"), 0.20, 0.46)
	kit.clean(0.26)
	kit.polish = Color("7b7976", 0.26)
	kit.tiers([plan, plan, Kit.inset(plan, 0.012), Kit.inset(plan, 0.200)], [0.0, PLINTH_TOP - 0.010, PLINTH_TOP, PLINTH_TOP], 0, 0.0045, 0.0)
	kit.polish.a = 0.0
	for k in 8:
		var a := plan[k]
		var b := plan[(k + 1) % 8]
		var out := Vector3(-(b - a).y, 0.0, (b - a).x).normalized()
		kit.scuff(_at(a, PLINTH_TOP - 0.006), _at(b, PLINTH_TOP - 0.006), out + Vector3.UP, 0.42, 0.007)
		kit.rub(_at(a, PLINTH_TOP - 0.006), _at(a.lerp(b, 0.03), PLINTH_TOP - 0.006), out + Vector3.UP, 0.014, 0.95)
		kit.rub(_at(b, PLINTH_TOP - 0.006), _at(b.lerp(a, 0.03), PLINTH_TOP - 0.006), out + Vector3.UP, 0.014, 0.95)
		for n in maxi(1, roundi(a.distance_to(b) * 2.0)):
			kit.stain(_at(a.lerp(b, kit.rand(0.0, 1.0)), kit.rand(0.0, 0.09)), kit.rand(0.05, 0.12), kit.rand(0.40, 0.62))
	# rust washed off what stands on it
	var foot := _oct(BAND, BAND_CUT)
	for k: int in [7, 0, 1, 2, 6]:
		kit.stain_along(_at(foot[k], PLINTH_TOP), _at(foot[(k + 1) % 8], PLINTH_TOP), 0.045, 0.56)
	for side: float in [-1.0, 1.0]:
		kit.stain_along(Vector3(BODY.x * side, PLINTH_TOP, FRONT), Vector3(BODY.x * side, PLINTH_TOP, BACK), 0.070, 0.62)
	# the band
	kit.use(Stuff.PAINT, Color("63645f"), 0.16, 0.50)
	kit.clean(0.45)
	kit.polish = Color("b3afa8", 0.42)
	var c := BAND - BAND_CUT
	var end := TUB_END - 0.012
	var band := PackedVector2Array([Vector2(-c.x, BAND.y), Vector2(c.x, BAND.y), Vector2(BAND.x, c.y), Vector2(BAND.x, end), Vector2(-BAND.x, end), Vector2(-BAND.x, c.y)])
	kit.tiers([band, band, Kit.inset(band, 0.030)], [PLINTH_TOP - 0.004, BAND_TOP, BAND_TOP], 0, 0.0050, 0.0)
	kit.polish.a = 0.0
	for k in 6:
		var a := band[k]
		var b := band[(k + 1) % 6]
		kit.stain_along(_at(a, PLINTH_TOP), _at(b, PLINTH_TOP), 0.020, 0.46)
		kit.stain_along(_at(a, BAND_TOP), _at(b, BAND_TOP), 0.012, 0.42)


# --- the tub ---

# How far in the outside of the tub's rim lies at height `y`.
static func _lean(y: float, share := LEAN) -> float:
	return maxf(0.0, y - CREASE) * share


static func _tub(kit: Kit) -> void:
	kit.use(Stuff.SPECKLED, ORANGE, 0.62, 0.44)
	kit.clean(0.18)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var low := BAND_TOP - 0.004
	var foot_x := TUB.x - TUB_CUT.x
	var side_z := TUB.y - TUB_CUT.y
	var in_x := TUB_IN.x - TUB_IN_CUT.x
	var in_z := TUB_IN.y - TUB_IN_CUT.y
	# the corner's own slope runs further in, as its edges stay parallel
	var rim_x := TUB.x - _lean(RIM) - 0.222
	var rim_z := TUB.y - _lean(RIM) - 0.2132
	# the foot end
	_sheet(PackedVector2Array([Vector2(-foot_x, low), Vector2(foot_x, low), Vector2(foot_x, CREASE), Vector2(-foot_x, CREASE)]),
		func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, TUB.y), Vector3.BACK, faces, outs)
	_sheet(PackedVector2Array([Vector2(-foot_x, CREASE), Vector2(foot_x, CREASE), Vector2(rim_x, RIM), Vector2(FOOT_X.y, RIM), Vector2(FOOT_X.x, RIM_FOOT), Vector2(-FOOT_X.x, RIM_FOOT), Vector2(-FOOT_X.y, RIM), Vector2(-rim_x, RIM)]),
		func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, TUB.y - _lean(p.y)), Vector3(0.0, LEAN, 1.0), faces, outs)
	_sheet(PackedVector2Array([Vector2(-in_x, low), Vector2(in_x, low), Vector2(in_x, RIM), Vector2(FOOT_X.y, RIM), Vector2(FOOT_X.x, RIM_FOOT), Vector2(-FOOT_X.x, RIM_FOOT), Vector2(-FOOT_X.y, RIM), Vector2(-in_x, RIM)]),
		func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, TUB_IN.y), Vector3.FORWARD, faces, outs)
	_face([Vector3(-FOOT_X.x, RIM_FOOT, TUB.y - _lean(RIM_FOOT)), Vector3(FOOT_X.x, RIM_FOOT, TUB.y - _lean(RIM_FOOT)), Vector3(FOOT_X.x, RIM_FOOT, TUB_IN.y), Vector3(-FOOT_X.x, RIM_FOOT, TUB_IN.y)], Vector3.UP, faces, outs)
	for s: float in [-1.0, 1.0]:
		_face([Vector3(FOOT_X.x * s, RIM_FOOT, TUB.y - _lean(RIM_FOOT)), Vector3(FOOT_X.y * s, RIM, TUB.y - _lean(RIM)), Vector3(FOOT_X.y * s, RIM, TUB_IN.y), Vector3(FOOT_X.x * s, RIM_FOOT, TUB_IN.y)], Vector3(-s, 1.0, 0.0), faces, outs)
		_face([Vector3(FOOT_X.y * s, RIM, TUB.y - _lean(RIM)), Vector3(rim_x * s, RIM, TUB.y - _lean(RIM)), Vector3(in_x * s, RIM, TUB_IN.y), Vector3(FOOT_X.y * s, RIM, TUB_IN.y)], Vector3.UP, faces, outs)
		# the corner
		_face([Vector3(foot_x * s, low, TUB.y), Vector3(TUB.x * s, low, side_z), Vector3(TUB.x * s, CREASE, side_z), Vector3(foot_x * s, CREASE, TUB.y)], Vector3(s, 0.0, 1.0), faces, outs)
		_face([Vector3(foot_x * s, CREASE, TUB.y), Vector3(TUB.x * s, CREASE, side_z), Vector3((TUB.x - _lean(RIM)) * s, RIM, rim_z), Vector3(rim_x * s, RIM, TUB.y - _lean(RIM))], Vector3(s, 1.0, 1.0), faces, outs)
		_face([Vector3(rim_x * s, RIM, TUB.y - _lean(RIM)), Vector3((TUB.x - _lean(RIM)) * s, RIM, rim_z), Vector3(TUB_IN.x * s, RIM, in_z), Vector3(in_x * s, RIM, TUB_IN.y)], Vector3.UP, faces, outs)
		_face([Vector3(in_x * s, low, TUB_IN.y), Vector3(TUB_IN.x * s, low, in_z), Vector3(TUB_IN.x * s, RIM, in_z), Vector3(in_x * s, RIM, TUB_IN.y)], Vector3(-s, 0.0, -1.0), faces, outs)
		# the side: where its rim dips below the crease the wall is upright to the top
		var x := TUB.x
		var x_front := x - _lean(RIM)
		var x_head := x - _lean(RIM_HEAD, LEAN_BACK)
		var x_cut := x - _lean(CUT_Y, LEAN_BACK)
		var i := TUB_IN.x
		var leaves := lerpf(DOWN_Z.y, DOWN_Z.x, (CREASE - RIM_SIDE) / (RIM - RIM_SIDE))
		var meets := lerpf(UP_Z.x, UP_Z.y, (CREASE - RIM_SIDE) / (RIM_HEAD - RIM_SIDE))
		_sheet(PackedVector2Array([Vector2(side_z, low), Vector2(side_z, CREASE), Vector2(leaves, CREASE), Vector2(DOWN_Z.y, RIM_SIDE), Vector2(UP_Z.x, RIM_SIDE), Vector2(meets, CREASE), Vector2(TUB_END, CREASE), Vector2(TUB_END, low)]),
			func(p: Vector2) -> Vector3: return Vector3(x * s, p.y, p.x), Vector3.RIGHT * s, faces, outs)
		_sheet(PackedVector2Array([Vector2(in_z, low), Vector2(in_z, RIM), Vector2(DOWN_Z.x, RIM), Vector2(DOWN_Z.y, RIM_SIDE), Vector2(UP_Z.x, RIM_SIDE), Vector2(UP_Z.y, RIM_HEAD), Vector2(CUT_Z, RIM_HEAD), Vector2(TUB_END, CUT_Y), Vector2(TUB_END, low)]),
			func(p: Vector2) -> Vector3: return Vector3(i * s, p.y, p.x), Vector3.LEFT * s, faces, outs)
		_face([Vector3(x * s, CREASE, side_z), Vector3(x_front * s, RIM, rim_z), Vector3(x_front * s, RIM, DOWN_Z.x), Vector3(x * s, CREASE, leaves)], Vector3(s, LEAN, 0.0), faces, outs)
		_face([Vector3(x * s, CREASE, meets), Vector3(x_head * s, RIM_HEAD, UP_Z.y), Vector3(x_head * s, RIM_HEAD, CUT_Z), Vector3(x_cut * s, CUT_Y, TUB_END), Vector3(x * s, CREASE, TUB_END)], Vector3(s, LEAN_BACK, 0.0), faces, outs)
		_face([Vector3(x_front * s, RIM, rim_z), Vector3(x_front * s, RIM, DOWN_Z.x), Vector3(i * s, RIM, DOWN_Z.x), Vector3(i * s, RIM, in_z)], Vector3.UP, faces, outs)
		_face([Vector3(x_front * s, RIM, DOWN_Z.x), Vector3(x * s, CREASE, leaves), Vector3(x * s, RIM_SIDE, DOWN_Z.y), Vector3(i * s, RIM_SIDE, DOWN_Z.y), Vector3(i * s, RIM, DOWN_Z.x)], Vector3(0.0, 1.0, -1.0), faces, outs)
		_face([Vector3(x * s, RIM_SIDE, DOWN_Z.y), Vector3(x * s, RIM_SIDE, UP_Z.x), Vector3(i * s, RIM_SIDE, UP_Z.x), Vector3(i * s, RIM_SIDE, DOWN_Z.y)], Vector3.UP, faces, outs)
		_face([Vector3(x * s, RIM_SIDE, UP_Z.x), Vector3(x * s, CREASE, meets), Vector3(x_head * s, RIM_HEAD, UP_Z.y), Vector3(i * s, RIM_HEAD, UP_Z.y), Vector3(i * s, RIM_SIDE, UP_Z.x)], Vector3(0.0, 1.0, 1.0), faces, outs)
		_face([Vector3(x_head * s, RIM_HEAD, UP_Z.y), Vector3(x_head * s, RIM_HEAD, CUT_Z), Vector3(i * s, RIM_HEAD, CUT_Z), Vector3(i * s, RIM_HEAD, UP_Z.y)], Vector3.UP, faces, outs)
		_face([Vector3(x_head * s, RIM_HEAD, CUT_Z), Vector3(x_cut * s, CUT_Y, TUB_END), Vector3(i * s, CUT_Y, TUB_END), Vector3(i * s, RIM_HEAD, CUT_Z)], Vector3(0.0, 1.0, -1.0), faces, outs)
		_face([Vector3(i * s, low, TUB_END), Vector3(x * s, low, TUB_END), Vector3(x * s, CREASE, TUB_END), Vector3(x_cut * s, CUT_Y, TUB_END), Vector3(i * s, CUT_Y, TUB_END)], Vector3.FORWARD, faces, outs)
	kit.polish = WORN
	kit.solid(faces, 0.0085, 0.0, outs)
	kit.polish.a = 0.0
	_wear_tub(kit, foot_x, side_z, rim_x, rim_z)


# Where feet and hands and trolleys have been at the tub: its rim, and most of all the corners of its rim.
static func _wear_tub(kit: Kit, foot_x: float, side_z: float, rim_x: float, rim_z: float) -> void:
	var z_rim := TUB.y - _lean(RIM)
	var z_foot := TUB.y - _lean(RIM_FOOT)
	for s: float in [-1.0, 1.0]:
		var x_front := (TUB.x - _lean(RIM)) * s
		var x_head := (TUB.x - _lean(RIM_HEAD, LEAN_BACK)) * s
		var x_cut := (TUB.x - _lean(CUT_Y, LEAN_BACK)) * s
		var x := TUB.x * s
		var front := Vector3(0.0, 0.8, 1.0)
		var side := Vector3(s, 0.8, 0.0)
		var both := Vector3(s, 1.0, 1.0)
		var i := TUB_IN.x * s
		# along the edges
		for e: Array in [
				[Vector3(FOOT_X.x * s, RIM_FOOT, z_foot), Vector3(FOOT_X.y * s, RIM, z_rim), front, 0.80, 0.0090], [Vector3(FOOT_X.y * s, RIM, z_rim), Vector3(rim_x * s, RIM, z_rim), front, 0.80, 0.0085],
				[Vector3(0.0, RIM_FOOT, z_foot), Vector3(FOOT_X.x * s, RIM_FOOT, z_foot), front, 0.78, 0.0075], [Vector3(rim_x * s, RIM, z_rim), Vector3(x_front, RIM, rim_z), both, 0.90, 0.0105],
				[Vector3(x_front, RIM, rim_z), Vector3(x_front, RIM, DOWN_Z.x), side, 0.78, 0.0080], [Vector3(x_front, RIM, DOWN_Z.x), Vector3(x, RIM_SIDE, DOWN_Z.y), side, 0.80, 0.0085],
				[Vector3(x, RIM_SIDE, DOWN_Z.y), Vector3(x, RIM_SIDE, UP_Z.x), side, 0.80, 0.0075], [Vector3(x, RIM_SIDE, UP_Z.x), Vector3(x_head, RIM_HEAD, UP_Z.y), side, 0.80, 0.0085],
				[Vector3(x_head, RIM_HEAD, UP_Z.y), Vector3(x_head, RIM_HEAD, CUT_Z), side, 0.80, 0.0080], [Vector3(x_head, RIM_HEAD, CUT_Z), Vector3(x_cut, CUT_Y, TUB_END), side, 0.80, 0.0085],
				[Vector3(foot_x * s, CREASE, TUB.y), Vector3(x, CREASE, side_z), Vector3(s, 0.3, 1.0), 0.74, 0.0070], [Vector3(foot_x * s, BAND_TOP, TUB.y), Vector3(foot_x * s, CREASE, TUB.y), Vector3(0.4 * s, 0.0, 1.0), 0.68, 0.0060],
				[Vector3(x, BAND_TOP, side_z), Vector3(x, CREASE, side_z), Vector3(s, 0.0, 0.4), 0.80, 0.0065], [Vector3(foot_x * s, CREASE, TUB.y), Vector3(rim_x * s, RIM, z_rim), Vector3(0.3 * s, 0.4, 1.0), 0.95, 0.0100],
				[Vector3(x, CREASE, side_z), Vector3(x_front, RIM, rim_z), Vector3(s, 0.4, 0.3), 0.90, 0.0090], [Vector3(x, BAND_TOP, TUB_END), Vector3(x, CREASE, TUB_END), Vector3(s, 0.0, -1.0), 0.78, 0.0070],
				[Vector3(i, RIM, in_edge()), Vector3(i, RIM, DOWN_Z.x), Vector3(-s, 1.0, 0.0), 0.66, 0.0060], [Vector3(i, RIM_SIDE, DOWN_Z.y), Vector3(i, RIM_SIDE, UP_Z.x), Vector3(-s, 1.0, 0.0), 0.70, 0.0062],
				[Vector3(i, RIM_HEAD, UP_Z.y), Vector3(i, RIM_HEAD, CUT_Z), Vector3(-s, 1.0, 0.0), 0.68, 0.0062], [Vector3(i, CUT_Y, TUB_END), Vector3(i, RIM_HEAD, CUT_Z), Vector3(-s, 1.0, -0.5), 0.72, 0.0065]]:
			_chip(kit, e[0], e[1], e[2], float(e[3]) * 1.28, float(e[4]) * 1.30)
		# bare at the corners
		for e: Array in [
				[Vector3(rim_x * s, RIM, z_rim), both, 0.032, 1.35], [Vector3(x_front, RIM, rim_z), both, 0.026, 1.20], [Vector3(foot_x * s, CREASE, TUB.y), Vector3(s, 0.6, 1.0), 0.024, 1.20], [Vector3(x, CREASE, side_z), Vector3(s, 0.6, 1.0), 0.022, 1.10],
				[Vector3(FOOT_X.y * s, RIM, z_rim), front, 0.030, 1.30], [Vector3(FOOT_X.x * s, RIM_FOOT, z_foot), front, 0.018, 1.00], [Vector3(x_front, RIM, DOWN_Z.x), side, 0.030, 1.25], [Vector3(x_head, RIM_HEAD, UP_Z.y), side, 0.028, 1.25],
				[Vector3(x_head, RIM_HEAD, CUT_Z), side, 0.026, 1.15], [Vector3(x, RIM_SIDE, UP_Z.x), side, 0.016, 0.95], [Vector3(i, RIM_HEAD, UP_Z.y), Vector3(-s, 1.0, 0.0), 0.020, 1.05], [Vector3(i, RIM_HEAD, CUT_Z), Vector3(-s, 1.0, 0.0), 0.022, 1.10]]:
			var at: Vector3 = e[0]
			kit.rub(at, at + Vector3(0.0, 0.0, 0.004), e[1], float(e[2]) * 1.45, float(e[3]) * 1.22)
			kit.stain(at, 0.075, 0.62)
		kit.rub(Vector3(rim_x * s, RIM, z_rim), Vector3(foot_x * s, CREASE, TUB.y).lerp(Vector3(rim_x * s, RIM, z_rim), 0.35), Vector3(0.5 * s, 0.5, 1.0), 0.030, 1.55)
		kit.rub(Vector3(FOOT_X.y * s, RIM, z_rim), Vector3(FOOT_X.x * s, RIM_FOOT, z_foot).lerp(Vector3(FOOT_X.y * s, RIM, z_rim), 0.3), front, 0.028, 1.45)
		# rust where water stands, and specks of it all over
		kit.stain_along(Vector3(x, BAND_TOP, side_z), Vector3(x, BAND_TOP, TUB_END), 0.045, 0.72)
		kit.stain_along(Vector3(foot_x * s, BAND_TOP, TUB.y), Vector3(x, BAND_TOP, side_z), 0.045, 0.72)
		kit.stain_along(Vector3(i, DECK, in_edge()), Vector3(i, DECK, TUB_END), 0.055, 0.70)
		for n in 10:
			var z := kit.rand(TUB_END, side_z)
			kit.stain(Vector3(x, kit.rand(BAND_TOP, RIM_SIDE), z), kit.rand(0.05, 0.13), kit.rand(0.35, 0.75))
			kit.stain(Vector3(i, kit.rand(DECK, RIM_SIDE), kit.rand(TUB_END, side_z)), kit.rand(0.05, 0.13), kit.rand(0.35, 0.75))
	kit.stain_along(Vector3(-foot_x, BAND_TOP, TUB.y), Vector3(foot_x, BAND_TOP, TUB.y), 0.045, 0.72)
	for n in 9:
		kit.stain(Vector3(kit.rand(-foot_x, foot_x), kit.rand(BAND_TOP, RIM_FOOT), TUB.y), kit.rand(0.05, 0.13), kit.rand(0.35, 0.75))


static func in_edge() -> float:
	return TUB_IN.y - TUB_IN_CUT.y


# The cream plates on the tub's outside: three along each side, their upper edges following the rim, and one at the foot.
static func _side_panels(kit: Kit) -> void:
	# each side's plates as (z, y), from the lower front corner on
	var plates: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(1.083, 0.261), Vector2(0.463, 0.261), Vector2(0.463, 0.534), Vector2(0.556, 0.617), Vector2(1.114, 0.617), Vector2(1.114, 0.290)]),
		PackedVector2Array([Vector2(0.404, 0.261), Vector2(-0.250, 0.261), Vector2(-0.250, 0.499), Vector2(-0.217, 0.528), Vector2(0.431, 0.528), Vector2(0.431, 0.288)]),
		PackedVector2Array([Vector2(-0.338, 0.261), Vector2(-0.957, 0.261), Vector2(-0.957, 0.630), Vector2(-0.920, 0.662), Vector2(-0.376, 0.662), Vector2(-0.310, 0.580), Vector2(-0.310, 0.290)])]
	for s: float in [-1.0, 1.0]:
		var place := Transform3D(Basis(Vector3.FORWARD * s, Vector3.RIGHT * s, Vector3.DOWN), Vector3(TUB.x * s, 0.0, 0.0))
		# as in the picture, none of them shows over the left wall from the right
		var drop := 0.026 if s < 0.0 else 0.0
		for k in 3:
			var plan := PackedVector2Array()
			for p in plates[k]:
				plan.append(Vector2(-p.x * s, -p.y + (drop if p.y > 0.4 else 0.0)))
			_side_panel(kit, place, plan)
		_handle(kit, place, PackedVector2Array([Vector2(0.026 * s, -0.526 + drop), Vector2(0.010 * s, -0.455 + drop), Vector2(-0.186 * s, -0.455 + drop), Vector2(-0.214 * s, -0.526 + drop)]))
	var foot := Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0.0, 0.0, TUB.y))
	_side_panel(kit, foot, PackedVector2Array([Vector2(-0.605, -0.250), Vector2(0.605, -0.250), Vector2(0.643, -0.290), Vector2(0.643, -0.498), Vector2(0.605, -0.531), Vector2(-0.605, -0.531), Vector2(-0.638, -0.498), Vector2(-0.638, -0.290)]))
	_handle(kit, foot, PackedVector2Array([Vector2(-0.124, -0.529), Vector2(-0.098, -0.453), Vector2(0.112, -0.453), Vector2(0.145, -0.529)]))


# One plate; `place` turns its ground plan `plan` (x along the wall, z down) onto the wall.
static func _side_panel(kit: Kit, place: Transform3D, plan: PackedVector2Array) -> void:
	const THICK := 0.020
	kit.push(place)
	kit.use(Stuff.SPECKLED, CREAM, 0.62, 0.44)
	kit.clean(0.40)
	kit.bevelled(_rounded(plan, 0.011), 0.003, THICK, 0.0030, 0.0030, 1, 0.0012, 0.0)
	kit.use(Stuff.PAINT, Color("5e2b0c"), 0.0, 0.35)
	kit.clean(0.4)
	kit.prism(_rounded(Kit.inset(plan, -0.0028), 0.012), -0.002, 0.0045, 1, 0.0008, 0.0)
	var n := plan.size()
	for k in n:
		var a := _at(plan[k], THICK - 0.003)
		var b := _at(plan[(k + 1) % n], THICK - 0.003)
		kit.scuff(a, b, Vector3.UP, 0.95, 0.0060)
		kit.stain(a, 0.055, 0.85)
		if a.distance_to(b) > 0.12:
			kit.stain_along(a, b, 0.018, 0.55)
			var at := a.lerp(b, kit.rand(0.06, 0.20))
			kit.rub(at, at.lerp(b, kit.rand(0.02, 0.06)), Vector3.UP, 0.012, 0.95)
	# paint knocked off near an upper corner
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for p in plan:
		low = low.min(p)
		high = high.max(p)
	for corner: float in [low.x, high.x]:
		var into := signf((low.x + high.x) * 0.5 - corner)
		var at := Vector3(corner + into * kit.rand(0.045, 0.105), THICK, low.y + kit.rand(0.040, 0.085))
		kit.rub(at, at + Vector3(into * kit.rand(0.012, 0.034), 0.0, kit.rand(-0.018, 0.006)), Vector3.UP, kit.rand(0.017, 0.026), 1.42)
		kit.stain(at + Vector3(0.0, 0.0, 0.02), 0.055, 0.85)
	for n_low in 3:
		kit.stain(Vector3(kit.rand(low.x, high.x), THICK, high.y - kit.rand(0.0, 0.03)), kit.rand(0.04, 0.08), kit.rand(0.45, 0.85))
	kit.pop()


# The line round the flap one lifts a plate by.
static func _handle(kit: Kit, place: Transform3D, path: PackedVector2Array) -> void:
	var line := PackedVector3Array()
	for p in path:
		line.append(place * _at(p, 0.0200))
	kit.joints([line], place.basis.y, LINE, 0.0042)
	kit.stain(line[1], 0.05, 0.62)


# --- the deck ---

static func _deck(kit: Kit) -> void:
	kit.use(Stuff.PAINT, STEEL, 0.14, 0.50)
	kit.clean(0.45)
	kit.polish = Color("b7b2aa", 0.35)
	var end := PANEL
	kit.terrace([-TUB_IN.x, DRAIN_LEFT.x, DRAIN_LEFT.y, DRAIN_RIGHT.x, DRAIN_RIGHT.y, TUB_IN.x], [end, DRAIN_Z.x, DRAIN_Z.y, TUB_IN.y], ["#####", "#.#.#", "#####"], GRATE - 0.028, DECK, 0.0035, 0.0)
	for s: float in [-1.0, 1.0]:
		kit.plane(PackedVector3Array([Vector3(TUB_IN.x * s, PLINTH_TOP, TUB_END), Vector3(TUB_IN.x * s, DECK, TUB_END), Vector3(TUB_IN.x * s, DECK, FRONT), Vector3(TUB_IN.x * s, PLINTH_TOP, FRONT)]), Vector3.RIGHT * s)
	kit.polish.a = 0.0
	for drain: Vector2 in [DRAIN_LEFT, DRAIN_RIGHT]:
		for x: float in [drain.x, drain.y]:
			kit.stain_along(Vector3(x, GRATE, DRAIN_Z.x), Vector3(x, GRATE, DRAIN_Z.y), 0.050, 0.85)
			kit.scuff(Vector3(x, DECK, DRAIN_Z.x), Vector3(x, DECK, DRAIN_Z.y), Vector3.UP, 0.45, 0.005)
	kit.stain_along(Vector3(-OPEN.x, DECK, PANEL + 0.082), Vector3(OPEN.x, DECK, PANEL + 0.082), 0.078, 0.95)
	for s: float in [-1.0, 1.0]:
		kit.stain(Vector3(OPEN.x * s, DECK, FRONT), 0.16, 0.85)
		kit.stain_along(Vector3(TUB_IN.x * s, DECK, in_edge()), Vector3(TUB_IN.x * s, DECK, TUB_END), 0.060, 0.62)
	kit.stain_along(Vector3(-TUB_IN.x, DECK, TUB_IN.y), Vector3(TUB_IN.x, DECK, TUB_IN.y), 0.070, 0.70)
	_drain(kit, DRAIN_LEFT)
	_drain(kit, DRAIN_RIGHT)
	# out of the picture's sight, behind the right wall: the duct that feeds the arch
	kit.use(Stuff.PAINT, STEEL.darkened(0.22), 0.16, 0.50)
	kit.clean(0.45)
	kit.polish = Color("b7b2aa", 0.35)
	var duct := PackedVector2Array([Vector2(0.683, 0.955), Vector2(0.795, 0.955), Vector2(0.795, FRONT + 0.004), Vector2(0.683, FRONT + 0.004)])
	kit.bevelled(duct, DECK, DECK + 0.034, 0.012, 0.012, 1, 0.0040, 0.0)
	kit.polish.a = 0.0
	for k in 5:
		kit.sunk_screw(Vector3(0.739, DECK + 0.034, lerpf(0.895, -1.080, k / 4.0)), Vector3.UP, 0.0165, 0.4)
	for z: float in [0.401, -0.587]:
		kit.joints([PackedVector3Array([Vector3(0.695, DECK + 0.034, z), Vector3(0.783, DECK + 0.034, z)])], Vector3.UP, LINE, 0.0050)


# A drain between `sides`: a grating over the dark, held down by a bar across its middle.
static func _drain(kit: Kit, sides: Vector2) -> void:
	const BAR := 0.0098
	const ACROSS := 4
	const DEEP := 0.020
	const IRON := Color("786d69")
	const SIDE := Color("33271f")
	var z := DRAIN_Z
	kit.use(Stuff.PAINT, Color("0c0806"), 0.0, 0.10)
	kit.clean(0.5)
	kit.plane(PackedVector3Array([Vector3(sides.x, GRATE - 0.026, z.x), Vector3(sides.y, GRATE - 0.026, z.x), Vector3(sides.y, GRATE - 0.026, z.y), Vector3(sides.x, GRATE - 0.026, z.y)]), Vector3.UP)
	var count := roundi((z.y - z.x) / 0.0413)
	var pitch := (z.y - z.x) / count
	kit.fine(BAR * SCALE * 0.6)
	kit.use(Stuff.PAINT, IRON, 0.15, 0.52)
	kit.clean(0.5)
	kit.small()
	for k in range(1, count):
		var at := z.x + pitch * k
		kit.use(Stuff.PAINT, IRON, 0.15, 0.52)
		kit.clean(0.25)
		kit.plane(PackedVector3Array([Vector3(sides.x, GRATE, at - BAR * 0.5), Vector3(sides.y, GRATE, at - BAR * 0.5), Vector3(sides.y, GRATE, at + BAR * 0.5), Vector3(sides.x, GRATE, at + BAR * 0.5)]), Vector3.UP, false)
		kit.use(Stuff.PAINT, SIDE, 0.0, 0.40)
		kit.clean(0.5)
		for s: float in [-1.0, 1.0]:
			var edge := at + BAR * 0.5 * s
			kit.plane(PackedVector3Array([Vector3(sides.x, GRATE, edge), Vector3(sides.y, GRATE, edge), Vector3(sides.y, GRATE - DEEP, edge), Vector3(sides.x, GRATE - DEEP, edge)]), Vector3.BACK * s, false)
	for k in ACROSS + 1:
		var at := lerpf(sides.x + BAR * 0.5, sides.y - BAR * 0.5, float(k) / ACROSS)
		kit.use(Stuff.PAINT, IRON, 0.15, 0.52)
		kit.clean(0.25)
		kit.plane(PackedVector3Array([Vector3(at - BAR * 0.5, GRATE + 0.0004, z.x), Vector3(at + BAR * 0.5, GRATE + 0.0004, z.x), Vector3(at + BAR * 0.5, GRATE + 0.0004, z.y), Vector3(at - BAR * 0.5, GRATE + 0.0004, z.y)]), Vector3.UP, false)
		kit.use(Stuff.PAINT, SIDE, 0.0, 0.40)
		kit.clean(0.5)
		for s: float in [-1.0, 1.0]:
			var edge := at + BAR * 0.5 * s
			kit.plane(PackedVector3Array([Vector3(edge, GRATE, z.x), Vector3(edge, GRATE, z.y), Vector3(edge, GRATE - DEEP, z.y), Vector3(edge, GRATE - DEEP, z.x)]), Vector3.RIGHT * s, false)
	kit.end_small()
	kit.far_off()
	kit.grid(PackedVector3Array([Vector3(sides.x, GRATE, z.x), Vector3(sides.y, GRATE, z.x), Vector3(sides.y, GRATE, z.y), Vector3(sides.x, GRATE, z.y)]), Vector3.UP, Vector3.BACK,
		Vector2((sides.y - sides.x - BAR) / ACROSS, pitch), Vector2(BAR * ACROSS / (sides.y - sides.x - BAR), BAR / pitch), Vector2(-sides.y, z.x - BAR * 0.5), IRON)
	kit.end_fine()
	kit.use(Stuff.PAINT, Color("3e2f25"), 0.18, 0.46)
	kit.clean(0.3)
	kit.block(Vector3((sides.x + sides.y) * 0.5, GRATE + 0.018, 0.048), Vector3(sides.y - sides.x, 0.024, 0.068), 0.0030, 0.3, Basis.IDENTITY, [Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN])


static func _mat(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(OFF, 0.0, 0.0)))
	# the lights let into the deck at the head and the foot
	for light: Vector3 in [HEAD_LIGHT, FOOT_LIGHT]:
		var z := (light.y + light.z) * 0.5
		var wide := light.z - light.y
		kit.use(Stuff.PAINT, Color("16353a"), 0.0, 0.5)
		kit.clean(0.2)
		kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, z)))
		kit.prism(Kit.rounded(Vector2(light.x * 2.0 + 0.010, wide + 0.009), 0.008, 2), DECK - 0.002, DECK + 0.0012, 1, 0.0008, 0.0)
		kit.pop()
		_light(kit, Vector3(-light.x, DECK + 0.0020, z), Vector3(light.x, DECK + 0.0020, z), Vector3.UP, wide)
	# the mat
	var m := MAT
	kit.use(Stuff.PAINT, Color("303238"), 0.10, 0.46)
	kit.clean(0.30)
	kit.polish = Color("6b6c70", 0.22)
	kit.carve(PackedVector2Array([Vector2(-m.x + 0.052, m.y), Vector2(-0.222, m.y), Vector2(-0.166, 0.843), Vector2(0.166, 0.843), Vector2(0.222, m.y), Vector2(m.x - 0.052, m.y), Vector2(m.x, m.y - 0.052),
		Vector2(m.x, MAT_BACK + 0.077), Vector2(m.x - 0.083, MAT_BACK), Vector2(0.219, MAT_BACK), Vector2(0.172, -1.048), Vector2(-0.172, -1.048), Vector2(-0.219, MAT_BACK), Vector2(-m.x + 0.083, MAT_BACK), Vector2(-m.x, MAT_BACK + 0.077), Vector2(-m.x, m.y - 0.052)]),
		DECK - 0.002, MAT_TOP, 1, 0.0022, 0.0)
	kit.polish.a = 0.0
	# scratches
	for k in 34:
		var from := Vector2(kit.rand(-m.x + 0.03, m.x - 0.03), kit.rand(MAT_BACK + 0.10, m.y - 0.12))
		var to := from + Vector2.from_angle(kit.rand(0.0, TAU)) * kit.rand(0.03, 0.26)
		if absf(to.x) > m.x - 0.02 or to.y > m.y - 0.10 or to.y < MAT_BACK + 0.08:
			continue
		kit.line(_at(from, MAT_TOP), _at(to, MAT_TOP), Vector3.UP, Color(Color("8f9196"), kit.rand(0.05, 0.24)), kit.rand(0.0010, 0.0020))
	# cream pieces let into its edges
	for s: float in [-1.0, 1.0]:
		kit.use(Stuff.SPECKLED, CREAM, 0.62, 0.46)
		kit.clean(0.30)
		var edge := (m.x + 0.0015) * s
		var inlay := PackedVector2Array([Vector2(edge, 0.445), Vector2(0.380 * s, 0.366), Vector2(0.372 * s, -0.117), Vector2(edge, -0.184)])
		kit.carve(inlay, DECK - 0.001, MAT_TOP + 0.0025, 1, 0.0015, 0.0)
		for k in 4:
			var middle := (inlay[0] + inlay[1] + inlay[2] + inlay[3]) * 0.25
			kit.stain_along(_at(inlay[k].lerp(middle, 0.10), MAT_TOP), _at(inlay[(k + 1) % 4].lerp(middle, 0.10), MAT_TOP), 0.013, 0.85)
			kit.stain(_at(inlay[k].lerp(middle, 0.16), MAT_TOP), 0.026, 0.95)
			kit.scuff(_at(inlay[k], MAT_TOP + 0.002), _at(inlay[(k + 1) % 4], MAT_TOP + 0.002), Vector3.UP, 0.80, 0.0050)
	_plate(kit)
	kit.pop()


# The bare steel on the mat: a plate, wide under the shoulders and narrow under the legs, and the two clamps that hold a unit in place.
static func _plate(kit: Kit) -> void:
	kit.use(Stuff.BRUSHED, Color("f0ece8"), 0.06, 0.48)
	kit.clean(0.14)
	kit.grain = 1.7
	kit.polish = Color(1.0, 1.0, 1.0, 0.55)
	const WIDE := 0.243
	const SLIM := 0.160
	kit.carve(_rounded(PackedVector2Array([Vector2(-SLIM, 0.632), Vector2(SLIM, 0.632), Vector2(SLIM, -0.316), Vector2(WIDE, -0.316), Vector2(WIDE, -0.820), Vector2(-WIDE, -0.820), Vector2(-WIDE, -0.316), Vector2(-SLIM, -0.316)]), 0.036, 3), MAT_TOP - 0.001, PLATE_TOP, 1, 0.0026, 0.0)
	kit.grain = 1.0
	kit.polish.a = 0.0
	for s: float in [-1.0, 1.0]:
		for at: Vector2 in [Vector2(0.196, -0.779), Vector2(0.196, -0.371), Vector2(0.103, 0.576)]:
			_cap_screw(kit, Vector3(at.x * s, PLATE_TOP, at.y))
		kit.push(Transform3D(Basis.from_scale(Vector3(s, 1.0, 1.0)) if s > 0.0 else Basis(Vector3.UP, PI), Vector3(0.313 * s, 0.0, -0.605)))
		kit.use(Stuff.BRUSHED, Color("dad5cf"), 0.10, 0.50)
		kit.clean(0.25)
		kit.polish = Color(1.0, 1.0, 1.0, 0.50)
		# seen from the plate: a flange, then the block
		kit.block(Vector3(0.0, MAT_TOP + 0.0045, 0.0), Vector3(0.102, 0.010, 0.320), 0.0024, 0.0, Basis.IDENTITY, [Vector3.DOWN])
		var low := PackedVector2Array([Vector2(-0.018, 0.158), Vector2(0.051, 0.158), Vector2(0.051, -0.158), Vector2(-0.018, -0.158)])
		var high := PackedVector2Array([Vector2(-0.016, 0.139), Vector2(0.042, 0.139), Vector2(0.042, -0.139), Vector2(-0.016, -0.139)])
		kit.loft(low, MAT_TOP + 0.009, high, DECK + 0.070, 1, 0.0030, 0.0)
		kit.polish.a = 0.0
		for z: float in [-0.085, 0.085]:
			_cap_screw(kit, Vector3(0.013, DECK + 0.070, z))
		kit.pop()


# A screw set flush in bare steel.
static func _cap_screw(kit: Kit, at: Vector3) -> void:
	kit.flush_screw(at, Vector3.UP, 0.0262, Color("cfccc6").darkened(kit.rand(0.0, 0.10)), Vector3(0.76, 0.0, 0.36), 0.75)


# A screw in a painted sheet: a pale washer round a dark head.
static func _panel_screw(kit: Kit, at: Vector3, out: Vector3) -> void:
	kit.flush_screw(at, out, 0.0262, Color("a9a297").darkened(kit.rand(0.0, 0.12)), Vector3(0.90, 0.51, 0.29), 0.45)
	kit.stain(at, 0.045, 0.50)


# --- the arch at its head ---

static func _arch(kit: Kit) -> void:
	kit.use(Stuff.SPECKLED, ORANGE, 0.62, 0.44)
	kit.clean(0.18)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var low := PLINTH_TOP - 0.002
	var slope := FRONT - SLOPE
	for s: float in [-1.0, 1.0]:
		_sheet(PackedVector2Array([Vector2(OPEN.x * s, low), Vector2(FACE.x * s, low), Vector2(FACE.x * s, FACE.y), Vector2(FACE_TOP.x * s, FACE_TOP.y), Vector2(0.0, FACE_TOP.y), Vector2(0.0, FACE_LIGHT.z), Vector2(FACE_LIGHT.x * s, FACE_LIGHT.z),
			Vector2(FACE_LIGHT.x * s, FACE_LIGHT.y), Vector2(0.0, FACE_LIGHT.y), Vector2(0.0, CONSOLE.z), Vector2(CONSOLE.y * s, CONSOLE.z), Vector2(CONSOLE.x * s, OPEN_TOP.y), Vector2(OPEN_TOP.x * s, OPEN_TOP.y), Vector2(OPEN.x * s, OPEN.y)]),
			func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, FRONT), Vector3.BACK, faces, outs)
		_face([Vector3(FACE.x * s, low, FRONT), Vector3(FACE.x * s, FACE.y, FRONT), Vector3(BODY.x * s, BODY.y, slope), Vector3(BODY.x * s, low, slope)], Vector3(s, 0.0, 1.0), faces, outs)
		_face([Vector3(FACE.x * s, FACE.y, FRONT), Vector3(FACE_TOP.x * s, FACE_TOP.y, FRONT), Vector3(BODY_TOP.x * s, BODY_TOP.y, slope), Vector3(BODY.x * s, BODY.y, slope)], Vector3(s, 1.0, 1.0), faces, outs)
		_face([Vector3(0.0, FACE_TOP.y, FRONT), Vector3(FACE_TOP.x * s, FACE_TOP.y, FRONT), Vector3(BODY_TOP.x * s, BODY_TOP.y, slope), Vector3(0.0, BODY_TOP.y, slope)], Vector3(0.0, 1.0, 1.0), faces, outs)
		_face([Vector3(BODY.x * s, low, slope), Vector3(BODY.x * s, BODY.y, slope), Vector3(BODY.x * s, BODY.y, BACK), Vector3(BODY.x * s, low, BACK)], Vector3.RIGHT * s, faces, outs)
		_face([Vector3(BODY.x * s, BODY.y, slope), Vector3(BODY_TOP.x * s, BODY_TOP.y, slope), Vector3(BODY_TOP.x * s, BODY_TOP.y, BACK), Vector3(BODY.x * s, BODY.y, BACK)], Vector3(s, 1.0, 0.0), faces, outs)
		_sheet(PackedVector2Array([Vector2(0.0, slope), Vector2(BODY_TOP.x * s, slope), Vector2(BODY_TOP.x * s, BACK), Vector2(0.0, BACK), Vector2(0.0, TOP_LIGHT.y), Vector2(TOP_LIGHT.x * s, TOP_LIGHT.y), Vector2(TOP_LIGHT.x * s, TOP_LIGHT.z), Vector2(0.0, TOP_LIGHT.z)]),
			func(p: Vector2) -> Vector3: return Vector3(p.x, BODY_TOP.y, p.y), Vector3.UP, faces, outs)
		_face([Vector3(0.0, low, BACK), Vector3(BODY.x * s, low, BACK), Vector3(BODY.x * s, BODY.y, BACK), Vector3(BODY_TOP.x * s, BODY_TOP.y, BACK), Vector3(0.0, BODY_TOP.y, BACK)], Vector3.FORWARD, faces, outs)
		# in the opening
		var inner: Array[Vector2] = [Vector2(OPEN.x * s, low), Vector2(OPEN.x * s, OPEN.y), Vector2(OPEN_TOP.x * s, OPEN_TOP.y), Vector2(CONSOLE.x * s, OPEN_TOP.y), Vector2(CONSOLE.y * s, CONSOLE.z), Vector2(0.0, CONSOLE.z)]
		var looks: Array[Vector3] = [Vector3(-s, 0.0, 0.0), Vector3(-s, -1.0, 0.0), Vector3.DOWN, Vector3(s, -0.5, 0.0), Vector3.DOWN]
		for k in 5:
			var a := inner[k]
			var b := inner[k + 1]
			_face([Vector3(a.x, a.y, FRONT), Vector3(b.x, b.y, FRONT), Vector3(b.x, b.y, PANEL), Vector3(a.x, a.y, PANEL)], looks[k], faces, outs)
	kit.polish = WORN
	kit.solid(faces, 0.0085, 0.0, outs)
	kit.polish.a = 0.0
	_wear_arch(kit, slope)
	# where its three pieces meet
	for s: float in [-1.0, 1.0]:
		var x := 0.453 * s
		for part: Array in [[Vector3(x, OPEN_TOP.y + 0.004, FRONT), Vector3(x, FACE_TOP.y - 0.003, FRONT), Vector3.BACK], [Vector3(x, FACE_TOP.y, FRONT), Vector3(x, BODY_TOP.y, slope), Vector3(0.0, SLOPE, BODY_TOP.y - FACE_TOP.y).normalized()],
				[Vector3(x, BODY_TOP.y, slope), Vector3(x, BODY_TOP.y, BACK), Vector3.UP]]:
			kit.joints([PackedVector3Array([part[0], part[1]])], part[2], Color("3a1a08"), 0.0052)
	# its lights lie in shallow grooves
	const DEEP := 0.010
	for groove: Array in [[Vector3(0.0, (FACE_LIGHT.y + FACE_LIGHT.z) * 0.5, FRONT), Vector3.BACK, Vector3.UP, FACE_LIGHT.x, FACE_LIGHT.z - FACE_LIGHT.y], [Vector3(0.0, BODY_TOP.y, (TOP_LIGHT.y + TOP_LIGHT.z) * 0.5), Vector3.UP, Vector3.FORWARD, TOP_LIGHT.x, TOP_LIGHT.z - TOP_LIGHT.y]]:
		var at: Vector3 = groove[0]
		var out: Vector3 = groove[1]
		var up: Vector3 = groove[2]
		var along := Vector3.RIGHT * float(groove[3])
		var half := up * float(groove[4]) * 0.5
		kit.use(Stuff.PAINT, Color("1d4a4e"), 0.0, 0.5)
		kit.clean(0.2)
		kit.light(0.06, 0.2)
		var rim: Array[Vector3] = [at - along - half, at + along - half, at + along + half, at - along + half]
		for k in 4:
			var a := rim[k]
			var b := rim[(k + 1) % 4]
			kit.plane(PackedVector3Array([a, b, b - out * DEEP, a - out * DEEP]), at - (a + b) * 0.5)
		kit.plane(PackedVector3Array([rim[0] - out * DEEP, rim[1] - out * DEEP, rim[2] - out * DEEP, rim[3] - out * DEEP]), out)
		_light(kit, at - along * 0.985 - out * (DEEP - 0.0012), at + along * 0.985 - out * (DEEP - 0.0012), out, float(groove[4]) * 0.84)
	# the lamp that says it is ready
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), LAMP))
	kit.use(Stuff.PAINT, Color("7c7a72"), 0.10, 0.60)
	kit.clean(0.3)
	kit.polish = Color("c9c6be", 0.45)
	kit.spin(PackedVector2Array([Vector2(0.0465, 0.0), Vector2(0.0465, 0.009), Vector2(0.0415, 0.0135), Vector2(0.0355, 0.0135), Vector2(0.0325, 0.003)]), 0.0022, 0.0, 28)
	kit.polish.a = 0.0
	kit.signal_lamp("ready", "lamp", Vector3(0.0, 0.003, 0.0), Vector3(0.0320, 0.0100, 0.0320))
	kit.pop()
	kit.lamp(Vector3(0.0, 1.34, -0.55), Color("7fe9f2"), 0.17, 1.9, false, 0.0)


static func _wear_arch(kit: Kit, slope: float) -> void:
	var low := PLINTH_TOP
	for s: float in [-1.0, 1.0]:
		var both := Vector3(s, 1.0, 0.6)
		for e: Array in [
				[Vector3(FACE.x * s, low, FRONT), Vector3(FACE.x * s, FACE.y, FRONT), Vector3(0.5 * s, 0.0, 1.0), 0.80, 0.0068], [Vector3(FACE.x * s, FACE.y, FRONT), Vector3(FACE_TOP.x * s, FACE_TOP.y, FRONT), Vector3(0.5 * s, 0.5, 1.0), 0.86, 0.0085],
				[Vector3(FACE_TOP.x * s, FACE_TOP.y, FRONT), Vector3(0.0, FACE_TOP.y, FRONT), Vector3(0.0, 0.6, 1.0), 0.80, 0.0068], [Vector3(BODY.x * s, low, slope), Vector3(BODY.x * s, BODY.y, slope), Vector3(1.0 * s, 0.0, 0.6), 0.82, 0.0075],
				[Vector3(BODY.x * s, BODY.y, slope), Vector3(BODY_TOP.x * s, BODY_TOP.y, slope), both, 0.90, 0.0095], [Vector3(BODY_TOP.x * s, BODY_TOP.y, slope), Vector3(0.0, BODY_TOP.y, slope), Vector3(0.0, 1.0, 0.6), 0.76, 0.0068],
				[Vector3(BODY.x * s, BODY.y, BACK), Vector3(BODY_TOP.x * s, BODY_TOP.y, BACK), Vector3(s, 1.0, -0.6), 0.88, 0.0090], [Vector3(BODY.x * s, low, BACK), Vector3(BODY.x * s, BODY.y, BACK), Vector3(s, 0.0, -1.0), 0.80, 0.0080],
				[Vector3(BODY_TOP.x * s, BODY_TOP.y, BACK), Vector3(0.0, BODY_TOP.y, BACK), Vector3(0.0, 1.0, -1.0), 0.78, 0.0078], [Vector3(BODY.x * s, BODY.y, slope), Vector3(BODY.x * s, BODY.y, BACK), Vector3(s, 0.5, 0.0), 0.84, 0.0090],
				[Vector3(BODY_TOP.x * s, BODY_TOP.y, slope), Vector3(BODY_TOP.x * s, BODY_TOP.y, BACK), Vector3(0.5 * s, 1.0, 0.0), 0.84, 0.0090], [Vector3(OPEN.x * s, DECK, FRONT), Vector3(OPEN.x * s, OPEN.y, FRONT), Vector3(-0.5 * s, 0.0, 1.0), 0.74, 0.0060],
				[Vector3(OPEN.x * s, OPEN.y, FRONT), Vector3(OPEN_TOP.x * s, OPEN_TOP.y, FRONT), Vector3(-0.4 * s, -0.4, 1.0), 0.72, 0.0060], [Vector3(CONSOLE.y * s, CONSOLE.z, FRONT), Vector3(0.0, CONSOLE.z, FRONT), Vector3(0.0, -0.5, 1.0), 0.78, 0.0060],
				[Vector3(CONSOLE.x * s, OPEN_TOP.y, FRONT), Vector3(CONSOLE.y * s, CONSOLE.z, FRONT), Vector3(0.4 * s, -0.3, 1.0), 0.76, 0.0060]]:
			_chip(kit, e[0], e[1], e[2], float(e[3]) * 1.22, float(e[4]) * 1.25)
		for e: Array in [[Vector3(BODY.x * s, BODY.y, slope), both, 0.032, 1.30], [Vector3(BODY_TOP.x * s, BODY_TOP.y, slope), both, 0.028, 1.20], [Vector3(BODY.x * s, BODY.y, BACK), Vector3(s, 1.0, -0.5), 0.030, 1.30], [Vector3(BODY_TOP.x * s, BODY_TOP.y, BACK), Vector3(s, 1.0, -0.5), 0.030, 1.25],
				[Vector3(FACE.x * s, FACE.y, FRONT), Vector3(s, 0.6, 1.0), 0.024, 1.15], [Vector3(FACE_TOP.x * s, FACE_TOP.y, FRONT), Vector3(s, 0.6, 1.0), 0.022, 1.10], [Vector3(CONSOLE.y * s, CONSOLE.z, FRONT), Vector3(0.3 * s, -0.5, 1.0), 0.013, 0.95]]:
			var at: Vector3 = e[0]
			kit.rub(at, at + Vector3(0.0, 0.0, 0.004), e[1], float(e[2]) * 1.40, float(e[3]) * 1.20)
			kit.stain(at, 0.080, 0.62)
		# where the sides of the tub have knocked against it
		for n in 5:
			var y := kit.rand(0.45, 1.35)
			var at := Vector3(BODY.x * s, y, slope - kit.rand(0.0, 0.10))
			kit.rub(at, at + Vector3(0.0, kit.rand(0.01, 0.05), 0.0), Vector3(s, 0.0, 0.4), kit.rand(0.007, 0.013), 1.05)
		for n in 9:
			kit.stain(Vector3(kit.rand(OPEN.x, FACE.x) * s, kit.rand(low, FACE.y), FRONT), kit.rand(0.05, 0.12), kit.rand(0.35, 0.72))
			kit.stain(Vector3(BODY.x * s, kit.rand(low, BODY.y), kit.rand(BACK, slope)), kit.rand(0.05, 0.12), kit.rand(0.35, 0.72))
		kit.stain_along(Vector3(FACE.x * s, low, FRONT), Vector3(BODY.x * s, low, BACK), 0.075, 0.90)
		kit.stain_along(Vector3(OPEN.x * s, DECK, FRONT), Vector3(FACE.x * s, DECK, FRONT), 0.060, 0.70)
	for n in 8:
		kit.stain(Vector3(kit.rand(-0.6, 0.6), kit.rand(OPEN_TOP.y, FACE_TOP.y), FRONT), kit.rand(0.05, 0.11), kit.rand(0.35, 0.66))
		kit.stain(Vector3(kit.rand(-0.6, 0.6), BODY_TOP.y, kit.rand(BACK, slope)), kit.rand(0.05, 0.11), kit.rand(0.35, 0.72))


# The cream back of the opening, lit from below by the strip in the deck.
static func _panel(kit: Kit) -> void:
	kit.use(Stuff.SPECKLED, Color("cdbba2"), 0.62, 0.44)
	kit.clean(0.34)
	var xs := PackedFloat32Array([-OPEN.x, -0.413, -0.270, -0.130, 0.010, 0.150, 0.290, 0.413, OPEN.x])
	var ys := PackedFloat32Array([DECK, 0.335, 0.410, 0.510, 0.680, 0.950, OPEN.y])
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			_face([Vector3(xs[i], ys[j], PANEL), Vector3(xs[i + 1], ys[j], PANEL), Vector3(xs[i + 1], ys[j + 1], PANEL), Vector3(xs[i], ys[j + 1], PANEL)], Vector3.BACK, faces, outs)
	var top := PackedVector3Array()
	for x in xs:
		top.append(Vector3(x, OPEN.y, PANEL))
	top.append(Vector3(OPEN_TOP.x, OPEN_TOP.y, PANEL))
	top.append(Vector3(-OPEN_TOP.x, OPEN_TOP.y, PANEL))
	faces.append(top)
	outs.append(Vector3.BACK)
	var first := kit.corners()
	kit.solid(faces, 0.002, 0.0, outs)
	var z := (HEAD_LIGHT.y + HEAD_LIGHT.z) * 0.5
	kit.shine(first, Vector3(OFF - HEAD_LIGHT.x, DECK + 0.004, z), Vector3(OFF + HEAD_LIGHT.x, DECK + 0.004, z), Color("39dbe6"), 0.55)
	kit.stain_along(Vector3(-OPEN.x, DECK, PANEL), Vector3(OPEN.x, DECK, PANEL), 0.030, 0.75)
	kit.stain(Vector3(OPEN.x - 0.20, DECK, PANEL), 0.110, 0.95)
	for n in 12:
		kit.stain(Vector3(kit.rand(-OPEN.x, OPEN.x), kit.rand(DECK, 1.35), PANEL), kit.rand(0.05, 0.12), kit.rand(0.35, 0.60))
	for n in 5:
		kit.stain(Vector3(kit.rand(-OPEN.x, OPEN.x), DECK + kit.rand(0.0, 0.04), PANEL), kit.rand(0.05, 0.10), kit.rand(0.70, 0.95))
	var upright: Array[PackedVector3Array] = []
	var across: Array[PackedVector3Array] = []
	for s: float in [-1.0, 1.0]:
		upright.append(PackedVector3Array([Vector3(0.413 * s, DECK, PANEL), Vector3(0.413 * s, OPEN_TOP.y, PANEL)]))
		for y: float in [1.190, 0.573]:
			across.append(PackedVector3Array([Vector3(OPEN.x * s, y, PANEL), Vector3(0.413 * s, y, PANEL)]))
		for y: float in [1.245, 1.136, 0.627, 0.522]:
			_panel_screw(kit, Vector3(0.468 * s, y, PANEL), Vector3.BACK)
	kit.joints(upright, Vector3.BACK, LINE, 0.0088)
	kit.joints(across, Vector3.BACK, LINE, 0.0060)


# What the picture doesn't show: the back of the arch, with a cover over its wiring.
static func _behind(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, BACK)))
	kit.use(Stuff.SPECKLED, CREAM, 0.62, 0.44)
	kit.clean(0.40)
	var plan := PackedVector2Array([Vector2(-0.650, -0.220), Vector2(0.650, -0.220), Vector2(0.690, -0.260), Vector2(0.690, -1.400), Vector2(0.555, -1.535), Vector2(-0.555, -1.535), Vector2(-0.690, -1.400), Vector2(-0.690, -0.260)])
	kit.bevelled(_rounded(plan, 0.018), -0.001, 0.018, 0.0085, 0.0085, 1, 0.0022, 0.0)
	for k in 8:
		var a := _at(plan[k], 0.015)
		var b := _at(plan[(k + 1) % 8], 0.015)
		kit.scuff(a, b, Vector3.UP, 0.86, 0.0066)
		kit.stain(a, 0.060, 0.85)
	for n in 10:
		kit.stain(Vector3(kit.rand(-0.65, 0.65), 0.018, -kit.rand(0.24, 1.45)), kit.rand(0.05, 0.12), kit.rand(0.35, 0.66))
	kit.joints([PackedVector3Array([Vector3(-0.684, 0.018, -0.800), Vector3(0.684, 0.018, -0.800)])], Vector3.UP, LINE, 0.0060)
	for x: float in [-0.610, 0.610]:
		for y: float in [0.300, 0.725, 0.875, 1.370]:
			_panel_screw(kit, Vector3(x, 0.018, -y), Vector3.UP)
	# air for what is behind it
	kit.fine(0.011)
	kit.use(Stuff.PAINT, Color("17130f"), 0.0, 0.3)
	kit.clean(0.3)
	for k in 8:
		kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.018, -0.380 - 0.036 * k)))
		kit.prism(Kit.rounded(Vector2(0.62, 0.017), 0.0080, 3), -0.002, 0.0006, 1, 0.0005, 0.0)
		kit.pop()
	kit.far_off()
	kit.slats(PackedVector3Array([Vector3(-0.31, 0.0186, -0.6505), Vector3(0.31, 0.0186, -0.6505), Vector3(0.31, 0.0186, -0.3625), Vector3(-0.31, 0.0186, -0.3625)]), Vector3.UP, Vector3.BACK, 0.036, 0.53, 0.0085, CREAM.darkened(0.05), 0.5)
	kit.end_fine()
	kit.pop()
	kit.plate("plate_cradle", Vector3(0.0, 1.170, BACK - 0.018), Vector3.FORWARD, 0.290)
