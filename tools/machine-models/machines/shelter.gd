extends RefCounted
## The outpost shelter: a canvas dome sewn from triangles over a sixteen-sided frame and held by three painted hoops, on a
## fourteen-sided steel deck with chequer-plate treads. A riveted airlock opens on +z; a gas tank, a solar panel on its mast
## and an equipment case stand on the deck, and there is a bunk, a desk and a store inside. Its sizes were read off the
## approved picture; its wall and doorway are where the player's walking expects them (`MachineModels.SHELTER_*`).

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024

const ORANGE := Color("c2601d")
const CANVAS := Color("ecd9bf")
const LINING := Color("d8d2c6")
const WHITE := Color("ded8cb")
const STEEL := Color("e6e3dc")
const SHEET := Color("f2efe9")
const IRON := Color("e8e4de")
const DARK := Color("6f6c68")
const FRAME := Color("cfc4b0")
const BEZEL := Color("8b8172")
const PLASTIC := Color("b0a090")
const TREAD := Color("c2c2c4")
const OLIVE := Color("77735f")
const BLACK := Color("2b2927")
const RED := Color("a32a1a")
const WARM := Color("ffc55a")

const SIDES := 16
const EACH := TAU / SIDES
const DECK_SIDES := 14
const DECK_EACH := TAU / DECK_SIDES
## The deck's reach to the middle of a side, how high it stands and how far it goes down into uneven ground.
const DECK := 4.28
const TOP := 0.14
const RIM := -0.105
## On sloping ground the deck stands on the highest of it; legs, a skirt and steps reach this far down to the rest.
const DOWN := -1.30
const STEP := Vector2(0.235, 0.30)
const WALL := 3.00
# The canvas from hoop to hoop (radius to a corner, height). The lower hoop has a side facing the door, the middle one a
# corner, so the band between them is a ring of triangles.
const BAND_LOW := Vector2(3.040, 1.28)
const BAND_HIGH := Vector2(2.545, 2.52)
const DOME_LOW := Vector2(2.520, 2.63)
const KNOTS := Vector2(1.91, 3.44)
const CROWN := Vector2(0.82, 3.945)
# The airlock: half its width, its height, how its shoulders are cut off, and how far out and in it reaches.
const LOCK := 0.94
const LOCK_TOP := 2.32
const LOCK_CUT := Vector2(0.21, 0.23)
const LOCK_FRONT := 3.50
const LOCK_BACK := 2.36
const PASSAGE := 0.85
const PASSAGE_TOP := 2.16
# Bays that carry a window, counted round from the door.
const WINDOWS: Array[int] = [-2, 4, 8, -5]
# The tank's place, radius and heights over the deck: where its walls start and end, and its top.
const TANK_AT := Vector2(3.117, 2.10)
const TANK := 0.58
const TANK_WALLS := Vector2(0.42, 1.58)
const TANK_TOP := 1.90

# The canvas faces, kept to find where the airlock comes out of them.
static var _outer: Array[PackedVector3Array] = []


static func build(kit: Kit) -> void:
	_outer.clear()
	_deck(kit)
	_wall(kit)
	_dome(kit)
	_hoops(kit)
	for bay in WINDOWS:
		_window(kit, bay * EACH)
	_mast(kit)
	_airlock(kit)
	_door_frame(kit)
	_passage(kit)
	_tank(kit)
	_solar(kit)
	_case(kit)
	kit.indoors = true
	kit.detail(0.42)
	_lining(kit)
	kit.detail(0.8)
	_bunk(kit)
	_desk(kit)
	_store(kit)
	kit.indoors = false
	kit.detail()


static func _out(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, cos(angle))


static func _along(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, -sin(angle))


static func _round(r: float, y: float, angle: float) -> Vector3:
	return Kit.on_drum(r, y, angle, SIDES)


# Every corner of the sixteen sides, leaving out the doorway `half` metres to each side at radius `r`.
static func _angles(r: float, half: float) -> PackedFloat32Array:
	var gap := asin(half / r)
	var out := PackedFloat32Array([gap])
	for k in range(1, SIDES + 1):
		var a := (k + 0.5) * EACH
		if a > gap + 0.02 and a < TAU - gap - 0.02:
			out.append(a)
	out.append(TAU - gap)
	return out


static func _all_round() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in SIDES + 1:
		out.append((k + 0.5) * EACH)
	return out


# The outline of the airlock seen from the front: left foot, up, over its cut-off shoulders and down.
static func _arch(half: float, top: float, cut: Vector2, y0: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-half, y0), Vector2(-half, top - cut.y), Vector2(-half + cut.x, top), Vector2(half - cut.x, top), Vector2(half, top - cut.y), Vector2(half, y0)])


# The room the airlock takes out of the dome's skin, `slack` metres inside its outer faces.
static func _doorway(slack: float) -> Array[Plane]:
	var shoulder := Vector2(LOCK_CUT.y, LOCK_CUT.x).normalized()
	var reach := shoulder.dot(Vector2(LOCK - LOCK_CUT.x, LOCK_TOP)) - slack
	return [Plane(Vector3.RIGHT, LOCK - slack), Plane(Vector3.LEFT, LOCK - slack), Plane(Vector3.UP, LOCK_TOP - slack),
		Plane(Vector3(shoulder.x, shoulder.y, 0.0), reach), Plane(Vector3(-shoulder.x, shoulder.y, 0.0), reach), Plane(Vector3.FORWARD, 0.0)]


# One face of the dome's skin, with the airlock's doorway cut out of it.
static func _skin(kit: Kit, face: PackedVector3Array, out: Vector3, slack := 0.012) -> void:
	var front := false
	for p in face:
		front = front or (p.z > 1.5 and absf(p.x) < 1.8 and p.y < LOCK_TOP)
	if not front:
		kit.plane(face, out)
		return
	for piece in Kit.cut(face, _doorway(slack)):
		kit.plane(piece, out)


static func _deck(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.15)
	var corner := 1.0 / cos(DECK_EACH * 0.5)
	kit.detail(0.4)
	var rim := Kit.ngon(DECK_SIDES, DECK * corner, PI * 0.5 + DECK_EACH * 0.5)
	kit.loft(rim, RIM, rim, TOP - 0.020, 0, 0.012)
	_underneath(kit)
	for k in range(-6, 8):
		var mid := k * DECK_EACH
		var out := _out(mid)
		var along := _along(mid)
		var a0 := mid - DECK_EACH * 0.5
		var a1 := mid + DECK_EACH * 0.5
		var at := func(r: float, y: float, a: float) -> Vector3: return Kit.on_drum(r, y, a, DECK_SIDES)
		var top: PackedVector3Array = [at.call(DECK - 0.020, TOP, a0), at.call(DECK - 0.020, TOP, a1), at.call(2.94, TOP, a1), at.call(2.94, TOP, a0)]
		kit.detail(0.8)
		kit.use(Stuff.PAINT, ORANGE.darkened(kit.rand(0.0, 0.05)), 0.15)
		kit.solid([PackedVector3Array([at.call(DECK, TOP - 0.020, a0), at.call(DECK, TOP - 0.020, a1), top[1], top[0]]), top] as Array[PackedVector3Array], 0.012, 1.0,
			PackedVector3Array([out + Vector3.UP, Vector3.UP]))
		var wide := tan(DECK_EACH * 0.5)
		if k in [-1, 1, -4, 7]:
			kit.use(Stuff.CAST, IRON, 0.5)
			for s: float in [-0.80, 0.0, 0.80]:
				kit.bolt(out * (DECK - 0.11) + along * s + Vector3.UP * TOP, Vector3.UP, 0.019, 0.7)
			for s: float in [-0.52, 0.52]:
				kit.bolt(out * 3.36 + along * s + Vector3.UP * TOP, Vector3.UP, 0.019, 0.7)
			continue
		if k == 0:
			continue
		# a tread of chequer plate, screwed down at its corners
		kit.use(Stuff.CHEQUER, TREAD.darkened(kit.rand(0.0, 0.08)), 0.30)
		kit.clean(0.75)
		kit.push(Transform3D(Basis(Vector3.UP, mid), Vector3.ZERO))
		var far := 4.10 * wide - 0.006
		var near := 3.06 * wide - 0.006
		kit.prism(PackedVector2Array([Vector2(-far, 4.10), Vector2(far, 4.10), Vector2(near, 3.06), Vector2(-near, 3.06)]), TOP, TOP + 0.010, 1, 0.003)
		kit.pop()
		kit.use(Stuff.CAST, IRON, 0.4)
		for s: float in [-1.0, 1.0]:
			kit.bolt(out * 4.02 + along * s * (4.02 * wide - 0.09) + Vector3.UP * (TOP + 0.010), Vector3.UP, 0.0155, 0.5)
			kit.bolt(out * 3.34 + along * s * (3.34 * wide - 0.07) + Vector3.UP * (TOP + 0.010), Vector3.UP, 0.0155, 0.5)
	# the tread before the airlock runs in under it
	kit.use(Stuff.CHEQUER, TREAD, 0.30)
	kit.clean(0.75)
	var slope := tan(DECK_EACH)
	kit.prism(PackedVector2Array([Vector2(-0.93, 4.10), Vector2(0.93, 4.10), Vector2(1.40, 4.10 - 0.47 * slope), Vector2(1.28, 2.90), Vector2(-1.28, 2.90), Vector2(-1.40, 4.10 - 0.47 * slope)]),
		TOP, TOP + 0.010, 1, 0.003)
	kit.use(Stuff.CAST, IRON, 0.4)
	for side: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(0.86, 4.02), Vector2(1.30, 3.82), Vector2(1.23, 3.22)]:
			kit.bolt(Vector3(q.x * side, TOP + 0.010, q.y), Vector3.UP, 0.0155, 0.5)
	for q: Array in [[-0.9, 3.62, 0.30], [0.95, 3.66, 0.34], [-1.02, 3.2, 0.26], [1.05, 3.15, 0.30], [0.2, 3.8, 0.22], [3.0, 1.55, 0.34], [3.45, 2.65, 0.28]]:
		kit.stain(Vector3(q[0], TOP, q[1]), q[2], 0.42)


# What only shows where the ground falls away: the deck's underside, a skirt of sheet, jack legs, and steps at the door.
static func _underneath(kit: Kit) -> void:
	kit.body("under")
	kit.detail(0.3)
	kit.use(Stuff.PAINT, Color("5c5a57"), 0.5, 0.42)
	kit.hoop(PackedVector2Array([Vector2(DECK - 0.30, DOWN), Vector2(DECK - 0.24, DOWN), Vector2(DECK - 0.24, RIM + 0.02), Vector2(DECK - 0.30, RIM + 0.02)]), DECK_SIDES, _deck_round(), 0.0)
	kit.use(Stuff.PAINT, ORANGE.darkened(0.25), 0.3)
	kit.hoop(PackedVector2Array([Vector2(DECK - 0.26, RIM), Vector2(DECK - 0.002, RIM), Vector2(DECK - 0.002, RIM + 0.03), Vector2(DECK - 0.26, RIM + 0.03)]), DECK_SIDES, _deck_round(), 0.0)
	for k in DECK_SIDES:
		var a := (k + 0.5) * DECK_EACH
		var at := _out(a) * (DECK - 0.10)
		kit.use(Stuff.STEEL, STEEL, 0.6)
		kit.drum(at + Vector3.UP * DOWN, Vector3.UP, 0.044, -0.36 - DOWN, 0.004, 0.6, 12)
		kit.use(Stuff.CAST, IRON, 0.6)
		kit.drum(at + Vector3.UP * -0.40, Vector3.UP, 0.062, 0.40 + RIM, 0.005, 1.0, 12)
		kit.use(Stuff.PAINT, Color("6d6a66"), 0.5)
		kit.block(_out(k * DECK_EACH) * (DECK - 0.225) + Vector3.UP * (DOWN + RIM) * 0.5, Vector3(0.09, RIM - DOWN - 0.01, 0.05), 0.006, 1.0, Basis(Vector3.UP, k * DECK_EACH), [Vector3.FORWARD, Vector3.UP, Vector3.DOWN])
	for k in 5:
		kit.use(Stuff.CHEQUER, TREAD, 0.35)
		kit.block(Vector3(0.0, TOP - STEP.x * (k + 1) - 0.018, DECK + STEP.y * (k + 0.5)), Vector3(1.50, 0.036, STEP.y + 0.02), 0.005)
	for side: float in [-1.0, 1.0]:
		kit.use(Stuff.PAINT, ORANGE.darkened(0.06), 0.35)
		var a := Vector3(0.775 * side, TOP - STEP.x - 0.10, DECK + 0.02)
		var b := a + Vector3(0.0, -STEP.x, STEP.y) * 4.9
		var up := Vector3.UP * 0.10
		var out := Vector3.RIGHT * 0.022
		kit.solid([PackedVector3Array([a - up + out, b - up + out, b + up + out, a + up + out]), PackedVector3Array([a - up - out, b - up - out, b + up - out, a + up - out]),
			PackedVector3Array([a + up - out, a + up + out, b + up + out, b + up - out]), PackedVector3Array([a - up - out, a - up + out, b - up + out, b - up - out]),
			PackedVector3Array([b - up - out, b - up + out, b + up + out, b + up - out])] as Array[PackedVector3Array], 0.005, 1.0,
			PackedVector3Array([Vector3.RIGHT, Vector3.LEFT, Vector3(0.0, 1.0, 0.8), Vector3(0.0, -1.0, -0.8), Vector3.BACK]))
	kit.resume("body")
	kit.detail(1.0)


static func _deck_round() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in DECK_SIDES + 1:
		out.append((k + 0.5) * DECK_EACH)
	return out


static func _wall(kit: Kit) -> void:
	kit.detail(0.55)
	for k in SIDES:
		var a0 := (k - 0.5) * EACH
		var a1 := (k + 0.5) * EACH
		kit.use(Stuff.CANVAS, CANVAS.darkened(kit.rand(0.06, 0.12)), 0.5)
		var face := PackedVector3Array([_round(WALL, 0.12, a0), _round(WALL, 0.12, a1), _round(WALL, 1.10, a1), _round(WALL, 1.10, a0)])
		_outer.append(face)
		_skin(kit, face, _out(k * EACH))
		if k != 0:
			kit.stain_along(_round(WALL, 0.28, a0), _round(WALL, 0.28, a1), kit.rand(0.15, 0.22), kit.rand(0.62, 0.80))
			kit.stain_along(_round(WALL, 1.06, a0), _round(WALL, 1.06, a1), kit.rand(0.07, 0.11), 0.5)
			for s in 2:
				kit.stain(_out(k * EACH) * WALL + _along(k * EACH) * kit.rand(-0.58, 0.58) + Vector3.UP * 0.29, kit.rand(0.16, 0.34), kit.rand(0.45, 0.8))
	kit.use(Stuff.CANVAS, CANVAS.darkened(0.08), 0.5)
	for k in SIDES:
		var a := (k + 0.5) * EACH
		if absf(angle_difference(a, 0.0)) > 0.3:
			kit.seam(_round(WALL, 0.27, a), _round(WALL, 1.07, a), _out(a), 0.085, 0.006)
	var ring := _angles(3.05, LOCK - 0.02)
	kit.detail(0.8)
	kit.use(Stuff.BRUSHED, Color("a3a6ab"), 0.45, 0.46)
	kit.hoop(PackedVector2Array([Vector2(2.97, 0.10), Vector2(3.160, 0.10), Vector2(3.160, 0.172), Vector2(3.080, 0.262), Vector2(3.030, 0.290), Vector2(2.97, 0.290)]), SIDES, ring, 0.006)
	# cables run round under the hoop, clipped to the middle of each side
	var clips: Array[Vector3] = []
	clips.append(Vector3(LOCK + 0.004, 0.930, 2.98))
	for k in range(1, SIDES):
		var out := _out(k * EACH)
		clips.append(out * (WALL + 0.034) + Vector3.UP * 0.930)
		kit.use(Stuff.CAST, FRAME, 0.4)
		kit.block(out * (WALL + 0.026) + Vector3.UP * 0.928, Vector3(0.030, 0.128, 0.052), 0.005, 0.8, Basis(Vector3.UP, k * EACH), [Vector3.FORWARD])
	clips.append(Vector3(-LOCK - 0.004, 0.930, 2.98))
	kit.detail(0.3)
	for k in clips.size() - 1:
		var mid := (clips[k] + clips[k + 1]) * 0.5
		var bulge := Vector3(mid.x, 0.0, mid.z).normalized()
		bulge *= maxf(0.0, WALL / cos(EACH * 0.5) + 0.030 - Vector2(mid.x, mid.z).length())
		for c in 3:
			kit.use(Stuff.RUBBER, BLACK.lightened([0.0, 0.05, 0.02][c]), 0.4, 0.44)
			var path := PackedVector3Array()
			for s in 9:
				var t := s / 8.0
				path.append(clips[k].lerp(clips[k + 1], t) + Vector3.UP * (0.036 - 0.036 * c) + bulge * (1.0 - absf(2.0 * t - 1.0))
					+ Vector3.DOWN * ([0.030, 0.058, 0.092][c] + kit.rand(-0.008, 0.008)) * 4.0 * t * (1.0 - t))
			kit.tube(path, [0.0165, 0.0135, 0.0115][c], 7, 0.0, 0, false, false)
	kit.use(Stuff.CAST, Color("d8b878"), 0.3, 0.6)
	for side: float in [-1.0, 1.0]:
		for c in 3:
			kit.nut(Vector3(LOCK * side, 0.966 - 0.036 * c, 2.98), Vector3(side, 0.0, -0.1), 0.021, 0.055)
	kit.detail()
	var plate := 33.75 * PI / 180.0
	kit.mark("small_b", _round(WALL + 0.006, 0.50, plate + 0.075), _out(EACH * 2.0), 0.27, Vector3.UP, 0.8)
	kit.mark("small_b", _out(EACH * 6.0) * (WALL + 0.004) + Vector3.UP * 0.56, _out(EACH * 6.0), 0.24, Vector3.UP, 0.8)
	kit.mark("code", _out(EACH * 11.0) * (WALL + 0.004) + Vector3.UP * 0.54, _out(EACH * 11.0), 0.22, Vector3.UP, 0.8)


# Corners of the canvas `inset` metres inside its outer face. The lower band's feet stand on the lower hoop's corners.
static func _foot(k: int, inset := 0.0) -> Vector3:
	return _out((k + 0.5) * EACH) * (BAND_LOW.x - inset) + Vector3.UP * BAND_LOW.y


static func _head(k: int, inset := 0.0) -> Vector3:
	return _out(k * EACH) * (BAND_HIGH.x - inset) + Vector3.UP * BAND_HIGH.y


static func _sill(k: int, inset := 0.0) -> Vector3:
	return _out(k * EACH) * (DOME_LOW.x - inset) + Vector3.UP * DOME_LOW.y


# The eight knots where the dome's seams meet, over every second corner, and the points above them on the top hoop.
static func _knot(k: int, inset := 0.0) -> Vector3:
	return _out(k * EACH * 2.0) * (KNOTS.x - inset) + Vector3.UP * (KNOTS.y - inset * 0.6)


static func _crown(k: int, inset := 0.0) -> Vector3:
	return _out(k * EACH * 2.0) * (CROWN.x - inset * 0.3) + Vector3.UP * (CROWN.y - inset)


# Every canvas face: the band between the hoops, then the dome.
static func _shell(inset := 0.0) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for k in SIDES:
		out.append(PackedVector3Array([_foot(k - 1, inset), _foot(k, inset), _head(k, inset)]))
		out.append(PackedVector3Array([_head(k, inset), _foot(k, inset), _head(k + 1, inset)]))
	for k in 8:
		out.append(PackedVector3Array([_knot(k, inset), _sill(k * 2 - 1, inset), _sill(k * 2, inset)]))
		out.append(PackedVector3Array([_knot(k, inset), _sill(k * 2, inset), _sill(k * 2 + 1, inset)]))
		out.append(PackedVector3Array([_knot(k, inset), _sill(k * 2 + 1, inset), _knot(k + 1, inset)]))
		out.append(PackedVector3Array([_knot(k, inset), _knot(k + 1, inset), _crown(k + 1, inset), _crown(k, inset)]))
	return out


# The outward side of a canvas face.
static func _away(face: PackedVector3Array) -> Vector3:
	var normal := Kit.normal_of(face)
	return normal if normal.dot(face[0] - Vector3.UP * 1.4) > 0.0 else -normal


static func _dome(kit: Kit) -> void:
	kit.detail(0.6)
	for face in _shell():
		_outer.append(face)
		kit.use(Stuff.CANVAS, CANVAS.darkened(kit.rand(0.0, 0.075)), 0.55)
		_skin(kit, face, _away(face))
	kit.detail(0.5)
	kit.use(Stuff.CANVAS, CANVAS.darkened(0.035), 0.5)
	for k in SIDES:
		var foot := _foot(k)
		for top in [k, k + 1]:
			var head := _head(top)
			var out := (_away(PackedVector3Array([_foot(top - 1), _foot(top), head])) + _away(PackedVector3Array([_head(k), foot, _head(k + 1)]))).normalized()
			# the airlock hides the middle of the two seams beside it
			if absf(foot.x) < LOCK and foot.z > 0.0:
				continue
			kit.seam(foot, head, out, 0.085, 0.006)
		# the hem under the middle hoop
		var a := _head(k)
		var b := _head(k + 1)
		var out := _away(PackedVector3Array([a, foot, b]))
		var down := (foot - (a + b) * 0.5).normalized()
		if k in [0, SIDES - 1]:
			kit.seam(a + down * 0.105 + (b - a) * 0.03, b + down * 0.105 - (b - a) * 0.03, out, 0.060, 0.007)
		else:
			kit.seam(a + down * 0.115 + (b - a) * 0.04, b + down * 0.115 - (b - a) * 0.04, out, 0.075, 0.007)
	for k in 8:
		var up := _knot(k)
		for j: int in [-1, 0, 1]:
			var foot := _sill(k * 2 + j)
			var left := _away(PackedVector3Array([up, _sill(k * 2 + j - 1), foot])) if j > -1 else _away(PackedVector3Array([_knot(k - 1), foot, up]))
			var right := _away(PackedVector3Array([up, foot, _sill(k * 2 + j + 1)])) if j < 1 else _away(PackedVector3Array([up, foot, _knot(k + 1)]))
			kit.seam(foot, up, (left + right).normalized(), 0.085, 0.007 + 0.001 * j)
		var over := _away(PackedVector3Array([up, _knot(k + 1), _crown(k + 1), _crown(k)]))
		kit.seam(up, _knot(k + 1), (over + _away(PackedVector3Array([up, _sill(k * 2 + 1), _knot(k + 1)]))).normalized(), 0.085, 0.009)
		kit.seam(up, _crown(k), (over + _away(PackedVector3Array([_knot(k - 1), up, _crown(k), _crown(k - 1)]))).normalized(), 0.085, 0.010)
	kit.detail()
	var by_door := PackedVector3Array([_foot(0), _foot(1), _head(1)])
	var out_of := _away(by_door)
	kit.mark("plate_shelter", _foot(0).lerp(_foot(1), 0.60) + (_head(1) - (_foot(0) + _foot(1)) * 0.5).normalized() * 0.185 + out_of * 0.006, out_of, 0.29, Vector3.UP, 0.8)
	kit.detail(0.5)
	# red dust banks up along the hoops and has worked into the cloth
	for k in SIDES:
		kit.stain_along(_foot(k) + Vector3.UP * 0.02, _foot(k + 1) + Vector3.UP * 0.02, kit.rand(0.17, 0.24), kit.rand(0.62, 0.80))
		kit.stain_along(_sill(k) + Vector3.UP * 0.03, _sill(k + 1) + Vector3.UP * 0.03, kit.rand(0.16, 0.23), kit.rand(0.62, 0.80))
		kit.stain_along(_head(k), _head(k + 1), kit.rand(0.08, 0.12), 0.5)
		for s in 3:
			kit.stain(_foot(k).lerp(_foot(k + 1), kit.rand(0.0, 1.0)) + Vector3.UP * 0.04, kit.rand(0.20, 0.42), kit.rand(0.45, 0.85))
			kit.stain(_sill(k).lerp(_sill(k + 1), kit.rand(0.0, 1.0)) + Vector3.UP * 0.05, kit.rand(0.20, 0.42), kit.rand(0.45, 0.85))
	for k in 8:
		kit.stain_along(_crown(k) * Vector3(1.09, 0.99, 1.09), _crown(k + 1) * Vector3(1.09, 0.99, 1.09), 0.20, 0.55)
	for k in 14:
		kit.stain(_out(kit.rand(0.0, TAU)) * 0.90 + Vector3.UP * 3.91, kit.rand(0.12, 0.34), kit.rand(0.3, 0.7))


static func _hoops(kit: Kit) -> void:
	kit.detail(1.5)
	kit.use(Stuff.PAINT, ORANGE, 0.17)
	kit.hoop(PackedVector2Array([Vector2(2.95, 1.055), Vector2(3.030, 1.062), Vector2(3.052, 1.085), Vector2(3.052, 1.268), Vector2(3.028, 1.296), Vector2(2.95, 1.318)]), SIDES,
		_angles(3.05, LOCK - 0.02), 0.008)
	kit.push(Transform3D(Basis(Vector3.UP, EACH * 0.5), Vector3.ZERO))
	kit.hoop(PackedVector2Array([Vector2(2.40, 2.470), Vector2(2.548, 2.478), Vector2(2.570, 2.500), Vector2(2.566, 2.622), Vector2(2.538, 2.652), Vector2(2.40, 2.690)]), SIDES, _all_round(), 0.009)
	kit.pop()
	kit.hoop(PackedVector2Array([Vector2(0.752, 3.90), Vector2(0.840, 3.895), Vector2(0.864, 3.918), Vector2(0.860, 4.030), Vector2(0.836, 4.055), Vector2(0.778, 4.055), Vector2(0.752, 4.035)]), SIDES,
		_all_round(), 0.008)
	kit.detail()
	for k in SIDES:
		# splices: the lower hoop's sides are bolted together at its corners
		var a := (k + 0.5) * EACH
		kit.use(Stuff.CAST, IRON, 0.5)
		if absf(angle_difference(a, 0.0)) > 0.35:
			for side: float in [-1.0, 1.0]:
				var out := _out(a + side * EACH * 0.5)
				var at := _round(3.052, 0.0, a) - _along(a + side * EACH * 0.5) * -side * 0.058
				for y: float in [1.118, 1.236]:
					kit.bolt(at + Vector3.UP * y, out, 0.0105, 0.6)


static func _window(kit: Kit, angle: float) -> void:
	var lean := atan2(BAND_LOW.x * cos(EACH * 0.5) - BAND_HIGH.x, BAND_HIGH.y - BAND_LOW.y)
	var y := 1.815
	var r := lerpf(BAND_LOW.x * cos(EACH * 0.5), BAND_HIGH.x, (y - BAND_LOW.y) / (BAND_HIGH.y - BAND_LOW.y))
	kit.push(Transform3D(Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, -lean), Vector3(sin(angle) * r, y, cos(angle) * r)))
	# built lying down: y runs out of the wall, z down
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.detail(1.3)
	kit.use(Stuff.RUBBER, Color("6b5f50"), 0.5, 0.4)
	kit.frame(Kit.oct(0.860, 1.060, 0.080), Kit.oct(0.700, 0.900, 0.060), -0.045, 0.022, 1, 0.006, 0.0)
	kit.use(Stuff.PAINT, BEZEL, 0.24, 0.42)
	kit.frame(Kit.oct(0.790, 0.990, 0.070), Kit.oct(0.560, 0.760, 0.034), -0.06, 0.100, 1, 0.012)
	kit.frame(Kit.oct(0.620, 0.820, 0.044), Kit.oct(0.520, 0.720, 0.028), 0.06, 0.122, 1, 0.006)
	for x: float in [-0.352, 0.352]:
		for z: float in [-0.40, -0.20, 0.0, 0.20, 0.40]:
			kit.bolt(Vector3(x, 0.100, z), Vector3.UP, 0.0125, 0.7)
	for x: float in [-0.18, 0.0, 0.18]:
		for z: float in [-0.452, 0.452]:
			kit.bolt(Vector3(x, 0.100, z), Vector3.UP, 0.0125, 0.7)
	# an eyebrow keeps the dust off the pane
	kit.block(Vector3(0.0, 0.058, -0.505), Vector3(0.76, 0.150, 0.022), 0.006, 1.0, Basis(Vector3.RIGHT, 0.06))
	kit.pop()
	# the reveal and the pane, lit from inside
	kit.use(Stuff.PAINT, WARM, 0.1)
	kit.light(0.40, 0.3)
	for side: float in [-1.0, 1.0]:
		kit.plane(PackedVector3Array([Vector3(0.259 * side, -0.36, 0.012), Vector3(0.259 * side, 0.36, 0.012), Vector3(0.259 * side, 0.36, 0.118), Vector3(0.259 * side, -0.36, 0.118)]), Vector3(-side, 0.0, 0.0))
		kit.plane(PackedVector3Array([Vector3(-0.26, 0.359 * side, 0.012), Vector3(0.26, 0.359 * side, 0.012), Vector3(0.26, 0.359 * side, 0.118), Vector3(-0.26, 0.359 * side, 0.118)]), Vector3(0.0, -side, 0.0))
	kit.use(Stuff.MARKS, Color.WHITE)
	kit.light(1.55, 0.25)
	kit.panel_mark("window", Vector3(0.0, 0.0, 0.020), Vector3.BACK, Vector2(0.53, 0.73))
	# inside: the same pane in a plain frame, showing the sky
	kit.detail(0.6)
	kit.indoors = true
	kit.push(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
	kit.use(Stuff.PAINT, WHITE, 0.08)
	kit.frame(Kit.oct(0.700, 0.900, 0.070), Kit.oct(0.520, 0.720, 0.040), 0.080, 0.130, 1, 0.007)
	kit.use(Stuff.CAST, IRON, 0.2)
	for x: float in [-0.305, 0.305]:
		for z: float in [-0.30, 0.0, 0.30]:
			kit.screw(Vector3(x, 0.130, z), Vector3.UP, 0.0095, 0.0)
	kit.pop()
	kit.use(Stuff.MARKS, Color("fff3e0"))
	kit.light(0.55, 0.1)
	kit.panel_mark("pane", Vector3(0.0, 0.0, -0.123), Vector3.FORWARD, Vector2(0.53, 0.73))
	kit.indoors = false
	kit.pop()
	kit.detail()


static func _mast(kit: Kit) -> void:
	kit.detail(0.8)
	kit.use(Stuff.CANVAS, CANVAS, 0.5)
	kit.spin(PackedVector2Array([Vector2(0.780, 3.992), Vector2(0.55, 4.004), Vector2(0.28, 4.012), Vector2(0.0, 4.014)]), 0.004, 0.0, 32)
	for k in 9:
		kit.stain(_out(kit.rand(0.0, TAU)) * kit.rand(0.45, 0.76) + Vector3.UP * 4.0, kit.rand(0.12, 0.30), kit.rand(0.4, 0.8))
	kit.stain(Vector3(0.0, 4.01, 0.0), 0.34, 0.7)
	kit.detail(1.4)
	kit.use(Stuff.BRUSHED, SHEET.darkened(0.12), 0.40, 0.46)
	kit.drum(Vector3(0.0, 4.005, 0.0), Vector3.UP, 0.212, 0.185, 0.010, 1.0, 36)
	kit.spin(PackedVector2Array([Vector2(0.106, 4.185), Vector2(0.106, 4.590), Vector2(0.100, 4.612), Vector2(0.060, 4.682), Vector2(0.057, 4.700), Vector2(0.057, 5.075)]), 0.006, 1.0, 24)
	kit.use(Stuff.CAST, FRAME, 0.4)
	kit.drum(Vector3(0.0, 5.065, 0.0), Vector3.UP, 0.150, 0.052, 0.008, 1.0, 30)
	kit.drum(Vector3(0.0, 5.117, 0.0), Vector3.UP, 0.136, 0.030, 0.006, 1.0, 30)
	kit.use(Stuff.CAST, IRON, 0.5)
	for k in 6:
		var a := TAU * k / 6.0
		kit.screw(_out(a) * 0.180 + Vector3.UP * 4.190, Vector3.UP, 0.0105)
	kit.detail()
	kit.body("beacon", Transform3D.IDENTITY, {}, "beacon")
	kit.use(Stuff.PAINT, Color.WHITE)
	kit.spin(PackedVector2Array([Vector2(0.120, 5.142), Vector2(0.124, 5.170), Vector2(0.124, 5.370), Vector2(0.114, 5.418), Vector2(0.086, 5.452), Vector2(0.045, 5.468), Vector2(0.0, 5.472)]), 0.0, 0.0, 28)
	kit.resume("body")


# How far out (+z) the dome's outside lies at `x`, `y`; the lower hoop stands proud of the canvas.
static func _face_at(x: float, y: float) -> float:
	var best := -INF
	var spot := Vector2(x, y)
	for face in _outer:
		for k in range(1, face.size() - 1):
			var a := Vector2(face[0].x, face[0].y)
			var b := Vector2(face[k].x, face[k].y)
			var c := Vector2(face[k + 1].x, face[k + 1].y)
			var whole := (b - a).cross(c - a)
			if absf(whole) < 1e-6:
				continue
			var u := (spot - a).cross(c - a) / whole
			var v := (b - a).cross(spot - a) / whole
			if u > -0.001 and v > -0.001 and u + v < 1.001:
				best = maxf(best, face[0].z + (face[k].z - face[0].z) * u + (face[k + 1].z - face[0].z) * v)
	if y > 1.07 and y < 1.31:
		best = maxf(best, sqrt(maxf(0.0, 3.07 * 3.07 - x * x)))
	return best


# The five faces of a sleeve with the cross-section `outline`, from `z0` in to `z1`; `side` -1 turns them inward.
static func _sleeve(kit: Kit, outline: PackedVector2Array, z0: float, z1: float, side: float, lip := 0.010, worn := 1.0) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var mid := (outline[1] + outline[4]) * 0.5
	for k in outline.size() - 1:
		var a := outline[k]
		var b := outline[k + 1]
		faces.append(PackedVector3Array([Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)]))
		var way := (a + b) * 0.5 - mid
		outs.append(Vector3(way.x, maxf(way.y, 0.0), 0.0) * side)
	kit.solid(faces, lip, worn, outs)


# The flat faces between two such outlines at `z`, looking along `side`.
static func _gate(kit: Kit, outer: PackedVector2Array, inner: PackedVector2Array, z: float, side: float, lip := 0.010, worn := 1.0) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in outer.size() - 1:
		faces.append(PackedVector3Array([Vector3(outer[k].x, outer[k].y, z), Vector3(outer[k + 1].x, outer[k + 1].y, z), Vector3(inner[k + 1].x, inner[k + 1].y, z), Vector3(inner[k].x, inner[k].y, z)]))
		outs.append(Vector3.BACK * side)
	kit.solid(faces, lip, worn, outs)


static func _airlock(kit: Kit) -> void:
	var skin := _arch(LOCK, LOCK_TOP, LOCK_CUT, 0.10)
	kit.detail(1.3)
	kit.use(Stuff.BRUSHED, SHEET, 0.30, 0.52)
	_sleeve(kit, skin, LOCK_FRONT, LOCK_BACK, 1.0, 0.010)
	_gate(kit, skin, _arch(LOCK - 0.013, LOCK_TOP - 0.013, LOCK_CUT, 0.10), LOCK_FRONT, 1.0, 0.003)
	kit.detail()
	# rivets along every fold, the front edge and a batten down each side
	kit.use(Stuff.CAST, Color("fffaf2"), 0.2, 0.62)
	for k in 5:
		var a := skin[k]
		var b := skin[k + 1]
		var along := (b - a).normalized()
		var out := Vector3(-along.y, along.x, 0.0)
		var span := a.distance_to(b)
		for s: float in [0.045, span - 0.045]:
			if (k == 0 and s < 0.1) or (k == 4 and s > 0.1):
				continue
			var p := a + along * s
			for z in 6:
				var deep := LOCK_FRONT - 0.050 - z * 0.150
				if deep > _face_at(p.x, p.y) + 0.03:
					kit.rivet(Vector3(p.x, p.y, deep), out, 0.0180)
		var count := maxi(2, roundi(span / 0.155))
		for q in range(0 if k in [0, 4] else 1, count - (0 if k in [0, 4] else 1)):
			var p := a + along * lerpf(0.045, span - 0.045, float(q) / (count - 1))
			kit.rivet(Vector3(p.x, p.y, LOCK_FRONT - 0.050), out, 0.0180)
	# the canvas is piped where the airlock comes out of it
	kit.use(Stuff.CANVAS, CANVAS.darkened(0.30), 0.6)
	var path := PackedVector3Array()
	var fine: Array[Vector2] = []
	for k in 5:
		var steps := maxi(2, roundi(skin[k].distance_to(skin[k + 1]) / 0.09))
		for s in steps:
			fine.append(skin[k].lerp(skin[k + 1], float(s) / steps))
	fine.append(skin[5])
	for p in fine:
		if p.y > 0.28:
			path.append(Vector3(p.x, p.y, _face_at(clampf(p.x, -LOCK + 0.004, LOCK - 0.004), minf(p.y, LOCK_TOP - 0.004)) + 0.004))
	kit.tube(path, 0.0130, 8, 0.0, 0, false, false)
	for k in range(0, path.size(), 2):
		kit.stain(path[k] + Vector3(signf(path[k].x) * 0.02, 0.0, 0.0), kit.rand(0.12, 0.26), kit.rand(0.4, 0.9))
	for side: float in [-1.0, 1.0]:
		kit.use(Stuff.BRUSHED, SHEET.darkened(0.06), 0.35, 0.70)
		_handle(kit, Vector3(LOCK * side, 1.50, 3.26), Vector3(LOCK * side, 0.74, 3.26), Vector3.RIGHT * side)


# A grab rail of bent tube between two footplates.
static func _handle(kit: Kit, a: Vector3, b: Vector3, out: Vector3) -> void:
	kit.tube(Kit.bend(PackedVector3Array([a, a + out * 0.095, b + out * 0.095, b]), 0.055, 5), 0.0180, 10)
	for p: Vector3 in [a, b]:
		kit.drum(p, out, 0.038, 0.012, 0.003, 1.0, 14)


static func _door_frame(kit: Kit) -> void:
	kit.detail(1.6)
	kit.use(Stuff.PAINT, ORANGE, 0.24)
	var face := LOCK_FRONT - 0.012
	var outer := _arch(LOCK - 0.014, LOCK_TOP - 0.014, LOCK_CUT, 0.10)
	var opening := _arch(0.745, 2.045, Vector2(0.115, 0.135), 0.10)
	var recess := 3.215
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in 5:
		faces.append(PackedVector3Array([Vector3(outer[k].x, outer[k].y, face), Vector3(outer[k + 1].x, outer[k + 1].y, face), Vector3(opening[k + 1].x, opening[k + 1].y, face), Vector3(opening[k].x, opening[k].y, face)]))
		outs.append(Vector3.BACK)
		faces.append(PackedVector3Array([Vector3(opening[k].x, opening[k].y, face), Vector3(opening[k + 1].x, opening[k + 1].y, face), Vector3(opening[k + 1].x, opening[k + 1].y, recess), Vector3(opening[k].x, opening[k].y, recess)]))
		var way := (opening[k] + opening[k + 1]) * 0.5 - Vector2(0.0, 1.2)
		outs.append(Vector3(-way.x, -maxf(way.y, 0.0), 0.0))
	kit.solid(faces, 0.012, 1.0, outs)
	# the door's own frame, set back; built lying down, then stood up: y runs out of the doorway, z down
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, recess - 0.115)))
	var set_back := PackedVector2Array([Vector2(-0.765, -0.10), Vector2(-0.765, -1.92), Vector2(-0.640, -2.060), Vector2(0.640, -2.060), Vector2(0.765, -1.92), Vector2(0.765, -0.10), Vector2(0.64, -0.10), Vector2(-0.64, -0.10)])
	var inner := PackedVector2Array([Vector2(-0.625, -0.33), Vector2(-0.625, -1.765), Vector2(-0.515, -1.885), Vector2(0.515, -1.885), Vector2(0.625, -1.765), Vector2(0.625, -0.33), Vector2(0.535, -0.235), Vector2(-0.535, -0.235)])
	kit.use(Stuff.PAINT, ORANGE.darkened(0.04), 0.32)
	kit.frame(set_back, inner, 0.0, 0.115, 1, 0.012)
	var seal := PackedVector2Array()
	var lip := PackedVector2Array()
	var middle := Vector2(0.0, -1.06)
	for p in inner:
		seal.append(middle + (p - middle) * 1.004)
		lip.append(middle + (p - middle) * 0.965)
	kit.use(Stuff.RUBBER, Color("3a3733"), 0.4, 0.5)
	kit.frame(seal, lip, 0.010, 0.066, 1, 0.006, 0.3)
	kit.use(Stuff.BRUSHED, SHEET.darkened(0.25), 0.5, 0.45)
	kit.frame(set_back, inner, -0.055, 0.0, 3, 0.006)
	kit.pop()
	# the light over the door, in its steel tray
	var y := 2.178
	kit.use(Stuff.CAST, DARK, 0.4, 0.5)
	for q: Array in [[Vector3(0.0, y + 0.054, face + 0.008), Vector3(1.262, 0.012, 0.026)], [Vector3(0.0, y - 0.054, face + 0.008), Vector3(1.262, 0.012, 0.026)],
		[Vector3(-0.628, y, face + 0.008), Vector3(0.012, 0.108, 0.026)], [Vector3(0.628, y, face + 0.008), Vector3(0.012, 0.108, 0.026)]]:
		kit.block(q[0], q[1], 0.003)
	kit.use(Stuff.MARKS, Color("ffbf3a"))
	kit.light(2.3, 0.05)
	kit.panel_mark("tube", Vector3(0.0, y, face + 0.004), Vector3.BACK, Vector2(1.244, 0.096))
	kit.lamp(Vector3(0.0, y - 0.05, face + 0.30), Color("ffb14a"), 0.8, 2.6)
	kit.use(Stuff.BRUSHED, SHEET.darkened(0.06), 0.35, 0.70)
	for x: float in [-0.838, 0.838]:
		_handle(kit, Vector3(x, 1.52, face), Vector3(x, 0.72, face), Vector3.BACK)
	kit.detail()
	kit.use(Stuff.CAST, IRON, 0.4)
	for x: float in [-0.695, 0.695]:
		for h: float in [0.36, 0.86, 1.36, 1.80]:
			kit.bolt(Vector3(x, h, recess), Vector3.BACK, 0.0125, 0.7)
	kit.mark("airlock", Vector3(0.0, 1.968, recess + 0.0015), Vector3.BACK, 0.46, Vector3.UP, 0.5)
	for q: Array in [[Vector3(-0.84, 0.22, face), 0.26], [Vector3(0.84, 0.22, face), 0.30], [Vector3(-0.3, 0.20, recess), 0.30], [Vector3(0.4, 0.20, recess), 0.26], [Vector3(0.5, 2.05, face), 0.22], [Vector3(-0.72, 1.2, face), 0.16]]:
		kit.stain(q[0], q[1], 0.55)


static func _passage(kit: Kit) -> void:
	var inner := _arch(PASSAGE, PASSAGE_TOP, Vector2(0.19, 0.21), TOP)
	kit.detail(0.7)
	kit.use(Stuff.PAINT, OLIVE, 0.45, 0.45)
	_sleeve(kit, inner, 3.06, LOCK_BACK, -1.0, 0.006, 0.6)
	_gate(kit, _arch(PASSAGE + 0.012, PASSAGE_TOP + 0.012, Vector2(0.19, 0.21), TOP), _arch(0.740, 2.035, Vector2(0.115, 0.13), TOP), 3.052, -1.0, 0.0, 0.0)
	for z: float in [2.44, 2.72, 2.99]:
		# ribs
		kit.use(Stuff.PAINT, OLIVE.darkened(0.18), 0.5)
		for side: float in [-1.0, 1.0]:
			kit.block(Vector3((PASSAGE - 0.020) * side, 1.045, z), Vector3(0.042, 1.81, 0.050), 0.006)
			kit.block(Vector3(0.742 * side, 2.040, z), Vector3(0.280, 0.042, 0.050), 0.006, 1.0, Basis(Vector3.BACK, -0.835 * side))
		kit.block(Vector3(0.0, PASSAGE_TOP - 0.020, z), Vector3(1.32, 0.042, 0.050), 0.006)
	kit.use(Stuff.CHEQUER, Color("e8dcc0"), 0.3)
	kit.prism(PackedVector2Array([Vector2(-PASSAGE, 3.12), Vector2(PASSAGE, 3.12), Vector2(PASSAGE, LOCK_BACK - 0.10), Vector2(-PASSAGE, LOCK_BACK - 0.10)]), TOP, TOP + 0.030, 1, 0.004)
	kit.mark("stripes", Vector3(0.0, TOP + 0.0315, 3.00), Vector3.UP, 1.30, Vector3.FORWARD, 1.0)
	# pipes, a panel and a lamp
	kit.use(Stuff.CAST, Color("d0b070"), 0.4, 0.62)
	for y: float in [0.62, 0.70]:
		kit.tube(PackedVector3Array([Vector3(-0.795, y, 3.05), Vector3(-0.795, y, LOCK_BACK)]), 0.019, 10)
		for z: float in [2.58, 2.86]:
			kit.block(Vector3(-0.815, y, z), Vector3(0.066, 0.052, 0.028), 0.004)
	kit.use(Stuff.PAINT, Color("8a8779"), 0.5)
	kit.block(Vector3(0.800, 1.38, 2.855), Vector3(0.095, 0.42, 0.205), 0.008)
	kit.block(Vector3(-0.800, 1.44, 2.855), Vector3(0.095, 0.34, 0.205), 0.008)
	kit.use(Stuff.MARKS, Color.WHITE)
	kit.light(0.9, 0.2)
	kit.panel_mark("screen_a", Vector3(0.7515, 1.48, 2.855), Vector3.LEFT, Vector2(0.165, 0.124))
	kit.use(Stuff.CAST, IRON, 0.3)
	for y: float in [1.24, 1.31]:
		for z: float in [2.795, 2.855, 2.915]:
			kit.drum(Vector3(0.7525, y, z), Vector3.LEFT, 0.012, 0.010, 0.002, 1.0, 10)
	kit.mark("oxygen", Vector3(-0.7515, 1.50, 2.855), Vector3.RIGHT, 0.18)
	kit.mark("small_a", Vector3(-0.7515, 1.36, 2.855), Vector3.RIGHT, 0.17)
	kit.use(Stuff.CAST, DARK, 0.3)
	kit.block(Vector3(0.0, 2.120, 2.855), Vector3(0.70, 0.030, 0.095), 0.005)
	kit.use(Stuff.MARKS, WARM)
	kit.light(2.6, 0.0)
	kit.panel_mark("tube", Vector3(0.0, 2.1035, 2.855), Vector3.DOWN, Vector2(0.64, 0.052), Vector3.BACK)
	# its inner end, standing into the room
	kit.use(Stuff.PAINT, ORANGE, 0.4)
	kit.push(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	_gate(kit, _arch(LOCK + 0.030, LOCK_TOP + 0.030, LOCK_CUT, TOP), _arch(PASSAGE - 0.030, PASSAGE_TOP - 0.030, Vector2(0.18, 0.20), TOP), -LOCK_BACK + 0.045, 1.0, 0.008)
	kit.pop()
	_sleeve(kit, _arch(LOCK + 0.030, LOCK_TOP + 0.030, LOCK_CUT, TOP), LOCK_BACK + 0.030, LOCK_BACK - 0.045, 1.0, 0.008)
	_sleeve(kit, _arch(PASSAGE - 0.030, PASSAGE_TOP - 0.030, Vector2(0.18, 0.20), TOP), LOCK_BACK + 0.030, LOCK_BACK - 0.045, -1.0, 0.008)
	_gate(kit, _arch(PASSAGE, PASSAGE_TOP, Vector2(0.19, 0.21), TOP), _arch(PASSAGE - 0.030, PASSAGE_TOP - 0.030, Vector2(0.18, 0.20), TOP), LOCK_BACK + 0.030, 1.0, 0.004)
	kit.detail()


# A spot on the tank's wall `angle` degrees round from its front (toward its right), `out` metres off it.
static func _on_tank(angle: float, y: float, out := 0.0) -> Vector3:
	return _out(deg_to_rad(angle)) * (TANK + out) + Vector3.UP * y


static func _tank(kit: Kit) -> void:
	# local +z looks at whoever stands before the airlock, a little to its right
	kit.push(Transform3D(Basis(Vector3.UP, deg_to_rad(25.0)), Vector3(TANK_AT.x, TOP - 0.018, TANK_AT.y)))
	kit.use(Stuff.STEEL, DARK, 0.4)
	for k in 4:
		var q := TAU * (k + 0.5) / 4.0
		kit.block(_out(q) * 0.36 + Vector3.UP * 0.075, Vector3(0.10, 0.15, 0.10), 0.006, 1.0, Basis(Vector3.UP, q))
	kit.detail(1.2)
	kit.use(Stuff.BRUSHED, SHEET, 0.34, 0.50)
	kit.spin(PackedVector2Array([Vector2(0.0, 0.030), Vector2(0.16, 0.036), Vector2(0.31, 0.070), Vector2(0.43, 0.140), Vector2(0.52, 0.245), Vector2(0.565, 0.345), Vector2(TANK, TANK_WALLS.x), Vector2(TANK, TANK_WALLS.y),
		Vector2(0.572, 1.650), Vector2(0.538, 1.735), Vector2(0.465, 1.815), Vector2(0.360, 1.868), Vector2(0.20, 1.894), Vector2(0.0, TANK_TOP)]), 0.004, 0.0, 48)
	kit.use(Stuff.BRUSHED, SHEET.darkened(0.08), 0.45, 0.45)
	for y: float in [TANK_WALLS.x, TANK_WALLS.y]:
		kit.tube(Kit.resample(_ring_path(Vector3(0.0, y, 0.0), TANK, 60), 0.02), 0.0090, 5, 0.22, 0, true)
	kit.use(Stuff.PAINT, ORANGE, 0.30)
	kit.spin(PackedVector2Array([Vector2(TANK - 0.001, 0.600), Vector2(TANK + 0.005, 0.603), Vector2(TANK + 0.005, 0.707), Vector2(TANK - 0.001, 0.710)]), 0.002, 1.0, 48)
	for q: Array in [[-20.0, 0.24, 0.30, 0.5], [35.0, 0.20, 0.34, 0.45], [70.0, 0.3, 0.26, 0.4], [-60.0, 0.32, 0.24, 0.4], [10.0, 1.60, 0.20, 0.5], [55.0, 1.62, 0.24, 0.5], [-35.0, 1.62, 0.22, 0.45]]:
		kit.stain(_on_tank(q[0], q[1]), q[2], q[3])
	for k in 10:
		kit.stain(_out(TAU * k / 10.0 + kit.rand(-0.2, 0.2)) * 0.32 + Vector3.UP * 1.87, kit.rand(0.10, 0.20), kit.rand(0.4, 0.8))
	# the manway on top and its valve
	kit.use(Stuff.BRUSHED, SHEET.darkened(0.05), 0.40, 0.48)
	kit.drum(Vector3(0.0, 1.868, 0.0), Vector3.UP, 0.300, 0.052, 0.007, 1.0, 40)
	kit.drum(Vector3(0.0, 1.923, 0.0), Vector3.UP, 0.300, 0.034, 0.007, 1.0, 40)
	kit.drum(Vector3(0.0, 1.956, 0.0), Vector3.UP, 0.215, 0.010, 0.004, 1.0, 36)
	kit.use(Stuff.CAST, IRON, 0.4)
	for k in 10:
		var q := TAU * k / 10.0
		kit.bolt(_out(q) * 0.258 + Vector3.UP * 1.957, Vector3.UP, 0.0150, 0.6)
	kit.drum(Vector3(0.0, 1.965, 0.0), Vector3.UP, 0.098, 0.060, 0.007, 1.0, 24)
	kit.drum(Vector3(0.0, 2.024, 0.0), Vector3.UP, 0.070, 0.022, 0.005, 1.0, 20)
	kit.nut(Vector3(0.0, 2.044, 0.0), Vector3.UP, 0.030, 0.026)
	kit.drum(Vector3(-0.02, 1.990, 0.09), Vector3(-0.25, 0.0, 1.0), 0.026, 0.075, 0.004, 1.0, 14)
	kit.nut(Vector3(-0.037, 1.990, 0.160), Vector3(-0.25, 0.0, 1.0), 0.026, 0.026)
	kit.use(Stuff.PAINT, RED, 0.45)
	kit.block(Vector3(0.095, 2.062, 0.0), Vector3(0.260, 0.015, 0.044), 0.005, 1.0, Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.16))
	# gauge
	kit.use(Stuff.CAST, IRON, 0.35, 0.60)
	var look := _out(deg_to_rad(44.0))
	kit.drum(_on_tank(44.0, 1.415, -0.02), look, 0.034, 0.080, 0.004, 1.0, 16)
	kit.push(Transform3D(Kit.facing(look), _on_tank(44.0, 1.415, 0.055)))
	kit.spin(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.086, 0.0), Vector2(0.091, 0.007), Vector2(0.091, 0.046), Vector2(0.084, 0.055), Vector2(0.075, 0.055), Vector2(0.074, 0.042)]), 0.002, 0.8, 32)
	kit.pop()
	kit.mark("dial", _on_tank(44.0, 1.415, 0.055 + 0.043), look, 0.152, Vector3.UP, 0.2, true)
	# the outlet: a cross with two taps, elbows and braided hoses
	var cross := _on_tank(44.0, 1.120, 0.072)
	var across := look.cross(Vector3.UP).normalized()
	kit.use(Stuff.CAST, IRON, 0.40, 0.60)
	kit.drum(_on_tank(44.0, 1.120, -0.01), look, 0.056, 0.030, 0.004, 1.0, 20)
	kit.drum(_on_tank(44.0, 1.120, 0.0), look, 0.034, 0.090, 0.004, 1.0, 16)
	kit.drum(cross - across * 0.150, across, 0.030, 0.300, 0.004, 1.0, 16, 3)
	for side: float in [-1.0, 1.0]:
		var tap := cross + across * 0.118 * side
		kit.nut(cross + across * (0.050 if side > 0.0 else -0.078), across, 0.041, 0.028)
		kit.ball(tap, Vector3(0.044, 0.044, 0.044), 14, 8)
		kit.drum(tap + Vector3.UP * 0.030, Vector3.UP, 0.016, 0.040, 0.003, 1.0, 12)
		var elbow := tap + across * 0.028 * side
		kit.tube(Kit.bend(PackedVector3Array([elbow, elbow + (look * 0.5 + across * side * 0.3) * 0.13, elbow + (look * 0.5 + across * side * 0.3) * 0.13 + Vector3.DOWN * 0.130]), 0.055, 6), 0.027, 14)
		kit.nut(elbow + (look * 0.5 + across * side * 0.3) * 0.13 + Vector3.DOWN * 0.125, Vector3.DOWN, 0.038, 0.032)
	kit.use(Stuff.CAST, Color("d8b070"), 0.3, 0.62)
	var ends: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		var end := cross + across * 0.146 * side + (look * 0.5 + across * side * 0.3) * 0.13 + Vector3.DOWN * 0.157
		kit.nut(end, Vector3.DOWN, 0.034, 0.040)
		ends.append(end + Vector3.DOWN * 0.040)
	kit.use(Stuff.PAINT, RED, 0.40)
	for side: float in [-1.0, 1.0]:
		var stem := cross + across * 0.118 * side + Vector3.UP * 0.070
		kit.drum(stem, Vector3.UP, 0.020, 0.018, 0.003, 1.0, 12)
		kit.block(stem + Vector3.UP * 0.018 + across * side * 0.055 + look * 0.01, Vector3(0.150, 0.012, 0.034), 0.004, 1.0, Basis(across, Vector3.UP, across.cross(Vector3.UP)) * Basis(Vector3.BACK, 0.22 * side))
	kit.use(Stuff.BRAID, Color.WHITE, 0.15, 0.56)
	var low := _on_tank(-52.0, 0.510, 0.060)
	kit.tube(Kit.hang(ends[0], Vector3(0.0, -0.36, 0.02), low, _out(deg_to_rad(38.0)) * 0.42 + Vector3(0.0, -0.16, 0.20), 0.02, 26), 0.0230, 12, 0.0, 3)
	var back := _on_tank(86.0, 1.060, 0.050)
	kit.tube(Kit.hang(ends[1], Vector3(0.02, -0.34, 0.03), back, _out(deg_to_rad(80.0)) * 0.24 + Vector3(0.0, -0.44, 0.06), 0.0, 24), 0.0230, 12, 0.0, 3)
	kit.use(Stuff.CAST, IRON, 0.4, 0.60)
	for q: Array in [[-52.0, 0.510], [86.0, 1.060]]:
		var way := _out(deg_to_rad(q[0]))
		kit.drum(_on_tank(q[0], q[1], -0.01), way, 0.052, 0.022, 0.004, 1.0, 18)
		kit.drum(_on_tank(q[0], q[1], 0.0), way, 0.030, 0.062, 0.004, 1.0, 14)
		kit.nut(_on_tank(q[0], q[1], 0.034), way, 0.038, 0.034)
	# the pipe that feeds the dome, on the side toward the door
	kit.use(Stuff.BRUSHED, SHEET.darkened(0.12), 0.35, 0.60)
	var high := _on_tank(-78.0, 1.310)
	var foot := _on_tank(-78.0, 0.190, -0.10)
	var aside := _out(deg_to_rad(-78.0))
	kit.tube(Kit.bend(PackedVector3Array([high - aside * 0.02, high + aside * 0.170, Vector3((high + aside * 0.170).x, 0.110, (high + aside * 0.170).z), Vector3(foot.x, 0.110, foot.z)]), 0.095, 7), 0.037, 16)
	kit.use(Stuff.BRAID, Color.WHITE, 0.15, 0.56)
	kit.tube(PackedVector3Array([high + aside * 0.170 + Vector3.DOWN * 0.300, high + aside * 0.170 + Vector3.DOWN * 0.930]), 0.045, 16, 0.0, 5)
	kit.use(Stuff.CAST, IRON, 0.4, 0.58)
	for y: float in [1.030, 0.350]:
		kit.drum(high + aside * 0.170 + Vector3.UP * (y - high.y - 0.045), Vector3.UP, 0.054, 0.075, 0.005, 1.0, 18)
	kit.drum(high - aside * 0.01, aside, 0.066, 0.026, 0.004, 1.0, 20)
	kit.nut(high + aside * 0.022, aside, 0.054, 0.044)
	kit.nut(Vector3(foot.x, 0.110, foot.z) + aside * 0.13, -aside, 0.054, 0.05)
	kit.mark("code", _on_tank(-14.0, 1.02, 0.0025), _out(deg_to_rad(-14.0)), 0.17, Vector3.UP, 0.6)
	kit.pop()
	kit.detail()


static func _ring_path(at: Vector3, r: float, steps: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in steps + 1:
		out.append(at + _out(TAU * k / steps) * r)
	return out


static func _solar(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(2.46, TOP + 0.010, -2.79)))
	kit.use(Stuff.STEEL, STEEL, 0.4, 0.48)
	kit.drum(Vector3.ZERO, Vector3.UP, 0.185, 0.026, 0.006, 1.0, 30)
	kit.use(Stuff.CAST, FRAME, 0.45, 0.48)
	kit.spin(PackedVector2Array([Vector2(0.140, 0.024), Vector2(0.140, 0.050), Vector2(0.118, 0.110), Vector2(0.092, 0.560), Vector2(0.092, 0.700)]), 0.006, 1.0, 24)
	for k in 8:
		# webs that stiffen the foot
		var a := TAU * (k + 0.5) / 8.0
		kit.block(_out(a) * 0.120 + Vector3.UP * 0.165, Vector3(0.012, 0.26, 0.052), 0.004, 1.0, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.06))
	kit.use(Stuff.CAST, IRON, 0.5)
	for k in 8:
		kit.bolt(_out(TAU * k / 8.0) * 0.160 + Vector3.UP * 0.026, Vector3.UP, 0.0125)
	kit.use(Stuff.BRUSHED, SHEET.darkened(0.16), 0.40, 0.50)
	kit.tube(PackedVector3Array([Vector3(0.0, 0.66, 0.0), Vector3(0.0, 1.18, 0.0)]), 0.068, 20)
	kit.tube(PackedVector3Array([Vector3(0.0, 1.12, 0.0), Vector3(0.0, 2.36, 0.0)]), 0.050, 18)
	kit.use(Stuff.CAST, FRAME.darkened(0.08), 0.45, 0.48)
	for q: Array in [[0.700, 0.108, 0.075], [1.120, 0.094, 0.085], [1.68, 0.066, 0.05]]:
		kit.drum(Vector3(0.0, float(q[0]), 0.0), Vector3.UP, q[1], q[2], 0.007, 1.0, 24)
		kit.block(Vector3(float(q[1]) + 0.012, float(q[0]) + float(q[2]) * 0.5, 0.0), Vector3(0.052, float(q[2]) * 0.8, 0.040), 0.005)
	kit.use(Stuff.CAST, IRON, 0.4)
	for q: Array in [[0.7375, 0.108], [1.1625, 0.094]]:
		kit.bolt(Vector3(float(q[1]) + 0.012, float(q[0]), 0.020), Vector3.BACK, 0.0115)
	kit.use(Stuff.RUBBER, BLACK, 0.3)
	kit.tube(Kit.bend(PackedVector3Array([Vector3(0.02, 2.34, 0.05), Vector3(-0.075, 2.10, 0.05), Vector3(-0.072, 1.30, 0.045), Vector3(-0.112, 1.18, 0.05), Vector3(-0.112, 0.74, 0.05), Vector3(-0.150, 0.60, 0.05), Vector3(-0.160, 0.12, 0.06), Vector3(-0.42, 0.02, 0.36)]), 0.08, 5), 0.0125, 8)
	# the panel, tipped as in the picture: up, and round toward the way in
	var right := Vector3(0.523, 0.122, -0.694).normalized()
	var normal := Vector3(0.3655, 0.8288, 0.4210).normalized()
	kit.push(Transform3D(Basis(right, normal.cross(right), normal), Vector3(0.0, 2.450, 0.0)))
	kit.use(Stuff.CAST, IRON, 0.35)
	kit.block(Vector3(0.0, 0.0, -0.070), Vector3(0.16, 0.30, 0.060), 0.006)
	for y: float in [-0.34, 0.34]:
		kit.block(Vector3(0.0, y, -0.040), Vector3(0.82, 0.045, 0.034), 0.004)
	kit.block(Vector3(0.0, 0.0, -0.058), Vector3(0.050, 0.90, 0.034), 0.004)
	kit.use(Stuff.PAINT, Color("3c3a38"), 0.3)
	kit.block(Vector3(0.18, -0.16, -0.045), Vector3(0.14, 0.10, 0.045), 0.006)
	kit.use(Stuff.BRUSHED, SHEET, 0.15, 0.56)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.frame(Kit.rect(0.900, 1.140), Kit.rect(0.846, 1.086), -0.030, 0.030, 3, 0.004)
	kit.pop()
	kit.use(Stuff.PAINT, Color("a4abb8"), 0.1)
	kit.block(Vector3(0.0, 0.0, -0.004), Vector3(0.852, 1.092, 0.010), 0.001, 0.0)
	kit.use(Stuff.MARKS, Color("d8dce8"), 0.2, 0.62)
	for i in 4:
		for j in 6:
			kit.panel_mark("cell", Vector3(-0.3135 + i * 0.209 + (0.004 if i > 1 else -0.004), -0.4500 + j * 0.180 + 0.004 * signf(j - 2.5), 0.0020), Vector3.BACK, Vector2(0.203, 0.174), Vector3.UP, 0.8)
	kit.pop()
	kit.pop()


static func _case(kit: Kit) -> void:
	kit.detail(1.2)
	kit.push(Transform3D(Basis(Vector3.UP, deg_to_rad(12.8)), Vector3(3.440, TOP + 0.010, -1.200)))
	var w := 0.780
	var d := 0.600
	kit.use(Stuff.RUBBER, PLASTIC, 0.45, 0.42)
	kit.loft(Kit.oct(w - 0.07, d - 0.07, 0.05), 0.0, Kit.oct(w - 0.02, d - 0.02, 0.055), 0.040, 2, 0.008)
	kit.loft(Kit.oct(w - 0.02, d - 0.02, 0.055), 0.040, Kit.oct(w, d, 0.06), 0.475, 0, 0.012)
	kit.use(Stuff.RUBBER, BLACK, 0.3)
	kit.prism(Kit.oct(w - 0.03, d - 0.03, 0.05), 0.470, 0.500, 0, 0.003, 0.0)
	kit.use(Stuff.RUBBER, PLASTIC, 0.45, 0.42)
	kit.loft(Kit.oct(w + 0.012, d + 0.012, 0.062), 0.490, Kit.oct(w + 0.012, d + 0.012, 0.062), 0.606, 2, 0.012)
	kit.loft(Kit.oct(w + 0.012, d + 0.012, 0.062), 0.606, Kit.oct(w - 0.08, d - 0.08, 0.05), 0.680, 1, 0.012)
	for side: float in [-1.0, 1.0]:
		for x: float in [-0.255, 0.255]:
			# ribs down the front and back, and hinges or latches between lid and body
			kit.block(Vector3(x, 0.245, (d * 0.5 + 0.003) * side), Vector3(0.105, 0.400, 0.034), 0.010)
			kit.block(Vector3(x, 0.560, (d * 0.5 + 0.010) * side), Vector3(0.105, 0.120, 0.034), 0.010)
			kit.block(Vector3(x, 0.683, d * 0.30 * side), Vector3(0.150, 0.030, 0.130), 0.010)
			kit.block(Vector3(0.0, 0.250, 0.0) + Vector3((w * 0.5 + 0.004) * signf(x), 0.0, 0.150 * side), Vector3(0.030, 0.380, 0.090), 0.009)
		kit.block(Vector3((w * 0.5 - 0.055) * side, 0.040, (d * 0.5 - 0.050)), Vector3(0.150, 0.080, 0.140), 0.016)
		kit.block(Vector3((w * 0.5 - 0.055) * side, 0.040, -(d * 0.5 - 0.050)), Vector3(0.150, 0.080, 0.140), 0.016)
		kit.block(Vector3((w * 0.5 - 0.045) * side, 0.600, (d * 0.5 - 0.040)), Vector3(0.140, 0.090, 0.130), 0.018)
		kit.block(Vector3((w * 0.5 - 0.045) * side, 0.600, -(d * 0.5 - 0.040)), Vector3(0.140, 0.090, 0.130), 0.018)
	kit.use(Stuff.RUBBER, PLASTIC.darkened(0.28), 0.4, 0.42)
	kit.prism(Kit.oct(0.300, 0.300, 0.03), 0.676, 0.692, 1, 0.005)
	kit.block(Vector3(0.0, 0.255, d * 0.5 - 0.004), Vector3(0.330, 0.250, 0.014), 0.008)
	for z: float in [-0.10, 0.10]:
		for x in 5:
			kit.block(Vector3(-0.10 + 0.05 * x, 0.694, z), Vector3(0.026, 0.010, 0.055), 0.003)
	kit.use(Stuff.BRUSHED, SHEET.darkened(0.10), 0.35, 0.56)
	for x: float in [-0.115, 0.115]:
		kit.block(Vector3(x, 0.440, d * 0.5 + 0.018), Vector3(0.088, 0.135, 0.020), 0.005)
		kit.block(Vector3(x, 0.392, d * 0.5 + 0.034), Vector3(0.066, 0.050, 0.016), 0.004)
	kit.use(Stuff.CAST, IRON, 0.3)
	for x: float in [-0.115, 0.115]:
		kit.block(Vector3(x, 0.300, d * 0.5 + 0.012), Vector3(0.040, 0.050, 0.030), 0.005)
	kit.tube(Kit.bend(PackedVector3Array([Vector3(-0.115, 0.310, d * 0.5 + 0.020), Vector3(-0.115, 0.185, d * 0.5 + 0.036), Vector3(0.115, 0.185, d * 0.5 + 0.036), Vector3(0.115, 0.310, d * 0.5 + 0.020)]), 0.035, 5), 0.0125, 9)
	kit.mark("small_b", Vector3(0.0, 0.6935, 0.0), Vector3.UP, 0.19, Vector3.FORWARD, 1.0)
	kit.stain(Vector3(0.2, 0.02, d * 0.5), 0.26, 0.5)
	kit.pop()
	kit.detail()


static func _lining(kit: Kit) -> void:
	# floor
	kit.use(Stuff.RUBBER, Color("8e8b86"), 0.4, 0.45)
	for half: float in [0.0, PI]:
		var points := PackedVector3Array()
		for k in 9:
			var a := k * EACH + half
			points.append(_round(2.92, TOP + 0.016, a))
			if k < 8:
				points.append(_round(2.92, TOP + 0.016, a + EACH * 0.5))
		kit.plane(points, Vector3.UP)
	kit.use(Stuff.PAINT, Color("6f6c67"), 0.12, 0.45)
	for x: float in [-1.45, 0.0, 1.45]:
		var back := -sqrt(2.86 * 2.86 - x * x)
		var front := 2.30 if absf(x) < 1.0 else -back
		kit.block(Vector3(x, TOP + 0.018, (front + back) * 0.5), Vector3(0.046, 0.008, front - back), 0.0, 0.8)
	# walls, and the cloth above them
	for k in SIDES:
		kit.use(Stuff.PAINT, LINING.darkened(kit.rand(0.0, 0.05)), 0.05, 0.45)
		var a0 := (k - 0.5) * EACH
		var a1 := (k + 0.5) * EACH
		_skin(kit, PackedVector3Array([_round(2.90, TOP, a0), _round(2.90, TOP, a1), _round(2.90, 1.44, a1), _round(2.90, 1.44, a0)]), -_out(k * EACH), 0.030)
	for face in _shell(0.085):
		kit.use(Stuff.CANVAS, LINING.darkened(kit.rand(0.0, 0.05)), 0.3)
		_skin(kit, face, -_away(face), 0.030)
	kit.use(Stuff.CANVAS, LINING, 0.3)
	for k in SIDES:
		var a0 := (k - 0.5) * EACH
		var a1 := (k + 0.5) * EACH
		kit.plane(PackedVector3Array([_round(2.36, 2.556, a0), _round(2.36, 2.556, a1), _round(2.52, 2.556, a1), _round(2.52, 2.556, a0)]), Vector3.DOWN)
	var lid := PackedVector3Array()
	for k in 8:
		lid.append(_crown(k, 0.085))
	kit.plane(lid, Vector3.DOWN)
	# the frame that holds it up: eight ribs and three hoops, their tops steep: a level ledge right behind the canvas catches
	# the sun through it
	kit.use(Stuff.PAINT, Color("a39d92"), 0.08, 0.5)
	for k in 8:
		var a := k * EACH * 2.0
		var path := PackedVector3Array([_out(a) * 2.870 + Vector3.UP * TOP, _out(a) * 2.870 + Vector3.UP * 1.38, _head(k * 2, 0.120), _sill(k * 2, 0.130), _knot(k, 0.125), _crown(k, 0.125)])
		if k == 0:
			path = path.slice(2)
		kit.tube(Kit.bend(path, 0.16, 4), 0.022, 9)
		if k > 0:
			kit.drum(path[0], Vector3.UP, 0.058, 0.014, 0.003, 1.0, 14)
	kit.hoop(PackedVector2Array([Vector2(2.852, 1.385), Vector2(2.902, 1.385), Vector2(2.898, 1.510), Vector2(2.852, 1.425)]), SIDES, _angles(2.87, LOCK + 0.04), 0.0)
	kit.push(Transform3D(Basis(Vector3.UP, EACH * 0.5), Vector3.ZERO))
	kit.hoop(PackedVector2Array([Vector2(2.368, 2.545), Vector2(2.424, 2.545), Vector2(2.424, 2.690), Vector2(2.368, 2.590)]), SIDES, _all_round(), 0.0)
	kit.pop()
	kit.hoop(PackedVector2Array([Vector2(2.862, TOP), Vector2(2.915, TOP), Vector2(2.904, 0.290), Vector2(2.870, 0.225)]), SIDES, _angles(2.87, LOCK + 0.04), 0.0)
	# pipes round the wall
	kit.use(Stuff.CAST, Color("c7a565"), 0.3, 0.60)
	for y: float in [0.42, 0.50]:
		for half in 3:
			var path := PackedVector3Array()
			for k in range(1 + half * 5, mini(7 + half * 5, SIDES)):
				var a := (k + 0.5) * EACH
				if absf(angle_difference(a, 0.0)) > 0.45:
					path.append(_round(2.858, y, a))
			kit.tube(Kit.bend(path, 0.10, 2), 0.0165, 8)
	# the lamp hangs just over where the game puts its light
	kit.use(Stuff.PAINT, WHITE, 0.1)
	kit.tube(PackedVector3Array([Vector3(0.0, 3.86, 0.0), Vector3(0.0, 2.52, 0.0)]), 0.013, 10)
	kit.spin(PackedVector2Array([Vector2(0.205, 2.325), Vector2(0.232, 2.330), Vector2(0.232, 2.350), Vector2(0.160, 2.430), Vector2(0.055, 2.470), Vector2(0.040, 2.545), Vector2(0.0, 2.550)]), 0.003, 0.5, 32)
	kit.use(Stuff.MARKS, Color("ffe6c4"))
	# the glass runs on under the rim, or the game's light slips out between them and draws a ring on the dome
	kit.light(1.6, 0.0)
	kit.mark_disc(Vector3(0.0, 2.328, 0.0), Vector3.DOWN, 0.215)
	kit.light(4.6, 0.0)
	kit.mark_disc(Vector3(0.0, 2.3265, 0.0), Vector3.DOWN, 0.188)
	kit.detail(0.8)
	# a breathing set and an extinguisher by the way out
	kit.push(Transform3D(Basis(Vector3.UP, deg_to_rad(45.0) + PI), _round(2.895, 0.88, deg_to_rad(45.0))))
	kit.use(Stuff.PAINT, Color("7c8276"), 0.4)
	kit.block(Vector3(0.0, 0.0, 0.07), Vector3(0.44, 0.54, 0.14), 0.010)
	kit.mark("oxygen", Vector3(0.0, 0.16, 0.1415), Vector3.BACK, 0.22)
	kit.use(Stuff.CAST, IRON, 0.3)
	kit.drum(Vector3(-0.12, -0.08, 0.14), Vector3.BACK, 0.055, 0.020, 0.003, 1.0, 20)
	kit.mark("dial_b", Vector3(-0.12, -0.08, 0.1615), Vector3.BACK, 0.092, Vector3.UP, 0.1, true)
	kit.use(Stuff.RUBBER, BLACK, 0.2)
	kit.tube(Kit.hang(Vector3(0.10, -0.26, 0.07), Vector3(0.0, -0.3, 0.05), Vector3(-0.10, -0.26, 0.07), Vector3(0.0, -0.3, 0.05), 0.05, 12), 0.012, 7)
	kit.pop()
	kit.push(Transform3D(Basis(Vector3.UP, deg_to_rad(-45.0) + PI), _round(2.80, -0.30, deg_to_rad(-45.0))))
	kit.use(Stuff.PAINT, RED, 0.35, 0.6)
	kit.spin(PackedVector2Array([Vector2(0.066, 0.62), Vector2(0.072, 0.635), Vector2(0.072, 1.01), Vector2(0.058, 1.055), Vector2(0.026, 1.08), Vector2(0.0, 1.082)]), 0.004, 0.8, 20)
	kit.use(Stuff.CAST, DARK, 0.3)
	kit.drum(Vector3(0.0, 1.075, 0.0), Vector3.UP, 0.022, 0.06, 0.003, 1.0, 12)
	kit.block(Vector3(0.0, 1.145, 0.03), Vector3(0.024, 0.014, 0.13), 0.003)
	kit.use(Stuff.RUBBER, BLACK, 0.2)
	kit.tube(Kit.hang(Vector3(0.02, 1.10, 0.0), Vector3(0.12, 0.0, 0.02), Vector3(0.085, 0.70, 0.03), Vector3(0.06, 0.12, 0.02), 0.0, 12), 0.011, 7)
	kit.pop()


static func _bunk(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.0, TOP + 0.016, -2.0)))
	kit.use(Stuff.PAINT, Color("a8a49b"), 0.14, 0.50)
	for x: float in [-0.88, 0.88]:
		kit.tube(Kit.bend(PackedVector3Array([Vector3(x, 0.0, -0.36), Vector3(x, 0.72 if x < 0.0 else 0.52, -0.36), Vector3(x, 0.72 if x < 0.0 else 0.52, 0.36), Vector3(x, 0.0, 0.36)]), 0.08, 5), 0.019, 10)
		for z: float in [-0.36, 0.36]:
			kit.drum(Vector3(x, 0.0, z), Vector3.UP, 0.030, 0.012, 0.002, 1.0, 12)
	for z: float in [-0.36, 0.36]:
		kit.block(Vector3(0.0, 0.27, z), Vector3(1.76, 0.060, 0.028), 0.004)
	for k in 7:
		kit.block(Vector3(-0.75 + k * 0.25, 0.285, 0.0), Vector3(0.060, 0.016, 0.70), 0.003)
	kit.use(Stuff.CANVAS, Color("7c8794"), 0.4)
	_cushion(kit, Vector3(0.0, 0.365, 0.0), Vector3(1.72, 0.130, 0.68), 0.012, 5)
	kit.use(Stuff.CANVAS, Color("ece7dc"), 0.3)
	_cushion(kit, Vector3(-0.66, 0.475, 0.0), Vector3(0.34, 0.110, 0.50), 0.030, 9)
	kit.use(Stuff.CANVAS, Color("b5642c"), 0.4)
	_cushion(kit, Vector3(0.36, 0.452, 0.0), Vector3(0.98, 0.050, 0.735), 0.010, 21)
	_cushion(kit, Vector3(-0.09, 0.476, 0.0), Vector3(0.20, 0.050, 0.735), 0.008, 33)
	# a box of belongings under it
	kit.use(Stuff.PAINT, Color("6f7a6a"), 0.3)
	kit.block(Vector3(0.42, 0.115, 0.10), Vector3(0.52, 0.22, 0.40), 0.010)
	kit.use(Stuff.STEEL, STEEL, 0.4)
	for x: float in [0.28, 0.56]:
		kit.block(Vector3(x, 0.175, 0.306), Vector3(0.05, 0.06, 0.016), 0.003)
	kit.pop()


## Something soft: a box of `size` about `at` with rounded sides and a lumpy top.
static func _cushion(kit: Kit, at: Vector3, size: Vector3, lump: float, seed: int) -> void:
	kit._new_shift()
	kit._patch()
	var first := kit._body.verts.size()
	var nx := 18
	var nz := 10
	var spot := func(u: float, v: float) -> Vector3:
		# from the middle of the top out over the edge and down the side
		var x := clampf(u, -1.0, 1.0)
		var z := clampf(v, -1.0, 1.0)
		var edge := maxf(absf(x), absf(z))
		var drop := pow(edge, 7.0)
		var pull := 1.0 - 0.035 * pow(minf(absf(x), absf(z)), 3.0)
		var wave := sin(x * 4.1 + seed) * cos(z * 3.3 + seed * 0.7) * 0.5 + sin(x * 9.0 - z * 6.0 + seed * 1.9) * 0.28
		return at + Vector3(x * size.x * 0.5 * pull, size.y * (0.5 - drop * 1.0) + lump * wave * (1.0 - drop), z * size.z * 0.5 * pull)
	for j in nz + 1:
		for i in nx + 1:
			var u := (2.0 * i / nx - 1.0)
			var v := (2.0 * j / nz - 1.0)
			u = signf(u) * pow(absf(u), 0.72)
			v = signf(v) * pow(absf(v), 0.72)
			var p: Vector3 = spot.call(u, v)
			var du: Vector3 = (spot.call(minf(u + 0.02, 1.0), v) as Vector3) - (spot.call(maxf(u - 0.02, -1.0), v) as Vector3)
			var dv: Vector3 = (spot.call(u, minf(v + 0.02, 1.0)) as Vector3) - (spot.call(u, maxf(v - 0.02, -1.0)) as Vector3)
			var normal := dv.cross(du).normalized()
			if normal.y < 0.0:
				normal = -normal
			var uv := Vector2(p.x + signf(u) * (at.y - p.y) * pow(absf(u), 9.0), p.z + signf(v) * (at.y - p.y) * pow(absf(v), 9.0))
			kit._corner(p, normal, uv + kit._shift, uv)
	for j in nz:
		for i in nx:
			var q := first + j * (nx + 1) + i
			kit._quad(q, q + 1, q + nx + 2, q + nx + 1, Vector3.UP + (kit._body.normals[q] + kit._body.normals[q + nx + 2]))


static func _desk(kit: Kit) -> void:
	# against the wall on the left as one comes in, looking at the middle of the room
	kit.push(Transform3D(Basis(Vector3.UP, deg_to_rad(68.0)), Vector3(-2.12, TOP + 0.016, -0.86)))
	kit.use(Stuff.PAINT, WHITE.darkened(0.05), 0.16, 0.52)
	for x: float in [-0.46, 0.46]:
		kit.block(Vector3(x, 0.36, -0.02), Vector3(0.10, 0.72, 0.46), 0.008)
	kit.block(Vector3(0.24, 0.50, -0.02), Vector3(0.36, 0.40, 0.44), 0.008)
	kit.use(Stuff.STEEL, Color("a9a6a0"), 0.3, 0.55)
	for y: float in [0.40, 0.58]:
		kit.block(Vector3(0.24, y, 0.206), Vector3(0.32, 0.155, 0.012), 0.004)
		kit.block(Vector3(0.24, y + 0.035, 0.222), Vector3(0.12, 0.014, 0.020), 0.003)
	kit.use(Stuff.PAINT, Color("8f8678"), 0.2)
	kit.block(Vector3(0.0, 0.735, 0.0), Vector3(1.10, 0.034, 0.54), 0.007)
	kit.use(Stuff.PAINT, Color("43423f"), 0.35)
	for q: Array in [[-0.235, 1.06, 0.12, "screen_a"], [0.245, 1.06, -0.12, "screen_b"]]:
		kit.push(Transform3D(Basis(Vector3.UP, float(q[2])) * Basis(Vector3.RIGHT, -0.12), Vector3(q[0], q[1], -0.13)))
		kit.use(Stuff.PAINT, Color("43423f"), 0.35)
		kit.block(Vector3(0.0, 0.0, -0.022), Vector3(0.455, 0.350, 0.044), 0.007)
		kit.block(Vector3(0.0, -0.10, -0.075), Vector3(0.10, 0.28, 0.060), 0.005)
		kit.use(Stuff.MARKS, Color.WHITE)
		kit.light(1.5, 0.05)
		kit.panel_mark(q[3], Vector3(0.0, 0.005, 0.0012), Vector3.BACK, Vector2(0.415, 0.311))
		kit.pop()
	# keys, a mug and a lamp arm
	kit.use(Stuff.RUBBER, Color("3b3936"), 0.2)
	kit.block(Vector3(-0.06, 0.762, 0.13), Vector3(0.42, 0.018, 0.15), 0.004)
	kit.use(Stuff.RUBBER, Color("8a867c"), 0.1)
	kit.small()
	for row in 4:
		for key in 12:
			kit.block(Vector3(-0.245 + key * 0.0335, 0.776, 0.082 + row * 0.032), Vector3(0.026, 0.010, 0.025), 0.002, 0.0, Basis.IDENTITY, [Vector3.DOWN])
	kit.end_small()
	kit.use(Stuff.PAINT, Color("d8d3c8"), 0.4, 0.7)
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.42, 0.752, 0.12)))
	kit.spin(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.040, 0.004), Vector2(0.042, 0.090), Vector2(0.038, 0.092), Vector2(0.036, 0.086), Vector2(0.034, 0.012), Vector2(0.0, 0.010)]), 0.002, 0.6, 18)
	kit.pop()
	kit.pop()


static func _store(kit: Kit) -> void:
	# crates by the right-hand wall
	for q: Array in [[Vector3(1.92, 0.0, -1.28), 0.62, Vector3(0.62, 0.42, 0.50), ORANGE], [Vector3(1.95, 0.42, -1.25), 0.55, Vector3(0.50, 0.30, 0.42), Color("8f9186")], [Vector3(2.34, 0.0, -0.56), 1.38, Vector3(0.56, 0.46, 0.44), Color("77796c")]]:
		var size: Vector3 = q[2]
		kit.push(Transform3D(Basis(Vector3.UP, -float(q[1]) * PI * 0.5), (q[0] as Vector3) + Vector3.UP * (TOP + 0.016)))
		kit.use(Stuff.PAINT, q[3], 0.32, 0.46)
		kit.block(Vector3(0.0, size.y * 0.40, 0.0), Vector3(size.x, size.y * 0.80, size.z), 0.010)
		kit.block(Vector3(0.0, size.y * 0.905, 0.0), Vector3(size.x + 0.016, size.y * 0.17, size.z + 0.016), 0.010)
		kit.use(Stuff.STEEL, STEEL, 0.4)
		for x: float in [-0.28, 0.28]:
			kit.block(Vector3(size.x * x, size.y * 0.80, size.z * 0.5 + 0.014), Vector3(0.050, 0.095, 0.018), 0.004)
		for x: float in [-1.0, 1.0]:
			kit.block(Vector3((size.x * 0.5 - 0.02) * x, size.y * 0.40, size.z * 0.5 + 0.003), Vector3(0.040, size.y * 0.78, 0.008), 0.002)
		kit.mark("code" if size.x < 0.6 else "small_b", Vector3(0.0, size.y * 0.42, size.z * 0.5 + 0.0015), Vector3.BACK, 0.18)
		kit.pop()
	# a shelf over them
	kit.push(Transform3D(Basis(Vector3.UP, deg_to_rad(-62.0)), Vector3(2.18, 1.42, -1.16)))
	kit.use(Stuff.PAINT, Color("a8a49b"), 0.14)
	kit.block(Vector3.ZERO, Vector3(0.94, 0.022, 0.26), 0.004)
	for x: float in [-0.36, 0.36]:
		kit.block(Vector3(x, -0.075, -0.06), Vector3(0.024, 0.14, 0.16), 0.004)
	for q: Array in [[-0.34, 0.052, 0.20, Color("c9c4b6")], [-0.22, 0.045, 0.15, Color("7a8a5e")], [-0.10, 0.052, 0.18, Color("b46a35")], [0.30, 0.060, 0.13, Color("c9c4b6")]]:
		kit.use(Stuff.PAINT, q[3], 0.35, 0.6)
		kit.drum(Vector3(q[0], 0.011, 0.0), Vector3.UP, q[1], q[2], 0.005, 0.8, 18)
	kit.use(Stuff.PAINT, Color("6c7785"), 0.4)
	kit.block(Vector3(0.11, 0.085, 0.0), Vector3(0.20, 0.145, 0.17), 0.007)
	kit.pop()
