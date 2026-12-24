extends RefCounted
## The Sabatier plant: a galvanised frame on eight painted feet that carries two gas tanks in saddles, an orange valve box on a
## column where its lowest beams cross, and behind it the white reactor vessel on its pump. Steel pipe joins them all. Metres,
## measured off the approved picture; the tanks lie most of a metre out of line with each other, as they do there.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
## The machine is large enough to need a finer mask than the others.
const MASK_SIDE := 1024

const WHITE := Color("d9d8d3")
const CREAM := Color("ddd8c4")
const ORANGE := Color("b2500c")
const OVERSPRAY := Color("d0792f")
const ZINC := Color("e6e9eb")
const GROOVE := Color("404346")
const ALUMINIUM := Color("e6e8ea")
const PIPE_TONE := Color("bfbbb5")
const PUMP := Color("5b5a57")
const COLLAR := Color("625b55")
const BEAD := Color("978a7d")
const GAP_TONE := Color("171615")
const CYAN := Color("00b0c2")

## The frame: how far its posts stand from the middle, half a corner post, a middle post's half width and depth and how far out it
## stands and how far to one side, and the heights of the rails and of the white beams on top.
const AT := 3.5
const POST := 0.160
const MID := Vector2(0.170, 0.100)
const MID_AT := 3.500
const MID_ASIDE := 0.036
const FOOT_TOP := 0.545
const RAILS: Array[Vector2] = [Vector2(0.690, 0.930), Vector2(2.400, 2.670)]
const RAIL := 0.070
const BEAM := Vector2(3.965, 4.260)
const BEAM_HALF := 0.105
const CAP := Vector2(3.890, 4.335)
const CAP_HALF := 0.218
## How far out the beams inside it stand that carry the left and the right tank.
const INNER := Vector2(2.130, 1.900)
const INNER_HALF := 0.075
const INNER_LOW := 2.470

const TANK_AT := Vector3(2.665, 3.360, -0.440)
const TANK := 0.725
const TANK_END := 2.830
const SADDLE := 1.585

const BOX := 0.540
const BOX_LOW := 2.280
const BOX_TOP := 3.100
const VESSEL := Vector2(-1.170, -1.280)
const VESSEL_R := 0.742
## The pipes that hang on the box's ports, the thinner ones round the vessel and its pump, and the heights they all run at.
const PIPE := 0.100
const THIN := 0.088
const PORTS := 2.600
## The pipe out of the box's far side runs this far right of the middle.
const FAR := 0.160
const UPPER := 3.040
const LOWER := 1.400
const LOWEST := 0.450


static func build(kit: Kit) -> void:
	kit.neat = true
	_frame(kit)
	_inside(kit)
	_tank(kit, INNER.y)
	kit.push(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	_tank(kit, INNER.x)
	kit.pop()
	_box(kit)
	_vessel(kit)
	_pump(kit)
	_loops(kit)
	_ports(kit)
	_low_pipes(kit)
	var spots := PackedVector2Array()
	for x: float in [-AT, 0.0, AT]:
		for z: float in [-AT, 0.0, AT]:
			if x != 0.0 or z != 0.0:
				spots.append(Vector2(x, z))
	kit.piles(spots, 0.090, 2.60)


static func _galvanise(kit: Kit, darker := 0.0) -> void:
	kit.use(Stuff.BRUSHED, ZINC.darkened(darker + kit.rand(0.0, 0.05)), 0.10, 0.42)
	kit.clean(0.85)


# --- the frame ---

static func _frame(kit: Kit) -> void:
	for k in 4:
		var turn := 1.0 if k % 2 == 0 else -1.0
		kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO))
		_corner_post(kit)
		_middle_post(kit, turn)
		_cap(kit)
		_side(kit, turn)
		kit.pop()


# The post in the corner between +x and +z: a groove runs up each of its outer faces, and the edge between them is rounded.
static func _corner_post(kit: Kit) -> void:
	const LIP := -0.128
	const RIB := -0.014
	const DEEP := 0.074
	kit.push(Transform3D(Basis.IDENTITY, Vector3(AT, 0.0, AT)))
	_galvanise(kit)
	var plan := PackedVector2Array([Vector2(-POST, -POST), Vector2(POST, -POST), Vector2(POST, LIP), Vector2(DEEP, LIP), Vector2(DEEP, RIB), Vector2(POST, RIB)])
	for k in 5:
		plan.append(Vector2(0.082, 0.082) + Vector2.from_angle(PI * 0.125 * k) * (POST - 0.082))
	plan.append_array(PackedVector2Array([Vector2(RIB, POST), Vector2(RIB, DEEP), Vector2(LIP, DEEP), Vector2(LIP, POST), Vector2(-POST, POST)]))
	kit.soft = 30.0
	kit.carve(plan, FOOT_TOP - 0.02, BEAM.x + 0.01, 0, 0.012, 0.8)
	kit.soft = 0.0
	_groove(kit, Vector3(LIP, 0.0, DEEP), Vector3(RIB, 0.0, DEEP), Vector3.BACK)
	_groove(kit, Vector3(DEEP, 0.0, LIP), Vector3(DEEP, 0.0, RIB), Vector3.RIGHT)
	_foot(kit)
	kit.pop()


# The post in the middle of the +z side, with one groove in its outer face; `turn` says to which side of it.
static func _middle_post(kit: Kit, turn: float) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(MID_ASIDE * turn, 0.0, MID_AT)))
	_galvanise(kit)
	var plan := PackedVector2Array()
	for p: Vector2 in [Vector2(-MID.x, -MID.y), Vector2(MID.x, -MID.y), Vector2(MID.x, MID.y - 0.036), Vector2(MID.x - 0.010, MID.y - 0.010), Vector2(MID.x - 0.036, MID.y), Vector2(-0.026, MID.y), Vector2(-0.026, 0.024), Vector2(-0.137, 0.024),
			Vector2(-0.137, MID.y), Vector2(-MID.x, MID.y)]:
		plan.append(Vector2(p.x * turn, p.y))
	kit.soft = 46.0
	kit.carve(plan, FOOT_TOP - 0.02, BEAM.x + 0.01, 0, 0.012, 0.8)
	kit.soft = 0.0
	_groove(kit, Vector3(-0.137 * turn, 0.0, 0.024), Vector3(-0.026 * turn, 0.0, 0.024), Vector3.BACK)
	kit.pop()
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, AT)))
	_foot(kit)
	kit.pop()


# The dark that lies in a post's groove, between `a` and `b` on its floor.
static func _groove(kit: Kit, a: Vector3, b: Vector3, out: Vector3) -> void:
	kit.use(Stuff.PAINT, GROOVE, 0.0, 0.4)
	kit.clean(0.8)
	var lift := out * 0.0015
	kit.plane(PackedVector3Array([a + lift + Vector3.UP * FOOT_TOP, b + lift + Vector3.UP * FOOT_TOP, b + lift + Vector3.UP * BEAM.x, a + lift + Vector3.UP * BEAM.x]), out)


static func _foot(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.66, 0.52)
	kit.tiers([Kit.oct(0.500, 0.500, 0.086), Kit.oct(0.524, 0.524, 0.092), Kit.oct(0.524, 0.524, 0.092), Kit.oct(0.450, 0.450, 0.074), Kit.oct(0.418, 0.418, 0.062)], [0.0, 0.022, 0.060, FOOT_TOP - 0.018, FOOT_TOP], 1, 0.010)
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k)
		kit.stain_along(turn * Vector3(-0.15, FOOT_TOP, POST), turn * Vector3(0.15, FOOT_TOP, POST), 0.050, 0.75)
		kit.stain_along(turn * Vector3(-0.20, 0.03, 0.26), turn * Vector3(0.20, 0.03, 0.26), 0.16, 0.60)


# The painted block over a corner post, that the white beams run into.
static func _cap(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(AT, 0.0, AT)))
	kit.use(Stuff.PAINT, ORANGE, 0.62, 0.55)
	var wide := CAP_HALF * 2.0
	kit.tiers([Kit.oct(wide - 0.064, wide - 0.064, 0.030), Kit.oct(wide, wide, 0.042), Kit.oct(wide, wide, 0.042), Kit.oct(wide - 0.064, wide - 0.064, 0.030)], [CAP.x, CAP.x + 0.030, CAP.y - 0.032, CAP.y], 3, 0.010)
	kit.pop()


# One side of the frame, between the corner at -x and the corner at +x: a white beam on top, and two rails that the middle post parts,
# which stands a little to the side `turn` says.
static func _side(kit: Kit, turn: float) -> void:
	var from := AT - CAP_HALF + 0.01
	kit.use(Stuff.PAINT, WHITE, 0.40, 0.50)
	var first := kit.corners()
	var plans: Array[PackedVector2Array] = []
	var spots := PackedFloat32Array([-from, -from + 0.07, -from + 0.16, -from + 0.28, -from + 0.44, from - 0.44, from - 0.28, from - 0.16, from - 0.07, from])
	for k in spots.size():
		plans.append(Kit.rect(BEAM.y - BEAM.x, BEAM_HALF * 2.0))
	kit.push(Transform3D(Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD), Vector3(0.0, (BEAM.x + BEAM.y) * 0.5, AT)))
	kit.tiers(plans, spots, 0, 0.012)
	kit.pop()
	for end: float in [-1.0, 1.0]:
		kit.spray(first, Vector3(from * end, BEAM.y - 0.06, AT), 0.52, OVERSPRAY, 1.0)
		for q: Vector2 in [Vector2(0.16, 0.60), Vector2(0.36, 0.34)]:
			kit.stain(Vector3((from - q.x) * end, BEAM.y, AT + BEAM_HALF * 0.6), 0.16 + q.x, q.y)
			kit.stain(Vector3((from - q.x) * end, BEAM.y - 0.12, AT + BEAM_HALF), 0.14 + q.x * 0.8, q.y * 0.8)
			kit.stain(Vector3((from - q.x) * end, BEAM.y, AT - BEAM_HALF), 0.14 + q.x, q.y * 0.8)
		for r in RAILS:
			var mid := (r.x + r.y) * 0.5
			var tall := (r.y - r.x) * 0.5
			_galvanise(kit)
			kit.block(Vector3((AT - 0.030) * 0.5 * end, mid, AT), Vector3(AT - 0.270, tall * 2.0, RAIL * 2.0), 0.007, 0.8, Basis.IDENTITY, [Vector3.LEFT, Vector3.RIGHT])
			_joint(kit, Vector3(MID.x * end + MID_ASIDE * turn, mid, AT), Vector3(end, 0.0, 0.0), RAIL, tall)
			_joint(kit, Vector3((AT - POST) * end, mid, AT), Vector3(-end, 0.0, 0.0), RAIL, tall)
			kit.stain_along(Vector3((AT - POST - 0.26) * end, r.y, AT + 0.05), Vector3((AT - POST) * end, r.y, AT + 0.05), 0.40, 0.95)
			kit.stain_along(Vector3((AT - POST - 0.10) * end, mid, AT + RAIL), Vector3((AT - POST) * end, mid, AT + RAIL), 0.34, 0.80)
			kit.stain(Vector3((MID.x + 0.10) * end + MID_ASIDE * turn, r.y, AT + 0.03), 0.34, 0.70)


# The weld where a bar ends on a face at `at` and runs away from it along `out`: `half` metres to each side and `tall` up and down.
static func _joint(kit: Kit, at: Vector3, out: Vector3, half: float, tall: float) -> void:
	var side := Vector3.UP.cross(out)
	var path := PackedVector3Array()
	var outs := PackedVector3Array()
	for q: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(-1.0, -1.0)]:
		path.append(at + side * q.x * (half + 0.004) + Vector3.UP * q.y * (tall + 0.004) + out * 0.006)
		outs.append((side * q.x + Vector3.UP * q.y + out).normalized())
	kit.bead(path, outs, 0.0270, 0.75, true, BEAD)
	kit.stain(at + Vector3.UP * tall + out * 0.04, 0.24, 0.80)
	kit.stain(at + side * half + out * 0.02, 0.17, 0.75)
	kit.stain(at - side * half + out * 0.02, 0.17, 0.75)


# The beams within the frame: two that cross low in the middle under the valve box, one along each tank, and what ties those to the rails.
static func _inside(kit: Kit) -> void:
	var low := (RAILS[0].x + RAILS[0].y) * 0.5
	var tall := (RAILS[0].y - RAILS[0].x) * 0.5
	var to := MID_AT - MID.y
	_galvanise(kit, 0.06)
	kit.block(Vector3(0.0, low, 0.0), Vector3(RAIL * 2.0, tall * 2.0, to * 2.0), 0.007, 0.8, Basis.IDENTITY, [Vector3.FORWARD, Vector3.BACK])
	for end: float in [-1.0, 1.0]:
		_galvanise(kit, 0.06)
		kit.block(Vector3((to + RAIL) * 0.5 * end, low, 0.0), Vector3(to - RAIL, tall * 2.0, RAIL * 2.0), 0.007, 0.8, Basis.IDENTITY, [Vector3.LEFT, Vector3.RIGHT])
		_joint(kit, Vector3(to * end, low, 0.0), Vector3(-end, 0.0, 0.0), RAIL, tall)
		_joint(kit, Vector3(RAIL * end, low, 0.0), Vector3(end, 0.0, 0.0), RAIL, tall)
		_joint(kit, Vector3(0.0, low, to * end), Vector3(0.0, 0.0, -end), RAIL, tall)
	var top := RAILS[1].y
	var mid := (INNER_LOW + top) * 0.5
	var half := (top - INNER_LOW) * 0.5
	var inside := AT - RAIL
	# the right one stops short of the front
	for run: Vector3 in [Vector3(-INNER.x, -inside, inside), Vector3(INNER.y, -inside, 1.700)]:
		_galvanise(kit, 0.08)
		kit.block(Vector3(run.x, mid, (run.y + run.z) * 0.5), Vector3(INNER_HALF * 2.0, half * 2.0, run.z - run.y), 0.007, 0.8, Basis.IDENTITY, [Vector3.FORWARD])
		_joint(kit, Vector3(run.x, mid, run.y), Vector3.BACK, INNER_HALF, half)
	_joint(kit, Vector3(-INNER.x, mid, inside), Vector3.FORWARD, INNER_HALF, half)
	for tie: Vector2 in [Vector2(-1.0, 2.600), Vector2(-1.0, 0.420), Vector2(-1.0, -0.450), Vector2(1.0, -0.420), Vector2(1.0, -2.620)]:
		_galvanise(kit, 0.12)
		var from := (INNER.x if tie.x < 0.0 else INNER.y) + INNER_HALF
		kit.block(Vector3((from + inside) * 0.5 * tie.x, mid, tie.y), Vector3(inside - from, 0.170, 0.130), 0.006, 0.8, Basis.IDENTITY, [Vector3.LEFT, Vector3.RIGHT])
	# an open channel where it does
	_galvanise(kit, 0.10)
	kit.push(Transform3D(Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD), Vector3(0.0, INNER_LOW - 0.030, 1.540)))
	kit.carve(PackedVector2Array([Vector2(0.0, -0.150), Vector2(0.0, 0.150), Vector2(0.215, 0.150), Vector2(0.215, 0.124), Vector2(0.026, 0.124), Vector2(0.026, -0.124), Vector2(0.215, -0.124), Vector2(0.215, -0.150)]), INNER.y + INNER_HALF, inside, 0, 0.005, 0.8)
	kit.pop()


# --- the tanks ---

# The tank on the +x side in its two saddles, which reach in to a beam `inner` metres out. While the tank is built, y runs along it and
# x still points away from the machine.
static func _tank(kit: Kit, inner: float) -> void:
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), TANK_AT))
	kit.soft = 24.0
	kit.use(Stuff.PAINT, CREAM, 0.03, 0.50)
	kit.clean(0.75)
	kit.spin(PackedVector2Array([Vector2(TANK - 0.012, -2.032), Vector2(TANK, -2.018), Vector2(TANK, 2.018), Vector2(TANK - 0.012, 2.032)]), 0.004, 0.5, 44)
	for end: float in [-1.0, 1.0]:
		_nose(kit, end)
		kit.use(Stuff.PAINT, ORANGE, 0.10, 0.55)
		kit.clean(0.6)
		for ring: Vector3 in [Vector3(1.460, 1.710, 0.030), Vector3(0.830, 0.970, 0.024)]:
			var low := minf(ring.x * end, ring.y * end)
			var high := maxf(ring.x * end, ring.y * end)
			kit.spin(PackedVector2Array([Vector2(TANK - 0.004, low), Vector2(TANK + ring.z - 0.006, low), Vector2(TANK + ring.z, low + 0.006), Vector2(TANK + ring.z, high - 0.006), Vector2(TANK + ring.z - 0.006, high), Vector2(TANK - 0.004, high)]), 0.004, 0.8, 44)
		_round_weld(kit, Vector3(0.0, 1.722 * end, 0.0), Vector3.UP * end, TANK + 0.006, 0.0210, 44, Color("8d8074"))
		for k in 8:
			var a := TAU * k / 8.0
			var b := TAU * (k + 1) / 8.0
			for u: float in [0.815, 0.985, 1.445]:
				kit.stain_along(Vector3(cos(a) * TANK, u * end, sin(a) * TANK), Vector3(cos(b) * TANK, u * end, sin(b) * TANK), 0.040, 0.45)
			kit.stain_along(Vector3(cos(a) * TANK, 1.765 * end, sin(a) * TANK), Vector3(cos(b) * TANK, 1.765 * end, sin(b) * TANK), 0.075, 0.55)
	kit.soft = 0.0
	for u: float in [-1.200, 1.200]:
		for degrees: float in [90.0, -14.0, 174.0]:
			_pane(kit, degrees, u, 0.375)
	_pane(kit, 174.0, 0.0, 0.580)
	_pane(kit, -14.0, -0.130, 0.580)
	kit.pop()
	# the saddles stand on the outer rail and the inner beam, and hang between them
	var lap := TANK + 0.024
	var rail := AT + RAIL - TANK_AT.x
	var beam := inner - TANK_AT.x
	var rest := RAILS[1].y - TANK_AT.y
	var brim := -0.370
	var plan := PackedVector2Array([Vector2(beam - INNER_HALF, rest), Vector2(beam - INNER_HALF, brim)])
	for k in 13:
		var a := lerpf(PI + asin(-brim / lap), TAU - asin(-brim / lap), k / 12.0)
		var p := Vector2(cos(a), sin(a)) * lap
		if p.x > beam - INNER_HALF + 0.01:
			plan.append(p)
	plan.append_array(PackedVector2Array([Vector2(rail - 0.010, brim), Vector2(rail - 0.010, rest), Vector2(rail - RAIL * 2.0, rest), Vector2(rail - RAIL * 2.0, -0.860), Vector2(beam + INNER_HALF, -0.860), Vector2(beam + INNER_HALF, rest)]))
	for end: float in [-1.0, 1.0]:
		kit.push(Transform3D(Basis.IDENTITY, TANK_AT + Vector3(0.0, 0.0, SADDLE * end)))
		_galvanise(kit, 0.02)
		_across(kit, plan, -0.140, 0.140, 0.010)
		for z: float in [-0.150, 0.150]:
			kit.stain_along(Vector3(rail - 0.14, rest, z), Vector3(rail - 0.01, rest, z), 0.13, 0.80)
			kit.stain_along(Vector3(beam - 0.07, rest, z), Vector3(beam + 0.07, rest, z), 0.11, 0.70)
		kit.pop()


# The bare metal nose at one end of a tank: a cone, and a rounder tip welded to it.
static func _nose(kit: Kit, end: float) -> void:
	for part: PackedVector2Array in [
			PackedVector2Array([Vector2(TANK - 0.012, 2.024), Vector2(TANK - 0.020, 2.050), Vector2(0.590, 2.340), Vector2(0.508, 2.500), Vector2(0.496, 2.506)]),
			PackedVector2Array([Vector2(0.497, 2.504), Vector2(0.488, 2.514), Vector2(0.432, 2.606), Vector2(0.372, 2.696), Vector2(0.322, 2.762), Vector2(0.278, 2.804), Vector2(0.236, TANK_END - 0.004), Vector2(0.200, TANK_END), Vector2(0.0, TANK_END)])]:
		var line := part.duplicate()
		if end < 0.0:
			for k in line.size():
				line[k].y *= -1.0
			line.reverse()
		kit.use(Stuff.BRUSHED, ALUMINIUM, 0.05, 0.56)
		kit.clean(0.35)
		kit.spin(line, 0.004, 0.6, 44)


# Carries the outline `outline` (x, y) from `z0` to `z1`.
static func _across(kit: Kit, outline: PackedVector2Array, z0: float, z1: float, lip: float, worn := 1.0) -> void:
	var plan := PackedVector2Array()
	for p in outline:
		plan.append(Vector2(p.x, -p.y))
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.carve(plan, z0, z1, 3, lip, worn)
	kit.pop()


# A lit gauge window in its frame on the tank, `u` metres along it and `degrees` round it from its outer side toward the top.
static func _pane(kit: Kit, degrees: float, u: float, wide: float) -> void:
	var a := deg_to_rad(degrees)
	var out := Vector3(cos(a), 0.0, -sin(a))
	kit.push(Transform3D(Basis(Vector3.UP, out, Vector3.UP.cross(out)), Vector3.UP * u))
	kit.use(Stuff.PAINT, Color("6d6964"), 0.30, 0.48)
	kit.clean(0.6)
	var high := 0.232
	kit.frame(Kit.rect(wide, high), Kit.rect(wide - 0.072, high - 0.072), TANK - 0.030, TANK + 0.032, 1, 0.008)
	kit.use(Stuff.PAINT, CYAN, 0.0, 0.72)
	kit.light(0.36, 0.06)
	var x := wide * 0.5 - 0.033
	var z := high * 0.5 - 0.033
	kit.plane(PackedVector3Array([Vector3(-x, TANK + 0.014, z), Vector3(x, TANK + 0.014, z), Vector3(x, TANK + 0.014, -z), Vector3(-x, TANK + 0.014, -z)]), Vector3.UP)
	for side: float in [-1.0, 1.0]:
		kit.stain_along(Vector3(-wide * 0.5, TANK, high * 0.5 * side), Vector3(wide * 0.5, TANK, high * 0.5 * side), 0.036, 0.50)
	kit.pop()


# A weld bead round something `r` metres thick, in the corner between it and the face it stands on.
static func _round_weld(kit: Kit, at: Vector3, axis: Vector3, r: float, half: float, sides := 18, metal := BEAD) -> void:
	var look := Kit.facing(axis)
	var path := PackedVector3Array()
	var outs := PackedVector3Array()
	for k in sides + 1:
		var a := TAU * k / sides
		var way := look.x * cos(a) + look.z * sin(a)
		path.append(at + way * r)
		outs.append((way + axis.normalized() * 0.8).normalized())
	kit.bead(path, outs, half, 0.75, true, metal)


# --- the valve box ---

static func _box(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.24, 0.56)
	kit.tiers([_square(BOX - 0.022, 0.086), _square(BOX, 0.095), _square(BOX, 0.095), _square(BOX - 0.026, 0.085)], [BOX_LOW, BOX_LOW + 0.024, BOX_TOP - 0.030, BOX_TOP], 3, 0.010)
	kit.use(Stuff.PAINT, ORANGE.lightened(0.03), 0.30, 0.58)
	kit.tiers([_square(0.462, 0.030), _square(0.462, 0.030), _square(0.446, 0.024)], [BOX_TOP - 0.004, BOX_TOP + 0.040, BOX_TOP + 0.056], 1, 0.006)
	kit.use(Stuff.CAST, Color("8b857d"), 0.25, 0.5)
	for x: float in [-0.385, 0.385]:
		for z: float in [-0.385, 0.385]:
			kit.bolt(Vector3(x, BOX_TOP + 0.056, z), Vector3.UP, 0.030, 0.8)
	kit.stain_along(Vector3(-0.46, BOX_TOP, 0.462), Vector3(0.46, BOX_TOP, 0.462), 0.045, 0.55)
	kit.stain_along(Vector3(0.462, BOX_TOP, -0.46), Vector3(0.462, BOX_TOP, 0.46), 0.045, 0.55)
	# a brass bleed screw under it
	kit.use(Stuff.BRUSHED, Color("d2b06c"), 0.1, 0.6)
	kit.drum(Vector3(0.170, BOX_LOW, 0.440), Vector3.DOWN, 0.024, 0.060, 0.004, 1.0, 10, 3)
	# the column it stands on, where the two low beams cross
	kit.use(Stuff.BRUSHED, PIPE_TONE.darkened(0.22), 0.20, 0.55)
	kit.clean(0.6)
	kit.drum(Vector3(0.0, 1.260, 0.0), Vector3.UP, 0.122, BOX_LOW - 1.255, 0.002, 0.0, 24, 0)
	kit.use(Stuff.PAINT, Color("4f4b47"), 0.58, 0.52)
	kit.tiers([Kit.oct(0.620, 0.700, 0.150), Kit.oct(0.660, 0.740, 0.160), Kit.oct(0.660, 0.740, 0.160), Kit.oct(0.600, 0.680, 0.140)], [1.150, 1.168, 1.246, 1.276], 3, 0.008)
	_round_weld(kit, Vector3(0.0, 1.278, 0.0), Vector3.UP, 0.130, 0.0260, 24)
	kit.stain(Vector3(0.0, 1.278, 0.0), 0.30, 0.90)
	kit.use(Stuff.PAINT, Color("5d5a56"), 0.40, 0.48)
	kit.drum(Vector3(0.0, RAILS[0].y - 0.002, 0.0), Vector3.UP, 0.165, 1.154 - RAILS[0].y, 0.006, 0.6, 24, 0)
	kit.block(Vector3(0.0, RAILS[0].y + 0.014, 0.0), Vector3(0.420, 0.030, 0.420), 0.006)
	kit.stain(Vector3(0.0, RAILS[0].y, 0.0), 0.42, 0.70)


static func _square(half: float, cut: float) -> PackedVector2Array:
	return Kit.oct(half * 2.0, half * 2.0, cut)


# --- the vessel ---

static func _vessel(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(VESSEL.x, 0.0, VESSEL.y)))
	kit.soft = 30.0
	kit.use(Stuff.PAINT, ORANGE, 0.06, 0.55)
	kit.spin(PackedVector2Array([Vector2(0.260, 3.540), Vector2(0.404, 3.540), Vector2(0.420, 3.552), Vector2(0.466, 3.740), Vector2(0.470, 3.800)]), 0.005, 0.8, 40)
	kit.use(Stuff.PAINT, WHITE.lightened(0.10), 0.02, 0.52)
	kit.clean(0.8)
	kit.spin(PackedVector2Array([Vector2(0.452, 3.774), Vector2(0.540, 3.790), Vector2(0.618, 3.832), Vector2(0.678, 3.896), Vector2(0.717, 3.976), Vector2(0.736, 4.068), Vector2(VESSEL_R, 4.170), Vector2(VESSEL_R, 6.090), Vector2(0.734, 6.184), Vector2(0.708, 6.280),
		Vector2(0.660, 6.364), Vector2(0.596, 6.430), Vector2(0.522, 6.472), Vector2(0.440, 6.488)]), 0.006, 0.5, 48)
	kit.use(Stuff.PAINT, ORANGE, 0.16, 0.56)
	kit.spin(PackedVector2Array([Vector2(0.468, 6.480), Vector2(0.484, 6.492), Vector2(0.484, 6.644), Vector2(0.475, 6.668), Vector2(0.442, 6.692), Vector2(0.0, 6.702)]), 0.006, 1.0, 44)
	kit.soft = 0.0
	for k in 10:
		var a := TAU * k / 10.0
		var b := TAU * (k + 1) / 10.0
		kit.stain_along(Vector3(sin(a) * 0.52, 6.470, cos(a) * 0.52), Vector3(sin(b) * 0.52, 6.470, cos(b) * 0.52), 0.12, 0.75)
	for way: Vector3 in [Vector3.BACK, Vector3.RIGHT]:
		var at := way * (VESSEL_R - 0.030) + Vector3.UP * 4.320
		kit.use(Stuff.PAINT, COLLAR, 0.45, 0.46)
		kit.drum(at, way, 0.156, 0.074, 0.010, 1.0, 26)
		kit.drum(at + way * 0.072, way, 0.122, 0.050, 0.008, 1.0, 22)
		_round_weld(kit, at + way * 0.036, way, 0.160, 0.0220, 24)
		_round_weld(kit, at + way * 0.122, way, THIN + 0.006, 0.0190)
		kit.stain(at + way * 0.04, 0.27, 0.95)
		kit.stain(at + way * 0.11, 0.14, 0.60)
	# the louvre box on its +x side: while it is built, z points out of it
	kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.UP * 5.690))
	_louvre(kit)
	kit.pop()
	kit.pop()


static func _louvre(kit: Kit) -> void:
	const WIDE := 0.570
	const TALL := 0.720
	const FRONT := 0.832
	const SLATS := 10
	const TONE := Color("a8a49b")
	var pitch := (TALL - 0.096) / SLATS
	kit.use(Stuff.PAINT, Color("8d8981"), 0.22, 0.46)
	kit.clean(0.6)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.frame(Kit.rect(WIDE, TALL), Kit.rect(WIDE - 0.084, TALL - 0.084), 0.600, FRONT, 1, 0.008)
	kit.pop()
	var x := WIDE * 0.5 - 0.041
	var y := TALL * 0.5 - 0.041
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.clean(0.2)
	kit.plane(PackedVector3Array([Vector3(-x, -y, FRONT - 0.078), Vector3(x, -y, FRONT - 0.078), Vector3(x, y, FRONT - 0.078), Vector3(-x, y, FRONT - 0.078)]), Vector3.BACK)
	kit.fine(0.020)
	kit.use(Stuff.PAINT, TONE, 0.10, 0.50)
	kit.clean(0.6)
	for k in SLATS:
		kit.block(Vector3(0.0, -y + 0.034 + pitch * k, FRONT - 0.026), Vector3(x * 2.0, 0.010, 0.036), 0.003, 0.8, Basis(Vector3.RIGHT, deg_to_rad(24.0)), [Vector3.LEFT, Vector3.RIGHT])
	kit.far_off()
	kit.slats(PackedVector3Array([Vector3(-x, -y, FRONT - 0.020), Vector3(x, -y, FRONT - 0.020), Vector3(x, y, FRONT - 0.020), Vector3(-x, y, FRONT - 0.020)]), Vector3.BACK, Vector3.UP, pitch, 0.58, -y + 0.012, TONE)
	kit.end_fine()
	# its weld to the vessel
	var path := PackedVector3Array()
	var outs := PackedVector3Array()
	var half := Vector2(WIDE, TALL) * 0.5
	for row: float in [-1.0, 1.0]:
		for k in 9:
			var across := lerpf(-half.x, half.x, k / 8.0) * -row
			path.append(Vector3(across, half.y * row, sqrt(VESSEL_R * VESSEL_R - across * across) + 0.004))
			outs.append(Vector3(across * 1.6, row * 0.7, path[-1].z).normalized())
	path.append(path[0])
	outs.append(outs[0])
	kit.bead(path, outs, 0.0230, 0.75, true, Color("8d8074"))
	for side: float in [-1.0, 1.0]:
		kit.stain_along(Vector3(-half.x, half.y * side, 0.70), Vector3(half.x, half.y * side, 0.70), 0.11, 0.80)
		kit.stain_along(Vector3(half.x * side, -half.y, 0.69), Vector3(half.x * side, half.y, 0.69), 0.09, 0.80)


# --- the pump ---

static func _pump(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(VESSEL.x, UPPER, 0.0)))
	# from here on y runs along the shaft, toward the picture's left
	kit.use(Stuff.PAINT, PUMP, 0.45, 0.48)
	kit.clean(0.7)
	kit.prism(Kit.ngon(6, 0.225, PI / 6.0), -0.994, -0.870, 1, 0.010)
	kit.drum(Vector3(0.0, -1.090, 0.0), Vector3.UP, 0.340, 0.098, 0.012, 1.0, 34)
	kit.prism(Kit.ngon(8, 0.366, PI / 8.0), -1.300, -1.088, 3, 0.012)
	kit.prism(Kit.ngon(8, 0.336, PI / 8.0), -1.342, -1.296, 0, 0.004)
	kit.prism(Kit.ngon(8, 0.366, PI / 8.0), -1.600, -1.338, 3, 0.012)
	kit.drum(Vector3(0.0, -1.598, 0.0), Vector3.DOWN, 0.262, 0.070, 0.010, 1.0, 30)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		kit.drum(Vector3(cos(a) * 0.284, -0.993, sin(a) * 0.284), Vector3.UP, 0.022, 0.002, 0.0005, 0.0, 10)
	kit.pop()
	kit.push(Transform3D(Basis.IDENTITY, Vector3(VESSEL.x, 0.0, VESSEL.y)))
	kit.use(Stuff.PAINT, PUMP.darkened(0.15), 0.40, 0.48)
	kit.drum(Vector3(0.0, 3.300, 0.0), Vector3.UP, 0.200, 0.160, 0.006, 1.0, 30)
	kit.drum(Vector3(0.0, 3.454, 0.0), Vector3.UP, 0.306, 0.046, 0.008, 1.0, 34, 3)
	kit.drum(Vector3(0.0, 3.498, 0.0), Vector3.UP, 0.280, 0.046, 0.006, 1.0, 34)
	kit.use(Stuff.CAST, Color("a19b93"), 0.3, 0.5)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		kit.bolt(Vector3(cos(a) * 0.262, 3.454, sin(a) * 0.262), Vector3.DOWN, 0.020, 0.4)
	kit.pop()
	# its foot, and the two brackets that carry it from the inner beam
	kit.use(Stuff.PAINT, PUMP.darkened(0.25), 0.35, 0.45)
	kit.block(Vector3(VESSEL.x, 2.664, -1.340), Vector3(0.480, 0.046, 0.640), 0.007)
	for z: float in [-1.170, -1.520]:
		kit.block(Vector3(VESSEL.x, 2.704, z), Vector3(0.300, 0.080, 0.070), 0.006)
		_galvanise(kit, 0.10)
		kit.block(Vector3((-INNER.x + INNER_HALF - 0.880) * 0.5, 2.576, z), Vector3(INNER.x - INNER_HALF - 0.880, 0.130, 0.100), 0.007, 0.8, Basis.IDENTITY, [Vector3.LEFT])
		_joint(kit, Vector3(-INNER.x + INNER_HALF, 2.576, z), Vector3.RIGHT, 0.050, 0.065)
		kit.use(Stuff.PAINT, PUMP.darkened(0.25), 0.35, 0.45)


# --- the pipes ---

static func _pipe(kit: Kit, points: Array[Vector3], r := PIPE, bend := 0.205) -> void:
	kit.use(Stuff.BRUSHED, PIPE_TONE.darkened(kit.rand(0.0, 0.10)), 0.10, 0.68)
	kit.clean(0.6)
	kit.tube(Kit.bend(PackedVector3Array(points), bend, 6), r, 18, 0.0, 0, false, false)


# The collar of a pipe that leaves a face at `at` along `out`.
static func _collar(kit: Kit, at: Vector3, out: Vector3, r := PIPE) -> void:
	kit.use(Stuff.PAINT, COLLAR, 0.45, 0.46)
	kit.drum(at - out * 0.004, out, r + 0.046, 0.058, 0.010, 1.0, 26)
	_round_weld(kit, at + out * 0.056, out, r + 0.008, 0.0220)
	kit.stain(at, r + 0.13, 0.90)
	kit.stain(at + out * 0.10, r + 0.07, 0.55)


# Where a pipe meets another, or a rail: brown from the welding, with dust in the corner.
static func _tee(kit: Kit, at: Vector3, out: Vector3, r := PIPE) -> void:
	_round_weld(kit, at, out, r + 0.004, 0.0170, 16)
	kit.stain(at, r + 0.14, 0.80)


# Down from the vessel onto the two loops between the pump and the back of the box.
static func _loops(kit: Kit) -> void:
	var v := Vector3(VESSEL.x, 0.0, VESSEL.y)
	_pipe(kit, [v + Vector3(0.0, 4.320, VESSEL_R + 0.080), Vector3(v.x, 4.320, 0.0), Vector3(v.x, UPPER, 0.0)], THIN)
	_tee(kit, Vector3(v.x, UPPER + THIN * 0.9, 0.0), Vector3.UP, THIN)
	_pipe(kit, [Vector3(v.x, UPPER, -0.900), Vector3(v.x, UPPER, 0.270), Vector3(-BOX, UPPER, 0.270)], THIN)
	_round_weld(kit, Vector3(v.x, UPPER, -0.868), Vector3.BACK, THIN + 0.006, 0.0200)
	kit.stain(Vector3(v.x, UPPER, -0.840), 0.20, 0.70)
	_pipe(kit, [v + Vector3(VESSEL_R + 0.080, 4.320, 0.0), Vector3(0.190, 4.320, v.z), Vector3(0.190, UPPER, v.z)], THIN)
	_tee(kit, Vector3(0.190, UPPER + THIN * 0.9, v.z), Vector3.UP, THIN)
	_pipe(kit, [Vector3(v.x, UPPER, -1.650), Vector3(v.x, UPPER, -2.120), Vector3(0.190, UPPER, -2.120), Vector3(0.190, UPPER, -BOX)], THIN)
	_round_weld(kit, Vector3(v.x, UPPER, -1.670), Vector3.FORWARD, THIN + 0.006, 0.0200)


# From the box's ports to the frame.
static func _ports(kit: Kit) -> void:
	var left := INNER.x - INNER_HALF
	var right := INNER.y - INNER_HALF
	var rail := AT - RAIL
	var post := MID_AT - MID.y
	for run: Array in [[Vector3(-0.320, PORTS, BOX), Vector3(-0.320, PORTS, rail)], [Vector3(0.060, PORTS, BOX), Vector3(0.060, PORTS, post)], [Vector3(BOX, PORTS, 0.080), Vector3(right, PORTS, 0.080)],
			[Vector3(BOX, PORTS, -0.350), Vector3(right, PORTS, -0.350)], [Vector3(-BOX, PORTS, 0.230), Vector3(-left, PORTS, 0.230)], [Vector3(FAR, PORTS, -BOX), Vector3(FAR, PORTS, -post)]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var out := (b - a).normalized()
		_pipe(kit, [a, b])
		_collar(kit, a, out)
		_tee(kit, b - out * 0.006, -out)


static func _low_pipes(kit: Kit) -> void:
	const FRONT := 2.180
	const DROP := 0.060
	# down to the manifold, and from it back under the box to the far port's pipe
	_pipe(kit, [Vector3(DROP, PORTS, FRONT), Vector3(DROP, LOWER, FRONT)])
	_tee(kit, Vector3(DROP, PORTS - PIPE * 0.9, FRONT), Vector3.DOWN)
	_tee(kit, Vector3(DROP, LOWER + PIPE * 0.9, FRONT), Vector3.UP)
	_pipe(kit, [Vector3(0.630, LOWER, FRONT), Vector3(-0.500, LOWER, FRONT), Vector3(-0.500, LOWER, FRONT - 0.330), Vector3(-0.250, LOWER, FRONT - 0.330), Vector3(-0.250, LOWER, -1.000), Vector3(FAR, LOWER, -1.000), Vector3(FAR, PORTS, -1.000)], PIPE, 0.124)
	_tee(kit, Vector3(FAR, PORTS - PIPE * 0.9, -1.000), Vector3.DOWN)
	kit.use(Stuff.PAINT, Color("3f3a36"), 0.60, 0.50)
	kit.drum(Vector3(-0.290, LOWER, FRONT), Vector3.RIGHT, 0.142, 0.036, 0.008, 1.0, 26, 3)
	kit.drum(Vector3(-0.246, LOWER, FRONT), Vector3.RIGHT, 0.142, 0.036, 0.008, 1.0, 26, 3)
	kit.use(Stuff.PAINT, COLLAR, 0.45, 0.46)
	kit.drum(Vector3(0.250, LOWER, FRONT), Vector3.RIGHT, 0.128, 0.260, 0.012, 1.0, 26, 3)
	kit.stain(Vector3(0.380, LOWER + 0.10, FRONT), 0.26, 0.85)
	kit.use(Stuff.CAST, Color("8b857d"), 0.4, 0.5)
	kit.bolt(Vector3(0.380, LOWER, FRONT + 0.126), Vector3.BACK, 0.034, 0.9)
	# past the front post, back along the left tank and up into the pump
	_pipe(kit, [Vector3(-0.140, LOWER, FRONT), Vector3(-0.140, LOWER, 2.930), Vector3(-1.480, LOWER, 2.930), Vector3(-1.480, LOWER, -1.340), Vector3(VESSEL.x + 0.060, LOWER, -1.340), Vector3(VESSEL.x + 0.060, 2.650, -1.340)], PIPE, 0.150)
	_tee(kit, Vector3(-0.140, LOWER, FRONT + PIPE * 0.9), Vector3.BACK)
	_tee(kit, Vector3(VESSEL.x + 0.060, 2.640, -1.340), Vector3.DOWN)
	# down in front, near the ground to the right, and up into the belly of the right tank
	const DOWN := 0.710
	const RISE := Vector2(2.130, -0.060)
	var belly := func(x: float) -> float: return TANK_AT.y - sqrt(TANK * TANK - (x - TANK_AT.x) * (x - TANK_AT.x))
	_pipe(kit, [Vector3(DROP, PORTS, FRONT), Vector3(DOWN, PORTS, FRONT), Vector3(DOWN, LOWEST, FRONT), Vector3(RISE.x, LOWEST, FRONT), Vector3(RISE.x, LOWEST, RISE.y), Vector3(RISE.x, belly.call(RISE.x - PIPE) + 0.01, RISE.y)], PIPE, 0.190)
	var path := PackedVector3Array()
	var outs := PackedVector3Array()
	for k in 21:
		var way := Vector2.from_angle(TAU * k / 20.0)
		var x := RISE.x + way.x * PIPE
		path.append(Vector3(x, belly.call(x), RISE.y + way.y * PIPE))
		outs.append(Vector3(way.x, -0.6, way.y).normalized())
	kit.bead(path, outs, 0.0200, 0.75, true, BEAD)
	kit.stain(Vector3(RISE.x, belly.call(RISE.x), RISE.y), 0.26, 0.80)
	_tee(kit, Vector3(DROP + PIPE * 0.9, PORTS, FRONT), Vector3.RIGHT)
	_tee(kit, Vector3(DOWN - PIPE * 0.9, LOWER, FRONT), Vector3.LEFT)
	# from under the box to a branch that ends blind
	const BRANCH := 0.970
	const STUB := 1.300
	_pipe(kit, [Vector3(0.290, BOX_LOW, -0.060), Vector3(0.290, 1.860, -0.060), Vector3(BRANCH, 1.860, -0.060), Vector3(BRANCH, STUB, -0.060), Vector3(BRANCH, STUB, 1.960)], PIPE, 0.180)
	_collar(kit, Vector3(0.290, BOX_LOW, -0.060), Vector3.DOWN)
	kit.use(Stuff.PAINT, COLLAR, 0.50, 0.46)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(BRANCH, STUB, 1.360)))
	kit.prism(Kit.ngon(6, 0.146), 0.0, 0.130, 3, 0.008)
	kit.pop()
	kit.drum(Vector3(BRANCH, STUB, 1.900), Vector3.BACK, 0.168, 0.086, 0.012, 1.0, 28, 3)
	kit.stain(Vector3(BRANCH, STUB, 1.890), 0.20, 0.70)
	kit.use(Stuff.PAINT, Color("4a3529"), 0.20, 0.44)
	kit.ball(Vector3(BRANCH, STUB, 1.976), Vector3(0.128, 0.128, 0.052), 22, 8)
	kit.stain(Vector3(BRANCH, STUB, 2.02), 0.14, 0.60)
