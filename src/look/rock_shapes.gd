class_name RockShapes
extends RefCounted
## The shapes of loose Mars rock, each about 1 m across, made once and shared by everything that strews rocks. A rock is
## a lump of flat faces turned every way, with a few big breaks across it and a foot as wide as its waist, for rocks sit
## in the ground: plain for pebbles, with worn (chamfered) edges for stones, some with a broken-off neighbour or as a
## stack of thin beds, and knocked rough for boulders. Every shape but the pebbles carries a plainer stand-in for far away.
## Vertex colour: rgb darkens the undersides, alpha is 0 on a worn edge.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   var mesh := RockShapes.shape(RockShapes.Size.STONE, gen.randi())

enum Size { PEBBLE, STONE, ROCK, BOULDER }

## How many different shapes each size has.
const VARIANTS := 8
const SHAPE_SEED := 4099
## What each variant is: 0 one lump, 1 a lump with a broken-off neighbour, 2 a stack of beds.
const KINDS: Array[int] = [0, 1, 0, 0, 2, 0, 1, 0]
## Faces of the lump, big breaks across it, and the chamfer of the edges (metres), by `Size`.
const FACES: Array[int] = [8, 12, 13, 15]
const BREAKS: Array[int] = [1, 2, 3, 4]
const BEVELS: Array[float] = [0.0, 0.04, 0.03, 0.0]
## How far a face is knocked out of line, how much of the lump's reach it keeps, and how much a big break leaves.
const KNOCK := 0.30
const KEPT := Vector2(0.84, 1.0)
const BROKEN := Vector2(0.52, 0.80)
## The lowest way a face of the lump looks, and how far it is then turned upright.
const LOWEST := -0.35
const UPRIGHT := 0.25
## A boulder's faces are split until no edge is longer than this, then moved by up to `ROUGH` metres.
const ROUGH_EDGE := 0.15
const ROUGH := 0.045
## Faces that meet at less than this angle (degrees) are shaded as one rough surface.
const CREASE := 38.0
## How dark the undersides get.
const UNDER_DARK := 0.45
## The share of its bounding block a shape must fill, and the tries to get there.
const FILL := 0.40
const TRIES := 12
## Screen error (metres on the shape) from which the plain stand-in takes over.
const PLAIN_ERROR := 0.035

static var _shapes: Dictionary[int, ArrayMesh] = {}


## One of the shapes of `size`; `pick` (any number) says which.
static func shape(size: Size, pick: int) -> ArrayMesh:
	var key := size * VARIANTS + posmod(pick, VARIANTS)
	if not _shapes.has(key):
		_shapes[key] = _make(size, posmod(pick, VARIANTS))
	return _shapes[key]


static func _make(size: Size, variant: int) -> ArrayMesh:
	var gen := RandomNumberGenerator.new()
	gen.seed = SHAPE_SEED + size * 1000 + variant
	var bevel := BEVELS[size]
	var rock := Soup.new()
	# One lump, a lump with a broken-off neighbour, or a stack of beds; pebbles are always one lump.
	var kind := KINDS[variant] if size != Size.PEBBLE else 0
	if kind == 2:
		var y := -0.34
		var wide := 0.52
		for bed in 3:
			var tall := gen.randf_range(0.10, 0.17)
			var turn := Basis(Vector3.UP, gen.randf_range(-0.35, 0.35)) * Basis(Vector3.RIGHT, gen.randf_range(-0.05, 0.05))
			var at := Transform3D(turn, Vector3(gen.randf_range(-0.05, 0.05), y + tall, gen.randf_range(-0.05, 0.05)))
			_break(rock, gen, size, Vector3(wide, tall, wide * 0.8), bevel * 0.7, at)
			y += tall * 1.7
			wide *= gen.randf_range(0.72, 0.92)
	else:
		_break(rock, gen, size, Vector3(0.56, gen.randf_range(0.36, 0.54), gen.randf_range(0.40, 0.54)), bevel, Transform3D.IDENTITY)
		if kind == 1:
			var turn := Basis(Vector3.UP, gen.randf() * TAU) * Basis(Vector3.RIGHT, gen.randf_range(-0.3, 0.3))
			var beside := Vector3.RIGHT.rotated(Vector3.UP, gen.randf() * TAU) * gen.randf_range(0.26, 0.38)
			_break(rock, gen, size, Vector3(0.3, 0.24, 0.26), bevel, Transform3D(turn, beside + Vector3.DOWN * 0.14))
	if size == Size.BOULDER:
		rock = _roughen(rock, variant)
	return rock.mesh()


# Adds to `out` a lump of half-size `half`, placed by `at`; one broken too thin is thrown away and another tried.
static func _break(out: Soup, gen: RandomNumberGenerator, size: Size, half: Vector3, bevel: float, at: Transform3D) -> void:
	for attempt in TRIES:
		var test := Soup.new()
		_cut(test, gen, size, half, bevel, at)
		if test.fill() >= FILL or attempt == TRIES - 1:
			out.append(test)
			return


static func _cut(out: Soup, gen: RandomNumberGenerator, size: Size, half: Vector3, bevel: float, at: Transform3D) -> void:
	var planes: Array[Plane] = []
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		for side: float in [-1.0, 1.0]:
			planes.append(Plane(axis * side, absf(axis.dot(half)) * 1.08))
	# The lump's faces look every way, spread evenly and then knocked out of line.
	var turn := gen.randf() * TAU
	for k in FACES[size]:
		var y := lerpf(1.0, LOWEST, (k + 0.5) / FACES[size])
		var a := turn + k * TAU * 0.618034
		var way := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		planes.append(_face_towards(way + Vector3(gen.randfn(), gen.randfn(), gen.randfn()) * KNOCK, half, gen.randf_range(KEPT.x, KEPT.y)))
	for k in BREAKS[size]:
		planes.append(_face_towards(Vector3(gen.randfn(), gen.randfn() * 0.7 + 0.3, gen.randfn()), half, gen.randf_range(BROKEN.x, BROKEN.y)))
	var points := PackedVector3Array()
	var faces: Array[PackedInt32Array] = []
	var ways := PackedVector3Array()
	for k in planes.size():
		var ids := _face_of(planes, k, points)
		if ids.size() >= 3:
			faces.append(ids)
			ways.append((at.basis.inverse().transposed() * planes[k].normal).normalized())
	# Each face is drawn a little smaller than it is; strips join it to its neighbours along the edges and small fans
	# close the corners.
	var edges: Dictionary[int, Vector2i] = {}
	var corners: Dictionary[int, PackedInt32Array] = {}
	for f in faces.size():
		var ids := faces[f]
		var n := ways[f]
		var middle := Vector3.ZERO
		for id in ids:
			middle += points[id]
		middle /= ids.size()
		var inner := PackedInt32Array()
		for id in ids:
			var p := points[id]
			inner.append(out.add(at * (p + (middle - p) * minf(0.45, bevel / maxf(p.distance_to(middle), 0.001))), n))
		for i in range(1, ids.size() - 1):
			out.face(inner[0], inner[i], inner[i + 1], n, out.index)
		if bevel <= 0.0:
			continue
		var sharp := PackedInt32Array()
		for id in ids:
			sharp.append(out.add(at * points[id], n))
		for i in range(1, ids.size() - 1):
			out.face(sharp[0], sharp[i], sharp[i + 1], n, out.plain)
		for i in ids.size():
			var j := (i + 1) % ids.size()
			var key := mini(ids[i], ids[j]) * 4096 + maxi(ids[i], ids[j])
			var mine := Vector2i(inner[i], inner[j]) if ids[i] < ids[j] else Vector2i(inner[j], inner[i])
			if edges.has(key):
				var other := edges[key]
				var way := n + out.normals[other.x]
				out.face(mine.x, mine.y, other.y, way, out.index)
				out.face(mine.x, other.y, other.x, way, out.index)
			else:
				edges[key] = mine
			var ring: PackedInt32Array = corners.get(ids[i], PackedInt32Array())
			ring.append(inner[i])
			corners[ids[i]] = ring
	for id in corners:
		out.fan(corners[id])


# The face that looks `way` and touches the ellipsoid of half-size `half` once that is shrunk to `kept` of its size. A
# face that would look down is turned nearly upright.
static func _face_towards(way: Vector3, half: Vector3, kept: float) -> Plane:
	var n := Vector3(way.x, way.y if way.y > 0.0 else way.y * UPRIGHT, way.z).normalized()
	return Plane(n, (n * half).length() * kept)


# The corners of the part of plane `k` inside all the others, as places in `points` (which it adds to), in order.
static func _face_of(planes: Array[Plane], k: int, points: PackedVector3Array) -> PackedInt32Array:
	var n := planes[k].normal
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := n.cross(u)
	var c := n * planes[k].d
	var poly := PackedVector3Array([c + (u + w) * 4.0, c + (u - w) * 4.0, c - (u + w) * 4.0, c + (w - u) * 4.0])
	for q in planes.size():
		if q == k:
			continue
		var kept := PackedVector3Array()
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var da := planes[q].distance_to(a)
			var db := planes[q].distance_to(b)
			if da <= 0.0:
				kept.append(a)
			if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
				kept.append(a.lerp(b, da / (da - db)))
		poly = kept
		if poly.size() < 3:
			return PackedInt32Array()
	var ids := PackedInt32Array()
	for p in poly:
		var found := -1
		for i in points.size():
			# Corners closer than 3.5 cm are one: they only make slivers.
			if points[i].distance_squared_to(p) < 0.0012:
				found = i
				break
		if found < 0:
			found = points.size()
			points.append(p)
		if not ids.has(found):
			ids.append(found)
	return ids


# `rock` (sharp faces) knocked rough: its faces split small and their corners moved by noise, the edges kept fairly
# sharp; the plain rock stays as the stand-in for far away.
static func _roughen(rock: Soup, variant: int) -> Soup:
	var noise := FastNoiseLite.new()
	noise.seed = SHAPE_SEED + variant
	noise.frequency = 2.6
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.55
	var soup := PackedVector3Array()
	for i in rock.index:
		soup.append(rock.verts[i])
	var ready := PackedVector3Array()
	while not soup.is_empty():
		var top := soup.size()
		var a := soup[top - 3]
		var b := soup[top - 2]
		var c := soup[top - 1]
		soup.resize(top - 3)
		var ab := a.distance_squared_to(b)
		var bc := b.distance_squared_to(c)
		var ca := c.distance_squared_to(a)
		var most := maxf(ab, maxf(bc, ca))
		if most <= ROUGH_EDGE * ROUGH_EDGE:
			ready.append_array(PackedVector3Array([a, b, c]))
		elif most == ab:
			var m := (a + b) * 0.5
			soup.append_array(PackedVector3Array([a, m, c, m, b, c]))
		elif most == bc:
			var m := (b + c) * 0.5
			soup.append_array(PackedVector3Array([a, b, m, a, m, c]))
		else:
			var m := (c + a) * 0.5
			soup.append_array(PackedVector3Array([a, b, m, m, b, c]))
	var places: Dictionary[Vector3i, int] = {}
	var ids := PackedInt32Array()
	var moved := PackedVector3Array()
	for p in ready:
		var key := Vector3i((p * 2000.0).round())
		if not places.has(key):
			places[key] = moved.size()
			moved.append(p + Vector3(noise.get_noise_3dv(p), noise.get_noise_3dv(p + Vector3(31.0, 0.0, 0.0)) * 0.7,
				noise.get_noise_3dv(p + Vector3(0.0, 57.0, 0.0))) * ROUGH * 2.0)
		ids.append(places[key])
	var out := Soup.new()
	out.append_creased(moved, ids, cos(deg_to_rad(CREASE)))
	var from := out.verts.size()
	out.verts.append_array(rock.verts)
	out.normals.append_array(rock.normals)
	out.wear.append_array(rock.wear)
	for i in rock.index:
		out.plain.append(from + i)
	return out


# A growing triangle mesh, with a second, plainer set of triangles over the same points for far away.
class Soup:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var wear := PackedFloat32Array()
	var index := PackedInt32Array()
	var plain := PackedInt32Array()

	func add(p: Vector3, normal: Vector3) -> int:
		verts.append(p)
		normals.append(normal)
		wear.append(1.0)
		return verts.size() - 1

	# Adds the triangle (`a`, `b`, `c`) to `to`, wound clockwise as seen from the side `way` points to.
	func face(a: int, b: int, c: int, way: Vector3, to: PackedInt32Array) -> void:
		var front := (verts[b] - verts[a]).cross(verts[c] - verts[a]).dot(way) <= 0.0
		to.append(a)
		to.append(b if front else c)
		to.append(c if front else b)

	# Closes the gap between the points `ring` (in any order) of the faces that meet at a corner.
	func fan(ring: PackedInt32Array) -> void:
		if ring.size() < 3:
			return
		var way := Vector3.ZERO
		var middle := Vector3.ZERO
		for i in ring:
			way += normals[i]
			middle += verts[i]
		way = way.normalized()
		middle /= ring.size()
		var u := (verts[ring[0]] - middle).normalized()
		var w := way.cross(u)
		var turns: Dictionary[float, int] = {}
		for i in ring:
			var d := verts[i] - middle
			turns[atan2(d.dot(w), d.dot(u))] = i
		var order := turns.keys()
		order.sort()
		for k in range(1, order.size() - 1):
			face(turns[order[0]], turns[order[k]], turns[order[k + 1]], way, index)

	func append(other: Soup) -> void:
		var from := verts.size()
		verts.append_array(other.verts)
		normals.append_array(other.normals)
		wear.append_array(other.wear)
		for i in other.index:
			index.append(from + i)
		for i in other.plain:
			plain.append(from + i)

	# Adds the triangles `ids` over `points`, each corner shaded by the faces round it that meet at an angle whose
	# cosine is above `crease`.
	func append_creased(points: PackedVector3Array, ids: PackedInt32Array, crease: float) -> void:
		var ways := PackedVector3Array()
		var round: Array[PackedInt32Array] = []
		round.resize(points.size())
		for t in range(0, ids.size(), 3):
			var way := (points[ids[t + 2]] - points[ids[t]]).cross(points[ids[t + 1]] - points[ids[t]])
			for k in 3:
				round[ids[t + k]].append(ways.size())
			ways.append(way)
		for t in range(0, ids.size(), 3):
			@warning_ignore("integer_division")
			var own := ways[t / 3].normalized()
			for k in 3:
				var sum := Vector3.ZERO
				for f in round[ids[t + k]]:
					if ways[f].normalized().dot(own) > crease:
						sum += ways[f]
				index.append(add(points[ids[t + k]], sum.normalized()))

	# How much of its bounding block the shape fills, 0..1.
	func fill() -> float:
		var low := Vector3.ONE * 9.0
		var high := -low
		for p in verts:
			low = low.min(p)
			high = high.max(p)
		var volume := 0.0
		for t in range(0, index.size(), 3):
			volume += verts[index[t]].dot(verts[index[t + 1]].cross(verts[index[t + 2]])) / 6.0
		var span := high - low
		return absf(volume) / maxf(span.x * span.y * span.z, 0.0001)

	func mesh() -> ArrayMesh:
		var colors := PackedColorArray()
		for i in verts.size():
			var shade := 1.0 - UNDER_DARK * (1.0 - smoothstep(-0.5, 0.1, normals[i].y * 0.6 + verts[i].y))
			colors.append(Color(shade, shade, shade, wear[i]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = index
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {} if plain.is_empty() else {PLAIN_ERROR: plain})
		return out
