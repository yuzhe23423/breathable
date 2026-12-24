extends RefCounted
## The storage locker: two cream doors with air holes along their top and an orange belt near their foot, under an orange lid, on a
## dark steel plinth bolted down at its corners. Measured off the approved picture; its cables stay away, as agreed on the card.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024
## The picture's units in metres.
const SCALE := 0.96

const CREAM := Color("e0d4be")
const ORANGE := Color("b8510d")
const STEEL := Color("595752")
const FOOT := Color("57534e")
const ZINC := Color("9a9793")
const GAP_TONE := Color("1f1b17")
const CYAN := Color("006f80")

## The case: half its width and depth, and what its corners take off each side.
const CASE := Vector2(0.660, 0.467)
const CUT := Vector2(0.101, 0.090)
## Its heights: the bevel round its foot, the belt, the joint under the air holes and the top.
const FOOT_LOW := 0.2105
const FOOT_HIGH := 0.248
const FOOT_IN := 0.0175
const BELT := Vector2(0.377, 0.463)
const JOINT := 1.869
const TOP := 2.0834
const GAP := 0.0035
## The slit between the doors: where the left one ends and the right one begins, and how deep it goes.
const SLIT := Vector2(-0.018, 0.020)
const SLIT_DEEP := 0.060
const EDGE_DEEP := 0.018
const DOOR_ROUND := 0.007
## The air holes: heights of both rows, then for each door where each hole begins and ends.
const HOLE_ROWS: Array[float] = [1.9195, 1.955, 1.983, 2.0185]
const HOLES_LEFT: Array[float] = [-0.513, -0.455, -0.430, -0.360, -0.336, -0.265, -0.2405, -0.1725, -0.1455, -0.0885]
const HOLES_RIGHT: Array[float] = [0.074, 0.132, 0.158, 0.226, 0.2505, 0.319, 0.343, 0.414, 0.437, 0.498]
const HOLE_DEEP := 0.0175
## The lid and the plinth: half their width and depth, what their corners take off, their heights, and how far the bevel draws in.
const LID := Vector2(0.6546, 0.4754)
const LID_CUT := Vector2(0.1015, 0.0951)
const LID_LOW := 2.0914
const LID_EDGE := 2.1346
const LID_TOP := 2.1918
const LID_IN := 0.044
const PLINTH := Vector2(0.719, 0.512)
const PLINTH_CUT := Vector2(0.153, 0.1315)
const PLINTH_EDGE := 0.1225
const PLINTH_TOP := 0.1895
const PLINTH_IN := 0.051
const ANCHOR := Vector2(0.670, 0.485)
const PANE := Rect2(0.133, 1.591, 0.3115, 0.143)


static func build(kit: Kit) -> void:
	kit.neat = true
	kit.push(Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO))
	_plinth(kit)
	_core(kit)
	_case(kit)
	_lid(kit)
	_doors(kit)
	_back(kit)
	kit.pop()


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


# The eight-cornered ground plan `half` wide and deep, its corners cut by `cut`, all of it drawn in by `inset`.
static func _plan(half: Vector2, cut: Vector2, inset := 0.0) -> PackedVector2Array:
	var h := half - Vector2.ONE * inset
	var c := half - cut
	return PackedVector2Array([Vector2(-c.x, h.y), Vector2(c.x, h.y), Vector2(h.x, c.y), Vector2(h.x, -c.y), Vector2(c.x, -h.y), Vector2(-c.x, -h.y), Vector2(-h.x, -c.y), Vector2(-h.x, c.y)])


static func _chip_round(kit: Kit, plan: PackedVector2Array, y: float, up: float, power: float, reach := 0.011) -> void:
	for k in plan.size():
		var a := _at(plan[k], y)
		var b := _at(plan[(k + 1) % plan.size()], y)
		kit.scuff(a, b, ((a + b) * Vector3(1.0, 0.0, 1.0)).normalized() + Vector3.UP * up, power, reach)


# --- the plinth ---

static func _plinth(kit: Kit) -> void:
	kit.use(Stuff.PAINT, STEEL, 0.62, 0.50)
	kit.clean(0.7)
	var edge := _plan(PLINTH, PLINTH_CUT)
	var top := _plan(PLINTH, PLINTH_CUT, PLINTH_IN)
	kit.tiers([_plan(PLINTH, PLINTH_CUT, 0.004), edge, edge, top], [0.0, 0.006, PLINTH_EDGE, PLINTH_TOP], 1, 0.007, 0.0)
	_chip_round(kit, edge, PLINTH_EDGE, 0.8, 1.05, 0.024)
	_chip_round(kit, top, PLINTH_TOP, 2.0, 0.50, 0.012)
	for k in edge.size():
		var out := _at(edge[k], 0.0).normalized()
		kit.scuff(_at(edge[k], 0.0), _at(edge[k], PLINTH_EDGE), out, 0.80, 0.014)
		kit.scuff(_at(edge[k], PLINTH_EDGE), _at(top[k], PLINTH_TOP), out + Vector3.UP, 0.85, 0.013)
		var a := _at(edge[k], 0.0)
		var b := _at(edge[(k + 1) % edge.size()], 0.0)
		kit.stain_along(a, b, 0.040, 0.80)
		var c := _at(top[k], PLINTH_TOP - 0.01)
		var d := _at(top[(k + 1) % top.size()], PLINTH_TOP - 0.01)
		kit.stain_along(c, d, 0.040, 0.85)
		if a.distance_to(b) > 0.5:
			for j in 4:
				kit.stain(c.lerp(d, kit.rand(0.05, 0.95)) - Vector3.UP * kit.rand(0.0, 0.08), kit.rand(0.07, 0.16), kit.rand(0.60, 0.95))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.anchor(Vector2(ANCHOR.x * x, ANCHOR.y * z), 0.099, FOOT, ZINC)


# --- the case ---

# The outline of a door at `inset`: from the case's side round the corner to the slit (`side` -1) or back (1).
static func _door_line(side: float, inset := 0.0) -> PackedVector2Array:
	var edge := SLIT.x if side < 0.0 else SLIT.y
	var line := PackedVector2Array([Vector2((CASE.x - inset) * side, CASE.y - CUT.y), Vector2((CASE.x - CUT.x) * side, CASE.y - inset), Vector2(edge + DOOR_ROUND * side, CASE.y - inset), Vector2(edge, CASE.y - inset - DOOR_ROUND), Vector2(edge, CASE.y - inset - EDGE_DEEP)])
	if side > 0.0:
		line.reverse()
	return line


# The outline of both sides and the back.
static func _rest_line(inset := 0.0) -> PackedVector2Array:
	var z := CASE.y - CUT.y
	return PackedVector2Array([Vector2(CASE.x - inset, z - GAP), Vector2(CASE.x - inset, -z), Vector2(CASE.x - CUT.x, -CASE.y + inset), Vector2(-CASE.x + CUT.x, -CASE.y + inset), Vector2(-CASE.x + inset, -z), Vector2(-CASE.x + inset, z - GAP)])


# Sheet standing along `lines` (x, z; one for each height in `ys`), its outside on the left as they run, with the thickness that shows in the
# gaps round it. `holes` names where holes begin and end in x on its front, between every second pair of heights.
static func _strip(kit: Kit, lines: Array[PackedVector2Array], ys: Array[float], lip := 0.0115, holes: Array[float] = []) -> void:
	const THICK := 0.018
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var count := lines[0].size()
	for k in count - 1:
		var a := lines[0][k]
		var b := lines[0][k + 1]
		var out := Vector3(a.y - b.y, 0.0, b.x - a.x).normalized()
		var cuts: Array[float] = [0.0, 1.0]
		var holed := not holes.is_empty() and out.z > 0.99
		if holed:
			cuts = [0.0]
			for x in holes:
				cuts.append((x - a.x) / (b.x - a.x))
			cuts.append(1.0)
		for i in cuts.size() - 1:
			for j in ys.size() - 1:
				var p := _at(lines[j][k].lerp(lines[j][k + 1], cuts[i]), ys[j])
				var q := _at(lines[j][k].lerp(lines[j][k + 1], cuts[i + 1]), ys[j])
				var r := _at(lines[j + 1][k].lerp(lines[j + 1][k + 1], cuts[i + 1]), ys[j + 1])
				var s := _at(lines[j + 1][k].lerp(lines[j + 1][k + 1], cuts[i]), ys[j + 1])
				if holed and i % 2 == 1 and j % 2 == 1:
					var deep := Vector3.FORWARD * HOLE_DEEP
					for side: Array in [[p, q, Vector3.UP], [r, s, Vector3.DOWN], [p, s, Vector3.RIGHT], [q, r, Vector3.LEFT]]:
						faces.append(PackedVector3Array([side[0], side[1], side[1] + deep, side[0] + deep]))
						outs.append(side[2])
				else:
					faces.append(PackedVector3Array([p, q, r, s]))
					outs.append(out)
			for end: Array in [[0, Vector3.DOWN], [ys.size() - 1, Vector3.UP]]:
				var line := lines[end[0]]
				var p := _at(line[k].lerp(line[k + 1], cuts[i]), ys[end[0]])
				var q := _at(line[k].lerp(line[k + 1], cuts[i + 1]), ys[end[0]])
				faces.append(PackedVector3Array([p, q, q - out * THICK, p - out * THICK]))
				outs.append(end[1])
	for end: Array in [[0, 1], [count - 1, count - 2]]:
		var from := lines[0][end[0]]
		var way := (lines[0][end[1]] - from).normalized()
		var inward := Vector2(-from.x, 0.0).normalized() * THICK
		for j in ys.size() - 1:
			faces.append(PackedVector3Array([_at(lines[j][end[0]], ys[j]), _at(lines[j][end[0]] + inward, ys[j]), _at(lines[j + 1][end[0]] + inward, ys[j + 1]), _at(lines[j + 1][end[0]], ys[j + 1])]))
			outs.append(_at(-way, 0.0))
	kit.solid(faces, lip, 0.0, outs)


# What is dark behind the gaps: a hull just inside the sheet, open where the slit between the doors goes deeper.
static func _core(kit: Kit) -> void:
	const IN := 0.016
	kit.use(Stuff.PAINT, GAP_TONE, 0.0, 0.3)
	kit.clean(0.3)
	var plan := _plan(CASE, CUT, IN)
	for k in range(1, 8):
		var a := plan[k]
		var b := plan[(k + 1) % 8]
		kit.plane(PackedVector3Array([_at(a, FOOT_HIGH), _at(b, FOOT_HIGH), _at(b, TOP - 0.004), _at(a, TOP - 0.004)]), Vector3(b.y - a.y, 0.0, a.x - b.x) * signf((b.y - a.y) * (a.x + b.x) + (a.x - b.x) * (a.y + b.y)))
	for x: Vector2 in [Vector2(plan[0].x, SLIT.x - 0.002), Vector2(SLIT.y + 0.002, plan[1].x)]:
		for y: Vector2 in [Vector2(FOOT_HIGH, JOINT + 0.02), Vector2(HOLE_ROWS[3] + 0.02, TOP - 0.004)]:
			kit.plane(PackedVector3Array([Vector3(x.x, y.x, CASE.y - IN), Vector3(x.y, y.x, CASE.y - IN), Vector3(x.y, y.y, CASE.y - IN), Vector3(x.x, y.y, CASE.y - IN)]), Vector3.BACK)
	var z := CASE.y - SLIT_DEEP
	for x: float in [SLIT.x - 0.001, SLIT.y + 0.001]:
		kit.plane(PackedVector3Array([Vector3(x, FOOT_LOW, z), Vector3(x, FOOT_LOW, CASE.y - EDGE_DEEP + 0.001), Vector3(x, TOP, CASE.y - EDGE_DEEP + 0.001), Vector3(x, TOP, z)]), Vector3.RIGHT if x < 0.0 else Vector3.LEFT)
	kit.plane(PackedVector3Array([Vector3(SLIT.x - 0.004, FOOT_LOW, z), Vector3(SLIT.y + 0.004, FOOT_LOW, z), Vector3(SLIT.y + 0.004, TOP, z), Vector3(SLIT.x - 0.004, TOP, z)]), Vector3.BACK)
	kit.prism(_plan(CASE, CUT, 0.045), PLINTH_TOP - 0.004, FOOT_LOW + 0.006, 0, 0.002, 0.0)
	kit.prism(_plan(CASE, CUT, 0.004), TOP - 0.001, LID_LOW + 0.008, 1, 0.001, 0.0)


static func _case(kit: Kit) -> void:
	var front := CASE.y - CUT.y
	for part in 3:
		var side: float = [-1.0, 1.0, 0.0][part]
		var line := func(inset: float) -> PackedVector2Array: return _rest_line(inset) if side == 0.0 else _door_line(side, inset)
		var full: PackedVector2Array = line.call(0.0)
		kit.use(Stuff.PAINT, CREAM, 0.14)
		_strip(kit, [line.call(FOOT_IN), full, full], [FOOT_LOW, FOOT_HIGH, BELT.x - GAP])
		if side == 0.0:
			_strip(kit, [full, full], [BELT.y + GAP, TOP])
		else:
			_strip(kit, [full, full], [BELT.y + GAP, JOINT - GAP * 0.5])
			var ys: Array[float] = [JOINT + GAP * 0.5]
			ys.append_array(HOLE_ROWS)
			ys.append(TOP)
			_strip(kit, [full, full, full, full, full, full], ys, 0.0075, HOLES_LEFT if side < 0.0 else HOLES_RIGHT)
		kit.use(Stuff.PAINT, ORANGE, 0.62, 0.55)
		var belt: PackedVector2Array = line.call(0.0015)
		_strip(kit, [belt, belt], [BELT.x, BELT.y], 0.0095)
		for k in belt.size() - 1:
			var out := Vector3(belt[k].y - belt[k + 1].y, 0.0, belt[k + 1].x - belt[k].x).normalized()
			kit.scuff(_at(belt[k], BELT.y), _at(belt[k + 1], BELT.y), out + Vector3.UP * 0.4, 0.55, 0.008)
			kit.scuff(_at(belt[k], BELT.x), _at(belt[k + 1], BELT.x), out - Vector3.UP * 0.4, 0.50, 0.007)
	# chips and rust: along the upright corners, over the belt and round the foot
	for x: float in [-1.0, 1.0]:
		for spot: Array in [[Vector2((CASE.x - CUT.x) * x, CASE.y), 1.0], [Vector2(CASE.x * x, front), 1.0], [Vector2(CASE.x * x, -front), 0.85], [Vector2((CASE.x - CUT.x) * x, -CASE.y), 0.85]]:
			var p: Vector2 = spot[0]
			kit.scuff(_at(p, FOOT_HIGH), _at(p, TOP), _at(p, 0.0).normalized(), float(spot[1]), 0.0068)
			kit.rub(_at(p, BELT.x), _at(p, BELT.y), _at(p, 0.0).normalized(), 0.013, 0.95)
			kit.rub(_at(p, TOP - 0.09), _at(p, TOP), _at(p, 0.0).normalized(), 0.020, 0.80)
			kit.rub(_at(p, BELT.x - 0.05), _at(p, FOOT_LOW), _at(p, 0.0).normalized(), 0.014, 0.70)
	for x: float in [SLIT.x - 0.004, SLIT.y + 0.004]:
		kit.scuff(Vector3(x, FOOT_HIGH, CASE.y - 0.004), Vector3(x, TOP, CASE.y - 0.004), Vector3(-signf(x), 0.0, 1.0), 1.15, 0.0062)
		kit.stain_along(Vector3(x, FOOT_LOW, CASE.y), Vector3(x, TOP, CASE.y), 0.018, 0.85)
	var plan := _plan(CASE, CUT)
	for k in 8:
		var a := plan[k]
		var b := plan[(k + 1) % 8]
		kit.stain_along(_at(a, FOOT_LOW), _at(b, FOOT_LOW), 0.075, 1.05)
		kit.stain_along(_at(a, BELT.x - 0.004), _at(b, BELT.x - 0.004), 0.028, 0.85)
		kit.stain_along(_at(a, BELT.y + 0.004), _at(b, BELT.y + 0.004), 0.022, 0.80)
		kit.stain_along(_at(a, TOP), _at(b, TOP), 0.040, 0.95)
		if k != 3 and k != 4 and k != 5:
			kit.stain_along(_at(a, JOINT), _at(b, JOINT), 0.022, 0.80)
		for j in (5 if a.distance_to(b) > 0.4 else 2):
			var p := a.lerp(b, kit.rand(0.04, 0.96))
			kit.stain(_at(p, kit.rand(0.22, 0.36)), kit.rand(0.05, 0.12), kit.rand(0.60, 0.90))
			if j < 3:
				kit.stain(_at(a.lerp(b, kit.rand(0.04, 0.96)), kit.rand(0.48, 0.70)), kit.rand(0.10, 0.22), kit.rand(0.42, 0.62))
	for k in 7:
		var x := kit.rand(-0.55, 0.55)
		kit.drip(Vector3(x, JOINT, CASE.y), Vector3(x, JOINT, CASE.y), kit.rand(0.15, 0.45), 0.016, 0.72)
	for z: float in [-0.30, -0.17, -0.02, 0.09, 0.26]:
		for x: float in [-1.0, 1.0]:
			kit.drip(Vector3(CASE.x * x, TOP, z), Vector3(CASE.x * x, TOP, z), 0.5, 0.030, kit.rand(0.45, 0.62))
			kit.drip(Vector3(CASE.x * x, JOINT - 0.004, z), Vector3(CASE.x * x, JOINT - 0.004, z), kit.rand(0.8, 1.5), kit.rand(0.035, 0.070), kit.rand(0.42, 0.60))
	for p: Vector2 in [Vector2(front, CASE.x), Vector2(front, -CASE.x)]:
		kit.stain_along(Vector3(p.y, BELT.y, p.x), Vector3(p.y, TOP, p.x), 0.016, 0.85)


static func _lid(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.68, 0.36)
	var low := _plan(LID, LID_CUT, 0.004)
	var edge := _plan(LID, LID_CUT)
	var top := _plan(LID, LID_CUT, LID_IN)
	kit.tiers([low, edge, edge, top], [LID_LOW, LID_LOW + 0.005, LID_EDGE, LID_TOP], 3, 0.008, 0.0)
	_chip_round(kit, edge, LID_EDGE, 0.7, 0.95, 0.014)
	_chip_round(kit, top, LID_TOP, 2.2, 0.70)
	_chip_round(kit, edge, LID_LOW + 0.004, -0.5, 0.62, 0.009)
	for k in top.size():
		var a := _at(top[k], LID_TOP)
		var b := _at(top[(k + 1) % top.size()], LID_TOP)
		kit.stain_along(a, b, 0.055 if a.z + b.z > 0.6 else 0.120, 0.55 if a.z + b.z > 0.6 else 0.85)
	for k in 9:
		kit.stain(Vector3(kit.rand(-0.5, 0.5), LID_TOP, kit.rand(-0.36, 0.25)), kit.rand(0.10, 0.26), kit.rand(0.35, 0.62))
	for k in edge.size():
		var out := _at(edge[k], 0.0).normalized()
		var bare := 1.15 if edge[k].y > 0.0 else 0.80
		kit.rub(_at(edge[k], LID_LOW), _at(edge[k], LID_EDGE), out, 0.018, bare)
		kit.rub(_at(edge[k], LID_EDGE), _at(edge[k], LID_EDGE).lerp(_at(top[k], LID_TOP), 0.45), out + Vector3.UP, 0.022, bare)
		kit.scuff(_at(edge[k], LID_EDGE), _at(top[k], LID_TOP), out + Vector3.UP, 0.70)


# --- what the doors carry ---

static func _doors(kit: Kit) -> void:
	var z := CASE.y
	for row in 2:
		var y := (HOLE_ROWS[row * 2] + HOLE_ROWS[row * 2 + 1]) * 0.5
		for holes: Array[float] in [HOLES_LEFT, HOLES_RIGHT]:
			for k in 5:
				kit.mark("mesh", Vector3((holes[k * 2] + holes[k * 2 + 1]) * 0.5, y, z - HOLE_DEEP + 0.001), Vector3.BACK, 0.082, Vector3.UP, 0.4)
				kit.stain_along(Vector3(holes[k * 2], HOLE_ROWS[row * 2], z), Vector3(holes[k * 2 + 1], HOLE_ROWS[row * 2], z), 0.018, 0.85)
				if (k + row) % 3 == 0:
					var x := kit.rand(holes[k * 2], holes[k * 2 + 1])
					kit.drip(Vector3(x, HOLE_ROWS[row * 2], z), Vector3(x, HOLE_ROWS[row * 2], z), kit.rand(0.04, 0.10), 0.012, 0.85)
	for s: Vector2 in [Vector2(-0.516, 1.814), Vector2(-0.082, 1.814), Vector2(0.071, 1.814), Vector2(0.505, 1.814), Vector2(-0.516, 0.518), Vector2(-0.081, 0.518), Vector2(0.072, 0.518), Vector2(0.507, 0.518)]:
		kit.sunk_screw(_at3(s, z), Vector3.BACK, 0.0205, 1.0)
		kit.stain(_at3(s, z), 0.055, 1.0)
		kit.drip(_at3(s, z), _at3(s, z), kit.rand(0.06, 0.22), 0.014, 0.75)
	_pane(kit)
	for x: float in [-0.106, 0.106]:
		_handle(kit, x)


static func _at3(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


# The light panel in the right door: plain cyan in its dark bezel.
static func _pane(kit: Kit) -> void:
	var middle := PANE.get_center()
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(middle.x, middle.y, CASE.y)))
	kit.use(Stuff.RUBBER, Color("1c1d1e"), 0.05, 0.62)
	kit.clean(0.4)
	kit.frame(Kit.rounded(PANE.size + Vector2.ONE * 0.022, 0.024, 4), Kit.rounded(PANE.size - Vector2.ONE * 0.004, 0.013, 4), 0.0, 0.0050, 1, 0.0022, 0.0)
	kit.use(Stuff.PAINT, CYAN, 0.0, 0.5)
	kit.light(0.30, 0.05)
	kit.prism(Kit.rounded(PANE.size, 0.015, 4), 0.0, 0.0022, 1, 0.001, 0.0)
	kit.pop()
	var rim := Kit.rounded(PANE.size + Vector2.ONE * 0.026, 0.026, 2)
	for k in rim.size():
		var a := Vector3(middle.x + rim[k].x, middle.y + rim[k].y, CASE.y)
		var b := Vector3(middle.x + rim[(k + 1) % rim.size()].x, middle.y + rim[(k + 1) % rim.size()].y, CASE.y)
		kit.scuff(a, b, Vector3.BACK, 1.05, 0.0065)
		kit.stain_along(a, b, 0.016, 0.40)


# A door handle: a square orange bar bent back to the door at both ends, `x` its middle.
static func _handle(kit: Kit, x: float) -> void:
	const WIDE := 0.0165
	const LOW := 0.975
	const HIGH := 1.297
	var bow := PackedVector2Array([Vector2(-0.001, HIGH), Vector2(0.040, HIGH), Vector2(0.062, HIGH - 0.010), Vector2(0.075, HIGH - 0.033), Vector2(0.075, LOW + 0.033), Vector2(0.062, LOW + 0.010), Vector2(0.040, LOW), Vector2(-0.001, LOW),
		Vector2(-0.001, LOW + 0.030), Vector2(0.033, LOW + 0.030), Vector2(0.044, LOW + 0.042), Vector2(0.044, HIGH - 0.042), Vector2(0.033, HIGH - 0.030), Vector2(-0.001, HIGH - 0.030)])
	kit.push(Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(x, 0.0, CASE.y)))
	kit.use(Stuff.PAINT, ORANGE, 0.66, 0.55)
	kit.carve(bow, -WIDE, WIDE, 3, 0.0050, 0.0)
	for y: float in [-WIDE, WIDE]:
		for k in 7:
			var a := Vector3(bow[k].x, y, bow[k].y)
			var b := Vector3(bow[k + 1].x, y, bow[k + 1].y)
			var out := Vector3(bow[k].y - bow[k + 1].y, 0.0, bow[k + 1].x - bow[k].x).normalized()
			out *= signf(out.dot(Vector3(1.0, 0.0, signf(bow[k].y + bow[k + 1].y - LOW - HIGH) * 0.2)))
			kit.scuff(a, b, out + Vector3.UP * signf(y), 0.72, 0.0065)
	for k: int in [2, 3, 4, 5]:
		kit.rub(Vector3(bow[k].x, -WIDE, bow[k].y), Vector3(bow[k].x, WIDE, bow[k].y), Vector3(1.0, 0.0, signf(bow[k].y - 1.1)), 0.012, 0.95)
	kit.pop()
	for y: float in [HIGH - 0.015, LOW + 0.015]:
		kit.stain(Vector3(x, y, CASE.y), 0.080, 1.05)
		kit.stain(Vector3(x + 0.03, y - 0.03, CASE.y), 0.13, 0.78)
		kit.drip(Vector3(x, y - 0.015, CASE.y), Vector3(x, y - 0.015, CASE.y), 0.22, 0.026, 0.80)


# The back, which the picture doesn't show: one panel held by screws, with the maker's plate.
static func _back(kit: Kit) -> void:
	kit.push(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.27, -CASE.y)))
	kit.use(Stuff.PAINT, CREAM.darkened(0.02), 0.13)
	kit.prism(Kit.oct(0.98, 1.40, 0.034), 0.0, 0.006, 1, 0.0035, 0.5)
	for x: float in [-0.455, 0.455]:
		for z: float in [-0.665, -0.222, 0.222, 0.665]:
			kit.sunk_screw(Vector3(x, 0.006, z), Vector3.UP, 0.0165)
	kit.pop()
	kit.plate("plate_locker", Vector3(0.300, 0.720, -CASE.y - 0.006), Vector3.FORWARD, 0.210)
