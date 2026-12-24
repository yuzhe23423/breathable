extends RefCounted
## The heater: a steel case on a thick painted base, with louvred windows at its front and right side where four rods glow, six
## pressed fins hot along their tops, and a fan under a wire guard. Its shape is measured off the approved picture, its
## surfaces follow the photograph beside it.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
## The picture's units in metres: the heater fills its 2 m cell but for a hand's breadth all round.
const SCALE := 1.08

const ORANGE := Color("ab4409")
const WHITE := Color("e2ddd3")
const GREY := Color("5e6165")
const DARK := Color("4b4d50")
const BLACK := Color("2d2e30")
const GAP_TONE := Color("1b1a19")
const STEEL := Color("e6e3dc")
const IRON := Color("e8e4de")
const NICKEL := Color("f0ece4")
const FIN := Color("e3dfd7")
const CERAMIC := Color("cfc6b6")
const RED_HOT := Color("ff1600")
const ORANGE_HOT := Color("ff4c14")
const EMBER := Color("ff3208")
const FIN_HOT := Color("ff6a08")

const BASE := Vector2(0.814, 0.709)
const BASE_CUT := 0.141
const CASE := Vector2(0.782, 0.669)
const CASE_CUT := 0.135
const FOOT := 0.308
const HEAD := 1.292
## Heights of the seams across the sides, and across the cut corners.
const SEAMS: Array[float] = [0.553, 1.063]
const CORNER_SEAMS: Array[float] = [0.380, 1.195]
## Sheets are this thick, lie this far apart, and what is behind them lies this deep.
const SHEET := 0.012
const GAP := 0.005
const BEHIND := 0.009
## The windows: half as wide (front, side) and high as their frames, their middle, and how broad the frame is.
const WINDOW := 0.465
const SIDE_WINDOW := 0.353
const WINDOW_HIGH := 0.3645
const WINDOW_MID := 0.8055
const RIM := 0.043
const DEEP := 0.155
const RODS: Array[float] = [0.975, 0.8375, 0.700, 0.5625]
const PITCH := 0.1375
const DECK := 1.374
const FIN_TOP := 1.672
const FAN := Vector2(0.381, -0.040)
const FAN_BOX := Vector2(0.381, -0.028)
const FAN_HALF := Vector2(0.216, 0.292)
const FAN_SPEED := 1.5
## How far the legs reach down where the ground falls away.
const DOWN := -0.70


static func build(kit: Kit) -> void:
	kit.push(Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO))
	_base(kit)
	_case(kit)
	_window(kit, _on(0.0, CASE.y), WINDOW)
	_window(kit, _on(PI * 0.5, CASE.x), SIDE_WINDOW)
	_front(kit)
	_right(kit)
	_left(kit)
	_back(kit)
	_cable(kit)
	_rim(kit)
	_fins(kit)
	_fan(kit)
	_legs(kit)
	kit.lamp(Vector3(0.30, 0.55, 0.24), Color("ff6a2a"), 1.1, 2.4, true)
	kit.pop()


# The way onto a side of the case that looks along `angle` and lies `away` from the middle: x runs across it, y out of it and z
# down it, from the middle of its foot on the ground.
static func _on(angle: float, away: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(sin(angle), 0.0, cos(angle)) * away)


static func _oct(half: Vector2, inset: float, cut: float) -> PackedVector2Array:
	return Kit.oct((half.x - inset) * 2.0, (half.y - inset) * 2.0, cut)


static func _base(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.24, 0.40)
	kit.tiers([_oct(BASE, 0.010, BASE_CUT), _oct(BASE, 0.0, BASE_CUT), _oct(BASE, 0.0, BASE_CUT), _oct(BASE, 0.026, BASE_CUT - 0.008), _oct(BASE, 0.12, 0.11)],
		[0.0, 0.010, 0.156, 0.238, 0.238], 0, 0.012)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.prism(_oct(CASE, 0.075, 0.12), 0.236, 0.268, 0, 0.003, 0.0)
	for q: Array in [[Vector3(-0.70, 0.16, 0.64), 0.20], [Vector3(0.74, 0.12, 0.62), 0.24], [Vector3(0.10, 0.02, 0.709), 0.22], [Vector3(0.814, 0.04, -0.20), 0.24], [Vector3(-0.30, 0.22, 0.69), 0.16],
			[Vector3(-0.814, 0.05, 0.1), 0.26], [Vector3(0.2, 0.05, -0.709), 0.26]]:
		kit.stain(q[0], q[1], 0.42)


# --- the case ---

static func _case(kit: Kit) -> void:
	kit.use(Stuff.PAINT, WHITE, 0.15)
	kit.loft(_oct(CASE, 0.045, CASE_CUT), 0.264, _oct(CASE, 0.0, CASE_CUT), FOOT - GAP * 0.5, 0, 0.005, 0.8)
	for q: Array in [[0.0, CASE.y, CASE.x - CASE_CUT, WINDOW], [PI * 0.5, CASE.x, CASE.y - CASE_CUT, SIDE_WINDOW], [PI, CASE.y, CASE.x - CASE_CUT, 0.0], [-PI * 0.5, CASE.x, CASE.y - CASE_CUT, 0.0]]:
		var half: float = q[2]
		var open: float = q[3]
		kit.push(_on(q[0], q[1]))
		_behind(kit, half, open)
		kit.use(Stuff.PAINT, WHITE.darkened(kit.rand(0.0, 0.025)), 0.075)
		if open > 0.0:
			_window_sheets(kit, half - GAP * 0.5, open - 0.020)
		else:
			_sheet(kit, half - GAP * 0.5, SEAMS[1], HEAD)
			_sheet(kit, half - GAP * 0.5, SEAMS[0], SEAMS[1])
			_sheet(kit, half - GAP * 0.5, FOOT, SEAMS[0])
		kit.pop()
		# what runs down the paint from under the rim, and the dust that lies on its foot
		var out := Vector3(sin(float(q[0])), 0.0, cos(float(q[0])))
		var along := Vector3(out.z, 0.0, -out.x)
		for k in 4:
			var from := out * float(q[1]) + along * kit.rand(-half, half) + Vector3.UP * HEAD
			kit.drip(from, from + along * kit.rand(0.02, 0.10), kit.rand(0.07, 0.20), 0.018, kit.rand(0.25, 0.5))
		kit.stain_along(out * float(q[1]) - along * half + Vector3.UP * FOOT, out * float(q[1]) + along * half + Vector3.UP * FOOT, 0.080, 0.62)
	var half := CASE_CUT * sqrt(0.5) - GAP * 0.4
	var away := (CASE.x + CASE.y - CASE_CUT) * sqrt(0.5)
	for k in 4:
		var angle := PI * 0.25 + PI * 0.5 * k
		var aside := (CASE.x - CASE.y) * sqrt(0.5) * (1.0 if k % 2 == 0 else -1.0)
		kit.push(_on(angle, away) * Transform3D(Basis.IDENTITY, Vector3(aside, 0.0, 0.0)))
		_behind(kit, half + GAP * 0.4, 0.0)
		kit.use(Stuff.PAINT, WHITE.darkened(kit.rand(0.0, 0.03)), 0.075)
		_sheet(kit, half, CORNER_SEAMS[1], HEAD)
		_sheet(kit, half, CORNER_SEAMS[0], CORNER_SEAMS[1])
		_sheet(kit, half, FOOT, CORNER_SEAMS[0])
		_tab(kit, Vector2(0.0, CORNER_SEAMS[1] - GAP * 0.5), 0.050, 0.032, 0.043)
		kit.use(Stuff.CAST, IRON, 0.4)
		for y: float in [1.245, 0.345]:
			kit.screw(Vector3(0.0, 0.0, -y), Vector3.UP, 0.0085, 0.55)
		kit.pop()


# The dark of the case behind the gaps between its sheets, open where the window is.
static func _behind(kit: Kit, half: float, open: float) -> void:
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	var x := half - BEHIND * tan(PI / 8.0)
	var a := PackedVector3Array([Vector3(-x, -BEHIND, -FOOT + 0.01), Vector3(x, -BEHIND, -FOOT + 0.01), Vector3(x, -BEHIND, -HEAD - 0.01), Vector3(-x, -BEHIND, -HEAD - 0.01)])
	if open <= 0.0:
		kit.plane(a, Vector3.UP)
		return
	var w := open - 0.010
	var h := WINDOW_HIGH - 0.010
	var b := PackedVector3Array([Vector3(-w, -BEHIND, -WINDOW_MID + h), Vector3(w, -BEHIND, -WINDOW_MID + h), Vector3(w, -BEHIND, -WINDOW_MID - h), Vector3(-w, -BEHIND, -WINDOW_MID - h)])
	for k in 4:
		var k2 := (k + 1) % 4
		kit.plane(PackedVector3Array([a[k], a[k2], b[k2], b[k]]), Vector3.UP)


# A sheet across a side, `half` as wide, from height `low` to `high`.
static func _sheet(kit: Kit, half: float, low: float, high: float) -> void:
	var y0 := low + GAP * 0.5
	var y1 := high - GAP * 0.5
	kit.prism(PackedVector2Array([Vector2(-half, -y0), Vector2(half, -y0), Vector2(half, -y1), Vector2(-half, -y1)]), -SHEET, 0.0, 1, 0.004, 0.7)


# The sheets round a window: one over it, one below, one each side. Their edges at the window lie under its frame.
static func _window_sheets(kit: Kit, half: float, open: float) -> void:
	var top := WINDOW_MID + WINDOW_HIGH - 0.020
	var foot := WINDOW_MID - WINDOW_HIGH + 0.020
	for q: Array in [[HEAD - GAP * 0.5, top, SEAMS[1] + GAP * 0.5], [FOOT + GAP * 0.5, foot, SEAMS[0] - GAP * 0.5]]:
		var far: float = q[0]
		var near: float = q[1]
		var seam: float = q[2]
		var pieces: Array[PackedVector2Array] = [PackedVector2Array([Vector2(-half, far), Vector2(half, far), Vector2(open, near), Vector2(-open, near)]),
			PackedVector2Array([Vector2(-half, far), Vector2(-open, near), Vector2(-open, seam), Vector2(-half, seam)]),
			PackedVector2Array([Vector2(half, far), Vector2(open, near), Vector2(open, seam), Vector2(half, seam)])]
		_cut_sheet(kit, pieces, [Vector2(-half, far), Vector2(half, far), Vector2(-half, far), Vector2(-half, seam), Vector2(half, far), Vector2(half, seam),
			Vector2(-half, seam), Vector2(-open, seam), Vector2(half, seam), Vector2(open, seam)])
	for side: float in [-1.0, 1.0]:
		var y0 := SEAMS[0] + GAP * 0.5
		var y1 := SEAMS[1] - GAP * 0.5
		kit.prism(PackedVector2Array([Vector2(half * side, -y0), Vector2(open * side, -y0), Vector2(open * side, -y1), Vector2(half * side, -y1)]), -SHEET, 0.0, 1, 0.004, 0.7)


# A sheet made of flat `pieces` (across, height), its edge turned back along each pair of points in `rims`.
static func _cut_sheet(kit: Kit, pieces: Array[PackedVector2Array], rims: PackedVector2Array) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var mid := Vector2.ZERO
	var count := 0
	for piece in pieces:
		var face := PackedVector3Array()
		for p in piece:
			face.append(Vector3(p.x, 0.0, -p.y))
			mid += p
			count += 1
		faces.append(face)
		outs.append(Vector3.UP)
	mid /= count
	for k in range(0, rims.size(), 2):
		var a := Vector3(rims[k].x, 0.0, -rims[k].y)
		var b := Vector3(rims[k + 1].x, 0.0, -rims[k + 1].y)
		faces.append(PackedVector3Array([a, b, b + Vector3.DOWN * SHEET, a + Vector3.DOWN * SHEET]))
		outs.append((a + b) * 0.5 - Vector3(mid.x, 0.0, -mid.y))
	kit.solid(faces, 0.004, 0.7, outs)


# A finger flap hanging from height `at.y`, with the dark line of its slot round it; `top` and `foot` are half its widths.
static func _tab(kit: Kit, at: Vector2, top: float, foot: float, high: float) -> void:
	for q: Array in [[0.0042, 0.0012, GAP_TONE, 0.0], [0.0, 0.0050, WHITE, 0.2]]:
		var grow: float = q[0]
		kit.use(Stuff.PAINT, q[2], q[3])
		kit.prism(PackedVector2Array([Vector2(at.x - top - grow, -at.y), Vector2(at.x + top + grow, -at.y), Vector2(at.x + foot + grow, -at.y + high + grow), Vector2(at.x - foot - grow, -at.y + high + grow)]),
			0.0, q[1], 1, 0.0025, q[3])


# --- the windows ---

static func _window(kit: Kit, place: Transform3D, half: float) -> void:
	kit.push(place * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -WINDOW_MID)))
	var size := Vector2(half, WINDOW_HIGH)
	kit.use(Stuff.PAINT, BLACK.darkened(0.16), 0.12)
	kit.clean(0.45)
	kit.tiers([_oct(size, 0.0, 0.034), _oct(size, 0.0, 0.034), _oct(size, 0.007, 0.032), _oct(size, RIM - 0.008, 0.024), _oct(size, RIM, 0.022), _oct(size, RIM, 0.022)],
		[0.0, 0.011, 0.018, 0.018, 0.010, -DEEP], 0, 0.004, 0.9)
	kit.use(Stuff.CAST, IRON, 0.3)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.screw(Vector3((half - 0.024) * x, 0.018, (WINDOW_HIGH - 0.052) * z), Vector3.UP, 0.0062, 0.0)
	var wide := half - RIM
	_glow_back(kit, wide, WINDOW_HIGH - RIM)
	for y in RODS:
		_rod(kit, wide, WINDOW_MID - y)
	for k in RODS.size() + 1:
		_slat(kit, wide - 0.002, WINDOW_MID - RODS[0] - PITCH * 0.5 + PITCH * k)
	kit.pop()
	# scorched paint over the window, streaks from its lower corners
	var foot := WINDOW_HIGH + 0.012 - WINDOW_MID
	kit.soot(place * Vector3(-half * 0.55, 0.0, -WINDOW_MID - WINDOW_HIGH), place * Vector3(half * 0.45, 0.0, -WINDOW_MID - WINDOW_HIGH), 0.085, 0.52, 0.7)
	for k in 6:
		var x := kit.rand(-half, half)
		kit.drip(place * Vector3(x, 0.0, foot), place * Vector3(x + kit.rand(0.0, 0.05), 0.0, foot), kit.rand(0.06, 0.16), 0.014, kit.rand(0.35, 0.65))


## The polished back of a window: it throws back the light of the rods, brightest behind each.
static func _glow_back(kit: Kit, wide: float, high: float) -> void:
	kit.use(Stuff.SHEET, EMBER, 0.2, 0.7)
	kit._patch()
	var first := kit._body.verts.size()
	var rows := 22
	var columns := 8
	for j in rows + 1:
		var z := lerpf(-high, high, float(j) / rows)
		var near := 0.0
		for y in RODS:
			near = maxf(near, exp(-pow((z - WINDOW_MID + y) / 0.042, 2.0)))
		for i in columns + 1:
			var x := lerpf(-1.0, 1.0, float(i) / columns)
			kit.light(lerpf(0.0015, 0.030, near) * smoothstep(1.02, 0.72, absf(x)), 0.1)
			kit._corner(Vector3(x * wide, -DEEP, z), Vector3.UP, Vector2(x * wide, z), Vector2(x * wide, z))
	for j in rows:
		for i in columns:
			var q := first + j * (columns + 1) + i
			kit._quad(q, q + 1, q + columns + 2, q + columns + 1, Vector3.UP)


## A glowing rod across a window at height `z` (down from its middle), held in a box and a ceramic collar at each end.
static func _rod(kit: Kit, wide: float, z: float) -> void:
	var at := Vector3(0.0, -0.072, z)
	var reach := wide - 0.074
	for side: float in [-1.0, 1.0]:
		kit.use(Stuff.PAINT, DARK, 0.2)
		kit.block(at + Vector3((wide - 0.032) * side, 0.0, 0.0), Vector3(0.062, 0.050, 0.050), 0.004)
		kit.use(Stuff.PAINT, CERAMIC, 0.05, 0.6)
		kit.drum(at + Vector3((wide - 0.062) * side, 0.0, 0.0), Vector3.LEFT * side, 0.0315, 0.016, 0.003, 0.2, 12)
	kit.use(Stuff.RUBBER, ORANGE_HOT, 0.0, 0.95)
	kit.small()
	var first := kit._body.verts.size()
	var sides := 10
	var stops: Array[Vector2] = []
	for t: float in [0.0, 0.035, 0.08, 0.14, 0.22, 0.32, 0.5, 0.68, 0.78, 0.86, 0.92, 0.965, 1.0]:
		stops.append(Vector2(t * 2.0 - 1.0, 0.14 + 0.86 * smoothstep(0.0, 0.26, minf(t, 1.0 - t))))
	for stop in stops:
		for j in sides + 1:
			var a := TAU * j / sides
			var normal := Vector3(0.0, cos(a), sin(a))
			var lower := 0.5 + 0.5 * sin(a + 0.6)
			kit._tone = RED_HOT.lerp(ORANGE_HOT, lower)
			kit.light(lerpf(0.55, 1.05, lower) * stop.y, 0.0)
			kit._corner(at + Vector3(stop.x * reach, 0.0, 0.0) + normal * 0.0265, normal, Vector2(stop.x * reach, a * 0.0265), Vector2.ZERO)
	for k in stops.size() - 1:
		for j in sides:
			var q := first + k * (sides + 1) + j
			var a := TAU * (j + 0.5) / sides
			kit._quad(q, q + 1, q + sides + 2, q + sides + 1, Vector3(0.0, cos(a), sin(a)))
	kit.end_small()


## A louvre blade: bent sheet that falls to the front and turns down in a lip, its back lit by the rods. `z` is where its front edge
## lies.
static func _slat(kit: Kit, wide: float, z: float) -> void:
	kit.use(Stuff.PAINT, BLACK.darkened(0.34), 0.11)
	kit.clean(0.35)
	var over: Array[Vector2] = [Vector2(-0.088, -0.034), Vector2(-0.015, -0.007), Vector2(-0.007, 0.010)]
	var under: Array[Vector2] = [Vector2(-0.088, -0.0295), Vector2(-0.0185, -0.0035), Vector2(-0.0115, 0.0115)]
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for q: Array in [[over[0].lerp(over[1], 0.42), over[1], Vector2(0.35, -0.94)], [over[1], over[2], Vector2(0.9, -0.42)], [over[2], under[2], Vector2(0.3, 0.95)]]:
		var a: Vector2 = q[0]
		var b: Vector2 = q[1]
		var out: Vector2 = q[2]
		faces.append(PackedVector3Array([Vector3(-wide, a.x, z + a.y), Vector3(wide, a.x, z + a.y), Vector3(wide, b.x, z + b.y), Vector3(-wide, b.x, z + b.y)]))
		outs.append(Vector3(0.0, out.x, out.y))
	kit.solid(faces, 0.0025, 1.0, outs)
	for q: Array in [[over[0], over[0].lerp(over[1], 0.42), Vector2(0.35, -0.94), 0.030, 0.0], [under[0], under[1], Vector2(-0.35, 0.94), 0.075, 0.030], [under[1], under[2], Vector2(-0.9, 0.42), 0.030, 0.012]]:
		var out := Vector3(0.0, (q[2] as Vector2).x, (q[2] as Vector2).y).normalized()
		kit._new_shift()
		kit._patch()
		var first := kit._body.verts.size()
		for i in 7:
			var x := lerpf(-1.0, 1.0, i / 6.0)
			for end in 2:
				var p: Vector2 = q[end]
				var power: float = float(q[3 + end]) * smoothstep(1.1, 0.6, absf(x))
				kit._tone = BLACK.darkened(0.34).lerp(EMBER, clampf(power * 8.0, 0.0, 0.6))
				kit.light(power, 0.35)
				kit._corner(Vector3(x * wide, p.x, z + p.y), out, Vector2(x * wide, p.x) + kit._shift, Vector2(x * wide, p.x))
		for i in 6:
			var c := first + i * 2
			kit._quad(c, c + 1, c + 3, c + 2, out)


# --- what is fixed to the sides ---

static func _front(kit: Kit) -> void:
	kit.push(_on(0.0, CASE.y))
	_tab(kit, Vector2(-0.003, HEAD - GAP * 0.5), 0.097, 0.076, 0.042)
	kit.use(Stuff.CAST, IRON, 0.4)
	for q: Vector2 in [Vector2(-0.614, 1.262), Vector2(0.614, 1.262), Vector2(-0.24, 1.232), Vector2(0.24, 1.232), Vector2(-0.606, 1.030), Vector2(0.606, 1.030), Vector2(-0.606, 0.586), Vector2(0.606, 0.586),
			Vector2(-0.606, 0.345), Vector2(0.606, 0.345), Vector2(-0.30, 0.345), Vector2(0.30, 0.345)]:
		kit.screw(Vector3(q.x, 0.0, -q.y), Vector3.UP, 0.0095, 0.75)
	_plate(kit, "plate_heater", Vector2(0.0, 0.374), 0.132)
	# the lamp's collar; its glass is a set of its own, for the game to blink
	kit.use(Stuff.CAST, Color("77756f"), 0.35, 0.6)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(-0.541, 0.0, -1.199)))
	kit.spin(PackedVector2Array([Vector2(0.053, 0.0), Vector2(0.053, 0.007), Vector2(0.050, 0.016), Vector2(0.045, 0.021), Vector2(0.039, 0.021), Vector2(0.035, 0.010)]), 0.0025, 0.8, 28)
	kit.stain(Vector3.ZERO, 0.095, 0.4)
	kit.signal_lamp("status", "status", Vector3(0.0, 0.010, 0.0), Vector3(0.0355, 0.021, 0.0355))
	kit.pop()
	kit.pop()


static func _right(kit: Kit) -> void:
	kit.push(_on(PI * 0.5, CASE.x))
	_tab(kit, Vector2(-0.010, HEAD - GAP * 0.5), 0.104, 0.082, 0.042)
	for q: Vector2 in [Vector2(-0.445, 1.185), Vector2(0.445, 1.185), Vector2(-0.435, 0.420)]:
		_eye(kit, q)
	kit.use(Stuff.CAST, IRON, 0.4)
	for q: Vector2 in [Vector2(-0.500, 1.262), Vector2(0.500, 1.262), Vector2(-0.25, 1.232), Vector2(0.25, 1.232), Vector2(-0.452, 1.030), Vector2(0.452, 1.030), Vector2(-0.452, 0.586), Vector2(0.452, 0.586),
			Vector2(-0.500, 0.345), Vector2(0.500, 0.345)]:
		kit.screw(Vector3(q.x, 0.0, -q.y), Vector3.UP, 0.0095, 0.75)
	_gland(kit, Vector2(0.03, 0.374))
	_plate(kit, "small_a", Vector2(0.27, 0.376), 0.150)
	kit.pop()


static func _left(kit: Kit) -> void:
	kit.push(_on(-PI * 0.5, CASE.x))
	_tab(kit, Vector2(0.0, HEAD - GAP * 0.5), 0.104, 0.082, 0.042)
	for x: float in [-0.445, 0.445]:
		_eye(kit, Vector2(x, 1.185))
	# a cover over the wiring, bolted on, with a grip
	kit.use(Stuff.PAINT, WHITE.darkened(0.04), 0.2)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.808)))
	kit.tiers([Kit.oct(0.80, 0.440, 0.040), Kit.oct(0.80, 0.440, 0.040), Kit.oct(0.780, 0.420, 0.036)], [0.0, 0.010, 0.016], 1, 0.005)
	kit.use(Stuff.CAST, IRON, 0.5)
	for x: float in [-0.36, -0.12, 0.12, 0.36]:
		for z: float in [-0.182, 0.182]:
			kit.bolt(Vector3(x, 0.016, z), Vector3.UP, 0.0115, 0.7)
	kit.use(Stuff.STEEL, STEEL, 0.4, 0.6)
	kit.tube(Kit.bend(PackedVector3Array([Vector3(-0.10, 0.014, 0.06), Vector3(-0.10, 0.060, 0.06), Vector3(0.10, 0.060, 0.06), Vector3(0.10, 0.014, 0.06)]), 0.022, 5), 0.0085, 8, 0.0, 0, false, false)
	kit.mark("hot", Vector3(-0.27, 0.0170, -0.010), Vector3.UP, 0.120, Vector3.FORWARD)
	kit.mark("volts", Vector3(0.27, 0.0170, -0.010), Vector3.UP, 0.120, Vector3.FORWARD)
	kit.pop()
	kit.use(Stuff.CAST, IRON, 0.4)
	for q: Vector2 in [Vector2(-0.500, 1.262), Vector2(0.500, 1.262), Vector2(-0.500, 0.586), Vector2(0.500, 0.586), Vector2(-0.500, 1.030), Vector2(0.500, 1.030), Vector2(-0.500, 0.345), Vector2(0.500, 0.345), Vector2(0.0, 0.345)]:
		kit.screw(Vector3(q.x, 0.0, -q.y), Vector3.UP, 0.0095, 0.75)
	_plate(kit, "small_b", Vector2(0.0, 0.455), 0.150)
	kit.pop()


static func _back(kit: Kit) -> void:
	kit.push(_on(PI, CASE.y))
	# the air intake: slots pressed into the sheet
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.808)))
	kit.use(Stuff.PAINT, BLACK.lightened(0.06), 0.25)
	var size := Vector2(0.44, 0.205)
	kit.tiers([_oct(size, 0.0, 0.030), _oct(size, 0.0, 0.030), _oct(size, 0.006, 0.028), _oct(size, 0.034, 0.018), _oct(size, 0.034, 0.018)], [0.0, 0.009, 0.014, 0.014, 0.001], 0, 0.004)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.plane(PackedVector3Array([Vector3(-0.42, 0.0012, -0.18), Vector3(0.42, 0.0012, -0.18), Vector3(0.42, 0.0012, 0.18), Vector3(-0.42, 0.0012, 0.18)]), Vector3.UP)
	kit.use(Stuff.PAINT, BLACK, 0.25)
	for k in 7:
		kit.block(Vector3(0.0, 0.0085, -0.138 + 0.046 * k), Vector3(0.80, 0.0035, 0.036), 0.0015, 1.0, Basis(Vector3.RIGHT, -0.42), [Vector3.LEFT, Vector3.RIGHT])
	kit.pop()
	kit.use(Stuff.CAST, IRON, 0.4)
	for q: Vector2 in [Vector2(-0.614, 1.262), Vector2(0.614, 1.262), Vector2(0.0, 1.232), Vector2(-0.606, 1.030), Vector2(0.606, 1.030), Vector2(-0.606, 0.586), Vector2(0.606, 0.586), Vector2(-0.606, 0.345), Vector2(0.606, 0.345), Vector2(0.0, 0.345)]:
		kit.screw(Vector3(q.x, 0.0, -q.y), Vector3.UP, 0.0095, 0.75)
	_gland(kit, Vector2(-0.45, 0.420))
	kit.pop()


# A data plate `wide` metres across: the mark `id` on a thin sheet, screwed down at its corners.
static func _plate(kit: Kit, id: String, at: Vector2, wide: float) -> void:
	var cell: Rect2i = Kit.Marks.CELLS[id]
	var high := wide * cell.size.y / cell.size.x
	kit.use(Stuff.SHEET, Color("8a8680"), 0.4)
	kit.block(Vector3(at.x, 0.002, -at.y), Vector3(wide + 0.010, 0.004, high + 0.010), 0.0015, 0.4)
	kit.mark(id, Vector3(at.x, 0.0046, -at.y), Vector3.UP, wide, Vector3.FORWARD)


# A lifting eye: a cast ring standing out of a small welded plate.
static func _eye(kit: Kit, at: Vector2) -> void:
	kit.use(Stuff.CAST, Color("bdb8af"), 0.35)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(at.x, 0.0, -at.y)))
	kit.prism(Kit.oct(0.052, 0.108, 0.010), 0.0, 0.011, 1, 0.003)
	var ring := PackedVector3Array()
	for k in 17:
		var a := TAU * k / 16.0
		ring.append(Vector3(0.0, 0.040 + cos(a) * 0.028, sin(a) * 0.028))
	kit.tube(ring, 0.0095, 8, 0.0, 0, true)
	kit.stain(Vector3.ZERO, 0.115, 0.7)
	kit.pop()
	var foot := Vector3(at.x, 0.0, -at.y + 0.052)
	kit.drip(foot + Vector3.LEFT * 0.015, foot + Vector3.RIGHT * 0.015, 0.14, 0.018, 0.75)


# The nickel gland a cable goes in by.
static func _gland(kit: Kit, at: Vector2) -> void:
	kit.use(Stuff.CAST, NICKEL, 0.30, 0.80)
	var foot := Vector3(at.x, 0.0, -at.y)
	kit.drum(foot, Vector3.UP, 0.050, 0.008, 0.002, 0.8, 20)
	kit.nut(foot + Vector3.UP * 0.008, Vector3.UP, 0.044, 0.022)
	for k in 3:
		kit.drum(foot + Vector3.UP * (0.030 + 0.006 * k), Vector3.UP, 0.032, 0.0045, 0.0015, 0.4, 16)
	kit.nut(foot + Vector3.UP * 0.048, Vector3.UP, 0.038, 0.024)
	kit.push(Transform3D(Basis.IDENTITY, foot))
	kit.spin(PackedVector2Array([Vector2(0.033, 0.071), Vector2(0.031, 0.082), Vector2(0.025, 0.089), Vector2(0.018, 0.091)]), 0.002, 0.4, 16)
	kit.pop()
	kit.stain(foot, 0.10, 0.55)


# The braided cable from the gland on the right round the corner to the one at the back.
static func _cable(kit: Kit) -> void:
	kit.use(Stuff.BRAID, Color("a59c8c"), 0.15, 0.42)
	var from := Vector3(CASE.x + 0.080, 0.374, -0.03)
	var side := Vector3(0.900, 0.272, -0.36)
	var corner := Vector3(0.715, 0.262, -0.795)
	var to := Vector3(0.45, 0.420, -CASE.y - 0.080)
	var path := Kit.hang(from, Vector3(0.085, 0.0, 0.0), side, Vector3(0.004, 0.035, 0.150), 0.0, 14)
	path.append_array(Kit.hang(side, Vector3(-0.004, -0.035, -0.150), corner, Vector3(0.130, -0.010, -0.020), 0.0, 14).slice(1))
	path.append_array(Kit.hang(corner, Vector3(-0.130, 0.010, 0.020), to, Vector3(0.0, 0.0, -0.090), 0.0, 14).slice(1))
	kit.tube(path, 0.0205, 12, 0.0, 3, false, false)


# --- the top ---

static func _rim(kit: Kit) -> void:
	var step := Vector2(0.714, 0.604)
	var plate := Vector2(0.663, 0.527)
	kit.use(Stuff.PAINT, ORANGE, 0.20, 0.40)
	kit.tiers([_oct(CASE, 0.0, CASE_CUT), _oct(CASE, 0.034, CASE_CUT - 0.004), _oct(step, 0.0, 0.112), _oct(step, 0.0, 0.112), _oct(step, 0.005, 0.110), _oct(plate, 0.0, 0.096), _oct(plate, 0.0, 0.096)],
		[HEAD + GAP * 0.4, 1.359, 1.361, 1.381, 1.386, 1.386, DECK - 0.010], 0, 0.009)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.prism(_oct(CASE, 0.012, CASE_CUT), HEAD - 0.012, HEAD + 0.006, 0, 0.002, 0.0)
	# the grey deck: a shallow tray
	kit.use(Stuff.PAINT, GREY.darkened(0.14), 0.18)
	kit.clean(0.8)
	kit.tiers([_oct(plate, 0.004, 0.095), _oct(plate, 0.004, 0.095), _oct(plate, 0.030, 0.085), _oct(plate, 0.036, 0.083)], [DECK - 0.008, 1.3835, 1.3835, DECK], 1, 0.004)
	kit.use(Stuff.CAST, IRON, 0.5)
	for q: Vector2 in [Vector2(-0.555, 0.440), Vector2(-0.410, 0.450), Vector2(0.545, 0.440), Vector2(0.10, 0.452), Vector2(-0.565, -0.430), Vector2(0.575, -0.430), Vector2(0.0, -0.452), Vector2(-0.585, 0.05)]:
		kit.screw(Vector3(q.x, DECK, q.y), Vector3.UP, 0.0125, 0.6)
	for k in 7:
		kit.stain(Vector3(kit.rand(-0.6, 0.6), DECK, kit.rand(-0.45, 0.45)), kit.rand(0.10, 0.22), kit.rand(0.25, 0.45))


static func _fins(kit: Kit) -> void:
	for k in 6:
		_fin(kit, -0.431 + 0.104 * k)
	kit.use(Stuff.STEEL, STEEL, 0.5)
	for z: float in [0.245, -0.070]:
		kit.block(Vector3(-0.171, DECK + 0.009, z), Vector3(0.620, 0.018, 0.016), 0.003)
		for x: float in [-0.497, 0.155]:
			kit.block(Vector3(x, DECK + 0.004, z), Vector3(0.040, 0.008, 0.034), 0.003)


## A fin at `x`: a pressed sheet box with its corners cut, glowing along its top and dull lower down.
static func _fin(kit: Kit, x: float) -> void:
	const HALF := 0.017
	const PRESSED := 0.0045
	var round_it := PackedVector2Array([Vector2(0.310, DECK), Vector2(0.310, 1.530), Vector2(0.246, FIN_TOP), Vector2(-0.070, FIN_TOP), Vector2(-0.134, 1.530), Vector2(-0.134, DECK)])
	var in_it := PackedVector2Array([Vector2(0.290, DECK + 0.034), Vector2(0.290, 1.525), Vector2(0.234, FIN_TOP - 0.021), Vector2(-0.058, FIN_TOP - 0.021), Vector2(-0.114, 1.525), Vector2(-0.114, DECK + 0.034)])
	var deep := PackedVector2Array([Vector2(0.286, DECK + 0.038), Vector2(0.286, 1.524), Vector2(0.232, FIN_TOP - 0.025), Vector2(-0.056, FIN_TOP - 0.025), Vector2(-0.110, 1.524), Vector2(-0.110, DECK + 0.038)])
	kit.use(Stuff.PAINT, FIN.darkened(kit.rand(0.0, 0.05)), 0.10, 0.50)
	kit.clean(0.35)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var out := Vector3.RIGHT * side
		var at := func(p: Vector2, off: float) -> Vector3: return Vector3(x + side * off, p.y, p.x)
		var panel := PackedVector3Array()
		for k in 6:
			var k2 := (k + 1) % 6
			if k != 2:
				faces.append(PackedVector3Array([at.call(round_it[k], HALF), at.call(round_it[k2], HALF), at.call(in_it[k2], HALF), at.call(in_it[k], HALF)]))
				outs.append(out)
			faces.append(PackedVector3Array([at.call(in_it[k], HALF), at.call(in_it[k2], HALF), at.call(deep[k2], HALF - PRESSED), at.call(deep[k], HALF - PRESSED)]))
			outs.append(out)
			panel.append(at.call(deep[k], HALF - PRESSED))
		faces.append(panel)
		outs.append(out)
	for k in [0, 1, 3, 4]:
		var a := round_it[k]
		var b := round_it[k + 1]
		faces.append(PackedVector3Array([Vector3(x - HALF, a.y, a.x), Vector3(x + HALF, a.y, a.x), Vector3(x + HALF, b.y, b.x), Vector3(x - HALF, b.y, b.x)]))
		outs.append(Vector3(0.0, (a.y + b.y) * 0.5 - 1.52, ((a.x + b.x) * 0.5 - 0.088) * 2.0))
	kit.solid(faces, 0.0035, 0.8, outs)
	# the hot edge: over the top, and fading down both sides
	var steps := 14
	for strip: Array in [[Vector2(-HALF, 0.0), Vector2(HALF, 0.0), Vector3.UP, 1.0, 1.0], [Vector2(HALF, 0.0), Vector2(HALF, -0.021), Vector3.RIGHT, 0.62, 0.05], [Vector2(-HALF, 0.0), Vector2(-HALF, -0.021), Vector3.LEFT, 0.62, 0.05]]:
		var near: Vector2 = strip[0]
		var far: Vector2 = strip[1]
		var out: Vector3 = strip[2]
		kit._new_shift()
		kit._patch()
		var first := kit._body.verts.size()
		for j in steps + 1:
			var t := float(j) / steps
			var hot := smoothstep(0.0, 0.34, t) * smoothstep(1.0, 0.66, t)
			for end in 2:
				var p := near if end == 0 else far
				var low := p.y < -0.001
				var z := lerpf(0.234, -0.058, t) if low else lerpf(0.246, -0.070, t)
				var power := hot * float(strip[3 + end])
				kit._tone = FIN.lerp(FIN_HOT, clampf(power * 2.2, 0.0, 1.0))
				kit.light(power * 0.60, 0.0)
				kit._corner(Vector3(x + p.x, FIN_TOP + p.y, z), out, Vector2(z, p.x + p.y) + kit._shift, Vector2(z, p.x + p.y))
		for j in steps:
			var q := first + j * 2
			kit._quad(q, q + 1, q + 3, q + 2, out)
	kit.soot(Vector3(x, FIN_TOP + 0.01, 0.21), Vector3(x, FIN_TOP + 0.01, -0.03), 0.090, 0.42, 1.0)


static func _fan(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(FAN_BOX.x, 0.0, FAN_BOX.y)))
	kit.use(Stuff.PAINT, DARK.darkened(0.22), 0.25)
	kit.clean(0.5)
	kit.prism(_oct(FAN_HALF, -0.012, 0.040), DECK - 0.002, DECK + 0.010, 1, 0.003)
	kit.prism(_oct(FAN_HALF, 0.0, 0.036), DECK + 0.006, 1.546, 0, 0.007)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.prism(_oct(FAN_HALF, 0.005, 0.034), 1.540, 1.556, 0, 0.002, 0.0)
	kit.use(Stuff.PAINT, DARK.darkened(0.18), 0.28)
	kit.clean(0.5)
	var hole := FAN - FAN_BOX
	kit.holed(_oct(FAN_HALF, -0.002, 0.037), hole, 0.178, 1.551, 1.576, 36, 0.006)
	kit.pop()
	kit.push(Transform3D(Basis.IDENTITY, Vector3(FAN.x, 0.0, FAN.y)))
	kit.use(Stuff.PAINT, DARK.darkened(0.22), 0.35)
	kit.clean(0.5)
	kit.spin(PackedVector2Array([Vector2(0.193, 1.575), Vector2(0.193, 1.583), Vector2(0.188, 1.588), Vector2(0.175, 1.588), Vector2(0.169, 1.581), Vector2(0.169, 1.440)]), 0.003, 0.8, 40)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0)
	kit.spin(PackedVector2Array([Vector2(0.169, 1.440), Vector2(0.0, 1.440)]), 0.003, 0.0, 24)
	# the guard, its arms held under the four corner bolts
	kit.use(Stuff.STEEL, Color("d6d3cc"), 0.35, 0.66)
	kit.guard(Vector3(0.0, 1.592, 0.0), Vector3.UP, 0.180, 8, 0, 0.0021, 0.020)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var foot := Vector3(0.172 * x, 1.580, 0.236 * z + FAN_BOX.y - FAN.y)
			var way := Vector2(foot.x, foot.z).normalized()
			var arm := PackedVector3Array([foot + Vector3(0.0, 0.002, 0.0), Vector3(way.x * 0.215, 1.584, way.y * 0.215)])
			for r: float in [0.180, 0.135, 0.090, 0.045, 0.0]:
				arm.append(Vector3(way.x * r, 1.5895 + 0.020 * (1.0 - pow(r / 0.180, 2.0)), way.y * r))
			kit.small()
			kit.tube(arm, 0.0027, 5, 0.0, 0, false, false)
			kit.end_small()
	kit.use(Stuff.CAST, IRON, 0.4)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var foot := Vector3(0.172 * x, 1.576, 0.236 * z + FAN_BOX.y - FAN.y)
			kit.use(Stuff.RUBBER, Color("4a4846"), 0.1)
			kit.drum(foot, Vector3.UP, 0.0165, 0.005, 0.001, 0.0, 14)
			kit.use(Stuff.CAST, IRON, 0.4)
			kit.screw(foot + Vector3.UP * 0.005, Vector3.UP, 0.0105, 0.0)
	kit.stain_along(Vector3(-0.23, DECK, 0.28), Vector3(0.23, DECK, 0.28), 0.09, 0.5)
	kit.use(Stuff.PAINT, BLACK, 0.35, 0.60)
	kit.rotor("fan", 1.515, 0.050, 0.161, 7, 0.042, FAN_SPEED)
	kit.resume("body")
	kit.pop()


## What only shows where the ground falls away: a frame under the base and four legs with their sleeves.
static func _legs(kit: Kit) -> void:
	kit.body("under")
	kit.detail(0.4)
	kit.use(Stuff.PAINT, DARK, 0.6)
	kit.plane(PackedVector3Array([Vector3(-0.70, 0.004, -0.60), Vector3(0.70, 0.004, -0.60), Vector3(0.70, 0.004, 0.60), Vector3(-0.70, 0.004, 0.60)]), Vector3.DOWN)
	for side: float in [-1.0, 1.0]:
		kit.block(Vector3(0.0, -0.034, 0.52 * side), Vector3(1.34, 0.070, 0.060), 0.006, 1.0, Basis.IDENTITY, [Vector3.UP])
		kit.block(Vector3(0.62 * side, -0.034, 0.0), Vector3(0.060, 0.070, 0.98), 0.006, 1.0, Basis.IDENTITY, [Vector3.UP, Vector3.BACK, Vector3.FORWARD])
		for end: float in [-1.0, 1.0]:
			var at := Vector3(0.62 * side, 0.0, 0.52 * end)
			kit.use(Stuff.PAINT, ORANGE.darkened(0.10), 0.6)
			kit.drum(at + Vector3.UP * -0.150, Vector3.UP, 0.052, 0.150, 0.004, 1.0, 14, 2)
			kit.use(Stuff.STEEL, STEEL, 0.7)
			kit.drum(at + Vector3.UP * DOWN, Vector3.UP, 0.036, -0.140 - DOWN, 0.004, 0.6, 12, 0)
			kit.use(Stuff.CAST, IRON, 0.5)
			kit.bolt(at + Vector3(0.052 * side, -0.085, 0.0), Vector3.RIGHT * side, 0.012, 0.6)
			kit.use(Stuff.PAINT, DARK, 0.6)
	kit.resume("body")
	kit.detail(1.0)
