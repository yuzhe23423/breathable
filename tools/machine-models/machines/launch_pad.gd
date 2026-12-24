extends RefCounted
## The launch pad: a slab of cast concrete with a painted ring and edges, a steel cross in its middle and a lamp on a post at each
## corner. The hopper stands on it at the height of the ground under its middle, so the slab is never raised: it reaches far enough
## down to close over a slope. Measured off the approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024

const CONCRETE := Color("bab3aa")
const ORANGE := Color("ab5402")
const CROSS := Color("393a37")
const FLANGE := Color("565755")
const ZINC := Color("fbfcfc")
const AMBER := Color("de4a0c")

## Half the slab's width, how high it stands, how deep it reaches, and what its corners and its upper edge take off (across, down).
const HALF := 3.0
const TOP := MachineModels.PAD_TOP
const DEEP := -1.0
const CUT := 0.193
const EDGE := Vector2(0.093, 0.090)
## The painted edges: half their length, and how far in from the side they reach.
const STRIPE := 1.814
const STRIPE_IN := 0.257
## Paint stands this much proud of the stone.
const COAT := 0.0016
const RING := Vector2(1.514, 1.857)
const RING_SIDES := 72
## The steel cross: half the length and half the width of its arms, and its thickness.
const ARM := Vector2(0.830, 0.141)
const PLATE := 0.008
## The posts' distance from the middle along each side.
const POST := 2.600
## How high over the slab the bulb's middle burns, and its size: radius, half its height, how far the lamp's floor lies under it.
const BULB := 1.086
const BULB_SIZE := Vector3(0.056, 0.076, 0.142)


static func build(kit: Kit) -> void:
	kit.neat = true
	_slab(kit)
	_paint(kit)
	_cross(kit)
	for corner in _corners():
		_post(kit, corner)
	_lines(kit)
	_glass(kit)


static func _corners() -> PackedVector3Array:
	return PackedVector3Array([Vector3(-POST, TOP, -POST), Vector3(POST, TOP, -POST), Vector3(POST, TOP, POST), Vector3(-POST, TOP, POST)])


static func _outline(half: float, cut: float) -> PackedVector2Array:
	var c := half - cut
	return PackedVector2Array([Vector2(-c, half), Vector2(c, half), Vector2(half, c), Vector2(half, -c), Vector2(c, -half), Vector2(-c, -half), Vector2(-half, -c), Vector2(-half, c)])


static func _slab(kit: Kit) -> void:
	kit.use(Stuff.CONCRETE, CONCRETE, 0.80, 0.46)
	kit.clean(0.22)
	var plan := _outline(HALF, CUT)
	var upper := Kit.inset(plan, EDGE.x)
	kit.tiers([plan, plan, upper], [DEEP, TOP - EDGE.y, TOP], 1, 0.012, 0.0)
	# where trolleys and boots have knocked pieces out of its edges
	for k in 8:
		var a := plan[k]
		var b := plan[(k + 1) % 8]
		var out := _flat((a + b).normalized(), 0.0)
		for n in maxi(1, roundi(a.distance_to(b) * 1.1)):
			var at := _flat(a.lerp(b, kit.rand(0.0, 1.0)), TOP - EDGE.y)
			kit.rub(at, at + Vector3(kit.rand(-0.02, 0.02), kit.rand(-0.04, 0.0), kit.rand(-0.02, 0.02)), out + Vector3.UP * 0.5, kit.rand(0.022, 0.060), kit.rand(0.9, 1.3))
		var low := _flat(a, TOP - EDGE.y)
		kit.rub(low, low + Vector3.DOWN * 0.03, out + Vector3.UP * 0.4, kit.rand(0.060, 0.095), 1.35)
		var high := _flat(upper[k], TOP)
		kit.rub(high, high, out + Vector3.UP, kit.rand(0.022, 0.040), 1.10)
	# rust the wind has carried off the posts, in long thin drifts across the slab
	for n in 16:
		var at := _flat(Vector2(kit.rand(-2.6, 2.6), kit.rand(-2.6, 2.6)), TOP)
		kit.stain(at, kit.rand(0.15, 0.50), kit.rand(0.25, 0.45))
	kit.stain_along(Vector3(2.35, TOP, -2.25), Vector3(1.35, TOP, -1.95), 0.50, 0.55)
	kit.stain_along(Vector3(-2.2, TOP, 2.2), Vector3(-1.75, TOP, 1.95), 0.50, 0.50)


static func _paint(kit: Kit) -> void:
	kit.use(Stuff.MARKED, ORANGE, 0.30, 0.44)
	kit.clean(0.12)
	for k in RING_SIDES:
		var a := Vector2.from_angle(TAU * k / RING_SIDES)
		var b := Vector2.from_angle(TAU * (k + 1) / RING_SIDES)
		kit.plane(PackedVector3Array([_flat(a * RING.x, TOP + COAT), _flat(b * RING.x, TOP + COAT), _flat(b * RING.y, TOP + COAT), _flat(a * RING.y, TOP + COAT)]), Vector3.UP, k == 0)
	# the edges: over the top, the slope and the side
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, k * PI * 0.5) * Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO))
		var profile := PackedVector2Array([Vector2(HALF + COAT, DEEP), Vector2(HALF + COAT, TOP - EDGE.y + COAT * 0.4), Vector2(HALF - EDGE.x + COAT * 0.4, TOP + COAT), Vector2(HALF - STRIPE_IN, TOP + COAT), Vector2(HALF - STRIPE_IN, DEEP)])
		kit.prism(profile, -STRIPE, STRIPE, 0, 0.012, 0.0)
		for n in 7:
			var x := kit.rand(-STRIPE, STRIPE)
			var edge := Vector3(HALF, x, TOP - EDGE.y) if n % 3 < 2 else Vector3(HALF - EDGE.x, x, TOP)
			kit.rub(edge, edge + Vector3(0.0, kit.rand(0.01, 0.10), 0.0), Vector3(1.0, 0.0, 0.7), kit.rand(0.014, 0.040), kit.rand(1.0, 1.5))
		kit.pop()


static func _flat(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


# The cross the pilot steers for: a flat steel plate rusting along its edges, and what the engine has blown out round it.
static func _cross(kit: Kit) -> void:
	kit.use(Stuff.SPECKLED, CROSS, 0.40, 0.46)
	kit.clean(0.10)
	var l := ARM.x
	var w := ARM.y
	kit.carve(PackedVector2Array([Vector2(-w, l), Vector2(w, l), Vector2(w, w), Vector2(l, w), Vector2(l, -w), Vector2(w, -w), Vector2(w, -l), Vector2(-w, -l), Vector2(-w, -w), Vector2(-l, -w), Vector2(-l, w), Vector2(-w, w)]), TOP - 0.002, TOP + PLATE, 1, 0.0030, 0.0)
	for k in 4:
		var way := Vector2.from_angle(k * PI * 0.5)
		var side := Vector2(-way.y, way.x)
		for s: float in [-1.0, 1.0]:
			kit.stain_along(_flat(way * w + side * w * s, TOP), _flat(way * l + side * w * s, TOP), 0.10, 0.55)
		for n in 3:
			kit.stain(_flat(way * kit.rand(0.2, l) + side * kit.rand(-w, w), TOP + PLATE), kit.rand(0.07, 0.16), kit.rand(0.8, 1.2))
		for n in 3:
			var from := way * (l + kit.rand(-0.05, 0.12)) + side * kit.rand(-w, w) * 1.3
			kit.stain_along(_flat(from, TOP), _flat(from + way * kit.rand(0.0, 0.22) + side * kit.rand(-0.16, 0.16), TOP), kit.rand(0.14, 0.27), kit.rand(0.45, 0.72))
		# scorched from the tips of its arms outward
		var tip := _flat(way * (l + 0.12), TOP + 0.08)
		var far := _flat(way * (l + kit.rand(0.35, 0.60)) + side * kit.rand(-0.30, 0.30), TOP + 0.10)
		kit.soot(tip, far, 0.60, 0.80, 1.0)
		kit.soot(_flat(way * 0.45 + side * (w + 0.18), TOP + 0.06), _flat(way * l + side * (w + 0.12), TOP + 0.06), 0.28, 0.62, 1.0)


# The traces of the boards it was cast on, and of what has been dragged over it.
static func _lines(kit: Kit) -> void:
	for n in 14:
		var turned := n % 2 == 0
		var from := Vector2(kit.rand(-2.5, 1.7), kit.rand(-2.6, 2.6))
		var long := kit.rand(0.5, 1.7)
		for m in roundi(kit.rand(3.0, 8.0)):
			var a := from + Vector2(kit.rand(-0.15, 0.15), m * kit.rand(0.020, 0.045))
			var b := a + Vector2(long * kit.rand(0.4, 1.0), kit.rand(-0.012, 0.012))
			if maxf(maxf(absf(a.x), absf(a.y)), maxf(absf(b.x), absf(b.y))) > HALF - STRIPE_IN - 0.01:
				continue
			if turned:
				a = Vector2(a.y, a.x)
				b = Vector2(b.y, b.x)
			kit.line(_flat(a, TOP), _flat(b, TOP), Vector3.UP, Color(Color("4d463e"), kit.rand(0.12, 0.40)), kit.rand(0.0020, 0.0060))


# A lamp post: its foot plate, a zinced tube and the collar the glass sits in.
static func _post(kit: Kit, at: Vector3) -> void:
	kit.push(Transform3D(Basis(Vector3.UP, kit.rand(0.0, TAU)), at))
	kit.use(Stuff.PAINT, FLANGE, 0.10, 0.62)
	kit.clean(0.14)
	kit.polish = Color("b2b2ae", 0.50)
	kit.spin(PackedVector2Array([Vector2(0.202, 0.0), Vector2(0.202, 0.072), Vector2(0.192, 0.082), Vector2(0.100, 0.082)]), 0.004, 0.0, 36)
	kit.polish.a = 0.0
	kit.use(Stuff.BRUSHED, ZINC, 0.06, 0.46)
	kit.clean(0.16)
	kit.spin(PackedVector2Array([Vector2(0.112, 0.081), Vector2(0.107, 0.094), Vector2(0.1065, 0.820)]), 0.004, 0.0, 28)
	kit.use(Stuff.COATED, Color("d6d3cb"), 0.40, 0.46)
	kit.clean(0.22)
	kit.spin(PackedVector2Array([Vector2(0.104, 0.815), Vector2(0.204, 0.815), Vector2(0.211, 0.822), Vector2(0.211, 0.934)]), 0.004, 0.0, 36)
	# its rim stands in the lamp's own light, and so does the ring that holds the glass
	kit.use(Stuff.COATED, Color("dcb9a4"), 0.40, 0.46)
	kit.clean(0.10)
	kit.spin(PackedVector2Array([Vector2(0.211, 0.934), Vector2(0.204, 0.942), Vector2(0.187, 0.942), Vector2(0.183, 0.938), Vector2(0.183, 0.916)]), 0.003, 0.0, 36)
	kit.use(Stuff.PAINT, Color("7c3a1c"), 0.0, 0.52)
	kit.spin(PackedVector2Array([Vector2(0.186, 0.918), Vector2(0.178, 0.930), Vector2(0.172, 0.936), Vector2(0.160, 0.936)]), 0.002, 0.0, 28)
	kit.pop()
	for k in 7:
		var spot := at + _flat(Vector2.from_angle(kit.rand(0.0, TAU)) * kit.rand(0.20, 0.55), 0.0)
		kit.stain(spot, kit.rand(0.20, 0.42), kit.rand(0.55, 0.95))
	kit.stain(at, 0.56, 1.0)
	kit.lamp(at + Vector3(0.0, BULB, 0.0), Color("ff6a26"), 0.55, 2.8, false, 0.0)


# The glass of the four lamps, orange-red as in the design approved first.
static func _glass(kit: Kit) -> void:
	var first := true
	for at in _corners():
		var bulb := at + Vector3.UP * BULB
		if first:
			kit.lantern("lamps", AMBER, bulb, Vector2(0.085, 0.150), BULB_SIZE)
			first = false
		else:
			kit.bulb_at(bulb)
		kit.push(Transform3D(Basis.IDENTITY, at))
		kit.spin(PackedVector2Array([Vector2(0.168, 0.932), Vector2(0.165, 0.944), Vector2(0.165, 1.205)]), 0.002, 0.0, 28, 0.0, TAU, 40.0)
		kit.spin(PackedVector2Array([Vector2(0.165, 1.205), Vector2(0.170, 1.214), Vector2(0.170, 1.230), Vector2(0.158, 1.242)]), 0.003, 0.0, 28)
		var dome := PackedVector2Array()
		for k in 6:
			var lean := PI * 0.5 * k / 5.0
			dome.append(Vector2(0.158 * cos(lean), 1.240 + 0.110 * sin(lean)))
		dome[5].x = 0.0
		kit.spin(dome, 0.0, 0.0, 28, 0.0, TAU, 60.0)
		kit.pop()
	kit.resume("body")
