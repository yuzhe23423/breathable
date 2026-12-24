extends RefCounted
## The plainer shape a machine's shadow is drawn from: its own surface as corners only, without the small parts and with
## everything flat drawn in as few triangles as it takes, and plainer versions of that for further off. A machine is drawn
## once for the eye but several times for its shadows, which show nothing finer than a few centimetres.

## Parts less than this many metres across cast no shadow of their own, nor do parts less than this many times the stray
## across in the versions for further off.
const LEAST := 0.07
const LEAST_STRAYS := 4.0
## How far the shape may stray from the real surface, in metres: close by, then in each version for further off.
const STRAY: Array[float] = [0.008, 0.03, 0.08, 0.2]
## Corners closer together than this many metres are one.
const WELD := 0.0002


## The shade of the surface with corners `verts` and triangles `index`.
static func of(verts: PackedVector3Array, index: PackedInt32Array) -> ArrayMesh:
	var corners := PackedVector3Array()
	var place := PackedInt32Array()
	place.resize(verts.size())
	var seen: Dictionary[Vector3i, int] = {}
	for i in verts.size():
		var key := Vector3i((verts[i] / WELD).round())
		if not seen.has(key):
			seen[key] = corners.size()
			corners.append(verts[i])
		place[i] = seen[key]
	var whole := PackedInt32Array()
	for t in range(0, index.size(), 3):
		var a := place[index[t]]
		var b := place[index[t + 1]]
		var c := place[index[t + 2]]
		if a != b and b != c and c != a:
			whole.append_array([a, b, c])
	var shape := _packed(corners, _simpler(corners, _without_small_parts(corners, whole, LEAST), STRAY[0]))
	corners = shape[0]
	var near: PackedInt32Array = shape[1]
	var further := {}
	var last := near
	for stray: float in STRAY.slice(1):
		var kept := _without_small_parts(corners, near, stray * LEAST_STRAYS)
		if kept.is_empty():
			break
		var plainer := _simpler(corners, kept, stray)
		if plainer.size() < last.size():
			further[stray] = plainer
			last = plainer
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_INDEX] = near
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], further)
	return mesh


# The triangles of `index` that belong to parts at least `least` metres across; a part is what hangs together by its corners.
static func _without_small_parts(corners: PackedVector3Array, index: PackedInt32Array, least: float) -> PackedInt32Array:
	var part := PackedInt32Array(range(corners.size()))
	for t in range(0, index.size(), 3):
		var a := _part_of(part, index[t])
		part[_part_of(part, index[t + 1])] = a
		part[_part_of(part, index[t + 2])] = a
	var bounds: Dictionary[int, AABB] = {}
	for i in corners.size():
		var p := _part_of(part, i)
		bounds[p] = bounds[p].expand(corners[i]) if bounds.has(p) else AABB(corners[i], Vector3.ZERO)
	var kept := PackedInt32Array()
	for t in range(0, index.size(), 3):
		if bounds[_part_of(part, index[t])].size.length() >= least:
			kept.append_array(index.slice(t, t + 3))
	return kept


static func _part_of(part: PackedInt32Array, i: int) -> int:
	while part[i] != i:
		part[i] = part[part[i]]
		i = part[i]
	return i


# As few triangles as keep the surface `index` within `stray` metres of itself. The engine warns against `generate_lod`
# because it forgets normals and texture places; a shadow has neither.
static func _simpler(corners: PackedVector3Array, index: PackedInt32Array, stray: float) -> PackedInt32Array:
	var bounds := AABB(corners[index[0]], Vector3.ZERO)
	for i in index:
		bounds = bounds.expand(corners[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_INDEX] = index
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	return tool.generate_lod(stray / bounds.get_longest_axis_size(), 3)


# [corners, index] with only the corners that `index` still uses.
static func _packed(corners: PackedVector3Array, index: PackedInt32Array) -> Array:
	var used: Dictionary[int, int] = {}
	var kept := PackedVector3Array()
	var renamed := PackedInt32Array()
	for i in index:
		if not used.has(i):
			used[i] = kept.size()
			kept.append(corners[i])
		renamed.append(used[i])
	return [kept, renamed]
