extends RefCounted
## The storage crate: a cream case between heavy orange corner posts, on a dark plinth, under an orange lid with a sunk cream
## top. Two over-centre latches in front, two hinges behind, a drop handle at each end and a plain light panel.
## Measured off the approved picture; the panel stays plain, as in the design before it.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024

const CREAM := Color("ddd5c4")
const ORANGE := Color("b8510d")
const PLINTH := Color("434642")
const PLINTH_BROW := Color("595853")
const ZINC := Color("e2e5e6")
const RUST := Color("8a4c28")
const DARK := Color("161513")
const GRIP := Color("262726")
const CYAN := Color("00bfd0")

## The plinth: half its width and depth, its cut corners, how far it draws in above, and the heights of its brow and its top.
const PLINTH_HALF := Vector2(0.800, 0.643)
const PLINTH_CUT := 0.124
const PLINTH_IN := 0.032
const BROW := 0.163
const FLOOR := 0.237
## The corner posts: half the width and depth across them, their cut corners, how far they run along the front and the ends, and
## the slope that leads from them back to the walls. The lid over them has the same plan.
const POST := Vector2(0.747, 0.593)
const POST_CUT := 0.096
const POST_LONG := Vector2(0.174, 0.180)
const SLOPE := 0.027
## Where the walls stand: the ends from the middle, and the front.
const WALL := Vector2(0.7195, 0.562)
## The seal: the heights of its lower and its upper edge. Above it the lid: where its bevel begins, and its top.
const SEAL := Vector2(1.124, 1.143)
const LID_BEVEL := 1.238
const LID := 1.273
const BEVEL := 0.023
## The sunk top: half its size, its cut corners and how deep it lies.
const SUNK := Vector2(0.620, 0.461)
const SUNK_CUT := 0.066
const SUNK_DEEP := 0.028
## The pockets in the front and the back: from where to where they reach sideways, their upper edge, how deep they are and how far
## their sides slope.
const POCKET := Vector2(0.255, 0.420)
const POCKET_TOP := 0.885
const POCKET_DEEP := 0.022
const POCKET_SLOPE := 0.018
## How far from the middle the latches and the hinges sit, and half a latch strap's width.
const LATCH := 0.334
const STRAP := 0.064
const HANDLE_AT := 0.012


static func build(kit: Kit) -> void:
	kit.neat = true
	_plinth(kit)
	for turn: float in [0.0, PI]:
		kit.push(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
		_front(kit)
		_end(kit)
		_handle(kit)
		kit.pop()
	_posts(kit)
	_lid(kit)
	for x: float in [-LATCH, LATCH]:
		kit.push(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, WALL.y)))
		_latch(kit)
		kit.pop()
		kit.push(Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.0, -WALL.y)))
		_hinge(kit)
		kit.pop()
	_panel(kit)
	kit.piles(PackedVector2Array([Vector2(-0.60, 0.46), Vector2(0.60, 0.46), Vector2(0.60, -0.46), Vector2(-0.60, -0.46)]), 0.045, 0.70)


# --- plans ---

# The outline round posts and walls, from the front of the first corner over its end and on round the crate.
static func _outline() -> PackedVector2Array:
	var corner := PackedVector2Array([Vector2(POST.x - POST_LONG.x - SLOPE, WALL.y), Vector2(POST.x - POST_LONG.x, POST.y), Vector2(POST.x - POST_CUT, POST.y),
		Vector2(POST.x, POST.y - POST_CUT), Vector2(POST.x, POST.y - POST_LONG.y), Vector2(WALL.x, POST.y - POST_LONG.y - SLOPE)])
	var plan := PackedVector2Array()
	for way: Vector2 in [Vector2(1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0), Vector2(-1.0, 1.0)]:
		var part := PackedVector2Array()
		for p in corner:
			part.append(p * way)
		if way.x * way.y < 0.0:
			part.reverse()
		plan.append_array(part)
	return plan


# `plan` with every side moved in by `by`.
static func _moved_in(plan: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := plan.size()
	for k in n:
		var a := (plan[k] - plan[(k + n - 1) % n]).normalized().orthogonal()
		var b := (plan[(k + 1) % n] - plan[k]).normalized().orthogonal()
		var way := (a + b) / (1.0 + a.dot(b))
		out.append(plan[k] + way * by * (1.0 if Geometry2D.is_polygon_clockwise(plan) else -1.0))
	return out


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


# Carries `outline` (how far out, how high) sideways from `x0` to `x1`.
static func _across(kit: Kit, outline: PackedVector2Array, x0: float, x1: float, lip: float, worn := 1.0) -> void:
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3.ZERO))
	kit.carve(outline, x0, x1, 3, lip, worn)
	kit.pop()


static func _zinc(kit: Kit, darker := 0.0) -> void:
	kit.use(Stuff.BRUSHED, ZINC.darkened(0.10 + darker), 0.24, 0.38)
	kit.clean(0.6)


# --- the case ---

static func _plinth(kit: Kit) -> void:
	var wide := PLINTH_HALF * 2.0
	var full := Kit.oct(wide.x, wide.y, PLINTH_CUT)
	kit.use(Stuff.PAINT, PLINTH, 0.70, 0.42)
	kit.clean(0.45)
	kit.tiers([Kit.oct(wide.x - 0.036, wide.y - 0.036, PLINTH_CUT - 0.010), full, full], [0.0, 0.020, BROW], 0, 0.010, 0.0)
	kit.use(Stuff.PAINT, PLINTH_BROW, 0.70, 0.36)
	kit.clean(0.9)
	kit.tiers([full, Kit.oct(wide.x - PLINTH_IN * 2.0, wide.y - PLINTH_IN * 2.0, PLINTH_CUT - 0.012)], [BROW, FLOOR], 1, 0.010, 0.0)
	for k in full.size():
		var a := _at(full[k], BROW)
		var b := _at(full[(k + 1) % full.size()], BROW)
		kit.scuff(a, b, (a + b) * 0.5 + Vector3.UP * 0.4, 0.85, 0.013)
		kit.scuff(a, a - Vector3.UP * (BROW - 0.02), _at(full[k], 0.0), 0.75, 0.012)
		kit.scuff(a - Vector3.UP * (BROW - 0.02), b - Vector3.UP * (BROW - 0.02), (a + b) * 0.5, 0.60, 0.012)
	var plan := _outline()
	for k in plan.size():
		kit.stain_along(_at(plan[k], FLOOR), _at(plan[(k + 1) % plan.size()], FLOOR), 0.055, 0.70)
	for k in 5:
		var x := lerpf(-0.62, 0.62, k / 4.0)
		kit.stain(Vector3(x, FLOOR - 0.02, POST.y + 0.04), kit.rand(0.14, 0.24), 0.45)
		kit.stain(Vector3(x, FLOOR - 0.02, -POST.y - 0.04), kit.rand(0.14, 0.24), 0.45)


# The wall at +z with its two pockets, cut up finely enough round them for rust to shade into their corners.
static func _front(kit: Kit) -> void:
	const FINE := 0.030
	var z := WALL.y
	var deep := z - POCKET_DEEP
	var out := POST.x - POST_LONG.x - SLOPE + 0.010
	var rows := PackedFloat32Array([FLOOR - 0.006, 0.275, 0.350, 0.765, 0.832, POCKET_TOP])
	var rim := PackedFloat32Array([POCKET.x, POCKET.x + POCKET_SLOPE + FINE, POCKET.y - POCKET_SLOPE - FINE, POCKET.y])
	var bed := PackedFloat32Array([POCKET.x + POCKET_SLOPE, rim[1], rim[2], POCKET.y - POCKET_SLOPE])
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var add := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, way: Vector3) -> void:
		faces.append(PackedVector3Array([a, b, c, d]))
		outs.append(way)
	var spans: Array[Vector2] = [Vector2(-POCKET.x, POCKET.x)]
	for side: float in [-1.0, 1.0]:
		spans.append(Vector2(POCKET.y, out) * side)
	for k in 5:
		for span in spans:
			add.call(Vector3(span.x, rows[k], z), Vector3(span.y, rows[k], z), Vector3(span.y, rows[k + 1], z), Vector3(span.x, rows[k + 1], z), Vector3.BACK)
	for side: float in [-1.0, 1.0]:
		var top := POCKET_TOP - POCKET_SLOPE
		for j in 3:
			spans.append(Vector2(rim[j], rim[j + 1]) * side)
			add.call(Vector3(rim[j] * side, POCKET_TOP, z), Vector3(rim[j + 1] * side, POCKET_TOP, z), Vector3(bed[j + 1] * side, top, deep), Vector3(bed[j] * side, top, deep), Vector3.DOWN)
			for k in 5:
				var over := top if k == 4 else rows[k + 1]
				add.call(Vector3(bed[j] * side, rows[k], deep), Vector3(bed[j + 1] * side, rows[k], deep), Vector3(bed[j + 1] * side, over, deep), Vector3(bed[j] * side, over, deep), Vector3.BACK)
		for k in 5:
			var over := top if k == 4 else rows[k + 1]
			add.call(Vector3(rim[0] * side, rows[k], z), Vector3(bed[0] * side, rows[k], deep), Vector3(bed[0] * side, over, deep), Vector3(rim[0] * side, rows[k + 1], z), Vector3.RIGHT * side)
			add.call(Vector3(rim[3] * side, rows[k], z), Vector3(bed[3] * side, rows[k], deep), Vector3(bed[3] * side, over, deep), Vector3(rim[3] * side, rows[k + 1], z), Vector3.LEFT * side)
	for span in spans:
		for k in 2:
			var y0: float = [POCKET_TOP, POCKET_TOP + 0.045][k]
			var y1: float = [POCKET_TOP + 0.045, SEAL.x][k]
			add.call(Vector3(span.x, y0, z), Vector3(span.y, y0, z), Vector3(span.y, y1, z), Vector3(span.x, y1, z), Vector3.BACK)
		add.call(Vector3(span.x, SEAL.x, z), Vector3(span.y, SEAL.x, z), Vector3(span.y, SEAL.x, z - 0.024), Vector3(span.x, SEAL.x, z - 0.024), Vector3.UP)
	kit.use(Stuff.PAINT, CREAM, 0.14)
	var first := kit.corners()
	kit.solid(faces, 0.007, 0.0, outs)
	for side: float in [-1.0, 1.0]:
		for x: float in [bed[0], bed[3]]:
			kit.spray(first, Vector3(x * side, FLOOR, deep), kit.rand(0.055, 0.085), RUST, 0.80)
			kit.spray(first, Vector3(x * side, POCKET_TOP - 0.02, deep), kit.rand(0.035, 0.050), RUST, 0.45)
			kit.stain_along(Vector3(x * side, FLOOR, deep), Vector3(x * side, POCKET_TOP - 0.03, deep), 0.019, 0.66)
			kit.stain(Vector3(x * side, POCKET_TOP - 0.02, deep), 0.046, 0.80)
			kit.stain(Vector3(x * side, FLOOR, deep), 0.105, 0.90)
		kit.stain_along(Vector3(rim[0] * side, POCKET_TOP - 0.02, deep), Vector3(rim[3] * side, POCKET_TOP - 0.02, deep), 0.020, 0.72)
		for x: float in [rim[0], rim[3]]:
			kit.scuff(Vector3(x * side, FLOOR, z), Vector3(x * side, POCKET_TOP, z), Vector3.BACK, 1.6, 0.008)
	kit.stain_along(Vector3(-out, SEAL.x, z), Vector3(out, SEAL.x, z), 0.030, 0.45)
	kit.stain_along(Vector3(-out, FLOOR, z), Vector3(out, FLOOR, z), 0.060, 0.60)


# The wall at +x.
static func _end(kit: Kit) -> void:
	var x := WALL.x
	var half := POST.y - POST_LONG.y - SLOPE + 0.010
	kit.use(Stuff.PAINT, CREAM, 0.14)
	kit.solid([PackedVector3Array([Vector3(x, FLOOR - 0.006, half), Vector3(x, FLOOR - 0.006, -half), Vector3(x, SEAL.x, -half), Vector3(x, SEAL.x, half)]),
		PackedVector3Array([Vector3(x, SEAL.x, half), Vector3(x, SEAL.x, -half), Vector3(x - 0.024, SEAL.x, -half), Vector3(x - 0.024, SEAL.x, half)])], 0.007, 0.45, PackedVector3Array([Vector3.RIGHT, Vector3.UP]))
	kit.stain_along(Vector3(x, SEAL.x, -half), Vector3(x, SEAL.x, half), 0.030, 0.45)
	kit.stain_along(Vector3(x, FLOOR, -half), Vector3(x, FLOOR, half), 0.075, 0.65)


static func _posts(kit: Kit) -> void:
	var plan := _outline()
	for k in 4:
		var part := plan.slice(k * 6, k * 6 + 6)
		var faces: Array[PackedVector3Array] = []
		var outs := PackedVector3Array()
		for j in 5:
			faces.append(PackedVector3Array([_at(part[j], FLOOR - 0.004), _at(part[j + 1], FLOOR - 0.004), _at(part[j + 1], SEAL.x), _at(part[j], SEAL.x)]))
			outs.append(_at((part[j] + part[j + 1]) * 0.5 - (part[0] + part[5]) * 0.45, 0.0))
		var cap := PackedVector3Array()
		for p in part:
			cap.append(_at(p, SEAL.x))
		faces.append(cap)
		outs.append(Vector3.UP)
		kit.use(Stuff.PAINT, ORANGE, 0.66, 0.55)
		kit.solid(faces, 0.008, 0.0, outs)
		for j in range(1, 5):
			kit.scuff(_at(part[j], FLOOR), _at(part[j], SEAL.x), outs[j - 1].normalized() + outs[j].normalized(), 0.66, 0.012)
		for foot in part:
			kit.stain(_at(foot, FLOOR + 0.02), kit.rand(0.08, 0.17), 0.62)
		for j in 5:
			kit.stain_along(_at(part[j], SEAL.x), _at(part[j + 1], SEAL.x), 0.022, 0.40)


# --- the lid ---

static func _lid(kit: Kit) -> void:
	var plan := _outline()
	kit.use(Stuff.RUBBER, DARK, 0.0, 0.45)
	kit.clean(0.5)
	kit.carve(_moved_in(plan, 0.009), SEAL.x - 0.003, SEAL.y + 0.003, 0, 0.002, 0.0)
	var top := _moved_in(plan, BEVEL)
	var sunk := Kit.oct(SUNK.x * 2.0, SUNK.y * 2.0, SUNK_CUT)
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var n := plan.size()
	for k in n:
		var a := plan[k]
		var b := plan[(k + 1) % n]
		var c := top[(k + 1) % n]
		var d := top[k]
		var out := Vector3(b.y - a.y, 0.0, a.x - b.x) * (1.0 if not Geometry2D.is_polygon_clockwise(plan) else -1.0)
		faces.append(PackedVector3Array([_at(a, SEAL.y), _at(b, SEAL.y), _at(b, LID_BEVEL), _at(a, LID_BEVEL)]))
		outs.append(out)
		faces.append(PackedVector3Array([_at(a, LID_BEVEL), _at(b, LID_BEVEL), _at(c, LID), _at(d, LID)]))
		outs.append(out)
	var rims: Array[PackedVector2Array] = []
	for k in 4:
		var part := top.slice(k * 6, k * 6 + 6)
		var next := top[(k * 6 + 6) % n]
		var way := (part[2] + part[3]).sign()
		var by_front := Vector2(SUNK.x - SUNK_CUT, SUNK.y) * way
		var by_end := Vector2(SUNK.x, SUNK.y - SUNK_CUT) * way
		var first := by_front if k % 2 == 0 else by_end
		var last := by_end if k % 2 == 0 else by_front
		rims.append(PackedVector2Array([part[0], part[1], part[2], first]))
		rims.append(PackedVector2Array([first, part[2], part[3], last]))
		rims.append(PackedVector2Array([last, part[3], part[4], part[5]]))
		var over := last * (Vector2(1.0, -1.0) if k % 2 == 0 else Vector2(-1.0, 1.0))
		rims.append(PackedVector2Array([part[5], next, over, last]))
	for rim in rims:
		var face := PackedVector3Array()
		for p in rim:
			face.append(_at(p, LID))
		faces.append(face)
		outs.append(Vector3.UP)
	for k in sunk.size():
		var a := sunk[k]
		var b := sunk[(k + 1) % sunk.size()]
		faces.append(PackedVector3Array([_at(a, LID), _at(b, LID), _at(b, LID - SUNK_DEEP), _at(a, LID - SUNK_DEEP)]))
		outs.append(-_at(a + b, 0.0))
	var seal := _moved_in(plan, 0.012)
	for k in n:
		faces.append(PackedVector3Array([_at(plan[k], SEAL.y), _at(plan[(k + 1) % n], SEAL.y), _at(seal[(k + 1) % n], SEAL.y), _at(seal[k], SEAL.y)]))
		outs.append(Vector3.DOWN)
	kit.use(Stuff.PAINT, ORANGE, 0.70, 0.55)
	kit.solid(faces, 0.009, 0.0, outs)
	for k in n:
		var a := plan[k]
		var b := plan[(k + 1) % n]
		var out := _at(a + b, 0.0).normalized()
		kit.scuff(_at(a, LID_BEVEL), _at(b, LID_BEVEL), out + Vector3.UP * 0.6, 0.72)
		kit.scuff(_at(top[k], LID), _at(top[(k + 1) % n], LID), out * 0.4 + Vector3.UP, 0.62)
		kit.scuff(_at(a, SEAL.y), _at(b, SEAL.y), out, 0.45)
	for k in sunk.size():
		kit.scuff(_at(sunk[k], LID), _at(sunk[(k + 1) % sunk.size()], LID), Vector3.UP, 0.62)
	# The corners take the knocks, the front ones most.
	for k in 4:
		var part := plan.slice(k * 6 + 1, k * 6 + 5)
		var bare := 1.15 if part[0].y > 0.0 else 0.85
		for j in 3:
			var out := _at(part[j] + part[j + 1], 1.0)
			kit.rub(_at(part[j], LID_BEVEL + 0.012), _at(part[j + 1], LID_BEVEL + 0.012), out, 0.036, bare)
		for j: int in [1, 2]:
			kit.rub(_at(part[j], LID_BEVEL), _at(part[j], SEAL.y + 0.02), _at(part[j], 0.0), 0.024, bare * 0.75)
	var floor_face := PackedVector3Array()
	for p in sunk:
		floor_face.append(_at(p, LID - SUNK_DEEP))
	kit.use(Stuff.PAINT, CREAM, 0.10)
	kit.plane(floor_face, Vector3.UP)
	for k in sunk.size():
		kit.stain_along(floor_face[k], floor_face[(k + 1) % sunk.size()], 0.030, 0.55)
	for q: Vector2 in [Vector2(-0.552, -0.388), Vector2(-0.206, -0.392), Vector2(0.200, -0.392), Vector2(0.544, -0.390), Vector2(-0.556, -0.008), Vector2(0.552, -0.008), Vector2(-0.552, 0.374), Vector2(-0.210, 0.378), Vector2(0.196, 0.374), Vector2(0.542, 0.372)]:
		kit.sunk_screw(_at(q, LID - SUNK_DEEP), Vector3.UP)


# The strap that follows the lid's edge under a latch or a hinge, let in between two dark gaps.
static func _strap(kit: Kit) -> void:
	var back := 0.476 - WALL.y
	for layer: Vector3 in [Vector3(0.0012, STRAP + 0.0055, 0.0), Vector3(0.0050, STRAP, 0.0022)]:
		if layer.z > 0.0:
			_zinc(kit, 0.12)
		else:
			kit.use(Stuff.PAINT, DARK, 0.0, 0.2)
			kit.clean(0.4)
		var up := layer.x
		var line := PackedVector2Array([Vector2(back + (0.0 if layer.z > 0.0 else -0.005), LID + up), Vector2(-BEVEL + up * 0.40, LID + up), Vector2(up, LID_BEVEL + up * 0.42), Vector2(up, SEAL.y - 0.002)])
		var outline := line.duplicate()
		for k in range(3, -1, -1):
			outline.append(line[k] + [Vector2(0.0, -0.010), Vector2(-0.007, -0.010), Vector2(-0.010, -0.007), Vector2(-0.010, 0.0)][k])
		_across(kit, outline, -layer.y, layer.y, layer.z, 0.6)


# An over-centre latch in front of the wall: its strap on the lid with a hook, the wire loop, and the lever on its plate.
static func _latch(kit: Kit) -> void:
	_strap(kit)
	_zinc(kit, 0.04)
	_across(kit, PackedVector2Array([Vector2(0.004, 1.238), Vector2(0.020, 1.239), Vector2(0.032, 1.232), Vector2(0.038, 1.219), Vector2(0.038, 1.190), Vector2(0.033, 1.179), Vector2(0.024, 1.176), Vector2(0.024, 1.183), Vector2(0.030, 1.191),
		Vector2(0.030, 1.216), Vector2(0.025, 1.226), Vector2(0.018, 1.231), Vector2(0.004, 1.231)]), -0.037, 0.037, 0.0015, 0.5)
	_zinc(kit, 0.10)
	var loop := PackedVector3Array([Vector3(-0.062, 1.206, 0.021), Vector3(0.062, 1.206, 0.021), Vector3(0.062, 1.130, 0.034), Vector3(0.062, 1.062, 0.028), Vector3(-0.062, 1.062, 0.028), Vector3(-0.062, 1.130, 0.034), Vector3(-0.062, 1.206, 0.021)])
	kit.tube(Kit.bend(loop, 0.020, 4), 0.0056, 8, 0.0, 0, true)
	_zinc(kit, -0.10)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.prism(PackedVector2Array([Vector2(-STRAP, -SEAL.x + 0.002), Vector2(STRAP, -SEAL.x + 0.002), Vector2(STRAP, -0.956), Vector2(STRAP - 0.024, -0.930), Vector2(-STRAP + 0.024, -0.930), Vector2(-STRAP, -0.956)]), 0.0, 0.0050, 1, 0.0022, 0.6)
	kit.pop()
	_lever(kit)
	kit.stain(Vector3(0.0, 0.935, 0.004), 0.11, 0.55)
	kit.stain_along(Vector3(-STRAP, 0.95, 0.002), Vector3(-STRAP, 1.12, 0.002), 0.018, 0.50)
	kit.stain_along(Vector3(STRAP, 0.95, 0.002), Vector3(STRAP, 1.12, 0.002), 0.018, 0.50)


static func _lever(kit: Kit) -> void:
	const WIDE := 0.036
	var plan := func(half: float, near: float, far: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-half, far), Vector2(half, far), Vector2(half, near), Vector2(-half, near)])
	_zinc(kit)
	kit.tiers([plan.call(0.026, 0.010, 0.019), plan.call(0.0335, 0.007, 0.024), plan.call(WIDE, 0.006, 0.040), plan.call(WIDE, 0.006, 0.042)], [0.940, 0.968, 1.060, 1.108], 3, 0.0030, 0.6)
	kit.drum(Vector3(-WIDE, 1.106, 0.024), Vector3.RIGHT, 0.0182, WIDE * 2.0, 0.002, 0.6, 14, 3)
	kit.use(Stuff.PAINT, DARK, 0.0, 0.2)
	kit.clean(0.3)
	for x: float in [-0.0225, 0.0225]:
		kit.block(Vector3(x, 1.096, 0.0400), Vector3(0.0062, 0.030, 0.0050), 0.0, 0.0)
		kit.drum(Vector3(x - 0.0031, 1.106, 0.024), Vector3.RIGHT, 0.0188, 0.0062, 0.0, 0.0, 14, 3)
	kit.stain_along(Vector3(-0.030, 0.972, 0.024), Vector3(0.030, 0.972, 0.024), 0.010, 0.55)


# A hinge in front of the wall: its strap on the lid, its leaf on the wall and the barrel between them.
static func _hinge(kit: Kit) -> void:
	_strap(kit)
	_zinc(kit, 0.02)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	kit.prism(PackedVector2Array([Vector2(-STRAP, -SEAL.x + 0.002), Vector2(STRAP, -SEAL.x + 0.002), Vector2(STRAP, -0.986), Vector2(STRAP - 0.024, -0.960), Vector2(-STRAP + 0.024, -0.960), Vector2(-STRAP, -0.986)]), 0.0, 0.0050, 1, 0.0022, 0.6)
	kit.pop()
	for k in 3:
		_zinc(kit, 0.10 if k == 1 else 0.02)
		kit.drum(Vector3(-STRAP + 0.0005 + k * STRAP * 2.0 / 3.0, (SEAL.x + SEAL.y) * 0.5, 0.016), Vector3.RIGHT, 0.0165, STRAP * 2.0 / 3.0 - 0.001, 0.002, 0.6, 14, 3)
	kit.use(Stuff.BRUSHED, Color("aaa79f"), 0.2, 0.45)
	kit.clean(0.4)
	for q: Vector2 in [Vector2(-0.038, 1.068), Vector2(0.038, 1.068), Vector2(0.0, 1.000), Vector2(-0.038, 1.202), Vector2(0.038, 1.202)]:
		kit.bolt(Vector3(q.x, q.y, 0.005), Vector3.BACK, 0.0085, 0.3)
	kit.stain(Vector3(0.0, 0.965, 0.004), 0.10, 0.50)


# --- what hangs on it ---

# The drop handle on the wall at +x: a bent sheet over its upper bar, the flat ring, and a rubber grip on the lower bar.
static func _handle(kit: Kit) -> void:
	kit.push(Transform3D(Basis.IDENTITY, Vector3(WALL.x, 0.0, HANDLE_AT)))
	kit.use(Stuff.BRUSHED, Color("d8d5d0"), 0.30, 0.34)
	kit.push(Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO))
	kit.carve(PackedVector2Array([Vector2(-0.002, 0.952), Vector2(0.036, 0.952), Vector2(0.054, 0.935), Vector2(0.054, 0.874), Vector2(0.046, 0.870), Vector2(0.046, 0.931), Vector2(0.033, 0.943), Vector2(-0.002, 0.943)]), -0.158, 0.158, 3, 0.0030, 0.6)
	kit.pop()
	kit.use(Stuff.BRUSHED, Color("efeeea"), 0.30, 0.34)
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(0.0, 0.8075, 0.0)))
	kit.frame(Kit.rounded(Vector2(0.450, 0.235), 0.070, 3), Kit.rounded(Vector2(0.338, 0.147), 0.036, 3), 0.020, 0.044, 3, 0.0060, 0.6)
	kit.pop()
	kit.use(Stuff.RUBBER, GRIP, 0.10, 0.40)
	kit.drum(Vector3(0.032, 0.7125, -0.134), Vector3.BACK, 0.0270, 0.268, 0.004, 0.6, 16, 3)
	kit.stain(Vector3(0.050, 0.730, 0.05), 0.050, 0.55)
	kit.stain(Vector3(0.050, 0.730, -0.04), 0.045, 0.45)
	kit.stain_along(Vector3(0.0, 0.952, -0.15), Vector3(0.0, 0.952, 0.15), 0.020, 0.50)
	kit.stain_along(Vector3(0.0, 0.680, -0.20), Vector3(0.0, 0.680, 0.20), 0.070, 0.45)
	kit.pop()


# The plain light panel in the front, between the latches.
static func _panel(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.0015, WALL.y)))
	_zinc(kit, 0.06)
	kit.frame(Kit.oct(0.262, 0.122, 0.020), Kit.oct(0.228, 0.088, 0.014), 0.0, 0.0125, 1, 0.0030, 0.6)
	kit.use(Stuff.PAINT, CYAN, 0.0, 0.70)
	kit.light(0.42, 0.05)
	var pane := PackedVector3Array()
	for p in Kit.oct(0.230, 0.090, 0.014):
		pane.append(Vector3(p.x, 0.0050, p.y))
	kit.plane(pane, Vector3.UP)
	kit.pop()
	kit.stain_along(Vector3(-0.12, 0.940, WALL.y), Vector3(0.12, 0.940, WALL.y), 0.022, 0.45)
