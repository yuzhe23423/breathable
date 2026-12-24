extends RefCounted
## The greenhouse: two rows of lettuce in a zinc trough, let into an orange base with cream plates along its sides. Five hoops hold a
## vault of clear glass over it, with a door between two posts at one end and a fan in the glass of the other.
## Measured off the approved picture; the picture doesn't show the far end from outside, so its plates repeat those of the sides.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1536

const ORANGE := Color("b34a08")
const CREAM := Color("e3dccd")
const ZINC := Color("e9edf0")
const GROOVE := Color("1d130d")
const RUST := Color("8d4f2c")
const SCREW := Color("a9a297")
## What is left of white light that has come through one pane.
const GLASS := Color("dbeff7")
const GLASS_EDGE := Color("2b6f93")
const RUBBER := Color("26282a")
const DOOR := Color("5a5b5a")
const CAST := Color("6a7076")
const BLADE := Color("5f6467")
const SOIL := Color("cfc6bf")

## The base: half its length, half its width, how far its corner blocks reach along it and across it, the height of its plinth and of
## its top.
const LONG := 2.800
const WIDE := 1.061
const BLOCK := Vector2(0.320, 0.229)
const PLINTH := 0.103
const TOP := 0.618
## Where the walls standing on the plinth begin: just inside its top.
const FOOT := PLINTH - 0.002
## The slope at the door end of the long sides: the height it starts at and how far it runs. The far blocks' own: height and run.
const NOSE := Vector2(0.410, 0.241)
const TAIL := Vector2(0.545, 0.121)
## Where the long sides stop and the far blocks begin.
const SEAM := 2.4775
## The sill under the door: its front, and its top, which is the floor inside too.
const SILL := Vector2(2.781, 0.306)
## The pockets in the long sides: where each begins and ends, their lowest and highest edge, their cut corners and how deep they are.
const POCKETS: Array[Vector2] = [Vector2(-2.465, -0.975), Vector2(-0.820, 0.670), Vector2(0.825, 2.315)]
const POCKET := Vector2(0.112, 0.588)
const POCKET_CUT := 0.080
const POCKET_DEEP := 0.020
## How far their walls lean in on the way: enough to be seen as an edge from across the yard.
const POCKET_LEAN := 0.016
const SPLIT := 0.350
## The plates in them stop this far from their edges.
const ROUND := 0.0185
## The ledge inside the glass ends here, and the trough inside that: half its width, its near and far end, the height and width of its rim.
const LEDGE := 0.775
const TROUGH := Vector3(0.654, -1.888, 2.219)
const RIM := Vector2(0.679, 0.066)
const EARTH := 0.592
## The hoops: the first one's place, the step to the next, half the distance between their feet, the height their arch starts at, their
## thickness.
const HOOPS := 5
const HOOP_FIRST := -2.412
const HOOP_STEP := 1.084
const HOOP := Vector3(0.894, 1.220, 0.065)
## The glass vault inside them: half its width and how high its arch rises.
const VAULT := Vector2(0.848, 0.830)
const VAULT_STEPS := 24
## The pane at the far end, and its outline from the middle of its top down to the base.
const PANE := 2.690
const PANE_RIM: Array[Vector2] = [Vector2(0.0, 2.050), Vector2(0.300, 2.050), Vector2(0.580, 2.030), Vector2(0.765, 1.830), Vector2(0.925, 1.380), Vector2(0.935, 0.604)]
## The door's frame: its front, half its width, its lowest and highest edge, its cut corners; the same of the leaf in it.
const FRAME := 2.666
const FRAME_HALF := 0.565
const FRAME_HIGH := Vector2(0.306, 1.510)
const FRAME_CUT := 0.158
const LEAF := 2.634
const LEAF_HALF := 0.462
const LEAF_HIGH := Vector2(0.392, 1.412)
const LEAF_CUT := 0.132
const WINDOW := Rect2(-0.170, 0.868, 0.316, 0.306)
## The posts beside it: how far along and across they stand, their radius and their top.
const POST := Vector2(-2.609, 0.735)
const POST_R := 0.105
const POST_TOP := 1.512
## The fan in the far pane: the middle of its housing (z, y), its radius, that of its bore and how far it stands into the vault.
const FAN := Vector2(0.300, 1.420)
const FAN_R := 0.468
const BORE := 0.398
const FAN_DEEP := 0.190
## The rows of lettuce: how many in each, where the first stands, the step to the next and how far the rows are from the middle.
const PLANTS := 11
const PLANT_FIRST := -1.640
const PLANT_STEP := 0.362
const PLANT_ROW := 0.265
const LEAVES := 11


static func build(kit: Kit) -> void:
	kit.neat = true
	_base(kit)
	_well(kit)
	_trough(kit)
	_hoops(kit)
	_glass(kit)
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO))
	_door(kit)
	kit.pop()
	_posts(kit)
	_fan(kit)
	_plants(kit)
	_under(kit)


# --- shapes ---

# Puts what is added next on end: ground plans become (across, minus height), and heights run out along z.
static func _stand(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))


# An outline (across, height) as the ground plan of something put on end.
static func _plan(outline: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in outline:
		out.append(Vector2(q.x, -q.y))
	return out


# The box from `low` to `high` with its corners cut by `c`, from its lower left corner's end on the bottom edge on, against the clock.
static func _cut_box(low: Vector2, high: Vector2, c: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(low.x + c, low.y), Vector2(high.x - c, low.y), Vector2(high.x, low.y + c), Vector2(high.x, high.y - c), Vector2(high.x - c, high.y), Vector2(low.x + c, high.y),
		Vector2(low.x, high.y - c), Vector2(low.x, low.y + c)])


# The part of `rim` (against the clock) above the height `level`, from its right side over the top to its left, with the two corners where
# it crosses that height; `below` gives the part under it, from left to right.
static func _half(rim: PackedVector2Array, level: float, below := false) -> PackedVector2Array:
	var n := rim.size()
	var side := -1.0 if below else 1.0
	for k in n:
		var a := rim[k]
		var b := rim[(k + 1) % n]
		if (a.y - level) * side < 0.0 and (b.y - level) * side >= 0.0:
			var out := PackedVector2Array([a.lerp(b, (level - a.y) / (b.y - a.y))])
			for j in n:
				var p := rim[(k + 1 + j) % n]
				if (p.y - level) * side < 0.0:
					var q := rim[(k + j) % n]
					out.append(q.lerp(p, (level - q.y) / (p.y - q.y)))
					return out
				out.append(p)
	return PackedVector2Array()


# A slab standing on end between `back` and `front` (z), its plan `outline` (x, y, against the clock, no corner turning inward). Its front has
# `pockets` in it, `deep` metres, all crossing the height `split`, the leftmost first; their walls lean in by `lean`. With a `foot` it is one of
# the base's walls: nothing sees its back, nor its side down there.
static func _slab(kit: Kit, outline: PackedVector2Array, pockets: Array[PackedVector2Array], split: float, deep: float, back: float, front: float, lip: float, worn: float, lean := 0.008, foot := -INF) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var above := _half(outline, split)
	var under := _half(outline, split, true)
	var whole := under.duplicate()
	whole.append_array(above.slice(1, above.size() - 1))
	for k in pockets.size():
		var hole := _half(pockets[k], split)
		hole.reverse()
		above.append_array(hole)
	for k in range(pockets.size() - 1, -1, -1):
		var hole := _half(pockets[k], split, true)
		hole.reverse()
		under.append_array(hole)
	for flat: PackedVector2Array in [above, under]:
		for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(flat):
			var face := PackedVector3Array()
			for q in piece:
				face.append(Vector3(q.x, q.y, front))
			faces.append(face)
			outs.append(Vector3.BACK)
	var shut := PackedVector3Array()
	for k in whole.size():
		var a := whole[k]
		var b := whole[(k + 1) % whole.size()]
		shut.append(Vector3(a.x, a.y, back))
		if maxf(a.y, b.y) < foot + 0.001:
			continue
		faces.append(PackedVector3Array([Vector3(a.x, a.y, back), Vector3(b.x, b.y, back), Vector3(b.x, b.y, front), Vector3(a.x, a.y, front)]))
		outs.append(Vector3(b.y - a.y, a.x - b.x, 0.0))
	if foot == -INF:
		faces.append(shut)
		outs.append(Vector3.FORWARD)
	for pocket in pockets:
		var rim := _half(pocket, split, true)
		var over := _half(pocket, split)
		rim.append_array(over.slice(1, over.size() - 1))
		var low := Kit.inset(rim, lean)
		var bed := PackedVector3Array()
		for k in rim.size():
			var n := (k + 1) % rim.size()
			faces.append(PackedVector3Array([Vector3(rim[k].x, rim[k].y, front), Vector3(rim[n].x, rim[n].y, front), Vector3(low[n].x, low[n].y, front - deep), Vector3(low[k].x, low[k].y, front - deep)]))
			outs.append(Vector3(rim[k].y - rim[n].y, rim[n].x - rim[k].x, 0.02))
			bed.append(Vector3(low[k].x, low[k].y, front - deep))
		faces.append(bed)
		outs.append(Vector3.BACK)
	kit.solid(faces, lip, worn, outs)


# Chips the edge from `a` to `b`: a fine broken line along it, and a few larger flakes.
static func _chip(kit: Kit, a: Vector3, b: Vector3, out: Vector3, power: float, reach: float, flakes := 2.2) -> void:
	kit.scuff(a, b, out, power, reach)
	for k in ceili(a.distance_to(b) * flakes):
		var at := a.lerp(b, kit.rand(0.02, 0.98))
		kit.rub(at, at.lerp(b, kit.rand(0.0, 0.045)), out, kit.rand(0.010, 0.022), kit.rand(0.95, 1.5))


# --- what it is made of ---

static func _orange(kit: Kit, wear := 0.80) -> void:
	kit.use(Stuff.SPECKLED, ORANGE, wear, 0.42)
	kit.clean(0.40)


static func _cream(kit: Kit) -> void:
	kit.use(Stuff.COATED, CREAM, 0.80, 0.42)
	kit.clean(0.16)


static func _zinc(kit: Kit, darker := 0.0) -> void:
	kit.use(Stuff.BRUSHED, ZINC.darkened(darker), 0.06, 0.44)
	kit.clean(0.20)


# --- the base ---

static func _base(kit: Kit) -> void:
	var inner := WIDE - BLOCK.y
	var outline := PackedVector2Array([Vector2(-LONG, -WIDE), Vector2(LONG, -WIDE), Vector2(LONG, -inner), Vector2(SILL.x, -inner), Vector2(SILL.x, inner), Vector2(LONG, inner), Vector2(LONG, WIDE), Vector2(-LONG, WIDE),
		Vector2(-LONG, inner), Vector2(-SILL.x, inner), Vector2(-SILL.x, -inner), Vector2(-LONG, -inner)])
	_plinth(kit, Kit.inset(outline, -0.006))
	for k in outline.size():
		var a := outline[k]
		var b := outline[(k + 1) % outline.size()]
		var out := Vector3(a.y - b.y, 0.0, b.x - a.x).normalized()
		out *= 1.0 if Geometry2D.is_point_in_polygon((a + b) * 0.5 - Vector2(out.x, out.z) * 0.01, outline) else -1.0
		kit.line(Vector3(a.x, PLINTH + 0.0045, a.y), Vector3(b.x, PLINTH + 0.0045, b.y), out, Color(GROOVE, 0.92), 0.0085, 0.45, 0.030)
	for side: float in [1.0, -1.0]:
		kit.push(Transform3D(Basis.IDENTITY if side > 0.0 else Basis(Vector3.UP, PI), Vector3.ZERO))
		_long_side(kit, side)
		kit.pop()
		_far_block(kit, side)
	kit.push(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
	_far_wall(kit, inner)
	kit.pop()
	_sill(kit, inner)


# The plinth's outer face, its upper edge taken off, and as much of its top as stands out from under the walls.
static func _plinth(kit: Kit, outline: PackedVector2Array) -> void:
	var plan := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(plan):
		plan.reverse()
	var top := PLINTH
	var rows: Array[Array] = [[plan, 0.0], [plan, top - 0.005], [Kit.inset(plan, 0.005), top], [Kit.inset(plan, 0.014), top]]
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for r in rows.size() - 1:
		var low: PackedVector2Array = rows[r][0]
		var high: PackedVector2Array = rows[r + 1][0]
		var from: float = rows[r][1]
		var to: float = rows[r + 1][1]
		for k in plan.size():
			var n := (k + 1) % plan.size()
			faces.append(PackedVector3Array([Vector3(low[k].x, from, low[k].y), Vector3(low[n].x, from, low[n].y), Vector3(high[n].x, to, high[n].y), Vector3(high[k].x, to, high[k].y)]))
			var out := Vector2(plan[n].y - plan[k].y, plan[k].x - plan[n].x).normalized() * (1.0 if r < 2 else 0.0)
			outs.append(Vector3(out.x, float(r), out.y))
	_orange(kit)
	kit.solid(faces, 0.004, 0.0, outs)
	for k in plan.size():
		var n := (k + 1) % plan.size()
		var out := Vector3(plan[n].y - plan[k].y, 0.0, plan[k].x - plan[n].x).normalized()
		var a := Vector3(plan[k].x, top - 0.003, plan[k].y)
		var b := Vector3(plan[n].x, top - 0.003, plan[n].y)
		_chip(kit, a, b, out + Vector3.UP, 0.80, 0.010, 1.6)
		kit.stain_along(Vector3(a.x, 0.0, a.z), Vector3(b.x, 0.0, b.z), 0.050, 0.62)


# One long side with the slope at its door end, seen from outside; `side` 1 is the +z one, whose door end is on the left.
static func _long_side(kit: Kit, side: float) -> void:
	var foot := FOOT
	var outline := PackedVector2Array([Vector2(-LONG, foot), Vector2(SEAM, foot), Vector2(SEAM, TOP), Vector2(-LONG + NOSE.y, TOP), Vector2(-LONG, NOSE.x)])
	var pockets: Array[PackedVector2Array] = []
	for at in POCKETS:
		pockets.append(_cut_box(Vector2(at.x, POCKET.x), Vector2(at.y, POCKET.y), POCKET_CUT))
	if side < 0.0:
		outline = _mirrored(outline)
		for k in pockets.size():
			pockets[k] = _mirrored(pockets[k])
		pockets.reverse()
	_orange(kit)
	_slab(kit, outline, pockets, SPLIT, POCKET_DEEP, WIDE - BLOCK.y, WIDE, 0.007, 0.0, POCKET_LEAN, foot)
	var inside := PackedVector3Array()
	for q: Vector2 in [Vector2(-2.300, foot), Vector2(-2.300, TOP), Vector2(-LONG + NOSE.y, TOP), Vector2(-LONG, NOSE.x), Vector2(-LONG, foot)]:
		inside.append(Vector3(q.x * side, q.y, WIDE - BLOCK.y))
	kit.plane(inside, Vector3.FORWARD)
	for k in outline.size():
		var a := outline[k]
		var b := outline[(k + 1) % outline.size()]
		if is_equal_approx(a.y, foot) and is_equal_approx(b.y, foot):
			kit.stain_along(Vector3(a.x, foot, WIDE), Vector3(b.x, foot, WIDE), 0.055, 0.62)
			continue
		var over := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
		_chip(kit, Vector3(a.x, a.y, WIDE), Vector3(b.x, b.y, WIDE), over + Vector3.BACK, 0.86, 0.012)
		if absf(b.x - a.x) < 1.0:
			_chip(kit, Vector3(a.x, a.y, WIDE - BLOCK.y), Vector3(b.x, b.y, WIDE - BLOCK.y), over + Vector3.FORWARD, 0.80, 0.011)
	var nose := -side * (LONG - NOSE.y)
	for line: Array in [[Vector3(nose, TOP, WIDE), Vector3(nose, TOP, WIDE - BLOCK.y), Vector3(-side, 1.0, 0.0)], [Vector3(-side * LONG, NOSE.x, WIDE), Vector3(-side * LONG, NOSE.x, WIDE - BLOCK.y), Vector3(-side, 1.0, 0.0)]]:
		_chip(kit, line[0], line[1], line[2], 0.90, 0.014, 5.0)
		kit.rub(line[0], line[0], line[2], 0.034, 1.35)
	for pocket in pockets:
		_plates(kit, pocket, WIDE)


static func _mirrored(outline: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(outline.size() - 1, -1, -1):
		out.append(Vector2(-outline[k].x, outline[k].y))
	return out


# The two cream plates in `pocket`, whose face is at `front`: a dark line where they meet, and a screw in each of their outer corners.
static func _plates(kit: Kit, pocket: PackedVector2Array, front: float) -> void:
	var face := front - 0.004
	var bed := front - POCKET_DEEP
	var whole := Kit.inset(pocket, ROUND)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for q in whole:
		low = low.min(q)
		high = high.max(q)
	var mid := (low.x + high.x) * 0.5
	kit.line(Vector3(mid, low.y, face), Vector3(mid, high.y, face), Vector3.BACK, Color(GROOVE, 0.90), 0.0060, 0.40, 0.020)
	for s: float in [-1.0, 1.0]:
		var plan := PackedVector2Array()
		for k in whole.size():
			var a := whole[k]
			var b := whole[(k + 1) % whole.size()]
			if (a.x - mid) * s > 0.0:
				plan.append(a)
			if (a.x - mid) * (b.x - mid) < 0.0:
				plan.append(Vector2(mid, a.y))
		_cream(kit)
		_stand(kit)
		kit.prism(_plan(plan), bed + 0.002, face, 1, 0.005, 0.0)
		kit.pop()
		for k in plan.size():
			var a := plan[k]
			var b := plan[(k + 1) % plan.size()]
			var out := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
			_chip(kit, Vector3(a.x, a.y, face), Vector3(b.x, b.y, face), out + Vector3.BACK, 0.66, 0.0085, 1.6)
		var outer := high.x if s > 0.0 else low.x
		for y: float in [low.y + 0.052, high.y - 0.052]:
			var at := Vector3(outer - s * 0.052, y, face)
			kit.flush_screw(at, Vector3.BACK, 0.0200, SCREW.darkened(kit.rand(0.0, 0.12)), Vector3(0.88, 0.52, 0.30), 0.5)
			kit.stain(at, 0.050, 0.46)
			if kit.rand(0.0, 1.0) < 0.6:
				kit.drip(at, at, kit.rand(0.05, 0.12), 0.010, 0.40)
	# powder blown into the fold under them
	kit.stain_along(Vector3(low.x + 0.05, low.y - 0.004, face), Vector3(high.x - 0.05, low.y - 0.004, face), 0.040, 0.52)


# The block at the far end of the side `side`, a dark seam where it meets it.
static func _far_block(kit: Kit, side: float) -> void:
	var foot := FOOT
	var from := (WIDE - BLOCK.y) * side
	var to := WIDE * side
	kit.joints([PackedVector3Array([Vector3(SEAM, foot + 0.008, to), Vector3(SEAM, TOP, to)])], Vector3.BACK * side, Color(GROOVE, 0.92), 0.0105)
	kit.joints([PackedVector3Array([Vector3(SEAM, TOP, to), Vector3(SEAM, TOP, from)])], Vector3.UP, Color(GROOVE, 0.92), 0.0105)
	_orange(kit)
	var outline := PackedVector2Array([Vector2(SEAM, foot), Vector2(LONG, foot), Vector2(LONG, TAIL.x), Vector2(LONG - TAIL.y, TOP), Vector2(SEAM, TOP)])
	_stand(kit)
	kit.prism(_plan(outline), minf(from, to), maxf(from, to), 3, 0.007, 0.0)
	kit.pop()
	for k in range(1, outline.size()):
		var a := outline[k]
		var b := outline[(k + 1) % outline.size()]
		var over := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
		_chip(kit, Vector3(a.x, a.y, to), Vector3(b.x, b.y, to), over + Vector3.BACK * side, 0.88, 0.012, 3.0)
	for q: Vector2 in [outline[2], outline[3]]:
		_chip(kit, Vector3(q.x, q.y, from), Vector3(q.x, q.y, to), Vector3(1.0, 1.0, 0.0), 0.90, 0.014, 6.0)
	kit.rub(Vector3(SEAM + 0.06, TOP, to), Vector3(SEAM + 0.13, TOP, to), Vector3(0.0, 1.0, side), 0.022, 1.45)
	kit.stain_along(Vector3(SEAM, foot, to), Vector3(LONG, foot, to), 0.055, 0.70)
	kit.stain_along(Vector3(LONG, foot, from), Vector3(LONG, foot, to), 0.060, 0.75)


# The wall between the far blocks, seen from outside, with plates of its own.
static func _far_wall(kit: Kit, inner: float) -> void:
	var foot := FOOT
	var pocket := _cut_box(Vector2(-0.690, POCKET.x), Vector2(0.690, POCKET.y - 0.012), POCKET_CUT)
	_orange(kit)
	_slab(kit, PackedVector2Array([Vector2(-inner, foot), Vector2(inner, foot), Vector2(inner, TOP), Vector2(-inner, TOP)]), [pocket], SPLIT, POCKET_DEEP, 2.500, SILL.x, 0.007, 0.0, POCKET_LEAN, foot)
	_chip(kit, Vector3(-inner, TOP, SILL.x), Vector3(inner, TOP, SILL.x), Vector3(0.0, 1.0, 1.0), 0.86, 0.012)
	kit.stain_along(Vector3(-inner, foot, SILL.x), Vector3(inner, foot, SILL.x), 0.055, 0.60)
	for s: float in [-1.0, 1.0]:
		kit.stain_along(Vector3(s * inner, foot, SILL.x), Vector3(s * inner, TOP, SILL.x), 0.035, 0.55)
	_plates(kit, pocket, SILL.x)


# The step under the door, whose top runs on under the glass.
static func _sill(kit: Kit, inner: float) -> void:
	var foot := FOOT
	_orange(kit)
	kit.block(Vector3(-(SILL.x + 2.300) * 0.5, (foot + SILL.y) * 0.5, 0.0), Vector3(SILL.x - 2.300, SILL.y - foot, inner * 2.0 - 0.004), 0.008, 0.0, Basis.IDENTITY, [Vector3.DOWN, Vector3.RIGHT])
	var a := Vector3(-SILL.x, SILL.y, -inner)
	var b := Vector3(-SILL.x, SILL.y, inner)
	_chip(kit, a, b, Vector3(-1.0, 1.0, 0.0), 0.96, 0.014, 3.4)
	kit.stain_along(a + Vector3(0.12, 0.0, 0.05), b + Vector3(0.12, 0.0, -0.05), 0.120, 0.72)
	kit.stain_along(Vector3(-FRAME, SILL.y, -FRAME_HALF), Vector3(-FRAME, SILL.y, FRAME_HALF), 0.110, 1.0)
	kit.stain_along(Vector3(-SILL.x, foot, -inner), Vector3(-SILL.x, foot, inner), 0.045, 0.70)
	for s: float in [-1.0, 1.0]:
		kit.soot(Vector3(-SILL.x + 0.03, SILL.y, s * inner), Vector3(-2.52, SILL.y, s * inner), 0.110, 0.55, 0.6)
		kit.stain_along(Vector3(-SILL.x, SILL.y, s * inner), Vector3(-2.45, SILL.y, s * inner), 0.150, 1.0)
		kit.stain(Vector3(-SILL.x, foot + 0.02, s * (inner - 0.04)), 0.200, 0.95)
		kit.stain(Vector3(-SILL.x, SILL.y, s * (inner - 0.02)), 0.120, 0.90)
		kit.stain_along(Vector3(-SILL.x, foot, s * inner), Vector3(-SILL.x, SILL.y, s * inner), 0.070, 0.85)


# --- inside ---

# The ledges along the glass, and the zinc lining of the well between them.
static func _well(kit: Kit) -> void:
	var from := -2.440
	var to := 2.500
	for s: float in [-1.0, 1.0]:
		_orange(kit, 0.5)
		kit.block(Vector3((from + SEAM) * 0.5, TOP - 0.110, s * (LEDGE + WIDE - BLOCK.y) * 0.5), Vector3(SEAM - from, 0.220, WIDE - BLOCK.y - LEDGE), 0.004, 0.0, Basis.IDENTITY, [Vector3.DOWN])
		kit.block(Vector3((SEAM + to) * 0.5, TOP - 0.110, s * (LEDGE + WIDE - BLOCK.y) * 0.5), Vector3(to - SEAM, 0.220, WIDE - BLOCK.y - LEDGE), 0.002, 0.0, Basis.IDENTITY, [Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT])
		kit.stain_along(Vector3(from, TOP, s * (LEDGE + 0.030)), Vector3(to, TOP, s * (LEDGE + 0.030)), 0.080, 0.55)
		for k in 9:
			var x := kit.rand(from, to)
			kit.stain_along(Vector3(x, TOP, s * (LEDGE + 0.045)), Vector3(x + kit.rand(0.05, 0.3), TOP, s * (LEDGE + 0.060)), kit.rand(0.07, 0.13), kit.rand(0.65, 1.0))
		_zinc(kit, 0.14)
		kit.plane(PackedVector3Array([Vector3(from, SILL.y, s * (LEDGE - 0.003)), Vector3(to, SILL.y, s * (LEDGE - 0.003)), Vector3(to, TOP - 0.004, s * (LEDGE - 0.003)), Vector3(from, TOP - 0.004, s * (LEDGE - 0.003))]), Vector3.FORWARD * s)
		# the lining's turned edge
		_zinc(kit)
		kit.fine(0.0040)
		kit.block(Vector3((from + to) * 0.5, TOP - 0.004, s * (LEDGE - 0.007)), Vector3(to - from, 0.012, 0.016), 0.003, 0.0)
		kit.far_off()
		kit.end_fine()
	_zinc(kit, 0.14)
	kit.plane(PackedVector3Array([Vector3(to - 0.003, SILL.y, -LEDGE), Vector3(to - 0.003, SILL.y, LEDGE), Vector3(to - 0.003, TOP - 0.004, LEDGE), Vector3(to - 0.003, TOP - 0.004, -LEDGE)]), Vector3.LEFT)
	kit.detail(0.4)
	kit.plane(PackedVector3Array([Vector3(-2.300, SILL.y - 0.002, -LEDGE), Vector3(to, SILL.y - 0.002, -LEDGE), Vector3(to, SILL.y - 0.002, LEDGE), Vector3(-2.300, SILL.y - 0.002, LEDGE)]), Vector3.UP)
	kit.detail(1.0)
	_zinc(kit)
	kit.block(Vector3(to - 0.007, TOP - 0.004, 0.0), Vector3(0.016, 0.012, LEDGE * 2.0 - 0.03), 0.003, 0.0)
	kit.stain_along(Vector3(to, SILL.y, -LEDGE), Vector3(to, SILL.y, LEDGE), 0.10, 0.45)


static func _trough(kit: Kit) -> void:
	var outer := PackedVector2Array([Vector2(TROUGH.y, -TROUGH.x), Vector2(TROUGH.z, -TROUGH.x), Vector2(TROUGH.z, TROUGH.x), Vector2(TROUGH.y, TROUGH.x)])
	var inner := Kit.inset(outer, RIM.y)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in 4:
		var n := (k + 1) % 4
		var a := Vector3(outer[k].x, RIM.x, outer[k].y)
		var b := Vector3(outer[n].x, RIM.x, outer[n].y)
		var c := Vector3(inner[n].x, RIM.x, inner[n].y)
		var d := Vector3(inner[k].x, RIM.x, inner[k].y)
		var out := ((a + b) - (c + d)).normalized()
		faces.append_array([PackedVector3Array([a, b, c, d]), PackedVector3Array([a, b, b + Vector3.DOWN * (RIM.x - SILL.y), a + Vector3.DOWN * (RIM.x - SILL.y)]), PackedVector3Array([d, c, c + Vector3.DOWN * 0.13, d + Vector3.DOWN * 0.13])])
		outs.append_array([Vector3.UP, out, -out])
	_zinc(kit)
	kit.solid(faces, 0.006, 0.0, outs)
	# the mitres of its rim, the folds down its corners and a gusset over each
	for k in 4:
		var a := outer[k]
		var b := inner[k]
		var out := (a - b).normalized()
		kit.line(Vector3(a.x, RIM.x, a.y), Vector3(b.x, RIM.x, b.y), Vector3.UP, Color("4b5358"), 0.0035, 0.25, 0.012)
		var way := Vector2(signf(out.x), signf(out.y))
		_zinc(kit, 0.42)
		kit.block(Vector3(b.x + way.x * 0.012, RIM.x + 0.0012, b.y + way.y * 0.012), Vector3(0.078, 0.004, 0.078), 0.002, 0.0)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var x := lerpf(TROUGH.y + 0.3, TROUGH.z - 0.3, k / 4.0) + kit.rand(-0.1, 0.1)
			kit.soot(Vector3(x, SILL.y + 0.02, s * TROUGH.x), Vector3(x + kit.rand(0.1, 0.4), SILL.y + 0.02, s * TROUGH.x), kit.rand(0.12, 0.26), 0.45, 1.0)
		kit.stain_along(Vector3(inner[0].x, RIM.x, s * inner[2].y), Vector3(inner[1].x, RIM.x, s * inner[2].y), 0.030, 0.40)
	kit.use(Stuff.SOIL, SOIL, 0.0, 0.40)
	kit.clean(0.0)
	var low := inner[0]
	var high := inner[2]
	kit.detail(0.45)
	kit.field(low, high, 62, 18, _earth)
	kit.detail(1.0)


# The soil's height at `p` (x, z): raised a little along the rows, uneven all over, lower along the rim.
static func _earth(p: Vector2) -> float:
	var row := absf(absf(p.y) - PLANT_ROW)
	var high := EARTH + 0.016 * exp(-row * row * 90.0)
	high += 0.0075 * sin(p.x * 23.0 + p.y * 7.0) * sin(p.y * 31.0 - p.x * 5.0) + 0.0055 * sin(p.x * 61.0 + 1.7) * sin(p.y * 57.0 + p.x * 11.0)
	return high - 0.012 * smoothstep(0.50, 0.585, absf(p.y))


# --- hoops and glass ---

static func _hoop_at(k: int) -> float:
	return HOOP_FIRST + HOOP_STEP * k


static func _hoops(kit: Kit) -> void:
	const TURNS := 32
	for k in HOOPS:
		var x := _hoop_at(k)
		var path := PackedVector3Array([Vector3(x, TOP - 0.020, HOOP.x), Vector3(x, TOP + 0.26, HOOP.x)])
		var seal := PackedVector3Array([Vector3(x, TOP, HOOP.x - HOOP.z - 0.003), Vector3(x, TOP + 0.30, HOOP.x - HOOP.z - 0.003)])
		for j in TURNS + 1:
			var a := PI * j / TURNS
			var way := Vector3(0.0, sin(a), cos(a))
			path.append(Vector3(x, HOOP.y, 0.0) + way * HOOP.x)
			seal.append(Vector3(x, HOOP.y, 0.0) + way * (HOOP.x - HOOP.z - 0.003))
		path.append_array([Vector3(x, TOP + 0.26, -HOOP.x), Vector3(x, TOP - 0.020, -HOOP.x)])
		seal.append_array([Vector3(x, TOP + 0.30, -HOOP.x + HOOP.z + 0.003), Vector3(x, TOP, -HOOP.x + HOOP.z + 0.003)])
		kit.use(Stuff.COATED, ORANGE.lightened(0.03), 0.70, 0.54)
		kit.clean(0.14)
		kit.detail(0.75)
		kit.tube(path, HOOP.z, 16, 0.0, 0, false, false)
		kit.detail(1.0)
		kit.use(Stuff.RUBBER, RUBBER, 0.0, 0.50)
		kit.clean(0.3)
		kit.small()
		kit.tube(seal, 0.0125, 6, 0.0, 0, false, false)
		kit.end_small()
		for s: float in [-1.0, 1.0]:
			_hoop_foot(kit, x, s)
		_hoop_wear(kit, x)


# What gathers round a hoop's foot, and the screw that holds it.
static func _hoop_foot(kit: Kit, x: float, s: float) -> void:
	var foot := Vector3(x, TOP, HOOP.x * s)
	kit.soot(foot + Vector3(-0.03, 0.0, 0.03 * s), foot + Vector3(kit.rand(0.04, 0.14), 0.0, 0.03 * s), kit.rand(0.13, 0.17), 0.55, 0.7)
	kit.stain(foot, kit.rand(0.19, 0.24), 1.0)
	kit.stain_along(foot + Vector3(kit.rand(-0.24, -0.10), 0.0, 0.0), foot + Vector3(kit.rand(0.14, 0.32), 0.0, 0.0), 0.120, 0.95)
	kit.stain_along(foot + Vector3(0.0, 0.0, 0.10 * s), foot + Vector3(kit.rand(0.10, 0.24), 0.0, 0.08 * s), 0.090, 0.80)
	var at := Vector3(x - 0.012, TOP + 0.082, (HOOP.x + HOOP.z - 0.001) * s)
	kit.use(Stuff.BRUSHED, Color("b9b4ac"), 0.20, 0.50)
	kit.clean(0.3)
	kit.screw(at, Vector3.BACK * s, 0.0165, 0.9)
	kit.stain(at, 0.050, 0.70)


# Chips where ladders and tools have knocked the hoop's shoulders.
static func _hoop_wear(kit: Kit, x: float) -> void:
	for n in 5:
		var a := kit.rand(0.30, 2.70)
		var long := kit.rand(0.01, 0.09) if n > 0 else kit.rand(0.08, 0.17)
		var aside := kit.rand(-0.022, 0.022)
		var r := HOOP.x + sqrt(HOOP.z * HOOP.z - aside * aside)
		var from := Vector3(x + aside, HOOP.y + sin(a) * r, cos(a) * r)
		var to := Vector3(x + aside * 0.4, HOOP.y + sin(a + long) * r, cos(a + long) * r)
		var out := Vector3(0.0, sin(a), cos(a))
		kit.rub(from, to, out, kit.rand(0.012, 0.019), kit.rand(1.15, 1.6))
		for j in 4:
			var at := from.lerp(to, kit.rand(-0.4, 1.4)) + Vector3(kit.rand(-0.02, 0.02), 0.0, 0.0)
			kit.rub(at, at, out, kit.rand(0.007, 0.013), kit.rand(1.0, 1.4))


# The vault's outline from its foot at +z over the top to its foot at -z, each corner with the way out of the glass there.
static func _arch() -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2(VAULT.x, TOP + 0.006)]
	for k in VAULT_STEPS + 1:
		var a := PI * k / VAULT_STEPS
		out.append(Vector2(cos(a) * VAULT.x, HOOP.y + sin(a) * VAULT.y))
	out.append(Vector2(-VAULT.x, TOP + 0.006))
	return out


# The far pane's outline, as many corners as `_arch` has: each lies in the same direction from the middle as its partner there.
static func _pane_rim() -> Array[Vector2]:
	var half: Array[Vector2] = PANE_RIM
	var out: Array[Vector2] = []
	for q in _arch():
		var way := Vector2(absf(q.x), q.y - HOOP.y)
		var spot := half[-1]
		for k in half.size() - 1:
			var met: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, way * 4.0, half[k] - Vector2(0.0, HOOP.y), half[k + 1] - Vector2(0.0, HOOP.y))
			if met != null:
				spot = (met as Vector2) + Vector2(0.0, HOOP.y)
				break
		out.append(Vector2(spot.x * (signf(q.x) if absf(q.x) > 0.001 else 0.0), spot.y))
	out[0] = Vector2(half[-1].x, half[-1].y)
	out[-1] = Vector2(-half[-1].x, half[-1].y)
	return out


static func _glass(kit: Kit) -> void:
	var first := _hoop_at(0)
	var last := _hoop_at(HOOPS - 1)
	kit.body("glass", Transform3D.IDENTITY, {}, "tinted")
	kit.small()
	kit.use(Stuff.PAINT, GLASS, 0.012, 0.985)
	kit.clean(0.4)
	kit.coated(0.62)
	# the straight sides, then the arch, shaded round
	for s: float in [-1.0, 1.0]:
		var z := s * VAULT.x
		kit.plane(PackedVector3Array([Vector3(first, TOP + 0.006, z), Vector3(last, TOP + 0.006, z), Vector3(last, HOOP.y, z), Vector3(first, HOOP.y, z)]), Vector3.BACK * s)
	kit.push(Transform3D(Basis(Vector3.DOWN * VAULT.y, Vector3.RIGHT, Vector3.BACK * VAULT.x), Vector3(0.0, HOOP.y, 0.0)))
	kit.spin(PackedVector2Array([Vector2(1.0, first), Vector2(1.0, last)]), 0.0005, 0.0, VAULT_STEPS * 2, -PI, PI)
	kit.pop()
	# the pane behind the door
	var arch := _arch()
	var front := PackedVector3Array([Vector3(first, SILL.y, VAULT.x)])
	for q in arch:
		front.append(Vector3(first, q.y, q.x))
	front.append(Vector3(first, SILL.y, -VAULT.x))
	kit.plane(front, Vector3.LEFT)
	# the last bay widens to the flat-sided pane at its end
	var rim := _pane_rim()
	for k in arch.size() - 1:
		var out := Vector3(0.0, arch[k].y + arch[k + 1].y - HOOP.y * 2.0, arch[k].x + arch[k + 1].x)
		kit.plane(PackedVector3Array([Vector3(last, arch[k].y, arch[k].x), Vector3(last, arch[k + 1].y, arch[k + 1].x), Vector3(PANE, rim[k + 1].y, rim[k + 1].x), Vector3(PANE, rim[k].y, rim[k].x)]), out)
	_pane(kit)
	kit.end_small()
	kit.resume("body")
	_glazing(kit, first, last)


# The outline of the far pane all the way round, against the clock seen from inside: (z, y).
static func _pane_outline() -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(PANE_RIM.size() - 1, 0, -1):
		out.append(PANE_RIM[k])
	for k in range(1, PANE_RIM.size()):
		out.append(Vector2(-PANE_RIM[k].x, PANE_RIM[k].y))
	return out


# The far pane, with a round hole for the fan.
static func _pane(kit: Kit) -> void:
	const SIDES := 32
	var outline := _pane_outline()
	var angles := PackedFloat32Array()
	for k in SIDES:
		angles.append(TAU * k / SIDES)
	for q in outline:
		angles.append(fposmod((q - FAN).angle(), TAU))
	angles.sort()
	for k in angles.size():
		var a := angles[k]
		var b := angles[(k + 1) % angles.size()] + (TAU if k == angles.size() - 1 else 0.0)
		if b - a < 1e-4:
			continue
		var spots := PackedVector3Array()
		for way: Vector2 in [Vector2.from_angle(a), Vector2.from_angle(b)]:
			var out := FAN + way * 6.0
			for j in outline.size():
				var met: Variant = Geometry2D.segment_intersects_segment(FAN, out, outline[j], outline[(j + 1) % outline.size()])
				if met != null:
					out = met
					break
			spots.append(Vector3(PANE, out.y, out.x))
			spots.append(Vector3(PANE, FAN.y + way.y * BORE, FAN.x + way.x * BORE))
		kit.plane(PackedVector3Array([spots[0], spots[1], spots[3], spots[2]]), Vector3.RIGHT, false)


# What frames the glass: a strip along its ridge, rails at its feet and the bright cut edge of the far pane.
static func _glazing(kit: Kit, first: float, last: float) -> void:
	kit.use(Stuff.PAINT, GLASS_EDGE.darkened(0.12), 0.0, 0.90)
	kit.clean(0.35)
	var ridge := HOOP.y + VAULT.y
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO))
	kit.prism(PackedVector2Array([Vector2(-0.018, ridge - 0.002), Vector2(0.018, ridge - 0.002), Vector2(0.006, ridge + 0.009), Vector2(-0.006, ridge + 0.009)]), first, PANE, 3, 0.002, 0.0)
	kit.pop()
	kit.use(Stuff.PAINT, GLASS_EDGE, 0.0, 0.95)
	kit.clean(0.25)
	var outline := _pane_outline()
	# open toward the glass: its inner side, a hair's breadth from afar, would only flicker
	var rim := Kit.inset(outline, -0.004)
	var brink := Kit.inset(outline, 0.021)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in rim.size():
		var n := (k + 1) % rim.size()
		for x: float in [PANE - 0.008, PANE + 0.008]:
			faces.append(PackedVector3Array([Vector3(x, rim[k].y, rim[k].x), Vector3(x, rim[n].y, rim[n].x), Vector3(x, brink[n].y, brink[n].x), Vector3(x, brink[k].y, brink[k].x)]))
			outs.append(Vector3(x - PANE, 0.0, 0.0))
		faces.append(PackedVector3Array([Vector3(PANE - 0.008, rim[k].y, rim[k].x), Vector3(PANE - 0.008, rim[n].y, rim[n].x), Vector3(PANE + 0.008, rim[n].y, rim[n].x), Vector3(PANE + 0.008, rim[k].y, rim[k].x)]))
		outs.append(Vector3(0.0, rim[k].y + rim[n].y - brink[k].y - brink[n].y, rim[k].x + rim[n].x - brink[k].x - brink[n].x))
	kit.solid(faces, 0.003, 0.0, outs)
	for s: float in [-1.0, 1.0]:
		kit.use(Stuff.BRUSHED, Color("c9cdd0"), 0.10, 0.46)
		kit.clean(0.35)
		var z := s * (VAULT.x + 0.008)
		kit.block(Vector3((first + last) * 0.5, TOP + 0.007, z), Vector3(last - first, 0.018, 0.026), 0.004, 0.0)
		kit.use(Stuff.PAINT, GROOVE, 0.0, 0.3)
		kit.clean(0.7)
		var far := s * PANE_RIM[-1].x
		var way := Vector3(PANE - last, 0.0, far - z)
		kit.block(Vector3((last + PANE) * 0.5, TOP + 0.005, (z + far) * 0.5), Vector3(way.length(), 0.012, 0.016), 0.002, 0.0, Basis(Vector3.UP, -atan2(way.z, way.x)))


# --- the door ---

# Seen from outside, facing it: x runs to the right, z out toward the viewer.
static func _door(kit: Kit) -> void:
	var outer := _cut_box(Vector2(-FRAME_HALF, FRAME_HIGH.x), Vector2(FRAME_HALF, FRAME_HIGH.y), FRAME_CUT)
	var hole := _cut_box(Vector2(-LEAF_HALF - 0.015, LEAF_HIGH.x - 0.015), Vector2(LEAF_HALF + 0.015, LEAF_HIGH.y + 0.015), LEAF_CUT + 0.006)
	var brow := Kit.inset(outer, 0.020)
	_cream(kit)
	_stand(kit)
	kit.frame(_plan(outer), _plan(hole), 2.440, FRAME - 0.018, 0, 0.006, 0.0)
	_ring(kit, outer, brow, FRAME - 0.018, FRAME)
	kit.frame(_plan(brow), _plan(hole), FRAME - 0.012, FRAME, 1, 0.005, 0.0)
	kit.pop()
	for k in outer.size():
		var n := (k + 1) % outer.size()
		var out := Vector3(outer[n].y - outer[k].y, outer[k].x - outer[n].x, 0.0).normalized()
		_chip(kit, Vector3(outer[k].x, outer[k].y, FRAME - 0.018), Vector3(outer[n].x, outer[n].y, FRAME - 0.018), out + Vector3.BACK * 0.6, 0.80, 0.013, 4.0)
		_chip(kit, Vector3(brow[k].x, brow[k].y, FRAME), Vector3(brow[n].x, brow[n].y, FRAME), out * 0.6 + Vector3.BACK, 0.70, 0.010, 2.4)
		_chip(kit, Vector3(hole[k].x, hole[k].y, FRAME), Vector3(hole[n].x, hole[n].y, FRAME), Vector3.BACK - out, 0.72, 0.010, 2.0)
	kit.stain_along(Vector3(-FRAME_HALF + 0.1, FRAME_HIGH.x, FRAME), Vector3(FRAME_HALF - 0.1, FRAME_HIGH.x, FRAME), 0.085, 0.80)
	kit.stain_along(Vector3(-0.28, FRAME_HIGH.y - 0.02, FRAME), Vector3(0.36, FRAME_HIGH.y - 0.02, FRAME), 0.035, 0.42)
	for x: float in [-0.50, -0.31, 0.10, 0.33, 0.51]:
		var top := Vector3(x, FRAME_HIGH.x + kit.rand(0.12, 0.5) if absf(x) > 0.48 else FRAME_HIGH.x + 0.075, FRAME)
		kit.drip(top, top, kit.rand(0.05, 0.16), 0.016, 0.46)
	kit.use(Stuff.PAINT, GROOVE, 0.0, 0.25)
	kit.clean(0.4)
	_stand(kit)
	kit.carve(_plan(hole), 2.590, 2.600, 1, 0.002, 0.0)
	kit.pop()
	_leaf(kit)
	for y: float in [1.082, 0.697]:
		_hinge(kit, Vector3(-LEAF_HALF + 0.012, y, 0.0))
	_handle(kit)


# A sloping band from the outline `from` at the height `low` in to `to` at `high`: the bevel round a front put on end.
static func _ring(kit: Kit, from: PackedVector2Array, to: PackedVector2Array, low: float, high: float) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var a := _plan(from)
	var b := _plan(to)
	for k in a.size():
		var n := (k + 1) % a.size()
		faces.append(PackedVector3Array([Vector3(a[k].x, low, a[k].y), Vector3(a[n].x, low, a[n].y), Vector3(b[n].x, high, b[n].y), Vector3(b[k].x, high, b[k].y)]))
		outs.append(Vector3.UP)
	kit.solid(faces, 0.004, 0.0, outs)


static func _leaf(kit: Kit) -> void:
	var outline := _cut_box(Vector2(-LEAF_HALF, LEAF_HIGH.x), Vector2(LEAF_HALF, LEAF_HIGH.y), LEAF_CUT)
	var pane := PackedVector2Array([WINDOW.position, Vector2(WINDOW.end.x, WINDOW.position.y), WINDOW.end, Vector2(WINDOW.position.x, WINDOW.end.y)])
	kit.use(Stuff.COATED, DOOR, 0.70, 0.46)
	kit.clean(0.20)
	kit.polish = Color(0.50, 0.49, 0.47, 0.30)
	_slab(kit, outline, [pane], WINDOW.get_center().y, 0.020, 2.600, LEAF, 0.007, 0.0, 0.006)
	kit.polish.a = 0.0
	for k in outline.size():
		var n := (k + 1) % outline.size()
		var out := Vector3(outline[n].y - outline[k].y, outline[k].x - outline[n].x, 0.0).normalized()
		_chip(kit, Vector3(outline[k].x, outline[k].y, LEAF), Vector3(outline[n].x, outline[n].y, LEAF), out + Vector3.BACK, 0.98, 0.012, 5.0)
	for k in 4:
		var a := pane[k]
		var b := pane[(k + 1) % 4]
		_chip(kit, Vector3(a.x, a.y, LEAF), Vector3(b.x, b.y, LEAF), Vector3(b.y - a.y, a.x - b.x, 0.0).normalized() * -1.0 + Vector3.BACK, 0.80, 0.008, 3.0)
	# the window: thick dark glass, a rubber seal round it
	kit.use(Stuff.RUBBER, Color("151617"), 0.0, 0.45)
	kit.clean(0.3)
	_stand(kit)
	kit.frame(_plan(Kit.inset(pane, 0.006)), _plan(Kit.inset(pane, 0.022)), LEAF - 0.020, LEAF - 0.010, 1, 0.003, 0.0)
	kit.pop()
	kit.use(Stuff.PAINT, Color("3f4a51"), 0.0, 0.97)
	kit.clean(0.45)
	var inner := Kit.inset(pane, 0.020)
	kit.plane(PackedVector3Array([Vector3(inner[0].x, inner[0].y, LEAF - 0.016), Vector3(inner[1].x, inner[1].y, LEAF - 0.016), Vector3(inner[2].x, inner[2].y, LEAF - 0.016), Vector3(inner[3].x, inner[3].y, LEAF - 0.016)]), Vector3.BACK)
	kit.stain_along(Vector3(WINDOW.position.x, WINDOW.position.y, LEAF), Vector3(WINDOW.end.x, WINDOW.position.y, LEAF), 0.030, 0.40)
	# what has scraped along it
	for s: Array in [[Vector2(-0.09, 0.660), Vector2(0.040, 0.742), 0.34], [Vector2(-0.045, 0.655), Vector2(0.085, 0.735), 0.26], [Vector2(-0.12, 0.735), Vector2(-0.055, 0.690), 0.24], [Vector2(0.10, 0.560), Vector2(0.21, 0.590), 0.16],
			[Vector2(-0.30, 1.24), Vector2(-0.18, 1.29), 0.15], [Vector2(0.16, 1.27), Vector2(0.30, 1.225), 0.18], [Vector2(-0.33, 0.52), Vector2(-0.22, 0.485), 0.18], [Vector2(0.22, 1.12), Vector2(0.27, 1.20), 0.14]]:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		kit.line(Vector3(a.x, a.y, LEAF), Vector3(b.x, b.y, LEAF), Vector3.BACK, Color(Color("b9b8b4"), float(s[2])), 0.0028)
	kit.stain_along(Vector3(-LEAF_HALF + 0.16, LEAF_HIGH.x, LEAF), Vector3(LEAF_HALF - 0.16, LEAF_HIGH.x, LEAF), 0.060, 0.60)


# A hinge whose pin runs upright through `at`: a leaf on the frame, one on the door, two screws in each.
static func _hinge(kit: Kit, at: Vector3) -> void:
	const HIGH := 0.205
	const REACH := 0.118
	kit.use(Stuff.COATED, CREAM.lightened(0.12), 0.80, 0.48)
	kit.clean(0.16)
	for s: float in [-1.0, 1.0]:
		var foot := FRAME if s < 0.0 else LEAF
		var face := FRAME + 0.013
		var low := Vector2(minf(0.016 * s, REACH * s), -HIGH * 0.5)
		var high := Vector2(maxf(0.016 * s, REACH * s), HIGH * 0.5)
		kit.push(Transform3D(Basis.IDENTITY, at))
		_stand(kit)
		kit.prism(_plan(_cut_box(low, high, 0.020)), foot, face, 1, 0.004, 0.0)
		kit.pop()
		var rim := _cut_box(low, high, 0.020)
		for k in rim.size():
			var n := (k + 1) % rim.size()
			kit.scuff(Vector3(rim[k].x, rim[k].y, face), Vector3(rim[n].x, rim[n].y, face), Vector3(rim[n].y - rim[k].y, rim[k].x - rim[n].x, 0.0).normalized() + Vector3.BACK, 0.70, 0.007)
		for y: float in [-0.062, 0.062]:
			kit.use(Stuff.BRUSHED, Color("aaa79f"), 0.12, 0.50)
			kit.clean(0.3)
			kit.screw(Vector3(0.074 * s, y, face), Vector3.BACK, 0.0115, 0.7)
			kit.use(Stuff.COATED, CREAM.lightened(0.12), 0.80, 0.48)
			kit.clean(0.16)
		kit.pop()
	# the knuckles
	for k in 3:
		var from := lerpf(-HIGH * 0.5 - 0.004, HIGH * 0.5 + 0.004, k / 3.0)
		kit.drum(at + Vector3(0.0, from + 0.0015, FRAME + 0.010), Vector3.UP, 0.0205, (HIGH + 0.008) / 3.0 - 0.003, 0.003, 0.8, 14, 3)
	kit.use(Stuff.PAINT, GROOVE, 0.0, 0.3)
	kit.drum(at + Vector3(0.0, -HIGH * 0.5, FRAME + 0.010), Vector3.UP, 0.0150, HIGH, 0.001, 0.0, 10, 0)
	kit.stain_along(at + Vector3(-REACH, -HIGH * 0.5 - 0.004, FRAME), at + Vector3(0.0, -HIGH * 0.5 - 0.004, FRAME), 0.030, 0.55)


# The rusty grip the door is pulled open by.
static func _handle(kit: Kit) -> void:
	const X := 0.338
	const HIGH := Vector2(0.756, 1.004)
	const OFF := 0.066
	for y: float in [HIGH.x, HIGH.y]:
		kit.use(Stuff.PAINT, Color("6b5344"), 0.70, 0.40)
		kit.clean(0.5)
		kit.drum(Vector3(X, y, LEAF - 0.001), Vector3.BACK, 0.033, 0.010, 0.003, 1.0, 16)
		kit.stain(Vector3(X, y, LEAF), 0.075, 0.85)
		kit.drip(Vector3(X, y - 0.02, LEAF), Vector3(X, y - 0.02, LEAF), 0.10, 0.018, 0.50)
	kit.use(Stuff.BRUSHED, Color("b9aca1"), 0.45, 0.50)
	kit.clean(0.6)
	kit.tube(Kit.bend(PackedVector3Array([Vector3(X, HIGH.x, LEAF), Vector3(X, HIGH.x, LEAF + OFF), Vector3(X, HIGH.y, LEAF + OFF), Vector3(X, HIGH.y, LEAF)]), 0.030, 5), 0.0165, 12, 0.0, 0, false, false)
	for y: float in [HIGH.x, HIGH.y]:
		kit.stain(Vector3(X, y, LEAF + OFF * 0.6), 0.090, 0.95)
	kit.stain(Vector3(X, 0.90, LEAF + OFF), 0.060, 0.70)
	kit.rub(Vector3(X, HIGH.x + 0.05, LEAF + OFF + 0.0165), Vector3(X, HIGH.y - 0.05, LEAF + OFF + 0.0165), Vector3.BACK, 0.013, 1.2)


# The two posts beside the door; the right one carries a small blank plate and the lamp that blinks while the greenhouse runs.
static func _posts(kit: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		var at := Vector3(POST.x, 0.0, POST.y * s)
		kit.push(Transform3D(Basis.IDENTITY, at))
		_orange(kit, 0.85)
		kit.spin(PackedVector2Array([Vector2(POST_R, SILL.y - 0.004), Vector2(POST_R, POST_TOP - 0.026), Vector2(POST_R - 0.026, POST_TOP), Vector2(0.0, POST_TOP)]), 0.006, 0.0, 28)
		for k in 9:
			var a := TAU * k / 9.0 + kit.rand(-0.2, 0.2)
			var b := a + kit.rand(0.15, 0.6)
			kit.rub(Vector3(sin(a) * POST_R, POST_TOP - 0.026, cos(a) * POST_R), Vector3(sin(b) * POST_R, POST_TOP - 0.026, cos(b) * POST_R), Vector3(sin(a), 0.7, cos(a)), kit.rand(0.010, 0.017), kit.rand(0.85, 1.45))
		for k in 6:
			var a := -PI * 0.5 + kit.rand(-1.4, 1.4)
			var y := kit.rand(0.45, 1.40)
			var spot := Vector3(sin(a) * POST_R, y, cos(a) * POST_R)
			kit.rub(spot, spot + Vector3.UP * kit.rand(0.0, 0.03), Vector3(sin(a), 0.0, cos(a)), kit.rand(0.008, 0.015), kit.rand(0.95, 1.4))
		kit.soot(Vector3(-0.03, SILL.y, 0.0), Vector3(0.03, SILL.y, 0.0), 0.185, 0.50, 0.7)
		for k in 12:
			var a := TAU * k / 12.0
			kit.stain(Vector3(sin(a) * POST_R, SILL.y, cos(a) * POST_R), 0.130, 0.95)
		kit.pop()
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(POST.x, 0.0, POST.y)))
	kit.use(Stuff.PAINT, Color("4a4b4c"), 0.2, 0.45)
	kit.clean(0.4)
	kit.block(Vector3(0.012, 1.032, POST_R - 0.010), Vector3(0.096, 0.250, 0.040), 0.004, 0.4)
	kit.use(Stuff.PAINT, Color("b4b6b7"), 0.12, 0.58)
	kit.clean(0.35)
	kit.polish = Color("c9cbcc", 0.45)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.032, 0.0)))
	kit.prism(Kit.rounded(Vector2(0.148, 0.312), 0.014, 3), POST_R + 0.010, POST_R + 0.021, 3, 0.003, 0.3)
	kit.pop()
	kit.polish.a = 0.0
	kit.pop()
	_plate_and_lamp(kit)


static func _plate_and_lamp(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(POST.x, 0.0, POST.y)))
	var face := POST_R + 0.021
	for x: float in [-0.056, 0.056]:
		for y: float in [0.894, 1.170]:
			kit.flush_screw(Vector3(x, y, face), Vector3.BACK, 0.0085, Color("8b8d8e"), Vector3(0.86, 0.50, 0.30), 0.6)
	kit.use(Stuff.PAINT, Color("3a3b3c"), 0.25, 0.50)
	kit.clean(0.3)
	var at := Vector3(0.0, 1.318, POST_R - 0.012)
	kit.drum(at, Vector3.BACK, 0.040, 0.028, 0.005, 0.6, 20)
	kit.signal_lamp("light", "status", at + Vector3.BACK * 0.030, Vector3(0.0255, 0.0255, 0.0230))
	kit.stain(at + Vector3.BACK * 0.012, 0.062, 0.45)
	kit.pop()


# --- the fan ---

# Built looking into the vault: y runs from the pane toward the door.
static func _fan(kit: Kit) -> void:
	kit.push(Transform3D(Kit.facing(Vector3.LEFT), Vector3(PANE, FAN.y, FAN.x)))
	kit.use(Stuff.PAINT, CAST, 0.12, 0.40)
	kit.clean(0.30)
	kit.polish = Color("c4c9cc", 0.40)
	kit.spin(PackedVector2Array([Vector2(BORE, 0.0), Vector2(FAN_R, 0.0), Vector2(FAN_R, FAN_DEEP), Vector2(BORE + 0.018, FAN_DEEP), Vector2(BORE, FAN_DEEP - 0.018), Vector2(BORE, 0.0)]), 0.005, 0.3, 48)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		kit.push(Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
		var lug := PackedVector2Array([Vector2(-0.120, FAN_R - 0.030), Vector2(-0.070, FAN_R + 0.036), Vector2(-0.056, FAN_R + 0.078), Vector2(-0.030, FAN_R + 0.100), Vector2(0.030, FAN_R + 0.100), Vector2(0.056, FAN_R + 0.078), Vector2(0.070, FAN_R + 0.036), Vector2(0.120, FAN_R - 0.030)])
		kit.soft = 40.0
		kit.prism(lug, 0.0, FAN_DEEP - 0.024, 1, 0.006, 0.3)
		kit.soft = 0.0
		var at := Vector3(0.0, FAN_DEEP - 0.024, FAN_R + 0.050)
		kit.use(Stuff.PAINT, Color("2b2d2f"), 0.1, 0.4)
		kit.drum(at + Vector3.DOWN * 0.001, Vector3.UP, 0.024, 0.0022, 0.0006, 0.0, 16)
		kit.use(Stuff.BRUSHED, Color("8d8f90"), 0.15, 0.5)
		kit.drum(at + Vector3.UP * 0.0008, Vector3.UP, 0.0165, 0.006, 0.002, 0.3, 14)
		kit.stain(at, 0.045, 0.45)
		kit.use(Stuff.PAINT, CAST, 0.12, 0.40)
		kit.clean(0.30)
		kit.pop()
	kit.polish.a = 0.0
	# what the motor hangs on, seen through the guard from outside
	kit.use(Stuff.PAINT, Color("3c4043"), 0.15, 0.44)
	kit.clean(0.3)
	kit.drum(Vector3(0.0, 0.026, 0.0), Vector3.UP, 0.088, 0.048, 0.006, 0.4, 24, 3)
	for k in 3:
		kit.push(Transform3D(Basis(Vector3.UP, TAU * k / 3.0 + 0.5), Vector3.ZERO))
		kit.block(Vector3(0.0, 0.034, BORE * 0.5 + 0.03), Vector3(0.026, 0.014, BORE - 0.04), 0.003, 0.4)
		kit.pop()
	_weave(kit)
	kit.use(Stuff.PAINT, BLADE, 0.10, 0.52)
	kit.clean(0.45)
	kit.paddles("fan", 0.112, Vector3(0.112, 0.076, 0.156), BORE - 0.012, 6, Vector2(0.095, 0.060), Vector2(0.285, 0.085), 0.007, 1.0)
	kit.resume("body")
	# the collar that seals its outside to the pane
	kit.use(Stuff.PAINT, CAST.darkened(0.08), 0.15, 0.40)
	kit.clean(0.4)
	kit.spin(PackedVector2Array([Vector2(BORE, -0.034), Vector2(FAN_R - 0.010, -0.034), Vector2(FAN_R + 0.004, -0.022), Vector2(FAN_R + 0.004, -0.008), Vector2(BORE, -0.008), Vector2(BORE, -0.034)]), 0.004, 0.3, 48)
	kit.pop()


# The woven wire over the fan's bore, seen from both sides.
static func _weave(kit: Kit) -> void:
	const PITCH := 0.034
	const WIRE := 0.0076
	var tone := Color(Color("575c60"), 1.0)
	var most := floori(BORE / PITCH)
	for k in range(-most, most + 1):
		var x := k * PITCH
		var half := sqrt(maxf(BORE * BORE - x * x, 0.0))
		if half < 0.03:
			continue
		for out: Vector3 in [Vector3.UP, Vector3.DOWN]:
			kit.line(Vector3(x, 0.010, -half), Vector3(x, 0.010, half), out, tone, WIRE)
			kit.line(Vector3(-half, 0.010, x), Vector3(half, 0.010, x), out, tone, WIRE)


# --- what grows ---

static func _plants(kit: Kit) -> void:
	kit.body("plants", Transform3D.IDENTITY, {}, "plant")
	for k in PLANTS:
		for s: float in [-1.0, 1.0]:
			var at := Vector2(PLANT_FIRST + PLANT_STEP * k + kit.rand(-0.028, 0.028), PLANT_ROW * s + kit.rand(-0.022, 0.022))
			_lettuce(kit, Vector3(at.x, _earth(at) - 0.008, at.y), kit.rand(0.90, 1.10))
	kit.resume("body")


# One lettuce, `size` times as big as usual: leaves round a heart, the outermost first.
static func _lettuce(kit: Kit, at: Vector3, size: float) -> void:
	const ROWS := 6
	const ACROSS := 7
	const TWIST := 2.39996
	kit.small()
	kit.use(Stuff.PAINT, Color.WHITE, 0.0, 0.50)
	var turn := kit.rand(0.0, TAU)
	for n in LEAVES:
		var inner := float(n) / (LEAVES - 1)
		var way := Basis(Vector3.UP, turn + n * TWIST + kit.rand(-0.2, 0.2))
		var long := size * lerpf(0.225, 0.235, inner) * kit.rand(0.90, 1.08)
		var half := size * lerpf(0.082, 0.054, inner) * kit.rand(0.90, 1.12)
		var lean := lerpf(0.50, 0.04, inner) + kit.rand(-0.10, 0.10)
		var curl := lerpf(0.85, 0.34, inner) * kit.rand(0.6, 1.35)
		var cup := lerpf(0.46, 0.80, inner)
		var wave := kit.rand(0.0, TAU)
		var root := Vector3(0.0, 0.0, 0.006 + 0.014 * (1.0 - inner)) * size
		var rows: Array[PackedVector3Array] = []
		for j in ROWS:
			rows.append(PackedVector3Array())
		for i in ACROSS:
			var x := 2.0 * i / (ACROSS - 1) - 1.0
			# the leaf ends in a blunt round with an uneven rim
			var run := long - half * (0.62 * pow(absf(x), 3.2) + 0.09 * sin(wave + x * 6.0) + 0.05 * sin(wave * 2.0 + x * 11.0))
			var spot := root
			for j in ROWS:
				var t := float(j) / (ROWS - 1)
				var bend := lean + curl * t * t
				var along := Vector3(0.0, cos(bend), sin(bend))
				var up := Vector3(0.0, sin(bend), -cos(bend))
				if j > 0:
					spot += along * run / (ROWS - 1)
				var wide := half * (0.26 + 0.74 * smoothstep(0.0, 0.66, t)) * (1.0 - 0.10 * t * t * t * t)
				var ruffle := sin(wave * 3.0 + t * 13.0 + x * 1.7) * absf(x) + 0.55 * sin(wave + t * 7.0 + x * 9.0)
				var lift := cup * x * x * wide * (1.0 - 0.60 * t) + ruffle * 0.0085 * size * smoothstep(0.20, 0.85, t)
				rows[j].append(at + way * (spot + Vector3(x * wide, 0.0, 0.0) + up * lift))
		var tone := Color("3f7a18").lerp(Color("68a226"), clampf(inner * 0.8 + kit.rand(-0.18, 0.18), 0.0, 1.0))
		var stalk := tone.lerp(Color("b5cf86"), 0.30)
		stalk.a = lerpf(0.14, 0.03, inner)
		var tip := tone.lightened(0.04)
		tip.a = lerpf(1.0, 0.80, inner)
		kit.leaf(rows, stalk, tip, 0.50, 0.46)
	kit.end_small()


# --- under it ---

# What only shows where the ground falls away: the base's dark underside and the ground screws it stands on.
static func _under(kit: Kit) -> void:
	kit.piles(PackedVector2Array([Vector2(-2.60, 0.90), Vector2(-0.87, 0.90), Vector2(0.87, 0.90), Vector2(2.60, 0.90), Vector2(2.60, -0.90), Vector2(0.87, -0.90), Vector2(-0.87, -0.90), Vector2(-2.60, -0.90)]), 0.052, 0.80)
	kit.resume("under")
	kit.small()
	kit.use(Stuff.PAINT, Color("26282a"), 0.3, 0.35)
	kit.plane(PackedVector3Array([Vector3(-LONG, 0.003, -WIDE), Vector3(LONG, 0.003, -WIDE), Vector3(LONG, 0.003, WIDE), Vector3(-LONG, 0.003, WIDE)]), Vector3.DOWN)
	kit.end_small()
	kit.resume("body")
