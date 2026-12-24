extends RefCounted
## The CO2 extractor: a chipped cream case on a heavy orange foot. A fan in a wide ring draws air down through it and out of
## the louvres in its sides; a brushed tank with a lit dome at each end hangs from a clamp at its left and right corner.
## Measured off the approved picture; the ring stays cream and the louvres dark, as in the design before it.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
## The picture's units in metres.
const SCALE := 0.90

const CREAM := Color("ddd5c4")
const ORANGE := Color("b8510d")
const FRAME := Color("464746")
const COLLAR := Color("6e6d69")
const CLAMP := Color("474643")
const BLADE := Color("404245")
const SLAT := Color("35373a")
const STEEL := Color("eeeeeb")
const SCREW := Color("aaa79f")
const GAP_TONE := Color("171615")
const CYAN := Color("00c2cc")

## The case: half its width, its cut corners, and the heights where it begins, where its brow begins and where its roof lies.
const HALF := 0.620
const CUT := 0.139
const LOW := 0.464
const BROW := 1.702
const ROOF := 1.822
const INSET := 0.032
const FOOT := 0.675
const FOOT_CUT := 0.161
const FOOT_TOP := 0.398
## A louvre: how far its middle lies toward the nearer lamp corner, and the outside and the opening of its frame (half its width,
## its lower and its upper edge).
const ASIDE := 0.044
const FRAME_OUT := Vector3(0.297, 0.620, 1.632)
const FRAME_IN := Vector3(0.226, 0.690, 1.553)
const FRAME_PROUD := 0.028
const SLATS := 7
const SLAT_STEP := 0.135
const BELT := Vector2(0.866, 0.998)
const BELT_PROUD := 0.012
const RING_IN := 0.431
## The tanks: how far their middles stand from the machine's, which way they lie, and the heights where their collars begin and end.
const TANK_AT := 0.9935
const TANK := 0.167
const TANKS: Array[float] = [PI * 0.25, PI * 1.25]
const COLLARS: Array[Vector2] = [Vector2(0.812, 0.705), Vector2(1.482, 1.581)]


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.push(Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO))
	_foot(kit)
	_shell(kit)
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO))
		_side(kit, k)
		_belt(kit, FRAME_OUT.x + (ASIDE if k % 2 == 0 else -ASIDE))
		kit.pop()
	_corner_lamp(kit)
	_ring(kit)
	for turn in TANKS:
		kit.push(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
		_tank(kit)
		kit.pop()
	_domes(kit)
	_fan(kit)
	kit.piles(PackedVector2Array([Vector2(-0.49, 0.49), Vector2(0.49, 0.49), Vector2(0.49, -0.49), Vector2(-0.49, -0.49)]), 0.045, 0.80)
	kit.pop()


static func _oct(half: float, cut: float) -> PackedVector2Array:
	return Kit.oct(half * 2.0, half * 2.0, cut)


# Carries the outline `outline` (x, y) from `z0` to `z1`.
static func _across(kit: Kit, outline: PackedVector2Array, z0: float, z1: float, lip: float, worn := 1.0) -> void:
	var plan := PackedVector2Array()
	for p in outline:
		plan.append(Vector2(p.x, -p.y))
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.carve(plan, z0, z1, 3, lip, worn)
	kit.pop()


static func _foot(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.26, 0.55)
	kit.tiers([_oct(FOOT - 0.045, FOOT_CUT - 0.014), _oct(FOOT, FOOT_CUT), _oct(FOOT, FOOT_CUT), _oct(FOOT - 0.036, FOOT_CUT - 0.011)], [0.0, 0.046, 0.270, FOOT_TOP], 3, 0.010)
	kit.use(Stuff.PAINT, Color("2b2622"), 0.0)
	kit.prism(_oct(HALF - 0.052, CUT - 0.015), FOOT_TOP - 0.01, LOW + 0.02, 0, 0.002, 0.0)
	for k in 4:
		var side := Vector3(sin(PI * 0.5 * k), 0.0, cos(PI * 0.5 * k))
		var along := Vector3(side.z, 0.0, -side.x)
		kit.stain_along(side * HALF - along * 0.48 + Vector3.UP * FOOT_TOP, side * HALF + along * 0.48 + Vector3.UP * FOOT_TOP, 0.040, 0.45)


# --- the case ---

# The case as one piece: each side open where its louvre sits, the cut corners, the brow, and the roof round the fan's ring.
static func _shell(kit: Kit) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var low := _oct(HALF, CUT)
	var high := _oct(HALF - INSET, CUT)
	for k in 8:
		var a := low[k]
		var b := low[(k + 1) % 8]
		var c := high[(k + 1) % 8]
		var d := high[k]
		var out := Vector3(b.y - a.y, 0.0, a.x - b.x)
		out *= signf(out.dot(Vector3(a.x + b.x, 0.0, a.y + b.y)))
		var outer: Array[Vector3] = [Vector3(a.x, LOW, a.y), Vector3(b.x, LOW, b.y), Vector3(b.x, BROW, b.y), Vector3(a.x, BROW, a.y)]
		if k % 2 == 0:
			var way := (b - a).normalized()
			var mid := (a + b) * 0.5 + way * (ASIDE if k % 4 == 0 else -ASIDE)
			var hole: Array[Vector3] = []
			for q: Vector2 in [Vector2(-0.262, 0.655), Vector2(0.262, 0.655), Vector2(0.262, 1.594), Vector2(-0.262, 1.594)]:
				hole.append(Vector3(mid.x + way.x * q.x, q.y, mid.y + way.y * q.x))
			for j in 4:
				var j2 := (j + 1) % 4
				faces.append(PackedVector3Array([outer[j], outer[j2], hole[j2], hole[j]]))
				outs.append(out)
		else:
			faces.append(PackedVector3Array(outer))
			outs.append(out)
		faces.append(PackedVector3Array([outer[3], outer[2], Vector3(c.x, ROOF, c.y), Vector3(d.x, ROOF, d.y)]))
		outs.append(out)
		var e := Vector2.from_angle(deg_to_rad(112.5 - 45.0 * k)) * 0.545
		var f := Vector2.from_angle(deg_to_rad(67.5 - 45.0 * k)) * 0.545
		faces.append(PackedVector3Array([Vector3(d.x, ROOF, d.y), Vector3(c.x, ROOF, c.y), Vector3(f.x, ROOF, f.y), Vector3(e.x, ROOF, e.y)]))
		outs.append(Vector3.UP)
	kit.use(Stuff.PAINT, CREAM, 0.15)
	kit.solid(faces, 0.010, 1.0, outs)


# Side `k` of the case, seen along -z: 0 is on the left in the picture, 1 on the right.
static func _side(kit: Kit, k: int) -> void:
	var lean := 1.0 if k % 2 == 0 else -1.0
	var mid := ASIDE * lean
	var tall := FRAME_OUT.z - FRAME_OUT.y
	var open := FRAME_IN.z - FRAME_IN.y
	kit.use(Stuff.PAINT, FRAME, 0.10, 0.50)
	kit.clean(0.5)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(mid, 0.0, 0.0)))
	var outer := Kit.oct(FRAME_OUT.x * 2.0, tall, 0.064)
	var inner := Kit.oct(FRAME_IN.x * 2.0, open, 0.024)
	for j in 8:
		outer[j].y -= (FRAME_OUT.y + FRAME_OUT.z) * 0.5
		inner[j].y -= (FRAME_IN.y + FRAME_IN.z) * 0.5
	kit.frame(outer, inner, HALF - 0.050, HALF + FRAME_PROUD, 1, 0.009)
	kit.pop()
	kit.stain_along(Vector3(mid - 0.23, FRAME_OUT.z, HALF), Vector3(mid + 0.23, FRAME_OUT.z, HALF), 0.055, 0.75)
	kit.stain_along(Vector3(mid - FRAME_OUT.x, 0.70, HALF), Vector3(mid - FRAME_OUT.x, 1.57, HALF), 0.036, 0.62)
	kit.stain_along(Vector3(mid + FRAME_OUT.x, 0.70, HALF), Vector3(mid + FRAME_OUT.x, 1.57, HALF), 0.036, 0.62)
	_louvre(kit, mid)
	kit.use(Stuff.BRUSHED, SCREW, 0.05, 0.48)
	kit.clean(0.3)
	for p: Vector2 in [Vector2(-0.372, 1.628), Vector2(-0.338, 1.078), Vector2(-0.338, 0.806), Vector2(0.386, 1.616), Vector2(0.384, 1.070), Vector2(0.382, 0.802)]:
		kit.screw(Vector3(p.x * lean, p.y, HALF), Vector3.BACK, 0.0215, 0.75)
	if k == 0:
		# where the case comes apart
		kit.use(Stuff.PAINT, GAP_TONE, 0.0)
		for y: Vector2 in [Vector2(LOW + 0.004, FRAME_OUT.y), Vector2(FRAME_OUT.z, BROW)]:
			kit.plane(PackedVector3Array([Vector3(0.0095, y.x, HALF + 0.0007), Vector3(0.0145, y.x, HALF + 0.0007), Vector3(0.0145, y.y, HALF + 0.0007), Vector3(0.0095, y.y, HALF + 0.0007)]), Vector3.BACK)
		kit.plane(PackedVector3Array([Vector3(0.0095, BROW, HALF + 0.0007), Vector3(0.0145, BROW, HALF + 0.0007), Vector3(0.0145, ROOF + 0.0007, HALF - INSET), Vector3(0.0095, ROOF + 0.0007, HALF - INSET)]), Vector3(0.0, 0.3, 1.0))
	elif k == 1:
		kit.plate("plate_co2x", Vector3(-0.007, 0.531, HALF), Vector3.BACK, 0.236, Vector3.UP, Color("8b8074"), Color("a5978a"))


# Seven slats across an opening, sloping up and in, with the dark behind them.
static func _louvre(kit: Kit, mid: float) -> void:
	var x0 := mid - FRAME_IN.x - 0.004
	var x1 := mid + FRAME_IN.x + 0.004
	var y0 := FRAME_IN.y - 0.02
	var y1 := FRAME_IN.z + 0.02
	var deep := HALF - 0.115
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.clean(0.3)
	kit.plane(PackedVector3Array([Vector3(x0, y0, deep), Vector3(x1, y0, deep), Vector3(x1, y1, deep), Vector3(x0, y1, deep)]), Vector3.BACK)
	for x: float in [x0, x1]:
		kit.plane(PackedVector3Array([Vector3(x, y0, deep), Vector3(x, y1, deep), Vector3(x, y1, HALF - 0.02), Vector3(x, y0, HALF - 0.02)]), Vector3(signf(mid - x), 0.0, 0.0))
	kit.use(Stuff.PAINT, SLAT, 0.08, 0.50)
	kit.clean(0.3)
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO))
	for k in SLATS:
		var y := 1.441 - SLAT_STEP * k
		kit.prism(PackedVector2Array([Vector2(HALF - 0.003, y), Vector2(HALF - 0.003, y + 0.024), Vector2(HALF - 0.012, y + 0.036), Vector2(HALF - 0.086, y + 0.118), Vector2(HALF - 0.086, y + 0.092)]), x0, x1, 0, 0.004)
	kit.pop()
	for k in SLATS - 1:
		var y := 1.441 - SLAT_STEP * k + 0.038
		kit.stain_along(Vector3(x0 + 0.05, y, HALF - 0.016), Vector3(x1 - 0.05, y, HALF - 0.016), 0.036, 0.40)


# A belt's piece round the corner between this side and the next, from louvre frame to louvre frame.
static func _belt(kit: Kit, from: float) -> void:
	var p := HALF + BELT_PROUD
	var q := HALF - CUT + BELT_PROUD * tan(PI / 8.0)
	kit.use(Stuff.PAINT, ORANGE, 0.20, 0.55)
	kit.carve(PackedVector2Array([Vector2(from - 0.004, HALF - 0.012), Vector2(from - 0.004, p), Vector2(q, p), Vector2(p, q), Vector2(p, from - 0.004), Vector2(HALF - 0.012, from - 0.004), Vector2(HALF - 0.012, HALF - CUT - 0.005),
		Vector2(HALF - CUT - 0.005, HALF - 0.012)]), BELT.x, BELT.y, 3, 0.007)
	for y in [BELT.x, BELT.y]:
		kit.stain_along(Vector3(from, y, HALF), Vector3(HALF - CUT, y, HALF), 0.022, 0.40)
		kit.stain_along(Vector3(HALF, y, HALF - CUT), Vector3(HALF, y, from), 0.022, 0.40)


static func _corner_lamp(kit: Kit) -> void:
	var out := (HALF * 2.0 - CUT) * sqrt(0.5)
	kit.push(Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3.ZERO))
	kit.use(Stuff.BRUSHED, STEEL, 0.05, 0.50)
	kit.clean(0.4)
	kit.drum(Vector3(0.0, 1.432, out - 0.004), Vector3.BACK, 0.050, 0.018, 0.006)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.drum(Vector3(0.0, 1.432, out + 0.010), Vector3.BACK, 0.038, 0.006, 0.001)
	kit.signal_lamp("status", "status", Vector3(0.0, 1.432, out + 0.013), Vector3(0.033, 0.033, 0.020))
	kit.pop()


# --- the fan ---

static func _ring(kit: Kit) -> void:
	kit.soft = 34.0
	kit.use(Stuff.PAINT, Color("8b8a87"), 0.20, 0.66)
	kit.clean(0.4)
	kit.spin(PackedVector2Array([Vector2(0.5765, ROOF - 0.002), Vector2(0.5775, ROOF + 0.010), Vector2(0.5725, ROOF + 0.020), Vector2(0.5625, ROOF + 0.0265), Vector2(0.546, ROOF + 0.028)]), 0.003, 0.5)
	kit.use(Stuff.PAINT, CREAM, 0.03)
	kit.spin(PackedVector2Array([Vector2(0.548, ROOF + 0.022), Vector2(0.547, 1.935), Vector2(0.543, 1.970), Vector2(0.532, 2.000), Vector2(0.513, 2.022), Vector2(0.490, 2.033), Vector2(0.467, 2.030), Vector2(0.448, 2.015), Vector2(0.436, 1.992),
		Vector2(RING_IN, 1.962), Vector2(RING_IN, 1.922)]), 0.006, 0.8)
	kit.soft = 0.0
	kit.use(Stuff.PAINT, Color("3b3d40"), 0.10, 0.50)
	kit.spin(PackedVector2Array([Vector2(RING_IN + 0.001, 1.926), Vector2(RING_IN - 0.008, 1.923), Vector2(RING_IN - 0.008, 1.690)]), 0.002, 0.4)
	kit.use(Stuff.PAINT, Color("1c1a18"), 0.0)
	kit.clean(0.4)
	kit.spin(PackedVector2Array([Vector2(RING_IN, 1.692), Vector2(0.0, 1.692)]), 0.0, 0.0, 24)
	for k in 12:
		var a := TAU * k / 12.0
		var b := TAU * (k + 1) / 12.0
		kit.stain_along(Vector3(sin(a) * 0.590, ROOF, cos(a) * 0.590), Vector3(sin(b) * 0.590, ROOF, cos(b) * 0.590), 0.066, 0.60)
	# what holds the motor
	kit.use(Stuff.PAINT, Color("3b3d40"), 0.10, 0.50)
	kit.clean(0.5)
	kit.drum(Vector3(0.0, 1.690, 0.0), Vector3.UP, 0.120, 0.115, 0.010)
	for k in 5:
		var turn := Basis(Vector3.UP, TAU * (k + 0.3) / 5.0)
		kit.block(turn * Vector3(0.265, 1.752, 0.0), Vector3(0.320, 0.075, 0.014), 0.003, 0.6, turn * Basis(Vector3.RIGHT, 0.45))


static func _fan(kit: Kit) -> void:
	kit.use(Stuff.PAINT, BLADE, 0.10, 0.60)
	kit.clean(0.35)
	kit.paddles("fan", 1.930, Vector3(0.114, 1.830, 1.990), RING_IN - 0.016, 8, Vector2(0.082, 0.052), Vector2(0.206, 0.046), 0.007, 1.2)
	for k in 8:
		var way := Basis(Vector3.UP, TAU * k / 8.0)
		kit.stain(way * Vector3(-0.030, 1.930, 0.300 + 0.05 * sin(k * 2.4)), 0.085, 0.42)
		kit.stain(way * Vector3(0.045, 1.945, 0.375), 0.060, 0.55)
	kit.resume("body")


# --- the tanks ---

# A tank on the +x side, with the clamp that holds it to the case's cut corner. Its domes are glass.
static func _tank(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(TANK_AT, 0.0, 0.0)))
	kit.use(Stuff.BRUSHED, STEEL, 0.06, 0.52)
	kit.clean(0.4)
	kit.spin(PackedVector2Array([Vector2(TANK, 0.790), Vector2(TANK, 1.500)]), 0.0, 0.0, 32)
	for c in COLLARS:
		var up := signf(c.y - c.x)
		kit.use(Stuff.PAINT, COLLAR, 0.12, 0.52)
		kit.clean(0.6)
		kit.prism(Kit.ngon(8, 0.2055, PI / 8.0), minf(c.x, c.y), maxf(c.x, c.y), 3, 0.010)
		kit.use(Stuff.RUBBER, Color("1d1f21"), 0.0, 0.45)
		kit.clean(0.3)
		kit.prism(Kit.ngon(8, 0.1945, PI / 8.0), minf(c.y, c.y + up * 0.020), maxf(c.y, c.y + up * 0.020), 3, 0.004, 0.0)
		for side: float in [-1.0, 1.0]:
			var out := Vector3(0.0, 0.0, side)
			var at := Vector3(0.0, lerpf(c.x, c.y, 0.45), 0.189 * side)
			kit.use(Stuff.BRUSHED, SCREW, 0.05, 0.56)
			kit.clean(0.3)
			kit.drum(at, out, 0.035, 0.022, 0.006, 0.7, 18)
			kit.use(Stuff.PAINT, GAP_TONE, 0.0)
			kit.drum(at + out * 0.0215, out, 0.0165, 0.0012, 0.0003, 0.0, 6)
	kit.pop()
	kit.use(Stuff.PAINT, CLAMP, 0.16, 0.50)
	kit.clean(0.5)
	_across(kit, PackedVector2Array([Vector2(0.873, 1.498), Vector2(0.934, 1.390), Vector2(0.937, 1.206), Vector2(0.929, 1.181), Vector2(0.868, 1.140), Vector2(0.854, 1.094), Vector2(0.855, 1.002), Vector2(0.942, 0.949),
		Vector2(0.952, 0.725), Vector2(0.920, 0.690), Vector2(0.897, 0.696), Vector2(0.897, 0.756), Vector2(0.878, 0.783), Vector2(0.829, 0.802), Vector2(0.824, 1.266), Vector2(0.872, 1.304), Vector2(0.883, 1.379), Vector2(0.845, 1.472)]),
		-0.158, 0.158, 0.009)
	# its back, bolted flat to the corner, fills it between the two arms
	kit.use(Stuff.PAINT, Color("302f2d"), 0.10, 0.48)
	kit.clean(0.5)
	kit.prism(PackedVector2Array([Vector2(0.765, 0.092), Vector2(0.800, 0.092), Vector2(0.836, 0.135), Vector2(0.836, -0.135), Vector2(0.800, -0.092), Vector2(0.765, -0.092)]), 0.770, 1.290, 3, 0.005)
	kit.use(Stuff.PAINT, CLAMP, 0.14, 0.50)
	kit.clean(0.5)
	for arm: Vector4 in [Vector4(1.394, 0.116, 0.044, 0.930), Vector4(0.698, 0.080, 0.032, 0.835)]:
		kit.push(Transform3D(Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD), Vector3.UP * arm.x))
		kit.prism(Kit.oct(arm.y * 2.0, 0.188, arm.z), 0.740, arm.w, 1, 0.008)
		kit.pop()


# The glass at both ends of both tanks: eight sides that lean in twice, flat at the end.
static func _domes(kit: Kit) -> void:
	kit.lantern("domes", CYAN, Vector3.ZERO, Vector2(0.100, 0.085))
	for turn in TANKS:
		kit.push(Transform3D(Basis(Vector3.UP, turn), Basis(Vector3.UP, turn) * Vector3(TANK_AT, 0.0, 0.0)))
		for c in COLLARS:
			var up := signf(c.y - c.x)
			var foot := c.y + up * 0.018
			kit.bulb_at(Vector3(0.0, foot + up * 0.050, 0.0))
			var plans: Array[PackedVector2Array] = []
			var heights := PackedFloat32Array()
			for q: Vector2 in [Vector2(0.1725, 0.0), Vector2(0.1725, 0.018), Vector2(0.151, 0.062), Vector2(0.106, 0.136)]:
				plans.append(Kit.ngon(8, q.x / cos(PI / 8.0), PI / 8.0))
				heights.append(foot + up * q.y)
			if up < 0.0:
				plans.reverse()
				heights.reverse()
			kit.tiers(plans, heights, 1 if up > 0.0 else 2, 0.005, 0.0)
		kit.pop()
	kit.resume("body")
