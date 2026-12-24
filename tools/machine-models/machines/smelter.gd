extends RefCounted
## The smelter: a firebrick furnace in a painted steel case on a welded skid, with a riveted sheet hood and chimney, a gas
## line with a valve on its right and a cable box on its left. Measured off the scan of its approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
## The scan's units in metres: its skid is 1.24 units wide and the game's smelter 1.4 m.
const SCALE := 1.13

const ORANGE := Color("b8551a")
const STEEL := Color("e6e3dc")
const DARK_STEEL := Color("a09c9a")
const IRON := Color("e8e4de")
const BRICK := Color("bd8562")
const BRICK_DARK := Color("875a43")
const MORTAR := Color("1f1814")
const CLOTH := Color("574d3e")
const CABLE := Color("37322e")
const BRASS := Color("b59a62")

const CASE := Vector2(1.134, 0.970)
const CASE_CUT := 0.090
const MOUTH := Vector3(-0.045, 0.580, 0.0)


static func build(kit: Kit) -> void:
	kit.push(Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO))
	_skid(kit)
	_case(kit)
	_bricks(kit)
	_mouth(kit)
	_tray(kit)
	_front_plates(kit)
	_hood(kit)
	_chimney(kit)
	_gas_line(kit)
	_cable_box(kit)
	_back(kit)
	kit.pop()


static func _skid(kit: Kit) -> void:
	kit.use(Stuff.STEEL, STEEL.darkened(0.06), 0.62, 0.46)
	kit.clean(0.6)
	var foot := Kit.oct(1.250, 1.110, 0.105)
	var shoulder := Kit.oct(1.250, 1.110, 0.105)
	var top := Kit.oct(1.168, 1.028, 0.098)
	kit.loft(foot, 0.0, shoulder, 0.112, 0, 0.010)
	kit.loft(shoulder, 0.112, top, 0.160, 1, 0.010)
	kit.use(Stuff.STEEL, Color("5a5550"), 0.9, 0.3)
	kit.prism(Kit.oct(1.090, 0.926, 0.086), 0.158, 0.182, 0, 0.004, 0.0)
	kit.use(Stuff.CAST, IRON, 0.75)
	for x: float in [-0.455, -0.155, 0.155, 0.455]:
		kit.bolt(Vector3(x, 0.056, 0.555), Vector3.BACK, 0.0235)
		kit.bolt(Vector3(x, 0.056, -0.555), Vector3.FORWARD, 0.0235)
	for z: float in [-0.36, -0.12, 0.12, 0.36]:
		for side: float in [-1.0, 1.0]:
			kit.bolt(Vector3(0.625 * side, 0.056, z), Vector3.RIGHT * side, 0.0235)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		kit.bolt(Vector3(corner.x * 0.5725, 0.056, corner.y * 0.5025), Vector3(corner.x, 0.0, corner.y), 0.0235)
	kit.use(Stuff.CAST, Color("fffaf2"), 0.30, 0.86)
	for k in 8:
		var a := shoulder[k]
		var b := top[k]
		kit.weld(PackedVector3Array([Vector3(a.x, 0.108, a.y), Vector3(b.x, 0.162, b.y)]), 0.0145)
	for run: Array in [[Vector3(-0.475, 0.160, 0.516), Vector3(-0.235, 0.160, 0.516)], [Vector3(0.330, 0.160, 0.516), Vector3(0.478, 0.160, 0.516)], [Vector3(0.586, 0.160, 0.400), Vector3(0.586, 0.160, 0.190)],
			[Vector3(0.300, 0.160, -0.516), Vector3(0.030, 0.160, -0.516)], [Vector3(-0.586, 0.160, -0.05), Vector3(-0.586, 0.160, -0.30)]]:
		kit.weld(PackedVector3Array([run[0], run[1]]), 0.0125)
	for spot: Array in [[Vector3(0.10, 0.13, 0.55), 0.28], [Vector3(-0.30, 0.02, 0.555), 0.20], [Vector3(0.62, 0.12, -0.02), 0.30], [Vector3(-0.62, 0.10, 0.2), 0.26], [Vector3(-0.1, 0.12, -0.55), 0.3]]:
		kit.stain(spot[0], spot[1], 0.55)


static func _case(kit: Kit) -> void:
	var band := Kit.oct(CASE.x, CASE.y, CASE_CUT)
	kit.use(Stuff.PAINT, ORANGE, 0.80)
	kit.loft(band, 0.176, band, 0.374, 3, 0.012)
	kit.loft(band, 0.746, band, 0.943, 3, 0.012)
	kit.loft(Kit.oct(1.150, 0.986, 0.094), 0.954, Kit.oct(1.150, 0.986, 0.094), 0.996, 2, 0.012)
	kit.loft(Kit.oct(1.150, 0.986, 0.094), 0.996, Kit.oct(1.118, 0.954, 0.094), 1.014, 0, 0.008)
	kit.frame(Kit.oct(1.118, 0.954, 0.094), Kit.oct(1.092, 0.928, 0.091), 1.000, 1.014, 1, 0.005)
	kit.frame(Kit.oct(1.080, 0.916, 0.090), Kit.oct(1.052, 0.888, 0.087), 0.996, 1.016, 1, 0.005)
	# what shows down in the gaps between the panels
	kit.use(Stuff.PAINT, ORANGE.darkened(0.55), 0.3)
	kit.prism(Kit.oct(1.112, 0.948, 0.086), 0.940, 0.956, 1, 0.003, 0.0)
	kit.prism(Kit.oct(1.110, 0.946, 0.090), 0.990, 1.002, 1, 0.003, 0.0)
	for y: float in [0.375, 0.745]:
		var weeps := 1.0 if y < 0.5 else 0.45
		kit.drip(Vector3(-0.55, y - 0.01, 0.485), Vector3(0.55, y - 0.01, 0.485), 0.16, 0.05, 0.26 * weeps)
		kit.drip(Vector3(0.567, y - 0.01, -0.4), Vector3(0.567, y - 0.01, 0.4), 0.16, 0.05, 0.30 * weeps)
		kit.drip(Vector3(-0.567, y - 0.01, -0.4), Vector3(-0.567, y - 0.01, 0.4), 0.16, 0.05, 0.30 * weeps)
	# the plate the hood stands on
	kit.use(Stuff.STEEL, STEEL, 0.55, 0.48)
	kit.prism(Kit.oct(1.040, 0.876, 0.086), 1.000, 1.019, 1, 0.005)
	kit.use(Stuff.CAST, IRON, 0.6)
	for x: float in [-0.44, -0.264, -0.088, 0.088, 0.264, 0.44]:
		for z: float in [-0.408, 0.408]:
			kit.screw(Vector3(x, 1.019, z), Vector3.UP, 0.0078)
	for z: float in [-0.27, -0.09, 0.09, 0.27]:
		for x: float in [-0.488, 0.488]:
			kit.screw(Vector3(x, 1.019, z), Vector3.UP, 0.0078)


static func _bricks(kit: Kit) -> void:
	# The rough joints lie behind the bricks; the front is open for the furnace mouth.
	kit.use(Stuff.BRICK, MORTAR, 0.6)
	var plan := Kit.oct(1.092, 0.928, 0.086)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in range(1, plan.size()):
		var a := plan[k]
		var b := plan[(k + 1) % plan.size()]
		faces.append(PackedVector3Array([Vector3(a.x, 0.370, a.y), Vector3(b.x, 0.370, b.y), Vector3(b.x, 0.750, b.y), Vector3(a.x, 0.750, a.y)]))
		outs.append(Vector3(a.x + b.x, 0.0, a.y + b.y))
	kit.solid(faces, 0.004, 0.0, outs)
	for side: Array in [[-0.470, -0.350], [0.260, 0.470]]:
		kit.block(Vector3((side[0] + side[1]) * 0.5, 0.56, 0.441), Vector3(float(side[1]) - float(side[0]), 0.38, 0.046), 0.004, 0.0)
	var ring := Kit.oct(CASE.x, CASE.y, CASE_CUT)
	for k in ring.size():
		var a := ring[k]
		var b := ring[(k + 1) % ring.size()]
		var along := (b - a).normalized()
		var out := Vector3(-along.y, 0.0, along.x)
		if out.dot(Vector3(a.x + b.x, 0.0, a.y + b.y)) < 0.0:
			out = -out
		var turn := Basis(out.cross(Vector3.DOWN).normalized(), Vector3.UP, out)
		var length := a.distance_to(b)
		for course in 4:
			var y := 0.375 + 0.0925 * (course + 0.5)
			var each := length if length < 0.2 else length * 0.5
			var s := 0.0 if length < 0.2 or course % 2 == 0 else -each * 0.5
			while s < length - 0.01:
				var from := maxf(s, 0.0)
				var to := minf(s + each, length)
				s += each
				if k == 0:
					# leave the mouth and its frame clear
					var x0 := a.x + from
					var x1 := a.x + to
					if x0 < MOUTH.x - 0.32 and x1 > MOUTH.x - 0.32:
						to = MOUTH.x - 0.32 - a.x
					elif x0 < MOUTH.x + 0.32 and x1 > MOUTH.x + 0.32:
						from = MOUTH.x + 0.32 - a.x
					elif x0 >= MOUTH.x - 0.32 and x1 <= MOUTH.x + 0.32:
						continue
				if to - from < 0.035:
					continue
				var mid := a + along * (from + to) * 0.5
				kit.use(Stuff.BRICK, BRICK_DARK.lerp(BRICK, kit.rand(0.15, 1.0)).darkened(kit.rand(0.0, 0.16)), 0.6)
				kit.clean(0.35)
				var tilt := turn * Basis(Vector3.UP, kit.rand(-0.012, 0.012)) * Basis(Vector3.BACK, kit.rand(-0.007, 0.007))
				var deep := 0.030 - kit.rand(0.0, 0.007)
				kit.block(Vector3(mid.x, y + kit.rand(-0.0012, 0.0012), mid.y) - out * deep, Vector3(to - from - kit.rand(0.009, 0.013), 0.0925 - kit.rand(0.0105, 0.0135), 0.060), 0.0085, 0.45, tilt, [Vector3.FORWARD])
	# smoke lies in the joints and has crept out of them, up and down the bricks
	for course in 5:
		var y := 0.375 + 0.0925 * course
		for face: Array in [[Vector3(-0.54, y, 0.487), Vector3(-0.375, y, 0.487)], [Vector3(0.285, y, 0.487), Vector3(0.54, y, 0.487)], [Vector3(0.569, y, -0.44), Vector3(0.569, y, 0.44)],
				[Vector3(-0.569, y, -0.44), Vector3(-0.569, y, 0.44)], [Vector3(-0.52, y, -0.487), Vector3(0.52, y, -0.487)]]:
			kit.soot(face[0], face[1], 0.034, 1.05, 0.8)
	for spot: Array in [[-0.52, 0.44, 0.9], [-0.43, 0.60, 1.25], [0.34, 0.50, 1.2], [0.45, 0.40, 0.7]]:
		kit.soot(Vector3(spot[0], spot[1], 0.53), Vector3(spot[0], spot[1] + 0.12, 0.53), 0.23, spot[2], 0.6)
	for spot: Array in [[0.32, 0.68, 0.9], [0.14, 0.52, 1.35], [-0.06, 0.60, 1.2], [-0.20, 0.44, 1.3], [-0.36, 0.60, 1.1], [0.38, 0.42, 0.6]]:
		kit.soot(Vector3(0.575, spot[1] - 0.06, spot[0]), Vector3(0.575, spot[1] + 0.13, spot[0]), 0.21, spot[2], 0.6)
		kit.soot(Vector3(-0.575, spot[1] - 0.09, -float(spot[0])), Vector3(-0.575, spot[1] + 0.09, -float(spot[0])), 0.21, float(spot[2]) * 0.9, 0.6)
		kit.soot(Vector3(float(spot[0]) * 1.2, spot[1] - 0.06, -0.49), Vector3(float(spot[0]) * 1.2, spot[1] + 0.13, -0.49), 0.21, float(spot[2]) * 0.9, 0.6)
	# the heat of the mouth scorches the paint above it: the smoke hangs in front, clear of the plates it blackens
	for smoke: Array in [[-0.43, -0.31, 0.795, 0.200, 1.20], [0.25, 0.31, 0.790, 0.170, 1.10], [-0.27, 0.22, 0.775, 0.105, 0.95], [-0.16, -0.12, 0.815, 0.085, 0.85], [0.09, 0.12, 0.810, 0.070, 0.80]]:
		kit.soot(Vector3(smoke[0], smoke[2], 0.560), Vector3(smoke[1], smoke[2], 0.560), smoke[3], smoke[4], 0.62)
	kit.soot(Vector3(-0.47, 0.52, 0.530), Vector3(-0.43, 0.72, 0.530), 0.140, 1.15, 0.7)
	kit.soot(Vector3(0.33, 0.52, 0.530), Vector3(0.31, 0.72, 0.530), 0.130, 1.15, 0.7)
	kit.soot(Vector3(-0.30, 0.345, 0.484), Vector3(0.26, 0.345, 0.484), 0.075, 0.9, 0.8)


static func _mouth(kit: Kit) -> void:
	# built lying down, then stood up: y runs out of the furnace, z down
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), MOUTH + Vector3(0.0, 0.0, 0.470)))
	var outer := Kit.oct(0.710, 0.440, 0.088)
	var inner := Kit.oct(0.570, 0.318, 0.062)
	kit.use(Stuff.CAST, DARK_STEEL.darkened(0.24), 0.18, 0.60)
	kit.clean(0.35)
	kit.frame(outer, inner, 0.0, 0.062, 1, 0.011, 0.45)
	kit.use(Stuff.CAST, Color("a29e98"), 0.40, 0.58)
	for at: Vector2 in [Vector2(-0.16, 0.196), Vector2(0.16, 0.196), Vector2(-0.16, -0.196), Vector2(0.16, -0.196), Vector2(-0.329, 0.0), Vector2(0.329, 0.0)]:
		kit.bolt(Vector3(at.x, 0.060, at.y), Vector3.UP, 0.0160, 0.30)
	kit.pop()
	_fire(kit)


## The glowing inside of the furnace: red says how hot a spot is, green how far it lies in from the mouth.
static func _fire(kit: Kit) -> void:
	kit.body("fire", Transform3D.IDENTITY, {}, "fire")
	kit.use(Stuff.BRICK, Color.WHITE, 0.0)
	kit.small()
	var plan := Kit.oct(0.570, 0.318, 0.062)
	var hot := MOUTH + Vector3(0.07, -0.05, 0.10)
	var deep := [0.532, 0.47, 0.40, 0.32, 0.24, 0.17, 0.11, 0.07]
	var ring: Array[Vector3] = []
	for k in 8:
		for s in 4:
			var p := plan[k].lerp(plan[(k + 1) % 8], s / 4.0)
			ring.append(Vector3(p.x, p.y, 0.0))
	var spot := func(k: int, j: int) -> Vector3:
		var row: float = deep[j]
		return MOUTH + ring[k % ring.size()] * lerpf(1.0, 0.90, float(j) / (deep.size() - 1)) + Vector3.BACK * row
	var add := func(p: Vector3, uv: Vector2) -> int:
		kit._tone = Color(clampf(1.10 - p.distance_to(hot) / 0.52, 0.0, 1.0), clampf((0.532 - p.z) / 0.10, 0.0, 1.0), 0.0)
		return kit._corner(p, Vector3.BACK, uv, Vector2.ZERO)
	for j in deep.size() - 1:
		for k in ring.size():
			var a: Vector3 = spot.call(k, j)
			var b: Vector3 = spot.call(k + 1, j)
			var c: Vector3 = spot.call(k + 1, j + 1)
			var d: Vector3 = spot.call(k, j + 1)
			var along := k * 0.052
			var in_way := MOUTH + Vector3(0.0, 0.0, a.z) - a
			kit._quad(add.call(a, Vector2(a.z, along)), add.call(b, Vector2(b.z, along + 0.052)), add.call(c, Vector2(c.z, along + 0.052)), add.call(d, Vector2(d.z, along)), in_way)
	var last := deep.size() - 1
	for r in 4:
		for k in ring.size():
			var mid := MOUTH + Vector3.BACK * float(deep[last])
			var a := mid.lerp(spot.call(k, last), 1.0 - r / 4.0)
			var b := mid.lerp(spot.call(k + 1, last), 1.0 - r / 4.0)
			var c := mid.lerp(spot.call(k + 1, last), 1.0 - (r + 1) / 4.0)
			var d := mid.lerp(spot.call(k, last), 1.0 - (r + 1) / 4.0)
			kit._quad(add.call(a, Vector2(a.x, a.y)), add.call(b, Vector2(b.x, b.y)), add.call(c, Vector2(c.x, c.y)), add.call(d, Vector2(d.x, d.y)), Vector3.BACK)
	kit.end_small()
	kit.resume("body")
	kit.beam(MOUTH + Vector3(0.0, 0.02, 0.35), Vector3(0.0, -0.34, 1.0), Color("ff8a3c"), 3.2, 2.6, 61.0)


static func _tray(kit: Kit) -> void:
	var c := Vector3(MOUTH.x, 0.0, 0.612)
	kit.use(Stuff.CAST, Color("b4b0aa"), 0.32, 0.56)
	var under := PackedVector2Array([Vector2(-0.340, -0.130), Vector2(-0.340, 0.084), Vector2(-0.306, 0.118), Vector2(0.306, 0.118), Vector2(0.340, 0.084), Vector2(0.340, -0.130)])
	kit.push(Transform3D(Basis.IDENTITY, c))
	kit.prism(under, 0.236, 0.254, 3, 0.004)
	kit.pop()
	# walls: a long front with cut corners, two sides
	var plan_out := PackedVector2Array([Vector2(-0.352, -0.130), Vector2(-0.352, 0.086), Vector2(-0.310, 0.128), Vector2(0.310, 0.128), Vector2(0.352, 0.086), Vector2(0.352, -0.130)])
	var plan_in := PackedVector2Array([Vector2(-0.330, -0.130), Vector2(-0.330, 0.076), Vector2(-0.300, 0.106), Vector2(0.300, 0.106), Vector2(0.330, 0.076), Vector2(0.330, -0.130)])
	for k in 5:
		var a := plan_out[k]
		var b := plan_out[k + 1]
		var d := plan_in[k + 1]
		var e := plan_in[k]
		var faces: Array[PackedVector3Array] = []
		var outs := PackedVector3Array()
		var lo := c + Vector3.UP * 0.236
		var hi := c + Vector3.UP * 0.346
		var v := func(p: Vector2, at: Vector3) -> Vector3: return at + Vector3(p.x, 0.0, p.y)
		faces.append(PackedVector3Array([v.call(a, lo), v.call(b, lo), v.call(b, hi), v.call(a, hi)]))
		outs.append(Vector3(a.x + b.x - d.x - e.x, 0.0, a.y + b.y - d.y - e.y))
		faces.append(PackedVector3Array([v.call(e, lo), v.call(d, lo), v.call(d, hi), v.call(e, hi)]))
		outs.append(-outs[0])
		faces.append(PackedVector3Array([v.call(a, hi), v.call(b, hi), v.call(d, hi), v.call(e, hi)]))
		outs.append(Vector3.UP)
		kit.solid(faces, 0.005, 0.8, outs)
	for x: float in [-0.25, 0.25]:
		kit.block(c + Vector3(x, 0.205, -0.045), Vector3(0.028, 0.070, 0.150), 0.005)
	# a heap of them, and the ones on top one by one
	var ores: Array[Color] = [Color("8c4a34"), Color("e08a34"), Color("6a4a44"), Color("c06a34"), Color("7a3428"), Color("d8a24c"), Color("8a5a42"), Color("4a3d3c")]
	kit.use(Stuff.BRICK, Color("4a2f26"), 0.2, 0.6)
	var heap := func(x: float, z: float) -> float:
		return 0.258 + 0.034 * smoothstep(0.10, -0.10, z) + 0.006 * sin(x * 21.0 + z * 9.0) + 0.004 * sin(x * 47.0 - z * 31.0)
	kit._patch()
	var first := kit._body.verts.size()
	for j in 5:
		for i in 21:
			var x := lerpf(-0.328, 0.328, i / 20.0)
			var z := lerpf(-0.126, 0.104, j / 4.0)
			kit._corner(c + Vector3(x, heap.call(x, z), z), Vector3.UP, Vector2(x, z), Vector2(x, z))
	for j in 4:
		for i in 20:
			var q := first + j * 21 + i
			kit._quad(q, q + 1, q + 22, q + 21, Vector3.UP)
	for j in 6:
		for i in 20:
			var x := -0.306 + 0.612 * (i + 0.5 * (j % 2)) / 19.6 + kit.rand(-0.006, 0.006)
			var z := lerpf(-0.106, 0.090, j / 5.0) + kit.rand(-0.008, 0.008)
			if absf(x) > 0.312 or kit.rand(0.0, 1.0) < 0.10:
				continue
			var size := kit.rand(0.0150, 0.0225)
			# rusty lumps among darker ones with a metal glint
			var dark := kit.rand(0.0, 1.0) < 0.45
			var tone := ores[int(kit.rand(0.0, 7.99))]
			kit.use(Stuff.CAST if dark else Stuff.BRICK, Color("8d8a90").darkened(kit.rand(0.0, 0.5)) if dark else tone.darkened(kit.rand(0.0, 0.3)), 0.7 if dark else 0.1, kit.rand(0.75, 1.0))
			kit.clean(0.2)
			kit.small()
			kit.push(Transform3D(Basis.from_euler(Vector3(kit.rand(0, TAU), kit.rand(0, TAU), kit.rand(0, TAU))), c + Vector3(x, float(heap.call(x, z)) + size * kit.rand(0.15, 0.75), z)))
			_lump(kit, size)
			kit.pop()
			kit.end_small()


## A pellet of ore: a ball knocked out of shape.
static func _lump(kit: Kit, r: float) -> void:
	var first := kit._body.verts.size()
	kit.ball(Vector3.ZERO, Vector3(r, r * 0.86, r * 0.94), 6, 4)
	var seed := kit.rand(0.0, 50.0)
	var inverse := kit.place.affine_inverse()
	for i in range(first, kit._body.verts.size()):
		var p := inverse * kit._body.verts[i]
		var d := p.normalized()
		var bump := 1.0 + 0.20 * sin(d.x * 3.1 + seed) * cos(d.y * 2.7 - seed) + 0.14 * sin(d.z * 4.3 + seed * 2.0)
		kit._body.verts[i] = kit.place * (p * bump)


static func _front_plates(kit: Kit) -> void:
	kit.use(Stuff.STEEL, STEEL.darkened(0.10), 0.50, 0.52)
	kit.clean(0.5)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(MOUTH.x + 0.02, 0.862, 0.483)))
	kit.prism(Kit.oct(0.480, 0.112, 0.022), 0.0, 0.016, 1, 0.005)
	kit.prism(PackedVector2Array([Vector2(-0.075, -0.030), Vector2(0.075, -0.030), Vector2(0.050, 0.016), Vector2(-0.050, 0.016)]), 0.016, 0.026, 1, 0.004)
	kit.use(Stuff.CAST, IRON, 0.8)
	for x: float in [-0.215, 0.215]:
		for y: float in [-0.034, 0.034]:
			kit.rivet(Vector3(x, 0.016, y), Vector3.UP, 0.0085)
	kit.pop()
	kit.use(Stuff.SHEET, Color("8a8680"), 0.4)
	kit.block(Vector3(0.392, 0.862, 0.487), Vector3(0.138, 0.098, 0.007), 0.002, 0.3)
	kit.mark("plate_smelter", Vector3(0.392, 0.862, 0.4912), Vector3.BACK, 0.130)
	# the lamp, in its own set so the game can switch it
	kit.use(Stuff.CAST, BRASS, 0.15, 0.85)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.405, 0.850, 0.483)))
	kit.spin(PackedVector2Array([Vector2(0.049, 0.0), Vector2(0.049, 0.008), Vector2(0.044, 0.010), Vector2(0.044, 0.016), Vector2(0.040, 0.021), Vector2(0.035, 0.021), Vector2(0.031, 0.013)]), 0.0025, 0.8, 28)
	kit.pop()
	kit.body("lamp", Transform3D.IDENTITY, {}, "lamp")
	kit.ball(Vector3(-0.405, 0.850, 0.4935), Vector3(0.0315, 0.0315, 0.019), 20, 10)
	kit.resume("body")
	# right side: a riveted cover with its catch, and the maker's plate by the foot
	kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.565, 0.868, 0.16)))
	kit.use(Stuff.STEEL, STEEL.darkened(0.10), 0.50, 0.52)
	kit.clean(0.5)
	kit.prism(Kit.oct(0.330, 0.100, 0.018), 0.0, 0.014, 1, 0.005)
	kit.prism(PackedVector2Array([Vector2(-0.055, -0.026), Vector2(0.055, -0.026), Vector2(0.036, 0.012), Vector2(-0.036, 0.012)]), 0.014, 0.022, 1, 0.003)
	kit.use(Stuff.CAST, IRON, 0.8)
	for x: float in [-0.142, 0.142]:
		for y: float in [-0.030, 0.030]:
			kit.rivet(Vector3(x, 0.014, y), Vector3.UP, 0.0075)
	kit.pop()
	kit.use(Stuff.SHEET, Color("8a8680"), 0.4)
	kit.block(Vector3(0.570, 0.268, 0.245), Vector3(0.006, 0.066, 0.168), 0.002, 0.3)
	kit.mark("small_a", Vector3(0.5738, 0.268, 0.245), Vector3.RIGHT, 0.160)


static func _hood(kit: Kit) -> void:
	kit.use(Stuff.SHEET, Color("d2cfc9"), 0.35, 0.46)
	var low := Kit.oct(0.880, 0.750, 0.080)
	var high := Kit.oct(0.372, 0.352, 0.055)
	kit.loft(low, 1.016, low, 1.070, 0, 0.005)
	kit.turned = true
	kit.loft(low, 1.070, high, 1.340, 1, 0.007)
	kit.turned = false
	var y0 := 1.070
	var y1 := 1.340
	for q: Array in [[Vector3.BACK, 0.375, 0.176], [Vector3.FORWARD, 0.375, 0.176], [Vector3.RIGHT, 0.440, 0.186], [Vector3.LEFT, 0.440, 0.186]]:
		var way: Vector3 = q[0]
		var foot := way * float(q[1]) + Vector3.UP * y0
		var head := way * float(q[2]) + Vector3.UP * y1
		var slope := (head - foot).normalized()
		var across := way.cross(Vector3.UP)
		var out := across.cross(slope).normalized()
		if out.dot(way) < 0.0:
			out = -out
		kit.use(Stuff.SHEET, Color("cbc8c2"), 0.35, 0.44)
		kit.turned = true
		# the lap where two sheets meet, riveted down both sides
		kit.block((foot + head) * 0.5 + out * 0.0012, Vector3(0.056, foot.distance_to(head) - 0.012, 0.004), 0.002, 0.6, Basis(slope.cross(out), slope, out), [Vector3.FORWARD])
		kit.turned = false
		kit.use(Stuff.CAST, IRON, 0.2, 0.6)
		for k in 4:
			for s: float in [-0.018, 0.018]:
				kit.rivet(foot.lerp(head, 0.12 + k * 0.25) + across * s + out * 0.0032, out, 0.0068)
		for k in 6:
			var reach := 0.31 if absf(way.z) > 0.5 else 0.25
			kit.rivet(way * float(q[1]) + across * lerpf(-reach, reach, k / 5.0) + Vector3.UP * 1.044, way, 0.0068)
			if k in [1, 4]:
				kit.rivet(foot.lerp(head, 0.90) + across * lerpf(-0.13, 0.13, float(k == 4)) + out * 0.001, out, 0.0068)
		# smoke leaks along the lap and out of its foot
		kit.soot(foot.lerp(head, 0.02), head, 0.150, 1.05, 0.8)
		var beside := 0.24 if absf(way.x) > 0.5 else -0.13
		kit.soot(foot.lerp(head, 0.02) + across * beside, foot.lerp(head, 0.75) + across * beside * 0.5, 0.16, 1.0 if absf(way.x) > 0.5 else 0.6, 0.8)
		if absf(way.x) > 0.5:
			kit.soot(foot.lerp(head, 0.10) - across * 0.15, foot.lerp(head, 0.8) - across * 0.08, 0.16, 0.95, 0.8)
		kit.drip(foot + Vector3.DOWN * 0.004 - across * 0.3, foot + Vector3.DOWN * 0.004 + across * 0.3, 0.06, 0.03, 0.55)
	# and rolls down from where the chimney joins
	for k in 12:
		var a := TAU * k / 12.0 + 0.2
		var side := Vector3(sin(a), 0.0, cos(a))
		kit.soot(side * 0.15 + Vector3.UP * 1.345, side * kit.rand(0.20, 0.30) + Vector3.UP * kit.rand(1.20, 1.30), kit.rand(0.12, 0.20), kit.rand(0.85, 1.15), 1.0)


static func _chimney(kit: Kit) -> void:
	var stack := Kit.oct(0.316, 0.304, 0.060)
	kit.use(Stuff.SHEET, Color("b8b4ae"), 0.4, 0.42)
	kit.turned = true
	kit.loft(stack, 1.336, stack, 1.895, 0, 0.012, 0.4)
	kit.turned = false
	kit.use(Stuff.CAST, IRON, 0.4, 0.5)
	kit.tube(Kit.resample(Kit.round_the(Kit.oct(0.324, 0.312, 0.061), 1.341), 0.012), 0.0085, 5, 0.22, 0, true)
	kit.heat(Vector3(0.0, 1.50, 0.0), Vector3(0.0, 1.80, 0.0), 0.32, 2.3, 0.6)
	for spot: Array in [[Vector3(-0.06, 1.36, 0.16), 0.15, 0.75], [Vector3(0.10, 1.40, 0.16), 0.17, 0.95], [Vector3(-0.16, 1.40, 0.05), 0.18, 0.8], [Vector3(0.16, 1.44, 0.03), 0.20, 1.0], [Vector3(0.0, 1.38, -0.16), 0.2, 0.9],
			[Vector3(-0.10, 1.88, 0.16), 0.08, 0.7], [Vector3(0.16, 1.80, -0.06), 0.16, 0.8]]:
		kit.soot(spot[0], (spot[0] as Vector3) + Vector3.UP * 0.05, spot[1], spot[2], 0.6)
	# collar: a painted cast rim round an open flue
	kit.use(Stuff.PAINT, ORANGE.darkened(0.04), 0.95)
	kit.frame(Kit.oct(0.386, 0.374, 0.074), Kit.oct(0.272, 0.260, 0.050), 1.885, 1.978, 3, 0.010)
	kit.use(Stuff.RUSTED, Color("8c857e"), 0.9, 0.35)
	var flue := Kit.oct(0.264, 0.252, 0.048)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in 8:
		var a := flue[k]
		var b := flue[(k + 1) % 8]
		faces.append(PackedVector3Array([Vector3(a.x, 1.50, a.y), Vector3(b.x, 1.50, b.y), Vector3(b.x, 1.968, b.y), Vector3(a.x, 1.968, a.y)]))
		outs.append(-Vector3(a.x + b.x, 0.0, a.y + b.y))
	var lid := PackedVector3Array()
	for p in flue:
		lid.append(Vector3(p.x, 1.50, p.y))
	faces.append(lid)
	outs.append(Vector3.UP)
	kit.solid(faces, 0.008, 0.0, outs)
	kit.soot(Vector3(0.0, 1.50, 0.0), Vector3(0.0, 1.74, 0.0), 0.24, 1.2, 0.7)


static func _gas_line(kit: Kit) -> void:
	var z := -0.22
	var x := 0.742
	kit.use(Stuff.CAST, Color("ece9e3"), 0.45, 0.66)
	kit.tube(Kit.bend(PackedVector3Array([Vector3(0.560, 0.880, z), Vector3(x, 0.880, z), Vector3(x, 0.800, z)]), 0.075, 7), 0.030, 15)
	kit.tube(Kit.bend(PackedVector3Array([Vector3(x, 0.330, z), Vector3(x, 0.245, z), Vector3(0.560, 0.245, z)]), 0.075, 7), 0.030, 15)
	kit.tube(PackedVector3Array([Vector3(x, 0.800, z), Vector3(x, 0.565, z), Vector3(x, 0.330, z)]), 0.028, 15)
	for y: float in [0.880, 0.245]:
		kit.drum(Vector3(0.565, y, z), Vector3.RIGHT, 0.062, 0.018, 0.003, 0.9, 24)
		kit.nut(Vector3(0.583, y, z), Vector3.RIGHT, 0.046, 0.036)
		kit.nut(Vector3(0.625, y, z), Vector3.RIGHT, 0.040, 0.020)
		kit.drip(Vector3(0.567, y - 0.05, z - 0.03), Vector3(0.567, y - 0.05, z + 0.03), 0.20, 0.03, 0.8)
	for y: float in [0.806, 0.630, 0.478, 0.304]:
		kit.drum(Vector3(x, y - 0.013, z), Vector3.UP, 0.041, 0.026, 0.004, 0.9, 22)
	# lagging, wound on and tied
	for part: Array in [[0.642, 0.794], [0.316, 0.466]]:
		kit.use(Stuff.CANVAS, CLOTH, 0.9)
		var path := PackedVector3Array()
		var steps := 15
		for k in steps + 1:
			path.append(Vector3(x + kit.rand(-0.0030, 0.0030), lerpf(part[0], part[1], float(k) / steps), z + kit.rand(-0.0030, 0.0030)))
		kit.tube(path, 0.0450, 16, 0.085)
		kit.use(Stuff.STEEL, Color("77716a"), 0.7)
		for t: float in [0.24, 0.76]:
			var y := lerpf(part[0], part[1], t)
			kit.tube(PackedVector3Array(_circle(Vector3(x, y, z), Vector3.UP, 0.0490, 18)), 0.0022, 4, 0.0, 0, true)
	# the valve
	kit.use(Stuff.CAST, Color("ece9e3"), 0.7, 0.62)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z)))
	kit.spin(PackedVector2Array([Vector2(0.034, 0.500), Vector2(0.040, 0.508), Vector2(0.050, 0.530), Vector2(0.054, 0.553), Vector2(0.050, 0.578), Vector2(0.040, 0.600), Vector2(0.034, 0.608)]), 0.003, 0.7, 20)
	kit.pop()
	kit.nut(Vector3(x, 0.476, z), Vector3.UP, 0.046, 0.028)
	kit.nut(Vector3(x, 0.604, z), Vector3.UP, 0.046, 0.028)
	kit.drum(Vector3(x + 0.035, 0.553, z), Vector3.RIGHT, 0.024, 0.042, 0.003, 0.9, 16)
	kit.nut(Vector3(x + 0.072, 0.553, z), Vector3.RIGHT, 0.021, 0.014)
	kit.use(Stuff.STEEL, STEEL, 0.5, 0.7)
	kit.tube(PackedVector3Array([Vector3(x + 0.080, 0.553, z), Vector3(x + 0.128, 0.553, z)]), 0.0065, 10)
	kit.use(Stuff.CAST, DARK_STEEL, 0.5, 0.6)
	kit.tube(_circle(Vector3(x + 0.118, 0.553, z), Vector3.RIGHT, 0.050, 24), 0.0062, 6, 0.0, 0, true)
	for k in 3:
		var a := PI * k / 3.0 + 0.3
		var spoke := Vector3(0.0, sin(a), cos(a)) * 0.049
		kit.tube(PackedVector3Array([Vector3(x + 0.118, 0.553, z) - spoke, Vector3(x + 0.118, 0.553, z) + spoke]), 0.0046, 6)
	kit.drum(Vector3(x + 0.108, 0.553, z), Vector3.RIGHT, 0.013, 0.020, 0.002, 1.0, 12)


static func _circle(at: Vector3, axis: Vector3, r: float, steps: int) -> PackedVector3Array:
	var turn := Kit.facing(axis)
	var out := PackedVector3Array()
	for k in steps + 1:
		var a := TAU * k / steps
		out.append(at + turn * Vector3(sin(a) * r, 0.0, cos(a) * r))
	return out


static func _cable_box(kit: Kit) -> void:
	var at := Vector3(-0.640, 0.555, 0.235)
	kit.use(Stuff.PAINT, Color("8a857d"), 0.85, 0.45)
	kit.block(at, Vector3(0.140, 0.290, 0.225), 0.010)
	kit.block(at + Vector3(-0.073, 0.0, 0.0), Vector3(0.010, 0.258, 0.194), 0.004)
	kit.use(Stuff.CAST, IRON, 0.8)
	for y: float in [-0.110, 0.110]:
		for z: float in [-0.080, 0.080]:
			kit.screw(at + Vector3(-0.078, y, z), Vector3.LEFT, 0.0085)
	kit.mark("volts", at + Vector3(-0.0785, 0.010, 0.0), Vector3.LEFT, 0.085)
	for k in 3:
		var z := 0.168 + k * 0.066
		var high := 0.872 - k * 0.030
		var low := 0.262 + k * 0.028
		var far := -0.668 - k * 0.006
		kit.use(Stuff.RUBBER, CABLE, 0.6, 0.46)
		kit.tube(Kit.bend(PackedVector3Array([Vector3(far, 0.690, z), Vector3(far, high, z), Vector3(-0.560, high, z)]), 0.080, 7), 0.0185, 10)
		kit.tube(Kit.bend(PackedVector3Array([Vector3(far, 0.420, z), Vector3(far, low, z), Vector3(-0.560, low, z)]), 0.080, 7), 0.0185, 10)
		kit.use(Stuff.CAST, IRON, 0.6, 0.6)
		kit.nut(Vector3(-0.565, high, z), Vector3.LEFT, 0.0275, 0.022)
		kit.nut(Vector3(-0.565, low, z), Vector3.LEFT, 0.0275, 0.022)
		kit.nut(Vector3(far, 0.699, z), Vector3.UP, 0.0260, 0.020)
		kit.nut(Vector3(far, 0.411, z), Vector3.DOWN, 0.0260, 0.020)


## The side the scan shows: a covered cleaning hatch in the painted band above the bricks.
static func _back(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.862, -0.483)))
	kit.use(Stuff.STEEL, STEEL, 0.8, 0.45)
	kit.prism(Kit.oct(0.520, 0.120, 0.020), 0.0, 0.014, 1, 0.005)
	for y in 4:
		kit.use(Stuff.STEEL, Color("6a6662"), 0.6, 0.4)
		kit.block(Vector3(0.0, 0.0165, -0.036 + y * 0.024), Vector3(0.360, 0.007, 0.011), 0.002, 0.6, Basis(Vector3.RIGHT, 0.35))
	kit.use(Stuff.CAST, IRON, 0.8)
	for x: float in [-0.235, 0.235]:
		for y: float in [-0.038, 0.038]:
			kit.bolt(Vector3(x, 0.014, y), Vector3.UP, 0.0095)
	kit.pop()
	kit.mark("hot", Vector3(-0.42, 0.862, -0.4862), Vector3.FORWARD, 0.092)
