extends RefCounted
## The fission reactor: a round cream vessel with two painted belts and a ring of lit windows on an orange plinth, twelve heat
## plates round the bell on its top, and a radiator with fine fins at each side. Metres, measured off the approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff

const CREAM := Color("ddd5c4")
const ORANGE := Color("b04b08")
const STEEL := Color("a9acb3")
const BEAD := Color("d2cfc9")
const IRON := Color("b4b1ab")
const CYAN := Color("00b9cc")

const PLINTH := 3.200
const PLINTH_SIDE := 0.300
const PLINTH_TOP := 0.440
const BEVEL := 0.092
const CORNER := 0.290

## The vessel: its radius, and the heights of its seams and painted belts.
const VESSEL := 1.050
const BELT_LOW := 0.975
const BELT_MIDDLE := 1.140
const BELT_HIGH := 1.345
const SEAM := 1.515
const LID := 2.190
const LID_REACH := 0.955

const WINDOWS := 9
const WINDOW_AT := 1.735
const PLATES := 12
const BELL := 0.590
const BELL_LOW := 2.385

## A radiator: how far its middle lies from the reactor's, half its thickness and length, and its ribs and fins.
const RADIATOR_AT := 1.382
const RADIATOR_HALF := 0.082
const RADIATOR_LONG := 0.930
const RADIATOR_TOP := 2.205
const RAIL := 0.150
const FIN_STEP := 0.030
const FIN_PROUD := 0.024
const FIN_THICK := 0.007
const RIBS := 7
const RIB_STEP := 0.267
const RIB_PROUD := 0.066
const RIB_ROUND := 0.100


static func build(kit: Kit) -> void:
	kit.neat = true
	_plinth(kit)
	_vessel(kit)
	for k in WINDOWS:
		_window(kit, TAU * k / WINDOWS)
	_lid(kit)
	for turn: float in [0.0, PI]:
		kit.push(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
		_radiator(kit)
		kit.pop()
	kit.lamp(Vector3(0.0, WINDOW_AT, 0.0), CYAN, 0.55, 5.5, true)
	kit.piles(PackedVector2Array([Vector2(-1.30, 1.30), Vector2(1.30, 1.30), Vector2(1.30, -1.30), Vector2(-1.30, -1.30)]), 0.070, 1.30)


static func _plinth(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.17)
	var top := PLINTH - BEVEL * 2.0
	kit.tiers([Kit.oct(PLINTH, PLINTH, CORNER), Kit.oct(PLINTH, PLINTH, CORNER), Kit.oct(top, top, CORNER - BEVEL * 0.586)], [0.0, PLINTH_SIDE, PLINTH_TOP], 3, 0.014)
	for k in 24:
		var a := Vector2.from_angle(TAU * k / 24.0) * 0.985
		var b := Vector2.from_angle(TAU * (k + 1) / 24.0) * 0.985
		kit.stain_along(Vector3(a.x, PLINTH_TOP, a.y), Vector3(b.x, PLINTH_TOP, b.y), 0.170, 0.62)
	for side: float in [-1.0, 1.0]:
		for away: float in [-0.085, 0.085]:
			kit.stain_along(Vector3((RADIATOR_AT + away) * side, PLINTH_TOP, -0.90), Vector3((RADIATOR_AT + away) * side, PLINTH_TOP, 0.90), 0.120, 0.80)
	kit.plate("plate_power", Vector3(0.0, PLINTH_SIDE * 0.5 + 0.01, -PLINTH * 0.5), Vector3.FORWARD, 0.260)


static func _vessel(kit: Kit) -> void:
	kit.use(Stuff.PAINT, CREAM, 0.06)
	var low := PackedVector2Array([Vector2(0.860, PLINTH_TOP - 0.002)])
	for k in 7:
		var a := PI * 0.5 * k / 6.0
		low.append(Vector2(0.860 + (VESSEL - 0.860) * sin(a), PLINTH_TOP + 0.004 + 0.270 * (1.0 - cos(a))))
	low.append(Vector2(VESSEL, BELT_LOW - 0.012))
	low.append(Vector2(VESSEL - 0.010, BELT_LOW - 0.004))
	kit.spin(low, 0.004)
	# the belts are paint on the same shell, the join below them a groove
	kit.use(Stuff.PAINT, ORANGE, 0.08, 0.55)
	kit.spin(PackedVector2Array([Vector2(VESSEL - 0.010, BELT_LOW - 0.004), Vector2(VESSEL, BELT_LOW + 0.004), Vector2(VESSEL, BELT_MIDDLE)]), 0.004)
	kit.spin(PackedVector2Array([Vector2(VESSEL, BELT_HIGH), Vector2(VESSEL, SEAM)]), 0.004)
	kit.use(Stuff.PAINT, CREAM, 0.06)
	kit.spin(PackedVector2Array([Vector2(VESSEL, BELT_MIDDLE), Vector2(VESSEL, BELT_HIGH)]), 0.004)
	var high := PackedVector2Array([Vector2(VESSEL, SEAM), Vector2(VESSEL, 1.905)])
	for k in range(1, 8):
		var a := PI * 0.5 * k / 8.0
		high.append(Vector2(lerpf(LID_REACH - 0.030, VESSEL, cos(a)), 1.905 + (LID - 1.905) * sin(a) * 1.02))
	high.append(Vector2(LID_REACH - 0.020, LID))
	high.append(Vector2(BELL - 0.02, LID + 0.004))
	kit.spin(high, 0.004)
	kit.use(Stuff.CAST, IRON, 0.05, 0.62)
	kit.clean(0.4)
	_ring(kit, VESSEL + 0.001, SEAM, 0.0135, 0.0)
	_ring(kit, LID_REACH + 0.004, LID - 0.012, 0.0240, 0.95)
	_ring(kit, BELL + 0.002, LID + 0.006, 0.0150, 0.80)


# A weld run round the axis at `r` and `y`, turned up by `lean` (0 looks out, PI / 2 up).
static func _ring(kit: Kit, r: float, y: float, half: float, lean: float) -> void:
	var path := PackedVector3Array()
	var outs := PackedVector3Array()
	var steps := roundi(TAU * r / 0.045)
	for k in steps + 1:
		var a := TAU * (k % steps) / steps
		var way := Vector3(sin(a), 0.0, cos(a))
		path.append(way * r + Vector3.UP * y)
		outs.append(way * cos(lean) + Vector3.UP * sin(lean))
	kit.bead(path, outs, half, 0.55, true, BEAD)


# A lit pane behind a screwed steel frame, `angle` round the vessel.
static func _window(kit: Kit, angle: float) -> void:
	kit.push(Transform3D(Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(sin(angle), 0.0, cos(angle)) * VESSEL + Vector3.UP * WINDOW_AT))
	kit.use(Stuff.PAINT, Color("6d7072"), 0.10, 0.56)
	kit.clean(0.5)
	kit.frame(Kit.rounded(Vector2(0.334, 0.304), 0.022), Kit.rounded(Vector2(0.226, 0.204), 0.010), -0.024, 0.016, 1, 0.005)
	kit.frame(Kit.rounded(Vector2(0.240, 0.218), 0.014), Kit.rounded(Vector2(0.196, 0.176), 0.006), 0.004, 0.031, 1, 0.004)
	kit.use(Stuff.PAINT, CYAN.darkened(0.25), 0.0, 0.7)
	kit.light(0.12, 0.0)
	kit.frame(Kit.rounded(Vector2(0.198, 0.178), 0.006), Kit.rounded(Vector2(0.184, 0.164), 0.005), 0.000, 0.021, 1, 0.002)
	kit.use(Stuff.PAINT, CYAN, 0.0, 0.6)
	kit.light(0.50, 0.05)
	kit.plane(PackedVector3Array([Vector3(-0.094, 0.005, -0.084), Vector3(0.094, 0.005, -0.084), Vector3(0.094, 0.005, 0.084), Vector3(-0.094, 0.005, 0.084)]), Vector3.UP)
	kit.use(Stuff.CAST, IRON, 0.05, 0.6)
	for x: float in [-0.143, 0.143]:
		for z: float in [-0.128, 0.128]:
			kit.screw(Vector3(x, 0.016, z), Vector3.UP, 0.0085, 0.2)
	kit.stain_along(Vector3(-0.150, 0.004, 0.152), Vector3(0.150, 0.004, 0.152), 0.034, 0.40)
	kit.pop()


# The bell on the lid with its short mast, and the heat plates welded round it.
static func _lid(kit: Kit) -> void:
	kit.use(Stuff.PAINT, Color("8b8f96"), 0.03, 0.68)
	kit.clean(0.55)
	kit.spin(PackedVector2Array([Vector2(BELL, LID - 0.02), Vector2(BELL, BELL_LOW), Vector2(0.585, 2.450), Vector2(0.565, 2.525), Vector2(0.530, 2.597), Vector2(0.480, 2.655),
		Vector2(0.400, 2.744), Vector2(0.320, 2.834), Vector2(0.250, 2.912), Vector2(0.220, 2.940), Vector2(0.185, 2.958), Vector2(0.140, 2.966), Vector2(0.0, 2.968)]), 0.006, 0.4)
	kit.use(Stuff.PAINT, Color("82868c"), 0.03, 0.66)
	kit.drum(Vector3(0.0, 2.955, 0.0), Vector3.UP, 0.073, 0.215, 0.0, 0.3, 30, 0)
	kit.use(Stuff.CAST, IRON, 0.05, 0.6)
	_ring(kit, 0.075, 2.968, 0.007, 0.8)
	kit.use(Stuff.PAINT, ORANGE, 0.10, 0.55)
	kit.spin(PackedVector2Array([Vector2(0.0, 3.150), Vector2(0.092, 3.150), Vector2(0.104, 3.162), Vector2(0.104, 3.226), Vector2(0.080, 3.286), Vector2(0.072, 3.292), Vector2(0.0, 3.294)]), 0.006, 1.0, 34)
	for k in PLATES:
		var a := TAU * (k + 0.5) / PLATES
		kit.push(Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
		kit.use(Stuff.PAINT, Color("55564f").lerp(Color("4d4e4f"), kit.rand(0.0, 1.0)), 0.13, 0.54)
		kit.block(Vector3(0.0, 2.425, 0.745), Vector3(0.078, 0.480, 0.380), 0.004, 1.0, Basis.IDENTITY, [Vector3.DOWN])
		kit.use(Stuff.PAINT, ORANGE, 0.10, 0.55)
		kit.block(Vector3(0.0, 2.681, 0.745), Vector3(0.072, 0.034, 0.372), 0.007, 1.0, Basis.IDENTITY, [Vector3.DOWN])
		kit.use(Stuff.CAST, IRON.darkened(0.15), 0.05, 0.6)
		kit.clean(0.5)
		for x: float in [-0.039, 0.039]:
			var out := Vector3(signf(x), 0.0, 0.0)
			kit.bead(PackedVector3Array([Vector3(x, LID + 0.004, 0.936), Vector3(x, LID + 0.004, 0.76), Vector3(x, LID + 0.004, BELL + 0.006)]), PackedVector3Array([(out + Vector3.UP).normalized()]), 0.0085, 0.6, false, BEAD)
			kit.bead(PackedVector3Array([Vector3(x, LID + 0.008, BELL + 0.003), Vector3(x, 2.300, BELL + 0.003), Vector3(x, BELL_LOW, BELL + 0.003), Vector3(x, 2.450, 0.588), Vector3(x, 2.525, 0.568), Vector3(x, 2.560, 0.552)]), PackedVector3Array([(out + Vector3.BACK).normalized()]), 0.0075, 0.6, false, BEAD)
		kit.stain_along(Vector3(0.0, LID, 0.62), Vector3(0.0, LID, 0.94), 0.085, 0.45)
		kit.pop()


# The radiator on the +x side: two rails and two posts round a dark core, thin fins across it and seven ribs up each face.
static func _radiator(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(RADIATOR_AT, 0.0, 0.0)))
	var long := RADIATOR_LONG
	var half := RADIATOR_HALF
	var foot := PLINTH_TOP - 0.004
	var low := foot + RAIL
	var high := RADIATOR_TOP - RAIL
	var count := floori((high - low - 0.012) / FIN_STEP)
	var top := low + 0.014 + FIN_STEP * (count - 1) + FIN_THICK
	kit.use(Stuff.BRUSHED, STEEL, 0.03, 0.44)
	_rail(kit, PackedVector2Array([Vector2(-half, top + 0.003), Vector2(half, top + 0.003), Vector2(half, high), Vector2(half - 0.050, RADIATOR_TOP), Vector2(-half + 0.006, RADIATOR_TOP), Vector2(-half, high)]))
	_rail(kit, PackedVector2Array([Vector2(-half + 0.032, foot), Vector2(half - 0.032, foot), Vector2(half, low), Vector2(-half, low)]))
	kit.turned = true
	for side: float in [-1.0, 1.0]:
		kit.block(Vector3(0.0, (low + high) * 0.5, (long - 0.026) * side), Vector3(half * 2.0, high - low - 0.004, 0.052), 0.005)
	kit.turned = false
	kit.use(Stuff.PAINT, Color("151617"), 0.0, 0.35)
	kit.block(Vector3(0.0, (low + high) * 0.5, 0.0), Vector3(0.080, high - low, (long - 0.05) * 2.0), 0.002, 0.0, Basis.IDENTITY, [Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK])
	var reach := half + FIN_PROUD
	var end := long - 0.053
	kit.fine(FIN_THICK)
	for k in count:
		var y := low + 0.014 + FIN_STEP * k
		kit.small()
		for side: float in [-1.0, 1.0]:
			var x := reach * side
			var root := 0.038 * side
			kit.use(Stuff.PAINT, Color("a3a5a6"), 0.0, 0.6)
			kit.plane(PackedVector3Array([Vector3(x, y, -end), Vector3(x, y, end), Vector3(x, y + FIN_THICK, end), Vector3(x, y + FIN_THICK, -end)]), Vector3(side, 0.0, 0.0))
			kit.use(Stuff.PAINT, Color("161718"), 0.0, 0.5)
			kit.clean(0.15)
			for up: float in [0.0, 1.0]:
				if k == count - 1 and up > 0.0:
					kit.use(Stuff.PAINT, Color("85888a"), 0.0, 0.6)
				kit.plane(PackedVector3Array([Vector3(root, y + FIN_THICK * up, -end), Vector3(root, y + FIN_THICK * up, end), Vector3(x, y + FIN_THICK * up, end), Vector3(x, y + FIN_THICK * up, -end)]), Vector3(0.0, up * 2.0 - 1.0, 0.0))
			for way: float in [-1.0, 1.0]:
				kit.plane(PackedVector3Array([Vector3(root, y, end * way), Vector3(x, y, end * way), Vector3(x, y + FIN_THICK, end * way), Vector3(root, y + FIN_THICK, end * way)]), Vector3(0.0, 0.0, way))
		kit.end_small()
	kit.far_off()
	for side: float in [-1.0, 1.0]:
		var x := reach * side
		kit.slats(PackedVector3Array([Vector3(x, low + 0.014, -end), Vector3(x, low + 0.014, end), Vector3(x, top, end), Vector3(x, top, -end)]), Vector3(side, 0.0, 0.0), Vector3.UP, FIN_STEP, FIN_THICK / FIN_STEP, low + 0.014, Color("a3a5a6"), 0.6)
		for way: float in [-1.0, 1.0]:
			kit.slats(PackedVector3Array([Vector3(0.038 * side, low + 0.014, end * way), Vector3(x, low + 0.014, end * way), Vector3(x, top, end * way), Vector3(0.038 * side, top, end * way)]), Vector3(0.0, 0.0, way), Vector3.UP, FIN_STEP, FIN_THICK / FIN_STEP, low + 0.014, Color("3a3b3c"), 0.6)
	kit.end_fine()
	var tip := half + RIB_PROUD
	for side: float in [-1.0, 1.0]:
		var outline := PackedVector2Array([Vector2(0.03 * side, low - 0.034), Vector2(tip * side, low - 0.034)])
		for k in 7:
			var a := Vector2.from_angle(PI / 12.0 * k)
			outline.append(Vector2((half - 0.030 + (RIB_PROUD + 0.030) * a.x) * side, high + RIB_ROUND * a.y))
		outline.append(Vector2(0.03 * side, high + RIB_ROUND))
		for k in RIBS:
			kit.use(Stuff.PAINT, Color("cfccc3").darkened(kit.rand(0.0, 0.03)), 0.05)
			var z := RIB_STEP * (k - (RIBS - 1) * 0.5)
			kit.soft = 20.0
			_across(kit, outline, z - 0.0425, z + 0.0425, 0.005)
			kit.soft = 0.0
	kit.use(Stuff.CAST, IRON, 0.10, 0.55)
	for side: float in [-1.0, 1.0]:
		for y: float in [low - 0.070, high + 0.070]:
			kit.screw(Vector3(0.0, y, long * side), Vector3(0.0, 0.0, side), 0.027, 0.35)
	kit.pop()


# A rail of the radiator with the end-on outline `outline` (x, y), from end to end.
static func _rail(kit: Kit, outline: PackedVector2Array) -> void:
	_across(kit, outline, -RADIATOR_LONG, RADIATOR_LONG, 0.006)


# The outline `outline` (x, y) carried from `z0` to `z1`.
static func _across(kit: Kit, outline: PackedVector2Array, z0: float, z1: float, lip: float) -> void:
	var plan := PackedVector2Array()
	for p in outline:
		plan.append(Vector2(p.x, -p.y))
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.prism(plan, z0, z1, 3, lip)
	kit.pop()
