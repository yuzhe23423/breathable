extends RefCounted
## The ice melter: four painted blocks for a base, a sixteen-sided bowl of meltwater on four cast legs, its drain down through the
## base, and a galvanised chimney with a wire grid in its mouth, held to the bowl's rim. Metres, measured off the approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff

const CREAM := Color("ddd5c4")
const ORANGE := Color("b04b08")
const CASTING := Color("6f6a65")
const PLATE := Color("574f49")
const DARK := Color("37322e")
const IRON := Color("b4b1ab")
const STEEL := Color("6d7072")

## The base: half its width, its height, half the groove between its blocks, and the lifting eyes in its corners.
const HALF := 1.44
const TOP := 0.396
const GROOVE := 0.011
const EYE_AT := 1.285
const EYE := 0.110

## The bowl: its middle (x, z), sides, which way a corner looks, and its outline (radius to a corner, height) from the foot up.
const BOWL := Vector2(-0.13, 0.16)
const SIDES := 16
const CORNER_AT := 0.4643
const FOOT := Vector2(0.750, 0.700)
const SHOULDER := Vector2(1.245, 1.700)
const BRIM := Vector2(1.272, 2.110)
const RIM_IN := 1.172
const RIM_OUT := 1.340
const RIM_LOW := 2.088
const RIM_TOP := 2.232
const RIM_CUT := 0.026
const WATER := 2.020
const LINING := 1.140

const LEG := 0.688
const LEG_TOP := 0.955
const LEG_PLATE := 0.034

## The drain leaves the bowl in the middle of a side, this far round it, and goes down through the base this far out.
const DRAIN_AT := 1.8387
const DRAIN_OUT := 1.330
const DRAIN_HIGH := 1.150
const PIPE := 0.120

const CHIMNEY := Vector2(0.735, -1.185)
const CHIMNEY_R := 0.250
const CHIMNEY_TOP := 3.520
## Where its two painted bands begin; the lower one is tied to the bowl's rim.
const BANDS: Array[float] = [2.140, 2.985]


static func build(kit: Kit) -> void:
	kit.neat = true
	_base(kit)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(BOWL.x, 0.0, BOWL.y)))
	_bowl(kit)
	_rim(kit)
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO))
		_leg(kit)
		kit.pop()
	_drain(kit)
	kit.pop()
	_chimney(kit)
	_water(kit)
	kit.resume("body")
	kit.piles(PackedVector2Array([Vector2(-1.16, 1.16), Vector2(1.16, 1.16), Vector2(1.16, -1.16), Vector2(-1.16, -1.16)]), 0.070, 1.30)


# --- the base ---

static func _base(kit: Kit) -> void:
	kit.use(Stuff.PAINT, Color("1b1815"), 0.0, 0.3)
	kit.block(Vector3(0.0, 0.175, 0.0), Vector3(0.10, 0.340, HALF * 2.0 - 0.030), 0.0, 0.0)
	kit.block(Vector3(0.0, 0.175, 0.0), Vector3(HALF * 2.0 - 0.030, 0.340, 0.10), 0.0, 0.0)
	var tile := PackedVector2Array([Vector2(GROOVE, HALF), Vector2(HALF - 0.022, HALF), Vector2(HALF, HALF - 0.022), Vector2(HALF, GROOVE), Vector2(GROOVE, GROOVE)])
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO))
		kit.use(Stuff.PAINT, ORANGE.darkened(kit.rand(0.0, 0.05)), 0.38, 0.52)
		kit.holed(tile, Vector2(EYE_AT, EYE_AT), EYE - 0.004, 0.0, TOP, 26, 0.013)
		_eye(kit)
		kit.use(Stuff.CAST, IRON, 0.15, 0.5)
		for p: Vector2 in [Vector2(0.095, 1.300), Vector2(1.300, 0.095), Vector2(0.920, 0.095), Vector2(0.095, 0.920), Vector2(0.105, 0.185)]:
			kit.screw(Vector3(p.x, TOP - 0.0045, p.y), Vector3.UP, 0.0155, 0.5)
		kit.stain_along(Vector3(0.05, TOP, 0.03), Vector3(1.30, TOP, 0.03), 0.060, 0.35)
		kit.stain_along(Vector3(0.03, TOP, 0.05), Vector3(0.03, TOP, 1.30), 0.060, 0.35)
		kit.pop()
	kit.plate("plate_melter", Vector3(0.715, TOP + 0.0005, 1.190), Vector3.UP, 0.325, Vector3.FORWARD, Color("8b8074"), Color("a5978a"))
	kit.use(Stuff.CAST, IRON, 0.2, 0.5)
	for x: float in [-0.148, 0.148]:
		for z: float in [-0.064, 0.064]:
			kit.screw(Vector3(0.715 + x, TOP + 0.0045, 1.190 + z), Vector3.UP, 0.0062, 0.3)
	kit.stain_along(Vector3(0.56, TOP, 1.285), Vector3(0.87, TOP, 1.285), 0.050, 0.35)


# A lifting eye: a steel bush let into the block, dark at the bottom.
static func _eye(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(EYE_AT, 0.0, EYE_AT)))
	kit.use(Stuff.PAINT, STEEL, 0.14, 0.60)
	kit.clean(0.6)
	kit.spin(PackedVector2Array([Vector2(EYE, TOP - 0.004), Vector2(EYE, TOP + 0.008), Vector2(EYE - 0.006, TOP + 0.013), Vector2(0.080, TOP + 0.013), Vector2(0.074, TOP + 0.007), Vector2(0.074, TOP - 0.120)]), 0.003, 1.0, 30)
	kit.use(Stuff.PAINT, Color("14110f"), 0.0, 0.3)
	kit.spin(PackedVector2Array([Vector2(0.076, TOP - 0.118), Vector2(0.0, TOP - 0.118)]), 0.0, 0.0, 16)
	kit.stain(Vector3(0.0, TOP, 0.0), 0.185, 0.45)
	kit.pop()


# --- the bowl ---

static func _plan(r: float) -> PackedVector2Array:
	return Kit.ngon(SIDES, r, PI * 0.5 - CORNER_AT)


# How far the middle of a side lies from the bowl's own middle at height `y`.
static func _wall(y: float) -> float:
	return remap(y, FOOT.y, SHOULDER.y, FOOT.x, SHOULDER.x) * cos(PI / SIDES)


static func _bowl(kit: Kit) -> void:
	kit.use(Stuff.PAINT, CREAM, 0.25, 0.52)
	kit.tiers([_plan(0.640), _plan(FOOT.x - 0.014), _plan(FOOT.x), _plan(SHOULDER.x), _plan(BRIM.x)], [FOOT.y - 0.042, FOOT.y - 0.014, FOOT.y, SHOULDER.y, BRIM.y], 2, 0.007, 0.8)
	# every other corner is a weld that was painted over
	for k in SIDES / 2:
		var a := CORNER_AT + TAU * k / (SIDES / 2)
		var way := Vector3(sin(a), 0.0, cos(a))
		var path := PackedVector3Array()
		var outs := PackedVector3Array()
		for q: Vector2 in [FOOT, FOOT.lerp(SHOULDER, 0.33), FOOT.lerp(SHOULDER, 0.67), SHOULDER, Vector2(BRIM.x, RIM_LOW)]:
			path.append(way * (q.x + 0.001) + Vector3.UP * q.y)
			outs.append((way + Vector3.DOWN * (0.0 if q.y > 1.8 else 0.49)).normalized())
		kit.bead(path, outs, 0.0125, 0.70, false, CREAM.darkened(0.02), true)
	# the steel lining over the water
	kit.use(Stuff.PAINT, Color("3b4042"), 0.06, 0.62)
	kit.clean(0.4)
	var turns := PackedFloat32Array()
	for k in SIDES + 1:
		turns.append(PI * (2.0 * k - 1.0) / SIDES)
	kit.push(Transform3D(Basis(Vector3.UP, CORNER_AT + PI / SIDES), Vector3.ZERO))
	kit.hoop(PackedVector2Array([Vector2(LINING - 0.012, WATER - 0.05), Vector2(LINING + 0.020, WATER - 0.05), Vector2(LINING + 0.028, RIM_TOP - RIM_CUT - 0.012), Vector2(LINING + 0.004, RIM_TOP - RIM_CUT - 0.012)]), SIDES, turns, 0.006, 0.5)
	kit.pop()


# The rim is one round ring: painted, and rubbed to bright steel along both of its edges.
static func _rim(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.24, 0.55)
	kit.spin(PackedVector2Array([Vector2(1.225, RIM_LOW), Vector2(RIM_OUT - 0.010, RIM_LOW), Vector2(RIM_OUT, RIM_LOW + 0.010), Vector2(RIM_OUT, RIM_TOP - RIM_CUT)]), 0.004)
	kit.spin(PackedVector2Array([Vector2(RIM_OUT - RIM_CUT, RIM_TOP), Vector2(RIM_IN + RIM_CUT, RIM_TOP)]), 0.004)
	kit.spin(PackedVector2Array([Vector2(RIM_IN, RIM_TOP - RIM_CUT), Vector2(RIM_IN, RIM_TOP - RIM_CUT - 0.010), Vector2(LINING, RIM_TOP - RIM_CUT - 0.010)]), 0.003)
	kit.use(Stuff.PAINT, ORANGE, 1.0, 0.60)
	kit.clean(0.5)
	kit.spin(PackedVector2Array([Vector2(RIM_OUT, RIM_TOP - RIM_CUT), Vector2(RIM_OUT - RIM_CUT * 0.30, RIM_TOP - RIM_CUT * 0.30), Vector2(RIM_OUT - RIM_CUT, RIM_TOP)]), 0.004)
	kit.spin(PackedVector2Array([Vector2(RIM_IN + RIM_CUT, RIM_TOP), Vector2(RIM_IN + RIM_CUT * 0.30, RIM_TOP - RIM_CUT * 0.30), Vector2(RIM_IN, RIM_TOP - RIM_CUT)]), 0.004)


# A cast leg on its bolted plate, under the bowl between +x and +z.
static func _leg(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(LEG, 0.0, LEG)))
	kit.use(Stuff.PAINT, PLATE, 0.22, 0.42)
	kit.prism(Kit.oct(0.570, 0.570, 0.167), TOP - 0.002, TOP + LEG_PLATE, 1, 0.010)
	kit.use(Stuff.PAINT, CASTING, 0.12, 0.40)
	kit.tiers([Kit.oct(0.372, 0.372, 0.108), Kit.oct(0.360, 0.360, 0.104), Kit.oct(0.252, 0.252, 0.072), Kit.oct(0.232, 0.232, 0.066)],
		[TOP + LEG_PLATE - 0.002, TOP + LEG_PLATE + 0.022, LEG_TOP - 0.010, LEG_TOP], 1, 0.012, 0.7)
	kit.use(Stuff.PAINT, CASTING.darkened(0.12), 0.20, 0.5)
	kit.spin(PackedVector2Array([Vector2(0.068, LEG_TOP - 0.002), Vector2(0.066, LEG_TOP + 0.008), Vector2(0.052, LEG_TOP + 0.008), Vector2(0.049, LEG_TOP)]), 0.002, 1.0, 20)
	kit.use(Stuff.PAINT, Color("2a221c"), 0.0, 0.3)
	kit.spin(PackedVector2Array([Vector2(0.051, LEG_TOP + 0.001), Vector2(0.0, LEG_TOP + 0.001)]), 0.0, 0.0, 14)
	kit.use(Stuff.CAST, IRON.darkened(0.12), 0.25, 0.5)
	for k in 8:
		var a := PI * 0.25 * (k + 0.5)
		kit.bolt(Vector3(sin(a) * 0.241, TOP + LEG_PLATE, cos(a) * 0.241), Vector3.UP, 0.0175, 0.7)
	for k in 8:
		var a := Vector2.from_angle(PI * 0.25 * (k + 0.5)) * 0.300
		var b := Vector2.from_angle(PI * 0.25 * (k + 1.5)) * 0.300
		kit.stain_along(Vector3(a.x, TOP, a.y), Vector3(b.x, TOP, b.y), 0.120, 0.75)
		kit.stain_along(Vector3(a.x, TOP + LEG_PLATE, a.y) * Vector3(0.62, 1.0, 0.62), Vector3(b.x, TOP + LEG_PLATE, b.y) * Vector3(0.62, 1.0, 0.62), 0.070, 0.65)
	kit.pop()


# --- the drain ---

static func _drain(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.UP, DRAIN_AT), Vector3.ZERO))
	# from here on z runs out along the drain
	var from := Vector3(0.0, DRAIN_HIGH, _wall(DRAIN_HIGH))
	var out := Vector3(0.0, -0.30, 0.954).normalized()
	kit.use(Stuff.PAINT, DARK, 0.30, 0.55)
	kit.drum(from - out * 0.030, out, 0.234, 0.078, 0.008, 1.0, 34)
	kit.use(Stuff.PAINT, DARK.lightened(0.05), 0.30, 0.55)
	kit.drum(from + out * 0.046, out, 0.150, 0.022, 0.006, 1.0, 28)
	kit.use(Stuff.CAST, IRON, 0.25, 0.5)
	var side := Vector3.RIGHT
	var over := out.cross(side)
	for k in 10:
		var a := TAU * (k + 0.5) / 10
		kit.bolt(from + out * 0.048 + (side * sin(a) + over * cos(a)) * 0.192, out, 0.0175, 0.8)
	var bends := PackedVector3Array([from + out * 0.05, Vector3(0.0, 1.106, 1.105), Vector3(0.0, 1.040, 1.222), Vector3(0.0, 0.940, 1.300), Vector3(0.0, 0.815, DRAIN_OUT), Vector3(0.0, TOP + 0.02, DRAIN_OUT)])
	kit.use(Stuff.PAINT, ORANGE.lightened(0.02), 0.22, 0.56)
	for k in bends.size() - 1:
		kit.tube(PackedVector3Array([bends[k], bends[k + 1]]), PIPE, 26, 0.0, 0, false, false)
	# a weld at every mitre, one more half way down
	for k in range(1, bends.size() - 1):
		_ring(kit, bends[k], ((bends[k + 1] - bends[k]).normalized() + (bends[k] - bends[k - 1]).normalized()).normalized())
	_ring(kit, from + out * 0.074, out)
	_ring(kit, Vector3(0.0, 0.640, DRAIN_OUT), Vector3.DOWN)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, DRAIN_OUT)))
	kit.use(Stuff.PAINT, DARK, 0.30, 0.52)
	kit.prism(Kit.oct(0.412, 0.412, 0.121), TOP - 0.002, TOP + 0.046, 1, 0.009)
	kit.drum(Vector3(0.0, TOP + 0.044, 0.0), Vector3.UP, 0.142, 0.026, 0.007, 1.0, 28)
	kit.use(Stuff.CAST, IRON.darkened(0.2), 0.25, 0.5)
	for k in 8:
		var a := PI * 0.25 * (k + 0.5)
		kit.bolt(Vector3(sin(a) * 0.180, TOP + 0.046, cos(a) * 0.180), Vector3.UP, 0.0150, 0.7)
	for k in 8:
		var a := Vector2.from_angle(PI * 0.25 * (k + 0.5)) * 0.222
		var b := Vector2.from_angle(PI * 0.25 * (k + 1.5)) * 0.222
		kit.stain_along(Vector3(a.x, TOP, a.y), Vector3(b.x, TOP, b.y), 0.100, 0.70)
	kit.pop()
	kit.pop()


# A painted weld round the pipe at `at`, square to `way`.
static func _ring(kit: Kit, at: Vector3, way: Vector3) -> void:
	var over := way.cross(Vector3.RIGHT)
	var path := PackedVector3Array()
	var outs := PackedVector3Array()
	var steps := 22
	for k in steps + 1:
		var a := TAU * (k % steps) / steps
		var dir := Vector3.RIGHT * sin(a) + over * cos(a)
		path.append(at + dir * (PIPE + 0.001))
		outs.append(dir)
	kit.bead(path, outs, 0.0125, 0.70, true, ORANGE, true)


# --- the chimney ---

static func _chimney(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(CHIMNEY.x, 0.0, CHIMNEY.y)))
	kit.turned = true
	kit.use(Stuff.BRUSHED, Color("bfc3c3"), 0.10, 0.42)
	kit.spin(PackedVector2Array([Vector2(CHIMNEY_R, TOP - 0.002), Vector2(CHIMNEY_R, CHIMNEY_TOP), Vector2(CHIMNEY_R - 0.010, CHIMNEY_TOP), Vector2(CHIMNEY_R - 0.010, CHIMNEY_TOP - 0.30)]), 0.003, 0.8, 44)
	kit.turned = false
	kit.use(Stuff.PAINT, Color("0f0d0c"), 0.0, 0.2)
	kit.spin(PackedVector2Array([Vector2(CHIMNEY_R - 0.008, CHIMNEY_TOP - 0.29), Vector2(0.0, CHIMNEY_TOP - 0.29)]), 0.0, 0.0, 20)
	kit.fine(0.006)
	kit.use(Stuff.PAINT, Color("a39684"), 0.15, 0.5)
	kit.small()
	for k in 5:
		var off := 0.086 * (k - 2)
		var reach := sqrt((CHIMNEY_R - 0.008) ** 2 - off * off)
		kit.tube(PackedVector3Array([Vector3(off, CHIMNEY_TOP - 0.022, -reach), Vector3(off, CHIMNEY_TOP - 0.022, reach)]), 0.0042, 6, 0.0, 0, false, false)
		kit.tube(PackedVector3Array([Vector3(-reach, CHIMNEY_TOP - 0.015, off), Vector3(reach, CHIMNEY_TOP - 0.015, off)]), 0.0042, 6, 0.0, 0, false, false)
	kit.end_small()
	kit.far_off()
	kit.end_fine()
	for y in BANDS:
		kit.use(Stuff.PAINT, ORANGE, 0.30, 0.55)
		kit.spin(PackedVector2Array([Vector2(CHIMNEY_R - 0.002, y), Vector2(CHIMNEY_R + 0.008, y), Vector2(CHIMNEY_R + 0.008, y + 0.158), Vector2(CHIMNEY_R - 0.002, y + 0.158)]), 0.003, 1.0, 44)
	kit.use(Stuff.PAINT, DARK.lightened(0.10), 0.2, 0.5)
	kit.spin(PackedVector2Array([Vector2(CHIMNEY_R + 0.016, TOP), Vector2(CHIMNEY_R + 0.016, TOP + 0.012), Vector2(CHIMNEY_R + 0.004, TOP + 0.022), Vector2(CHIMNEY_R - 0.002, TOP + 0.022)]), 0.003, 1.0, 44)
	for k in 8:
		var a := Vector2.from_angle(PI * 0.25 * k) * 0.272
		var b := Vector2.from_angle(PI * 0.25 * (k + 1)) * 0.272
		kit.stain_along(Vector3(a.x, TOP, a.y), Vector3(b.x, TOP, b.y), 0.090, 0.65)
	kit.pop()
	# the lug that ties it to the bowl's rim
	var to := CHIMNEY - BOWL
	kit.push(Transform3D(Basis(Vector3.UP, atan2(to.x, to.y)), Vector3(BOWL.x, 0.0, BOWL.y)))
	kit.use(Stuff.PAINT, ORANGE, 0.32, 0.55)
	kit.block(Vector3(0.0, 2.178, RIM_OUT + 0.018), Vector3(0.250, 0.104, 0.100), 0.010)
	for side: float in [-1.0, 1.0]:
		kit.bead(PackedVector3Array([Vector3(0.126 * side, 2.130, RIM_OUT - 0.004), Vector3(0.126 * side, 2.215, RIM_OUT - 0.004)]), PackedVector3Array([Vector3(side, 0.0, 0.6).normalized()]), 0.012, 0.6, false, ORANGE, true)
	kit.pop()


# --- the meltwater, and what has not melted yet ---

static func _water(kit: Kit) -> void:
	kit.body("water", Transform3D.IDENTITY, {}, "water")
	kit.push(Transform3D(Basis.IDENTITY, Vector3(BOWL.x, 0.0, BOWL.y)))
	kit.use(Stuff.PAINT, Color("7fb0b8"))
	kit.pool(Vector3(0.0, WATER, 0.0), LINING, RIM_TOP - WATER)
	kit.body("ice", Transform3D.IDENTITY, {}, "ice")
	kit.use(Stuff.PAINT, Color("a9ccd3"))
	# where it floats (x, z), how big it is (x, z), how it lies
	for p: Array in [[Vector2(0.10, -0.26), Vector2(0.225, 0.170), 0.5], [Vector2(0.38, 0.03), Vector2(0.310, 0.205), -0.75], [Vector2(0.26, -0.62), Vector2(0.205, 0.155), 1.1],
			[Vector2(-0.52, 0.40), Vector2(0.260, 0.195), 0.2], [Vector2(-0.17, 0.52), Vector2(0.215, 0.175), 1.3]]:
		var spot: Vector2 = p[0]
		_floe(kit, Vector3(spot.x, WATER, spot.y), p[1], p[2])
	kit.pop()


# A block of ice melted round, most of it under water: `size` metres across (x, z), turned by `turn`.
static func _floe(kit: Kit, at: Vector3, size: Vector2, turn: float) -> void:
	kit.push(Transform3D(Basis.from_euler(Vector3(kit.rand(-0.14, 0.14), turn, kit.rand(-0.14, 0.14))), at))
	var plan := Kit.oct(size.x, size.y, minf(size.x, size.y) * 0.17)
	for k in plan.size():
		plan[k] *= kit.rand(0.93, 1.07)
	var tiers: Array[PackedVector2Array] = []
	for much: float in [0.80, 1.0, 0.98, 0.90, 0.76]:
		var ring := PackedVector2Array()
		for q in plan:
			ring.append(q * much)
		tiers.append(ring)
	kit.soft = 50.0
	kit.tiers(tiers, [-0.090, -0.045, 0.022, 0.044, 0.052], 3, 0.003, 0.0)
	kit.soft = 0.0
	kit.pop()
