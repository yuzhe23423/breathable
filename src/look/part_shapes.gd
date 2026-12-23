class_name PartShapes
extends RefCounted
## The shapes built things are made of, with the softened edges real parts have: boxes with bevelled edges, round
## cylinders and cones with chamfered rims, smooth rings and balls. Any other mesh keeps its shape and has its gentle
## edges smoothed over. Shapes are kept, so the same box asked for twice is worked out once.
##
## UVs are in metres, so wear, seams and grime have a real size on every part.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   var shape := PartShapes.of(box_mesh)

## A shape's corners: its faces first (`faces` of them), then the corners of its worn edges.
class Shape:
	extends RefCounted
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	## How many corners, from the first, belong to faces; the rest are on edges that rub bare.
	var faces := 0
	var size := Vector3.ZERO

	func corner(p: Vector3, normal: Vector3, uv: Vector2) -> int:
		verts.append(p)
		normals.append(normal)
		uvs.append(uv)
		return verts.size() - 1

	# Godot's front faces go clockwise; `out` is any direction on the triangle's outer side.
	func tri(a: int, b: int, c: int, out: Vector3) -> void:
		if (verts[b] - verts[a]).cross(verts[c] - verts[a]).dot(out) > 0.0:
			index.append_array(PackedInt32Array([a, c, b]))
		else:
			index.append_array(PackedInt32Array([a, b, c]))

	func quad(a: int, b: int, c: int, d: int, out: Vector3) -> void:
		tri(a, b, c, out)
		tri(a, c, d, out)


## A bevel is this share of a box's thinnest side, and of a cylinder's rim, between the least and most in metres.
const BOX_BEVEL := 0.14
const RIM_BEVEL := 0.10
const LEAST_BEVEL := 0.0015
const MOST_BEVEL := 0.022
## Metres of curve one side of a round part covers, and the fewest and most sides it gets.
const ROUND_STEP := 0.08
const FEWEST_SIDES := 10
const MOST_SIDES := 56
## Edges flatter than this many degrees are smoothed over on shapes that are none of the plain ones.
const SMOOTH_DEGREES := 32.0
## Corners closer than this share one place (as steps per metre).
const WELD := 2000.0
const AXES: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]

static var _kept: Dictionary[String, Shape] = {}


## The softened shape of `mesh`: a BoxMesh, CylinderMesh, TorusMesh or SphereMesh (read by their sizes), or any mesh.
static func of(mesh: Mesh) -> Shape:
	var key := ""
	if mesh is BoxMesh:
		var b := mesh as BoxMesh
		key = "box %s" % b.size
		if not _kept.has(key):
			_kept[key] = _box(b.size)
	elif mesh is CylinderMesh:
		var c := mesh as CylinderMesh
		key = "cylinder %s %s %s" % [c.top_radius, c.bottom_radius, c.height]
		if not _kept.has(key):
			_kept[key] = _cylinder(c.top_radius, c.bottom_radius, c.height)
	elif mesh is TorusMesh:
		var t := mesh as TorusMesh
		key = "ring %s %s" % [t.inner_radius, t.outer_radius]
		if not _kept.has(key):
			_kept[key] = _ring(t.inner_radius, t.outer_radius)
	elif mesh is SphereMesh:
		var s := mesh as SphereMesh
		key = "ball %s %s" % [s.radius, s.height]
		if not _kept.has(key):
			_kept[key] = _ball(s.radius, s.height * 0.5)
	else:
		return _smoothed(mesh, SMOOTH_DEGREES)
	return _kept[key]


## How many sides a round part of `radius` metres needs to look round.
static func sides_for(radius: float) -> int:
	return clampi(roundi(TAU * radius / ROUND_STEP), FEWEST_SIDES, MOST_SIDES)


## Where the point `p` of a face looking along `axis` (0 x, 1 y, 2 z) lies on it, in metres.
static func flat_uv(p: Vector3, axis: int) -> Vector2:
	match axis:
		0:
			return Vector2(p.z, -p.y)
		1:
			return Vector2(p.x, p.z)
	return Vector2(p.x, -p.y)


static func _box(size: Vector3) -> Shape:
	var s := Shape.new()
	s.size = size
	var h := size * 0.5
	var b := clampf(size[size.min_axis_index()] * BOX_BEVEL, LEAST_BEVEL, MOST_BEVEL)
	for k in 3:
		var u := AXES[(k + 1) % 3]
		var w := AXES[(k + 2) % 3]
		var reach := Vector2(u.dot(h) - b, w.dot(h) - b)
		for side: float in [-1.0, 1.0]:
			var out := AXES[k] * side
			var middle := out * AXES[k].dot(h)
			var first := s.verts.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := middle + u * reach.x * q.x + w * reach.y * q.y
				s.corner(p, out, flat_uv(p, k))
			s.quad(first, first + 1, first + 2, first + 3, out)
	s.faces = s.verts.size()
	for k in 3:
		var along := AXES[k] * (AXES[k].dot(h) - b)
		var u := AXES[(k + 1) % 3]
		var w := AXES[(k + 2) % 3]
		for su: float in [-1.0, 1.0]:
			for sw: float in [-1.0, 1.0]:
				var on_u := u * su * u.dot(h) + w * sw * (w.dot(h) - b)
				var on_w := w * sw * w.dot(h) + u * su * (u.dot(h) - b)
				var uv_low := flat_uv(on_u - along, (k + 1) % 3)
				var uv_high := flat_uv(on_u + along, (k + 1) % 3)
				var first := s.corner(on_u - along, u * su, uv_low)
				s.corner(on_u + along, u * su, uv_high)
				s.corner(on_w + along, w * sw, uv_high + Vector2(b, b))
				s.corner(on_w - along, w * sw, uv_low + Vector2(b, b))
				s.quad(first, first + 1, first + 2, first + 3, u * su + w * sw)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var signs := Vector3(sx, sy, sz)
				var inner := (h - Vector3.ONE * b) * signs
				var uv := flat_uv(inner, 0)
				var first := s.corner(inner + Vector3(sx * b, 0.0, 0.0), Vector3(sx, 0.0, 0.0), uv)
				s.corner(inner + Vector3(0.0, sy * b, 0.0), Vector3(0.0, sy, 0.0), uv + Vector2(b, 0.0))
				s.corner(inner + Vector3(0.0, 0.0, sz * b), Vector3(0.0, 0.0, sz), uv + Vector2(0.0, b))
				s.tri(first, first + 1, first + 2, signs)
	return s


static func _cylinder(top: float, bottom: float, height: float) -> Shape:
	var s := Shape.new()
	var widest := maxf(top, bottom)
	s.size = Vector3(widest * 2.0, height, widest * 2.0)
	var sides := sides_for(widest)
	var bevel := clampf(minf(height, widest) * RIM_BEVEL, LEAST_BEVEL, MOST_BEVEL)
	var bevel_top := minf(bevel, top * 0.6)
	var bevel_bottom := minf(bevel, bottom * 0.6)
	var half := height * 0.5
	var lean := atan2(bottom - top, height)
	var middle := (top + bottom) * 0.5
	var side_low := _round_row(s, sides, bottom, -half + bevel_bottom, lean, 0.0, middle)
	var side_high := _round_row(s, sides, top, half - bevel_top, lean, 0.0, middle)
	_join_rows(s, sides, side_low, side_high, 0.0)
	_cap(s, sides, top - bevel_top, half, 1.0)
	_cap(s, sides, bottom - bevel_bottom, -half, -1.0)
	s.faces = s.verts.size()
	if bevel_bottom > 0.0:
		_join_rows(s, sides, _round_row(s, sides, bottom - bevel_bottom, -half, lean, -1.0, middle),
			_round_row(s, sides, bottom, -half + bevel_bottom, lean, 0.0, middle), -1.0)
	if bevel_top > 0.0:
		_join_rows(s, sides, _round_row(s, sides, top, half - bevel_top, lean, 0.0, middle),
			_round_row(s, sides, top - bevel_top, half, lean, 1.0, middle), 1.0)
	return s


# One ring of corners `radius` out at height `y`: facing out from a side leaning `lean`, or straight up or down for
# `upright` 1 or -1. Returns its first corner.
static func _round_row(s: Shape, sides: int, radius: float, y: float, lean: float, upright: float, uv_radius: float) -> int:
	var first := s.verts.size()
	for i in sides + 1:
		var a := TAU * i / sides
		var dir := Vector3(sin(a), 0.0, cos(a))
		var normal := (dir * cos(lean) + Vector3.UP * sin(lean)).normalized() if upright == 0.0 else Vector3.UP * upright
		s.corner(dir * radius + Vector3.UP * y, normal, Vector2(a * uv_radius, -y))
	return first


static func _join_rows(s: Shape, sides: int, low: int, high: int, rise: float) -> void:
	for i in sides:
		var out := Vector3(s.verts[low + i].x + s.verts[low + i + 1].x, 0.0, s.verts[low + i].z + s.verts[low + i + 1].z) \
			+ Vector3(s.verts[high + i].x + s.verts[high + i + 1].x, 0.0, s.verts[high + i].z + s.verts[high + i + 1].z)
		s.quad(low + i, low + i + 1, high + i + 1, high + i, out.normalized() + Vector3.UP * rise)


static func _cap(s: Shape, sides: int, radius: float, y: float, upright: float) -> void:
	if radius < LEAST_BEVEL:
		return
	var up := Vector3.UP * upright
	var centre := s.corner(Vector3.UP * y, up, Vector2.ZERO)
	for i in sides + 1:
		var a := TAU * i / sides
		s.corner(Vector3(sin(a) * radius, y, cos(a) * radius), up, Vector2(sin(a), cos(a)) * radius)
	for i in sides:
		s.tri(centre, centre + 1 + i, centre + 2 + i, up)


static func _ring(inner: float, outer: float) -> Shape:
	var s := Shape.new()
	var thick := (outer - inner) * 0.5
	var middle := (outer + inner) * 0.5
	s.size = Vector3(outer * 2.0, thick * 2.0, outer * 2.0)
	var sides := sides_for(outer)
	var round_sides := clampi(roundi(TAU * thick / 0.05), 8, 14)
	for i in sides + 1:
		var a := TAU * i / sides
		var dir := Vector3(sin(a), 0.0, cos(a))
		for k in round_sides + 1:
			var b := TAU * k / round_sides
			var normal := dir * cos(b) + Vector3.UP * sin(b)
			s.corner(dir * middle + normal * thick, normal, Vector2(a * middle, b * thick))
	_grid(s, sides, round_sides)
	return s


static func _ball(radius: float, half_height: float) -> Shape:
	var s := Shape.new()
	s.size = Vector3(radius * 2.0, half_height * 2.0, radius * 2.0)
	var sides := maxi(sides_for(radius), 20)
	var rows := sides / 2
	for i in sides + 1:
		var a := TAU * i / sides
		for k in rows + 1:
			var b := PI * k / rows - PI * 0.5
			var dir := Vector3(sin(a) * cos(b), sin(b), cos(a) * cos(b))
			var normal := Vector3(dir.x / radius, dir.y / half_height, dir.z / radius).normalized()
			s.corner(Vector3(dir.x * radius, dir.y * half_height, dir.z * radius), normal, Vector2(a, b) * radius)
	_grid(s, sides, rows)
	return s


# Joins `across` + 1 columns of `up` + 1 corners each, facing along the corners' own normals.
static func _grid(s: Shape, across: int, up: int) -> void:
	for i in across:
		for k in up:
			var a := i * (up + 1) + k
			var b := a + up + 1
			s.quad(a, b, b + 1, a + 1, s.normals[a] + s.normals[b] + s.normals[a + 1] + s.normals[b + 1])
	s.faces = s.verts.size()


static func _smoothed(mesh: Mesh, degrees: float) -> Shape:
	var s := Shape.new()
	var points := mesh.get_faces()
	s.verts = points
	s.normals = smooth_normals(points, degrees, true)
	s.uvs.resize(points.size())
	s.index.resize(points.size())
	var low := Vector3.ZERO if points.is_empty() else points[0]
	var high := low
	for t in range(0, points.size(), 3):
		var axis := (points[t + 2] - points[t]).cross(points[t + 1] - points[t]).abs().max_axis_index()
		for k in 3:
			var p := points[t + k]
			s.uvs[t + k] = flat_uv(p, axis)
			s.index[t + k] = t + k
			low = low.min(p)
			high = high.max(p)
	s.size = high - low
	s.faces = points.size()
	return s


## One normal per corner of the triangles `points` (three corners each): the average of the faces meeting there, weighed
## by their size, leaving out those that turn away by more than `degrees`, so flat faces stay flat, bevels round off and
## real edges stay sharp. `clockwise` when the triangles wind Godot's way.
static func smooth_normals(points: PackedVector3Array, degrees: float, clockwise: bool) -> PackedVector3Array:
	var count := points.size() / 3
	var faces := PackedVector3Array()
	faces.resize(count)
	var units := PackedVector3Array()
	units.resize(count)
	var meeting: Dictionary[Vector3i, PackedInt32Array] = {}
	var places: Array[Vector3i] = []
	places.resize(points.size())
	for t in count:
		var a := points[t * 3]
		var face := (points[t * 3 + 1] - a).cross(points[t * 3 + 2] - a)
		faces[t] = -face if clockwise else face
		units[t] = faces[t].normalized()
		for k in range(t * 3, t * 3 + 3):
			var place := Vector3i((points[k] * WELD).round())
			places[k] = place
			if meeting.has(place):
				meeting[place].append(t)
			else:
				meeting[place] = PackedInt32Array([t])
	var limit := cos(deg_to_rad(degrees))
	var out := PackedVector3Array()
	out.resize(points.size())
	for k in points.size():
		var own := units[k / 3]
		var sum := Vector3.ZERO
		for other: int in meeting[places[k]]:
			if units[other].dot(own) >= limit:
				sum += faces[other]
		out[k] = sum.normalized() if sum.length_squared() > 0.0 else own
	return out
