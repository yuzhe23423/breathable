extends GdUnitTestSuite
## Carving steep ground into rock: only steep ground is rock, the carved wall stays within its limits of the smooth
## ground, two patches of ground cut alike along the edge they share, near or far away, no gap opens where rock meets
## smooth ground, and the same seed gives the same rock.

const TUNING_PATH := "res://src/data/tuning.json"
const SEED := 11
## A slope climbing `RISE` metres a metre toward -z, on a grid of `CELL` m, `SIDE` cells a side.
const RISE := 2.0
const CELL := 2.0
const SIDE := 4

var _cfg: Dictionary


func before_test() -> void:
	_cfg = (JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH)) as Dictionary)["world"]["cliffs"]


func _height(_x: float, z: float) -> float:
	return -z * RISE


# The slope's patch whose first grid point is `first`, carved.
func _carved(first: Vector2i, rock_seed := SEED) -> CliffCarver.Carved:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var wets := PackedFloat32Array()
	var rocky := PackedFloat32Array()
	var up := Vector3(0.0, 1.0, RISE).normalized()
	for j in SIDE + 1:
		for i in SIDE + 1:
			var at := Vector2(first.x + i, first.y + j) * CELL
			verts.append(Vector3(at.x, _height(at.x, at.y), at.y))
			normals.append(up)
			colors.append(Color.WHITE)
			wets.append(0.0)
			rocky.append(CliffCarver.rockiness(up.y))
	var steep := PackedInt32Array()
	for j in SIDE:
		for i in SIDE:
			var a := j * (SIDE + 1) + i
			steep.append_array(PackedInt32Array([a, a + 1, a + SIDE + 2, a, a + SIDE + 2, a + SIDE + 1]))
	var out := CliffCarver.Carved.new()
	CliffCarver.new(_cfg, rock_seed).carve(steep, verts, normals, colors, colors, wets, rocky, _height,
		Rect2(Vector2(first) * CELL, Vector2.ONE * SIDE * CELL), out)
	return out


# How many points the `shape`th shape of `carved` has (0: the full one, then the plainer ones).
func _size(carved: CliffCarver.Carved, shape: int) -> int:
	return carved.ends[shape] - (0 if shape == 0 else carved.ends[shape - 1])


# The points of `carved`'s `shape`th shape whose uncarved place lies on the plane x = `x`: carving pushes only along z
# here.
func _on_edge(carved: CliffCarver.Carved, x: float, shape := 0) -> Dictionary[Vector3i, bool]:
	var points: Dictionary[Vector3i, bool] = {}
	for v in carved.verts.slice(carved.ends[shape] - _size(carved, shape), carved.ends[shape]):
		if absf(v.x - x) < 1e-4:
			points[Vector3i((v * 1000.0).round())] = true
	return points


func test_rock_shows_on_steep_ground_only() -> void:
	assert_float(CliffCarver.rockiness(1.0)).is_equal(0.0)
	assert_float(CliffCarver.rockiness(CliffCarver.ROCK_FROM)).is_equal(0.0)
	assert_float(CliffCarver.rockiness(CliffCarver.ROCK_FULL)).is_equal(1.0)
	assert_float(CliffCarver.rockiness(0.0)).is_equal(1.0)


func test_a_carved_wall_is_finer_and_stays_near_the_smooth_ground() -> void:
	# Act
	var carved := _carved(Vector2i.ZERO)

	# Assert
	assert_int(_size(carved, 0)).is_greater(SIDE * SIDE * 6)
	assert_int(carved.normals.size()).is_equal(carved.verts.size())
	assert_int(carved.opens.size()).is_equal(carved.verts.size())
	for v in carved.verts:
		# Points move level, so how far one moved is its distance from the slope along z.
		assert_float(v.z + v.y / RISE).is_between(-CliffCarver.MOST_IN - 1e-3, CliffCarver.MOST_OUT + 1e-3)


func test_neighbouring_patches_meet_along_the_edge_they_share() -> void:
	# Act
	var left := _on_edge(_carved(Vector2i.ZERO), SIDE * CELL)
	var right := _on_edge(_carved(Vector2i(SIDE, 0)), SIDE * CELL)

	# Assert
	assert_int(left.size()).is_greater(SIDE)
	assert_dict(left).is_equal(right)


func test_a_shape_for_far_away_is_plainer_and_still_meets_a_near_neighbour() -> void:
	# Act
	var left := _carved(Vector2i.ZERO)
	var right := _carved(Vector2i(SIDE, 0))

	# Assert
	assert_int(left.ends.size()).is_equal(CliffCarver.FAR.size() + 1)
	for shape in range(1, left.ends.size()):
		assert_int(_size(left, shape)).is_less(_size(left, shape - 1))
		assert_dict(_on_edge(left, SIDE * CELL, shape)).is_equal(_on_edge(right, SIDE * CELL, 0))


func test_the_edge_where_rock_meets_smooth_ground_stays_straight() -> void:
	# Arrange: a rock face whose edge on the plane x = 0 has smooth ground beyond it, whose mesh runs straight there
	# though the true ground bulges.
	var verts := PackedVector3Array([Vector3(0.0, 2.0, 0.0), Vector3(2.0, 3.0, 2.0), Vector3(0.0, 0.0, 2.0)])
	var normals := PackedVector3Array([Vector3.UP, Vector3(1.0, 1.0, 0.0).normalized(), Vector3.UP])
	var colors := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	var ground := func(_x: float, z: float) -> float: return 2.0 - z + 0.8 * sin(z * PI * 0.5)
	var out := CliffCarver.Carved.new()

	# Act
	CliffCarver.new(_cfg, SEED, 1.0, true).carve(PackedInt32Array([0, 1, 2]), verts, normals, colors, colors,
		PackedFloat32Array([0.0, 0.0, 0.0]), PackedFloat32Array([0.0, 1.0, 0.0]), ground, Rect2(-1.0, -1.0, 4.0, 4.0), out)

	# Assert
	var on_edge := 0
	for v in out.verts:
		if absf(v.x) < 1e-4:
			on_edge += 1
			assert_float(v.y).is_equal_approx(2.0 - v.z, 1e-3)
	assert_int(on_edge).is_greater(4)


func test_the_same_seed_carves_the_same_rock_and_another_does_not() -> void:
	# Act
	var first := _carved(Vector2i.ZERO)

	# Assert
	assert_bool(_carved(Vector2i.ZERO).verts == first.verts).is_true()
	assert_bool(_carved(Vector2i.ZERO, SEED + 1).verts == first.verts).is_false()
