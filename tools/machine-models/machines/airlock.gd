extends RefCounted
## A wall panel of a base with a sliding door: a thick white wall between two square orange posts, on an orange beam bolted down front
## and back. In it an orange frame with cut corners round a grey door with a dark handle plate; two cyan lights over the door. It
## looks the same from both sides, and the door slides to the left into the wall. Measured off the approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024
## Its feet reach below the floor and are as dark there as on it.
const SUNK := true

const ORANGE := Color("ba4c00")
const WHITE := Color("d3d4d0")
const DOOR := Color("6d6e74")
const PLATE := Color("3f4043")
const BOLT := Color("50565c")
const CYAN := Color("00cbd9")
const RUST := Color("8a4c28")
const DARK := Color("121314")
const WELD := Color("d6c8bb")

const HALF := MachineModels.PIECE_SIZE * 0.5
## A post: half its width and depth, what its upright edges take off, its top, and how far down and in the slope under that goes. The
## left one is a little larger, so that it never shares a plane with that of another airlock beside it.
const POST := Vector2(0.175, 0.287)
const CUT := 0.052
const TOP := 3.006
const CAP := Vector2(0.041, 0.052)
const SWELL := 0.003
## The beam: half its length and depth, what its corners take off, where it starts, where its slope does, its top, and how far in that is.
const BEAM := Vector2(1.746, 0.376)
const BEAM_CUT := 0.090
const FOOT := -0.130
const BROW := -0.004
const STEP := 0.070
const BEAM_IN := 0.058
## The bolts that tie it down, and the round pocket in the beam each stands in.
const BOLT_AT := Vector2(1.120, 0.398)
const POCKET := 0.078
const POCKET_SIDES := 7
## The wall: how far out it stands, where its ends and its top slope back and how far, and the upper corner of the hole in it.
const FRONT := 0.2095
const END := Vector2(1.270, 1.330)
const CREASE := 2.900
const LEAN := 0.053
const HOLE: PackedVector2Array = [Vector2(0.500, 2.410), Vector2(0.645, 2.270)]
## The light over the door: its corners on the right (upper, lower), and how deep it lies.
const SLOT: PackedVector2Array = [Vector2(0.490, 2.650), Vector2(0.515, 2.571)]
const SLOT_IN := 0.030
## The frame's outline and that of the way through (right half from the top down), how far it stands out and what its edges take off.
const OUTER: PackedVector2Array = [Vector2(0.524, 2.475), Vector2(0.708, 2.300), Vector2(0.708, 0.060)]
const INNER: PackedVector2Array = [Vector2(0.469, 2.352), Vector2(0.581, 2.230), Vector2(0.581, 0.060)]
const FRAME := 0.2533
const BEVEL := 0.018
## How deep the frame reaches round the door.
const REVEAL := 0.165
## The door: its edges, how far out its face lies, and how far it slides: all of it goes into the wall but its handle, which stops
## just short of the frame.
const LEAF := Rect2(-0.600, 0.050, 1.190, 2.320)
const FACE := 0.1236
const TRAVEL := -1.010
const FIELD: PackedVector2Array = [Vector2(-0.404, 2.211), Vector2(0.305, 2.211), Vector2(0.359, 2.160), Vector2(0.359, 1.591), Vector2(0.158, 1.382), Vector2(0.158, 0.954), Vector2(0.359, 0.759),
	Vector2(0.359, 0.222), Vector2(0.301, 0.166), Vector2(-0.402, 0.166), Vector2(-0.468, 0.234), Vector2(-0.468, 2.142)]
const FIELD_IN := Vector2(0.026, 0.012)
const BAND := Rect2(-0.600, 1.037, 0.850, 0.271)
## The handle's plate and what lies on it: its outline, the sunk part in its rim, the hub, and where the ribs between them end.
const DISC: PackedVector2Array = [Vector2(0.590, 1.494), Vector2(0.360, 1.494), Vector2(0.226, 1.361), Vector2(0.226, 0.967), Vector2(0.360, 0.846), Vector2(0.590, 0.846)]
const DISC_IN: PackedVector2Array = [Vector2(0.500, 1.458), Vector2(0.375, 1.458), Vector2(0.262, 1.346), Vector2(0.262, 0.982), Vector2(0.375, 0.882), Vector2(0.500, 0.882)]
const HUB: PackedVector2Array = [Vector2(0.500, 1.353), Vector2(0.404, 1.353), Vector2(0.372, 1.285), Vector2(0.372, 1.045), Vector2(0.404, 0.975), Vector2(0.500, 0.975)]
const RIBS: PackedVector2Array = [Vector2(0.338, 1.420), Vector2(0.408, 1.345), Vector2(0.264, 1.330), Vector2(0.374, 1.278), Vector2(0.264, 1.212), Vector2(0.374, 1.205),
	Vector2(0.264, 1.110), Vector2(0.374, 1.122), Vector2(0.264, 0.990), Vector2(0.374, 1.050), Vector2(0.340, 0.914), Vector2(0.408, 0.984)]
const GRIP := Rect2(0.434, 1.012, 0.046, 0.306)


static func build(kit: Kit) -> void:
	kit.neat = true
	for side: float in [-1.0, 1.0]:
		_post(kit, side)
	_beam(kit)
	for s: float in [1.0, -1.0]:
		kit.push(Transform3D(Basis.from_scale(Vector3(1.0, 1.0, s)), Vector3.ZERO))
		_wall(kit)
		_frame(kit)
		for side: float in [-1.0, 1.0]:
			_anchor(kit, Vector3(BOLT_AT.x * side, FOOT, BOLT_AT.y))
		_lines(kit)
		kit.pop()
	kit.body("door", Transform3D.IDENTITY, {MachineModels.DOOR_META: TRAVEL})
	kit.casts()
	_leaf(kit)
	for s: float in [1.0, -1.0]:
		kit.push(Transform3D(Basis.from_scale(Vector3(1.0, 1.0, s)), Vector3.ZERO))
		_handle(kit)
		kit.pop()


static func _at(q: Vector2, z: float) -> Vector3:
	return Vector3(q.x, q.y, z)


static func _post(kit: Kit, side: float) -> void:
	var grow := SWELL if side < 0.0 else 0.0
	var plan := PackedVector2Array()
	for q in Kit.oct((POST.x + grow) * 2.0, (POST.y + grow) * 2.0, CUT):
		plan.append(q + Vector2(side * HALF, 0.0))
	kit.use(Stuff.COATED, ORANGE, 0.92, 0.36)
	kit.clean(0.07)
	kit.polish = Color(0.30, 0.19, 0.13, 0.34)
	kit.tiers([plan, plan, Kit.inset(plan, CAP.x)], [STEP - 0.004, TOP + grow - CAP.y, TOP + grow], 1, 0.012, 0.0)
	kit.polish.a = 0.0
	# the cap is welded on, and the post to the beam
	for foot: bool in [false, true]:
		var y := STEP + 0.003 if foot else TOP + grow - CAP.y + 0.002
		var path := PackedVector3Array()
		var outs := PackedVector3Array()
		for k in 9:
			var q := plan[k % 8]
			var out := Vector3(q.x - side * HALF, 0.0, q.y * 0.6).normalized()
			path.append(Vector3(q.x, y, q.y) + out * (0.002 if foot else -0.011))
			outs.append(out + Vector3.UP * (1.2 if foot else 0.35))
		_weld(kit, path, outs, true, 0.0190 if foot else 0.0160)
	# worn dark along its edges, bare where it was knocked
	for k in 8:
		var q := plan[k]
		var out := Vector3(q.x - side * HALF, 0.0, q.y).normalized()
		var y := 0.10
		while y < 2.80:
			var high := kit.rand(0.06, 0.34)
			kit.scuff(Vector3(q.x, y, q.y), Vector3(q.x, minf(y + high, 2.93), q.y), out, kit.rand(0.70, 0.96), kit.rand(0.008, 0.015))
			y += high + kit.rand(0.01, 0.10)
		kit.rub(Vector3(q.x, TOP - CAP.y - 0.03, q.y), Vector3(q.x, TOP - kit.rand(0.12, 0.30), q.y), out, kit.rand(0.012, 0.022), kit.rand(0.95, 1.25))
		if kit.rand(0.0, 1.0) < 0.35:
			y = kit.rand(0.9, 1.6)
			kit.rub(Vector3(q.x, y, q.y), Vector3(q.x, y + kit.rand(0.06, 0.16), q.y), out, kit.rand(0.026, 0.042), kit.rand(1.1, 1.45))
		kit.stain_along(Vector3(q.x, 0.10, q.y), Vector3(q.x, 2.90, q.y), 0.024, 0.62)
		kit.stain(Vector3(q.x, STEP + 0.01, q.y), 0.080, 0.90)
	for s: float in [-1.0, 1.0]:
		kit.stain(Vector3(side * HALF + kit.rand(-0.1, 0.1), STEP + 0.02, POST.y * s), kit.rand(0.30, 0.42), 0.50)
		kit.stain(Vector3(side * HALF + kit.rand(-0.1, 0.1), TOP - 0.08, POST.y * s), kit.rand(0.20, 0.30), 0.42)
		kit.stain(Vector3(side * (HALF + POST.x), kit.rand(0.2, 1.2), kit.rand(-0.2, 0.2)), kit.rand(0.25, 0.40), 0.42)
	for n in 6:
		var s := signf(kit.rand(-1.0, 1.0))
		var at := Vector3(side * HALF + kit.rand(-0.09, 0.09), kit.rand(0.4, 2.6), POST.y * s)
		for m in 4:
			var on := at + Vector3(kit.rand(-0.03, 0.03), kit.rand(-0.05, 0.05), 0.0)
			kit.rub(on, on + Vector3(kit.rand(-0.006, 0.006), kit.rand(0.004, 0.02), 0.0), Vector3(0.0, 0.0, s), kit.rand(0.008, 0.014), kit.rand(0.90, 1.12))
	# rust weeps from the cap's weld
	for s: float in [-1.0, 1.0]:
		for n in 5:
			var at := Vector3(side * HALF + kit.rand(-0.11, 0.11), TOP - CAP.y - 0.02, POST.y * s)
			kit.drip(at, at, kit.rand(0.15, 0.55), kit.rand(0.020, 0.045), kit.rand(0.42, 0.62))


# A broad silver weld along `path`, rusty beside it.
static func _weld(kit: Kit, path: PackedVector3Array, outs: PackedVector3Array, closed: bool, half := 0.0160) -> void:
	kit.bead(path, outs, half, 0.50, closed, WELD)
	for k in path.size() - 1:
		kit.stain_along(path[k], path[k + 1], 0.050, 0.80)


static func _beam(kit: Kit) -> void:
	var plan := Kit.oct(BEAM.x * 2.0, BEAM.y * 2.0, BEAM_CUT)
	var over := Kit.inset(plan, BEAM_IN)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var top := PackedVector3Array()
	for k in 8:
		var j := (k + 1) % 8
		top.append(_skew(over[k], STEP))
		if k % 4 == 0:
			_long_side(signf(plan[k].y), plan[k].abs().x, over[k].abs().x, faces, outs)
			continue
		var out := Vector3(plan[k].x + plan[j].x, 0.0, (plan[k].y + plan[j].y) * 5.0) if k % 4 != 2 else Vector3(plan[k].x, 0.0, 0.0)
		out = out.normalized()
		faces.append(PackedVector3Array([_skew(plan[k], FOOT), _skew(plan[j], FOOT), _skew(plan[j], BROW), _skew(plan[k], BROW)]))
		faces.append(PackedVector3Array([_skew(plan[k], BROW), _skew(plan[j], BROW), _skew(over[j], STEP), _skew(over[k], STEP)]))
		outs.append_array([out, out + Vector3.UP * 0.8])
	faces.append(top)
	outs.append(Vector3.UP)
	kit.use(Stuff.COATED, ORANGE, 0.92, 0.36)
	kit.clean(0.10)
	kit.polish = Color(0.30, 0.19, 0.13, 0.34)
	kit.solid(faces, 0.010, 0.0, outs)
	kit.polish.a = 0.0
	for k in 8:
		var a := plan[k]
		var out := Vector3(signf(a.x), 0.4, signf(a.y))
		var q := over[k]
		kit.rub(Vector3(a.x, BROW, a.y), Vector3(a.x, FOOT + kit.rand(0.0, 0.05), a.y), out, kit.rand(0.044, 0.066), kit.rand(0.80, 0.92))
		kit.rub(Vector3(a.x, BROW, a.y), Vector3(a.x, BROW - kit.rand(0.03, 0.11), a.y), out, kit.rand(0.030, 0.050), kit.rand(1.05, 1.35))
		kit.rub(Vector3(a.x, BROW, a.y), Vector3(q.x, STEP, q.y), out, kit.rand(0.018, 0.032), kit.rand(1.3, 1.6))
		# bare along the brow, away from the corner
		var b := plan[k - 1 if k % 2 == 0 else (k + 1) % 8] if k % 4 != 0 and k % 4 != 1 else Vector2(0.0, a.y)
		var far := a + (b - a).normalized() * minf(kit.rand(0.10, 0.22), a.distance_to(b) * 0.5)
		kit.scuff(Vector3(a.x, BROW, a.y), Vector3(far.x, BROW, far.y), out, kit.rand(1.1, 1.4), kit.rand(0.014, 0.022))
	for s: float in [-1.0, 1.0]:
		var x := -1.62
		while x < 1.5:
			var wide := kit.rand(0.05, 0.40)
			for low: bool in [true, false]:
				var at := Vector3(x + kit.rand(0.0, 0.2), BROW if low else STEP, s * (BEAM.y if low else BEAM.y - BEAM_IN))
				kit.scuff(at, at + Vector3(wide, 0.0, 0.0), Vector3(0.0, 1.0, s), kit.rand(0.72, 1.02), kit.rand(0.009, 0.019))
			x += wide + kit.rand(0.03, 0.22)
		# boots have bared the step in the doorway
		for n in 4:
			var at := Vector3(kit.rand(-0.42, 0.30), STEP, s * (BEAM.y - BEAM_IN))
			kit.rub(at, at + Vector3(kit.rand(0.08, 0.22), 0.0, 0.0), Vector3(0.0, 1.0, s * 0.5), kit.rand(0.020, 0.040), kit.rand(1.05, 1.4))
		kit.stain_along(Vector3(-1.30, STEP, FRONT * s), Vector3(1.30, STEP, FRONT * s), 0.090, 0.80)
		kit.stain_along(Vector3(-1.62, BROW - 0.02, BEAM.y * s), Vector3(1.62, BROW - 0.02, BEAM.y * s), 0.050, 0.45)
		for side: float in [-1.0, 1.0]:
			var middle := Vector3(BOLT_AT.x * side, 0.03, (BOLT_AT.y - POCKET) * s)
			kit.stain(middle, 0.120, 0.95)
			kit.soot(middle + Vector3(-0.03, -0.04, 0.0), middle + Vector3(0.03, -0.04, 0.0), 0.085, 0.75, 1.0)
			for n in 5:
				var turn := lerpf(-1.1, 1.1, n / 4.0)
				var rim := Vector3(BOLT_AT.x * side + sin(turn) * POCKET, 0.0, (BOLT_AT.y - cos(turn) * POCKET))
				rim.y = lerpf(BROW, STEP, clampf((BEAM.y - rim.z) / BEAM_IN, 0.0, 1.0))
				rim.z *= s
				kit.rub(rim, rim, Vector3(0.0, 1.0, s), kit.rand(0.014, 0.022), kit.rand(0.95, 1.3))


# A spot of the beam: a hair higher and deeper at its left end, so that it never shares a plane with another airlock's beside it.
static func _skew(q: Vector2, y: float) -> Vector3:
	var share := 0.5 - q.x / BEAM.x * 0.5
	return Vector3(q.x, y + share * 0.002, q.y + signf(q.y) * share * SWELL)


# The beam's front (`s` 1) or back: upright, then sloping back, with a round pocket for each bolt cut into both. It runs `low` metres
# to each side below its slope and `high` metres above it.
static func _long_side(s: float, low: float, high: float, faces: Array[PackedVector3Array], outs: PackedVector3Array) -> void:
	var out := Vector3(0.0, 0.0, s)
	var reach := acos((BOLT_AT.y - BEAM.y) / POCKET)
	var slope := PackedVector2Array([Vector2(-low, 0.0)])
	var from := -low
	for side: float in [-1.0, 1.0]:
		var middle := BOLT_AT.x * side
		var rim := PackedVector2Array()
		for k in POCKET_SIDES + 1:
			var turn := lerpf(-reach, reach, float(k) / POCKET_SIDES)
			rim.append(Vector2(middle + sin(turn) * POCKET, maxf(0.0, BEAM.y - BOLT_AT.y + cos(turn) * POCKET) / BEAM_IN))
		rim[0].y = 0.0
		rim[POCKET_SIDES].y = 0.0
		faces.append(PackedVector3Array([_on_side(Vector2(from, -1.0), s), _on_side(Vector2(rim[0].x, -1.0), s), _on_side(rim[0], s), _on_side(Vector2(from, 0.0), s)]))
		outs.append(out)
		from = rim[POCKET_SIDES].x
		for k in POCKET_SIDES:
			faces.append(PackedVector3Array([_on_side(rim[k], s), _on_side(rim[k + 1], s), _under(rim[k + 1], s), _under(rim[k], s)]))
			var half := (rim[k] + rim[k + 1]) * 0.5
			outs.append(Vector3(middle - half.x, 0.0, (BOLT_AT.y - BEAM.y + half.y * BEAM_IN) * s))
		slope.append_array(rim)
	faces.append(PackedVector3Array([_on_side(Vector2(from, -1.0), s), _on_side(Vector2(low, -1.0), s), _on_side(Vector2(low, 0.0), s), _on_side(Vector2(from, 0.0), s)]))
	outs.append(out)
	slope.append_array([Vector2(low, 0.0), Vector2(high, 1.0), Vector2(-high, 1.0)])
	if Geometry2D.is_polygon_clockwise(slope):
		slope.reverse()
	for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(slope):
		var face := PackedVector3Array()
		for q in piece:
			face.append(_on_side(q, s))
		faces.append(face)
		outs.append(out + Vector3.UP)


# A spot of the beam's long side: `q` y -1 at its foot, 0 where it starts to slope, 1 at the top of the slope.
static func _on_side(q: Vector2, s: float) -> Vector3:
	if q.y < 0.0:
		return _skew(Vector2(q.x, BEAM.y * s), FOOT)
	return _skew(Vector2(q.x, (BEAM.y - BEAM_IN * q.y) * s), lerpf(BROW, STEP, q.y))


# The spot at the beam's foot under `q` on its long side.
static func _under(q: Vector2, s: float) -> Vector3:
	return _skew(Vector2(q.x, (BEAM.y - BEAM_IN * q.y) * s), FOOT)


static func _wall(kit: Kit) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var low := STEP - 0.008
	var half := PackedVector2Array([Vector2(0.0, CREASE), Vector2(END.x, CREASE), Vector2(END.x, low), Vector2(HOLE[1].x, low), HOLE[1], HOLE[0], Vector2(0.0, HOLE[0].y), Vector2(0.0, SLOT[1].y), SLOT[1], SLOT[0], Vector2(0.0, SLOT[0].y)])
	if Geometry2D.is_polygon_clockwise(half):
		half.reverse()
	var pieces := Geometry2D.decompose_polygon_in_convex(half)
	var back := FRONT - LEAN
	var high := CREASE + LEAN
	for s: float in [-1.0, 1.0]:
		for piece: PackedVector2Array in pieces:
			var face := PackedVector3Array()
			for q in piece:
				face.append(Vector3(q.x * s, q.y, FRONT))
			faces.append(face)
			outs.append(Vector3.BACK)
		faces.append(PackedVector3Array([Vector3(END.x * s, low, FRONT), Vector3(END.x * s, CREASE, FRONT), Vector3(END.y * s, CREASE, back), Vector3(END.y * s, low, back)]))
		outs.append(Vector3(s, 0.0, 1.0))
		faces.append(PackedVector3Array([Vector3(END.x * s, CREASE, FRONT), Vector3(END.y * s, CREASE, back), Vector3(END.y * s, high, back)]))
		outs.append(Vector3(s, 1.0, 1.0))
	var rim: PackedVector3Array = [_at(SLOT[0] * Vector2(-1.0, 1.0), FRONT), _at(SLOT[0], FRONT), _at(SLOT[1], FRONT), _at(SLOT[1] * Vector2(-1.0, 1.0), FRONT)]
	var deep := PackedVector3Array()
	for p in rim:
		deep.append(Vector3(p.x * 0.985, lerpf(p.y, 2.61, 0.08), FRONT - SLOT_IN))
	Kit.walls(rim, deep, Vector3.BACK, faces, outs)
	faces.append(PackedVector3Array([Vector3(-END.x, CREASE, FRONT), Vector3(END.x, CREASE, FRONT), Vector3(END.y, high, back), Vector3(-END.y, high, back)]))
	outs.append(Vector3(0.0, 1.0, 1.0))
	faces.append(PackedVector3Array([Vector3(-END.y, high, back), Vector3(END.y, high, back), Vector3(END.y, high, 0.0), Vector3(-END.y, high, 0.0)]))
	outs.append(Vector3.UP)
	kit.use(Stuff.COATED, WHITE, 0.80, 0.42)
	kit.clean(0.16)
	kit.solid(faces, 0.010, 0.0, outs)
	# the light in its slot
	kit.use(Stuff.PAINT, Color("20383a"), 0.05, 0.60)
	kit.clean(0.2)
	kit.plane(deep, Vector3.BACK)
	_light(kit, Rect2(-0.468, 2.586, 0.936, 0.050), FRONT - SLOT_IN + 0.004, 0.012)
	# paint knocked off its upper edge and beside the posts
	for n in 9:
		var at := Vector3(kit.rand(-1.2, 1.1), CREASE, FRONT)
		if n > 5:
			at = Vector3(END.x * (1.0 if n % 2 == 0 else -1.0), kit.rand(1.0, 1.9), FRONT)
		for m in 4:
			var on := at + (Vector3(kit.rand(-0.06, 0.06), kit.rand(-0.02, 0.01), 0.0) if n <= 5 else Vector3(0.0, kit.rand(-0.14, 0.14), 0.0))
			kit.rub(on, on + Vector3(0.006, 0.006, 0.0), Vector3.BACK, kit.rand(0.009, 0.017), kit.rand(0.95, 1.25))
	kit.stain_along(Vector3(-END.x, low + 0.02, FRONT), Vector3(END.x, low + 0.02, FRONT), 0.075, 0.55)
	for s: float in [-1.0, 1.0]:
		kit.stain_along(Vector3(END.x * s, 0.1, FRONT), Vector3(END.x * s, 2.85, FRONT), 0.095, 0.62)
		kit.stain(Vector3(END.x * s, CREASE + 0.03, back + 0.02), 0.16, 0.70)


# A light bar on the front at depth `z`, its corners cut by `cut`; it dies away toward its ends.
static func _light(kit: Kit, box: Rect2, z: float, cut: float) -> void:
	kit.use(Stuff.PAINT, CYAN, 0.0, 0.20)
	kit.light(0.56, 0.0)
	kit.plane(_pill(box, z, cut), Vector3.BACK)
	for x: float in [box.position.x, box.end.x]:
		kit.line(Vector3(x, box.position.y, z), Vector3(x, box.end.y, z), Vector3.BACK, Color(Color("0d2a2d"), 0.92), 0.012, 0.90, 0.070)


# The outline of `box` on the front at depth `z`, its corners cut by `cut`.
static func _pill(box: Rect2, z: float, cut: float) -> PackedVector3Array:
	var outline := PackedVector3Array()
	for q in Kit.oct(box.size.x, box.size.y, cut):
		outline.append(_at(q + box.get_center(), z))
	return outline


# The way round an arch whose right half is `half`, drawn in by `by`, from its left foot over the top to its right one.
static func _arch(half: PackedVector2Array, by := 0.0) -> PackedVector2Array:
	var way := PackedVector2Array()
	for k in range(half.size() - 1, -1, -1):
		way.append(half[k] * Vector2(-1.0, 1.0))
	way.append_array(half)
	if by != 0.0:
		way = Kit.inset(way, by)
		way[0].y = half[half.size() - 1].y
		way[way.size() - 1].y = way[0].y
	return way


static func _frame(kit: Kit) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var rings: Array[PackedVector2Array] = [_arch(OUTER), _arch(OUTER), _arch(OUTER, BEVEL), _arch(INNER, -BEVEL), _arch(INNER), _arch(INNER)]
	var depths := PackedFloat32Array([FRONT - 0.006, FRAME - BEVEL, FRAME, FRAME, FRAME - BEVEL, REVEAL])
	for r in 5:
		for k in rings[r].size() - 1:
			var a := rings[r][k]
			var b := rings[r][k + 1]
			var c := rings[r + 1][k + 1]
			var d := rings[r + 1][k]
			var deep := depths[r + 1]
			var out := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized() * (-1.0 if r < 3 else 1.0)
			faces.append(PackedVector3Array([_at(a, depths[r]), _at(b, depths[r]), _at(c, deep), _at(d, deep)]))
			outs.append([out, out + Vector3.BACK, Vector3.BACK, out + Vector3.BACK, out][r])
	kit.use(Stuff.COATED, ORANGE, 0.92, 0.36)
	kit.clean(0.08)
	kit.polish = Color(0.30, 0.19, 0.13, 0.40)
	kit.solid(faces, 0.007, 0.0, outs)
	kit.polish.a = 0.0
	# rubber round the door, and the dark of the slot it slides into
	kit.use(Stuff.RUBBER, DARK, 0.0, 0.40)
	kit.clean(0.15)
	var way := rings[5]
	for k in way.size() - 1:
		var out := Vector3(way[k + 1].y - way[k].y, way[k].x - way[k + 1].x, 0.0)
		kit.plane(PackedVector3Array([_at(way[k], REVEAL), _at(way[k + 1], REVEAL), _at(way[k + 1], 0.0), _at(way[k], 0.0)]), out)
	kit.use(Stuff.PAINT, Color("33201a"), 0.0, 0.40)
	kit.plane(_pill(Rect2(-0.350, 2.384, 0.700, 0.060), FRAME + 0.0012, 0.022), Vector3.BACK)
	_light(kit, Rect2(-0.342, 2.391, 0.684, 0.046), FRAME + 0.0024, 0.018)
	# worn where people brush past, welded to the beam
	var rim := rings[2]
	for k in rim.size():
		var out := Vector3(rim[k].x, 0.3, 0.6)
		kit.rub(_at(rim[k], FRAME), _at(rim[k], FRAME), out, kit.rand(0.022, 0.044), kit.rand(1.2, 1.6))
	for s: float in [-1.0, 1.0]:
		for n in 10:
			var inside := n % 2 == 0
			var x := (INNER[1].x + BEVEL if inside else OUTER[1].x - BEVEL) * s
			var y := kit.rand(0.15, 2.0)
			var out := Vector3((-s if inside else s) * 0.7, 0.0, 1.0)
			kit.scuff(Vector3(x, y, FRAME), Vector3(x, y + kit.rand(0.05, 0.30), FRAME), out, kit.rand(0.78, 1.15), kit.rand(0.010, 0.022))
		# most where hands reach for the grip
		for x: float in [INNER[1].x, INNER[1].x + BEVEL, OUTER[1].x - BEVEL]:
			var y := kit.rand(0.92, 1.08)
			kit.rub(Vector3(x * s, y, FRAME - 0.004), Vector3(x * s, y + kit.rand(0.16, 0.34), FRAME - 0.004), Vector3(-0.4 * s, 0.0, 1.0), kit.rand(0.026, 0.038), kit.rand(0.92, 1.35))
		kit.stain(Vector3(0.645 * s, STEP + 0.02, FRAME - 0.01), 0.110, 0.75)
		var path := PackedVector3Array()
		var ways := PackedVector3Array()
		for q: Vector3 in [Vector3(0.712, 0.0, FRONT + 0.012), Vector3(0.706, 0.0, FRAME - 0.012), Vector3(0.690, 0.0, FRAME + 0.002), Vector3(0.599, 0.0, FRAME + 0.002), Vector3(0.583, 0.0, FRAME - 0.012)]:
			path.append(Vector3(q.x * s, STEP + 0.002, q.z))
			ways.append(Vector3((q.x - 0.645) * s * 0.6, 0.35, 0.05).normalized() + Vector3.BACK * 0.3)
		_weld(kit, path, ways, false)
	kit.scuff(Vector3(-0.45, 2.475 - BEVEL, FRAME), Vector3(0.45, 2.475 - BEVEL, FRAME), Vector3(0.0, 1.0, 1.0), 0.9, 0.010)


# A bolt that ties the beam down: three stepped feet, a nut and the pin through them.
static func _anchor(kit: Kit, at: Vector3) -> void:
	kit.push(Transform3D(Basis.IDENTITY, at))
	kit.use(Stuff.PAINT, BOLT, 0.30, 0.56)
	kit.clean(0.45)
	kit.polish = Color(0.62, 0.63, 0.66, 0.40)
	var ring := func(r: float) -> PackedVector2Array: return Kit.ngon(6, r, 0.0)
	kit.tiers([ring.call(0.122), ring.call(0.122), ring.call(0.117), ring.call(0.0975), ring.call(0.0975), ring.call(0.0925), ring.call(0.080), ring.call(0.080), ring.call(0.075)],
		[0.0, 0.042, 0.047, 0.047, 0.077, 0.082, 0.082, 0.099, 0.103], 1, 0.004, 0.0)
	kit.tiers([ring.call(0.073), ring.call(0.073), ring.call(0.066)], [0.107, 0.150, 0.156], 3, 0.004, 0.0)
	kit.polish.a = 0.0
	kit.use(Stuff.PAINT, DARK, 0.0, 0.40)
	kit.drum(Vector3(0.0, 0.100, 0.0), Vector3.UP, 0.060, 0.010, 0.001, 0.0, 10)
	kit.use(Stuff.PAINT, BOLT.lightened(0.10), 0.16, 0.58)
	kit.clean(0.45)
	kit.spin(PackedVector2Array([Vector2(0.038, 0.154), Vector2(0.038, 0.162), Vector2(0.034, 0.165), Vector2(0.038, 0.168), Vector2(0.034, 0.173), Vector2(0.038, 0.177), Vector2(0.036, 0.187), Vector2(0.029, 0.191), Vector2(0.0, 0.191)]), 0.001, 0.3, 12)
	kit.stain(Vector3(0.0, 0.05, 0.0), 0.140, 0.62)
	kit.pop()


# The door itself, both faces: a sheet with a sunk field that keeps clear of the handle's plate.
static func _leaf(kit: Kit) -> void:
	var a := LEAF.position
	var b := LEAF.end
	var cut := -0.10
	var around: Array[PackedVector2Array] = [
		[Vector2(a.x, a.y), Vector2(cut, a.y), Vector2(cut, FIELD[9].y), FIELD[9], FIELD[10], FIELD[11], FIELD[0], Vector2(cut, FIELD[0].y), Vector2(cut, b.y), Vector2(a.x, b.y)],
		[Vector2(cut, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(cut, b.y), Vector2(cut, FIELD[1].y), FIELD[1], FIELD[2], FIELD[3], FIELD[4], FIELD[5], FIELD[6], FIELD[7], FIELD[8], Vector2(cut, FIELD[8].y)]]
	var inner := Kit.inset(FIELD, FIELD_IN.x)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for s: float in [1.0, -1.0]:
		var out := Vector3(0.0, 0.0, s)
		var sheets: Array[PackedVector2Array] = [around[0].duplicate(), around[1].duplicate(), inner.duplicate()]
		for n in 3:
			if Geometry2D.is_polygon_clockwise(sheets[n]):
				sheets[n].reverse()
			for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(sheets[n]):
				var face := PackedVector3Array()
				for q in piece:
					face.append(_at(q, (FACE - (FIELD_IN.y if n == 2 else 0.0)) * s))
				faces.append(face)
				outs.append(out)
		for k in FIELD.size():
			var j := (k + 1) % FIELD.size()
			var way := (FIELD[j] - FIELD[k]).orthogonal().normalized()
			if (inner[k] - FIELD[k]).dot(way) < 0.0:
				way = -way
			faces.append(PackedVector3Array([_at(FIELD[k], FACE * s), _at(FIELD[j], FACE * s), _at(inner[j], (FACE - FIELD_IN.y) * s), _at(inner[k], (FACE - FIELD_IN.y) * s)]))
			outs.append(Vector3(way.x, way.y, s))
	for x: float in [a.x, b.x]:
		faces.append(PackedVector3Array([Vector3(x, a.y, FACE), Vector3(x, b.y, FACE), Vector3(x, b.y, -FACE), Vector3(x, a.y, -FACE)]))
		outs.append(Vector3(signf(x), 0.0, 0.0))
	kit.use(Stuff.COATED, DOOR, 0.45, 0.50)
	kit.clean(0.16)
	kit.polish = Color(0.70, 0.71, 0.75, 0.30)
	kit.solid(faces, 0.006, 0.0, outs)
	kit.polish.a = 0.0
	for s: float in [1.0, -1.0]:
		kit.stain_along(Vector3(-0.56, 0.085, FACE * s), Vector3(0.56, 0.085, FACE * s), 0.060, 0.50)
		for n in 7:
			var at := Vector3(kit.rand(-0.45, 0.30), kit.rand(0.2, 2.1), (FACE - FIELD_IN.y) * s)
			kit.rub(at, at + Vector3(kit.rand(-0.02, 0.02), kit.rand(-0.02, 0.02), 0.0), Vector3(0.0, 0.0, s), kit.rand(0.008, 0.014), kit.rand(0.9, 1.15))


# The orange band across the door, the plate with its ribs and the grip.
static func _handle(kit: Kit) -> void:
	var turned := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, FACE))
	kit.push(turned)
	var band: PackedVector2Array = [Vector2(BAND.position.x, -BAND.position.y), Vector2(BAND.end.x, -BAND.position.y), Vector2(BAND.end.x, -BAND.end.y), Vector2(BAND.position.x, -BAND.end.y)]
	kit.use(Stuff.COATED, ORANGE, 0.92, 0.34)
	kit.clean(0.05)
	kit.polish = Color(0.30, 0.19, 0.13, 0.40)
	kit.tiers([band, band, Kit.inset(band, 0.012)], [-0.014, 0.012, 0.022], 1, 0.005, 0.0)
	var over := PackedVector2Array()
	var hollow := PackedVector2Array()
	var hub := PackedVector2Array()
	for k in 6:
		over.append(DISC[k] * Vector2(1.0, -1.0))
		hollow.append(DISC_IN[k] * Vector2(1.0, -1.0))
		hub.append(HUB[k] * Vector2(1.0, -1.0))
	kit.use(Stuff.PAINT, PLATE, 0.22, 0.52)
	kit.clean(0.28)
	kit.polish = Color(0.60, 0.61, 0.63, 0.40)
	kit.tiers([over, over, Kit.inset(over, 0.006), hollow, hollow], [-0.014, 0.024, 0.028, 0.028, 0.012], 0, 0.003, 0.0)
	kit.tiers([hub, hub], [0.010, 0.025], 1, 0.003, 0.0)
	kit.polish.a = 0.0
	kit.use(Stuff.PAINT, PLATE.darkened(0.12), 0.12, 0.44)
	kit.clean(0.35)
	var floor := PackedVector3Array()
	for q in hollow:
		floor.append(Vector3(q.x, 0.012, q.y))
	kit.plane(floor, Vector3.UP)
	kit.use(Stuff.PAINT, PLATE.lightened(0.10), 0.12, 0.52)
	kit.clean(0.28)
	for k in range(0, RIBS.size(), 2):
		var a := Vector3(RIBS[k].x, 0.0, -RIBS[k].y)
		var b := Vector3(RIBS[k + 1].x, 0.0, -RIBS[k + 1].y)
		var side := (b - a).normalized().cross(Vector3.UP) * 0.0060
		var up := Vector3.UP * 0.024
		var low := Vector3.UP * 0.012
		kit.plane(PackedVector3Array([a - side + up, b - side + up, b + side + up, a + side + up]), Vector3.UP)
		for s: float in [-1.0, 1.0]:
			kit.plane(PackedVector3Array([a + side * s * 1.35 + low, b + side * s * 1.35 + low, b + side * s + up, a + side * s + up]), side * s)
	kit.pop()
	kit.use(Stuff.BRUSHED, Color("d3d4d2"), 0.10, 0.52)
	kit.clean(0.20)
	var foot := FACE + 0.022
	var out := FACE + 0.074
	var path := PackedVector3Array([Vector3(GRIP.position.x, GRIP.end.y, foot), Vector3(GRIP.position.x, GRIP.end.y, out), Vector3(GRIP.position.x, GRIP.position.y, out), Vector3(GRIP.position.x, GRIP.position.y, foot)])
	kit.strap(Kit.bend(path, 0.024, 3), Vector3.RIGHT, GRIP.size.x, 0.012, Vector3(GRIP.position.x, GRIP.end.y + 1.0, foot))
	# the band is bare where hands miss the plate, and rusts in its corners
	var edge := FACE + 0.020
	for y: float in [BAND.position.y + 0.012, BAND.end.y - 0.012]:
		var way := Vector3(0.0, signf(y - BAND.get_center().y), 0.7)
		kit.rub(Vector3(0.20, y, edge), Vector3(kit.rand(0.08, 0.15), y, edge), way, kit.rand(0.024, 0.040), kit.rand(1.35, 1.7))
		for n in 4:
			var x := kit.rand(-0.52, 0.0)
			kit.scuff(Vector3(x, y, edge), Vector3(x + kit.rand(0.05, 0.2), y, edge), way, kit.rand(0.85, 1.1), kit.rand(0.008, 0.016))
	kit.rub(Vector3(0.215, BAND.position.y, edge), Vector3(0.215, BAND.end.y, edge), Vector3.BACK, 0.020, 1.15)
	kit.stain_along(Vector3(0.235, 1.02, FACE + 0.02), Vector3(0.235, 1.33, FACE + 0.02), 0.045, 0.70)
	kit.stain_along(Vector3(-0.56, BAND.position.y, FACE + 0.004), Vector3(0.2, BAND.position.y, FACE + 0.004), 0.018, 0.65)


static func _lines(kit: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(1.190, 2.830), Vector2(0.406, 2.834), Vector2(1.194, 1.945), Vector2(1.190, 0.998), Vector2(1.196, 0.131), Vector2(0.790, 0.131)]:
			var at := Vector3(q.x * s, q.y, FRONT)
			kit.flush_screw(at, Vector3.BACK, 0.031, Color("a39d94").darkened(kit.rand(0.0, 0.12)), Vector3(0.88, 0.47, 0.24), 0.5)
			kit.stain(at, 0.052, 0.45)
		# brown haze beside the posts
		kit.line(Vector3(END.x * s, 0.07, FRONT), Vector3(END.x * s, 2.90, FRONT), Vector3.BACK, Color(RUST, 0.55), 0.003, 0.34, 0.085)
	kit.line(Vector3(-END.x, STEP, FRONT), Vector3(END.x, STEP, FRONT), Vector3.BACK, Color(RUST, 0.80), 0.004, 0.42, 0.060)
	var way := _arch(OUTER)
	for k in way.size() - 1:
		kit.line(_at(way[k], FRONT), _at(way[k + 1], FRONT), Vector3.BACK, Color(RUST, 0.85), 0.004, 0.48, 0.034)
	var slot := PackedVector3Array([_at(SLOT[0] * Vector2(-1.0, 1.0), FRONT), _at(SLOT[0], FRONT), _at(SLOT[1], FRONT), _at(SLOT[1] * Vector2(-1.0, 1.0), FRONT), _at(SLOT[0] * Vector2(-1.0, 1.0), FRONT)])
	kit.joints([slot], Vector3.BACK, Color("5a4a3e"), 0.005)
	# the gap under the door, and the track it runs in
	for z: float in [FACE + 0.006, 0.050]:
		kit.line(Vector3(-INNER[1].x, STEP + 0.002, z), Vector3(INNER[1].x, STEP + 0.002, z), Vector3.UP, Color("1a1716"), 0.014, 0.55, 0.040)
