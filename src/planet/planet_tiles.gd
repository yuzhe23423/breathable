class_name PlanetTiles
extends Node3D
## Draws the spherical Mars as a cube-sphere quadtree of ground tiles round a camera: near tiles fine, far ones
## coarse, so the planet can be walked on and seen whole from any height (ADR-0002 decision 4). A tile changing
## level slides between its parent's surface and its own over `morph_seconds` instead of popping (story 061).
##
## Each tile is a smooth sheet of `tile_grid` × `tile_grid` cells coloured from real Mars's colour map, shaded by height
## and slope, with skirts that hide cracks between levels. Tile arrays are built on worker threads by the pure
## `build_tile`; finished tiles become meshes within a frame budget (`upload_budget_ms`, at most `uploads_per_frame`); a
## tile's nearest built ancestor is shown until it exists. The finest tiles carry collision, which is not built while `flying`.
##
## Implements: design/gdd/walkable-planet.md (rules 1, 2, 9), docs/architecture/adr-0002-spherical-world.md
## (decision 4), story 053.

## Cube faces as [normal, u axis, v axis]; a tile key is Vector4i(face, level, x, y).
const FACES := [
	[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
	[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
	[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
]
## Tiles this fine or finer inside a site are drawn with the site's ground material (coarser ones span sites).
const SITE_MATERIAL_LEVEL := 3
const _MORPH_FORMAT := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
	| (Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
	| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) \
	| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
const _REFRESH_MOVE := 2.0
const _REFRESH_FRAMES := 30

## The camera the tiles are refined round.
var camera: Camera3D
## While true, finest tiles are built without collision (the player is in free flight).
var flying := false
## Counts for the HUD and tests: {shown, cached, pending, built, build_ms, frame_ms and frame_max_ms (the
## bookkeeping time of the last frame and the most since `reset_peaks`), pop_min_m (the nearest a level change showed
## as a jump since `reset_peaks`, INF when none did)}.
var stats := {"shown": 0, "cached": 0, "pending": 0, "built": 0, "build_ms": 0.0, "frame_ms": 0.0,
	"frame_max_ms": 0.0, "pop_min_m": INF}

var _ground: PlanetGround
var _cfg: Dictionary
var _radius: float
var _material := ShaderMaterial.new()
var _cache := {}
var _shown := {}
var _building := {}
var _queue: Array[Vector4i] = []
var _done: Array[Dictionary] = []
var _mutex := Mutex.new()
var _last_camera := Vector3(INF, INF, INF)
var _refine_due := false
# Tiles sliding between their parent's surface and their own: key -> {value, target} (0 parent's, 1 own).
var _morphs := {}
# Tiles waiting to replace their drawn descendants: key -> the descendants sliding back.
var _merging := {}
var _tick := 0


## Uses `ground` for heights and biomes and the tuning `planet` block `cfg` (radius, tile_grid, max_level, split_k,
## uploads_per_frame, upload_budget_ms, max_in_flight, cache_limit, skirt_fraction, stones,
## slope_shade, height_shade, morph_seconds, refine_move_ratio).
## Builds the two coarsest levels at once so something is always drawn.
func setup(ground: PlanetGround, cfg: Dictionary) -> void:
	_ground = ground
	_cfg = cfg
	_radius = float(cfg["radius"])
	_material.shader = preload("res://src/planet/spatial_env_planet_ground.gdshader")
	Surfaces.dress_ground(_material)
	for face in 6:
		_store(build_tile(_ground, Vector4i(face, 0, 0, 0), _cfg))
		for c in 4:
			_store(build_tile(_ground, Vector4i(face, 1, c % 2, c / 2), _cfg))


## Unit direction of the cube-face point (`u`, `v` in -1..1) of `face`, with the tangent warp that evens out cell
## sizes.
static func face_dir(face: int, u: float, v: float) -> Vector3:
	var f: Array = FACES[face]
	var middle: Vector3 = f[0]
	var along_u: Vector3 = f[1]
	var along_v: Vector3 = f[2]
	return (middle + along_u * tan(u * PI * 0.25) + along_v * tan(v * PI * 0.25)).normalized()


## The tile's corner (u0, v0) and size in cube-face units, as Vector3(u0, v0, size).
static func cell_of(key: Vector4i) -> Vector3:
	var size := 2.0 / float(1 << key.y)
	return Vector3(-1.0 + key.z * size, -1.0 + key.w * size, size)


## The key one level up that holds `key`.
static func parent_of(key: Vector4i) -> Vector4i:
	return Vector4i(key.x, key.y - 1, key.z / 2, key.w / 2)


## Vertex arrays of tile `key` over `ground` with tuning `cfg`: {key, origin, vertices, normals, colors, uvs, uv2s,
## stones, indices, material, morph_offsets, morph_normals, morph_colors, faces (the collision triangles, empty above the
## finest level), ms}. One vertex per grid point (row by row), then the skirts' lower edge. `stones` is the custom data the
## ground shaders read: how stony the ground is, and how open to the sky. The morph arrays are the custom data
## `morph_tile` (planet_morph.gdshaderinc) blends from: per vertex, the move onto the parent tile's surface (RGB float)
## and the parent's normal (RGBA8 snorm) and colour (RGBA8 sRGB) there. Pure: reads only its arguments, so it is safe on
## a worker thread and the same key always gives the same arrays.
static func build_tile(ground: PlanetGround, key: Vector4i, cfg: Dictionary) -> Dictionary:
	var started := Time.get_ticks_usec()
	var radius := float(cfg["radius"])
	var n := int(cfg["tile_grid"])
	var cell := cell_of(key)
	var step := cell.z / n
	var origin := face_dir(key.x, cell.x + cell.z * 0.5, cell.y + cell.z * 0.5) * radius
	var side := n + 3
	var pts := PackedVector3Array()
	var hs := PackedFloat32Array()
	pts.resize(side * side)
	hs.resize(side * side)
	var base := PackedColorArray()
	base.resize(side * side)
	var dirs := PackedVector3Array()
	dirs.resize(side * side)
	for j in side:
		for i in side:
			var d := face_dir(key.x, cell.x + (i - 1) * step, cell.y + (j - 1) * step)
			var h := ground.height(d)
			pts[j * side + i] = d * (radius + h) - origin
			hs[j * side + i] = h
			dirs[j * side + i] = d
			if i > 0 and j > 0 and i < side - 1 and j < side - 1:
				base[j * side + i] = ground.color_at(d)
	var outward := origin.normalized()
	var own := {}
	if _reaches_site(ground, key, origin):
		own = _site_looks(ground, pts, hs, dirs, side, radius * cell.z * PI * 0.25 / n, outward)
	var poff := _parent_offsets(pts, side, n, key.y > 0)
	var open_stones := float(cfg["stones"])
	var row := n + 1
	var count := row * row
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var offsets := PackedVector3Array()
	var parent_normals := PackedVector3Array()
	var parent_colors := PackedColorArray()
	var stones := PackedByteArray()
	vertices.resize(count)
	normals.resize(count)
	colors.resize(count)
	uvs.resize(count)
	uv2s.resize(count)
	offsets.resize(count)
	parent_normals.resize(count)
	parent_colors.resize(count)
	stones.resize(count * 4)
	for j in row:
		for i in row:
			var a := (j + 1) * side + i + 1
			var v := j * row + i
			vertices[v] = pts[a]
			normals[v] = _slope_normal(pts, side, a, outward)
			colors[v] = _point_color(a, normals[v], base, hs, dirs, own, cfg)
			offsets[v] = poff[a]
			var weight := 0.0
			var stony := open_stones
			if not own.is_empty():
				weight = own["weight"][a]
				stony = lerpf(open_stones, own["stones"][a], weight)
				uvs[v] = Vector2(own["hollow"][a], weight)
				uv2s[v] = own["local"][a]
				stones[v * 4 + 2] = roundi(float(own["low"][a]) * weight * 255.0)
			stones[v * 4] = roundi(stony * 255.0)
			stones[v * 4 + 1] = 255
	# The parent's own points are every other one of these; between them its surface runs straight.
	for j in range(0, row, 2):
		for i in range(0, row, 2):
			var a := (j + 1) * side + i + 1
			var v := j * row + i
			parent_normals[v] = _slope_normal(pts, side, a, outward, 2) if key.y > 0 else normals[v]
			parent_colors[v] = _point_color(a, parent_normals[v], base, hs, dirs, own, cfg)
	for j in row:
		for i in row:
			var across := i % 2
			var down := j % 2
			if across == 0 and down == 0:
				continue
			var v := j * row + i
			var before := v - down * row - across
			var after := v + down * row + across
			parent_normals[v] = (parent_normals[before] + parent_normals[after]).normalized()
			parent_colors[v] = parent_colors[before].lerp(parent_colors[after], 0.5)
	var faces := PackedVector3Array()
	var with_faces := key.y >= int(cfg["max_level"])
	var indices := PackedInt32Array()
	# Godot draws clockwise triangles as front faces; which way round the grid runs depends on the cube face.
	var turned := (vertices[row] - vertices[0]).cross(vertices[1] - vertices[0]).dot(outward) < 0.0
	for j in n:
		for i in n:
			var a := j * row + i
			var tris: PackedInt32Array = [a, a + 1, a + row + 1, a, a + row + 1, a + row]
			if turned:
				tris = [a, a + row + 1, a + 1, a, a + row, a + row + 1]
			indices.append_array(tris)
			if with_faces:
				for id in tris:
					faces.append(vertices[id])
	_add_skirts(n, origin, float(cfg["skirt_fraction"]) * radius * PI * 0.5 / float(1 << key.y) + 1.0, indices,
		vertices, normals, colors, uvs, uv2s, stones, offsets, parent_normals, parent_colors)
	var packed_normals := PackedInt32Array()
	var packed_colors := PackedInt32Array()
	packed_normals.resize(vertices.size())
	packed_colors.resize(vertices.size())
	for v in vertices.size():
		packed_normals[v] = _pack_normal(parent_normals[v])
		packed_colors[v] = parent_colors[v].to_abgr32()
	var material: Material = own.get("material") if key.y >= SITE_MATERIAL_LEVEL else null
	return {"key": key, "origin": origin, "vertices": vertices, "normals": normals, "colors": colors, "uvs": uvs,
		"uv2s": uv2s, "stones": stones, "indices": indices, "material": material,
		"morph_offsets": offsets.to_byte_array().to_float32_array(), "morph_normals": packed_normals.to_byte_array(),
		"morph_colors": packed_colors.to_byte_array(), "faces": faces, "ms": (Time.get_ticks_usec() - started) / 1000.0}


## Per grid point (array index, the 1-sample border included), the move that puts it on the parent tile's surface:
## even points are the parent's own, odd ones sit at the middle of the parent edge or diagonal they halve (a parent's
## quads split from their (0, 0) corner to (1, 1)). All zero when `has_parent` is false.
static func _parent_offsets(pts: PackedVector3Array, side: int, n: int, has_parent: bool) -> PackedVector3Array:
	var poff := PackedVector3Array()
	poff.resize(side * side)
	if not has_parent:
		return poff
	for j in n + 1:
		for i in n + 1:
			var di := i % 2
			var dj := j % 2
			if di == 0 and dj == 0:
				continue
			var a := (j + 1) * side + (i + 1)
			poff[a] = (pts[a - dj * side - di] + pts[a + dj * side + di]) * 0.5 - pts[a]
	return poff


# The ground's sRGB colour (alpha 1 - frost) at grid point `a` where it slopes as `normal`: real Mars's, faded into the
# site's own (`_site_looks`) inside one.
static func _point_color(a: int, normal: Vector3, base: PackedColorArray, hs: PackedFloat32Array, dirs: PackedVector3Array,
		own: Dictionary, cfg: Dictionary) -> Color:
	var col := shade(base[a], hs[a], normal.dot(dirs[a]), cfg)
	if own.is_empty():
		return col
	var weight: float = own["weight"][a]
	var mine: Color = own["color"][a]
	col = col.lerp(Color(mine.r, mine.g, mine.b), weight)
	col.a = lerpf(1.0, mine.a, weight)
	return col


## `v` (a unit vector) as four signed bytes in one int, the layout an RGBA8 snorm vertex array reads.
static func _pack_normal(v: Vector3) -> int:
	return (roundi(v.x * 127.0) & 255) | ((roundi(v.y * 127.0) & 255) << 8) | ((roundi(v.z * 127.0) & 255) << 16)


## sRGB colour of ground in direction `d` at height `h` (metres above the radius) that faces `up_dot` toward the local
## up: real Mars's colour there (`PlanetGround.color_at`), shaded by `shade`.
static func ground_color(ground: PlanetGround, d: Vector3, h: float, up_dot: float, cfg: Dictionary) -> Color:
	return shade(ground.color_at(d), h, up_dot, cfg)


## `base` darkened on steep ground (`up_dot` is how far it faces the local up) and on high ground (`h` metres).
static func shade(base: Color, h: float, up_dot: float, cfg: Dictionary) -> Color:
	var c := base.darkened(clampf((1.0 - up_dot) * float(cfg["slope_shade"]), 0.0, 0.4))
	return c.darkened(clampf(h * float(cfg["height_shade"]), 0.0, 0.3))


## Per grid point, the look a site's own mesh gives the ground there: {color (sRGB, alpha 1 - frost), hollow, stones
## (`Terrain.stoniness_at`), low (how far it lies below the ground round it, 1 is `Terrain.LOW_SPAN`), weight (the site's
## blend weight, 0 outside every site), local (the site's local x, z), material (the site's ground material, or null)}.
## The relief each colour needs is read off the tile's own heights,
## `cell_m` metres apart, so each point costs one look-up and no extra height samples.
static func _site_looks(ground: PlanetGround, pts: PackedVector3Array, hs: PackedFloat32Array,
		dirs: PackedVector3Array, side: int, cell_m: float, outward: Vector3) -> Dictionary:
	var colors := PackedColorArray()
	var hollows := PackedFloat32Array()
	var stones := PackedFloat32Array()
	var lows := PackedFloat32Array()
	var weights := PackedFloat32Array()
	var locals := PackedVector2Array()
	colors.resize(side * side)
	hollows.resize(side * side)
	stones.resize(side * side)
	lows.resize(side * side)
	weights.resize(side * side)
	locals.resize(side * side)
	var material: Material = null
	for j in range(1, side - 1):
		for i in range(1, side - 1):
			var a := j * side + i
			var site := ground.site_at(dirs[a])
			if site.is_empty():
				continue
			var terrain: Terrain = site["terrain"]
			var frame: SiteFrame = site["frame"]
			var local: Vector3 = site["local"]
			var r := maxi(1, roundi(terrain.relief_reach() / cell_m))
			var above := clampi(j - r, 0, side - 1) * side
			var below := clampi(j + r, 0, side - 1) * side
			var left := clampi(i - r, 0, side - 1)
			var right := clampi(i + r, 0, side - 1)
			var around := hs[above + left] + hs[above + right] + hs[below + left] + hs[below + right]
			var up := _slope_normal(pts, side, a, outward).dot(dirs[a])
			var look := terrain.face_look(Vector3(local.x, hs[a] - frame.lift, local.z), up, around * 0.25 - hs[a])
			colors[a] = (look[0] as Color) * (site["tone"] as Color)
			hollows[a] = look[1]
			stones[a] = terrain.stoniness_at(Vector2(local.x, local.z))
			lows[a] = Terrain.lowness(hs[a], hs[above + left], hs[above + right], hs[below + left], hs[below + right])
			weights[a] = float(site["color_weight"])
			locals[a] = Vector2(local.x, local.z)
			if material == null:
				material = site["material"]
	return {"color": colors, "hollow": hollows, "stones": stones, "low": lows, "weight": weights, "local": locals,
		"material": material}


static func _reaches_site(ground: PlanetGround, key: Vector4i, origin: Vector3) -> bool:
	if not ground.site_at(origin).is_empty() or key.y < 3:
		return true
	var cell := cell_of(key)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		if not ground.site_at(face_dir(key.x, cell.x + corner.x * cell.z, cell.y + corner.y * cell.z)).is_empty():
			return true
	return false


# The ground's slope at grid point `a` from the points `span` steps either side (clamped to the sampled grid).
static func _slope_normal(pts: PackedVector3Array, side: int, a: int, outward: Vector3, span := 1) -> Vector3:
	var col := a % side
	var row := a / side
	var across := pts[row * side + mini(col + span, side - 1)] - pts[row * side + maxi(col - span, 0)]
	var down := pts[mini(row + span, side - 1) * side + col] - pts[maxi(row - span, 0) * side + col]
	var n := across.cross(down).normalized()
	return n if n.dot(outward) >= 0.0 else -n


# Hangs a wall `depth` metres deep from the tile's edge, drawn from both sides: its lower edge takes everything but its
# height from the ground above it.
static func _add_skirts(n: int, origin: Vector3, depth: float, indices: PackedInt32Array, vertices: PackedVector3Array,
		normals: PackedVector3Array, colors: PackedColorArray, uvs: PackedVector2Array, uv2s: PackedVector2Array,
		stones: PackedByteArray, offsets: PackedVector3Array, parent_normals: PackedVector3Array,
		parent_colors: PackedColorArray) -> void:
	var row := n + 1
	var ring: Array[int] = []
	for i in n:
		ring.append(i)
	for j in n:
		ring.append(j * row + n)
	for i in n:
		ring.append(n * row + n - i)
	for j in n:
		ring.append((n - j) * row)
	var low := vertices.size()
	for v in ring:
		vertices.append(vertices[v] - (vertices[v] + origin).normalized() * depth)
		normals.append(normals[v])
		colors.append(colors[v])
		uvs.append(uvs[v])
		uv2s.append(uv2s[v])
		stones.append_array(stones.slice(v * 4, v * 4 + 4))
		offsets.append(offsets[v])
		parent_normals.append(parent_normals[v])
		parent_colors.append(parent_colors[v])
	for q in ring.size():
		var next := (q + 1) % ring.size()
		var a := ring[q]
		var b := ring[next]
		indices.append_array([a, b, low + q, b, low + next, low + q, a, low + q, b, b, low + q, low + next])


## Number of tiles waiting for or being built.
func pending() -> int:
	return _queue.size() + _building.size()


## Starts `stats.frame_max_ms` (the most time one frame's bookkeeping took) and `stats.pop_min_m` (the nearest a level
## change showed as a jump) afresh.
func reset_peaks() -> void:
	stats["frame_max_ms"] = 0.0
	stats["pop_min_m"] = INF


func _process(delta: float) -> void:
	var started := Time.get_ticks_usec()
	_update(delta)
	stats["frame_ms"] = (Time.get_ticks_usec() - started) / 1000.0
	stats["frame_max_ms"] = maxf(stats["frame_max_ms"], stats["frame_ms"])


# A frame either chooses tiles again or turns finished tiles into meshes, never both, so neither cost lands on top of
# the other: new meshes mark the next frame for choosing.
func _update(delta: float) -> void:
	_tick += 1
	if camera == null:
		_upload()
		return
	var at := camera.global_position
	_advance_morphs(delta, at)
	# Above the ground the split distances in play are hundreds of metres, so the tiles are chosen again only after
	# the camera has moved `refine_move_ratio` of its height.
	var refresh := maxf(_REFRESH_MOVE, (at.length() - _radius) * float(_cfg["refine_move_ratio"]))
	if not _refine_due and at.distance_to(_last_camera) < refresh and _tick % _REFRESH_FRAMES != 0:
		_refine_due = _upload() > 0
		_pump()
		_add_bodies()
		return
	_refine_due = false
	_last_camera = at
	_refine(at)
	_pump()
	_add_bodies()
	_evict()
	stats["cached"] = _cache.size()
	stats["pending"] = pending()


# Makes meshes of finished tiles: at least one a frame when any is waiting, then more while the frame's
# `upload_budget_ms` lasts, up to `uploads_per_frame`. Returns how many it made.
func _upload() -> int:
	var started := Time.get_ticks_usec()
	var budget_usec := float(_cfg["upload_budget_ms"]) * 1000.0
	var stored := 0
	while stored < int(_cfg["uploads_per_frame"]) and (stored == 0 or Time.get_ticks_usec() - started < budget_usec):
		_mutex.lock()
		var result: Dictionary = {} if _done.is_empty() else _done.pop_front()
		_mutex.unlock()
		if result.is_empty():
			break
		_building.erase(result["key"])
		_store(result)
		stored += 1
	return stored


# Works out which tiles are wanted round `at` and changes what is drawn toward them without a jump: a tile replacing
# its parent slides in from the parent's surface, once the parent has finished sliding in itself; a tile that should
# replace its drawn descendants waits while they slide back onto their parents' surfaces (`_merging`), then takes
# their place in `_advance_morphs`.
func _refine(at: Vector3) -> void:
	_queue.clear()
	var want := {}
	for face in 6:
		_choose(Vector4i(face, 0, 0, 0), at, want)
	var drawn := {}
	var steps := {}
	for key: Vector4i in want:
		if _shown.has(key):
			drawn[key] = true
			if _morphs.has(key):
				_fade(key, 1.0)
			continue
		# A tile whose parent is drawn has no drawn descendants: the drawn tiles never overlap.
		var below: Array[Vector4i] = []
		if key.y == 0 or not _shown.has(parent_of(key)):
			below = _drawn_below(key)
		if not below.is_empty():
			_merge_toward(key, below, drawn, steps)
			continue
		var above := _drawn_above(key)
		if above.y < 0:
			drawn[key] = true
			_appear(key, at)
		elif _morph_of(above) < 1.0:
			drawn[above] = true
			_fade(above, 1.0)
		else:
			# Split one level at a time: the drawn ancestor gives way to its own children, which slide in from its
			# surface; finer levels follow on later refines.
			var step := key
			while step.y > above.y + 1:
				step = parent_of(step)
			if not drawn.has(step):
				drawn[step] = true
				_appear(step, at)
	for key: Vector4i in _merging.keys():
		if not want.has(key) and not steps.has(key):
			_merging.erase(key)
	for key: Vector4i in _shown:
		if not drawn.has(key) and _cache.has(key):
			_cache[key]["mesh"].visible = false
			_morphs.erase(key)
	for key: Vector4i in drawn:
		if not _shown.has(key):
			_cache[key]["mesh"].visible = true
	_shown = drawn
	_rank_queue(at)
	stats["shown"] = _shown.size()


# Keeps the queued tiles nearest `at` (coarser first on a tie), as many as two pumps' worth: the queue is rebuilt at
# every refine, so the rest would be dropped before they were reached.
func _rank_queue(at: Vector3) -> void:
	if _queue.size() <= 1:
		return
	var ranked := []
	for k in _queue.size():
		ranked.append(Vector3(_gap_to(_queue[k], at), _queue[k].y, k))
	ranked.sort()
	var nearest: Array[Vector4i] = []
	for r: Vector3 in ranked.slice(0, 2 * int(_cfg["max_in_flight"])):
		nearest.append(_queue[int(r.z)])
	_queue = nearest


# Starts drawing `key`, which nothing of its own line drew: replacing its parent it slides in from the parent's
# surface; otherwise (the first tiles, or a jump past a level) it is drawn as it is, a visible change counted in
# `stats.pop_min_m` when an ancestor was drawn there.
func _appear(key: Vector4i, at: Vector3) -> void:
	if key.y > 0 and _shown.has(parent_of(key)):
		var parent_morph := _morph_of(parent_of(key))
		_set_morph(key, 0.0)
		_fade(key, 1.0)
		if parent_morph < 1.0:
			_pop(key, at)
		return
	_set_morph(key, 1.0)
	var up := key
	while up.y > 0:
		up = parent_of(up)
		if _shown.has(up):
			_pop(key, at)
			return


# Merges `key`'s drawn descendants `below` toward it one level at a time: when they are its children they slide back
# onto its surface and it waits for them (`_merging`); deeper ones first slide onto their own parents, which take
# their place (`steps` holds these in-between merges for this refine). A parent missing from the cache makes the
# whole set merge straight into `key`.
func _merge_toward(key: Vector4i, below: Array[Vector4i], drawn: Dictionary, steps: Dictionary) -> void:
	var deepest := 0
	for b in below:
		deepest = maxi(deepest, b.y)
	var direct := deepest == key.y + 1
	for b in below:
		if b.y == deepest and not _cache.has(parent_of(b)):
			direct = true
	for b in below:
		drawn[b] = true
	if direct:
		_merging[key] = below
		for b in below:
			_fade(b, 0.0)
		return
	for b in below:
		if b.y != deepest:
			_fade(b, 1.0)
			continue
		var q := parent_of(b)
		if not steps.has(q):
			steps[q] = true
			var group: Array[Vector4i] = []
			_merging[q] = group
		if not (_merging[q] as Array[Vector4i]).has(b):
			(_merging[q] as Array[Vector4i]).append(b)
		_fade(b, 0.0)


# The drawn tile holding `key` from above, or Vector4i(-1, -1, -1, -1) when none is drawn.
func _drawn_above(key: Vector4i) -> Vector4i:
	var up := key
	while up.y > 0:
		up = parent_of(up)
		if _shown.has(up):
			return up
	return Vector4i(-1, -1, -1, -1)


func _drawn_below(key: Vector4i) -> Array[Vector4i]:
	var below: Array[Vector4i] = []
	for drawn: Vector4i in _shown:
		var depth := drawn.y - key.y
		if drawn.x == key.x and depth > 0 and drawn.z >> depth == key.z and drawn.w >> depth == key.w:
			below.append(drawn)
	return below


# Moves every sliding tile toward its target by `delta` over `planet.morph_seconds`, and lets a waiting tile take
# its descendants' place once they all lie on their parents' surfaces.
func _advance_morphs(delta: float, at: Vector3) -> void:
	var step := delta / float(_cfg["morph_seconds"])
	for key: Vector4i in _morphs.keys():
		var slide: Dictionary = _morphs[key]
		slide["value"] = move_toward(float(slide["value"]), float(slide["target"]), step)
		_cache[key]["mesh"].set_instance_shader_parameter(&"morph", slide["value"])
		if slide["value"] == 1.0 and slide["target"] == 1.0:
			_morphs.erase(key)
	for parent: Vector4i in _merging.keys():
		var below: Array[Vector4i] = _merging[parent]
		if below.any(func(b: Vector4i) -> bool: return _shown.has(b) and _morph_of(b) > 0.0):
			continue
		for b in below:
			if not _shown.has(b):
				continue
			_cache[b]["mesh"].visible = false
			_shown.erase(b)
			_morphs.erase(b)
			if b.y > parent.y + 1:
				_pop(b, at)
		_set_morph(parent, 1.0)
		_cache[parent]["mesh"].visible = true
		_shown[parent] = true
		_merging.erase(parent)


func _morph_of(key: Vector4i) -> float:
	return float(_morphs[key]["value"]) if _morphs.has(key) else 1.0


func _fade(key: Vector4i, target: float) -> void:
	var now := _morph_of(key)
	if now == target and not _morphs.has(key):
		return
	_morphs[key] = {"value": now, "target": target}


func _set_morph(key: Vector4i, value: float) -> void:
	_morphs.erase(key)
	if value < 1.0:
		_morphs[key] = {"value": value, "target": value}
	_cache[key]["mesh"].set_instance_shader_parameter(&"morph", value)


func _pop(key: Vector4i, at: Vector3) -> void:
	stats["pop_min_m"] = minf(stats["pop_min_m"], _gap_to(key, at))


## Picks what to draw under the cached tile `key`: it splits when the camera is near enough, its four children are
## drawn in its place once all four are built (each choosing in turn), and until then it is drawn itself while the
## missing children are queued. Every tile visited counts as used, so the ancestors of drawn tiles stay cached.
func _choose(key: Vector4i, at: Vector3, show: Dictionary) -> void:
	var entry: Dictionary = _cache[key]
	entry["used"] = _tick
	if not entry["can_split"] or at.distance_to(entry["origin"]) >= entry["split_at"]:
		show[key] = true
		return
	var children: Array[Vector4i] = []
	var ready := true
	for c in 4:
		var child := Vector4i(key.x, key.y + 1, key.z * 2 + c % 2, key.w * 2 + c / 2)
		children.append(child)
		if not _cache.has(child):
			ready = false
			if not _building.has(child):
				_queue.append(child)
	if not ready:
		show[key] = true
		return
	for child in children:
		_choose(child, at, show)


## Roughly how far `at` is from the edge of tile `key` (0 inside it): tiles are built nearest first, so the ground
## under the player, and its collision, comes before the distant tiles.
func _gap_to(key: Vector4i, at: Vector3) -> float:
	var cell := cell_of(key)
	var centre := face_dir(key.x, cell.x + cell.z * 0.5, cell.y + cell.z * 0.5) * _radius
	return maxf(at.distance_to(centre) - _radius * PI * 0.25 / float(1 << key.y) * 1.4, 0.0)


func _pump() -> void:
	while _building.size() < int(_cfg["max_in_flight"]) and not _queue.is_empty():
		var key: Vector4i = _queue.pop_front()
		if _cache.has(key) or _building.has(key):
			continue
		_building[key] = WorkerThreadPool.add_task(_build_task.bind(key))


func _build_task(key: Vector4i) -> void:
	var result := build_tile(_ground, key, _cfg)
	_mutex.lock()
	_done.append(result)
	_mutex.unlock()


func _store(result: Dictionary) -> void:
	var key: Vector4i = result["key"]
	if _cache.has(key):
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = result["vertices"]
	arrays[Mesh.ARRAY_NORMAL] = result["normals"]
	arrays[Mesh.ARRAY_COLOR] = result["colors"]
	arrays[Mesh.ARRAY_TEX_UV] = result["uvs"]
	arrays[Mesh.ARRAY_TEX_UV2] = result["uv2s"]
	arrays[Mesh.ARRAY_CUSTOM0] = result["morph_offsets"]
	arrays[Mesh.ARRAY_CUSTOM1] = result["morph_normals"]
	arrays[Mesh.ARRAY_CUSTOM2] = result["morph_colors"]
	arrays[Mesh.ARRAY_CUSTOM3] = result["stones"]
	arrays[Mesh.ARRAY_INDEX] = result["indices"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, _MORPH_FORMAT)
	mesh.surface_set_material(0, result["material"] if result["material"] != null else _material)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = result["origin"]
	instance.visible = false
	add_child(instance)
	# A tile splits while the camera is nearer its centre than `split_k` tile arcs, down to `max_level` (plus a site's
	# extra levels).
	var centre: Vector3 = result["origin"]
	var max_level := int(_cfg["max_level"])
	var deepest := max_level + (_ground.extra_levels_at(centre) if key.y >= max_level else 0)
	_cache[key] = {"mesh": instance, "used": _tick, "faces": result["faces"], "origin": centre,
		"can_split": key.y < deepest, "split_at": float(_cfg["split_k"]) * _radius * PI * 0.5 / float(1 << key.y)}
	stats["built"] += 1
	stats["build_ms"] += float(result["ms"])


## Gives shown finest tiles their collision, at most `bodies_per_frame` a frame, unless the player is flying.
func _add_bodies() -> void:
	if flying:
		return
	var added := 0
	for key: Vector4i in _shown:
		var entry: Dictionary = _cache[key]
		var faces: PackedVector3Array = entry["faces"]
		if entry.has("body") or faces.is_empty():
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		var body := StaticBody3D.new()
		body.position = entry["origin"]
		body.add_child(collider)
		add_child(body)
		entry["body"] = body
		added += 1
		if added >= int(_cfg["bodies_per_frame"]):
			return


## True when the finest tile under world point `p` has its collision.
func has_ground_body(p: Vector3) -> bool:
	for key: Vector4i in _shown:
		if _cache[key].has("body") and _tile_holds(key, p):
			return true
	return false


func _tile_holds(key: Vector4i, p: Vector3) -> bool:
	var cell := cell_of(key)
	var centre := face_dir(key.x, cell.x + cell.z * 0.5, cell.y + cell.z * 0.5)
	return p.normalized().angle_to(centre) < cell.z * PI * 0.25 * 0.75


# Over `cache_limit`, frees the least recently used tiles down to a tenth under it, so the sort runs now and then
# rather than every refine. Drawn and waiting tiles and the two coarsest levels stay.
func _evict() -> void:
	var limit := int(_cfg["cache_limit"])
	if _cache.size() <= limit:
		return
	var keys := _cache.keys()
	var order := PackedInt64Array()
	for k in keys.size():
		order.append((int(_cache[keys[k]]["used"]) << 24) | k)
	order.sort()
	var excess := _cache.size() - (limit - limit / 10)
	for o in order:
		if excess <= 0:
			break
		var key: Vector4i = keys[o & 0xFFFFFF]
		if _shown.has(key) or _merging.has(key) or key.y <= 1:
			continue
		excess -= 1
		_cache[key]["mesh"].queue_free()
		if _cache[key].has("body"):
			_cache[key]["body"].queue_free()
		_cache.erase(key)


func _exit_tree() -> void:
	for task: int in _building.values():
		WorkerThreadPool.wait_for_task_completion(task)
