extends GdUnitTestSuite
## Rocks that share a shape: how wide the widest is, and that the node which draws them keeps the full shape for as long as
## that size asks for.

const SMALL := 0.2
const WIDE := 0.6


func _heap(sizes: Array[float]) -> RockRows:
	var heap := RockRows.new()
	for across in sizes:
		var turned := Basis(Vector3(0.3, 1.0, 0.2).normalized(), 1.1) * Basis.from_scale(Vector3(across, across * 0.5, across * 0.8))
		heap.add(Transform3D(turned, Vector3(across * 10.0, 0.0, 0.0)), Color.GRAY, Color.GRAY, 0.0)
	return heap


func test_widest_of_turned_rocks_is_the_largest_width() -> void:
	# Arrange
	var heap := _heap([SMALL, WIDE, SMALL])

	# Act / Assert
	assert_float(heap.widest()).is_equal_approx(WIDE, 0.0001)


func test_a_heap_of_small_rocks_takes_its_plain_shape_sooner() -> void:
	# Arrange
	var mesh := BoxMesh.new()
	var small := _heap([SMALL])
	var wide := _heap([SMALL, WIDE])

	# Act
	var near: MultiMeshInstance3D = auto_free(small.node(mesh, null))
	var far: MultiMeshInstance3D = auto_free(wide.node(mesh, null))

	# Assert
	assert_float(near.lod_bias).is_equal_approx(SMALL, 0.0001)
	assert_float(far.lod_bias).is_equal_approx(WIDE, 0.0001)


func test_an_empty_heap_has_no_width() -> void:
	assert_float(RockRows.new().widest()).is_equal(0.0)
