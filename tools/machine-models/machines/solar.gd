extends RefCounted
## The solar panel: a sheet of dark cells in a grey frame with cast corners, tipped to the sun on a cast fork, on a steel post
## that stands in a cream eight-sided case on four orange feet. Its shape is measured off the approved picture, with even cells
## and a bracket that carries the panel where the picture hides it.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
## The picture's units in metres.
const SCALE := 1.3

const CREAM := Color("d9d0be")
const ORANGE := Color("ad4d13")
const FRAME := Color("5b5b59")
const CASTING := Color("4d4c49")
const STEEL := Color("c6c6c3")
const IRON := Color("e8e4de")
const DARK := Color("3f4245")
const GAP_TONE := Color("1b1a19")
const SHEET_WHITE := Color("d9e4ea")

## The case: half its width, where its upright faces begin and end, and how far those reach along it.
const HALF := 0.419
const LOW := 0.215
const HIGH := 0.455
const REACH := 0.315
const CUT_LOW := 0.284
const CUT_HIGH := 0.397
const REACH_LOW := 0.235
const REACH_HIGH := 0.233
const SOLE := 0.115
const SOLE_HALF := 0.350
const SOLE_REACH := 0.188
const BROW := 0.526
const BROW_HALF := 0.322
const BROW_REACH := 0.230
const LID := 0.559
const RECESS := 0.020
## The post and what it carries.
const POST := 0.054
const POST_TOP := 1.248
const PIN := Vector3(0.0, 1.372, 0.0)
const PANEL := Vector3(0.0, 1.900, 0.066)
const TILT := 27.3
## The panel: from its middle to the middle of its corner blocks.
const SPAN := Vector2(0.674, 0.579)
const CELLS := Vector2i(4, 8)


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.push(Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO))
	_feet(kit)
	_case(kit)
	_lid(kit)
	_post(kit)
	_fork(kit)
	kit.push(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(TILT)), PANEL))
	_panel(kit)
	_back(kit)
	for side: float in [-1.0, 1.0]:
		_brace(kit, side)
	kit.pop()
	kit.piles(PackedVector2Array([Vector2(-0.31, 0.31), Vector2(0.31, 0.31), Vector2(0.31, -0.31), Vector2(-0.31, -0.31)]), 0.036, 0.62)
	kit.pop()


# The way onto a side of the case that looks along `angle`: x runs across it, y out of it and z down it, from its foot on the ground.
static func _on(angle: float, away: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(sin(angle), 0.0, cos(angle)) * away)


# The way onto a corner between two sides: x runs across it, z outward on the level.
static func _corner(k: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.25 + PI * 0.5 * k), Vector3.ZERO)


# --- what it stands on ---

static func _feet(kit: Kit) -> void:
	for k in 4:
		kit.push(_corner(k))
		kit.use(Stuff.PAINT, ORANGE.darkened(kit.rand(0.0, 0.05)), 0.24, 0.52)
		var rings: Array[PackedVector2Array] = []
		for q: Array in [[0.048, 0.080, 0.375, 0.500, 0.540], [0.054, 0.086, 0.370, 0.508, 0.550], [0.040, 0.110, 0.350, 0.520, 0.590], [0.056, 0.074, 0.375, 0.490, 0.528], [0.044, 0.058, 0.392, 0.478, 0.508]]:
			rings.append(PackedVector2Array([Vector2(-q[0], q[4]), Vector2(q[0], q[4]), Vector2(q[1], q[3]), Vector2(q[1], q[2]), Vector2(-q[1], q[2]), Vector2(-q[1], q[3])]))
		kit.tiers(rings, [0.0, 0.014, 0.142, 0.224, 0.240], 3, 0.010, 1.0)
		for q: Array in [[Vector3(0.0, 0.02, 0.545), 0.10], [Vector3(0.05, 0.10, 0.55), 0.07], [Vector3(-0.07, 0.17, 0.52), 0.06]]:
			kit.stain(q[0], q[1], 0.28)
		kit.pop()
		var angle := PI * 0.5 * k
		var turn := Basis(Vector3.UP, angle)
		kit.use(Stuff.PAINT, ORANGE.darkened(0.04), 0.19, 0.5)
		kit.block(turn * Vector3(0.0, 0.092, 0.382), Vector3(0.60, 0.056, 0.058), 0.007, 1.0, turn, [Vector3.LEFT, Vector3.RIGHT])
		kit.stain_along(turn * Vector3(-0.27, 0.12, 0.40), turn * Vector3(0.27, 0.12, 0.40), 0.05, 0.22)


# --- the case ---

static func _octagon(at: Vector2, half: Vector2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(-half.x + cut, -half.y), at + Vector2(half.x - cut, -half.y), at + Vector2(half.x, -half.y + cut), at + Vector2(half.x, half.y - cut),
		at + Vector2(half.x - cut, half.y), at + Vector2(-half.x + cut, half.y), at + Vector2(-half.x, half.y - cut), at + Vector2(-half.x, -half.y + cut)])


static func _case(kit: Kit) -> void:
	kit.use(Stuff.PAINT, CREAM, 0.05)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var whole := PackedVector2Array([Vector2(-REACH_LOW, LOW), Vector2(REACH_LOW, LOW), Vector2(REACH, CUT_LOW), Vector2(REACH, CUT_HIGH), Vector2(REACH_HIGH, HIGH), Vector2(-REACH_HIGH, HIGH),
		Vector2(-REACH, CUT_HIGH), Vector2(-REACH, CUT_LOW)])
	const PARTING := 0.122
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k)
		var out := turn * Vector3.BACK
		var at := func(p: Vector2, deep := 0.0) -> Vector3: return turn * Vector3(p.x, p.y, HALF - deep)
		var windows: Array[Array] = []
		if k == 0:
			windows = [[PackedVector2Array([Vector2(-REACH_LOW, LOW), Vector2(0.07, LOW), Vector2(PARTING, 0.262), Vector2(PARTING, 0.402), Vector2(0.07, HIGH), Vector2(-REACH_HIGH, HIGH), Vector2(-REACH, CUT_HIGH),
				Vector2(-REACH, CUT_LOW)]), Vector2(-0.078, 0.327), Vector2(0.186, 0.106), 0.042],
				[PackedVector2Array([Vector2(0.158, LOW), Vector2(REACH_LOW, LOW), Vector2(REACH, CUT_LOW), Vector2(REACH, CUT_HIGH), Vector2(REACH_HIGH, HIGH), Vector2(0.158, HIGH), Vector2(PARTING, 0.402), Vector2(PARTING, 0.262)]),
				Vector2(0.190, 0.327), Vector2(0.056, 0.106), 0.034]]
			for corner: Array in [[Vector2(0.07, LOW), Vector2(0.158, LOW), Vector2(PARTING, 0.262)], [Vector2(0.07, HIGH), Vector2(0.158, HIGH), Vector2(PARTING, 0.402)]]:
				faces.append(PackedVector3Array([at.call(corner[0]), at.call(corner[1]), at.call(corner[2])]))
				outs.append(out)
		elif k == 3:
			windows = [[whole, Vector2(0.040, 0.327), Vector2(0.250, 0.106), 0.042]]
		else:
			var face := PackedVector3Array()
			for p in whole:
				face.append(at.call(p))
			faces.append(face)
			outs.append(out)
		for w in windows:
			var round_it: PackedVector2Array = w[0]
			var rim := _octagon(w[1], w[2], w[3])
			var floor_of := _octagon(w[1], (w[2] as Vector2) - Vector2.ONE * 0.017, float(w[3]) - 0.006)
			for j in 8:
				var j2 := (j + 1) % 8
				faces.append(PackedVector3Array([at.call(round_it[j]), at.call(round_it[j2]), at.call(rim[j2]), at.call(rim[j])]))
				outs.append(out)
				faces.append(PackedVector3Array([at.call(rim[j]), at.call(rim[j2]), at.call(floor_of[j2], RECESS), at.call(floor_of[j], RECESS)]))
				var middle: Vector2 = w[1]
				var inward := middle - (rim[j] + rim[j2]) * 0.5
				outs.append(turn * Vector3(inward.x, inward.y, inward.length() * 0.5))
		faces.append(PackedVector3Array([turn * Vector3(-REACH_LOW, LOW, HALF), turn * Vector3(REACH_LOW, LOW, HALF), turn * Vector3(SOLE_REACH, SOLE, SOLE_HALF), turn * Vector3(-SOLE_REACH, SOLE, SOLE_HALF)]))
		outs.append(out + Vector3.DOWN)
		faces.append(PackedVector3Array([turn * Vector3(-REACH_HIGH, HIGH, HALF), turn * Vector3(REACH_HIGH, HIGH, HALF), turn * Vector3(BROW_REACH, BROW, BROW_HALF), turn * Vector3(-BROW_REACH, BROW, BROW_HALF)]))
		outs.append(out + Vector3.UP)
		var aside := (out + turn * Vector3.RIGHT).normalized()
		faces.append(PackedVector3Array([turn * Vector3(REACH, CUT_LOW, HALF), turn * Vector3(HALF, CUT_LOW, REACH), turn * Vector3(HALF, CUT_HIGH, REACH), turn * Vector3(REACH, CUT_HIGH, HALF)]))
		outs.append(aside)
		faces.append(PackedVector3Array([turn * Vector3(REACH_LOW, LOW, HALF), turn * Vector3(REACH, CUT_LOW, HALF), turn * Vector3(HALF, CUT_LOW, REACH), turn * Vector3(HALF, LOW, REACH_LOW),
			turn * Vector3(SOLE_HALF, SOLE, SOLE_REACH), turn * Vector3(SOLE_REACH, SOLE, SOLE_HALF)]))
		outs.append(aside + Vector3.DOWN)
		faces.append(PackedVector3Array([turn * Vector3(REACH, CUT_HIGH, HALF), turn * Vector3(HALF, CUT_HIGH, REACH), turn * Vector3(HALF, HIGH, REACH_HIGH), turn * Vector3(BROW_HALF, BROW, BROW_REACH),
			turn * Vector3(BROW_REACH, BROW, BROW_HALF), turn * Vector3(REACH_HIGH, HIGH, HALF)]))
		outs.append(aside + Vector3.UP)
	kit.solid(faces, 0.008, 0.9, outs)
	kit.use(Stuff.PAINT, DARK, 0.4)
	kit.plane(Kit.round_the(Kit.oct(SOLE_HALF * 2.0, SOLE_HALF * 2.0, SOLE_HALF - SOLE_REACH), SOLE).slice(1), Vector3.DOWN)
	_sockets(kit)
	_plain_sides(kit)
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k)
		var aside := Basis(Vector3.UP, PI * 0.5 * k + PI * 0.25)
		# dust lies on the brow and the ledges, and rain of dust runs down the corners
		kit.stain(aside * Vector3(0.02, 0.43, 0.49), 0.085, 0.42)
		kit.stain(aside * Vector3(kit.rand(-0.05, 0.05), 0.25, 0.505), 0.07, 0.34)
		kit.stain(turn * Vector3(kit.rand(-0.1, 0.1), 0.48, 0.39), 0.06, 0.28)
		kit.stain_along(turn * Vector3(-0.22, LOW, HALF), turn * Vector3(0.22, LOW, HALF), 0.035, 0.3)
		kit.use(Stuff.CAST, IRON, 0.3)
		var up := (turn * Vector3(0.0, HALF - BROW_HALF, BROW - HIGH)).normalized()
		for x: float in [-0.188, 0.188]:
			kit.screw(turn * Vector3(x, lerpf(HIGH, BROW, 0.62), lerpf(HALF, BROW_HALF, 0.62)), up, 0.0115, 0.5)


# The dark floors of the two windows with their sockets, and the three lamps.
static func _sockets(kit: Kit) -> void:
	for q: Array in [[0.0, Vector2(-0.078, 0.327), Vector2(0.186, 0.106), 0.042, [-0.158, 0.004]], [-PI * 0.5, Vector2(0.040, 0.327), Vector2(0.250, 0.106), 0.042, [-0.060, 0.140]]]:
		kit.push(_on(q[0], HALF - RECESS))
		var middle: Vector2 = q[1]
		var half: Vector2 = q[2]
		_floor_plate(kit, middle, half - Vector2.ONE * 0.015, float(q[3]) - 0.005)
		for x: float in q[4]:
			_socket(kit, Vector3(x, 0.0, -0.331))
		kit.use(Stuff.CAST, IRON, 0.3)
		for x: float in [middle.x - half.x - 0.022, middle.x + half.x + 0.022]:
			if absf(x) < 0.30:
				kit.screw(Vector3(x, RECESS, -0.300), Vector3.UP, 0.0105, 0.5)
		kit.pop()
	kit.push(_on(0.0, HALF - RECESS))
	_floor_plate(kit, Vector2(0.190, 0.327), Vector2(0.041, 0.091), 0.027)
	for q: Array in [[0.388, ""], [0.327, "d8b409"], [0.266, "1656c8"]]:
		var at := Vector3(0.190, 0.004, -float(q[0]))
		kit.use(Stuff.STEEL, STEEL.darkened(0.3), 0.2)
		kit.drum(at + Vector3.DOWN * 0.004, Vector3.UP, 0.0255, 0.006, 0.0015, 0.5, 16)
		if q[1] == "":
			kit.signal_lamp("power", "lamp", at, Vector3(0.0225, 0.019, 0.0225))
			continue
		kit.use(Stuff.RUBBER, Color(q[1]), 0.0, 0.95)
		kit.light(0.12, 0.2)
		kit.ball(at, Vector3(0.0225, 0.019, 0.0225), 14, 7)
	kit.use(Stuff.CAST, IRON, 0.3)
	for q: Vector2 in [Vector2(0.130, 0.438), Vector2(0.130, 0.216 + 0.006), Vector2(0.272, 0.327)]:
		kit.screw(Vector3(q.x, RECESS, -q.y), Vector3.UP, 0.0105, 0.5)
	kit.stain(Vector3(0.09, RECESS, -0.235), 0.06, 0.6)
	kit.pop()


static func _floor_plate(kit: Kit, middle: Vector2, half: Vector2, cut: float) -> void:
	kit.use(Stuff.PAINT, DARK, 0.12, 0.42)
	var plate := PackedVector3Array()
	for p in _octagon(middle, half, cut):
		plate.append(Vector3(p.x, 0.0004, -p.y))
	kit.plane(plate, Vector3.UP)


# A cable socket: an eight-sided cast sleeve round a dark well with the contacts in it.
static func _socket(kit: Kit, at: Vector3) -> void:
	kit.push(Transform3D(Basis(Vector3.UP, PI / 8.0), at))
	kit.use(Stuff.BRUSHED, Color("d3cfc8"), 0.02, 0.46)
	var rings: Array[PackedVector2Array] = []
	for r: float in [0.064, 0.061, 0.060, 0.0555, 0.0445, 0.0425]:
		rings.append(Kit.ngon(8, r))
	kit.tiers(rings, [0.0, 0.004, 0.036, 0.0405, 0.0405, 0.016], 0, 0.0025)
	kit.use(Stuff.RUBBER, Color("191919"), 0.0, 0.4)
	kit.spin(PackedVector2Array([Vector2(0.043, 0.016), Vector2(0.0, 0.016)]), 0.002, 0.0, 16)
	kit.use(Stuff.PAINT, Color("9a9a98"), 0.0, 0.55)
	kit.drum(Vector3(0.0, 0.016, 0.0), Vector3.UP, 0.031, 0.019, 0.003, 0.6, 18)
	kit.pop()
	kit.use(Stuff.RUBBER, Color("121212"), 0.0, 0.4)
	kit.small()
	for x: float in [-0.012, 0.012]:
		kit.block(at + Vector3(x, 0.0352, 0.0), Vector3(0.0060, 0.0012, 0.0170), 0.0004, 0.0)
	for z: float in [-0.027, 0.027]:
		kit.block(at + Vector3(0.0, 0.0350, z), Vector3(0.0120, 0.0016, 0.0090), 0.0004, 0.0)
	kit.end_small()
	kit.stain(at + Vector3(0.0, 0.0, 0.065), 0.045, 0.2)


# The two sides the picture does not show: a bolted hatch with its plate, and one with louvres.
static func _plain_sides(kit: Kit) -> void:
	for q: Array in [[PI * 0.5, false], [PI, true]]:
		kit.push(_on(q[0], HALF))
		kit.use(Stuff.PAINT, CREAM.darkened(0.03), 0.06)
		kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.333)))
		kit.tiers([Kit.oct(0.460, 0.190, 0.034), Kit.oct(0.460, 0.190, 0.034), Kit.oct(0.446, 0.176, 0.030)], [0.0, 0.008, 0.012], 1, 0.004)
		kit.use(Stuff.CAST, IRON, 0.3)
		for x: float in [-0.206, 0.206]:
			for z: float in [-0.052, 0.052]:
				kit.screw(Vector3(x, 0.012, z), Vector3.UP, 0.0100, 0.5)
		if q[1]:
			kit.fine(0.005)
			kit.use(Stuff.PAINT, GAP_TONE, 0.0)
			kit.plane(PackedVector3Array([Vector3(-0.150, 0.0126, -0.062), Vector3(0.150, 0.0126, -0.062), Vector3(0.150, 0.0126, 0.062), Vector3(-0.150, 0.0126, 0.062)]), Vector3.UP)
			kit.use(Stuff.PAINT, DARK.lightened(0.05), 0.2)
			for k in 5:
				kit.block(Vector3(0.0, 0.0175, -0.046 + 0.023 * k), Vector3(0.300, 0.003, 0.021), 0.001, 0.8, Basis(Vector3.RIGHT, -0.5), [Vector3.LEFT, Vector3.RIGHT])
			kit.far_off()
			kit.slats(PackedVector3Array([Vector3(-0.150, 0.0180, -0.0552), Vector3(0.150, 0.0180, -0.0552), Vector3(0.150, 0.0180, 0.0552), Vector3(-0.150, 0.0180, 0.0552)]), Vector3.UP, Vector3.BACK, 0.023, 0.80, -0.0552, DARK.lightened(0.05))
			kit.end_fine()
		else:
			kit.mark("volts", Vector3(-0.120, 0.0125, 0.0), Vector3.UP, 0.090, Vector3.FORWARD)
			kit.use(Stuff.SHEET, Color("8a8680"), 0.4)
			kit.block(Vector3(0.060, 0.0135, 0.0), Vector3(0.132, 0.003, 0.092), 0.001, 0.4)
			kit.mark("plate_solar", Vector3(0.060, 0.0155, 0.0), Vector3.UP, 0.124, Vector3.FORWARD)
		kit.pop()
		kit.pop()


# --- the lid ---

static func _lid(kit: Kit) -> void:
	kit.use(Stuff.PAINT, CREAM.lightened(0.02), 0.05)
	kit.tiers([Kit.oct(0.652, 0.652, 0.094), Kit.oct(0.652, 0.652, 0.094), Kit.oct(0.640, 0.640, 0.090), Kit.oct(0.494, 0.494, 0.054)], [BROW - 0.006, BROW + 0.004, BROW + 0.009, LID - 0.012], 1, 0.007)
	kit.tiers([Kit.oct(0.486, 0.486, 0.050), Kit.oct(0.486, 0.486, 0.050), Kit.oct(0.478, 0.478, 0.048)], [LID - 0.014, LID - 0.004, LID], 1, 0.004)
	kit.use(Stuff.CAST, IRON, 0.3)
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k)
		kit.screw(turn * Vector3(0.196, LID, 0.196), Vector3.UP, 0.0115, 0.5)
		kit.stain(turn * Vector3(kit.rand(-0.16, 0.16), LID, 0.17), 0.07, 0.25)
	# the lid's flaps over the case's corners, and the orange bead all round it
	var trim := PackedVector3Array()
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k)
		var aside := Basis(Vector3.UP, PI * 0.5 * k + PI * 0.25)
		var steep := sqrt(0.5)
		var way := Transform3D(aside * Basis(Vector3.RIGHT, Vector3(0.0, steep, steep), Vector3(0.0, -steep, steep)), aside * Vector3(0.0, 0.4805, 0.4355))
		kit.push(way)
		kit.use(Stuff.PAINT, CREAM.lightened(0.02), 0.05)
		kit.prism(PackedVector2Array([Vector2(-0.060, 0.0), Vector2(0.060, 0.0), Vector2(0.074, -0.014), Vector2(0.066, -0.070), Vector2(-0.066, -0.070), Vector2(-0.074, -0.014)]), -0.004, 0.012, 1, 0.006)
		kit.pop()
		trim.append_array([turn * Vector3(-0.226, BROW + 0.004, BROW_HALF + 0.007), turn * Vector3(0.226, BROW + 0.004, BROW_HALF + 0.007)])
		for p: Vector2 in [Vector2(-0.079, -0.050), Vector2(-0.082, -0.012), Vector2(-0.064, 0.007), Vector2(0.064, 0.007), Vector2(0.082, -0.012), Vector2(0.079, -0.050)]:
			trim.append(way * Vector3(p.x, 0.005, p.y))
	trim.append(trim[0])
	var rounded := Kit.bend(trim, 0.012, 3)
	kit.use(Stuff.PAINT, ORANGE.lightened(0.05), 0.08, 0.6)
	kit.tube(rounded, 0.0108, 8, 0.0, 0, true)


# --- the post and its head ---

static func _post(kit: Kit) -> void:
	kit.turned = true
	kit.use(Stuff.BRUSHED, STEEL, 0.32, 0.52)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, LID, 0.0)))
	kit.spin(PackedVector2Array([Vector2(0.143, 0.0), Vector2(0.143, 0.020), Vector2(0.137, 0.026), Vector2(0.082, 0.028), Vector2(0.075, 0.034), Vector2(0.073, 0.044), Vector2(0.073, 0.112), Vector2(0.069, 0.117), Vector2(POST, 0.117)]), 0.004, 1.0, 40)
	kit.pop()
	kit.spin(PackedVector2Array([Vector2(POST, LID + 0.110), Vector2(POST, POST_TOP + 0.004)]), 0.003, 0.8, 32)
	kit.turned = false
	kit.use(Stuff.CAST, IRON.darkened(0.15), 0.35)
	for k in 4:
		var way := Vector3(sin(PI * 0.25 + PI * 0.5 * k), 0.0, cos(PI * 0.25 + PI * 0.5 * k))
		kit.screw(way * 0.110 + Vector3.UP * (LID + 0.026), Vector3.UP, 0.0120, 0.8)
	var grub := Basis(Vector3.UP, 0.30) * Vector3.BACK
	kit.use(Stuff.RUBBER, Color("1c1b1a"), 0.0, 0.4)
	kit.drum(grub * 0.0715 + Vector3.UP * (LID + 0.082), grub, 0.0105, 0.0022, 0.0005, 0.0, 14)
	kit.stain_along(Vector3(0.0, LID + 0.004, 0.0), Vector3(0.0, LID + 0.02, 0.0), 0.19, 0.30)


static func _fork(kit: Kit) -> void:
	kit.use(Stuff.PAINT, CASTING, 0.10, 0.52)
	# the head: a cast foot on the post and the lug the pin goes through
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, POST_TOP, 0.0)))
	kit.tiers([Kit.oct(0.150, 0.150, 0.034), Kit.oct(0.166, 0.166, 0.038), Kit.oct(0.166, 0.166, 0.038), Kit.oct(0.150, 0.150, 0.034)], [-0.006, 0.004, 0.036, 0.046], 3, 0.005)
	kit.pop()
	var lug := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.066, POST_TOP + 0.040), Vector2(0.066, POST_TOP + 0.040), Vector2(0.060, PIN.y - 0.020), Vector2(0.056, PIN.y + 0.030), Vector2(0.030, PIN.y + 0.056), Vector2(-0.030, PIN.y + 0.056), Vector2(-0.056, PIN.y + 0.030),
			Vector2(-0.060, PIN.y - 0.020)]:
		lug.append(p)
	_plate_across(kit, lug, -0.036, 0.036, 0.007)
	# the two cheeks: eight-sided round the pin, broad where they meet the rails under the panel
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(TILT))
	var foot := func(along: float) -> Vector2:
		var p := PANEL + tilt * Vector3(0.0, -0.066, along)
		return Vector2(p.z, p.y)
	for side: float in [-1.0, 1.0]:
		var cheek := PackedVector2Array([Vector2(-0.040, PIN.y - 0.082), Vector2(0.040, PIN.y - 0.082), Vector2(0.082, PIN.y - 0.040), Vector2(0.086, PIN.y + 0.050), foot.call(0.190), foot.call(-0.190), Vector2(-0.084, PIN.y + 0.050),
			Vector2(-0.082, PIN.y - 0.040)])
		_plate_across(kit, cheek, side * 0.057 - 0.0125, side * 0.057 + 0.0125, 0.006)
		kit.use(Stuff.PAINT, CASTING.lightened(0.16), 0.10, 0.56)
		var out := Vector3.RIGHT * side
		kit.drum(PIN + out * 0.0695, out, 0.058, 0.007, 0.002, 1.0, 22)
		kit.nut(PIN + out * 0.0765, out, 0.046, 0.030)
		kit.bolt(Vector3(side * 0.0695, 1.620, 0.085), out, 0.017, 0.6)
		kit.bolt(Vector3(side * 0.0695, 1.690, -0.060), out, 0.017, 0.6)
		kit.use(Stuff.PAINT, CASTING, 0.10, 0.52)
	# what holds the cheeks apart
	kit.drum(Vector3(-0.050, 1.620, 0.085), Vector3.RIGHT, 0.017, 0.100, 0.002, 0.3, 12, 0)
	kit.drum(Vector3(-0.050, 1.690, -0.060), Vector3.RIGHT, 0.017, 0.100, 0.002, 0.3, 12, 0)
	kit.stain(PIN, 0.10, 0.2)


# A plate with the outline `points` (z, y), from `x0` to `x1` across.
static func _plate_across(kit: Kit, points: PackedVector2Array, x0: float, x1: float, lip: float) -> void:
	kit.push(Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0)), Vector3.ZERO))
	kit.prism(points, x0, x1, 3, lip)
	kit.pop()


# --- the panel; x across it, y out of its face, z down it ---

static func _panel(kit: Kit) -> void:
	var outer := Kit.rect((SPAN.x + 0.020) * 2.0, (SPAN.y + 0.020) * 2.0)
	var inner := Kit.rect((SPAN.x - 0.018) * 2.0, (SPAN.y - 0.018) * 2.0)
	kit.use(Stuff.PAINT, FRAME, 0.10, 0.55)
	kit.frame(outer, inner, -0.040, 0.020, 3, 0.005, 1.0)
	var ledge := Kit.rect((SPAN.x + 0.026) * 2.0, (SPAN.y + 0.026) * 2.0)
	kit.frame(ledge, outer, -0.040, -0.030, 3, 0.003, 1.0)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_block_at(kit, Vector3(SPAN.x * x, 0.0, SPAN.y * z), Vector2(x, z))
	# the sheet behind the glass, then the cells on it
	kit.detail(0.35)
	kit.use(Stuff.MARKS_B, SHEET_WHITE, 0.0, 0.92)
	var w := SPAN.x - 0.016
	var d := SPAN.y - 0.016
	kit.panel_mark("blank", Vector3(0.0, 0.010, 0.0), Vector3.UP, Vector2(w, d) * 2.0, Vector3.FORWARD)
	var field := Vector2(w - 0.030, d - 0.030)
	var each := Vector2(field.x * 2.0 / CELLS.x, field.y * 2.0 / CELLS.y)
	for i in CELLS.x:
		for j in CELLS.y:
			kit.use(Stuff.MARKS_B, Color.WHITE.darkened(kit.rand(0.0, 0.10)), 0.0, 0.92)
			kit.panel_mark("cell_mono", Vector3(-field.x + each.x * (i + 0.5), 0.0106, -field.y + each.y * (j + 0.5)), Vector3.UP, each, Vector3.FORWARD)
	kit.detail(1.0)
	kit.drift(Vector3(-w, 0.012, d), Vector3(w, 0.012, d), 0.22, 1.0)
	kit.drift(Vector3(-w, 0.012, -d), Vector3(-w + 0.10, 0.012, -d), 0.17, 0.8)
	kit.drift(Vector3(-w, 0.012, -d), Vector3(-w, 0.012, d), 0.045, 0.7)


# A cast corner of the frame, its outer edges cut, held by one screw.
static func _block_at(kit: Kit, at: Vector3, way: Vector2) -> void:
	kit.push(Transform3D(Basis.from_scale(Vector3(way.x, 1.0, way.y)), at))
	kit.use(Stuff.PAINT, FRAME.lightened(0.04), 0.14, 0.5)
	var plan := PackedVector2Array([Vector2(-0.050, -0.050), Vector2(0.030, -0.050), Vector2(0.054, -0.026), Vector2(0.054, 0.028), Vector2(0.028, 0.054), Vector2(-0.026, 0.054), Vector2(-0.050, 0.030)])
	var low := PackedVector2Array()
	for p in plan:
		low.append(p * 0.86)
	kit.tiers([low, plan, plan, low], [-0.062, -0.044, 0.022, 0.034], 3, 0.005)
	kit.use(Stuff.CAST, IRON, 0.3)
	kit.pop()
	kit.screw(at + Vector3(0.0, 0.034, 0.0), Vector3.UP, 0.0130, 0.4)


# What is under the panel: its backing, two rails the bracket holds, and the box the cells are wired to.
static func _back(kit: Kit) -> void:
	kit.detail(0.4)
	kit.use(Stuff.PAINT, Color("b9bab8"), 0.0, 0.5)
	kit.clean(0.3)
	var w := SPAN.x - 0.016
	var d := SPAN.y - 0.016
	kit.plane(PackedVector3Array([Vector3(-w, -0.004, -d), Vector3(w, -0.004, -d), Vector3(w, -0.004, d), Vector3(-w, -0.004, d)]), Vector3.DOWN)
	kit.detail(1.0)
	kit.use(Stuff.PAINT, FRAME.darkened(0.15), 0.12, 0.5)
	for z: float in [-0.180, 0.180]:
		kit.block(Vector3(0.0, -0.053, z), Vector3((SPAN.x + 0.010) * 2.0, 0.030, 0.052), 0.004)
		for x: float in [-0.50, 0.50]:
			kit.bolt(Vector3(x, -0.068, z), Vector3.DOWN, 0.012, 0.3)
	kit.use(Stuff.RUBBER, Color("202122"), 0.0, 0.5)
	kit.block(Vector3(0.0, -0.022, -0.380), Vector3(0.200, 0.036, 0.130), 0.006, 0.3)
	kit.tube(Kit.hang(Vector3(0.060, -0.030, -0.315), Vector3(0.0, -0.02, 0.10), Vector3(0.090, -0.250, -0.020), Vector3(0.0, 0.10, -0.06), 0.02, 14), 0.008, 7)
	kit.tube(Kit.hang(Vector3(0.090, -0.250, -0.020), Vector3(0.0, -0.10, 0.06), Vector3(0.075, -0.500, 0.200), Vector3(0.02, 0.12, -0.02), 0.0, 14), 0.008, 7)


# The bent tube that stiffens a long side of the frame, and the short strut in its middle.
static func _brace(kit: Kit, side: float) -> void:
	var x := (SPAN.x + 0.004) * side
	kit.use(Stuff.PAINT, FRAME.darkened(0.10), 0.12, 0.5)
	var path := Kit.bend(PackedVector3Array([Vector3(x, -0.030, -0.500), Vector3(x, -0.075, -0.455), Vector3(x, -0.170, -0.060), Vector3(x, -0.170, 0.090), Vector3(x, -0.095, 0.400), Vector3(x, -0.045, 0.530)]), 0.05, 4)
	kit.tube(path, 0.0205, 12)
	kit.block(Vector3(x, -0.095, 0.015), Vector3(0.026, 0.120, 0.052), 0.004)
