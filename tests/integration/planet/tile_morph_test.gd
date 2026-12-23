extends GdUnitTestSuite
## Ground tiles change level without popping: a tile's morph data puts every vertex on its parent's surface with the
## parent's colour there, a tile replacing its parent slides in from that surface, levels change one at a time even
## when finer tiles are already cached, and walking out of home never shows a level change as a jump.
## Values come from design/gdd/walkable-planet.md (acceptance criterion 6) and story 061.

const TUNING_PATH := "res://src/data/tuning.json"
## A level-6 tile on the open planet (no site near it) and its parent.
const CHILD := Vector4i(0, 6, 21, 22)
## How far (metres) a morphed vertex may sit from the parent's surface point: float rounding on ~5 km coordinates.
const ON_SURFACE := 0.02
const HASH_CELL := 0.05
## Colours are stored as 8-bit sRGB, so a channel may differ by a step or two from rounding.
const COLOR_TOLERANCE := 2.5 / 255.0
const HOME := Vector2(47.0, 176.0)
const WALK_SPEED := 5.0
const WALK_SECONDS := 10.0
## Nothing may pop in nearer than this while walking (story 061).
const MIN_POP_M := 300.0
const MAX_WAIT_MSEC := 60000
## High enough over home that the fine tiles there merge back into coarse ones (metres).
const FAR_UP := 3000.0

var _cfg: Dictionary
var _ground: PlanetGround


func before() -> void:
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	_cfg = tuning["planet"]
	_ground = PlanetGround.from_config(_cfg)


# The grid points of a tile, before its skirts'.
func _points() -> int:
	return (int(_cfg["tile_grid"]) + 1) * (int(_cfg["tile_grid"]) + 1)


func _morphed(tile: Dictionary, v: int) -> Vector3:
	var offsets: PackedFloat32Array = tile["morph_offsets"]
	var vertices: PackedVector3Array = tile["vertices"]
	return vertices[v] + Vector3(offsets[v * 3], offsets[v * 3 + 1], offsets[v * 3 + 2]) + tile["origin"]


func _cell(p: Vector3) -> Vector3i:
	return Vector3i((p / HASH_CELL).round())


# Every corner of the parent's triangles and the middle of every edge, hashed by position: where a child's vertex may lie
# on the parent's surface. Each cell holds [point, the parent's colour there] entries.
func _parent_points(parent: Dictionary) -> Dictionary:
	var points := {}
	var vertices: PackedVector3Array = parent["vertices"]
	var colors: PackedColorArray = parent["colors"]
	var indices: PackedInt32Array = parent["indices"]
	var origin: Vector3 = parent["origin"]
	for t in range(0, int(_cfg["tile_grid"]) * int(_cfg["tile_grid"]) * 6, 3):
		for k in 3:
			var a := indices[t + k]
			var b := indices[t + (k + 1) % 3]
			for spot: Array in [[vertices[a] + origin, colors[a]],
					[(vertices[a] + vertices[b]) * 0.5 + origin, colors[a].lerp(colors[b], 0.5)]]:
				var cell := _cell(spot[0])
				if not points.has(cell):
					points[cell] = []
				points[cell].append(spot)
	return points


# The colour of the parent's surface at `p`, or null where `p` is none of its corners or edge middles (within ON_SURFACE).
func _parent_color_at(points: Dictionary, p: Vector3) -> Variant:
	var cell := _cell(p)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for dz in range(-1, 2):
				for spot: Array in points.get(cell + Vector3i(dx, dy, dz), []):
					if (spot[0] as Vector3).distance_to(p) <= ON_SURFACE:
						return spot[1]
	return null


func _color_from(bytes: PackedByteArray, v: int) -> Color:
	return Color8(bytes[v * 4], bytes[v * 4 + 1], bytes[v * 4 + 2], bytes[v * 4 + 3])


func test_at_morph_zero_every_vertex_of_a_tile_lies_on_its_parents_surface() -> void:
	# Arrange
	var child := PlanetTiles.build_tile(_ground, CHILD, _cfg)
	var parent := PlanetTiles.build_tile(_ground, PlanetTiles.parent_of(CHILD), _cfg)
	var points := _parent_points(parent)
	var off := 0
	# Act
	for v in _points():
		if _parent_color_at(points, _morphed(child, v)) == null:
			off += 1
	# Assert
	assert_int(off).override_failure_message("%d vertices off the parent's surface" % off).is_equal(0)


func test_at_morph_zero_each_vertex_has_the_colour_of_the_parents_surface_there() -> void:
	# Arrange
	var child := PlanetTiles.build_tile(_ground, CHILD, _cfg)
	var parent := PlanetTiles.build_tile(_ground, PlanetTiles.parent_of(CHILD), _cfg)
	var points := _parent_points(parent)
	var row := int(_cfg["tile_grid"]) + 1
	var wrong := 0
	# Act
	for v in _points():
		# On the tile's edge the slope reaches past the points both tiles share.
		if v % row in [0, row - 1] or v < row or v >= _points() - row:
			continue
		var want: Variant = _parent_color_at(points, _morphed(child, v))
		var got := _color_from(child["morph_colors"], v)
		if want == null or absf(got.r - want.r) > COLOR_TOLERANCE or absf(got.g - want.g) > COLOR_TOLERANCE \
				or absf(got.b - want.b) > COLOR_TOLERANCE:
			wrong += 1
	# Assert
	assert_int(wrong).override_failure_message("%d vertices not the parent's colour" % wrong).is_equal(0)


func test_a_tiles_triangles_face_away_from_the_planet_on_every_cube_face() -> void:
	for face in 6:
		# Arrange
		var tile := PlanetTiles.build_tile(_ground, Vector4i(face, 3, 2, 5), _cfg)
		var vertices: PackedVector3Array = tile["vertices"]
		var indices: PackedInt32Array = tile["indices"]
		var up: Vector3 = (tile["origin"] as Vector3).normalized()
		var hidden := 0
		# Act
		for t in range(0, int(_cfg["tile_grid"]) * int(_cfg["tile_grid"]) * 6, 3):
			var a := vertices[indices[t]]
			if (vertices[indices[t + 2]] - a).cross(vertices[indices[t + 1]] - a).dot(up) <= 0.0:
				hidden += 1
		# Assert
		assert_int(hidden).override_failure_message("face %d: %d triangles face inward" % [face, hidden]).is_equal(0)


func test_a_tile_replacing_its_parent_slides_in_from_the_parents_surface() -> void:
	# Arrange
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.global_position = PlanetFrame.dir(HOME.x, HOME.y) * (float(_cfg["radius"]) + 9000.0)
	var tiles := PlanetTiles.new()
	root.add_child(tiles)
	tiles.setup(_ground, _cfg)
	tiles.camera = camera
	for i in 5:
		await get_tree().process_frame
	var before := tiles._shown.duplicate()
	# Act
	camera.global_position = PlanetFrame.dir(HOME.x, HOME.y) * (float(_cfg["radius"]) + 4000.0)
	var split: Array[Vector4i] = []
	var until := Time.get_ticks_msec() + MAX_WAIT_MSEC
	while split.is_empty() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		for key: Vector4i in tiles._shown:
			if before.has(PlanetTiles.parent_of(key)) and not before.has(key):
				split.append(key)
	var first: float = tiles._cache[split[0]]["mesh"].get_instance_shader_parameter(&"morph") if not split.is_empty() \
		else 1.0
	await _wait_seconds(float(_cfg["morph_seconds"]) + 0.2)
	# Assert
	assert_bool(split.is_empty()).override_failure_message("no tile split").is_false()
	assert_float(first).is_less(1.0)
	assert_float(tiles._cache[split[0]]["mesh"].get_instance_shader_parameter(&"morph")).is_equal(1.0)


func test_walking_out_of_home_shows_no_level_change_as_a_jump() -> void:
	# Arrange
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var camera := Camera3D.new()
	root.add_child(camera)
	var start := PlanetFrame.dir(HOME.x, HOME.y)
	var radius := float(_cfg["radius"])
	camera.global_position = start * (radius + _ground.height(start) + 1.7)
	var tiles := PlanetTiles.new()
	root.add_child(tiles)
	tiles.setup(_ground, _cfg)
	tiles.camera = camera
	var until := Time.get_ticks_msec() + MAX_WAIT_MSEC
	while (tiles.pending() > 0 or not tiles._morphs.is_empty()) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	tiles.reset_peaks()
	var east := PlanetFrame.east_of(HOME.y)
	var axis := start.cross(east).normalized()
	# Act
	var walked := 0.0
	var last := Time.get_ticks_msec()
	while walked < WALK_SPEED * WALK_SECONDS:
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		walked += WALK_SPEED * minf((now - last) / 1000.0, 0.1)
		last = now
		var d := start.rotated(axis, walked / radius)
		camera.global_position = d * (radius + _ground.height(d) + 1.7)
	# Assert
	assert_float(tiles.stats["pop_min_m"]).is_greater_equal(MIN_POP_M)


func test_coming_back_to_cached_fine_tiles_steps_down_one_level_at_a_time() -> void:
	# Arrange
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var camera := Camera3D.new()
	root.add_child(camera)
	var start := PlanetFrame.dir(HOME.x, HOME.y)
	var radius := float(_cfg["radius"])
	var near := start * (radius + _ground.height(start) + 1.7)
	camera.global_position = near
	var tiles := PlanetTiles.new()
	root.add_child(tiles)
	tiles.setup(_ground, _cfg)
	tiles.camera = camera
	await _settle(tiles)
	camera.global_position = start * (radius + FAR_UP)
	await _settle(tiles)
	tiles.reset_peaks()
	# Act
	camera.global_position = near
	await _settle(tiles)
	# Assert
	assert_float(tiles.stats["pop_min_m"]).is_equal(INF)


func _settle(tiles: PlanetTiles) -> void:
	var until := Time.get_ticks_msec() + MAX_WAIT_MSEC
	for i in 3:
		await get_tree().process_frame
	while (tiles.pending() > 0 or not tiles._morphs.is_empty() or not tiles._merging.is_empty()) \
			and Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
