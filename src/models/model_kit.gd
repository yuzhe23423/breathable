class_name ModelKit
extends RefCounted
## A small mesh kit for rebuilding scanned objects in Godot: chamfered boxes, extruded footprints, lofts, lathes,
## rings and repeats, gathered per material class and merged into one mesh per class (one draw call each), tinted by
## vertex colour, its gentle edges shaded round and its sharp ones sharp. Metres, Y up, the object stands on y = 0 and
## faces +Z.
##
## A footprint is a PackedVector2Array of (x, z) points going round the outline, either way round.
##
## Copied from the image-to-godot skill (assets/model_kit.gd); change it here freely.

## Triangles of one shape before it joins a class: three corners and three UVs per triangle. Each triangle is
## counter-clockwise seen from its outer side; `build` turns them into Godot's clockwise front faces.
class Geo:
	extends RefCounted
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()

	## Adds triangle (a, b, c), turned so it faces along `out` (any vector on its outer side). Degenerate
	## triangles are dropped.
	func tri(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, out: Vector3) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-12:
			return
		if n.dot(out) < 0.0:
			verts.append_array(PackedVector3Array([a, c, b]))
			uvs.append_array(PackedVector2Array([ua, uc, ub]))
		else:
			verts.append_array(PackedVector3Array([a, b, c]))
			uvs.append_array(PackedVector2Array([ua, ub, uc]))

	## Adds quad a-b-c-d (corners in order round it) as two triangles facing along `out`.
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2,
			out: Vector3) -> void:
		tri(a, b, c, ua, ub, uc, out)
		tri(a, c, d, ua, uc, ud, out)

	## Adds every triangle of `other`.
	func merge(other: Geo) -> Geo:
		verts.append_array(other.verts)
		uvs.append_array(other.uvs)
		return self

	## Triangle count.
	func triangles() -> int:
		return verts.size() / 3


## A mitred corner of `inset` moves at most this many times its distance, so sharp corners don't spike.
const MITER_LIMIT := 3.0
## Edges flatter than this many degrees are shaded round.
const SMOOTH_DEGREES := 34.0
## A face narrower than this many metres, and this many times longer than it is wide, is a bevel that rubs bare.
const EDGE_WIDTH := 0.02
const EDGE_LENGTH := 2.2

var _classes: Dictionary = {}


## Adds `geo` to class `cls`, moved by `place`, tinted `tint` (multiplies the class material's colour; sRGB).
## Returns the kit, so adds chain.
func add(cls: String, geo: Geo, place := Transform3D.IDENTITY, tint := Color.WHITE) -> ModelKit:
	var cols := PackedColorArray()
	cols.resize(geo.verts.size())
	cols.fill(tint)
	_append(cls, geo.verts, geo.uvs, cols, place)
	return self


## Adds everything added to `other` so far, moved by `place`: for a part that repeats whole, like one of a pair.
## Returns the kit, so adds chain.
func merge(other: ModelKit, place := Transform3D.IDENTITY) -> ModelKit:
	for cls: String in other._classes:
		var from: Dictionary = other._classes[cls]
		_append(cls, from["v"], from["uv"], from["c"], place)
	return self


func _append(cls: String, points: PackedVector3Array, uvs: PackedVector2Array, cols: PackedColorArray,
		place: Transform3D) -> void:
	if not _classes.has(cls):
		_classes[cls] = {"v": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var into: Dictionary = _classes[cls]
	var verts: PackedVector3Array = place * points
	if place.basis.determinant() < 0.0:
		# a mirrored part: swap two corners of each triangle, so it still faces outward
		uvs = uvs.duplicate()
		for i in range(0, verts.size(), 3):
			var v := verts[i + 1]
			verts[i + 1] = verts[i + 2]
			verts[i + 2] = v
			var uv := uvs[i + 1]
			uvs[i + 1] = uvs[i + 2]
			uvs[i + 2] = uv
	into["v"].append_array(verts)
	into["uv"].append_array(uvs)
	into["c"].append_array(cols)


## The material classes added so far.
func classes() -> Array:
	return _classes.keys()


## Cuts away everything added so far that lies inside the convex volume `planes` (see `slab`), as for a passage under
## a building. Parts added afterwards (the passage's lining) stay whole.
func carve(planes: Array[Plane]) -> ModelKit:
	for cls: String in _classes:
		_classes[cls] = _carve(_classes[cls], planes)
	return self


## One MeshInstance3D per class under a new Node3D, each named after its class. `materials` maps a class to a
## Material or a Color (made into a matte material); vertex colours are switched on for each. A class with no entry
## is drawn magenta and reported. UVs are metres across each face, except under a material with a picture of its own,
## which keeps the UVs its shapes were given. Under a `Surfaces.hull` material thin bevels are marked as worn edges.
func build(materials: Dictionary) -> Node3D:
	var root := Node3D.new()
	for cls: String in _classes:
		var into: Dictionary = _classes[cls]
		var verts: PackedVector3Array = into["v"]
		var uvs: PackedVector2Array = into["uv"]
		var cols: PackedColorArray = into["c"]
		var look := _material_for(cls, materials.get(cls))
		var pictured := look is StandardMaterial3D and (look as StandardMaterial3D).albedo_texture != null
		var wears := Surfaces.wears(look)
		var normals := PartShapes.smooth_normals(verts, SMOOTH_DEGREES, false)
		var out_v := PackedVector3Array()
		var out_n := PackedVector3Array()
		var out_uv := PackedVector2Array()
		var out_c := PackedColorArray()
		out_v.resize(verts.size())
		out_n.resize(verts.size())
		out_uv.resize(verts.size())
		out_c.resize(verts.size())
		for i in range(0, verts.size(), 3):
			var a := verts[i]
			var b := verts[i + 1]
			var c := verts[i + 2]
			# Godot's front faces are clockwise: the kit's counter-clockwise a, b, c goes out as a, c, b.
			out_v[i] = a
			out_v[i + 1] = c
			out_v[i + 2] = b
			out_n[i] = normals[i]
			out_n[i + 1] = normals[i + 2]
			out_n[i + 2] = normals[i + 1]
			out_c[i] = cols[i]
			out_c[i + 1] = cols[i + 2]
			out_c[i + 2] = cols[i + 1]
			if pictured:
				out_uv[i] = uvs[i]
				out_uv[i + 1] = uvs[i + 2]
				out_uv[i + 2] = uvs[i + 1]
				continue
			var face := (b - a).cross(c - a)
			var axis := face.abs().max_axis_index()
			out_uv[i] = PartShapes.flat_uv(a, axis)
			out_uv[i + 1] = PartShapes.flat_uv(c, axis)
			out_uv[i + 2] = PartShapes.flat_uv(b, axis)
			if wears:
				var longest := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
				var width := face.length() / longest
				if width < EDGE_WIDTH and longest > width * EDGE_LENGTH:
					out_c[i].a = 0.0
					out_c[i + 1].a = 0.0
					out_c[i + 2].a = 0.0
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = out_v
		arrays[Mesh.ARRAY_NORMAL] = out_n
		arrays[Mesh.ARRAY_TEX_UV] = out_uv
		arrays[Mesh.ARRAY_COLOR] = out_c
		var mesh := ArrayMesh.new()
		if not out_v.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var node := MeshInstance3D.new()
		node.name = cls
		node.mesh = mesh
		node.material_override = look
		root.add_child(node)
	return root


## A matte material of colour `color` (sRGB), with `texture` if given, that multiplies in the kit's vertex tints.
static func material(color := Color.WHITE, roughness := 0.85, texture: Texture2D = null) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	if texture != null:
		mat.albedo_texture = texture
	return mat


## A transform: move to (x, y, z), turn `ry` radians about Y, scale by `s` (a number or a Vector3).
static func at(x := 0.0, y := 0.0, z := 0.0, ry := 0.0, s: Variant = 1.0) -> Transform3D:
	var scale := Vector3(s, s, s) if (s is float or s is int) else (s as Vector3)
	return Transform3D(Basis(Vector3.UP, ry) * Basis.from_scale(scale), Vector3(x, y, z))


## A `w` x `d` rectangle footprint centred on the origin.
static func rect(w: float, d: float) -> PackedVector2Array:
	var x := w * 0.5
	var z := d * 0.5
	return PackedVector2Array([Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-x, z)])


## A regular `sides`-gon footprint of circumradius `r`; a flat side faces +Z when `flat_front`.
static func ngon(sides: int, r: float, flat_front := true) -> PackedVector2Array:
	var off := PI / sides if flat_front else 0.0
	var out := PackedVector2Array()
	for i in sides:
		var a := off + float(i) / sides * TAU
		out.append(Vector2(sin(a) * r, cos(a) * r))
	return out


## A footprint with every corner cut by `cut` metres (an octagon from a rectangle, say).
static func cut_corners(points: PackedVector2Array, cut: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for i in n:
		var p := points[i]
		for q: Vector2 in [points[(i + n - 1) % n], points[(i + 1) % n]]:
			var len := p.distance_to(q)
			out.append(p + (q - p) * (minf(cut, len / 2.5) / len))
	return out


## The footprint moved `d` metres inward (outward when negative): a recessed ground floor, an overhanging slab, a
## terrace set back. Corners are mitred, capped at 3d so sharp ones don't spike. Keep d well under half the narrowest
## part, or the outline folds over itself; for deeper setbacks place separate blocks.
static func inset(points: PackedVector2Array, d: float) -> PackedVector2Array:
	var n := points.size()
	var inward := _inward_sign(points)
	var out := PackedVector2Array()
	for i in n:
		var p := points[i]
		var n1 := _edge_normal(points[(i + n - 1) % n], p, inward)
		var n2 := _edge_normal(p, points[(i + 1) % n], inward)
		out.append(p + _miter(n1, n2) * d)
	return out


## Part of an outline from point index `from` to `to`, going round in the outline's order. Fractional indices land
## part-way along an edge: 14.5 is half-way from point 14 to 15.
static func edge_path(outline: PackedVector2Array, from: float, to: float) -> PackedVector2Array:
	var n := outline.size()
	var end := to + n if to <= from else to
	var out := PackedVector2Array([_along(outline, from)])
	for k in range(floori(from) + 1, ceili(end)):
		out.append(outline[k % n])
	out.append(_along(outline, end))
	return out


## A band inside an outline along its edge from `from` to `to` (as `edge_path`), between `outer` and `inner` metres
## in from the edge: a wing along a street. Two bands with the same span and different `outer` loft into a raked
## wall: `loft(edge_band(o, a, b, 0, d), edge_band(o, a, b, 3, d), h)`.
static func edge_band(outline: PackedVector2Array, from: float, to: float, outer: float, inner: float) -> PackedVector2Array:
	var inward := _inward_sign(outline)
	var path := edge_path(outline, from, to)
	var m := path.size()
	var outer_side := PackedVector2Array()
	var inner_side := PackedVector2Array()
	for i in m:
		var p := path[i]
		var n1 := _edge_normal(path[i - 1], p, inward) if i > 0 else _edge_normal(p, path[1], inward)
		var n2 := _edge_normal(p, path[i + 1], inward) if i < m - 1 else n1
		var miter := _miter(n1, n2)
		outer_side.append(p + miter * outer)
		inner_side.append(p + miter * inner)
	inner_side.reverse()
	outer_side.append_array(inner_side)
	return outer_side


## Walls from outline `bottom` at y = 0 to outline `top` at y = `h` (same number of points, in the same order), with
## a flat roof on `top` and no floor: a raked facade (`top` = `inset(bottom, d)`), a stepped plinth, a hip roof
## (`top` shrunk to a ridge), a ramp. Wall UVs are metres: u along the bottom outline, v down from the base (so a
## texture reads upright), as on a prism.
static func loft(bottom: PackedVector2Array, top: PackedVector2Array, h: float, roof := true) -> Geo:
	var geo := Geo.new()
	if bottom.size() != top.size():
		push_error("ModelKit.loft: outlines need the same number of points (%d, %d)" % [bottom.size(), top.size()])
		return geo
	_walls(geo, bottom, 0.0, top, h, _outward_sign(bottom))
	if roof:
		_cap(geo, top, [], h, true)
	return geo


## A footprint extruded from y = 0 up to `h`, its top and bottom edges chamfered by `bevel` (0 for sharp), with
## `holes` cut through it (courtyards, lower roofs it surrounds). Wall UVs are metres: u along the wall, v down from
## the base, so `tile(geo, 1 / bay, 1 / floor)` starts a whole floor at the ground.
static func prism(points: PackedVector2Array, h: float, bevel := 0.0, holes: Array = []) -> Geo:
	var geo := Geo.new()
	var b := minf(bevel, h / 3.0)
	var outlines: Array = [points]
	outlines.append_array(holes)
	for k in outlines.size():
		var outline: PackedVector2Array = outlines[k]
		# a hole's walls face into the hole, and its chamfer opens the hole wider
		var side := _outward_sign(outline) * (-1.0 if k > 0 else 1.0)
		var grow := -b if k > 0 else b
		if b > 0.0:
			var rim := inset(outline, grow)
			_walls(geo, rim, 0.0, outline, b, side)
			_walls(geo, outline, b, outline, h - b, side)
			_walls(geo, outline, h - b, rim, h, side)
		else:
			_walls(geo, outline, 0.0, outline, h, side)
	var cap_outline := inset(points, b) if b > 0.0 else points
	var cap_holes: Array = []
	for hole: PackedVector2Array in holes:
		cap_holes.append(inset(hole, -b) if b > 0.0 else hole)
	_cap(geo, cap_outline, cap_holes, h, true)
	_cap(geo, cap_outline, cap_holes, 0.0, false)
	return geo


## A box `w` x `h` x `d` standing on y = 0, centred in x and z, its edges chamfered by `bevel`.
static func box(w: float, h: float, d: float, bevel := 0.0) -> Geo:
	return prism(rect(w, d), h, bevel)


## A solid of revolution from (radius, y) points, bottom to top, with `sides` facets around. A closed solid starts
## and ends at radius 0; otherwise it is an open tube (fine for walls). UVs run 0..1 around and up.
static func lathe(profile: PackedVector2Array, sides := 24) -> Geo:
	var geo := Geo.new()
	var n := profile.size()
	for i in sides:
		var a0 := float(i) / sides * TAU
		var a1 := float(i + 1) / sides * TAU
		var mid := (a0 + a1) * 0.5
		var radial := Vector3(sin(mid), 0.0, cos(mid))
		for k in n - 1:
			var p := profile[k]
			var q := profile[k + 1]
			var step := (q - p).normalized()
			var out := radial * step.y - Vector3.UP * step.x
			var v0 := float(k) / (n - 1)
			var v1 := float(k + 1) / (n - 1)
			geo.quad(_spin(p, a0), _spin(p, a1), _spin(q, a1), _spin(q, a0),
				Vector2(float(i) / sides, v0), Vector2(float(i + 1) / sides, v0),
				Vector2(float(i + 1) / sides, v1), Vector2(float(i) / sides, v1), out)
	return geo


## A ring (a band round a tower) from radius `r_in` to `r_out`, `h` tall, its base at y = 0.
static func ring(r_in: float, r_out: float, h: float, sides := 24) -> Geo:
	return lathe(PackedVector2Array([Vector2(r_in, 0.0), Vector2(r_out, 0.0), Vector2(r_out, h), Vector2(r_in, h),
		Vector2(r_in, 0.0)]), sides)


## Scales `geo`'s UVs so a repeating texture tiles `u` times across and `v` times up it; parts sharing one material
## each set their own tiling this way. Returns `geo`.
static func tile(geo: Geo, u: float, v: float) -> Geo:
	for i in geo.uvs.size():
		geo.uvs[i] = Vector2(geo.uvs[i].x * u, geo.uvs[i].y * v)
	return geo


## Calls `make.call(i, angle)` for `n` steps round the Y axis, for ribs, columns or windows in a ring.
static func around(n: int, make: Callable, start := 0.0) -> void:
	for i in n:
		make.call(i, start + float(i) / n * TAU)


## The planes of an upright prism over a convex footprint (either way round), from `y0` to `y1`, for `carve`. Each
## plane's normal points out of the volume.
static func slab(points: PackedVector2Array, y0: float, y1: float) -> Array[Plane]:
	var centre := Vector2.ZERO
	for p in points:
		centre += p
	centre /= points.size()
	var planes: Array[Plane] = []
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var n := Vector3(b.y - a.y, 0.0, -(b.x - a.x)).normalized()
		if n.x * (centre.x - a.x) + n.z * (centre.y - a.y) > 0.0:
			n = -n
		planes.append(Plane(n, Vector3(a.x, 0.0, a.y)))
	planes.append(Plane(Vector3.UP, y1))
	planes.append(Plane(Vector3.DOWN, -y0))
	return planes


## A tiling facade texture: `cols` x `rows` windows in one tile, glass framed by wall. Options (all optional):
## wall, glass, sill (Colors), frame_x (wall between panes side by side), frame_y (wall between floors), each a
## fraction of a window's cell, cols, rows, px. Ribbon windows: small frame_x (~0.1), large frame_y (~0.35-0.4).
static func window_texture(o: Dictionary = {}) -> ImageTexture:
	var px: int = o.get("px", 64)
	var cols: int = o.get("cols", 1)
	var rows: int = o.get("rows", 1)
	var fx: float = o.get("frame_x", o.get("frame", 0.18))
	var fy: float = o.get("frame_y", float(o.get("frame", 0.18)) * 1.6)
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	img.fill(o.get("wall", Color("e9e2d0")))
	var cw := float(px) / cols
	var ch := float(px) / rows
	for i in cols:
		for j in rows:
			img.fill_rect(Rect2i(roundi(i * cw + cw * fx / 2.0), roundi(j * ch + ch * fy / 2.0),
				roundi(cw * (1.0 - fx)), roundi(ch * (1.0 - fy))), o.get("glass", Color("5f8f92")))
			if o.has("sill"):
				img.fill_rect(Rect2i(roundi(i * cw), roundi(j * ch + ch * (1.0 - fy / 2.0)), roundi(cw),
					maxi(1, roundi(ch * fy * 0.25))), o["sill"])
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Triangles under `root`, for checking the budget.
static func triangles(root: Node) -> int:
	var n := 0
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "MeshInstance3D", true, false))
	for node in nodes:
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			n += (index.size() if not index.is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n


static func _material_for(cls: String, entry: Variant) -> Material:
	if entry is Color:
		return material(entry)
	if entry is StandardMaterial3D:
		var mat := entry as StandardMaterial3D
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		return mat
	if entry is Material:
		return entry
	push_error("ModelKit.build: no material for class '%s'; drawn magenta" % cls)
	return material(Color.MAGENTA)


# +1 when the outline goes counter-clockwise in the (x, z) plane (shoelace area > 0), else -1.
static func _winding(points: PackedVector2Array) -> float:
	var area := 0.0
	for i in points.size():
		var p := points[i]
		var q := points[(i + 1) % points.size()]
		area += p.x * q.y - q.x * p.y
	return 1.0 if area > 0.0 else -1.0


# Sign that turns an edge's left-hand normal outward.
static func _outward_sign(points: PackedVector2Array) -> float:
	return -_winding(points)


static func _inward_sign(points: PackedVector2Array) -> float:
	return _winding(points)


# Unit normal of edge a -> b pointing inward (for `inward` from `_inward_sign`).
static func _edge_normal(a: Vector2, b: Vector2, inward: float) -> Vector2:
	var e := b - a
	var len := e.length()
	if len == 0.0:
		return Vector2.ZERO
	return Vector2(-e.y, e.x) / len * inward


static func _miter(n1: Vector2, n2: Vector2) -> Vector2:
	var k := 1.0 + n1.dot(n2)
	if absf(k) < 1e-6:
		k = 1e-6
	var m := (n1 + n2) / k
	if m.length() > MITER_LIMIT:
		m = m.normalized() * MITER_LIMIT
	return m


static func _along(outline: PackedVector2Array, t: float) -> Vector2:
	var n := outline.size()
	var i := floori(t) % n
	var f := t - floorf(t)
	return outline[i].lerp(outline[(i + 1) % n], f)


static func _spin(p: Vector2, a: float) -> Vector3:
	return Vector3(sin(a) * p.x, p.y, cos(a) * p.x)


# Walls between outline `low` at `y0` and outline `high` at `y1` (same count); `side` turns each edge's left-hand
# normal toward the outer side of the wall.
static func _walls(geo: Geo, low: PackedVector2Array, y0: float, high: PackedVector2Array, y1: float, side: float) -> void:
	var u := 0.0
	var n := low.size()
	for i in n:
		var j := (i + 1) % n
		var len := low[i].distance_to(low[j])
		var e := low[j] - low[i]
		var out := Vector3(-e.y, 0.0, e.x) * side
		geo.quad(Vector3(low[i].x, y0, low[i].y), Vector3(low[j].x, y0, low[j].y),
			Vector3(high[j].x, y1, high[j].y), Vector3(high[i].x, y1, high[i].y),
			Vector2(u, -y0), Vector2(u + len, -y0), Vector2(u + len, -y1), Vector2(u, -y1), out)
		u += len


# A flat cap over `outline` with `holes` at height `y`, facing up or down.
static func _cap(geo: Geo, outline: PackedVector2Array, holes: Array, y: float, up: bool) -> void:
	var poly := _bridge(outline, holes)
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty() and not holes.is_empty():
		push_error("ModelKit: a cap with %d holes could not be triangulated; capped without them" % holes.size())
		poly = outline
		idx = Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		push_error("ModelKit: an outline of %d points could not be triangulated (it crosses itself?)" % outline.size())
		return
	var out := Vector3.UP if up else Vector3.DOWN
	for t in range(0, idx.size(), 3):
		var a := poly[idx[t]]
		var b := poly[idx[t + 1]]
		var c := poly[idx[t + 2]]
		geo.tri(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), a, b, c, out)


# One outline with each hole joined in by a cut from the hole's rightmost point to the nearest outline point it can
# see, so an ear-clipping triangulator caps it with the holes open.
static func _bridge(outline: PackedVector2Array, holes: Array) -> PackedVector2Array:
	if holes.is_empty():
		return outline
	var poly := outline.duplicate()
	if _winding(poly) < 0.0:
		poly.reverse()
	var sorted: Array = holes.duplicate()
	sorted.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool:
		return _max_x(a) > _max_x(b))
	for i in sorted.size():
		var hole: PackedVector2Array = sorted[i].duplicate()
		if _winding(hole) > 0.0:
			hole.reverse()
		var m := 0
		for k in hole.size():
			if hole[k].x > hole[m].x:
				m = k
		var from := hole[m]
		var best := -1
		var best_d := INF
		for k in poly.size():
			var d := from.distance_squared_to(poly[k])
			if d < best_d and _clear(from, poly[k], poly, sorted.slice(i)):
				best = k
				best_d = d
		if best < 0:
			return outline
		var merged := PackedVector2Array()
		for k in best + 1:
			merged.append(poly[k])
		for k in hole.size() + 1:
			merged.append(hole[(m + k) % hole.size()])
		for k in range(best, poly.size()):
			merged.append(poly[k])
		poly = merged
	return poly


static func _max_x(points: PackedVector2Array) -> float:
	var x := -INF
	for p in points:
		x = maxf(x, p.x)
	return x


# True when segment a-b crosses no edge of `poly` or of `holes` (touching at its own ends is allowed).
static func _clear(a: Vector2, b: Vector2, poly: PackedVector2Array, holes: Array) -> bool:
	var rings: Array = [poly]
	rings.append_array(holes)
	for ring_points: PackedVector2Array in rings:
		for k in ring_points.size():
			var p := ring_points[k]
			var q := ring_points[(k + 1) % ring_points.size()]
			if p.is_equal_approx(a) or p.is_equal_approx(b) or q.is_equal_approx(a) or q.is_equal_approx(b):
				continue
			if Geometry2D.segment_intersects_segment(a, b, p, q) != null:
				return false
	return true


# The part of a class's triangles outside the convex volume `planes`: each triangle is split by the planes in turn;
# what lies outside a plane is kept, what lies inside goes on to the next, and what is inside them all is dropped.
static func _carve(into: Dictionary, planes: Array[Plane]) -> Dictionary:
	var verts: PackedVector3Array = into["v"]
	var uvs: PackedVector2Array = into["uv"]
	var cols: PackedColorArray = into["c"]
	var out := {"v": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	for t in range(0, verts.size(), 3):
		var rest: Array = []
		for k in 3:
			rest.append([verts[t + k], uvs[t + k], cols[t + k]])
		for plane in planes:
			var ds: Array[float] = []
			for c: Array in rest:
				ds.append(plane.distance_to(c[0]))
			if ds.all(func(d: float) -> bool: return d >= -1e-5):
				_emit(out, rest)
				rest = []
				break
			if ds.all(func(d: float) -> bool: return d <= 1e-5):
				continue
			var keep: Array = []
			var inner: Array = []
			for i in rest.size():
				var j := (i + 1) % rest.size()
				var a := ds[i]
				var b := ds[j]
				if a >= 0.0:
					keep.append(rest[i])
				if a <= 0.0:
					inner.append(rest[i])
				if (a > 0.0 and b < 0.0) or (a < 0.0 and b > 0.0):
					var f := a / (a - b)
					var mid := [(rest[i][0] as Vector3).lerp(rest[j][0], f), (rest[i][1] as Vector2).lerp(rest[j][1], f),
						(rest[i][2] as Color).lerp(rest[j][2], f)]
					keep.append(mid)
					inner.append(mid)
			if keep.size() >= 3:
				_emit(out, keep)
			rest = inner
			if rest.size() < 3:
				break
	return out


static func _emit(out: Dictionary, poly: Array) -> void:
	for k in range(1, poly.size() - 1):
		for c: Array in [poly[0], poly[k], poly[k + 1]]:
			out["v"].append(c[0])
			out["uv"].append(c[1])
			out["c"].append(c[2])
