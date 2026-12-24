extends RefCounted
## The atmosphere processor: an eight-sided cream tower with dark louvres and two yellow belts on an orange plate. Air is drawn in
## through an orange ring on four brackets, where a fan turns, and leaves at the top through a cone, a duct and a cap.
## Measured off the approved picture, which draws the lower tower and the cone turned a little against each other; here both stand
## straight. The two round dials of the picture are left out, as in the design before it.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024

const CREAM := Color("ddd5c4")
const ORANGE := Color("b8510d")
const YELLOW := Color("dc9a00")
const BORDER := Color("7f766a")
const SLAT := Color("3a3937")
const GAP_TONE := Color("141210")
const GREY := Color("7f7f7c")
const FAN := Color("241c18")
const DARK_TONE := Color("1b1a19")

## The plate everything stands on: the height of its top, how thick it is, half its width, its cut corners (at its side and on top)
## and how far down the corners are bevelled. All other heights count from its top.
const TOP := 0.384
const THICK := 0.299
const HALF := 1.300
const CUT := Vector2(0.148, 0.262)
const FACET := 0.064
## The tower's levels: how far its diagonal sides stand from the middle, how far the others, and the height.
const FOOT := Vector3(1.030, 1.100, 0.0)
const SHOULDER := Vector3(0.813, 0.847, 2.290)
const NECK := Vector3(0.663, 0.701, 2.582)
const CONE := Vector3(0.612, 0.576, 3.471)
const CONE_TOP := Vector3(0.412, 0.386, 4.490)
const SKIRT := 0.436
## The louvres: half their width on a diagonal side and on the others, and from where to where they reach up.
const LOUVRE := Vector2(0.153, 0.106)
const LOUVRE_LOW := 0.760
const LOUVRE_HIGH := 1.715
const SLATS := 15
const BELTS: Array[Vector2] = [Vector2(1.155, 1.320), Vector2(1.550, 1.715)]
const SLOT := Vector3(0.044, 3.583, 4.355)
const RING := Vector2(1.215, 0.850)
const RING_LOW := 2.925
const RING_TOP := 3.134
const DUCT := 0.490
const PIPE := 0.232
## The control box in front: from where to where it reaches, its front and its top.
const BOX := Vector2(-0.450, 0.565)
const BOX_FRONT := 1.190
const BOX_TOP := 0.527


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.push(Transform3D(Basis.IDENTITY, Vector3.UP * TOP))
	_plate(kit)
	_tower(kit)
	for k in 8:
		_louvre(kit, k)
	_belts(kit)
	_box(kit)
	_ring(kit)
	_cone(kit)
	_stack(kit)
	_fan(kit)
	kit.pop()
	kit.piles(PackedVector2Array([Vector2(-0.93, 1.16), Vector2(0.93, 1.16), Vector2(0.93, -1.16), Vector2(-0.93, -1.16)]), 0.055, 0.90)


# --- the tower's eight sides ---

# The ground plan of a level (diagonal sides, other sides, height), `more` metres larger all round.
static func _plan(level: Vector3, more := 0.0) -> PackedVector2Array:
	var a := level.y + more
	return Kit.oct(a * 2.0, a * 2.0, a * 2.0 - sqrt(2.0) * (level.x + more))


static func _between(low: Vector3, high: Vector3, y: float) -> Vector3:
	return low.lerp(high, (y - low.z) / (high.z - low.z))


# Half the width of side `k` at a level; side 0 faces +z, 1 the corner between it and +x.
static func _half(level: Vector3, k: int) -> float:
	return sqrt(2.0) * level.x - level.y if k % 2 == 0 else sqrt(2.0) * level.y - level.x


# A place on side `k`: `across` metres from its middle at a level.
static func _on(level: Vector3, k: int, across: float, more := 0.0) -> Vector3:
	var turn := Basis(Vector3.UP, PI * 0.25 * k)
	return turn * Vector3(across, level.z, (level.y if k % 2 == 0 else level.x) + more)


# The space of side `k` between two levels: x across it, y up its slope from the lower level, z out of it.
static func _frame(low: Vector3, high: Vector3, k: int) -> Transform3D:
	var foot := _on(low, k, 0.0)
	var up := (_on(high, k, 0.0) - foot).normalized()
	var across := Basis(Vector3.UP, PI * 0.25 * k) * Vector3.RIGHT
	return Transform3D(Basis(across, up, across.cross(up)), foot)


# Side `k` from level `low` to `high` with an opening `half` metres to each side of its middle between two heights.
static func _pierced(faces: Array[PackedVector3Array], outs: PackedVector3Array, low: Vector3, high: Vector3, k: int, half: float, from: float, to: float) -> void:
	var outer: Array[Vector3] = [_on(low, k, -_half(low, k)), _on(low, k, _half(low, k)), _on(high, k, _half(high, k)), _on(high, k, -_half(high, k))]
	var a := _between(low, high, from)
	var b := _between(low, high, to)
	var hole: Array[Vector3] = [_on(a, k, -half), _on(a, k, half), _on(b, k, half), _on(b, k, -half)]
	for j in 4:
		var j2 := (j + 1) % 4
		faces.append(PackedVector3Array([outer[j], outer[j2], hole[j2], hole[j]]))
		outs.append(_on(low, k, 0.0) * Vector3(1.0, 0.0, 1.0))


# A dark line on side `k` beside its left and its right edge, where two panels meet; from further off a wider, paler one.
static func _joints(kit: Kit, low: Vector3, high: Vector3, k: int, from: float, to: float) -> void:
	kit.fine(0.0055)
	_joint_lines(kit, low, high, k, PackedFloat32Array([from, lerpf(from, to, kit.rand(0.35, 0.65)), to]), 0.0070, Color("3b3229"))
	kit.far_off()
	_joint_lines(kit, low, high, k, PackedFloat32Array([from, to]), 0.0150, CREAM.darkened(0.22))
	kit.end_fine()


static func _joint_lines(kit: Kit, low: Vector3, high: Vector3, k: int, levels: PackedFloat32Array, wide: float, tone: Color) -> void:
	kit.use(Stuff.PAINT, tone, 0.0, 0.3)
	kit.clean(0.4)
	for j in levels.size() - 1:
		var a := _between(low, high, levels[j])
		var b := _between(low, high, levels[j + 1])
		for side: float in [-1.0, 1.0]:
			var p := _half(a, k) - 0.0085
			var q := _half(b, k) - 0.0085
			kit.plane(PackedVector3Array([_on(a, k, p * side, 0.0007), _on(a, k, (p - wide) * side, 0.0007), _on(b, k, (q - wide) * side, 0.0007), _on(b, k, q * side, 0.0007)]), _on(low, k, 0.0) * Vector3(1.0, 0.0, 1.0))


static func _screws(kit: Kit, low: Vector3, high: Vector3, k: int, y: float, inset: float) -> void:
	var level := _between(low, high, y)
	for side: float in [-1.0, 1.0]:
		kit.sunk_screw(_on(level, k, (_half(level, k) - inset) * side), _frame(low, high, k).basis.z, 0.0235, 0.60)


static func _ground(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


# --- the plate ---

static func _plate(kit: Kit) -> void:
	var low := -THICK
	var side := Kit.oct(HALF * 2.0, HALF * 2.0, CUT.x)
	var top := Kit.oct(HALF * 2.0, HALF * 2.0, CUT.y)
	var faces: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var outs := PackedVector3Array([Vector3.UP, Vector3.DOWN])
	for k in 8:
		faces[0].append(_ground(top[k], 0.0))
		faces[1].append(_ground(side[k], low))
		var k2 := (k + 1) % 8
		var out := _ground(side[k] + side[k2], 0.0)
		if absf(side[k].x - side[k2].x) < 0.001 or absf(side[k].y - side[k2].y) < 0.001:
			faces.append(PackedVector3Array([_ground(side[k], low), _ground(side[k2], low), _ground(side[k2], -FACET), _ground(top[k2], 0.0), _ground(top[k], 0.0), _ground(side[k], -FACET)]))
			outs.append(out)
		else:
			faces.append(PackedVector3Array([_ground(side[k], low), _ground(side[k2], low), _ground(side[k2], -FACET), _ground(side[k], -FACET)]))
			outs.append(out)
			faces.append(PackedVector3Array([_ground(side[k], -FACET), _ground(side[k2], -FACET), _ground(top[k2], 0.0), _ground(top[k], 0.0)]))
			outs.append(out)
	kit.use(Stuff.PAINT, ORANGE, 0.62, 0.52)
	kit.solid(faces, 0.010, 0.0, outs)
	for k in 8:
		var k2 := (k + 1) % 8
		var out := _ground(side[k] + side[k2], 0.0).normalized()
		kit.scuff(_ground(top[k], 0.0), _ground(top[k2], 0.0), out * 0.6 + Vector3.UP, 0.80, 0.012)
		kit.scuff(_ground(side[k], low), _ground(side[k2], low), out, 0.62, 0.013)
		kit.scuff(_ground(side[k], low), _ground(side[k], -FACET), _ground(side[k], 0.0), 0.80, 0.012)
		kit.scuff(_ground(side[k], -FACET), _ground(top[k], 0.0), _ground(side[k], 0.0).normalized() + Vector3.UP * 0.5, 0.95, 0.013)
		if (side[k] - side[k2]).length() < 0.5:
			kit.scuff(_ground(side[k], -FACET), _ground(side[k2], -FACET), out + Vector3.UP * 0.5, 0.95, 0.014)
		kit.stain_along(_ground(side[k], low), _ground(side[k2], low), 0.070, 0.60)
	for k in 44:
		var a := kit.rand(0.0, TAU)
		var away := kit.rand(1.12, 1.55)
		kit.stain(Vector3(clampf(sin(a) * away, -1.22, 1.22), 0.0, clampf(cos(a) * away, -1.22, 1.22)), kit.rand(0.10, 0.28), kit.rand(0.35, 0.80))
	kit.use(Stuff.PAINT, Color("555954"), 0.45, 0.42)
	for k in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * k)
		for x: float in [-0.66, 0.66]:
			kit.block(turn * Vector3(x, low - 0.0425, 1.180), Vector3(0.720, 0.090, 0.165), 0.006, 0.8, turn)


# --- the lower tower ---

static func _tower(kit: Kit) -> void:
	var skirt := _between(FOOT, SHOULDER, SKIRT - 0.006)
	var above := _between(FOOT, SHOULDER, SKIRT + 0.006)
	kit.use(Stuff.PAINT, CREAM, 0.12)
	kit.tiers([_plan(FOOT), _plan(skirt)], PackedFloat32Array([-0.004, skirt.z]), 0, 0.006, 0.0)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in 8:
		_pierced(faces, outs, above, SHOULDER, k, LOUVRE.y if k % 2 == 0 else LOUVRE.x, LOUVRE_LOW, LOUVRE_HIGH)
		faces.append(PackedVector3Array([_on(SHOULDER, k, -_half(SHOULDER, k)), _on(SHOULDER, k, _half(SHOULDER, k)), _on(NECK, k, _half(NECK, k)), _on(NECK, k, -_half(NECK, k))]))
		outs.append(_on(SHOULDER, k, 0.0))
	kit.solid(faces, 0.008, 0.0, outs)
	kit.use(Stuff.PAINT, Color("4a3d31"), 0.0, 0.3)
	kit.tiers([_plan(_between(FOOT, SHOULDER, SKIRT - 0.02), -0.007), _plan(_between(FOOT, SHOULDER, SKIRT + 0.02), -0.007)], PackedFloat32Array([SKIRT - 0.02, SKIRT + 0.02]), 0, 0.0, 0.0)
	var foot := _plan(FOOT)
	var neck := _plan(NECK)
	var ends := PackedVector3Array()
	var ways := PackedVector3Array()
	for k in 9:
		ends.append(_ground(foot[k % 8], 0.004))
		ways.append(_ground(foot[k % 8].normalized(), 0.9))
	kit.bead(ends, ways, 0.019, 0.8, true, Color("c98f66"), true)
	for k in 8:
		var a := _ground(foot[k], 0.0)
		var b := _ground(foot[(k + 1) % 8], 0.0)
		kit.stain_along(a, b, 0.130, 0.85)
		kit.stain(a.lerp(b, kit.rand(0.2, 0.8)) + Vector3.UP * 0.05, kit.rand(0.18, 0.32), 0.72)
		kit.stain_along(_ground(neck[k], NECK.z), _ground(neck[(k + 1) % 8], NECK.z), 0.090, 0.95)
		kit.stain(_ground(neck[k].lerp(neck[(k + 1) % 8], kit.rand(0.15, 0.85)), NECK.z - 0.05) * Vector3(1.05, 1.0, 1.05), kit.rand(0.16, 0.30), 0.78)
		_joints(kit, FOOT, SHOULDER, k, SKIRT + 0.012, BELTS[0].x - 0.012)
		_joints(kit, FOOT, SHOULDER, k, BELTS[1].y + 0.012, SHOULDER.z - 0.004)
		for y: float in [0.500, 1.772, 2.215]:
			_screws(kit, FOOT, SHOULDER, k, y, 0.052)
	# what the duct rises from
	kit.use(Stuff.PAINT, Color("7d6250"), 0.30, 0.42)
	kit.prism(_plan(NECK, 0.012), NECK.z - 0.012, NECK.z + 0.034, 3, 0.006)
	kit.use(Stuff.BRUSHED, Color("9a9d9b"), 0.3, 0.42)
	kit.spin(PackedVector2Array([Vector2(DUCT, NECK.z + 0.030), Vector2(DUCT, 2.826), Vector2(DUCT + 0.014, 2.832), Vector2(DUCT + 0.014, 2.860), Vector2(DUCT - 0.010, 2.864), Vector2(DUCT - 0.012, 2.700)]), 0.003, 0.6, 32)
	kit.use(Stuff.PAINT, GAP_TONE, 0.0, 0.3)
	kit.spin(PackedVector2Array([Vector2(DUCT, 2.704), Vector2(0.0, 2.704)]), 0.0, 0.0, 24)


# The slats in side `k` of the tower, with the dark behind them.
static func _louvre(kit: Kit, k: int) -> void:
	kit.push(_frame(FOOT, SHOULDER, k))
	var steep := (_on(SHOULDER, k, 0.0) - _on(FOOT, k, 0.0)).length() / SHOULDER.z
	var half := LOUVRE.y if k % 2 == 0 else LOUVRE.x
	var y0 := LOUVRE_LOW * steep
	var y1 := LOUVRE_HIGH * steep
	const DEEP := -0.075
	kit.use(Stuff.PAINT, Color("6e6458"), 0.0, 0.4)
	kit.small()
	for x: float in [-half, half]:
		kit.plane(PackedVector3Array([Vector3(x, y0, DEEP), Vector3(x, y1, DEEP), Vector3(x, y1, -0.002), Vector3(x, y0, -0.002)]), Vector3(-signf(x), 0.0, 0.0))
	for y: float in [y0, y1]:
		kit.plane(PackedVector3Array([Vector3(-half, y, DEEP), Vector3(half, y, DEEP), Vector3(half, y, -0.002), Vector3(-half, y, -0.002)]), Vector3(0.0, signf(y0 + y1 - 2.0 * y), 0.0))
	kit.end_small()
	kit.use(Stuff.PAINT, GAP_TONE, 0.0, 0.3)
	kit.clean(0.3)
	kit.plane(PackedVector3Array([Vector3(-half, y0, DEEP), Vector3(half, y0, DEEP), Vector3(half, y1, DEEP), Vector3(-half, y1, DEEP)]), Vector3.BACK)
	var pitch := (y1 - y0) / SLATS
	kit.fine(0.018)
	kit.use(Stuff.PAINT, SLAT, 0.10, 0.62)
	kit.clean(0.35)
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO))
	for j in SLATS:
		var y := y0 + pitch * (j + 0.12)
		kit.prism(PackedVector2Array([Vector2(-0.010, y), Vector2(-0.003, y + 0.010), Vector2(-0.004, y + 0.026), Vector2(-0.014, y + 0.036), Vector2(-0.058, y + 0.050), Vector2(-0.058, y + 0.024)]), -half + 0.001, half - 0.001, 0, 0.003, 0.7)
	kit.pop()
	kit.far_off()
	kit.slats(PackedVector3Array([Vector3(-half, y0, -0.012), Vector3(half, y0, -0.012), Vector3(half, y1, -0.012), Vector3(-half, y1, -0.012)]), Vector3.BACK, Vector3.UP, pitch, 0.60, y0 + pitch * 0.12, SLAT)
	kit.end_fine()
	kit.stain_along(Vector3(-half, y0, 0.0), Vector3(half, y0, 0.0), 0.040, 0.60)
	for x: float in [-half, half]:
		kit.stain_along(Vector3(x, y0, 0.0), Vector3(x, y1, 0.0), 0.022, 0.42)
	kit.stain(Vector3(kit.rand(-0.1, 0.1), y0 - 0.05, 0.0), 0.12, 0.40)
	kit.pop()


# The two yellow belts from louvre to louvre round every corner, each between two thin grey lines.
static func _belts(kit: Kit) -> void:
	for belt in BELTS:
		for strip: Vector3 in [Vector3(belt.x - 0.011, belt.x, 0.0007), Vector3(belt.x, belt.y, 0.0014), Vector3(belt.y, belt.y + 0.011, 0.0007)]:
			var painted := strip.y - strip.x > 0.02
			var faces: Array[PackedVector3Array] = []
			var outs := PackedVector3Array()
			var a := _between(FOOT, SHOULDER, strip.x) + Vector3(strip.z, strip.z, 0.0)
			var b := _between(FOOT, SHOULDER, strip.y) + Vector3(strip.z, strip.z, 0.0)
			for k in 8:
				var edge := LOUVRE.y if k % 2 == 0 else LOUVRE.x
				if strip.x > LOUVRE_HIGH - 0.005:
					edge = 0.0
				for side: float in [-1.0, 1.0]:
					faces.append(PackedVector3Array([_on(a, k, edge * side), _on(a, k, _half(a, k) * side), _on(b, k, _half(b, k) * side), _on(b, k, edge * side)]))
					outs.append(_on(a, k, 0.0) * Vector3(1.0, 0.0, 1.0))
			if painted:
				kit.use(Stuff.PAINT, YELLOW, 0.46, 0.55)
				kit.clean(0.15)
			else:
				kit.use(Stuff.PAINT, BORDER, 0.10, 0.40)
			kit.solid(faces, 0.008 if painted else 0.0, 0.0, outs)
			if painted:
				for face in faces:
					var out := (face[0] + face[1]) * Vector3(0.5, 0.0, 0.5)
					kit.scuff(face[0], face[1], out, 1.20, 0.042)
					kit.scuff(face[3], face[2], out, 1.05, 0.032)
					kit.scuff(face[0], face[3], out, 1.05, 0.026)


# --- the control box ---

static func _box(kit: Kit) -> void:
	var plan := PackedVector2Array([Vector2(BOX.x, BOX_FRONT), Vector2(BOX.y, BOX_FRONT), Vector2(BOX.y + 0.032, 0.780), Vector2(BOX.x, 0.780)])
	kit.use(Stuff.PAINT, ORANGE, 0.55, 0.52)
	kit.prism(plan, -0.003, BOX_TOP, 1, 0.012, 0.0)
	for k in 3:
		var a := _ground(plan[(k + 3) % 4], BOX_TOP)
		var b := _ground(plan[k], BOX_TOP)
		var out := Vector3((a.x + b.x) * 0.3, 0.6, 0.5)
		kit.scuff(a, b, out, 0.75, 0.012)
		kit.stain_along(a, b, 0.034, 0.85)
		kit.stain_along(a * Vector3(1.0, 0.0, 1.0), b * Vector3(1.0, 0.0, 1.0), 0.110, 0.85)
	for k in 2:
		var foot := _ground(plan[k], 0.0)
		kit.scuff(foot, foot + Vector3.UP * BOX_TOP, foot, 0.75, 0.012)
		kit.stain_along(foot, foot + Vector3.UP * BOX_TOP, 0.034, 0.85)
	kit.stain_along(Vector3(BOX.x, BOX_TOP, 1.045), Vector3(0.45, BOX_TOP, 1.045), 0.080, 0.95)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, BOX_FRONT)))
	_vent(kit, Vector3(-0.3435, 0.3755, 0.0), Vector2(0.150, 0.208))
	_meter(kit, Vector3(-0.192, 0.149, 0.0))
	_meter(kit, Vector3(0.043, 0.146, 0.0))
	_switches(kit, Vector3(0.413, 0.232, 0.0))
	kit.pop()
	var side := (plan[2] - plan[1]).normalized()
	kit.push(Transform3D(Basis(Vector3(side.x, 0.0, side.y), Vector3.UP, Vector3(-side.y, 0.0, side.x)), Vector3(plan[1].x, 0.0, plan[1].y)))
	_vent(kit, Vector3(0.130, 0.223, 0.0), Vector2(0.166, 0.290))
	kit.pop()


# A small grille in a thin frame on what faces +z.
static func _vent(kit: Kit, at: Vector3, size: Vector2) -> void:
	kit.push(Transform3D(Basis.IDENTITY, at))
	var h := size * 0.5
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.use(Stuff.BRUSHED, Color("a3a09a"), 0.2, 0.42)
	kit.clean(0.5)
	kit.frame(Kit.rect(size.x, size.y), Kit.rect(size.x - 0.020, size.y - 0.020), 0.0, 0.007, 1, 0.002, 0.5)
	kit.pop()
	kit.slats(PackedVector3Array([Vector3(-h.x + 0.009, -h.y + 0.009, 0.0035), Vector3(h.x - 0.009, -h.y + 0.009, 0.0035), Vector3(h.x - 0.009, h.y - 0.009, 0.0035), Vector3(-h.x + 0.009, h.y - 0.009, 0.0035)]), Vector3.BACK, Vector3.UP, 0.0165, 0.72, -h.y + 0.010, Color("85847f"), 0.45)
	kit.stain_along(Vector3(-h.x, -h.y, 0.0), Vector3(h.x, -h.y, 0.0), 0.030, 0.55)
	kit.pop()


# A meter in a dark case on what faces +z: a pale scale over a grey foot, a knob at its right and a stub on top.
static func _meter(kit: Kit, at: Vector3) -> void:
	kit.push(Transform3D(Basis.IDENTITY, at))
	kit.use(Stuff.PAINT, Color("3f4143"), 0.42, 0.50)
	kit.clean(0.5)
	kit.block(Vector3(0.0, 0.0, 0.029), Vector3(0.148, 0.158, 0.062), 0.006, 0.7)
	kit.use(Stuff.PAINT, Color("c3c2bc"), 0.0, 0.62)
	kit.clean(0.6)
	kit.block(Vector3(0.0, 0.022, 0.0605), Vector3(0.104, 0.074, 0.003), 0.001, 0.0)
	kit.use(Stuff.PAINT, Color("76756f"), 0.0, 0.50)
	kit.clean(0.6)
	kit.block(Vector3(0.0, -0.036, 0.0605), Vector3(0.104, 0.038, 0.003), 0.001, 0.0)
	kit.use(Stuff.PAINT, DARK_TONE, 0.0, 0.5)
	kit.block(Vector3(0.008, 0.020, 0.0625), Vector3(0.0028, 0.056, 0.001), 0.0, 0.0, Basis(Vector3.BACK, -0.55))
	kit.use(Stuff.PAINT, Color("3a3b3c"), 0.30, 0.52)
	kit.clean(0.5)
	kit.drum(Vector3(0.072, -0.018, 0.030), Vector3.RIGHT, 0.0250, 0.020, 0.003, 0.7, 14)
	kit.drum(Vector3(0.090, -0.018, 0.030), Vector3.RIGHT, 0.0155, 0.014, 0.003, 0.7, 12)
	kit.drum(Vector3(0.0, 0.077, 0.030), Vector3.UP, 0.0170, 0.018, 0.003, 0.7, 12)
	kit.stain_along(Vector3(-0.07, -0.079, 0.0), Vector3(0.07, -0.079, 0.0), 0.040, 0.60)
	kit.pop()


# Four switches on a dark plate on what faces +z.
static func _switches(kit: Kit, at: Vector3) -> void:
	kit.push(Transform3D(Basis.IDENTITY, at))
	kit.use(Stuff.PAINT, Color("26282a"), 0.30, 0.45)
	kit.clean(0.5)
	kit.block(Vector3(0.0, 0.0, 0.003), Vector3(0.220, 0.306, 0.008), 0.002, 0.7)
	kit.use(Stuff.BRUSHED, Color("d9d8d2"), 0.1, 0.55)
	kit.clean(0.3)
	for x: float in [-0.094, 0.094]:
		for y: float in [-0.137, 0.137]:
			kit.rivet(Vector3(x, y, 0.007), Vector3.BACK, 0.0085)
	for lever: Vector2 in [Vector2(0.111, -1.0), Vector2(0.039, 0.0), Vector2(-0.041, -1.0), Vector2(-0.115, -1.0)]:
		var root := Vector3(0.018, lever.x, 0.007)
		kit.use(Stuff.BRUSHED, Color("8b8a86"), 0.1, 0.50)
		kit.clean(0.3)
		kit.nut(root, Vector3.BACK, 0.0135, 0.008)
		kit.use(Stuff.BRUSHED, Color("e6e5df"), 0.0, 0.62)
		kit.clean(0.3)
		var tip := root + Vector3(0.028 * lever.y, 0.012 * lever.y, 0.046)
		kit.tube(PackedVector3Array([root, tip]), 0.0058, 8, 0.0, 0, false, true)
	kit.pop()


# --- the ring and what holds it ---

static func _ring(kit: Kit) -> void:
	const SIDES := 16
	var angles := PackedFloat32Array()
	for k in SIDES + 1:
		angles.append(TAU * (k + 0.5) / SIDES)
	kit.use(Stuff.PAINT, ORANGE, 0.60, 0.52)
	kit.hoop(PackedVector2Array([Vector2(RING.x, RING_LOW), Vector2(RING.x, 3.054), Vector2(RING.x - 0.070, RING_TOP), Vector2(RING.y, RING_TOP), Vector2(RING.y, RING_LOW + 0.048), Vector2(RING.y + 0.040, RING_LOW)]), SIDES, angles, 0.010, 0.0)
	for k in SIDES:
		var a := angles[k]
		var b := angles[k + 1]
		var out := Vector3(sin((a + b) * 0.5), 0.0, cos((a + b) * 0.5))
		for rim: Vector4 in [Vector4(RING.x, 3.054, 0.85, 0.4), Vector4(RING.x, RING_LOW, 0.60, 0.0), Vector4(RING.x - 0.070, RING_TOP, 0.62, 1.4), Vector4(RING.y, RING_TOP, 0.45, 1.6)]:
			kit.scuff(Kit.on_drum(rim.x, rim.y, a, SIDES), Kit.on_drum(rim.x, rim.y, b, SIDES), out * (0.6 if rim.x > 0.9 else -0.4) + Vector3.UP * rim.w, rim.z, 0.012)
		for j in 3:
			var turn := lerpf(a, b, kit.rand(0.0, 1.0))
			var away := kit.rand(0.88, 1.10)
			kit.stain(Vector3(sin(turn) * away, RING_TOP, cos(turn) * away), kit.rand(0.09, 0.22), kit.rand(0.35, 0.80))
	for k in 4:
		kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO))
		_bracket(kit)
		kit.pop()


static func _bracket(kit: Kit) -> void:
	kit.use(Stuff.PAINT, GREY, 0.42, 0.52)
	kit.clean(0.7)
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO))
	kit.carve(PackedVector2Array([Vector2(0.800, 2.350), Vector2(0.846, 2.352), Vector2(0.876, 2.505), Vector2(1.205, 2.880), Vector2(1.205, 2.930), Vector2(1.140, 2.930), Vector2(0.735, 2.500)]), -0.105, 0.105, 3, 0.007, 0.8)
	kit.pop()
	kit.use(Stuff.PAINT, Color("4c4d4e"), 0.45, 0.50)
	kit.clean(0.5)
	for x: float in [-0.052, 0.052]:
		kit.bolt(Vector3(x, 2.425, 0.8600), Vector3(0.0, -0.18, 1.0).normalized(), 0.0215, 0.6)
	kit.stain_along(Vector3(-0.105, 2.345, 0.830), Vector3(0.105, 2.345, 0.830), 0.040, 0.70)
	for x: float in [-0.105, 0.105]:
		kit.stain_along(Vector3(x, 2.35, 0.828), Vector3(x, 2.51, 0.742), 0.034, 0.62)


# --- the fan ---

static func _fan(kit: Kit) -> void:
	kit.use(Stuff.BRUSHED, FAN.lightened(0.10), 0.20, 0.52)
	kit.clean(0.4)
	kit.drum(Vector3(0.0, 2.700, 0.0), Vector3.UP, 0.066, 0.800, 0.002, 0.3, 20, 0)
	kit.use(Stuff.PAINT, FAN, 0.20, 0.62)
	kit.clean(0.4)
	kit.spin(PackedVector2Array([Vector2(0.131, 3.018), Vector2(0.131, 3.046), Vector2(0.124, 3.050), Vector2(0.124, 3.058), Vector2(0.131, 3.062), Vector2(0.131, 3.094), Vector2(0.124, 3.103), Vector2(0.100, 3.104), Vector2(0.096, 3.090), Vector2(0.064, 3.088)]), 0.002, 0.8, 28)
	kit.use(Stuff.PAINT, FAN.lightened(0.03), 0.16, 0.50)
	kit.clean(0.45)
	kit.paddles("fan", 2.958, Vector3(0.171, 2.896, 3.022), RING.y - 0.040, 5, Vector2(0.170, -0.085), Vector2(0.270, -0.105), 0.010, 0.5)
	kit.resume("body")


# --- the cone, the duct and the cap ---

static func _cone(kit: Kit) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in 8:
		if k % 2 == 0:
			_pierced(faces, outs, CONE, CONE_TOP, k, SLOT.x, SLOT.y, SLOT.z)
		else:
			faces.append(PackedVector3Array([_on(CONE, k, -_half(CONE, k)), _on(CONE, k, _half(CONE, k)), _on(CONE_TOP, k, _half(CONE_TOP, k)), _on(CONE_TOP, k, -_half(CONE_TOP, k))]))
			outs.append(_on(CONE, k, 0.0) * Vector3(1.0, 0.0, 1.0))
		var inner := CONE - Vector3(0.022, 0.022, 0.0)
		faces.append(PackedVector3Array([_on(CONE, k, -_half(CONE, k)), _on(CONE, k, _half(CONE, k)), _on(inner, k, _half(inner, k)), _on(inner, k, -_half(inner, k))]))
		outs.append(Vector3.DOWN)
	kit.use(Stuff.PAINT, CREAM, 0.12)
	kit.solid(faces, 0.008, 0.0, outs)
	var top := _plan(CONE_TOP)
	for k in 8:
		if k % 2 == 1:
			_joints(kit, CONE, CONE_TOP, k, CONE.z + 0.006, CONE_TOP.z)
		_screws(kit, CONE, CONE_TOP, k, 3.517, 0.064)
		kit.stain_along(_ground(top[k], CONE_TOP.z - 0.02), _ground(top[(k + 1) % 8], CONE_TOP.z - 0.02), 0.090, 0.50)
		kit.stain(_ground(top[k].lerp(top[(k + 1) % 8], kit.rand(0.1, 0.9)), CONE_TOP.z - 0.10) * Vector3(1.06, 1.0, 1.06), kit.rand(0.10, 0.22), 0.45)
		if k % 2 == 0:
			kit.push(_frame(CONE, CONE_TOP, k))
			var steep := (_on(CONE_TOP, k, 0.0) - _on(CONE, k, 0.0)).length() / (CONE_TOP.z - CONE.z)
			var y0 := (SLOT.y - CONE.z) * steep
			var y1 := (SLOT.z - CONE.z) * steep
			kit.small()
			kit.use(Stuff.PAINT, Color("4b443b"), 0.0, 0.4)
			for x: float in [-SLOT.x, SLOT.x]:
				kit.plane(PackedVector3Array([Vector3(x, y0, -0.050), Vector3(x, y1, -0.050), Vector3(x, y1, -0.002), Vector3(x, y0, -0.002)]), Vector3(-signf(x), 0.0, 0.0))
			for y: float in [y0, y1]:
				kit.plane(PackedVector3Array([Vector3(-SLOT.x, y, -0.050), Vector3(SLOT.x, y, -0.050), Vector3(SLOT.x, y, -0.002), Vector3(-SLOT.x, y, -0.002)]), Vector3(0.0, signf(y0 + y1 - 2.0 * y), 0.0))
			kit.use(Stuff.PAINT, Color("1d1b19"), 0.0, 0.35)
			kit.clean(0.3)
			kit.plane(PackedVector3Array([Vector3(-SLOT.x, y0, -0.050), Vector3(SLOT.x, y0, -0.050), Vector3(SLOT.x, y1, -0.050), Vector3(-SLOT.x, y1, -0.050)]), Vector3.BACK)
			kit.end_small()
			kit.stain_along(Vector3(0.0, y0, 0.0), Vector3(0.0, y0 - 0.05, 0.0), 0.060, 0.45)
			kit.pop()
	# its floor, seen from below
	kit.use(Stuff.PAINT, Color("4a4a48"), 0.2, 0.4)
	var under := PackedVector3Array()
	for p in _plan(CONE, -0.021):
		under.append(_ground(p, CONE.z + 0.012))
	kit.plane(under, Vector3.DOWN)
	kit.use(Stuff.PAINT, FAN, 0.2, 0.5)
	kit.drum(Vector3(0.0, CONE.z - 0.018, 0.0), Vector3.UP, 0.118, 0.040, 0.005, 0.7, 20, 2)


static func _stack(kit: Kit) -> void:
	var collar := Vector3(0.436, 0.412, 0.0)
	kit.use(Stuff.PAINT, GREY.lightened(0.04), 0.24, 0.44)
	kit.clean(0.8)
	kit.tiers([_plan(collar, -0.008), _plan(collar), _plan(collar), _plan(collar, -0.010)], PackedFloat32Array([4.470, 4.480, 4.668, 4.680]), 3, 0.004, 0.8)
	for p in _plan(collar):
		var out := Vector3(p.x, 0.0, p.y).normalized()
		kit.block(out * 0.447 + Vector3.UP * 4.577, Vector3(0.084, 0.200, 0.052), 0.006, 0.9, Basis(Vector3.UP.cross(out), Vector3.UP, out))
		for side: float in [-1.0, 1.0]:
			var aside := Vector3.UP.cross(out) * 0.046 * side
			kit.stain_along(out * 0.452 + aside + Vector3.UP * 4.49, out * 0.452 + aside + Vector3.UP * 4.67, 0.020, 0.60)
	kit.use(Stuff.BRUSHED, Color("b9bcb8"), 0.24, 0.36)
	kit.clean(0.6)
	kit.turned = true
	kit.drum(Vector3(0.0, 4.660, 0.0), Vector3.UP, PIPE, 0.610, 0.002, 0.3, 36, 0)
	kit.turned = false
	for k in 12:
		var a := Vector3(sin(TAU * k / 12.0), 0.0, cos(TAU * k / 12.0)) * PIPE
		var b := Vector3(sin(TAU * (k + 1) / 12.0), 0.0, cos(TAU * (k + 1) / 12.0)) * PIPE
		kit.stain_along(a + Vector3.UP * 4.681, b + Vector3.UP * 4.681, 0.032, 0.60)
	kit.push(Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.025))
	# the cap: a hat on six ribs over a ring
	kit.use(Stuff.PAINT, GAP_TONE, 0.0, 0.3)
	kit.spin(PackedVector2Array([Vector2(0.206, 5.262), Vector2(0.290, 5.392)]), 0.0, 0.0, 24)
	kit.use(Stuff.PAINT, ORANGE, 0.50, 0.54)
	kit.spin(PackedVector2Array([Vector2(0.226, 5.246), Vector2(0.238, 5.248), Vector2(0.250, 5.280), Vector2(0.232, 5.284), Vector2(0.206, 5.262)]), 0.003, 0.9, 36)
	for k in 6:
		var a := PI * 0.25 + TAU * (k + 0.5) / 6.0
		kit.hoop(PackedVector2Array([Vector2(0.246, 5.274), Vector2(0.330, 5.388), Vector2(0.296, 5.388), Vector2(0.212, 5.274)]), 36, PackedFloat32Array([a - 0.075, a + 0.075]), 0.003, 0.9)
	kit.spin(PackedVector2Array([Vector2(0.285, 5.392), Vector2(0.330, 5.380), Vector2(0.366, 5.412), Vector2(0.379, 5.436), Vector2(0.379, 5.450), Vector2(0.368, 5.468), Vector2(0.236, 5.610), Vector2(0.222, 5.618), Vector2(0.0, 5.622)]), 0.005, 0.8, 36)
	for k in 10:
		var turn := kit.rand(0.0, TAU)
		var away := kit.rand(0.05, 0.36)
		kit.stain(Vector3(sin(turn) * away, 5.60 if away < 0.24 else 5.50, cos(turn) * away), kit.rand(0.05, 0.12), 0.35)
	kit.pop()
