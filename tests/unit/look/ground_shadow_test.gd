extends GdUnitTestSuite
## The ground's shadow stand-in covers the same patch as the ground and lies under it everywhere, so it never pokes
## through.

const SIZE := Vector2i(10, 10)
const CELL := 2.0
## Points past the patch on every side, as `GroundShadow.add` asks for.
const PAST := 2
const WIDE := 15
const FIRST := Vector2i(PAST, PAST)
## Points along a side of the stand-in: every 6 m of 20 m, and the far edge.
const POINTS := 5
const SEED := 3


func test_the_stand_in_covers_the_patch_and_lies_under_the_ground() -> void:
	# Arrange: rough ground, with the grid points it needs all round.
	var gen := RandomNumberGenerator.new()
	gen.seed = SEED
	var heights := PackedFloat32Array()
	for k in WIDE * WIDE:
		heights.append(gen.randf_range(-3.0, 3.0))
	var shadow := GroundShadow.new()

	# Act
	shadow.add(heights, WIDE, FIRST, SIZE, Vector3.ZERO, CELL)
	var arrays := shadow.arrays()

	# Assert
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
		var i := roundi(v.x / CELL) + FIRST.x
		var j := roundi(v.z / CELL) + FIRST.y
		for dj in range(-PAST, PAST + 1):
			for di in range(-PAST, PAST + 1):
				assert_float(v.y).is_less(heights[(j + dj) * WIDE + i + di])
	assert_vector(Vector2(box.size.x, box.size.z)).is_equal(Vector2(SIZE) * CELL)
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert_int(verts.size()).is_equal(POINTS * POINTS)
	assert_int(index.size()).is_equal((POINTS - 1) * (POINTS - 1) * 6)


func test_the_margin_is_what_lies_between_two_points() -> void:
	# Act / Assert: points every 6 m; a grid already that wide needs one point past it all the same.
	assert_int(GroundShadow.margin(CELL)).is_equal(PAST)
	assert_int(GroundShadow.margin(1.5)).is_equal(3)
	assert_int(GroundShadow.margin(6.0)).is_equal(1)


func test_joined_blocks_keep_their_own_triangles() -> void:
	# Arrange
	var heights := PackedFloat32Array()
	heights.resize(WIDE * WIDE)
	var one := GroundShadow.new()
	one.add(heights, WIDE, FIRST, SIZE, Vector3.ZERO, CELL)
	var other := GroundShadow.new()
	other.add(heights, WIDE, FIRST, SIZE, Vector3(100.0, 0.0, 0.0), CELL)
	var alone: PackedVector3Array = other.arrays()[Mesh.ARRAY_VERTEX]
	var before: PackedInt32Array = one.arrays()[Mesh.ARRAY_INDEX]
	var count := before.size()

	# Act
	one.append(other)

	# Assert: the first triangle added is the other block's first.
	var verts: PackedVector3Array = one.arrays()[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = one.arrays()[Mesh.ARRAY_INDEX]
	assert_int(index.size()).is_equal(count * 2)
	assert_vector(verts[index[count]]).is_equal(alone[0])
