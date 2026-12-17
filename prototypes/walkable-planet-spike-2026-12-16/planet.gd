# PROTOTYPE - NOT FOR PRODUCTION
# Question: can a 5 km spherical Mars built from the real MOLA map be walked all the way round at 60 fps?
# Date: 2026-12-16
extends Node3D

const MARS_RADIUS_M := 3389500.0
const MOLA_W := 1440
const MOLA_H := 720
const GRID := 32
const MAX_LEVEL := 7
const SPLIT_K := 2.4
const MAX_IN_FLIGHT := 8
const CACHE_LIMIT := 700
const FACES := [
	[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
	[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
	[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
]

var radius := 5000.0
var relief := 5.0
var blend := 400.0
var camera: Camera3D
var want_collision := true
var stores_per_frame := 3
var sites: Array = []
var stats := {"built": 0, "build_ms": 0.0, "shown": 0, "cached": 0, "pending": 0, "lod_max_ms": 0.0}

var _mola := PackedFloat32Array()
var _detail := FastNoiseLite.new()
var _material := StandardMaterial3D.new()
var _cache := {}
var _shown := {}
var _building := {}
var _done: Array = []
var _mutex := Mutex.new()
var _queue: Array = []
var _last_cam := Vector3(INF, INF, INF)
var _tick := 0


func setup() -> void:
	var bytes := FileAccess.get_file_as_bytes("res://prototypes/walkable-planet-spike-2026-12-16/data/mola_4ppd_le.i16")
	var scale := radius / MARS_RADIUS_M * relief
	_mola.resize(MOLA_W * MOLA_H)
	for i in MOLA_W * MOLA_H:
		_mola[i] = bytes.decode_s16(i * 2) * scale
	_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_detail.frequency = 0.02
	_detail.fractal_octaves = 4
	_detail.seed = 11
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.95


func build_base() -> void:
	for f in 6:
		var key := Vector4i(f, 0, 0, 0)
		_store(key, _build_arrays(key))
		for c in 4:
			var ck := Vector4i(f, 1, c % 2, c / 2)
			_store(ck, _build_arrays(ck))


static func dir_of(lat: float, lon: float) -> Vector3:
	var la := deg_to_rad(lat)
	var lo := deg_to_rad(lon)
	return Vector3(cos(la) * cos(lo), sin(la), -cos(la) * sin(lo))


static func lat_lon(d: Vector3) -> Vector2:
	return Vector2(rad_to_deg(asin(clampf(d.y, -1.0, 1.0))), fposmod(rad_to_deg(atan2(-d.z, d.x)), 360.0))


static func east_of(lon: float) -> Vector3:
	var lo := deg_to_rad(lon)
	return Vector3(-sin(lo), 0.0, -cos(lo))


static func north_of(lat: float, lon: float) -> Vector3:
	var la := deg_to_rad(lat)
	var lo := deg_to_rad(lon)
	return Vector3(-sin(la) * cos(lo), cos(la), sin(la) * sin(lo))


func add_site(id: String, lat: float, lon: float, half: float, kind: String) -> void:
	var c := dir_of(lat, lon)
	var s := {"id": id, "lat": lat, "lon": lon, "centre": c, "east": east_of(lon), "south": -north_of(lat, lon),
		"half": half, "kind": kind, "base": 0.0, "reach": cos((half * 1.5 + blend) / radius)}
	s["base"] = _real_height(c)
	sites.append(s)


func mola_height(lat: float, lon: float) -> float:
	var fx := fposmod(lon, 360.0) * 4.0 - 0.5
	var fy := clampf((90.0 - lat) * 4.0 - 0.5, 0.0, MOLA_H - 1.001)
	var x0 := floori(fx)
	var y0 := floori(fy)
	var tx := fx - x0
	var ty := fy - y0
	var xa := posmod(x0, MOLA_W)
	var xb := posmod(x0 + 1, MOLA_W)
	var r0 := y0 * MOLA_W
	var r1 := (y0 + 1) * MOLA_W
	return lerpf(lerpf(_mola[r0 + xa], _mola[r0 + xb], tx), lerpf(_mola[r1 + xa], _mola[r1 + xb], tx), ty)


func _real_height(d: Vector3) -> float:
	var ll := lat_lon(d)
	var p := d * radius
	return mola_height(ll.x, ll.y) + 1.6 * _detail.get_noise_3dv(p) + 0.5 * _detail.get_noise_3dv(p * 4.0)


## Site-local metres (x east, z south) of a direction, or null-like Vector2(INF) outside the site's reach.
func site_local(s: Dictionary, d: Vector3) -> Vector2:
	var c: Vector3 = s["centre"]
	var dp := d.dot(c)
	if dp < float(s["reach"]):
		return Vector2(INF, INF)
	var t := d - c * dp
	var tl := t.length()
	if tl < 1e-9:
		return Vector2.ZERO
	var u := t / tl
	var arc := acos(clampf(dp, -1.0, 1.0)) * radius
	return Vector2(u.dot(s["east"]) * arc, u.dot(s["south"]) * arc)


func _site_ground(s: Dictionary, x: float, z: float) -> float:
	if s["kind"] != "crater":
		return 0.0
	var r := sqrt(x * x + z * z)
	var bowl := -22.0 * (1.0 - pow(r / 260.0, 2.0)) if r < 260.0 else 0.0
	var rim := 9.0 * exp(-pow((r - 262.0) / 45.0, 2.0))
	return bowl + rim + 0.6 * _detail.get_noise_2d(x * 3.0, z * 3.0)


func height(d: Vector3) -> float:
	var h := _real_height(d)
	for s in sites:
		var l := site_local(s, d)
		if l.x == INF:
			continue
		var e := maxf(absf(l.x), absf(l.y)) - float(s["half"])
		var w := 1.0 - smoothstep(0.0, blend, e)
		if w > 0.0:
			h = lerpf(h, float(s["base"]) + _site_ground(s, l.x, l.y), w)
	return h


func surface_point(d: Vector3) -> Vector3:
	return d * (radius + height(d))


static func face_dir(face: int, u: float, v: float) -> Vector3:
	var f: Array = FACES[face]
	var a := tan(u * PI * 0.25)
	var b := tan(v * PI * 0.25)
	return (f[0] + f[1] * a + f[2] * b).normalized()


func _cell(key: Vector4i) -> Vector3:
	var size := 2.0 / float(1 << key.y)
	return Vector3(-1.0 + key.z * size, -1.0 + key.w * size, size)


func _colour(d: Vector3, h: float, n: Vector3) -> Color:
	var ll := lat_lon(d)
	var c := Color(0.62, 0.38, 0.22)
	var real_km := h / (radius / MARS_RADIUS_M * relief) / 1000.0
	c = c.lerp(Color(0.33, 0.25, 0.21), clampf((real_km - 4.0) / 8.0, 0.0, 0.8))
	c = c.lerp(Color(0.72, 0.52, 0.34), clampf((-real_km - 3.0) / 4.0, 0.0, 0.5))
	var ice := smoothstep(79.0, 82.0, ll.x) + smoothstep(-82.0, -85.0, ll.x)
	c = c.lerp(Color(0.92, 0.9, 0.88), clampf(ice, 0.0, 1.0) * 0.9)
	var slope := 1.0 - n.dot(d)
	c = c.darkened(clampf(slope * 2.5, 0.0, 0.35))
	return c


func _build_arrays(key: Vector4i) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var cell := _cell(key)
	var step := cell.z / GRID
	var origin := face_dir(key.x, cell.x + cell.z * 0.5, cell.y + cell.z * 0.5) * radius
	var n := GRID + 1
	var s := n + 2
	var pts := PackedVector3Array()
	var dirs := PackedVector3Array()
	var hs := PackedFloat32Array()
	pts.resize(s * s)
	dirs.resize(s * s)
	hs.resize(s * s)
	for j in s:
		for i in s:
			var d := face_dir(key.x, cell.x + (i - 1) * step, cell.y + (j - 1) * step)
			var h := height(d)
			pts[j * s + i] = d * (radius + h) - origin
			dirs[j * s + i] = d
			hs[j * s + i] = h
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	for j in n:
		for i in n:
			var k := (j + 1) * s + (i + 1)
			var nn := (pts[k + 1] - pts[k - 1]).cross(pts[k + s] - pts[k - s]).normalized()
			if nn.dot(dirs[k]) < 0.0:
				nn = -nn
			verts.append(pts[k])
			norms.append(nn)
			cols.append(_colour(dirs[k], hs[k], nn))
	var idx := PackedInt32Array()
	for j in GRID:
		for i in GRID:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var tri_n := (verts[idx[1]] - verts[idx[0]]).cross(verts[idx[2]] - verts[idx[0]])
	if tri_n.dot(origin) > 0.0:
		for t in range(0, idx.size(), 3):
			var tmp := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
	var faces := PackedVector3Array()
	if key.y == MAX_LEVEL:
		for t in idx:
			faces.append(verts[t])
	var skirt := radius * PI * 0.5 / float(1 << key.y) * 0.04 + 1.0
	var edge: Array[int] = []
	for i in n:
		edge.append(i)
	for j in range(1, n):
		edge.append(j * n + GRID)
	for i in range(GRID - 1, -1, -1):
		edge.append(GRID * n + i)
	for j in range(GRID - 1, 0, -1):
		edge.append(j * n)
	edge.append(0)
	var base := verts.size()
	for e in edge:
		var d := (verts[e] + origin).normalized()
		verts.append(verts[e] - d * skirt)
		norms.append(norms[e])
		cols.append(cols[e])
	for q in edge.size() - 1:
		var a := edge[q]
		var b := edge[q + 1]
		var sa := base + q
		var sb := base + q + 1
		idx.append_array([a, b, sa, b, sb, sa, a, sa, b, b, sa, sb])
	return {"key": key, "origin": origin, "verts": verts, "norms": norms, "cols": cols, "idx": idx, "faces": faces,
		"ms": (Time.get_ticks_usec() - t0) / 1000.0}


func _build_task(key: Vector4i) -> void:
	var r := _build_arrays(key)
	_mutex.lock()
	_done.append(r)
	_mutex.unlock()


func _store(key: Vector4i, r: Dictionary) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = r["verts"]
	arrays[Mesh.ARRAY_NORMAL] = r["norms"]
	arrays[Mesh.ARRAY_COLOR] = r["cols"]
	arrays[Mesh.ARRAY_INDEX] = r["idx"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = r["origin"]
	mi.visible = false
	add_child(mi)
	var entry := {"mi": mi, "used": _tick}
	var faces: PackedVector3Array = r["faces"]
	if not faces.is_empty() and want_collision:
		var body := StaticBody3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		body.position = r["origin"]
		add_child(body)
		entry["body"] = body
	_cache[key] = entry
	stats["built"] += 1
	stats["build_ms"] += float(r["ms"])


func _collect(key: Vector4i, cam: Vector3, out: Array) -> void:
	var cell := _cell(key)
	var centre := face_dir(key.x, cell.x + cell.z * 0.5, cell.y + cell.z * 0.5) * radius
	var arc := radius * PI * 0.5 / float(1 << key.y)
	if key.y < MAX_LEVEL and cam.distance_to(centre) < SPLIT_K * arc:
		for c in 4:
			_collect(Vector4i(key.x, key.y + 1, key.z * 2 + c % 2, key.w * 2 + c / 2), cam, out)
	else:
		out.append(key)


static func parent_of(key: Vector4i) -> Vector4i:
	return Vector4i(key.x, key.y - 1, key.z / 2, key.w / 2)


static func is_under(key: Vector4i, anc: Vector4i) -> bool:
	if key.x != anc.x or key.y <= anc.y:
		return false
	var sh := key.y - anc.y
	return (key.z >> sh) == anc.z and (key.w >> sh) == anc.w


func pending() -> int:
	return _queue.size() + _building.size()


func _process(_delta: float) -> void:
	var t_lod := Time.get_ticks_usec()
	_lod()
	stats["lod_max_ms"] = maxf(stats["lod_max_ms"], (Time.get_ticks_usec() - t_lod) / 1000.0)


func _lod() -> void:
	_tick += 1
	_mutex.lock()
	var done := _done.slice(0, stores_per_frame)
	_done = _done.slice(stores_per_frame)
	_mutex.unlock()
	for r in done:
		_building.erase(r["key"])
		_store(r["key"], r)
	if camera == null:
		return
	var cam := camera.global_position
	if cam.distance_to(_last_cam) < 2.0 and done.is_empty() and _tick % 30 != 0:
		_pump()
		return
	_last_cam = cam
	var want: Array = []
	for f in 6:
		_collect(Vector4i(f, 0, 0, 0), cam, want)
	_queue.clear()
	var show := {}
	for k in want:
		if _cache.has(k):
			show[k] = true
			continue
		if not _building.has(k):
			_queue.append(k)
		var covered := false
		for old in _shown:
			if is_under(old, k) and _cache.has(old):
				show[old] = true
				covered = true
		if covered:
			continue
		var a: Vector4i = k
		while a.y > 0:
			a = parent_of(a)
			if _cache.has(a):
				show[a] = true
				break
	for k in show.keys():
		var a: Vector4i = k
		while a.y > 0:
			a = parent_of(a)
			if show.has(a):
				show.erase(k)
				break
	for k in _shown:
		if not show.has(k) and _cache.has(k):
			_cache[k]["mi"].visible = false
	for k in show:
		_cache[k]["mi"].visible = true
		_cache[k]["used"] = _tick
	_shown = show
	_queue.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.y < b.y)
	_pump()
	if _cache.size() > CACHE_LIMIT:
		var keys := _cache.keys()
		keys.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return _cache[a]["used"] < _cache[b]["used"])
		for k in keys.slice(0, _cache.size() - CACHE_LIMIT):
			if show.has(k) or k.y <= 1:
				continue
			_cache[k]["mi"].queue_free()
			if _cache[k].has("body"):
				_cache[k]["body"].queue_free()
			_cache.erase(k)
	stats["shown"] = show.size()
	stats["cached"] = _cache.size()
	stats["pending"] = pending()


func _pump() -> void:
	while _building.size() < MAX_IN_FLIGHT and not _queue.is_empty():
		var k: Vector4i = _queue.pop_front()
		if _cache.has(k) or _building.has(k):
			continue
		_building[k] = WorkerThreadPool.add_task(_build_task.bind(k))
