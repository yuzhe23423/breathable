extends RefCounted
## The oxygen generator: a tall enamelled vessel with a painted band, two fan cowls that draw air in, a bolted cap with a vent, a
## bottle at its side, on a thick base with six rubber feet. Its shape is measured off the approved picture, its welds, pipes
## and hoses follow the photograph beside it.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff

const ORANGE := Color("ab4409")
const WHITE := Color("e2ddd3")
const GREY := Color("6b6e73")
const DARK := Color("4b4d50")
const BLACK := Color("2d2e30")
const GAP_TONE := Color("1b1a19")
const RUBBER := Color("272829")
const STEEL := Color("e6e3dc")
const IRON := Color("e8e4de")
const NICKEL := Color("f0ece4")
const COPPER := Color("c07a50")
const BRASS := Color("b59a62")
const CYAN := Color("19d8ff")

const MASK_SIDE := 1024

const BASE := Vector2(0.800, 0.780)
const BASE_CUT := 0.270
const BASE_EDGE := 0.222
const BASE_TOP := 0.258
## The vessel's radius, where its straight wall begins and ends, and the band round it.
const R := 0.600
const LOW := 0.575
const HIGH := 2.280
const BAND_LOW := 1.286
const BAND_HIGH := 1.757
const SEAM := 1.2345
const NECK := Vector2(0.480, 2.490)
const COWL_Y := 1.915
const COWL := 0.240
const COWL_OUT := 0.790
const FAN_SPEED := 1.0
const FEET: Array[Vector2] = [Vector2(-0.740, 0.690), Vector2(0.700, 0.720), Vector2(0.035, 0.830), Vector2(-0.850, -0.440), Vector2(0.800, -0.470), Vector2(0.0, -0.820)]
const BOTTLE := Vector2(0.795, 0.405)
const BOTTLE_R := 0.128
const SHELF := 0.150
## How far the legs reach down where the ground falls away.
const DOWN := -0.75


static func build(kit: Kit) -> void:
	_base(kit)
	for foot in FEET:
		_foot(kit, foot)
	_vessel(kit)
	_cap(kit)
	_vent(kit)
	for q: Array in [[-90.0, "fan_side"], [0.0, "fan_front"]]:
		_cowl(kit, deg_to_rad(q[0]), q[1])
	_hatch(kit)
	_strips(kit)
	_lamp(kit)
	_bottle(kit)
	_pipes(kit)
	_back(kit)
	_legs(kit)


# The way out from the middle at `angle` round (from +z toward +x), and a place on a drum of radius `r` round it.
static func _out(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, cos(angle))


static func _at(degrees: float, r: float, y: float) -> Vector3:
	return _out(deg_to_rad(degrees)) * r + Vector3.UP * y


static func _oct(half: Vector2, inset: float, cut: float) -> PackedVector2Array:
	return Kit.oct((half.x - inset) * 2.0, (half.y - inset) * 2.0, cut)


# A weld that runs right round the vessel where two faces meet, standing out along `out` (outward, up), with the rust that creeps
# out of it.
static func _ring_weld(kit: Kit, r: float, y: float, half: float, out: Vector2, rust: float) -> void:
	var path := PackedVector3Array()
	var outs := PackedVector3Array()
	for k in 65:
		var a := k * 360.0 / 64.0
		path.append(_at(a, r, y))
		outs.append(_at(a, out.x, out.y))
	kit.bead(path, outs, half, 0.75, true)
	for k in 12:
		kit.stain_along(_at(k * 30.0, r, y), _at(k * 30.0 + 30.0, r, y), kit.rand(0.035, 0.065), rust * kit.rand(0.9, 1.25))


static func _base(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.26, 0.40)
	kit.tiers([_oct(BASE, 0.012, BASE_CUT), _oct(BASE, 0.0, BASE_CUT), _oct(BASE, 0.0, BASE_CUT), _oct(BASE, 0.010, BASE_CUT - 0.003), _oct(BASE, 0.115, 0.235), _oct(BASE, 0.40, 0.12)],
		[0.0, 0.012, BASE_EDGE - 0.009, BASE_EDGE, BASE_TOP, BASE_TOP], 0, 0.011)
	kit.use(Stuff.CAST, IRON, 0.5)
	for q: Vector2 in [Vector2(-0.585, 0.560), Vector2(-0.470, 0.650), Vector2(0.420, 0.660), Vector2(-0.655, -0.330), Vector2(-0.655, 0.250), Vector2(-0.30, 0.668), Vector2(0.28, 0.668), Vector2(0.655, -0.20), Vector2(0.655, 0.10),
			Vector2(0.560, -0.560), Vector2(-0.560, -0.560), Vector2(0.30, -0.665), Vector2(-0.30, -0.665)]:
		kit.bolt(Vector3(q.x, BASE_TOP, q.y), Vector3.UP, 0.0235, 0.8)
	for k in 16:
		var a := kit.rand(0.0, TAU)
		kit.stain(_out(a) * kit.rand(0.52, 0.72) + Vector3.UP * BASE_TOP, kit.rand(0.08, 0.20), kit.rand(0.30, 0.55))
	# a shelf at the side for the bottle
	kit.use(Stuff.PAINT, ORANGE, 0.30, 0.40)
	kit.block(Vector3(0.858, SHELF - 0.012, BOTTLE.y), Vector3(0.165, 0.024, 0.340), 0.005, 1.0, Basis.IDENTITY, [Vector3.LEFT])
	for side: float in [-1.0, 1.0]:
		var a := Vector3(0.798, SHELF - 0.024, BOTTLE.y + 0.150 * side)
		var out := Vector3.BACK * 0.006
		kit.solid([PackedVector3Array([a + out, a + Vector3.RIGHT * 0.125 + out, a + Vector3.DOWN * 0.085 + out]), PackedVector3Array([a - out, a + Vector3.RIGHT * 0.125 - out, a + Vector3.DOWN * 0.085 - out]),
			PackedVector3Array([a + Vector3.RIGHT * 0.125 + out, a + Vector3.RIGHT * 0.125 - out, a + Vector3.DOWN * 0.085 - out, a + Vector3.DOWN * 0.085 + out])] as Array[PackedVector3Array], 0.003, 1.0,
			PackedVector3Array([Vector3.BACK, Vector3.FORWARD, Vector3(1.0, -1.4, 0.0)]))


# A foot: a ribbed rubber boot on the ground, a bracket from the base over it, and the nut and stud that level it.
static func _foot(kit: Kit, at: Vector2) -> void:
	var c := Vector3(at.x, 0.0, at.y)
	kit.use(Stuff.RUBBER, RUBBER, 0.25, 0.28)
	kit.clean(0.30)
	kit.push(Transform3D(Basis.IDENTITY, c))
	kit.spin(PackedVector2Array([Vector2(0.146, 0.0), Vector2(0.152, 0.010), Vector2(0.152, 0.040), Vector2(0.144, 0.052), Vector2(0.125, 0.060), Vector2(0.125, 0.066), Vector2(0.137, 0.073), Vector2(0.140, 0.082), Vector2(0.139, 0.098), Vector2(0.131, 0.106),
		Vector2(0.112, 0.112), Vector2(0.112, 0.118), Vector2(0.123, 0.125), Vector2(0.125, 0.134), Vector2(0.123, 0.149), Vector2(0.115, 0.157), Vector2(0.094, 0.161), Vector2(0.0, 0.161)]), 0.0, 0.0, 20, 0.0, TAU, 75.0)
	kit.pop()
	var inward := -c.normalized()
	if absf(at.x) < 0.1:
		inward = Vector3(0.0, 0.0, -signf(at.y))
	var turn := Basis(Vector3.UP.cross(inward), Vector3.UP, inward)
	kit.use(Stuff.PAINT, DARK, 0.35)
	kit.push(Transform3D(turn, c))
	kit.prism(PackedVector2Array([Vector2(-0.088, 0.230), Vector2(0.088, 0.230), Vector2(0.088, 0.0), Vector2(0.062, -0.062), Vector2(-0.062, -0.062), Vector2(-0.088, 0.0)]), 0.159, 0.176, 3, 0.004)
	kit.pop()
	kit.use(Stuff.CAST, Color("8f8b86"), 0.35)
	kit.clean(0.6)
	kit.nut(c + Vector3.UP * 0.176, Vector3.UP, 0.078, 0.012)
	kit.nut(c + Vector3.UP * 0.186, Vector3.UP, 0.066, 0.052)
	kit.nut(c + Vector3.UP * 0.238, Vector3.UP, 0.040, 0.026)
	kit.stain(c + Vector3.UP * 0.18, 0.13, 0.6)


# --- the vessel ---

static func _vessel(kit: Kit) -> void:
	kit.use(Stuff.PAINT, WHITE, 0.07, 0.62)
	# a flared foot, the cone up from it, and the wall in three coats
	kit.spin(PackedVector2Array([Vector2(0.505, BASE_TOP), Vector2(0.505, 0.272), Vector2(0.472, 0.318), Vector2(0.476, 0.330), Vector2(0.588, 0.552), Vector2(R, LOW), Vector2(R, SEAM - 0.0045), Vector2(R - 0.006, SEAM), Vector2(R, SEAM + 0.0045), Vector2(R, BAND_LOW)]), 0.006, 0.7, 64)
	kit.spin(PackedVector2Array([Vector2(R, BAND_HIGH), Vector2(R, HIGH), Vector2(0.590, 2.299), Vector2(NECK.x + 0.004, NECK.y - 0.006), Vector2(NECK.x, NECK.y), Vector2(NECK.x, 2.515)]), 0.006, 0.7, 64)
	kit.use(Stuff.PAINT, ORANGE, 0.10, 0.42)
	kit.spin(PackedVector2Array([Vector2(R + 0.0004, BAND_LOW), Vector2(R + 0.0004, BAND_HIGH)]), 0.004, 0.7, 64)
	_ring_weld(kit, 0.507, BASE_TOP + 0.002, 0.0150, Vector2(1.0, 0.9), 0.95)
	_ring_weld(kit, R - 0.002, HIGH + 0.004, 0.0125, Vector2(1.0, 0.45), 0.85)
	_ring_weld(kit, R - 0.004, LOW - 0.010, 0.0110, Vector2(1.0, -0.30), 0.60)
	# what has run down the enamel
	for k in 26:
		var a := kit.rand(0.0, 360.0)
		var y: float = [HIGH - 0.01, BAND_LOW, SEAM, LOW + 0.6][k % 4]
		kit.drip(_at(a, R, y), _at(a + kit.rand(1.0, 6.0), R, y), kit.rand(0.10, 0.34), 0.016, kit.rand(0.22, 0.48))
	kit.stain_along(_at(-120.0, 0.50, 0.30), _at(-60.0, 0.50, 0.30), 0.10, 0.45)
	_plate(kit, "plate_o2gen", -44.0, 1.020, 0.200)
	_plate(kit, "oxygen", 36.0, 0.930, 0.190)


# The plate `id` on the vessel's wall at `degrees` round and height `y`, on a backing screwed down at its corners.
static func _plate(kit: Kit, id: String, degrees: float, y: float, wide: float) -> void:
	var cell: Rect2i = Kit.Marks.CELLS[id]
	var high := wide * cell.size.y / cell.size.x
	var out := _out(deg_to_rad(degrees))
	var turn := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var proud := R + 0.002
	kit.use(Stuff.BRUSHED, Color("c9c6c0"), 0.2, 0.55)
	kit.block(out * (proud - 0.006) + Vector3.UP * y, Vector3(wide + 0.022, high + 0.022, 0.016), 0.003, 0.5, turn, [Vector3.FORWARD])
	kit.mark(id, out * (proud + 0.0028) + Vector3.UP * y, out, wide)
	kit.stain(out * R + Vector3.UP * (y - high * 0.6), wide * 0.7, 0.3)


static func _cap(kit: Kit) -> void:
	# the flange's lower half, the joint, and the cap with its ledge for the bolts
	kit.use(Stuff.PAINT, WHITE, 0.12, 0.60)
	kit.spin(PackedVector2Array([Vector2(NECK.x, 2.500), Vector2(0.532, 2.512), Vector2(0.598, 2.588), Vector2(0.603, 2.600), Vector2(0.603, 2.612), Vector2(0.592, 2.616)]), 0.004, 1.0, 64)
	kit.use(Stuff.RUBBER, BLACK, 0.1)
	kit.spin(PackedVector2Array([Vector2(0.592, 2.614), Vector2(0.592, 2.626)]), 0.002, 0.0, 48)
	kit.use(Stuff.PAINT, WHITE, 0.10, 0.60)
	kit.spin(PackedVector2Array([Vector2(0.592, 2.624), Vector2(0.603, 2.628), Vector2(0.603, 2.644), Vector2(0.572, 2.712), Vector2(0.562, 2.720), Vector2(0.506, 2.722)]), 0.004, 1.0, 64)
	kit.spin(PackedVector2Array([Vector2(0.508, 2.7215), Vector2(0.498, 2.727), Vector2(0.455, 2.776), Vector2(0.385, 2.828), Vector2(0.300, 2.878), Vector2(0.210, 2.918), Vector2(0.120, 2.942)]), 0.004, 1.0, 44)
	kit.use(Stuff.CAST, IRON, 0.5)
	for k in 18:
		kit.bolt(_at(k * 20.0 + 6.0, 0.536, 2.7215), Vector3.UP, 0.0165, 0.9)
	kit.use(Stuff.CAST, Color("c8c3ba"), 0.4)
	for k in 18:
		kit.nut(_at(k * 20.0 + 6.0, 0.536, 2.516), Vector3.DOWN, 0.015, 0.016)
	_ring_weld(kit, 0.486, 2.500, 0.0130, Vector2(1.0, 0.25), 0.95)
	for k in 12:
		kit.stain_along(_at(k * 30.0, 0.503, 2.724), _at(k * 30.0 + 30.0, 0.503, 2.724), kit.rand(0.045, 0.075), kit.rand(0.8, 1.4))
	for k in 9:
		var a := kit.rand(0.0, 360.0)
		kit.drip(_at(a, 0.603, 2.630), _at(a + 3.0, 0.603, 2.630), kit.rand(0.05, 0.10), 0.014, 0.6)


static func _vent(kit: Kit) -> void:
	kit.use(Stuff.PAINT, WHITE, 0.2)
	kit.spin(PackedVector2Array([Vector2(0.132, 2.930), Vector2(0.132, 2.958), Vector2(0.126, 2.964), Vector2(0.070, 2.964)]), 0.004, 1.0, 28)
	kit.use(Stuff.CAST, IRON, 0.5)
	for k in 6:
		kit.bolt(_at(k * 60.0 + 14.0, 0.106, 2.964), Vector3.UP, 0.0105, 0.7)
	kit.use(Stuff.PAINT, GREY, 0.24, 0.52)
	kit.spin(PackedVector2Array([Vector2(0.084, 2.962), Vector2(0.082, 2.984), Vector2(0.075, 2.992), Vector2(0.075, 3.440)]), 0.004, 0.8, 24)
	# slots under the cap
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	for k in 6:
		var out := _out(TAU * (k + 0.5) / 6.0)
		kit.block(out * 0.0725 + Vector3.UP * 3.385, Vector3(0.036, 0.040, 0.0075), 0.002, 0.0, Basis(Vector3.UP.cross(out), Vector3.UP, out), [Vector3.FORWARD])
	kit.use(Stuff.PAINT, ORANGE, 0.30, 0.42)
	kit.spin(PackedVector2Array([Vector2(0.070, 3.430), Vector2(0.090, 3.430), Vector2(0.095, 3.436), Vector2(0.095, 3.482), Vector2(0.091, 3.492), Vector2(0.060, 3.543), Vector2(0.053, 3.548), Vector2(0.038, 3.548), Vector2(0.034, 3.543), Vector2(0.034, 3.470)]), 0.004, 1.0, 24)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.spin(PackedVector2Array([Vector2(0.034, 3.470), Vector2(0.0, 3.470)]), 0.002, 0.0, 12)
	kit.soot(Vector3(0.0, 3.53, 0.0), Vector3(0.0, 3.57, 0.0), 0.075, 0.55, 1.0)
	kit.drip(_at(-60.0, 0.076, 3.36), _at(-20.0, 0.076, 3.36), 0.26, 0.016, 0.6)
	kit.drip(_at(80.0, 0.076, 3.36), _at(120.0, 0.076, 3.36), 0.30, 0.016, 0.6)
	kit.stain(Vector3(0.0, 2.955, 0.0), 0.20, 0.55)


# --- the fans, and what matches them on the other side ---

# A place on the vessel's wall that looks out along `angle`: y runs out from the vessel's middle, x is up.
static func _facing_out(angle: float) -> Transform3D:
	return Transform3D(Kit.facing(_out(angle)), Vector3.UP * COWL_Y)


# The weld where a sleeve of radius `r` meets the vessel.
static func _sleeve_weld(kit: Kit, r: float) -> void:
	var path := PackedVector3Array()
	var outs := PackedVector3Array()
	for k in 41:
		var a := TAU * k / 40.0
		path.append(Vector3(cos(a) * r, sqrt(R * R - pow(sin(a) * r, 2.0)), sin(a) * r))
		outs.append(Vector3(cos(a), 0.0, sin(a)) + Vector3(0.0, path[k].y, path[k].z) / R)
	kit.bead(path, outs, 0.0140, 0.75, true)
	for k in 10:
		kit.stain_along(path[k * 4], path[k * 4 + 4], kit.rand(0.035, 0.065), kit.rand(0.9, 1.25))


static func _cowl(kit: Kit, angle: float, fan: String) -> void:
	kit.push(_facing_out(angle))
	kit.use(Stuff.PAINT, WHITE, 0.10, 0.60)
	kit.spin(PackedVector2Array([Vector2(COWL - 0.006, 0.54), Vector2(COWL - 0.006, COWL_OUT - 0.040)]), 0.0, 1.0, 40)
	# a rolled steel rim, and the duct behind it
	kit.use(Stuff.STEEL, Color("a4a7ab"), 0.35, 0.58)
	kit.spin(PackedVector2Array([Vector2(COWL - 0.006, COWL_OUT - 0.050), Vector2(COWL, COWL_OUT - 0.044), Vector2(COWL, COWL_OUT - 0.008), Vector2(COWL - 0.007, COWL_OUT), Vector2(0.196, COWL_OUT), Vector2(0.189, COWL_OUT - 0.007)]), 0.003, 0.30, 40)
	kit.use(Stuff.STEEL, Color("857a70"), 0.95, 0.40)
	kit.spin(PackedVector2Array([Vector2(0.189, COWL_OUT - 0.006), Vector2(0.189, 0.640)]), 0.0, 0.0, 32)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.spin(PackedVector2Array([Vector2(0.189, 0.640), Vector2(0.0, 0.640)]), 0.0, 0.0, 20)
	_sleeve_weld(kit, COWL - 0.004)
	kit.use(Stuff.STEEL, Color("d6d3cc"), 0.35, 0.66)
	kit.guard(Vector3(0.0, COWL_OUT - 0.004, 0.0), Vector3.UP, 0.190, 6, 8, 0.0024, 0.012)
	kit.use(Stuff.STEEL, Color("6f6a64"), 0.75, 0.45)
	kit.rotor(fan, 0.718, 0.060, 0.176, 6, 0.004, FAN_SPEED)
	kit.resume("body")
	kit.pop()
	# rust runs from the cowl down over the band
	for k in 5:
		var way := angle + kit.rand(-0.34, 0.34)
		var from := _out(way) * R + Vector3.UP * (COWL_Y - sqrt(maxf(0.0, COWL * COWL - pow(sin(way - angle) * R, 2.0))))
		kit.drip(from, from + Vector3.UP.cross(_out(way)) * 0.02, kit.rand(0.12, 0.34), 0.017, kit.rand(0.35, 0.65))


# A way in for whoever mends it: a short neck with a bolted cover.
static func _hatch(kit: Kit) -> void:
	kit.push(_facing_out(PI * 0.5))
	kit.use(Stuff.PAINT, WHITE, 0.10, 0.60)
	kit.spin(PackedVector2Array([Vector2(0.158, 0.56), Vector2(0.158, 0.618), Vector2(0.190, 0.621), Vector2(0.190, 0.634), Vector2(0.182, 0.636)]), 0.003, 1.0, 36)
	kit.use(Stuff.RUBBER, BLACK, 0.1)
	kit.spin(PackedVector2Array([Vector2(0.182, 0.634), Vector2(0.182, 0.641)]), 0.0, 0.0, 28)
	kit.use(Stuff.PAINT, WHITE.darkened(0.03), 0.14, 0.60)
	kit.spin(PackedVector2Array([Vector2(0.184, 0.640), Vector2(0.190, 0.643), Vector2(0.190, 0.656), Vector2(0.184, 0.660), Vector2(0.136, 0.660), Vector2(0.124, 0.666), Vector2(0.070, 0.676), Vector2(0.0, 0.679)]), 0.003, 1.0, 36)
	kit.use(Stuff.CAST, IRON, 0.5)
	for k in 10:
		var a := TAU * k / 10.0
		kit.bolt(Vector3(cos(a) * 0.162, 0.660, sin(a) * 0.162), Vector3.UP, 0.0120, 0.8)
	kit.use(Stuff.STEEL, STEEL, 0.4, 0.6)
	kit.tube(Kit.bend(PackedVector3Array([Vector3(0.0, 0.672, -0.055), Vector3(0.0, 0.710, -0.055), Vector3(0.0, 0.710, 0.055), Vector3(0.0, 0.672, 0.055)]), 0.020, 4), 0.0080, 8, 0.0, 0, false, false)
	_sleeve_weld(kit, 0.160)
	kit.pop()


# --- lights ---

static func _strips(kit: Kit) -> void:
	var slope := (Vector2(NECK.x, NECK.y) - Vector2(R, HIGH)).normalized()
	for a: float in [-90.0, 0.0, 90.0, 180.0]:
		_strip(kit, a, Vector2(0.5905, 2.2985) + slope * 0.056, slope)
		_strip(kit, a, Vector2(R, LOW + 0.034), Vector2(0.0, 1.0))


# A curved light behind glass on the wall at `degrees` round, its middle at `at` (radius, height), rising along `up`.
static func _strip(kit: Kit, degrees: float, at: Vector2, up: Vector2) -> void:
	const HALF := 0.0170
	const EDGE := 0.0060
	const SWEEP := 27.0
	var out := Vector2(up.y, -up.x)
	var from := deg_to_rad(degrees - SWEEP * 0.5)
	kit.use(Stuff.PAINT, DARK, 0.25)
	for side: float in [-1.0, 1.0]:
		var a := at + up * (HALF * side if side > 0.0 else -HALF - EDGE)
		kit.spin(PackedVector2Array([a - out * 0.002, a + out * 0.0055, a + up * EDGE + out * 0.0055, a + up * EDGE - out * 0.002]), 0.0015, 0.8, 7, from, deg_to_rad(SWEEP))
	for end: float in [-1.0, 1.0]:
		var way := _out(deg_to_rad(degrees + SWEEP * 0.5 * end))
		var y := Vector3.UP * up.y + way * up.x
		var z := way * out.x + Vector3.UP * out.y
		kit.block(way * at.x + Vector3.UP * at.y + z * 0.0015, Vector3(0.010, (HALF + EDGE) * 2.0, 0.0085), 0.0015, 0.8, Basis(y.cross(z), y, z))
	kit.use(Stuff.RUBBER, CYAN, 0.0, 0.92)
	kit.light(1.15, 0.12)
	kit.spin(PackedVector2Array([at - up * HALF + out * 0.0018, at + up * HALF + out * 0.0018]), 0.001, 0.0, 7, from, deg_to_rad(SWEEP))


static func _lamp(kit: Kit) -> void:
	var out := _out(deg_to_rad(-44.0))
	kit.push(Transform3D(Kit.facing(out), out * (R - 0.006) + Vector3.UP * 2.165))
	kit.use(Stuff.CAST, Color("77756f"), 0.35, 0.6)
	kit.spin(PackedVector2Array([Vector2(0.066, 0.0), Vector2(0.066, 0.014), Vector2(0.062, 0.026), Vector2(0.055, 0.032), Vector2(0.048, 0.032), Vector2(0.043, 0.018)]), 0.003, 0.8, 28)
	kit.stain(Vector3(0.0, 0.006, 0.0), 0.13, 0.55)
	kit.signal_lamp("status", "status", Vector3(0.0, 0.018, 0.0), Vector3(0.0435, 0.026, 0.0435))
	kit.pop()


# --- the bottle and the pipework ---

static func _bottle(kit: Kit) -> void:
	var c := Vector3(BOTTLE.x, 0.0, BOTTLE.y)
	kit.push(Transform3D(Basis.IDENTITY, c))
	kit.use(Stuff.PAINT, GREY, 0.22, 0.55)
	kit.spin(PackedVector2Array([Vector2(0.060, SHELF), Vector2(0.092, SHELF + 0.004), Vector2(0.119, SHELF + 0.030), Vector2(BOTTLE_R, SHELF + 0.066), Vector2(BOTTLE_R, 0.420)]), 0.004, 0.8, 26)
	kit.spin(PackedVector2Array([Vector2(BOTTLE_R, 0.555), Vector2(BOTTLE_R, 0.700), Vector2(0.121, 0.742), Vector2(0.098, 0.782), Vector2(0.066, 0.808), Vector2(0.046, 0.818)]), 0.004, 0.8, 26)
	kit.use(Stuff.PAINT, ORANGE, 0.20, 0.42)
	kit.spin(PackedVector2Array([Vector2(BOTTLE_R + 0.0004, 0.420), Vector2(BOTTLE_R + 0.0004, 0.555)]), 0.003, 0.8, 26)
	# the valve in its neck
	kit.use(Stuff.CAST, BRASS, 0.15, 0.80)
	kit.drum(Vector3.UP * 0.812, Vector3.UP, 0.046, 0.030, 0.003, 0.7, 18)
	kit.nut(Vector3.UP * 0.842, Vector3.UP, 0.043, 0.030)
	kit.pop()
	# straps to a post on the base
	var inward := -c.normalized()
	var turn := Basis(Vector3.UP.cross(inward), Vector3.UP, inward)
	kit.use(Stuff.PAINT, DARK, 0.30)
	kit.block(c + inward * (BOTTLE_R + 0.030) + Vector3.UP * 0.480, Vector3(0.044, 0.460, 0.032), 0.004, 1.0, turn, [Vector3.DOWN])
	kit.use(Stuff.STEEL, STEEL, 0.4)
	for y: float in [0.335, 0.650]:
		var ring := PackedVector3Array([c + turn * Vector3(0.030, y, BOTTLE_R + 0.020)])
		for k in 21:
			var a := lerpf(0.24, TAU - 0.24, k / 20.0)
			ring.append(c + turn * Vector3(sin(a) * (BOTTLE_R + 0.001), y, cos(a) * (BOTTLE_R + 0.001)))
		ring.append(c + turn * Vector3(-0.030, y, BOTTLE_R + 0.020))
		kit.strap(ring, Vector3.UP, 0.024, 0.0035, c + turn * Vector3(0.20, y, BOTTLE_R + 0.020))
		kit.block(c + turn * Vector3(0.0, y, BOTTLE_R + 0.018), Vector3(0.074, 0.030, 0.012), 0.002, 1.0, turn)
	# the pipe up out of it and over into the vessel
	kit.use(Stuff.PAINT, GREY.darkened(0.15), 0.25, 0.50)
	var top := c + Vector3.UP * 0.860
	var bend := c + Vector3.UP * 1.010
	var wall := inward * -(R + 0.090) + Vector3.UP * 1.010
	kit.tube(Kit.bend(PackedVector3Array([top, bend, wall]), 0.115, 8), 0.0370, 14, 0.0, 0, false, false)
	kit.use(Stuff.CAST, Color("8f8b86"), 0.35)
	kit.drum(top + Vector3.UP * -0.004, Vector3.UP, 0.049, 0.024, 0.003, 0.8, 18)
	kit.use(Stuff.PAINT, DARK, 0.25)
	kit.block(inward * -(R + 0.040) + Vector3.UP * 1.010, Vector3(0.115, 0.125, 0.115), 0.008, 1.0, turn)
	kit.use(Stuff.CAST, IRON, 0.4)
	for q: Vector2 in [Vector2(-0.040, 0.045), Vector2(0.040, 0.045), Vector2(-0.040, -0.045), Vector2(0.040, -0.045)]:
		kit.screw(inward * -(R + 0.0975) + Vector3.UP.cross(inward) * q.x + Vector3.UP * (1.010 + q.y), -inward, 0.0080, 0.4)
	kit.stain(_at(63.0, R, 0.93), 0.13, 0.55)


# A path round the vessel at `r` from its middle, through places given as (degrees, height).
static func _along_wall(r: float, stops: Array[Vector2]) -> PackedVector3Array:
	var curve := Curve2D.new()
	for k in stops.size():
		var slope := (stops[mini(k + 1, stops.size() - 1)] - stops[maxi(k - 1, 0)]) / 6.0
		curve.add_point(stops[k], -slope, slope)
	var path := PackedVector3Array()
	for k in stops.size() - 1:
		for s in 8:
			var p := curve.sample(k, s / 8.0)
			path.append(_at(p.x, r, p.y))
	path.append(_at(stops[-1].x, r, stops[-1].y))
	return path


static func _pipes(kit: Kit) -> void:
	# a braided hose under the front cowl, from a union on the wall round to the bottle's junction
	kit.use(Stuff.BRAID, Color("c4bdb0"), 0.12, 0.60)
	var hose := _along_wall(R + 0.030, [Vector2(-21.0, 1.455), Vector2(-9.0, 1.432), Vector2(8.0, 1.420), Vector2(26.0, 1.452), Vector2(42.0, 1.440), Vector2(55.0, 1.330), Vector2(62.0, 1.170), Vector2(63.0, 1.085)])
	kit.tube(hose, 0.0165, 10, 0.0, 3, false, false)
	kit.use(Stuff.CAST, BRASS, 0.12, 0.82)
	_union(kit, hose[0], (hose[1] - hose[0]).normalized())
	_union(kit, hose[hose.size() - 1], (hose[hose.size() - 2] - hose[hose.size() - 1]).normalized())
	# a copper line that comes out below it, runs a little way round and drops to the base
	kit.use(Stuff.STEEL, COPPER, 0.04, 0.80)
	var line := _along_wall(R + 0.022, [Vector2(-14.0, 1.165), Vector2(-4.0, 1.165), Vector2(6.0, 1.165), Vector2(14.0, 1.160)])
	line.append_array(PackedVector3Array([_at(18.0, R + 0.024, 1.138), _at(19.4, R + 0.026, 1.098), _at(19.8, R + 0.028, 1.050), _at(19.8, R + 0.030, 0.700), _at(19.8, R + 0.030, 0.360)]))
	kit.tube(line, 0.0125, 10, 0.0, 0, false, false)
	kit.use(Stuff.CAST, BRASS, 0.12, 0.82)
	_union(kit, line[0], (line[1] - line[0]).normalized())
	kit.nut(_at(19.8, R + 0.030, 0.352), Vector3.UP, 0.024, 0.030)
	kit.drum(_at(19.8, R + 0.030, 0.318), Vector3.UP, 0.018, 0.036, 0.002, 0.6, 12)
	kit.nut(_at(19.8, R + 0.030, BASE_TOP), Vector3.UP, 0.031, 0.034)
	kit.nut(_at(19.8, R + 0.030, BASE_TOP + 0.034), Vector3.UP, 0.025, 0.026)
	for q: Array in [[8.0, 1.4205, 0.0165, 0.030], [42.0, 1.440, 0.0165, 0.030], [4.0, 1.165, 0.0125, 0.022]]:
		_clamp(kit, q[0], q[1], q[2], q[3], false)
	for y: float in [0.950, 0.640]:
		_clamp(kit, 19.8, y, 0.0125, 0.029, true)
	kit.stain(_at(19.8, R + 0.03, BASE_TOP), 0.13, 0.6)


# Where a hose or pipe leaves the wall at `at`, heading along `way`: a plug in the wall, an elbow and a nut.
static func _union(kit: Kit, at: Vector3, way: Vector3) -> void:
	var out := Vector3(at.x, 0.0, at.z).normalized()
	var foot := out * (R - 0.004) + Vector3.UP * at.y
	kit.nut(foot, out, 0.029, 0.014)
	kit.ball(at, Vector3.ONE * 0.0225, 10, 6)
	kit.drum(at, way, 0.0185, 0.030, 0.002, 0.6, 12)
	kit.nut(at + way * 0.026, way, 0.0235, 0.026)
	kit.stain(foot, 0.075, 0.6)


# A clamp that holds a pipe of radius `r` to the wall, `off` metres out: a saddle across it with a screw each side.
static func _clamp(kit: Kit, degrees: float, y: float, r: float, off: float, upright: bool) -> void:
	var out := _out(deg_to_rad(degrees))
	var side := Vector3.UP.cross(out)
	var over := side if upright else Vector3.UP
	var along := Vector3.UP if upright else side
	var c := out * R + Vector3.UP * y
	kit.use(Stuff.STEEL, STEEL, 0.45, 0.55)
	var path := PackedVector3Array([c + over * (r + 0.040), c + over * (r + 0.004)])
	for k in 9:
		var a := PI * k / 8.0
		path.append(c + out * (off + sin(a) * r) + over * cos(a) * r)
	path.append_array(PackedVector3Array([c - over * (r + 0.004), c - over * (r + 0.040)]))
	kit.strap(path, along, 0.026, 0.0035, path[0] + out)
	kit.use(Stuff.CAST, IRON, 0.4)
	for s: float in [-1.0, 1.0]:
		kit.screw(c + over * s * (r + 0.022) + out * 0.0035, out, 0.0075, 0.8)


# The back: the vessel's long weld, a riser with its clamps, and the cable that feeds it.
static func _back(kit: Kit) -> void:
	kit.bead(PackedVector3Array([_at(135.0, R, LOW), _at(135.0, R, 1.0), _at(135.0, R, 1.5), _at(135.0, R, HIGH)]), PackedVector3Array([_out(deg_to_rad(135.0))]), 0.0120, 0.6)
	kit.stain_along(_at(135.0, R, LOW), _at(135.0, R, HIGH), 0.045, 1.2)
	kit.use(Stuff.PAINT, GREY, 0.25, 0.50)
	var riser := PackedVector3Array([_at(160.0, R + 0.042, BASE_TOP), _at(160.0, R + 0.042, 2.060), _at(160.0, R - 0.03, 2.060)])
	kit.tube(Kit.bend(riser, 0.060, 6), 0.0270, 12, 0.0, 0, false, false)
	kit.use(Stuff.CAST, Color("8f8b86"), 0.35)
	kit.drum(_at(160.0, R + 0.042, BASE_TOP), Vector3.UP, 0.046, 0.016, 0.003, 0.8, 18)
	kit.drum(_at(160.0, R - 0.006, 2.060), _out(deg_to_rad(160.0)), 0.046, 0.014, 0.003, 0.8, 18)
	for y: float in [0.80, 1.52]:
		_clamp(kit, 160.0, y, 0.0270, 0.042, true)
	_plate(kit, "small_b", 213.0, 1.000, 0.180)
	# a box on the wall, and the cable down from it into the base
	kit.use(Stuff.PAINT, DARK, 0.25)
	var out := _out(deg_to_rad(187.0))
	kit.block(out * (R + 0.034) + Vector3.UP * 1.450, Vector3(0.180, 0.250, 0.096), 0.008, 1.0, Basis(Vector3.UP.cross(out), Vector3.UP, out), [Vector3.FORWARD])
	kit.use(Stuff.CAST, IRON, 0.4)
	for q: Vector2 in [Vector2(-0.074, 0.108), Vector2(0.074, 0.108), Vector2(-0.074, -0.108), Vector2(0.074, -0.108)]:
		kit.screw(out * (R + 0.082) + Vector3.UP.cross(out) * q.x + Vector3.UP * (1.450 + q.y), out, 0.0085, 0.3)
	kit.mark("volts", out * (R + 0.0828) + Vector3.UP * 1.450, out, 0.110)
	kit.use(Stuff.CAST, NICKEL, 0.30, 0.80)
	kit.nut(out * (R + 0.040) + Vector3.UP * 1.325, Vector3.DOWN, 0.030, 0.022)
	kit.nut(out * (R + 0.040) + Vector3.UP * 1.303, Vector3.DOWN, 0.025, 0.020)
	kit.nut(out * (R + 0.080) + Vector3.UP * BASE_TOP, Vector3.UP, 0.034, 0.024)
	kit.nut(out * (R + 0.080) + Vector3.UP * (BASE_TOP + 0.024), Vector3.UP, 0.028, 0.020)
	kit.use(Stuff.BRAID, Color("a59c8c"), 0.15, 0.42)
	kit.tube(Kit.hang(out * (R + 0.040) + Vector3.UP * 1.290, Vector3.DOWN * 0.30, out * (R + 0.080) + Vector3.UP * (BASE_TOP + 0.036), Vector3.UP * 0.34 + Vector3.UP.cross(out) * 0.10, 0.0, 16), 0.0165, 10, 0.0, 3, false, false)


## What only shows where the ground falls away: a frame under the base, and under each foot the leg it stands on.
static func _legs(kit: Kit) -> void:
	kit.body("under")
	kit.detail(0.4)
	kit.use(Stuff.PAINT, DARK, 0.6)
	kit.plane(PackedVector3Array([Vector3(-0.60, 0.004, -0.58), Vector3(0.60, 0.004, -0.58), Vector3(0.60, 0.004, 0.58), Vector3(-0.60, 0.004, 0.58)]), Vector3.DOWN)
	for side: float in [-1.0, 1.0]:
		kit.block(Vector3(0.0, -0.036, 0.50 * side), Vector3(1.24, 0.072, 0.060), 0.006, 1.0, Basis.IDENTITY, [Vector3.UP])
		kit.block(Vector3(0.56 * side, -0.036, 0.0), Vector3(0.060, 0.072, 0.94), 0.006, 1.0, Basis.IDENTITY, [Vector3.UP, Vector3.BACK, Vector3.FORWARD])
	for foot in FEET:
		var c := Vector3(foot.x, 0.0, foot.y)
		kit.use(Stuff.STEEL, Color("8c8884"), 0.6)
		kit.drum(c + Vector3.UP * -0.018, Vector3.UP, 0.140, 0.019, 0.003, 1.0, 20, 2)
		kit.use(Stuff.PAINT, ORANGE.darkened(0.10), 0.5)
		kit.drum(c + Vector3.UP * -0.170, Vector3.UP, 0.058, 0.154, 0.004, 1.0, 14, 2)
		kit.use(Stuff.STEEL, STEEL, 0.7)
		kit.drum(c + Vector3.UP * DOWN, Vector3.UP, 0.040, -0.160 - DOWN, 0.004, 0.6, 12, 0)
	kit.resume("body")
	kit.detail(1.0)
