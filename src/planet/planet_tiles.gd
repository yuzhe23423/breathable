class_name PlanetTiles
extends Node3D
## Draws the spherical Mars as a cube-sphere quadtree of ground tiles round a camera: near tiles fine, far ones
## coarse, so the planet can be walked on and seen whole from any height (ADR-0002 decision 4). A tile changing
## level slides between its parent's surface and its own over `morph_seconds` instead of popping (story 061).
##
## Each tile is `tile_grid` × `tile_grid` cells of flat-shaded facets (normals softened toward the ground's slope, as
## on the crater) coloured from the art palette by biome, height and slope, with skirts that hide cracks between
## levels. Tile arrays are built on worker threads by the pure `build_tile`; finished tiles become meshes within a
## frame budget (`upload_budget_ms`, at most `uploads_per_frame`); a tile's nearest built ancestor is shown until it
## exists. The finest tiles carry collision, which is not built while `flying`.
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
	| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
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
## uploads_per_frame, upload_budget_ms, max_in_flight, cache_limit, skirt_fraction, normal_soften, palette,
## slope_shade, height_shade, morph_seconds, refine_move_ratio).
## Builds the two coarsest levels at once so something is always drawn.
func setup(ground: PlanetGround, cfg: Dictionary) -> void:
	_ground = ground
	_cfg = cfg
	_radius = float(cfg["radius"])
	_material.shader = preload("res://src/planet/spatial_env_planet_ground.gdshader")
	for face in 6:
		_store(build_tile(_ground, Vector4i(face, 0, 0, 0), _cfg))
		for c in 4:
			_store(build_tile(_ground, Vector4i(face, 1, c % 2, c / 2), _cfg))


## Unit direction of the cube-face point (`u`, `v` in -1..1) of `face`, with the tangent warp that evens out cell
## sizes.
static func face_dir(face: int, u: float, v: float) -> Vector3:
	var f: Array = FACES[face]
	return (f[0] + f[1] * tan(u * PI * 0.25) + f[2] * tan(v * PI * 0.25)).normalized()


## The tile's corner (u0, v0) and size in cube-face units, as Vector3(u0, v0, size).
static func cell_of(key: Vector4i) -> Vector3:
	var size := 2.0 / float(1 << key.y)
	return Vector3(-1.0 + key.z * size, -1.0 + key.w * size, size)


## The key one level up that holds `key`.
static func parent_of(key: Vector4i) -> Vector4i:
	return Vector4i(key.x, key.y - 1, key.z / 2, key.w / 2)


## Vertex arrays of tile `key` over `ground` with tuning `cfg`: {key, origin, vertices, normals, colors, uvs, uv2s,
## material, morph_offsets, morph_normals, morph_colors, faces (the collision triangles, empty above the finest
## level), ms}. The morph arrays are the custom vertex data `morph_tile` (planet_morph.gdshaderinc) blends from: per
## vertex, the move onto the parent tile's surface (RGB float) and that parent facet's normal (RGBA8 snorm) and colour
## (RGBA8 sRGB). Pure: reads only its arguments, so it is safe on a worker thread and the same key always gives the
## same arrays.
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
				base[j * side + i] = biome_color(ground, d, cfg)
	var soften := float(cfg["normal_soften"])
	var outward := origin.normalized()
	var near_site := _reaches_site(ground, key, origin)
	var own := {}
	if near_site:
		own = _site_looks(ground, pts, hs, dirs, side, radius * cell.z * PI * 0.25 / n, outward)
	var poff := _parent_offsets(pts, side, n, key.y > 0)
	var parent_looks := _parent_looks(pts, hs, base, own, side, n, origin, outward, soften, cfg) if key.y > 0 \
		else PackedInt32Array()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var offsets := PackedVector3Array()
	var parent_normals := PackedInt32Array()
	var parent_colors := PackedInt32Array()
	var faces := PackedVector3Array()
	var with_faces := key.y >= int(cfg["max_level"])
	for j in n:
		for i in n:
			var a := (j + 1) * side + (i + 1)
			var corners := [a, a + 1, a + side + 1, a + side]
			var slope := _slope_normal(pts, side, a, outward)
			for t in 2:
				var tri: Array = [[0, 2, 1], [0, 3, 2]][t]
				var q0: int = corners[tri[0]]
				var q1: int = corners[tri[1]]
				var q2: int = corners[tri[2]]
				var p0: Vector3 = pts[q0]
				var p1: Vector3 = pts[q1]
				var p2: Vector3 = pts[q2]
				var face_n := (p1 - p0).cross(p2 - p0).normalized()
				if face_n.dot(p0 + origin) < 0.0:
					face_n = -face_n
					var swap := p1
					p1 = p2
					p2 = swap
					var swap_id := q1
					q1 = q2
					q2 = swap_id
				var shade := face_n.lerp(slope, soften).normalized()
				var centre := (p0 + p1 + p2) / 3.0 + origin
				var ids: Array[int] = [corners[tri[0]], corners[tri[1]], corners[tri[2]]]
				var up_dot := face_n.dot(centre.normalized())
				var col := shade((base[ids[0]] + base[ids[1]] + base[ids[2]]) / 3.0,
					(hs[ids[0]] + hs[ids[1]] + hs[ids[2]]) / 3.0, up_dot, cfg)
				var uv := Vector2.ZERO
				var uv2 := Vector2.ZERO
				if near_site:
					var weight := 0.0
					var mine := Color(0.0, 0.0, 0.0, 0.0)
					var hollow := 0.0
					for id in ids:
						weight += own["weight"][id] / 3.0
						mine += own["color"][id] / 3.0
						hollow += own["hollow"][id] / 3.0
						uv2 += own["local"][id] / 3.0
					col = col.lerp(Color(mine.r, mine.g, mine.b), weight)
					col.a = lerpf(1.0, mine.a, weight)
					uv = Vector2(hollow, weight)
				var look := _parent_look_index(i, j, t, n) if key.y > 0 else -1
				var morph_normal := parent_looks[look] if look >= 0 else _pack_normal(shade)
				var morph_color := parent_looks[look + 1] if look >= 0 else col.to_abgr32()
				# Godot draws clockwise triangles as front faces.
				for id: int in [q0, q2, q1]:
					vertices.append(pts[id])
					normals.append(shade)
					colors.append(col)
					uvs.append(uv)
					uv2s.append(uv2)
					offsets.append(poff[id])
					parent_normals.append(morph_normal)
					parent_colors.append(morph_color)
				if with_faces:
					faces.append_array([p0, p2, p1])
	var skirt_from := vertices.size()
	_add_skirts(pts, side, n, origin, float(cfg["skirt_fraction"]) * radius * PI * 0.5 / float(1 << key.y) + 1.0,
		vertices, normals, colors, poff, offsets)
	for v in range(skirt_from, vertices.size()):
		parent_normals.append(_pack_normal(normals[v]))
		parent_colors.append(colors[v].to_abgr32())
	uvs.resize(vertices.size())
	uv2s.resize(vertices.size())
	var material: Material = own.get("material") if key.y >= SITE_MATERIAL_LEVEL else null
	return {"key": key, "origin": origin, "vertices": vertices, "normals": normals, "colors": colors, "uvs": uvs,
		"uv2s": uv2s, "material": material, "morph_offsets": offsets.to_byte_array().to_float32_array(),
		"morph_normals": parent_normals.to_byte_array(), "morph_colors": parent_colors.to_byte_array(),
		"faces": faces, "ms": (Time.get_ticks_usec() - started) / 1000.0}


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


## The parent tile's facets over this tile, packed two ints each (normal, colour; see `_parent_look_index`): each
## facet's normal and colour worked out as the parent builds them, from the parent's own grid points (this tile's
## even ones). Site looks are read at this tile's spacing, so near a site the colour is close to the parent's, not
## exact.
static func _parent_looks(pts: PackedVector3Array, hs: PackedFloat32Array, base: PackedColorArray, own: Dictionary,
		side: int, n: int, origin: Vector3, outward: Vector3, soften: float, cfg: Dictionary) -> PackedInt32Array:
	var looks := PackedInt32Array()
	var half := n / 2
	looks.resize(half * half * 4)
	for pj in half:
		for pi in half:
			var pa := (2 * pj + 1) * side + (2 * pi + 1)
			var corners := [pa, pa + 2, pa + 2 * side + 2, pa + 2 * side]
			var slope := _slope_normal(pts, side, pa, outward, 2)
			for t in 2:
				var tri: Array = [[0, 2, 1], [0, 3, 2]][t]
				var ids: Array[int] = [corners[tri[0]], corners[tri[1]], corners[tri[2]]]
				var face_n := (pts[ids[1]] - pts[ids[0]]).cross(pts[ids[2]] - pts[ids[0]]).normalized()
				if face_n.dot(pts[ids[0]] + origin) < 0.0:
					face_n = -face_n
				var centre := (pts[ids[0]] + pts[ids[1]] + pts[ids[2]]) / 3.0 + origin
				var col := shade((base[ids[0]] + base[ids[1]] + base[ids[2]]) / 3.0,
					(hs[ids[0]] + hs[ids[1]] + hs[ids[2]]) / 3.0, face_n.dot(centre.normalized()), cfg)
				if not own.is_empty():
					var weight := 0.0
					var mine := Color(0.0, 0.0, 0.0, 0.0)
					for id in ids:
						weight += own["weight"][id] / 3.0
						mine += own["color"][id] / 3.0
					col = col.lerp(Color(mine.r, mine.g, mine.b), weight)
					col.a = lerpf(1.0, mine.a, weight)
				var at := ((pj * half + pi) * 2 + t) * 2
				looks[at] = _pack_normal(face_n.lerp(slope, soften).normalized())
				looks[at + 1] = col.to_abgr32()
	return looks


## Index into `_parent_looks` of the parent facet holding triangle `t` (0: the (1, 0) half, 1: the (0, 1) half) of
## quad (`i`, `j`): a child quad on the parent's diagonal splits the same way, one off it lies in one parent half.
static func _parent_look_index(i: int, j: int, t: int, n: int) -> int:
	var half := n / 2
	var parent_t := t if i % 2 == j % 2 else (0 if i % 2 == 1 else 1)
	return (((j / 2) * half + i / 2) * 2 + parent_t) * 2


## `v` (a unit vector) as four signed bytes in one int, the layout an RGBA8 snorm vertex array reads.
static func _pack_normal(v: Vector3) -> int:
	return (roundi(v.x * 127.0) & 255) | ((roundi(v.y * 127.0) & 255) << 8) | ((roundi(v.z * 127.0) & 255) << 16)


## sRGB colour of ground in direction `d` at height `h` (metres above the radius) whose facet faces `up_dot` toward
## the local up: the blended biome colour (`biome_color`), shaded by `shade`.
static func ground_color(ground: PlanetGround, d: Vector3, h: float, up_dot: float, cfg: Dictionary) -> Color:
	return shade(biome_color(ground, d, cfg), h, up_dot, cfg)


## The palette colour of the biome in direction `d`, averaged with the biomes `biome_blend_deg` north, south, east and
## west of it so biome borders fade instead of showing as hard lines from height.
static func biome_color(ground: PlanetGround, d: Vector3, cfg: Dictionary) -> Color:
	var palette: Dictionary = cfg["palette"]
	var ll := PlanetFrame.lat_lon(d)
	var t := deg_to_rad(float(cfg["biome_blend_deg"]))
	var north := PlanetFrame.north_of(ll.x, ll.y) * t
	var east := PlanetFrame.east_of(ll.y) * t
	var sum := Color(0.0, 0.0, 0.0, 0.0)
	for p: Vector3 in [d, d + north, d - north, d + east, d - east]:
		sum += Color(String(palette.get(String(ground.biome_at(p.normalized())), palette["dust_plains"])))
	return sum / 5.0


## `base` darkened on steep facets (`up_dot` is how far the facet faces the local up) and on high ground (`h` metres).
static func shade(base: Color, h: float, up_dot: float, cfg: Dictionary) -> Color:
	var c := base.darkened(clampf((1.0 - up_dot) * float(cfg["slope_shade"]), 0.0, 0.4))
	return c.darkened(clampf(h * float(cfg["height_shade"]), 0.0, 0.3))


## Per grid point, the look a site's own mesh gives the ground there: {color (sRGB, alpha 1 - frost), hollow, weight
## (the site's blend weight, 0 outside every site), local (the site's local x, z), material (the site's ground
## material, or null)}. The relief each face colour needs is read off the tile's own heights, `cell_m` metres apart,
## so each point costs one look-up and no extra height samples.
static func _site_looks(ground: PlanetGround, pts: PackedVector3Array, hs: PackedFloat32Array,
		dirs: PackedVector3Array, side: int, cell_m: float, outward: Vector3) -> Dictionary:
	var colors := PackedColorArray()
	var hollows := PackedFloat32Array()
	var weights := PackedFloat32Array()
	var locals := PackedVector2Array()
	colors.resize(side * side)
	hollows.resize(side * side)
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
			var around := 0.0
			for corner: Vector2i in [Vector2i(-r, -r), Vector2i(r, -r), Vector2i(-r, r), Vector2i(r, r)]:
				around += hs[clampi(j + corner.y, 0, side - 1) * side + clampi(i + corner.x, 0, side - 1)]
			var up := _slope_normal(pts, side, a, outward).dot(dirs[a])
			var look := terrain.face_look(Vector3(local.x, hs[a] - frame.lift, local.z), up, around * 0.25 - hs[a])
			colors[a] = look[0]
			hollows[a] = look[1]
			weights[a] = float(site["weight"])
			locals[a] = Vector2(local.x, local.z)
			if material == null:
				material = site["material"]
	return {"color": colors, "hollow": hollows, "weight": weights, "local": locals, "material": material}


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


static func _add_skirts(pts: PackedVector3Array, side: int, n: int, origin: Vector3, depth: float,
		vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray,
		poff: PackedVector3Array, offsets: PackedVector3Array) -> void:
	var ring: Array[int] = []
	for i in n + 1:
		ring.append((1) * side + (i + 1))
	for j in range(1, n + 1):
		ring.append((j + 1) * side + (n + 1))
	for i in range(n - 1, -1, -1):
		ring.append((n + 1) * side + (i + 1))
	for j in range(n - 1, -1, -1):
		ring.append((j + 1) * side + 1)
	var shade := origin.normalized()
	var col := colors[0] if not colors.is_empty() else Color.BLACK
	for q in ring.size() - 1:
		var a: Vector3 = pts[ring[q]]
		var b: Vector3 = pts[ring[q + 1]]
		var a_low := a - (a + origin).normalized() * depth
		var b_low := b - (b + origin).normalized() * depth
		var a_off := poff[ring[q]]
		var b_off := poff[ring[q + 1]]
		var skirt_col := col.darkened(0.2)
		vertices.append_array([a, b, a_low, b, b_low, a_low, a, a_low, b, b, a_low, b_low])
		offsets.append_array([a_off, b_off, a_off, b_off, b_off, a_off, a_off, a_off, b_off, b_off, a_off, b_off])
		for k in 12:
			normals.append(shade)
			colors.append(skirt_col)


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
