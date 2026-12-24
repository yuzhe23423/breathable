extends RefCounted
## The battery bank: a chipped cream case with two orange belts on a heavy dark foot. A channel down its front holds the charge
## bar and the status lamp; on top two dark posts stand in a tray, with nine cooling slats behind them. Measured off the
## approved picture, squared up where the picture leans.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
## The picture's units in metres.
const SCALE := 1.06

const CREAM := Color("ddd5c4")
const ORANGE := Color("b8510d")
const DARK := Color("35373a")
const POST := Color("6f7175")
const FOOT := Color("6a6a68")
const IRON := Color("8d8b87")
const GAP_TONE := Color("171615")
const CYAN := Color("0cc3da")

const HALF := Vector2(0.650, 0.729)
const CUT := 0.139
## Heights: the foot, the case's belts, where its brow begins and where its top lies.
const FOOT_TOP := 0.209
const LOW := 0.285
const BELTS: Array[Vector2] = [Vector2(0.396, 0.482), Vector2(0.829, 0.915)]
const GAP := 0.0035
const BROW := 1.019
const TOP := 1.118
const INSET := 0.088
const TOP_CUT := 0.109
## The channel in the front: its rim on the upright face and up the brow, and its floor.
const CHANNEL_LEFT := -0.325
const CHANNEL_RIGHT := 0.040
const DEEP := 0.050
const NOTCH := 0.39
const TRAY := 1.056
const POSTS: Array[float] = [-0.112, 0.238]


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.push(Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO))
	_foot(kit)
	_case(kit)
	_channel(kit)
	_top(kit)
	_posts(kit)
	_slats(kit)
	_fixings(kit)
	kit.piles(PackedVector2Array([Vector2(-0.48, 0.56), Vector2(0.48, 0.56), Vector2(0.48, -0.56), Vector2(-0.48, -0.56)]), 0.045, 0.76)
	kit.pop()


static func _oct(inset: float, cut: float) -> PackedVector2Array:
	return Kit.oct((HALF.x - inset) * 2.0, (HALF.y - inset) * 2.0, cut)


static func _foot(kit: Kit) -> void:
	kit.use(Stuff.PAINT, FOOT, 0.12, 0.44)
	kit.clean(0.4)
	kit.tiers([_oct(0.040, 0.125), _oct(0.030, 0.128), _oct(-0.008, 0.136), _oct(-0.008, 0.136), _oct(0.004, 0.131), _oct(0.050, 0.115)], [0.0, 0.010, 0.066, FOOT_TOP - 0.010, FOOT_TOP, FOOT_TOP], 3, 0.009)
	kit.use(Stuff.RUBBER, Color("26272a"), 0.1, 0.45)
	kit.tiers([_oct(0.016, 0.130), _oct(0.010, 0.132), _oct(0.010, 0.132), _oct(0.018, 0.129)], [FOOT_TOP - 0.004, FOOT_TOP + 0.010, FOOT_TOP + 0.030, FOOT_TOP + 0.040], 1, 0.006, 0.0)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.prism(_oct(0.062, 0.116), FOOT_TOP + 0.030, LOW + 0.02, 0, 0.002, 0.0)
	for k in 4:
		var side := Vector3(sin(PI * 0.5 * k), 0.0, cos(PI * 0.5 * k))
		var along := Vector3(side.z, 0.0, -side.x)
		var away := (HALF.y if k % 2 == 0 else HALF.x)
		var wide := (HALF.x if k % 2 == 0 else HALF.y) - CUT
		kit.stain_along(side * away - along * wide + Vector3.UP * (FOOT_TOP + 0.03), side * away + along * wide + Vector3.UP * (FOOT_TOP + 0.034), 0.040, 0.60)


# --- the case ---

# One height of the case, from `y0` to `y1`: all eight sides, the front only beside its channel.
static func _band(kit: Kit, y0: float, y1: float, inset: float, lip: float) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var plan := _oct(inset, CUT)
	for k in 8:
		var a := plan[k]
		var b := plan[(k + 1) % 8]
		var out := Vector3(b.y - a.y, 0.0, a.x - b.x)
		out *= signf(out.dot(Vector3(a.x + b.x, 0.0, a.y + b.y)))
		var spans: Array[Vector2] = [Vector2(0.0, 1.0)]
		if k == 0:
			spans = [Vector2(0.0, (CHANNEL_LEFT - a.x) / (b.x - a.x)), Vector2((CHANNEL_RIGHT - a.x) / (b.x - a.x), 1.0)]
		for s in spans:
			var p := a.lerp(b, s.x)
			var q := a.lerp(b, s.y)
			faces.append(PackedVector3Array([Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y)]))
			outs.append(out)
			# the thickness that shows in the gaps between the pieces
			for y: float in [y0, y1]:
				var r := p.move_toward(Vector2.ZERO, 0.016)
				var t := q.move_toward(Vector2.ZERO, 0.016)
				faces.append(PackedVector3Array([Vector3(p.x, y, p.y), Vector3(q.x, y, q.y), Vector3(t.x, y, t.y), Vector3(r.x, y, r.y)]))
				outs.append(Vector3.UP if y == y1 else Vector3.DOWN)
	kit.solid(faces, lip, 1.0, outs)


static func _case(kit: Kit) -> void:
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	var core := _oct(0.010, CUT)
	for k in 8:
		if k > 0:
			kit.plane(PackedVector3Array([Vector3(core[k].x, LOW + 0.01, core[k].y), Vector3(core[(k + 1) % 8].x, LOW + 0.01, core[(k + 1) % 8].y), Vector3(core[(k + 1) % 8].x, BROW, core[(k + 1) % 8].y),
				Vector3(core[k].x, BROW, core[k].y)]), Vector3(core[k].x + core[(k + 1) % 8].x, 0.0, core[k].y + core[(k + 1) % 8].y))
	for s: Vector2 in [Vector2(-0.52, CHANNEL_LEFT - 0.004), Vector2(CHANNEL_RIGHT + 0.004, 0.52)]:
		kit.plane(PackedVector3Array([Vector3(s.x, LOW + 0.01, HALF.y - 0.010), Vector3(s.y, LOW + 0.01, HALF.y - 0.010), Vector3(s.y, BROW, HALF.y - 0.010), Vector3(s.x, BROW, HALF.y - 0.010)]), Vector3.BACK)
	kit.use(Stuff.PAINT, CREAM, 0.10)
	_band(kit, LOW - 0.022, LOW + 0.002, 0.014, 0.004)
	_band(kit, LOW + 0.003, BELTS[0].x - GAP, 0.0, 0.006)
	_band(kit, BELTS[0].y + GAP, BELTS[1].x - GAP, 0.0, 0.006)
	kit.use(Stuff.PAINT, ORANGE, 0.09, 0.55)
	for b in BELTS:
		_band(kit, b.x, b.y, 0.0015, 0.004)
	# the brow: the last upright strip, the slope over it, both open where the channel runs up, and the top round its two hollows
	kit.use(Stuff.PAINT, CREAM, 0.13)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var low := _oct(0.0, CUT)
	var high := _oct(INSET, TOP_CUT)
	var y := BELTS[1].y + GAP
	for k in range(1, 8):
		var k2 := (k + 1) % 8
		var out := Vector3(low[k].x + low[k2].x, 0.0, low[k].y + low[k2].y)
		if k % 2 == 1:
			out = Vector3(signf(out.x), 0.0, signf(out.z))
		elif absf(low[k].x - low[k2].x) < 0.001:
			out = Vector3(signf(out.x), 0.0, 0.0)
		else:
			out = Vector3(0.0, 0.0, signf(out.z))
		faces.append(PackedVector3Array([Vector3(low[k].x, y, low[k].y), Vector3(low[k2].x, y, low[k2].y), Vector3(low[k2].x, BROW, low[k2].y), Vector3(low[k].x, BROW, low[k].y)]))
		outs.append(out)
		faces.append(PackedVector3Array([Vector3(low[k].x, BROW, low[k].y), Vector3(low[k2].x, BROW, low[k2].y), Vector3(high[k2].x, TOP, high[k2].y), Vector3(high[k].x, TOP, high[k].y)]))
		outs.append(out + Vector3.UP)
	var up := func(x: float, t: float) -> Vector3: return Vector3(x, lerpf(BROW, TOP, t), HALF.y - INSET * t)
	var wide := HALF.x - CUT
	var top_wide := HALF.x - INSET - TOP_CUT
	for f: Array in [[Vector3(-wide, y, HALF.y), Vector3(CHANNEL_LEFT, y, HALF.y), Vector3(CHANNEL_LEFT, 0.940, HALF.y), Vector3(-wide, 0.940, HALF.y)],
			[Vector3(-wide, 0.940, HALF.y), Vector3(CHANNEL_LEFT, 0.940, HALF.y), Vector3(-0.229, BROW, HALF.y), Vector3(-wide, BROW, HALF.y)],
			[Vector3(CHANNEL_RIGHT, y, HALF.y), Vector3(wide, y, HALF.y), Vector3(wide, BROW, HALF.y), Vector3(-0.012, BROW, HALF.y), Vector3(-0.010, 1.005, HALF.y)]]:
		faces.append(PackedVector3Array(f))
		outs.append(Vector3.BACK)
	for f: Array in [[up.call(-wide, 0.0), up.call(-0.229, 0.0), up.call(-0.185, NOTCH), up.call(-0.185, 1.0), up.call(-top_wide, 1.0)], [up.call(-0.185, NOTCH), up.call(-0.016, NOTCH), up.call(-0.016, 1.0), up.call(-0.185, 1.0)],
			[up.call(-0.012, 0.0), up.call(wide, 0.0), up.call(top_wide, 1.0), up.call(-0.016, 1.0), up.call(-0.016, NOTCH)]]:
		faces.append(PackedVector3Array(f))
		outs.append(Vector3(0.0, 1.0, 1.0))
	_top_faces(faces, outs, high)
	kit.solid(faces, 0.008, 1.0, outs)


# The top as one plate with a tray for the posts in front and a bay for the slats behind.
static func _top_faces(faces: Array[PackedVector3Array], outs: PackedVector3Array, rim: PackedVector2Array) -> void:
	const PARTING := -0.182
	var at := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
	var loop := func(plan: PackedVector2Array, y: float) -> PackedVector3Array:
		var out := PackedVector3Array()
		for p in plan:
			out.append(at.call(p, y))
		return out
	# rim: 0, 1 front; 2, 3 right; 4, 5 back; 6, 7 left
	var tray := PackedVector2Array([Vector2(-0.275, 0.540), Vector2(0.400, 0.540), Vector2(0.466, 0.474), Vector2(0.466, -0.142), Vector2(0.456, -0.152), Vector2(-0.332, -0.152), Vector2(-0.342, -0.142), Vector2(-0.342, 0.474)])
	var tray_low := PackedVector2Array()
	for p in tray:
		tray_low.append((p - Vector2(0.062, 0.194)) * 0.972 + Vector2(0.062, 0.194))
	Kit.between(loop.call(PackedVector2Array([rim[0], rim[1], rim[2], Vector2(rim[2].x, -0.150), Vector2(rim[2].x, PARTING), Vector2(-rim[2].x, PARTING), Vector2(-rim[2].x, -0.150), rim[7]]), TOP), loop.call(tray, TOP), Vector3.UP, faces, outs)
	Kit.walls(loop.call(tray, TOP), loop.call(tray_low, TRAY), Vector3.UP, faces, outs)
	faces.append(loop.call(tray_low, TRAY))
	outs.append(Vector3.UP)
	var bay := PackedVector2Array([Vector2(-0.405, -0.214), Vector2(0.405, -0.214), Vector2(0.440, -0.249), Vector2(0.440, -0.486), Vector2(0.430, -0.496), Vector2(-0.430, -0.496), Vector2(-0.440, -0.486), Vector2(-0.440, -0.249)])
	Kit.between(loop.call(PackedVector2Array([Vector2(-rim[2].x, PARTING), Vector2(rim[2].x, PARTING), Vector2(rim[2].x, -0.260), rim[3], rim[4], rim[5], rim[6], Vector2(-rim[2].x, -0.260)]), TOP), loop.call(bay, TOP), Vector3.UP, faces, outs)
	Kit.walls(loop.call(bay, TOP), loop.call(bay, TRAY - 0.012), Vector3.UP, faces, outs)


# The channel in the front with the charge bar and the lamp.
static func _channel(kit: Kit) -> void:
	kit.use(Stuff.PAINT, CREAM.darkened(0.02), 0.05)
	var z := HALF.y
	var notch := Vector3(0.0, lerpf(BROW, TOP, NOTCH), z - INSET * NOTCH)
	var rim := PackedVector3Array([Vector3(CHANNEL_LEFT, LOW - 0.040, z), Vector3(CHANNEL_LEFT, 0.940, z), Vector3(-0.229, BROW, z), Vector3(-0.185, notch.y, notch.z), Vector3(-0.016, notch.y, notch.z), Vector3(-0.012, BROW, z), Vector3(-0.010, 1.005, z),
		Vector3(CHANNEL_RIGHT, 0.915, z), Vector3(CHANNEL_RIGHT, LOW - 0.040, z)])
	var deep := PackedVector3Array([Vector3(-0.297, LOW - 0.040, z - DEEP), Vector3(-0.297, 0.928, z - DEEP), Vector3(-0.219, 0.993, z - DEEP), Vector3(-0.178, 1.028, z - DEEP), Vector3(-0.030, 1.028, z - DEEP), Vector3(-0.0285, 1.004, z - DEEP), Vector3(-0.028, 0.995, z - DEEP),
		Vector3(0.012, 0.905, z - DEEP), Vector3(0.012, LOW - 0.040, z - DEEP)])
	var faces: Array[PackedVector3Array] = [deep]
	var outs := PackedVector3Array([Vector3.BACK])
	for k in rim.size() - 1:
		faces.append(PackedVector3Array([rim[k], rim[k + 1], deep[k + 1], deep[k]]))
		var inward := Vector3(-0.14, 0.65, 0.0) - (rim[k] + rim[k + 1]) * 0.5
		inward.z = 0.0
		outs.append(inward.normalized() + Vector3.BACK * 0.5)
	kit.solid(faces, 0.007, 0.8, outs)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, z - DEEP)))
	kit.use(Stuff.PAINT, DARK.darkened(0.45), 0.10, 0.86)
	kit.clean(0.4)
	var flip := func(plan: Array[Vector2]) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in plan:
			out.append(Vector2(p.x, -p.y))
		return out
	kit.prism(flip.call([Vector2(-0.226, 0.322), Vector2(-0.106, 0.322), Vector2(-0.096, 0.332), Vector2(-0.096, 0.916), Vector2(-0.192, 0.916), Vector2(-0.236, 0.872), Vector2(-0.236, 0.332)] as Array[Vector2]), 0.0, 0.007, 1, 0.003, 0.5)
	kit.prism(flip.call([Vector2(-0.096, 0.786), Vector2(-0.048, 0.800), Vector2(-0.022, 0.832), Vector2(-0.022, 0.890), Vector2(-0.046, 0.916), Vector2(-0.096, 0.916)] as Array[Vector2]), 0.0, 0.007, 1, 0.003, 0.5)
	for k in 6:
		kit.use(Stuff.PAINT, CYAN, 0.0, 0.8)
		kit.light(0.46, 0.05)
		kit.block(Vector3(-0.160, 0.0085, -0.382 - 0.0775 * k), Vector3(0.078, 0.004, 0.064), 0.003, 0.0)
	kit.use(Stuff.CAST, IRON, 0.1, 0.6)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(-0.061, 0.006, -0.866)))
	kit.spin(PackedVector2Array([Vector2(0.034, 0.0), Vector2(0.034, 0.005), Vector2(0.031, 0.008), Vector2(0.027, 0.006)]), 0.001, 0.4, 24)
	kit.signal_lamp("status", "status", Vector3(0.0, 0.002, 0.0), Vector3(0.0275, 0.018, 0.0275))
	kit.pop()
	kit.pop()
	kit.stain_along(Vector3(-0.31, LOW - 0.03, z - DEEP), Vector3(0.02, LOW - 0.03, z - DEEP), 0.085, 0.95)
	kit.stain(Vector3(CHANNEL_LEFT + 0.028, 0.34, z - DEEP), 0.11, 0.85)
	kit.stain(Vector3(0.012, 0.31, z - DEEP), 0.06, 0.75)
	kit.stain_along(Vector3(-0.297, 0.86, z - DEEP), Vector3(-0.22, 0.99, z - DEEP), 0.045, 0.60)


# --- on top ---

static func _top(kit: Kit) -> void:
	kit.use(Stuff.PAINT, DARK.darkened(0.5), 0.5)
	kit.plane(PackedVector3Array([Vector3(-0.440, TRAY - 0.012, -0.496), Vector3(0.440, TRAY - 0.012, -0.496), Vector3(0.440, TRAY - 0.012, -0.214), Vector3(-0.440, TRAY - 0.012, -0.214)]), Vector3.UP)
	# the shelf behind the posts, cut away where the straps they are joined by run back to it
	kit.use(Stuff.PAINT, CREAM.darkened(0.02), 0.06)
	kit.terrace(PackedFloat32Array([-0.342, -0.204, -0.020, 0.146, 0.350, 0.466]), PackedFloat32Array([-0.152, -0.086, 0.040, 0.130, 0.200]),
		PackedStringArray(["#####", "#.#.#", "....#", "....."]), TRAY - 0.002, TRAY + 0.031, 0.005)
	for x in POSTS:
		kit.block(Vector3(x, TRAY + 0.009, 0.030), Vector3(0.078, 0.022, 0.190), 0.004, 1.0, Basis.IDENTITY, [Vector3.DOWN])
		kit.stain(Vector3(x, TRAY, 0.194), 0.265, 1.0)
		kit.stain_along(Vector3(x - 0.085, TRAY, -0.080), Vector3(x + 0.095, TRAY, -0.080), 0.060, 0.95)
		kit.stain_along(Vector3(x + 0.045, TRAY, -0.06), Vector3(x + 0.045, TRAY, 0.10), 0.035, 0.80)
	kit.stain_along(Vector3(-0.32, TRAY, 0.53), Vector3(0.44, TRAY, 0.53), 0.055, 0.70)
	kit.stain_along(Vector3(-0.33, TRAY + 0.031, -0.146), Vector3(-0.05, TRAY + 0.031, -0.146), 0.075, 1.0)
	kit.stain_along(Vector3(0.16, TRAY + 0.031, -0.146), Vector3(0.42, TRAY + 0.031, -0.146), 0.060, 0.95)
	kit.stain_along(Vector3(-0.335, TRAY, 0.06), Vector3(-0.335, TRAY, 0.48), 0.065, 0.85)


static func _posts(kit: Kit) -> void:
	for x in POSTS:
		kit.push(Transform3D(Basis(Vector3.UP, 0.12 if x < 0.0 else 0.35), Vector3(x, TRAY, 0.194)))
		kit.use(Stuff.PAINT, DARK.lightened(0.02), 0.05, 0.55)
		kit.clean(0.22)
		var rings: Array[PackedVector2Array] = []
		for r: float in [0.122, 0.130, 0.130, 0.119]:
			rings.append(Kit.ngon(8, r))
		kit.tiers(rings, [0.0, 0.008, 0.058, 0.068], 1, 0.004)
		kit.use(Stuff.BRUSHED, POST, 0.0, 0.55)
		kit.clean(0.05)
		kit.turned = true
		kit.spin(PackedVector2Array([Vector2(0.088, 0.066), Vector2(0.088, 0.071), Vector2(0.078, 0.073), Vector2(0.0765, 0.078), Vector2(0.0765, 0.186), Vector2(0.066, 0.199), Vector2(0.0, 0.199)]), 0.003, 1.0, 36)
		kit.turned = false
		kit.pop()


static func _slats(kit: Kit) -> void:
	for k in 9:
		var x := -0.352 + 0.088 * k
		kit.use(Stuff.PAINT, DARK.lightened(kit.rand(0.03, 0.07)), 0.04, 0.42)
		kit.loft(PackedVector2Array([Vector2(x - 0.030, -0.226), Vector2(x + 0.030, -0.226), Vector2(x + 0.030, -0.486), Vector2(x - 0.030, -0.486)]), TRAY - 0.012,
			PackedVector2Array([Vector2(x - 0.021, -0.250), Vector2(x + 0.021, -0.250), Vector2(x + 0.021, -0.474), Vector2(x - 0.021, -0.474)]), TOP + 0.016, 1, 0.004)


static func _fixings(kit: Kit) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for q: Vector2 in [Vector2(0.506, 0.500), Vector2(0.418, 0.586)]:
				_stud(kit, Vector3(q.x * x, TOP, q.y * z))
	_stud(kit, Vector3(0.418, TOP, 0.500))
	# socket heads low on each side
	for q: Array in [[Vector3(-0.440, 0.340, HALF.y), Vector3.BACK], [Vector3(0.420, 0.340, HALF.y), Vector3.BACK], [Vector3(HALF.x, 0.340, 0.525), Vector3.RIGHT], [Vector3(HALF.x, 0.340, -0.545), Vector3.RIGHT],
			[Vector3(-HALF.x, 0.340, 0.525), Vector3.LEFT], [Vector3(-HALF.x, 0.340, -0.525), Vector3.LEFT], [Vector3(-0.430, 0.340, -HALF.y), Vector3.FORWARD], [Vector3(0.430, 0.340, -HALF.y), Vector3.FORWARD]]:
		kit.use(Stuff.CAST, IRON, 0.15, 0.6)
		kit.screw(q[0], q[1], 0.0215, 0.75)
	kit.plate("plate_battery", Vector3(HALF.x, 0.575, 0.435), Vector3.RIGHT, 0.232)
	kit.mark("volts", Vector3(-HALF.x - 0.0006, 0.655, 0.0), Vector3.LEFT, 0.190)
	# the back: two glands the cables leave by
	for x: float in [-0.13, 0.13]:
		var at := Vector3(x, 0.655, -HALF.y)
		kit.use(Stuff.CAST, Color("d8d5ce"), 0.15, 0.7)
		kit.drum(at, Vector3.FORWARD, 0.066, 0.012, 0.003, 0.8, 24)
		kit.nut(at + Vector3.FORWARD * 0.012, Vector3.FORWARD, 0.056, 0.030)
		kit.drum(at + Vector3.FORWARD * 0.042, Vector3.FORWARD, 0.040, 0.026, 0.005, 0.6, 20)
		kit.use(Stuff.RUBBER, Color("1a1a1b"), 0.0, 0.4)
		kit.drum(at + Vector3.FORWARD * 0.066, Vector3.FORWARD, 0.026, 0.004, 0.001, 0.0, 16)
		kit.stain(at, 0.12, 0.45)


# A round-headed stud of the lid.
static func _stud(kit: Kit, at: Vector3) -> void:
	kit.use(Stuff.PAINT, DARK, 0.06, 0.52)
	kit.small()
	kit.drum(at, Vector3.UP, 0.026, 0.020, 0.005, 1.0, 10)
	kit.end_small()
	kit.stain(at, 0.046, 0.72)

