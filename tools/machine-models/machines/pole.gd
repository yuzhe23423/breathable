extends RefCounted
## The power pole: a slim cream mast in three pieces on a bolted plate, a conduit clamped up its side, a crossarm held between
## two dark plates with an insulator at each end, and an amber lamp on its head. Metres, measured off the approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff

const CREAM := Color("ddd5c4")
const ORANGE := Color("b8510d")
const GREY := Color("4b4e51")
const DARK := Color("35373a")
const IRON := Color("b4b1ab")
const PORCELAIN := Color("e9e9e6")

const PLATE := 0.125
const COLLAR := 0.200
const FOOT := 0.186
## The mast: half as wide as this at the height of its foot and at its top, and where its pieces meet.
const LOW := Vector2(0.243, 0.186)
const HIGH := Vector2(0.139, 3.300)
const SEAMS: Array[float] = [1.255, 2.551]
const ARM_LOW := 3.390
const ARM_HIGH := 3.584
const ARM_DEEP := 0.106
const ARM_HALF := 1.200
const CLAMPS: Array[float] = [1.010, 1.930, 2.850]


static func build(kit: Kit) -> void:
	kit.neat = true
	_foot(kit)
	_mast(kit)
	_door(kit)
	_conduit(kit)
	_arm(kit)
	_head(kit)
	kit.piles(PackedVector2Array([Vector2(-0.36, 0.36), Vector2(0.36, 0.36), Vector2(0.36, -0.36), Vector2(-0.36, -0.36)]), 0.034, 0.62)


# How far the mast's faces lie from its middle at height `y`.
static func _half(y: float) -> float:
	return remap(y, LOW.y, HIGH.y, LOW.x, HIGH.x)


# A frame on the side of the mast at `angle`, its origin on the face at height `y`: x across, y out of the face, z down it.
static func _on(angle: float, y: float) -> Transform3D:
	var lean := atan2(LOW.x - HIGH.x, HIGH.y - LOW.y)
	return Transform3D(Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, PI * 0.5 - lean), Vector3(sin(angle), 0.0, cos(angle)) * _half(y) + Vector3.UP * y)


static func _foot(kit: Kit) -> void:
	kit.use(Stuff.PAINT, GREY, 0.20, 0.42)
	kit.prism(Kit.oct(1.02, 1.02, 0.078), 0.0, PLATE, 3, 0.010)
	kit.use(Stuff.PAINT, CREAM, 0.12)
	kit.loft(Kit.oct(0.660, 0.660, 0.195), PLATE, Kit.oct(0.596, 0.596, 0.175), COLLAR, 1, 0.012)
	for k in 8:
		var a := Vector2.from_angle(PI * 0.25 * k + PI * 0.125) * 0.392
		var b := Vector2.from_angle(PI * 0.25 * (k + 1) + PI * 0.125) * 0.392
		kit.stain_along(Vector3(a.x, PLATE, a.y), Vector3(b.x, PLATE, b.y), 0.120, 1.0)
		kit.stain_along(Vector3(a.x, 0.0, a.y) * 0.66 + Vector3.UP * COLLAR, Vector3(b.x, 0.0, b.y) * 0.66 + Vector3.UP * COLLAR, 0.055, 0.9)
	for x: float in [-0.385, 0.385]:
		for z: float in [-0.385, 0.385]:
			var at := Vector3(x, PLATE, z)
			kit.use(Stuff.CAST, IRON, 0.25, 0.55)
			kit.drum(at, Vector3.UP, 0.058, 0.010, 0.003, 1.0, 20)
			kit.nut(at + Vector3.UP * 0.010, Vector3.UP, 0.037, 0.046)
			kit.drum(at + Vector3.UP * 0.056, Vector3.UP, 0.021, 0.040, 0.005, 1.0, 12)
			kit.stain(at, 0.095, 0.62)
	kit.plate("plate_pole", Vector3(-0.02, PLATE, 0.430), Vector3.UP, 0.150, Vector3.FORWARD)


static func _mast(kit: Kit) -> void:
	kit.use(Stuff.PAINT, Color("6d6455"), 0.0)
	kit.loft(_plan(LOW.y + 0.05, 0.008), LOW.y + 0.05, _plan(HIGH.y - 0.02, 0.008), HIGH.y - 0.02, 0, 0.002, 0.0)
	var ends := [FOOT, SEAMS[0], SEAMS[1], HIGH.y]
	for k in 3:
		kit.use(Stuff.PAINT, CREAM.darkened(kit.rand(0.0, 0.025)), 0.075)
		var low: float = ends[k] + (0.005 if k > 0 else 0.0)
		var high: float = ends[k + 1] - 0.005
		kit.tiers([_plan(low, 0.004), _plan(low, 0.0), _plan(high, 0.0), _plan(high, 0.004)], [low, low + 0.004, high - 0.004, high], 1 if k == 2 else 0, 0.008)
	kit.use(Stuff.CAST, IRON, 0.10, 0.5)
	for side in 4:
		for y: float in [0.300, 1.185, 1.325, 2.480, 2.622, 3.215]:
			kit.push(_on(PI * 0.5 * side, y))
			for x: float in [-1.0, 1.0]:
				kit.screw(Vector3((_half(y) - 0.052) * x, 0.0, 0.0), Vector3.UP, 0.0105, 0.75)
			kit.pop()


static func _plan(y: float, inset: float) -> PackedVector2Array:
	var wide := (_half(y) - inset) * 2.0
	return Kit.oct(wide, wide, 0.022)


# The door by the foot and the small cover above it, each in an orange surround.
static func _door(kit: Kit) -> void:
	kit.push(_on(0.0, 0.742))
	_panel(kit, Vector2(0.330, 0.640), 0.052, 0.024)
	for y: float in [-0.185, 0.175]:
		kit.fine(0.0055)
		kit.use(Stuff.PAINT, Color("4a3b2e"), 0.0)
		kit.plane(PackedVector3Array([Vector3(-0.098, 0.0129, y - 0.058), Vector3(0.028, 0.0129, y - 0.058), Vector3(0.028, 0.0129, y + 0.058), Vector3(-0.098, 0.0129, y + 0.058)]), Vector3.UP)
		kit.use(Stuff.PAINT, CREAM.darkened(0.02), 0.06)
		for k in 5:
			# pressed louvres, open below
			var z := y + 0.023 * (k - 2)
			kit.solid([PackedVector3Array([Vector3(-0.098, 0.0130, z - 0.012), Vector3(0.028, 0.0130, z - 0.012), Vector3(0.028, 0.0215, z + 0.004), Vector3(-0.098, 0.0215, z + 0.004)]),
				PackedVector3Array([Vector3(-0.098, 0.0215, z + 0.004), Vector3(0.028, 0.0215, z + 0.004), Vector3(0.028, 0.0190, z + 0.0055), Vector3(-0.098, 0.0190, z + 0.0055)])], 0.002, 0.3, PackedVector3Array([Vector3.UP, Vector3.BACK]))
		kit.far_off()
		var first := y - 0.058
		kit.slats(PackedVector3Array([Vector3(-0.098, 0.0175, first), Vector3(0.028, 0.0175, first), Vector3(0.028, 0.0175, first + 0.1095), Vector3(-0.098, 0.0175, first + 0.1095)]), Vector3.UP, Vector3.BACK, 0.023, 0.76, first, CREAM.darkened(0.02))
		kit.end_fine()
		kit.stain_along(Vector3(-0.09, 0.013, y + 0.05), Vector3(0.02, 0.013, y + 0.05), 0.035, 0.45)
	kit.mark("volts", Vector3(-0.085, 0.0128, -0.012), Vector3.UP, 0.052, Vector3.FORWARD)
	kit.use(Stuff.CAST, IRON, 0.2, 0.55)
	for z: float in [-0.150, 0.140]:
		for k in 3:
			kit.drum(Vector3(0.137, 0.017, z - 0.030 + 0.0205 * k), Vector3.BACK, 0.0115, 0.019, 0.003, 1.0, 10, 3)
		kit.block(Vector3(0.121, 0.0125, z), Vector3(0.022, 0.006, 0.058), 0.002, 0.8)
		kit.block(Vector3(0.153, 0.0125, z), Vector3(0.022, 0.006, 0.058), 0.002, 0.8)
		kit.stain(Vector3(0.137, 0.01, z + 0.03), 0.045, 0.7)
	for q: Vector2 in [Vector2(-0.112, -0.265), Vector2(0.092, -0.255), Vector2(-0.112, 0.255), Vector2(0.092, 0.265)]:
		kit.screw(Vector3(q.x, 0.0125, q.y), Vector3.UP, 0.0078, 0.4)
	kit.pop()
	kit.push(_on(0.0, 1.985))
	_panel(kit, Vector2(0.218, 0.312), 0.044, 0.018)
	kit.use(Stuff.CAST, IRON, 0.15, 0.55)
	for x: float in [-0.058, 0.058]:
		for z: float in [-0.108, 0.108]:
			kit.screw(Vector3(x, 0.0125, z), Vector3.UP, 0.0078, 0.4)
	kit.pop()


# A cover `size` big (x across, z down) with cut corners in an orange surround `rim` wide.
static func _panel(kit: Kit, size: Vector2, cut: float, rim: float) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.05, 0.55)
	kit.frame(Kit.oct(size.x, size.y, cut), Kit.oct(size.x - rim * 2.0, size.y - rim * 2.0, cut - rim * 0.5), -0.004, 0.0085, 1, 0.003)
	kit.use(Stuff.PAINT, CREAM.lightened(0.02), 0.04)
	kit.prism(Kit.oct(size.x - rim * 2.0 - 0.007, size.y - rim * 2.0 - 0.007, cut - rim * 0.5 - 0.002), -0.004, 0.0125, 1, 0.004)
	kit.stain_along(Vector3(-size.x * 0.4, 0.004, size.y * 0.5 + 0.004), Vector3(size.x * 0.4, 0.004, size.y * 0.5 + 0.004), 0.040, 0.50)


static func _conduit(kit: Kit) -> void:
	const WIDE := 0.142
	const DEEP := 0.060
	const OFF := -0.022
	kit.use(Stuff.PAINT, GREY, 0.16, 0.42)
	var low := COLLAR - 0.004
	var high := ARM_LOW + 0.01
	var a := _half(low) - 0.006
	var b := _half(high) - 0.006
	var plan := func(x: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(x, OFF + WIDE * 0.5), Vector2(x + DEEP - 0.006, OFF + WIDE * 0.5), Vector2(x + DEEP, OFF + WIDE * 0.5 - 0.006), Vector2(x + DEEP, OFF - WIDE * 0.5 + 0.006), Vector2(x + DEEP - 0.006, OFF - WIDE * 0.5), Vector2(x, OFF - WIDE * 0.5)])
	kit.loft(plan.call(a), low, plan.call(b), high, 0, 0.005)
	kit.use(Stuff.BRUSHED, Color("cdd1d2"), 0.10, 0.36)
	for y in CLAMPS:
		kit.push(_on(PI * 0.5, y))
		# round the front of the conduit and on to an ear each side of it
		kit.block(Vector3(-OFF, 0.0575, 0.0), Vector3(WIDE + 0.016, 0.009, 0.074), 0.003, 1.0)
		for side: float in [-1.0, 1.0]:
			kit.block(Vector3(-OFF + (WIDE * 0.5 + 0.0045) * side, 0.0285, 0.0), Vector3(0.009, 0.058, 0.074), 0.003, 1.0, Basis.IDENTITY, [Vector3.DOWN])
			kit.block(Vector3(-OFF + (WIDE * 0.5 + 0.020) * side, 0.003, 0.0), Vector3(0.030, 0.007, 0.074), 0.002, 1.0, Basis.IDENTITY, [Vector3.DOWN])
		kit.stain_along(Vector3(-OFF - 0.07, 0.01, 0.045), Vector3(-OFF + 0.07, 0.01, 0.045), 0.045, 0.5)
		kit.pop()


static func _arm(kit: Kit) -> void:
	var middle := (ARM_LOW + ARM_HIGH) * 0.5
	kit.use(Stuff.PAINT, GREY, 0.20, 0.42)
	kit.block(Vector3(0.0, middle, 0.0), Vector3(ARM_HALF * 2.0, ARM_HIGH - ARM_LOW, ARM_DEEP * 2.0), 0.012)
	kit.block(Vector3(0.0, 3.470, 0.0), Vector3(0.200, 0.400, 0.200), 0.006, 0.6)
	for side: float in [-1.0, 1.0]:
		kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * side), Vector3(0.0, middle - 0.022, (ARM_DEEP + 0.003) * side)))
		kit.use(Stuff.PAINT, DARK, 0.10, 0.52)
		kit.prism(Kit.oct(0.472, 0.366, 0.104), 0.0, 0.034, 3, 0.006)
		kit.use(Stuff.CAST, IRON.darkened(0.25), 0.15, 0.5)
		for x: float in [-0.140, 0.140]:
			kit.drum(Vector3(x, 0.034, -0.002 * side), Vector3.UP, 0.040, 0.004, 0.001, 0.6, 18)
			kit.drum(Vector3(x, 0.038, -0.002 * side), Vector3.UP, 0.031, 0.022, 0.006, 1.0, 18)
		kit.pop()
		kit.stain_along(Vector3(0.236 * side, ARM_HIGH, -0.09), Vector3(0.236 * side, ARM_HIGH, 0.09), 0.125, 0.95)
		_insulator(kit, Vector3(1.095 * side, ARM_HIGH, 0.0))


# A porcelain insulator with four sheds, bolted through the arm, a forked saddle for the cable on its top.
static func _insulator(kit: Kit, at: Vector3) -> void:
	kit.use(Stuff.CAST, IRON.darkened(0.45), 0.10, 0.5)
	kit.drum(at, Vector3.UP, 0.084, 0.020, 0.006, 1.0, 26)
	kit.drum(at + Vector3.DOWN * (ARM_HIGH - ARM_LOW + 0.018), Vector3.UP, 0.062, 0.020, 0.006, 1.0, 22, 2)
	kit.stain(at, 0.150, 0.85)
	kit.use(Stuff.RUBBER, PORCELAIN, 0.0, 0.98)
	kit.clean(0.35)
	var line := PackedVector2Array([Vector2(0.062, 0.018), Vector2(0.062, 0.062)])
	for k in 4:
		var y := 0.076 + 0.061 * k
		line.append_array([Vector2(0.066, y - 0.006), Vector2(0.098, y), Vector2(0.112, y + 0.007), Vector2(0.114, y + 0.015), Vector2(0.108, y + 0.024), Vector2(0.078, y + 0.036), Vector2(0.066, y + 0.044)])
	line.append(Vector2(0.040, 0.076 + 0.183 + 0.050))
	line.append(Vector2(0.0, 0.076 + 0.183 + 0.052))
	kit.push(Transform3D(Basis.IDENTITY, at))
	kit.spin(line, 0.004, 0.0, 26)
	kit.pop()
	kit.use(Stuff.CAST, IRON.darkened(0.25), 0.15, 0.5)
	var top := at + Vector3.UP * 0.300
	kit.block(top + Vector3.UP * 0.018, Vector3(0.112, 0.036, 0.050), 0.005)
	for side: float in [-1.0, 1.0]:
		kit.block(top + Vector3(0.042 * side, 0.058, 0.0), Vector3(0.028, 0.052, 0.050), 0.006)


static func _head(kit: Kit) -> void:
	kit.use(Stuff.PAINT, CREAM, 0.16)
	var rings: Array[PackedVector2Array] = []
	for r: float in [0.198, 0.216, 0.184, 0.170]:
		rings.append(Kit.ngon(8, r, PI * 0.125 + 0.10))
	kit.tiers(rings, [3.606, 3.632, 3.852, 3.866], 3, 0.012)
	kit.spin(PackedVector2Array([Vector2(0.155, 3.860), Vector2(0.155, 3.906)]), 0.003, 0.4, 30)
	kit.stain_along(Vector3(-0.02, 3.866, 0.0), Vector3(0.02, 3.866, 0.0), 0.215, 1.0)
	kit.use(Stuff.PAINT, ORANGE, 0.12, 0.55)
	kit.clean(0.3)
	kit.drum(Vector3(0.0, 3.902, 0.0), Vector3.UP, 0.180, 0.054, 0.009, 1.0, 34, 3)
	kit.use(Stuff.BRUSHED, Color("a8a39b"), 0.15, 0.5)
	kit.clean(0.3)
	kit.drum(Vector3(0.0, 3.956, 0.0), Vector3.UP, 0.161, 0.044, 0.008, 1.0, 34)
	kit.use(Stuff.CAST, IRON.darkened(0.5), 0.1)
	kit.drum(Vector3(0.0, 3.998, 0.0), Vector3.UP, 0.128, 0.020, 0.004, 0.4, 24)
	# a moulded lens with twelve flats, narrower at its top
	kit.lantern("lantern", Color("d8590a"), Vector3(0.0, 4.128, 0.0), Vector2(0.056, 0.096))
	var lens: Array[PackedVector2Array] = []
	for r: float in [0.142, 0.143, 0.143, 0.111, 0.098, 0.0]:
		lens.append(Kit.ngon(12, r))
	kit.tiers(lens, [3.996, 4.004, 4.208, 4.316, 4.342, 4.350], 0, 0.006, 0.0)
	kit.resume("body")
