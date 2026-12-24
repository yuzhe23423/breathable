extends RefCounted
## A wall panel of a base: two chunky orange posts on the corners of the grid, a beam over and under, and between them a cream shell
## with a grey band across its middle. It looks the same from both sides, and each post is shared with the next wall. Measured off the
## approved picture, whose widths are drawn in and whose heights are drawn out to the grid.

const Kit := preload("res://tools/machine-models/machine_kit.gd")
const Stuff := MachineSkins.Stuff
const MASK_SIDE := 1024
## Its feet reach below the floor and are as dark there as on it.
const SUNK := true

const ORANGE := Color("ba4c00")
const CREAM := Color("e9e3d6")
const BAND := Color("a9a8bd")
const LINE := Color("573018")

## The picture's widths in metres, and half the distance between two posts' middles.
const SCALE := 0.891
const HALF := MachineModels.PIECE_SIZE * 0.5
## A post: half its width, how far it stands out where it is thick and where it is slim, where it ends below the floor, and how much
## larger the left one is, so that its sides never share a plane with those of the next wall's right one.
const POST := 0.125
const DEPTH := 0.280
const WAIST := 0.200
const FOOT := -0.130
const SWELL := 0.003
## How deep the panel in its middle is sunk; where the slot down its outer side begins, half its width and its depth.
const SUNK_IN := 0.022
const SLOT_TOP := 2.690
const SLOT := Vector2(0.052, 0.050)
## How much is cut off the upright edges of a post with a slot.
const CUT := 0.034
## How far the shell's front, its top and the beams lie from the wall's middle.
const FRONT := 0.145
const LEAN := 0.060
const BEAM := 0.078
const SILL := 0.178

## Across the shell in the picture's units: its end, and by height the crease under its leaning top, the seams and the band.
const END := (HALF - POST) / SCALE
const CREASE := 2.680
const SEAM := 2.607
const SEAM_LOW := 0.3155
const BAND_AT := Vector2(1.292, 1.654)
## The seams' way round the grips (right half, from the middle out), the grips and the sunk channels round the corners.
const DIP: PackedVector2Array = [Vector2(0.472, 2.446), Vector2(0.561, SEAM)]
const DIP_LOW: PackedVector2Array = [Vector2(0.470, 0.5045), Vector2(0.571, SEAM_LOW)]
const GRIP: PackedVector2Array = [Vector2(0.494, 2.666), Vector2(0.4135, 2.532)]
const GRIP_LOW: PackedVector2Array = [Vector2(0.486, 0.303), Vector2(0.414, 0.432)]
const CHANNEL: PackedVector2Array = [Vector2(1.082, SEAM), Vector2(1.334, 2.312), Vector2(1.334, 1.753), Vector2(1.392, 1.753), Vector2(1.392, 2.322), Vector2(1.148, SEAM)]
const CHANNEL_LOW: PackedVector2Array = [Vector2(1.063, SEAM_LOW), Vector2(1.320, 0.650), Vector2(1.320, 1.192), Vector2(1.385, 1.192), Vector2(1.385, 0.623), Vector2(1.135, SEAM_LOW)]


static func build(kit: Kit) -> void:
	kit.neat = true
	for side: float in [-1.0, 1.0]:
		post(kit, side)
		_rod(kit, side)
	beams(kit, up(0.143), SILL, up(2.850) - 0.004)
	for k in 2:
		kit.push(Transform3D(Basis(Vector3.UP, k * PI), Vector3.ZERO))
		_shell(kit)
		_seams(kit)
		lamp(kit, Vector3(HALF, up(2.580), DEPTH + (SWELL if k == 1 else 0.0)))
		kit.pop()


## A height in the picture, in metres over the floor: what lies near the ends keeps its shape, the middle is drawn out to the wall's
## height.
static func up(y: float) -> float:
	const AT: PackedVector2Array = [Vector2(0.0, -0.045), Vector2(0.625, 0.549), Vector2(2.228, 2.267), Vector2(3.0, 3.0)]
	var k := 0 if y < AT[1].x else (1 if y < AT[2].x else 2)
	return remap(y, AT[k].x, AT[k + 1].x, AT[k].y, AT[k + 1].y)


## The post on the `side` (-1 left, 1 right). Its slim middle carries a sunk panel, or it has an upright `slot` down its outer side and
## its upright edges are cut.
static func post(kit: Kit, side: float, slot := false) -> void:
	var grow := SWELL if side < 0.0 else 0.0
	var left := side * HALF - POST - grow
	var right := side * HALF + POST + grow
	var line: PackedVector2Array = [Vector2(0.058, 3.0 + grow), Vector2(DEPTH + grow, up(2.760)), Vector2(DEPTH + grow, up(2.350)), Vector2(WAIST + grow, up(2.228)),
		Vector2(WAIST + grow, up(0.625)), Vector2(DEPTH + grow, up(0.507)), Vector2(DEPTH + grow, FOOT)]
	var cut := CUT if slot else 0.0
	var flank := PackedVector2Array()
	for q in line:
		flank.append(q - Vector2(cut, 0.0))
	var top := PackedVector3Array([Vector3(left + cut, line[0].y, -line[0].x), Vector3(right - cut, line[0].y, -line[0].x), Vector3(right - cut, line[0].y, line[0].x), Vector3(left + cut, line[0].y, line[0].x)])
	if slot:
		top.insert(2, Vector3(right, line[0].y, flank[0].x))
		top.insert(2, Vector3(right, line[0].y, -flank[0].x))
		top.append(Vector3(left, line[0].y, flank[0].x))
		top.append(Vector3(left, line[0].y, -flank[0].x))
	var faces: Array[PackedVector3Array] = [top]
	var outs := PackedVector3Array([Vector3.UP])
	for x: float in [left, right]:
		var out := Vector3(signf(x - side * HALF), 0.0, 0.0)
		if slot and out.x == side:
			_slotted(flank, x, out, faces, outs)
			continue
		for run: Vector2i in [Vector2i(0, 3), Vector2i(3, 4), Vector2i(4, 6)]:
			var face := PackedVector3Array()
			for k in range(run.x, run.y + 1):
				face.append(Vector3(x, flank[k].y, flank[k].x))
			for k in range(run.y, run.x - 1, -1):
				face.append(Vector3(x, flank[k].y, -flank[k].x))
			faces.append(face)
			outs.append(out)
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var a := line[k]
			var b := line[k + 1]
			var out := Vector3(0.0, b.x - a.x, (a.y - b.y) * s)
			var face := PackedVector3Array([Vector3(left + cut, a.y, a.x * s), Vector3(right - cut, a.y, a.x * s), Vector3(right - cut, b.y, b.x * s), Vector3(left + cut, b.y, b.x * s)])
			if k != 3 or slot:
				faces.append(face)
				outs.append(out)
			if slot:
				for x: float in [left, right]:
					var aside := signf(x - side * HALF)
					faces.append(PackedVector3Array([Vector3(x, a.y, flank[k].x * s), Vector3(x - aside * cut, a.y, a.x * s), Vector3(x - aside * cut, b.y, b.x * s), Vector3(x, b.y, flank[k + 1].x * s)]))
					outs.append(Vector3(aside, 0.0, s) + out * 0.5)
			if k != 3 or slot:
				continue
			var rim := PackedVector3Array()
			var deep := PackedVector3Array()
			for q: Vector2 in [Vector2(-0.0745, up(2.152)), Vector2(0.0745, up(2.152)), Vector2(0.0745, up(0.710)), Vector2(-0.0745, up(0.710))]:
				rim.append(Vector3(side * HALF + q.x, q.y, a.x * s))
				deep.append(Vector3(side * HALF + q.x * 0.94, lerpf(q.y, up(1.43), 0.006), (a.x - SUNK_IN) * s))
			Kit.between(face, rim, out, faces, outs)
			Kit.walls(rim, deep, Vector3(0.0, 0.0, s), faces, outs)
			faces.append(deep)
			outs.append(out)
	kit.use(Stuff.COATED, ORANGE, 0.92, 0.38)
	kit.clean(0.14)
	kit.polish = Color(0.40, 0.27, 0.19, 0.12)
	kit.solid(faces, 0.020, 0.0, outs)
	kit.polish.a = 0.0
	# knocked at its corners, rusting where water stands
	for s: float in [-1.0, 1.0]:
		for x: float in [left, right]:
			var aside := Vector3(signf(x - side * HALF), 0.0, s)
			for k: int in [1, 2, 3, 5, 6]:
				var at := Vector3(x - aside.x * cut * 0.5, line[k].y, (line[k].x - cut * 0.5) * s)
				var luck := kit.rand(0.0, 1.0)
				if slot and luck < 0.70:
					kit.rub(at + Vector3(0.0, 0.02, 0.0), at + Vector3(0.0, kit.rand(-0.09, -0.02), 0.0), aside, kit.rand(0.070, 0.100), kit.rand(1.6, 1.95))
				elif luck < 0.45:
					kit.rub(at + Vector3(0.0, kit.rand(0.0, 0.03), 0.0), at + Vector3(0.0, kit.rand(-0.10, -0.02), 0.0), aside, kit.rand(0.062, 0.092), kit.rand(1.55, 1.9))
				elif luck < 0.85:
					kit.rub(at, at + Vector3(0.0, kit.rand(-0.04, 0.02), 0.0), aside, kit.rand(0.034, 0.055), kit.rand(1.3, 1.6))
			for n in 3:
				var at := Vector3(x - aside.x * cut, kit.rand(0.0, 2.7), 0.0)
				at.z = s * (WAIST if at.y > line[4].y and at.y < line[3].y else DEPTH)
				kit.scuff(at, at + Vector3(0.0, kit.rand(0.02, 0.10), 0.0), aside, kit.rand(0.75, 1.0), kit.rand(0.006, 0.010))
			kit.rub(Vector3(x, line[0].y, line[0].x * s), Vector3(x, line[0].y - 0.02, line[0].x * s + 0.02 * s), Vector3(aside.x, 1.0, 0.0), 0.018, 1.0)
		if slot:
			continue
		var low := Vector3(side * HALF, up(0.730), (WAIST - SUNK_IN) * s)
		kit.stain_along(low - Vector3(0.06, 0.0, 0.0), low + Vector3(0.06, 0.0, 0.0), 0.060, 1.0)
		kit.stain_along(low + Vector3(0.068, 0.0, 0.0), low + Vector3(0.068, kit.rand(0.5, 1.3), 0.0), 0.022, 0.8)
		kit.stain(Vector3(side * HALF + 0.06, up(2.14), (WAIST - SUNK_IN) * s), 0.05, 0.8)


# The outer side of a post at `x`, cut open by the slot: `line` is its outline from the top down.
static func _slotted(line: PackedVector2Array, x: float, out: Vector3, faces: Array[PackedVector3Array], outs: PackedVector3Array) -> void:
	var top := up(SLOT_TOP)
	var w := SLOT.x
	faces.append(PackedVector3Array([Vector3(x, line[0].y, line[0].x), Vector3(x, line[1].y, line[1].x), Vector3(x, top, line[1].x), Vector3(x, top, w), Vector3(x, top, -w), Vector3(x, top, -line[1].x),
		Vector3(x, line[1].y, -line[1].x), Vector3(x, line[0].y, -line[0].x)]))
	outs.append(out)
	var back := out * -SLOT.y
	faces.append(PackedVector3Array([Vector3(x, top, -w), Vector3(x, top, w), Vector3(x, top, w) + back, Vector3(x, top, -w) + back]))
	outs.append(Vector3.DOWN)
	for s: float in [-1.0, 1.0]:
		faces.append(PackedVector3Array([Vector3(x, top, w * s), Vector3(x, top, line[1].x * s), Vector3(x, line[2].y, line[2].x * s), Vector3(x, line[3].y, line[3].x * s), Vector3(x, line[3].y, w * s)]))
		faces.append(PackedVector3Array([Vector3(x, line[3].y, w * s), Vector3(x, line[3].y, line[3].x * s), Vector3(x, line[4].y, line[4].x * s), Vector3(x, line[4].y, w * s)]))
		faces.append(PackedVector3Array([Vector3(x, line[4].y, w * s), Vector3(x, line[4].y, line[4].x * s), Vector3(x, line[5].y, line[5].x * s), Vector3(x, line[6].y, line[6].x * s), Vector3(x, line[6].y, w * s)]))
		outs.append_array([out, out, out])
	var from := top
	for y: float in [line[3].y, line[4].y, line[6].y]:
		for s: float in [-1.0, 1.0]:
			faces.append(PackedVector3Array([Vector3(x, from, w * s), Vector3(x, y, w * s), Vector3(x, y, w * s) + back, Vector3(x, from, w * s) + back]))
			outs.append(Vector3(0.0, 0.0, -s))
		faces.append(PackedVector3Array([Vector3(x, from, -w) + back, Vector3(x, from, w) + back, Vector3(x, y, w) + back, Vector3(x, y, -w) + back]))
		outs.append(out)
		from = y


# The tie that holds a post down, on its outer side: it is out of sight where the next wall stands.
static func _rod(kit: Kit, side: float) -> void:
	var x := side * (HALF + POST + (SWELL if side < 0.0 else 0.0))
	var out := Vector3(side, 0.0, 0.0)
	var top := up(2.800)
	kit.use(Stuff.BRUSHED, Color("c6cac9"), 0.16, 0.42)
	kit.clean(0.30)
	kit.block(Vector3(x + side * 0.008, (top + FOOT) * 0.5, 0.0), Vector3(0.016, top - FOOT, 0.116), 0.004, 0.6, Basis.IDENTITY, [-out, Vector3.UP, Vector3.DOWN])
	kit.use(Stuff.PAINT, Color("65686a"), 0.12, 0.52)
	kit.clean(0.30)
	for y: float in [top, up(0.158)]:
		kit.bolt(Vector3(x + side * 0.016, y, 0.0), out, 0.066, 0.45)


## The beam over the shell, its lower side at `low`, the one under it, up to `sill` and as far out as `reach`, and what that stands on.
static func beams(kit: Kit, sill: float, reach: float, low: float) -> void:
	# their ends lie inside the posts
	var long := (HALF - POST + CUT) * 2.0
	var top := up(2.990)
	kit.use(Stuff.COATED, ORANGE, 0.92, 0.38)
	kit.clean(0.14)
	kit.polish = Color(0.40, 0.27, 0.19, 0.12)
	kit.block(Vector3(0.0, (top + low) * 0.5, 0.0), Vector3(long, top - low, BEAM * 2.0), 0.010, 0.0, Basis.IDENTITY, [Vector3.LEFT, Vector3.RIGHT, Vector3.DOWN])
	kit.block(Vector3(0.0, (sill - 0.045) * 0.5, 0.0), Vector3(long, sill + 0.045, reach * 2.0), 0.010, 0.0, Basis.IDENTITY, [Vector3.LEFT, Vector3.RIGHT])
	kit.polish.a = 0.0
	# what it stands on, seen from outside where the floor's edge slopes away under it
	kit.use(Stuff.PAINT, Color("35373a"), 0.20, 0.42)
	kit.block(Vector3(0.0, -0.090, 0.0), Vector3(long, 0.090, 0.21), 0.006, 0.5, Basis.IDENTITY, [Vector3.LEFT, Vector3.RIGHT, Vector3.UP])
	for s: float in [-1.0, 1.0]:
		for n in 7:
			var x := kit.rand(-1.3, 1.3)
			var at := Vector3(x, top, BEAM * s) if n < 4 else Vector3(x, sill, reach * s)
			var on := at + Vector3(kit.rand(0.03, 0.16), 0.0, 0.0)
			var out := Vector3(0.0, 1.0, s)
			kit.scuff(at, on, out, kit.rand(0.80, 1.0), kit.rand(0.007, 0.013))
		kit.stain_along(Vector3(-1.37, sill, FRONT * s), Vector3(1.37, sill, FRONT * s), 0.030, 0.70)


# The cream shell on the side that looks along z: a strip under its leaning top and one over the sill, a field above and one below the
# band, a grip sunk in each strip and a channel round each corner.
static func _shell(kit: Kit) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var upper: PackedVector2Array = [Vector2(0.0, DIP[0].y), DIP[0], DIP[1]]
	upper.append_array(CHANNEL)
	upper.append_array([Vector2(END, SEAM), Vector2(END, BAND_AT.y), Vector2(0.0, BAND_AT.y)])
	var strip: PackedVector2Array = [Vector2(0.0, DIP[0].y), DIP[0], DIP[1], CHANNEL[0], CHANNEL[5], Vector2(END, SEAM), Vector2(END, CREASE), Vector2(0.0, CREASE), Vector2(0.0, GRIP[0].y),
		GRIP[0], GRIP[1], Vector2(0.0, GRIP[1].y)]
	var lower: PackedVector2Array = [Vector2(0.0, DIP_LOW[0].y), DIP_LOW[0], DIP_LOW[1]]
	lower.append_array(CHANNEL_LOW)
	lower.append_array([Vector2(END, SEAM_LOW), Vector2(END, BAND_AT.x), Vector2(0.0, BAND_AT.x)])
	var foot: PackedVector2Array = [Vector2(0.0, DIP_LOW[0].y), DIP_LOW[0], DIP_LOW[1], CHANNEL_LOW[0], CHANNEL_LOW[5], Vector2(END, SEAM_LOW), Vector2(END, 0.125), Vector2(0.0, 0.125), Vector2(0.0, GRIP_LOW[0].y),
		GRIP_LOW[0], GRIP_LOW[1], Vector2(0.0, GRIP_LOW[1].y)]
	var top := FRONT - LEAN
	for s: float in [-1.0, 1.0]:
		for outline: PackedVector2Array in [upper, strip, lower, foot]:
			_flat(outline, s, faces, outs)
		for channel: PackedVector2Array in [CHANNEL, CHANNEL_LOW]:
			_sunk(channel, [PackedInt32Array([0, 1, 4, 5]), PackedInt32Array([1, 2, 3, 4])], 0.018, s, -1, faces, outs)
		for grip: PackedVector2Array in [GRIP, GRIP_LOW]:
			_sunk([Vector2(0.0, grip[0].y), grip[0], grip[1], Vector2(0.0, grip[1].y)], [PackedInt32Array([0, 1, 2, 3])], 0.030, s, 3, faces, outs)
		faces.append(PackedVector3Array([_at(Vector2(0.0, CREASE), s), _at(Vector2(END, CREASE), s), Vector3(END * SCALE * s, up(2.850), top), Vector3(0.0, up(2.850), top)]))
		outs.append(Vector3(0.0, LEAN, up(2.850) - up(CREASE)))
	faces.append(PackedVector3Array([Vector3(-END * SCALE, up(2.850), top), Vector3(END * SCALE, up(2.850), top), Vector3(END * SCALE, up(2.850), 0.0), Vector3(-END * SCALE, up(2.850), 0.0)]))
	outs.append(Vector3.UP)
	kit.use(Stuff.COATED, CREAM, 0.80, 0.42)
	kit.clean(0.14)
	kit.solid(faces, 0.007, 0.0, outs)
	kit.use(Stuff.COATED, BAND, 0.70, 0.48)
	kit.clean(0.14)
	var low := up(BAND_AT.x)
	var high := up(BAND_AT.y)
	kit.block(Vector3(0.0, (low + high) * 0.5, FRONT - 0.008), Vector3(END * SCALE * 2.0, high - low - 0.004, 0.024), 0.008, 0.0, Basis.IDENTITY, [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD])
	kit.mark("label", Vector3(1.128 * SCALE, up(1.783), FRONT + 0.0012), Vector3.BACK, 0.275, Vector3.UP, 0.25)
	_age(kit)


# Chips along the shell's edges, rust in its corners and seams.
static func _age(kit: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		for grip: PackedVector2Array in [GRIP, GRIP_LOW]:
			var low := minf(grip[0].y, grip[1].y)
			var x := (grip[1] if grip[1].y == low else grip[0]).x
			var in_it := Vector3(0.0, 0.0, -0.026)
			kit.stain_along(_at(Vector2(0.0, low + 0.004), s) + in_it, _at(Vector2(x, low + 0.004), s) + in_it, 0.026, 0.95)
			kit.stain(_at(Vector2(x - 0.02, low + 0.01), s) + in_it, 0.060, 1.10)
		for q: Vector3 in [Vector3(1.363, 1.760, 0.055), Vector3(1.10, SEAM_LOW + 0.02, 0.050), Vector3(1.352, 1.20, 0.030), Vector3(1.12, SEAM - 0.02, 0.040)]:
			kit.stain(_at(Vector2(q.x, q.y), s) - Vector3(0.0, 0.0, 0.016), q.z, 1.05)
		for run: Vector3 in [Vector3(2.66, 1.70, 0.030), Vector3(1.28, 0.16, 0.040)]:
			kit.stain_along(_at(Vector2(END, run.x), s), _at(Vector2(END, run.y), s), run.z, 0.80)
		kit.stain(_at(Vector2(END, BAND_AT.x - 0.01), s), 0.080, 0.95)
		kit.stain(_at(Vector2(END, BAND_AT.y + 0.01), s), 0.050, 0.95)
		for path: PackedVector2Array in [DIP, DIP_LOW]:
			kit.stain_along(_at(Vector2(0.0, path[0].y), s), _at(path[0], s), 0.018, 0.85)
			kit.stain(_at(path[0], s), 0.032, 1.05)
			kit.stain_along(_at(path[0], s), _at(path[1], s), 0.014, 0.80)
			kit.stain_along(_at(path[1], s), _at(Vector2(1.07, path[1].y), s), 0.018, 0.80)
		for q: Vector2 in [CHANNEL[1], CHANNEL[3], CHANNEL_LOW[1], CHANNEL_LOW[2], CHANNEL_LOW[4], DIP[0], DIP_LOW[0]]:
			if kit.rand(0.0, 1.0) < 0.55:
				var at := _at(q + Vector2(kit.rand(-0.02, 0.02), kit.rand(-0.16, 0.16)), s)
				kit.rub(at, at + Vector3(0.0, kit.rand(0.02, 0.09), 0.0), Vector3.BACK, kit.rand(0.014, 0.028), kit.rand(1.0, 1.4))
		for n in 3:
			var at := _at(Vector2(kit.rand(0.1, 1.4), [CREASE, BAND_AT.x - 0.02, SEAM_LOW][n]), s)
			kit.scuff(at, at + Vector3(kit.rand(0.02, 0.12), 0.0, 0.0), Vector3.BACK, kit.rand(0.8, 1.0), kit.rand(0.009, 0.016))
	for y: float in [BAND_AT.x, BAND_AT.y]:
		kit.stain_along(_at(Vector2(END, y), -1.0), _at(Vector2(END, y), 1.0), 0.014, 0.65)
	kit.stain_along(Vector3(-1.37, up(0.143), FRONT), Vector3(1.37, up(0.143), FRONT), 0.032, 0.80)
	kit.stain_along(Vector3(-1.37, up(2.850), FRONT - LEAN), Vector3(1.37, up(2.850), FRONT - LEAN), 0.024, 0.75)


static func _seams(kit: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		var path := PackedVector3Array([_at(Vector2(0.0, DIP[0].y), s), _at(DIP[0], s), _at(DIP[1], s), _at(CHANNEL[0], s)])
		kit.joints([path, PackedVector3Array([_at(Vector2(1.070, SEAM), s), _at(Vector2(1.070, CREASE), s)])], Vector3.BACK, LINE, 0.0055)
		kit.joints([PackedVector3Array([_at(Vector2(1.070, CREASE), s), Vector3(1.070 * SCALE * s, up(2.850), FRONT - LEAN)])], Vector3(0.0, LEAN, up(2.850) - up(CREASE)), LINE, 0.0055)
		path = PackedVector3Array([_at(Vector2(0.0, DIP_LOW[0].y), s), _at(DIP_LOW[0], s), _at(DIP_LOW[1], s), _at(CHANNEL_LOW[0], s)])
		kit.joints([path, PackedVector3Array([_at(CHANNEL_LOW[0], s), _at(Vector2(1.063, 0.140), s)])], Vector3.BACK, LINE, 0.0055)
		for q: Vector2 in [Vector2(1.342, 2.584), Vector2(1.312, 0.269)]:
			var at := _at(q, s)
			kit.flush_screw(at, Vector3.BACK, 0.036, Color("b5afa5").darkened(kit.rand(0.0, 0.10)), Vector3(0.86, 0.54, 0.32), 0.55)
			kit.stain(at, 0.060, 0.40)
	for y: float in [BAND_AT.x, BAND_AT.y]:
		kit.joints([PackedVector3Array([_at(Vector2(END - 0.01, y), -1.0), _at(Vector2(END - 0.01, y), 1.0)])], Vector3.BACK, LINE, 0.0090)


## A green lamp in a steel ring, standing on `at` and looking along z.
static func lamp(kit: Kit, at: Vector3, size := 1.0, power := 0.14, sides := 18, tone := Color("078a2c")) -> void:
	kit.push(Transform3D(Kit.facing(Vector3.BACK).scaled_local(Vector3.ONE * size), at))
	kit.use(Stuff.PAINT, Color("5f5b55"), 0.10, 0.64)
	kit.clean(0.25)
	kit.spin(PackedVector2Array([Vector2(0.083, 0.0), Vector2(0.083, 0.010), Vector2(0.071, 0.019), Vector2(0.063, 0.019), Vector2(0.056, 0.008)]), 0.0015, 0.4, sides)
	kit.use(Stuff.RUBBER, tone, 0.0, 0.98)
	kit.light(power, 0.0)
	kit.spin(PackedVector2Array([Vector2(0.055, 0.006), Vector2(0.050, 0.020), Vector2(0.036, 0.034), Vector2(0.018, 0.041), Vector2(0.0, 0.043)]), 0.001, 0.0, sides, 0.0, TAU, 60.0)
	kit.pop()


# A spot of the shell's front in the picture's units, on its right half (`s` 1) or mirrored on the left.
static func _at(q: Vector2, s: float) -> Vector3:
	return Vector3(q.x * SCALE * s, up(q.y), FRONT)


static func _flat(outline: PackedVector2Array, s: float, faces: Array[PackedVector3Array], outs: PackedVector3Array) -> void:
	var plan := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(plan):
		plan.reverse()
	for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(plan):
		var face := PackedVector3Array()
		for q in piece:
			face.append(_at(q, s))
		faces.append(face)
		outs.append(Vector3.BACK)


# Something sunk `deep` into the shell: walls round `rim` (but for the side from corner `open` to the next), leaning in by `lean` so that
# they never thin to a line, and the flat pieces of its floor.
static func _sunk(rim: PackedVector2Array, floors: Array[PackedInt32Array], deep: float, s: float, open: int, faces: Array[PackedVector3Array], outs: PackedVector3Array, lean := 0.010) -> void:
	var back := Vector3(0.0, 0.0, -deep)
	var turn := 1.0 if Geometry2D.is_polygon_clockwise(rim) else -1.0
	var count := rim.size()
	var ways := PackedVector2Array()
	for k in count:
		ways.append((rim[(k + 1) % count] - rim[k]).orthogonal().normalized() * turn)
	var low := PackedVector2Array()
	for k in count:
		var last := posmod(k - 1, count)
		var met: Vector2 = Geometry2D.line_intersects_line(rim[k] + ways[last] * (0.0 if last == open else lean), rim[k] - rim[last],
			rim[k] + ways[k] * (0.0 if k == open else lean), rim[(k + 1) % count] - rim[k])
		low.append(met)
	for k in count:
		if k == open:
			continue
		var n := (k + 1) % count
		faces.append(PackedVector3Array([_at(rim[k], s), _at(rim[n], s), _at(low[n], s) + back, _at(low[k], s) + back]))
		outs.append(Vector3(ways[k].x * s, ways[k].y, 0.5))
	for piece in floors:
		var face := PackedVector3Array()
		for k in piece:
			face.append(_at(low[k], s) + back)
		faces.append(face)
		outs.append(Vector3.BACK)
