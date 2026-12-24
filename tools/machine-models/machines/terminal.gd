extends RefCounted
## The command terminal: a desk of cream steel under an orange rim, its knee space lined with bare steel, a keyboard let into the
## front and a ribbed monitor that shows a map and lights the desk. Measured off the approved picture.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024

const CREAM := Color("e0d4be")
const ORANGE := Color("b8510d")
const STEEL := Color("aeb1b2")
const FOOT := Color("5a5651")
const ZINC := Color("9a9793")
const IRON := Color("3a3734")
const GAP_TONE := Color("1f1b17")
const HOSE := Color("ece8df")
const BLUE := Color("1b437f")
const RED := Color("8c201c")
const KEY := Color("313a3d")
const GLOW := Color("49d6e0")
## Where the light of the screen comes from, for what mirrors it.
const SHINE: Array[Vector3] = [Vector3(-0.16, 1.02, 0.10), Vector3(0.26, 1.02, 0.10)]

## The table's rim: half its width and depth, what its corners take off, and its heights: the band's two edges and the step on it.
const TABLE := Vector2(0.750, 0.442)
const TABLE_CUT := 0.117
const BAND := Vector2(0.687, 0.749)
const TRIM_IN := 0.013
const TRIM_TOP := 0.774
## The cream top inside it, and the bay for the keyboard: half its width, where it ends at the back and what its corners take off.
const TOP := Vector2(0.690, 0.394)
const TOP_CUT := 0.090
const TOP_HIGH := 0.757
const BAY := Vector2(0.386, 0.004)
const BAY_CUT := 0.033
const TRAY_FRONT := 0.383
const TRAY := Vector2(0.672, 0.740)
const SEAM := 0.306
## The plinth: half its width and depth, where the knee space cuts into it, and its heights.
const PLINTH := Vector2(0.772, 0.444)
const PLINTH_CUT := Vector2(0.124, 0.129)
const KNEE := 0.442
const KNEE_CUT := Vector2(0.062, 0.060)
const PLINTH_EDGE := 0.104
const PLINTH_TOP := 0.134
const PLINTH_IN := 0.043
const ANCHOR := Vector2(0.733, 0.408)
## The legs: half their width and depth, their cut corners, their inner edge, and the steel that lines the knee space.
const LEG := Vector2(0.729, 0.400)
const LEG_CUT := Vector2(0.094, 0.104)
const LEG_IN := 0.527
const LINING := 0.490
const BACK_WALL := 0.141
## The monitor: the middle of its face, how far it leans back, half its size and its screen's.
const FACE := Vector3(0.0, 1.152, -0.183)
const LEAN := 0.283
const MONITOR := Vector2(0.353, 0.2415)
const MONITOR_CUT := 0.0655
const MONITOR_DEEP := 0.092
const SCREEN := Vector2(0.317, 0.206)
const SCREEN_CUT := 0.044
const STAND := Vector3(0.0, 0.0, -0.229)


static func build(kit: Kit) -> void:
	kit.neat = true
	_plinth(kit)
	_legs(kit)
	_knee_space(kit)
	_table(kit)
	_tray(kit)
	_keys(kit)
	_hoses(kit)
	_stand(kit)
	_monitor(kit)
	_back(kit)


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _oct(half: Vector2, cut: Vector2, inset := 0.0) -> PackedVector2Array:
	var h := half - Vector2.ONE * inset
	var c := half - cut
	return PackedVector2Array([Vector2(-c.x, h.y), Vector2(c.x, h.y), Vector2(h.x, c.y), Vector2(h.x, -c.y), Vector2(c.x, -h.y), Vector2(-c.x, -h.y), Vector2(-h.x, -c.y), Vector2(-h.x, c.y)])


# --- the plinth and the legs ---

static func _plinth(kit: Kit) -> void:
	for side: float in [-1.0, 1.0]:
		kit.use(Stuff.PAINT, ORANGE, 0.70, 0.42)
		kit.clean(0.55)
		var line := func(inset: float) -> PackedVector2Array:
			var h := PLINTH - Vector2.ONE * inset
			var c := PLINTH - PLINTH_CUT
			var k := KNEE + inset
			var out := PackedVector2Array([Vector2(k, PLINTH.y - KNEE_CUT.y), Vector2(KNEE + KNEE_CUT.x, h.y), Vector2(c.x, h.y), Vector2(h.x, c.y), Vector2(h.x, -c.y), Vector2(c.x, -h.y), Vector2(k, -h.y)])
			for i in out.size():
				out[i].x *= side
			if side < 0.0:
				out.reverse()
			return out
		var edge: PackedVector2Array = line.call(0.0)
		var high: PackedVector2Array = line.call(PLINTH_IN)
		kit.tiers([line.call(0.004), edge, edge, high], [0.0, 0.006, PLINTH_EDGE, PLINTH_TOP], 1, 0.009, 0.0)
		for k in edge.size():
			var a := edge[k]
			var b := edge[(k + 1) % edge.size()]
			var mid := (a + b) * 0.5 - Vector2(0.607 * side, 0.0)
			if k == edge.size() - 1:
				continue
			var out := _at(mid, 0.0).normalized()
			kit.scuff(_at(a, PLINTH_EDGE), _at(b, PLINTH_EDGE), out + Vector3.UP * 0.7, 0.80, 0.013)
			kit.scuff(_at(a, 0.005), _at(b, 0.005), out, 0.50, 0.010)
			kit.stain_along(_at(high[k], PLINTH_TOP), _at(high[k + 1], PLINTH_TOP), 0.024, 0.70)
			kit.stain_along(_at(a, 0.0), _at(b, 0.0), 0.026, 0.50)
			for j in 2:
				kit.stain(_at(high[k].lerp(high[k + 1], kit.rand(0.0, 1.0)), PLINTH_TOP - 0.01), kit.rand(0.05, 0.11), kit.rand(0.4, 0.7))
		for k in range(1, 6):
			var out := _at(edge[k] - Vector2(0.607 * side, 0.0), 0.0).normalized()
			kit.rub(_at(edge[k], PLINTH_EDGE), _at(edge[k], PLINTH_EDGE - 0.022), out, 0.040, 1.30)
			kit.rub(_at(edge[k], PLINTH_EDGE), _at(edge[k].lerp(high[k], 0.6), PLINTH_EDGE + 0.018), out + Vector3.UP, 0.038, 1.25)
			kit.scuff(_at(edge[k], 0.0), _at(edge[k], PLINTH_EDGE), out, 0.75, 0.012)
		for z: float in [-1.0, 1.0]:
			kit.anchor(Vector2(ANCHOR.x * side, ANCHOR.y * z), 0.083, FOOT, ZINC)
	# the bar between the feet
	kit.use(Stuff.PAINT, ORANGE, 0.70, 0.42)
	kit.clean(0.55)
	var front := BACK_WALL + PLINTH_IN
	var bar := func(inset: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-KNEE - 0.05, front - inset), Vector2(KNEE + 0.05, front - inset), Vector2(KNEE + 0.05, -PLINTH.y + 0.001 + inset), Vector2(-KNEE - 0.05, -PLINTH.y + 0.001 + inset)])
	kit.tiers([bar.call(0.004), bar.call(0.0), bar.call(0.0), bar.call(PLINTH_IN)], [0.0, 0.006, PLINTH_EDGE, PLINTH_TOP], 1, 0.009, 0.0)
	kit.scuff(Vector3(-KNEE, PLINTH_EDGE, front), Vector3(KNEE, PLINTH_EDGE, front), Vector3(0.0, 0.7, 1.0), 0.70, 0.011)
	kit.stain_along(Vector3(-LINING, PLINTH_TOP, BACK_WALL), Vector3(LINING, PLINTH_TOP, BACK_WALL), 0.034, 0.92)
	kit.stain_along(Vector3(-KNEE, 0.0, front), Vector3(KNEE, 0.0, front), 0.030, 0.55)
	for k in 6:
		kit.stain(Vector3(kit.rand(-0.42, 0.42), PLINTH_TOP - 0.008, BACK_WALL + 0.02), kit.rand(0.06, 0.13), kit.rand(0.6, 1.0))


static func _legs(kit: Kit) -> void:
	for side: float in [-1.0, 1.0]:
		kit.use(Stuff.PAINT, CREAM, 0.14)
		var plan := PackedVector2Array([Vector2(LEG_IN, LEG.y), Vector2(LEG.x - LEG_CUT.x, LEG.y), Vector2(LEG.x, LEG.y - LEG_CUT.y), Vector2(LEG.x, -LEG.y + LEG_CUT.y), Vector2(LEG.x - LEG_CUT.x, -LEG.y), Vector2(LEG_IN, -LEG.y)])
		for i in plan.size():
			plan[i].x *= side
		kit.prism(plan, PLINTH_TOP - 0.006, BAND.x + 0.004, 0, 0.0115, 0.0)
		for k in range(1, 5):
			var out := _at(plan[k] - Vector2(0.55 * side, 0.0), 0.0).normalized()
			kit.scuff(_at(plan[k], PLINTH_TOP), _at(plan[k], BAND.x), out, 1.18 if plan[k].y > 0.0 else 0.95, 0.0072)
			kit.rub(_at(plan[k], PLINTH_TOP), _at(plan[k], PLINTH_TOP + 0.16), out, 0.012, 0.72)
		for k in 5:
			var a := plan[k]
			var b := plan[k + 1]
			kit.stain_along(_at(a, PLINTH_TOP), _at(b, PLINTH_TOP), 0.045, 0.85)
			kit.stain_along(_at(a, BAND.x), _at(b, BAND.x), 0.030, 0.65)
			for j in (5 if a.distance_to(b) > 0.4 else 2):
				kit.stain(_at(a.lerp(b, kit.rand(0.05, 0.95)), PLINTH_TOP + kit.rand(0.0, 0.05)), kit.rand(0.05, 0.12), kit.rand(0.45, 0.80))
				var x := _at(a.lerp(b, kit.rand(0.05, 0.95)), BAND.x)
				kit.drip(x, x, kit.rand(0.15, 0.42), kit.rand(0.025, 0.05), kit.rand(0.34, 0.55))
		# its front sheet runs out in a gusset under the table
		var cut := 0.0955
		var low := BAND.x - cut
		var gusset := PackedVector2Array([Vector2(LEG_IN + 0.004, low - 0.004), Vector2(LEG_IN + 0.004, BAND.x + 0.003), Vector2(LEG_IN - cut - 0.003, BAND.x + 0.003)])
		for i in 3:
			gusset[i] = Vector2(gusset[i].x * side, -gusset[i].y)
		kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
		kit.prism(gusset, LEG.y - 0.016, LEG.y, 1, 0.006, 0.0)
		kit.pop()
		kit.scuff(Vector3(LEG_IN * side, low, LEG.y), Vector3((LEG_IN - cut) * side, BAND.x, LEG.y), Vector3(-side, -1.0, 1.0), 1.1, 0.007)
		kit.stain_along(Vector3(LEG_IN * side, low, LEG.y), Vector3((LEG_IN - cut) * side, BAND.x, LEG.y), 0.030, 0.80)
		kit.scuff(Vector3(LEG_IN * side, PLINTH_TOP, LEG.y), Vector3(LEG_IN * side, low, LEG.y), Vector3(-side, 0.0, 1.0), 1.15, 0.0075)
		kit.stain_along(Vector3(LEG_IN * side, PLINTH_TOP, LEG.y), Vector3(LEG_IN * side, low, LEG.y), 0.014, 0.70)


# --- the knee space ---

static func _knee_space(kit: Kit) -> void:
	kit.use(Stuff.BRUSHED, STEEL, 0.24, 0.36)
	kit.clean(0.7)
	for side: float in [-1.0, 1.0]:
		var plan := PackedVector2Array([Vector2(LEG_IN + 0.010, LEG.y - 0.014), Vector2(LINING + 0.018, LEG.y - 0.014), Vector2(LINING, LEG.y - 0.055), Vector2(LINING, BACK_WALL - 0.004), Vector2(LEG_IN + 0.010, BACK_WALL - 0.004)])
		for i in plan.size():
			plan[i].x *= side
		kit.prism(plan, PLINTH_TOP - 0.006, BAND.x + 0.004, 0, 0.007, 0.0)
		kit.stain_along(Vector3(LINING * side, PLINTH_TOP, BACK_WALL), Vector3(LINING * side, BAND.x, BACK_WALL), 0.055, 0.95)
		kit.stain_along(Vector3(LINING * side, PLINTH_TOP, LEG.y), Vector3(LINING * side, PLINTH_TOP, BACK_WALL), 0.060, 0.95)
		kit.stain_along(Vector3((LEG_IN - 0.004) * side, PLINTH_TOP, LEG.y - 0.014), Vector3((LEG_IN - 0.004) * side, BAND.x - 0.09, LEG.y - 0.014), 0.016, 0.80)
		kit.stain(Vector3(LINING * side, PLINTH_TOP + 0.06, 0.24), 0.12, 0.62)
	# the back wall, with two banks of pressed louvres
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, BACK_WALL)))
	kit.use(Stuff.BRUSHED, STEEL.darkened(0.05), 0.26, 0.34)
	kit.clean(0.7)
	kit.prism(PackedVector2Array([Vector2(-LINING + 0.003, -BAND.x - 0.004), Vector2(LINING - 0.003, -BAND.x - 0.004), Vector2(LINING - 0.003, -PLINTH_TOP + 0.004), Vector2(-LINING + 0.003, -PLINTH_TOP + 0.004)]), -0.01, 0.0, 1, 0.004, 0.0)
	# the box that holds the tray, let in with a dark line round it
	var box := func(inset: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-0.322 + inset, -BAND.x), Vector2(0.322 - inset, -BAND.x), Vector2(0.322 - inset, -0.527), Vector2(0.277 - inset * 0.6, -0.467 - inset), Vector2(-0.277 + inset * 0.6, -0.467 - inset), Vector2(-0.322 + inset, -0.527)])
	kit.use(Stuff.PAINT, GAP_TONE, 0.0, 0.3)
	kit.clean(0.3)
	kit.prism(box.call(0.0), 0.0, 0.0015, 1, 0.0008, 0.0)
	kit.use(Stuff.BRUSHED, STEEL.darkened(0.12), 0.24, 0.34)
	kit.clean(0.7)
	kit.prism(box.call(0.010), 0.0, 0.0065, 1, 0.004, 0.0)
	kit.pop()
	kit.fine(0.009)
	for bank: float in [-0.218, 0.152]:
		for k in 6:
			_louvre(kit, Vector3(bank, 0.331 - 0.0277 * k, BACK_WALL))
	kit.far_off()
	for bank: float in [-0.218, 0.152]:
		var face := PackedVector3Array()
		for q: Vector2 in [Vector2(-0.116, 0.185), Vector2(0.116, 0.185), Vector2(0.116, 0.345), Vector2(-0.116, 0.345)]:
			face.append(Vector3(bank + q.x, q.y, BACK_WALL + 0.002))
		kit.slats(face, Vector3.BACK, Vector3.UP, 0.0277, 0.70, 0.004, Color("77797a"), 0.34)
	kit.end_fine()
	for p: Vector2 in [Vector2(-0.457, 0.385), Vector2(-0.457, 0.180), Vector2(-0.033, 0.432), Vector2(-0.033, 0.170), Vector2(0.457, 0.385), Vector2(0.457, 0.180)]:
		_cap_screw(kit, Vector3(p.x, p.y, BACK_WALL), 0.0125)
	kit.stain_along(Vector3(-LINING, PLINTH_TOP, BACK_WALL), Vector3(LINING, PLINTH_TOP, BACK_WALL), 0.070, 0.95)
	for side: float in [-1.0, 1.0]:
		kit.stain_along(Vector3(LINING * side, PLINTH_TOP, BACK_WALL), Vector3(LINING * side, BAND.x, BACK_WALL), 0.050, 0.90)
	for k in 5:
		kit.stain(Vector3(kit.rand(-0.45, 0.45), PLINTH_TOP + kit.rand(0.0, 0.05), BACK_WALL), kit.rand(0.06, 0.13), kit.rand(0.6, 0.9))


# One pressed louvre: its slot, and the lip of sheet that stands out under it.
static func _louvre(kit: Kit, at: Vector3) -> void:
	const HALF := 0.116
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at))
	kit.use(Stuff.PAINT, Color("17130f"), 0.0, 0.3)
	kit.clean(0.3)
	kit.prism(PackedVector2Array([Vector2(-HALF + 0.004, -0.0045), Vector2(HALF - 0.004, -0.0045), Vector2(HALF, 0.0), Vector2(HALF - 0.003, 0.006), Vector2(-HALF + 0.003, 0.006), Vector2(-HALF, 0.0)]), 0.0, 0.0012, 1, 0.0005, 0.0)
	kit.use(Stuff.BRUSHED, STEEL.darkened(0.05), 0.24, 0.36)
	kit.clean(0.7)
	var foot := PackedVector2Array([Vector2(-HALF + 0.002, 0.0045), Vector2(HALF - 0.002, 0.0045), Vector2(HALF + 0.002, 0.019), Vector2(-HALF - 0.002, 0.019)])
	var lip := PackedVector2Array([Vector2(-HALF + 0.007, 0.0040), Vector2(HALF - 0.007, 0.0040), Vector2(HALF - 0.006, 0.0075), Vector2(-HALF + 0.006, 0.0075)])
	kit.loft(foot, 0.0, lip, 0.0085, 1, 0.002, 0.0)
	kit.pop()
	kit.stain_along(at + Vector3(-HALF, 0.0, 0.0), at + Vector3(HALF, 0.0, 0.0), 0.010, 0.62)


static func _cap_screw(kit: Kit, at: Vector3, r: float) -> void:
	kit.use(Stuff.BRUSHED, Color("aaa79f"), 0.12, 0.5)
	kit.clean(0.3)
	kit.drum(at, Vector3.BACK, r * 1.25, 0.0025, 0.0008, 0.4, 16)
	kit.drum(at + Vector3.BACK * 0.0025, Vector3.BACK, r, 0.009, 0.0022, 0.4, 16)
	kit.use(Stuff.PAINT, Color("14110e"), 0.0, 0.3)
	kit.clean(0.3)
	kit.drum(at + Vector3.BACK * 0.0115, Vector3.BACK, r * 0.55, 0.0006, 0.0002, 0.0, 6)
	kit.stain(at, r * 2.6, 0.62)


# --- the table ---

# The outline of the table drawn in by `inset`, with the bay for the keyboard cut `bay` metres to each side and back to `end`.
static func _table_line(half: Vector2, cut: float, bay: float, end: float, corner: float, nose := 0.0) -> PackedVector2Array:
	var c := half - Vector2.ONE * cut
	var line := PackedVector2Array([Vector2(bay + nose, half.y), Vector2(c.x, half.y), Vector2(half.x, c.y), Vector2(half.x, -c.y), Vector2(c.x, -half.y)])
	var out := line.duplicate()
	for k in range(line.size() - 1, -1, -1):
		out.append(line[k] * Vector2(-1.0, 1.0))
	if nose > 0.0:
		out.append(Vector2(-bay, half.y - nose))
	for q: Vector2 in [Vector2(-bay, end + corner), Vector2(-bay + corner, end), Vector2(bay - corner, end), Vector2(bay, end + corner)]:
		out.append(q)
	if nose > 0.0:
		out.append(Vector2(bay, half.y - nose))
	return out


static func _table(kit: Kit) -> void:
	kit.use(Stuff.PAINT, ORANGE, 0.69, 0.42)
	kit.clean(0.55)
	var band := _table_line(TABLE, TABLE_CUT, 0.3745, -0.008, BAY_CUT, 0.036)
	for k in band.size():
		if band[k].y < TRAY_FRONT and absf(band[k].x) < 0.38:
			band[k].x = signf(band[k].x) * (absf(band[k].x) + 0.0205)
	var nose := band.size() - 1
	band.append(Vector2(0.3745, TRAY_FRONT - 0.004))
	band.insert(nose, Vector2(0.395, TRAY_FRONT - 0.004))
	band.insert(11, Vector2(-0.3745, TRAY_FRONT - 0.004))
	band.insert(12, Vector2(-0.395, TRAY_FRONT - 0.004))
	kit.carve(band, BAND.x, BAND.y, 3, 0.0095, 0.0)
	# the step on it is a ring, open at the bay
	var rim := TABLE - Vector2.ONE * TRIM_IN
	var outer := _table_line(rim, TABLE_CUT, 0.398, 0.0, 0.0, 0.014)
	var inner := _table_line(TOP, TOP_CUT, 0.398, 0.0, 0.0, 0.0)
	var ring := PackedVector2Array([Vector2(0.398, rim.y - 0.014)])
	ring.append_array(outer.slice(0, 10))
	ring.append(Vector2(-0.398, rim.y - 0.014))
	ring.append(Vector2(-0.398, TOP.y))
	for k in range(8, 0, -1):
		ring.append(inner[k])
	ring.append(Vector2(0.398, TOP.y))
	kit.carve(ring, BAND.y - 0.002, TRIM_TOP, 1, 0.0075, 0.0)
	for line: Array in [[_oct(TABLE, Vector2.ONE * TABLE_CUT), BAND.y, 0.5, 0.85], [_oct(TABLE, Vector2.ONE * TABLE_CUT), BAND.x, -0.6, 0.62], [_oct(rim, Vector2.ONE * TABLE_CUT), TRIM_TOP, 0.9, 0.62]]:
		var plan: PackedVector2Array = line[0]
		for k in 8:
			var a := _at(plan[k], line[1])
			var b := _at(plan[(k + 1) % 8], line[1])
			var out := ((a + b) * Vector3(1.0, 0.0, 1.0)).normalized() + Vector3.UP * float(line[2])
			kit.scuff(a, b, out, float(line[3]), 0.0095)
	var edge := _oct(TABLE, Vector2.ONE * TABLE_CUT)
	for k in 8:
		var out := _at(edge[k], 0.0).normalized()
		var bare := 1.15 if edge[k].y > 0.0 else 0.85
		kit.rub(_at(edge[k], BAND.x), _at(edge[k], BAND.x + 0.012), out, 0.042, bare * 1.22)
		kit.rub(_at(edge[k], BAND.y), _at(edge[k], BAND.y - 0.008), out, 0.036, bare * 1.18)
		kit.scuff(_at(edge[k], BAND.x), _at(edge[k], BAND.y), out, bare, 0.013)
		var high := _oct(rim, Vector2.ONE * TABLE_CUT)
		kit.rub(_at(high[k], TRIM_TOP), _at(high[k].lerp(Vector2.ZERO, 0.02), TRIM_TOP), out + Vector3.UP, 0.016, bare * 0.85)
		kit.stain_along(_at(high[k], BAND.y), _at(high[(k + 1) % 8], BAND.y), 0.016, 0.62)
	for side: float in [-1.0, 1.0]:
		kit.rub(Vector3(0.3745 * side, BAND.x, 0.406), Vector3(0.3745 * side, BAND.y, 0.406), Vector3(-side, 0.0, 0.6), 0.013, 0.95)
		kit.rub(Vector3(0.4105 * side, BAND.x, TABLE.y), Vector3(0.4105 * side, BAND.y, TABLE.y), Vector3(-side * 0.5, 0.0, 1.0), 0.013, 0.85)
	_top(kit)


# The cream top: three sheets with a gap between them, screwed down.
static func _top(kit: Kit) -> void:
	kit.use(Stuff.PAINT, GAP_TONE, 0.0, 0.3)
	kit.clean(0.3)
	kit.carve(_table_line(TOP + Vector2.ONE * 0.004, TOP_CUT, BAY.x + 0.004, BAY.y - 0.004, BAY_CUT), BAND.y, TOP_HIGH - 0.0035, 1, 0.001, 0.0)
	kit.use(Stuff.PAINT, CREAM, 0.13)
	const GAP := 0.0022
	for side: float in [-1.0, 1.0]:
		var sheet := PackedVector2Array([Vector2(BAY.x, TOP.y), Vector2(TOP.x - TOP_CUT, TOP.y), Vector2(TOP.x, TOP.y - TOP_CUT), Vector2(TOP.x, -TOP.y + TOP_CUT), Vector2(TOP.x - TOP_CUT, -TOP.y), Vector2(SEAM + GAP, -TOP.y), Vector2(SEAM + GAP, BAY.y), Vector2(BAY.x - BAY_CUT, BAY.y), Vector2(BAY.x, BAY.y + BAY_CUT)])
		for i in sheet.size():
			sheet[i].x *= side
		kit.carve(sheet, TRAY.y - 0.006, TOP_HIGH, 1, 0.0052, 0.0)
		for k: int in [6, 7, 8]:
			var a := _at(sheet[k], TOP_HIGH)
			var b := _at(sheet[(k + 1) % sheet.size()], TOP_HIGH)
			kit.scuff(a, b, Vector3(-side if k == 8 else 0.0, 1.0, 0.0 if k == 8 else 1.0), 1.15, 0.0068)
			kit.stain_along(a - Vector3.UP * 0.015, b - Vector3.UP * 0.015, 0.016, 0.85)
		for k in 5:
			kit.stain_along(_at(sheet[k], TOP_HIGH), _at(sheet[k + 1], TOP_HIGH), 0.028, 0.55)
	kit.block(Vector3(0.0, (TRAY.y - 0.006 + TOP_HIGH) * 0.5, (BAY.y - TOP.y) * 0.5), Vector3((SEAM - GAP) * 2.0, TOP_HIGH - TRAY.y + 0.006, BAY.y + TOP.y), 0.0052, 0.0, Basis.IDENTITY, [Vector3.DOWN])
	kit.scuff(Vector3(-SEAM, TOP_HIGH, BAY.y), Vector3(SEAM, TOP_HIGH, BAY.y), Vector3(0.0, 1.0, 1.0), 1.0, 0.0062)
	kit.stain_along(Vector3(-SEAM, TOP_HIGH - 0.015, BAY.y), Vector3(SEAM, TOP_HIGH - 0.015, BAY.y), 0.015, 0.75)
	kit.stain_along(Vector3(-SEAM, TOP_HIGH, -TOP.y), Vector3(SEAM, TOP_HIGH, -TOP.y), 0.030, 0.60)
	for x: float in [-SEAM, SEAM]:
		kit.scuff(Vector3(x, TOP_HIGH, -TOP.y), Vector3(x, TOP_HIGH, BAY.y), Vector3.UP, 0.75, 0.0056)
	for p: Vector2 in [Vector2(-0.596, 0.350), Vector2(-0.424, 0.350), Vector2(-0.338, -0.024), Vector2(-0.338, -0.364), Vector2(-0.600, -0.362), Vector2(-0.655, -0.29), Vector2(-0.655, 0.0), Vector2(-0.276, -0.024), Vector2(-0.276, -0.364),
			Vector2(0.236, -0.024), Vector2(0.236, -0.364), Vector2(0.338, -0.024), Vector2(0.338, -0.364), Vector2(0.596, -0.362), Vector2(0.655, 0.0), Vector2(0.575, 0.352), Vector2(0.410, 0.352)]:
		kit.sunk_screw(Vector3(p.x, TOP_HIGH, p.y), Vector3.UP, 0.0098, 0.6)
	for k in 16:
		kit.stain(Vector3(kit.rand(-0.66, 0.66), TOP_HIGH, kit.rand(-0.38, 0.34)), kit.rand(0.04, 0.11), kit.rand(0.22, 0.42))
	kit.stain(Vector3(-0.352, TOP_HIGH, 0.0), 0.055, 0.55)


# The steel tray in the bay, with the machine's lamp in its front.
static func _tray(kit: Kit) -> void:
	kit.use(Stuff.BRUSHED, Color("dfe2e3"), 0.08, 0.50)
	kit.clean(0.5)
	const W := 0.3730
	kit.polish = Color(1.0, 1.0, 1.0, 0.55)
	kit.prism(PackedVector2Array([Vector2(-W, TRAY_FRONT), Vector2(W, TRAY_FRONT), Vector2(BAY.x + 0.005, 0.075), Vector2(BAY.x + 0.005, 0.0), Vector2(-BAY.x - 0.005, 0.0), Vector2(-BAY.x - 0.005, 0.075)]), TRAY.x, TRAY.y - 0.0005, 3, 0.0046, 0.15)
	kit.polish.a = 0.0
	var first := kit.corners()
	for i in 14:
		for j in 6:
			var a := Vector2(lerpf(-W + 0.004, W - 0.004, i / 14.0), lerpf(0.0, TRAY_FRONT - 0.0046, j / 6.0))
			var b := Vector2(lerpf(-W + 0.004, W - 0.004, (i + 1) / 14.0), lerpf(0.0, TRAY_FRONT - 0.0046, (j + 1) / 6.0))
			kit.plane(PackedVector3Array([_at(a, TRAY.y), Vector3(b.x, TRAY.y, a.y), _at(b, TRAY.y), Vector3(a.x, TRAY.y, b.y)]), Vector3.UP)
	kit.shine(first, SHINE[0], SHINE[1], GLOW, 2.6, 0.30)
	kit.stain_along(Vector3(-0.35, TRAY.y, 0.030), Vector3(0.35, TRAY.y, 0.030), 0.020, 0.40)
	var at := Vector3(0.305, 0.7015, TRAY_FRONT)
	kit.use(Stuff.BRUSHED, Color("8f8c86"), 0.2, 0.45)
	kit.clean(0.4)
	kit.drum(at, Vector3.BACK, 0.0225, 0.0085, 0.0028, 0.4, 24)
	kit.use(Stuff.PAINT, Color("171512"), 0.0, 0.3)
	kit.drum(at + Vector3.BACK * 0.0085, Vector3.BACK, 0.0178, 0.0008, 0.0003, 0.0, 20)
	kit.signal_lamp("status", "status", at + Vector3.BACK * 0.0075, Vector3(0.0158, 0.0158, 0.0070))


# --- the keyboard ---

static func _keys(kit: Kit) -> void:
	const LEFT := -0.3125
	const FRONT := 0.3125
	const UNIT := 0.625 / 15.0
	const ROW := 0.0470
	const ROWS: Array = [[1.25, 1.25, 1.25, 6.25, 1.25, 1.25, 1.25, 1.25], [2.25, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 2.75], [1.75, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 2.25],
		[1.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.5], [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 2.0]]
	kit.use(Stuff.RUBBER, Color("14181a"), 0.05, 0.5)
	kit.clean(0.4)
	kit.block(Vector3(0.0, TRAY.y + 0.003, FRONT - ROW * 2.5), Vector3(0.637, 0.006, ROW * 5.0 + 0.012), 0.002, 0.0, Basis.IDENTITY, [Vector3.DOWN])
	kit.use(Stuff.RUBBER, KEY, 0.05, 0.52)
	kit.clean(0.4)
	kit.fine(0.006)
	var first := kit.corners()
	for j in ROWS.size():
		var x := LEFT
		var z := FRONT - ROW * (j + 0.5)
		for wide: float in ROWS[j]:
			var w := wide * UNIT
			var low := PackedVector2Array([Vector2(x + 0.0022, z - ROW * 0.5 + 0.0022), Vector2(x + w - 0.0022, z - ROW * 0.5 + 0.0022), Vector2(x + w - 0.0022, z + ROW * 0.5 - 0.0022), Vector2(x + 0.0022, z + ROW * 0.5 - 0.0022)])
			var high := PackedVector2Array([low[0] + Vector2(0.0030, 0.0026), low[1] + Vector2(-0.0030, 0.0026), low[2] + Vector2(-0.0030, -0.0046), low[3] + Vector2(0.0030, -0.0046)])
			kit.loft(low, TRAY.y + 0.0055, high, TRAY.y + 0.0225, 1, 0.0018, 0.0)
			x += w
	kit.shine(first, SHINE[0], SHINE[1], GLOW, 1.1, 0.16)
	kit.far_off()
	kit.use(Stuff.RUBBER, KEY.darkened(0.12), 0.05, 0.52)
	kit.clean(0.4)
	for j in ROWS.size():
		var z := FRONT - ROW * (j + 0.5)
		first = kit.corners()
		for half: float in [-0.5, 0.5]:
			kit.block(Vector3(0.3095 * half, TRAY.y + 0.014, z), Vector3(0.3095, 0.016, ROW - 0.008), 0.0025, 0.0, Basis.IDENTITY, [Vector3.DOWN, Vector3.RIGHT * -signf(half)])
		kit.shine(first, SHINE[0], SHINE[1], GLOW, 1.1, 0.16)
	kit.end_fine()


# --- hoses and cable ---

static func _collar(kit: Kit, at: Vector3, way: Vector3, tone: Color, r: float, high: float) -> void:
	kit.use(Stuff.PAINT, tone, 0.22, 0.60)
	kit.clean(0.75)
	kit.drum(at, way, r, high, minf(0.004, high * 0.3), 0.3, 18, 3)


static func _hoses(kit: Kit) -> void:
	# two under the tray, from its underside round to the lining of the right leg
	var z := 0.262
	for q: Array in [[0.236, 0.446, 0.352, BLUE, RED], [0.281, 0.503, 0.420, RED, BLUE]]:
		var x: float = q[0]
		var end := Vector3(LINING - 0.052, float(q[1]), z + 0.004)
		var low: float = q[2]
		_collar(kit, Vector3(x, 0.573, z), Vector3.UP, q[3], 0.0212, 0.101)
		kit.use(Stuff.BRAID, HOSE, 0.14, 0.52)
		var path := Kit.hang(Vector3(x, 0.580, z), Vector3(0.0, -0.15, 0.0), Vector3((x + end.x) * 0.5 - 0.004, low, z + 0.010), Vector3(-0.085, 0.004, 0.0), 0.0, 12)
		path.append_array(Kit.hang(Vector3((x + end.x) * 0.5 - 0.004, low, z + 0.010), Vector3(0.085, -0.004, 0.0), end, Vector3(-0.055, -0.030, 0.0), 0.0, 10).slice(1))
		kit.tube(path, 0.0168, 12, 0.0, 2, false, false)
		_collar(kit, end - Vector3(0.012, 0.006, 0.0), Vector3(1.0, 0.5, 0.0).normalized(), q[4], 0.0218, 0.030)
		_collar(kit, Vector3(LINING - 0.016, end.y + 0.016, z + 0.004), Vector3.RIGHT, q[4], 0.0285, 0.018)
		kit.stain(Vector3(LINING, end.y + 0.01, z), 0.050, 0.62)
	# the cable across the table, from the tray to the rim
	kit.use(Stuff.BRAID, HOSE, 0.14, 0.52)
	var over := TOP_HIGH + 0.0125
	var path := Kit.hang(Vector3(0.306, TRAY.y - 0.004, 0.050), Vector3(0.0, 0.050, 0.0), Vector3(0.286, over, -0.040), Vector3(0.0, 0.0, 0.055), 0.0, 10)
	path.append_array(PackedVector3Array([Vector3(0.285, over, -0.15), Vector3(0.286, over, -0.27), Vector3(0.285, over, -TOP.y - 0.006)]))
	kit.tube(path, 0.0128, 12, 0.0, 2, false, false)
	kit.stain_along(Vector3(0.285, TOP_HIGH, -0.04), Vector3(0.285, TOP_HIGH, -TOP.y), 0.022, 0.40)
	kit.use(Stuff.BRUSHED, Color("8f8c86"), 0.2, 0.45)
	kit.clean(0.4)
	kit.drum(Vector3(0.306, TRAY.y, 0.050), Vector3.UP, 0.0165, 0.006, 0.002, 0.3, 16)
	# two over the back rim, on a plate of their own
	kit.push(Transform3D(Basis.IDENTITY, Vector3(0.465, TOP_HIGH, -0.262)))
	kit.use(Stuff.BRUSHED, Color("a5a19a"), 0.2, 0.42)
	kit.clean(0.5)
	kit.prism(Kit.rounded(Vector2(0.118, 0.056), 0.024, 4), 0.0, 0.010, 1, 0.003, 0.4)
	kit.pop()
	kit.stain(Vector3(0.465, TOP_HIGH, -0.262), 0.095, 0.55)
	kit.stain_along(Vector3(0.41, TOP_HIGH, -0.232), Vector3(0.52, TOP_HIGH, -0.232), 0.022, 0.70)
	for q: Array in [[0.440, BLUE], [0.491, RED]]:
		var x: float = q[0]
		var tone: Color = q[1]
		var foot := Vector3(x, TOP_HIGH + 0.010, -0.260)
		_collar(kit, foot, Vector3.UP, tone, 0.0225, 0.017)
		kit.use(Stuff.PAINT, Color("8b8f96"), 0.05, 0.68)
		kit.clean(0.4)
		var neck := Vector3(x + 0.006, TOP_HIGH + 0.0585, -0.292)
		kit.tube(Kit.bend(PackedVector3Array([foot, foot + Vector3(0.002, 0.044, -0.004), neck + Vector3(0.0, 0.006, -0.012)]), 0.022, 5), 0.0122, 12, 0.0, 0, false, false)
		_collar(kit, neck + Vector3(0.0, -0.004, 0.010), Vector3(0.0, 0.32, -1.0).normalized(), tone, 0.0190, 0.024)
		kit.use(Stuff.BRAID, HOSE, 0.14, 0.52)
		var down := Vector3(x + 0.012, 0.560, -TABLE.y - 0.034)
		kit.tube(Kit.hang(neck + Vector3(0.0, 0.004, -0.010), Vector3(0.0, 0.020, -0.130), down, Vector3(0.0, 0.170, -0.018), 0.0, 18), 0.0165, 12, 0.0, 2, false, false)
		_collar(kit, Vector3(x + 0.012, 0.535, -LEG.y), Vector3.FORWARD, tone, 0.030, 0.020)
		_collar(kit, down + Vector3(0.0, 0.012, 0.0), Vector3(0.0, -0.80, 0.60).normalized(), tone, 0.0215, 0.050)


# --- the monitor ---

static func _stand(kit: Kit) -> void:
	var tone := IRON.darkened(0.30)
	kit.push(Transform3D(Basis.IDENTITY, STAND + Vector3.UP * TOP_HIGH))
	kit.use(Stuff.PAINT, tone, 0.60, 0.44)
	kit.clean(0.6)
	var half := Vector2(0.155, 0.095)
	kit.tiers([Kit.oct(half.x * 2.0, half.y * 2.0, 0.029), Kit.oct(half.x * 2.0, half.y * 2.0, 0.029), Kit.oct(half.x * 2.0 - 0.036, half.y * 2.0 - 0.036, 0.022)], [0.0, 0.017, 0.035], 1, 0.004, 0.0)
	var rim := Kit.oct(half.x * 2.0, half.y * 2.0, 0.029)
	var high := Kit.oct(half.x * 2.0 - 0.036, half.y * 2.0 - 0.036, 0.022)
	for k in 8:
		kit.scuff(_at(rim[k], 0.017), _at(rim[(k + 1) % 8], 0.017), _at(rim[k] + rim[(k + 1) % 8], 0.1).normalized(), 0.80, 0.008)
		kit.scuff(_at(high[k], 0.035), _at(high[(k + 1) % 8], 0.035), Vector3.UP + _at(high[k], 0.0), 0.95, 0.008)
	# two cheeks and the barrel between them
	for x: float in [-0.066, 0.066]:
		var cheek := PackedVector2Array([Vector2(-0.034, 0.060), Vector2(-0.034, -0.052), Vector2(-0.082, -0.040), Vector2(-0.112, -0.016), Vector2(-0.118, 0.006), Vector2(-0.108, 0.026), Vector2(-0.092, 0.038)])
		kit.push(Transform3D(Basis(Vector3(0.0, -1.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0)), Vector3(x, 0.0, 0.0)))
		kit.prism(cheek, -0.0165, 0.0165, 3, 0.0045, 0.0)
		for k in range(1, 7):
			for y: float in [-0.0165, 0.0165]:
				kit.scuff(Vector3(cheek[k].x, y, cheek[k].y), Vector3(cheek[(k + 1) % 7].x, y, cheek[(k + 1) % 7].y), Vector3(cheek[k].x + 0.075, signf(y) * 0.05, cheek[k].y).normalized(), 0.85, 0.007)
		kit.pop()
	kit.use(Stuff.PAINT, tone.darkened(0.15), 0.35, 0.5)
	kit.drum(Vector3(-0.050, 0.088, 0.0), Vector3.RIGHT, 0.040, 0.100, 0.003, 0.4, 20, 0)
	kit.drum(Vector3(-0.016, 0.088, 0.0), Vector3.RIGHT, 0.044, 0.032, 0.003, 0.5, 20)
	kit.drum(Vector3(-0.092, 0.088, 0.0), Vector3.RIGHT, 0.017, 0.184, 0.003, 0.5, 12, 3)
	for p: Vector2 in [Vector2(-0.112, 0.055), Vector2(0.112, 0.055), Vector2(-0.112, -0.055), Vector2(0.112, -0.055)]:
		kit.sunk_screw(_at(p, 0.035), Vector3.UP, 0.0115, 0.6)
	kit.pop()
	for k in 8:
		kit.stain_along(STAND + _at(rim[k], TOP_HIGH), STAND + _at(rim[(k + 1) % 8], TOP_HIGH), 0.026, 0.72)
	kit.stain(STAND + Vector3(-0.150, TOP_HIGH, 0.090), 0.060, 0.70)
	kit.stain(STAND + Vector3(0.150, TOP_HIGH, 0.080), 0.050, 0.60)


# The outline of the monitor, drawn in by `depth` between the ends given for its top, its sides and its foot (from, to).
static func _notched(depth: float, top: Vector2, right: Vector2, foot: Vector2, left: Vector2, slope: float) -> PackedVector2Array:
	var h := MONITOR
	var c := h - Vector2.ONE * MONITOR_CUT
	return PackedVector2Array([Vector2(-c.x, -h.y), Vector2(top.x, -h.y), Vector2(top.x + slope, -h.y + depth), Vector2(top.y - slope, -h.y + depth), Vector2(top.y, -h.y), Vector2(c.x, -h.y),
		Vector2(h.x, -c.y), Vector2(h.x, right.x), Vector2(h.x - depth, right.x + slope), Vector2(h.x - depth, right.y - slope), Vector2(h.x, right.y), Vector2(h.x, c.y),
		Vector2(c.x, h.y), Vector2(foot.y, h.y), Vector2(foot.y - slope, h.y - depth), Vector2(foot.x + slope, h.y - depth), Vector2(foot.x, h.y), Vector2(-c.x, h.y),
		Vector2(-h.x, c.y), Vector2(-h.x, left.y), Vector2(-h.x + depth, left.y - slope), Vector2(-h.x + depth, left.x + slope), Vector2(-h.x, left.x), Vector2(-h.x, -c.y)])


static func _monitor(kit: Kit) -> void:
	# laid down: the screen looks along +y here, and the picture's height runs toward -z
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - LEAN), FACE))
	kit.use(Stuff.PAINT, IRON, 0.58, 0.40)
	kit.clean(0.5)
	# the case behind the bezel, its notches filled with ribs
	var top := Vector2(-0.232, 0.232)
	var right := Vector2(-0.056, 0.168)
	var case_line := _notched(0.020, top, right, Vector2(-0.20, 0.20), right, 0.004)
	kit.carve(case_line, -MONITOR_DEEP, -0.030, 2, 0.0055, 0.0)
	# the bezel: flush round its corners, stepped back along its sides
	var outer := _notched(0.0115, Vector2(-0.236, 0.236), Vector2(-0.088, 0.100), Vector2(-0.236, 0.236), Vector2(-0.100, 0.088), 0.020)
	var s := SCREEN
	var sc := s - Vector2.ONE * SCREEN_CUT
	var inner := PackedVector2Array()
	for k in outer.size():
		var q := outer[k]
		match k:
			0: q = Vector2(-sc.x, -s.y)
			5: q = Vector2(sc.x, -s.y)
			6: q = Vector2(s.x, -sc.y)
			11: q = Vector2(s.x, sc.y)
			12: q = Vector2(sc.x, s.y)
			17: q = Vector2(-sc.x, s.y)
			18: q = Vector2(-s.x, sc.y)
			23: q = Vector2(-s.x, -sc.y)
			_: q = Vector2(q.x, signf(q.y) * s.y) if k < 5 or (k > 12 and k < 17) else Vector2(signf(q.x) * s.x, q.y)
		inner.append(q)
	var wide := PackedVector2Array()
	for q in inner:
		wide.append(q * Vector2((s.x + 0.0095) / s.x, (s.y + 0.0095) / s.y))
	kit.tiers([outer, outer, wide, inner, inner], [-0.013, 0.0, 0.0, -0.011, -0.030], 0, 0.0042, 0.0)
	var full := Kit.oct(MONITOR.x * 2.0, MONITOR.y * 2.0, MONITOR_CUT)
	kit.frame(full, Kit.oct(s.x * 2.0 + 0.012, s.y * 2.0 + 0.012, SCREEN_CUT), -0.034, -0.0125, 3, 0.0036, 0.0)
	for k in 8:
		kit.scuff(_at(full[k], -0.0125), _at(full[(k + 1) % 8], -0.0125), Vector3(full[k].x + full[(k + 1) % 8].x, 0.3, full[k].y + full[(k + 1) % 8].y).normalized(), 0.60, 0.006)
	for k in outer.size():
		var a := outer[k]
		var b := outer[(k + 1) % outer.size()]
		if a.distance_to(b) < 0.03:
			continue
		kit.scuff(_at(a, 0.0), _at(b, 0.0), Vector3(a.x + b.x, 0.45, (a.y + b.y) * 1.4).normalized(), 0.90, 0.0075)
		kit.stain_along(_at(a, 0.0), _at(b, 0.0), 0.012, 0.45)
	for k: int in [0, 5, 6, 11, 12, 17, 18, 23]:
		var q := outer[k]
		kit.rub(_at(q, 0.0), _at(q * 0.985, 0.0), Vector3(q.x, 0.4, q.y).normalized(), 0.015, 0.92)
		kit.scuff(_at(q, 0.0), _at(q, -0.031), Vector3(q.x, 0.0, q.y).normalized(), 0.85, 0.0085)
	# the ribs that cool it
	kit.use(Stuff.PAINT, IRON.darkened(0.08), 0.42, 0.42)
	kit.clean(0.5)
	kit.fine(0.009)
	for k in 17:
		_rib(kit, Vector3(lerpf(-0.218, 0.218, k / 16.0), 0.0, -MONITOR.y + 0.006), Vector3.FORWARD)
	for side: float in [-1.0, 1.0]:
		for k in 9:
			_rib(kit, Vector3((MONITOR.x - 0.006) * side, 0.0, lerpf(-0.048, 0.155, k / 8.0)), Vector3.RIGHT * side)
	kit.far_off()
	for f: Array in [[Vector3(-0.226, 0.0, -MONITOR.y - 0.006), Vector3(0.226, 0.0, -MONITOR.y - 0.006), Vector3.FORWARD], [Vector3(MONITOR.x + 0.006, 0.0, -0.056), Vector3(MONITOR.x + 0.006, 0.0, 0.163), Vector3.RIGHT], [Vector3(-MONITOR.x - 0.006, 0.0, 0.163), Vector3(-MONITOR.x - 0.006, 0.0, -0.056), Vector3.LEFT]]:
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		kit.slats(PackedVector3Array([a + Vector3.DOWN * 0.036, b + Vector3.DOWN * 0.036, b + Vector3.DOWN * 0.086, a + Vector3.DOWN * 0.086]), f[2], (b - a).abs().normalized(), 0.0272 if absf(a.z - b.z) < 0.01 else 0.0254, 0.55, 0.0, IRON.darkened(0.08), 0.42)
	kit.end_fine()
	# more of them round its upper corners
	for side: float in [-1.0, 1.0]:
		var a := Vector2((MONITOR.x - MONITOR_CUT) * side, -MONITOR.y)
		var b := Vector2(MONITOR.x * side, -MONITOR.y + MONITOR_CUT)
		var out := Vector3(side, 0.0, -1.0).normalized()
		for k in 3:
			var p := a.lerp(b, 0.24 + 0.27 * k)
			kit.block(_at(p, -0.061) + out * 0.004, Vector3(0.010, 0.050, 0.012), 0.003, 0.4, Basis(out.cross(Vector3.UP).normalized(), Vector3.UP, out).orthonormalized())
	# its back, with the socket of the hinge
	kit.use(Stuff.PAINT, IRON, 0.50, 0.42)
	kit.clean(0.5)
	kit.push(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.0, -MONITOR_DEEP, 0.0)))
	kit.loft(Kit.oct(0.42, 0.28, 0.05), 0.0, Kit.oct(0.34, 0.20, 0.04), 0.030, 1, 0.005, 0.3)
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.065, 0.065]:
			kit.sunk_screw(Vector3(x, 0.030, z), Vector3.UP, 0.0095)
	kit.pop()
	# the screen
	kit.use(Stuff.PAINT, Color("0c0f10"), 0.0, 0.5)
	kit.clean(0.2)
	kit.prism(Kit.oct(s.x * 2.0 + 0.008, s.y * 2.0 + 0.008, SCREEN_CUT), -0.030, -0.0200, 1, 0.001, 0.0)
	kit.use(Stuff.MARKS_B, Color("5f9da2"), 0.0, 0.9)
	kit.light(0.34, 0.05)
	kit.panel_mark("map", Vector3(0.0, -0.0192, 0.0), Vector3.UP, s * 2.0, Vector3.FORWARD, 0.05)
	kit.pop()
	# the arm between the barrel and the case
	kit.use(Stuff.PAINT, IRON.darkened(0.10), 0.40, 0.45)
	kit.clean(0.5)
	kit.push(Transform3D(Basis(Vector3.RIGHT, -LEAN * 0.6), STAND + Vector3.UP * (TOP_HIGH + 0.088)))
	kit.prism(Kit.oct(0.078, 0.046, 0.010), -0.03, 0.30, 3, 0.004, 0.5)
	kit.pop()
	kit.beam(FACE + Vector3(0.0, 0.05, 0.03), Vector3(0.12, -0.80, 0.62), GLOW, 1.4, 1.3, 54.0)


# One cooling rib: a rounded bar along the case's depth, `at` where it leaves the case and `out` the way it stands.
static func _rib(kit: Kit, at: Vector3, out: Vector3) -> void:
	var across := out.cross(Vector3.UP)
	var plan := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.0062, -0.018), Vector2(0.0062, -0.018), Vector2(0.0056, 0.006), Vector2(0.0030, 0.0095), Vector2(-0.0030, 0.0095), Vector2(-0.0056, 0.006)]:
		var p := at + across * q.x + out * q.y
		plan.append(Vector2(p.x, p.z))
	kit.prism(plan, -0.088, -0.034, 3, 0.0024, 0.3)


# --- the back ---

# What the picture doesn't show: one cream sheet between the legs, screwed on, with a vent.
static func _back(kit: Kit) -> void:
	kit.use(Stuff.PAINT, CREAM.darkened(0.02), 0.13)
	kit.push(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -LEG.y)))
	var low := -PLINTH_TOP + 0.004
	var high := -BAND.x - 0.003
	kit.prism(PackedVector2Array([Vector2(-LEG_IN, high), Vector2(LEG_IN, high), Vector2(LEG_IN, low), Vector2(-LEG_IN, low)]), -0.012, -0.002, 1, 0.005, 0.4)
	for x: float in [-0.49, 0.0, 0.49]:
		for y: float in [0.18, 0.645]:
			kit.sunk_screw(Vector3(x, -0.002, -y), Vector3.UP, 0.0155)
	kit.fine(0.009)
	for k in 7:
		var z := -0.36 + 0.022 * k
		kit.use(Stuff.PAINT, Color("17130f"), 0.0, 0.3)
		kit.clean(0.3)
		kit.push(Transform3D(Basis.IDENTITY, Vector3(0.18, 0.0, z)))
		kit.prism(Kit.rounded(Vector2(0.26, 0.011), 0.005, 3), -0.002, 0.0005, 1, 0.0005, 0.0)
		kit.pop()
	kit.far_off()
	kit.slats(PackedVector3Array([Vector3(0.05, 0.0, -0.371), Vector3(0.31, 0.0, -0.371), Vector3(0.31, 0.0, -0.217), Vector3(0.05, 0.0, -0.217)]), Vector3.UP, Vector3.BACK, 0.022, 0.5, 0.0055, CREAM.darkened(0.06), 0.5)
	kit.end_fine()
	kit.pop()
	kit.stain_along(Vector3(-LEG_IN, PLINTH_TOP, -LEG.y), Vector3(LEG_IN, PLINTH_TOP, -LEG.y), 0.055, 0.80)
	kit.stain_along(Vector3(-LEG_IN, BAND.x, -LEG.y), Vector3(LEG_IN, BAND.x, -LEG.y), 0.035, 0.60)
