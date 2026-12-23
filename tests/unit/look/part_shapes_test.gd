extends GdUnitTestSuite
## Built parts: softened boxes, cylinders, rings and balls keep the size of the plain shape and face outward, flat faces
## stay flat while gentle edges smooth over, and a hull merges its parts into one mesh whose marks say what each is made
## of.

const BOX := Vector3(1.2, 0.8, 0.4)
const RADIUS := 0.5
const HEIGHT := 1.6
const WHITE := Color("e8e4dc")
const ORANGE := Color("d9782e")
const DARK_GREY := Color("3a3d42")
const HAIR := Vector3.ONE * 1e-4


func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _cylinder_mesh() -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = RADIUS
	mesh.bottom_radius = RADIUS
	mesh.height = HEIGHT
	return mesh


func _bounds(verts: PackedVector3Array) -> AABB:
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	return box


# Every triangle of a round-the-origin shape faces away from it.
func _faces_out(verts: PackedVector3Array, index: PackedInt32Array, middle := Vector3.ZERO) -> bool:
	for t in range(0, index.size(), 3):
		var a := verts[index[t]]
		var way := (verts[index[t + 2]] - a).cross(verts[index[t + 1]] - a)
		if way.length() > 1e-9 and way.dot((a + verts[index[t + 1]] + verts[index[t + 2]]) / 3.0 - middle) <= 0.0:
			return false
	return true


func test_a_softened_box_keeps_its_size_and_faces_outward() -> void:
	# Act
	var shape := PartShapes.of(_box_mesh(BOX))

	# Assert
	var box := _bounds(shape.verts)
	assert_vector(box.size).is_equal_approx(BOX, HAIR)
	assert_vector(box.get_center()).is_equal_approx(Vector3.ZERO, HAIR)
	assert_bool(_faces_out(shape.verts, shape.index)).is_true()


func test_a_softened_cylinder_keeps_its_size_and_faces_outward() -> void:
	# Act
	var shape := PartShapes.of(_cylinder_mesh())

	# Assert
	var box := _bounds(shape.verts)
	assert_float(box.size.y).is_equal_approx(HEIGHT, 1e-4)
	# Flat sides cut a little off the circle where no corner points along an axis.
	assert_float(maxf(box.size.x, box.size.z)) \
		.is_between(RADIUS * 2.0 * cos(PI / PartShapes.sides_for(RADIUS)) - 1e-4, RADIUS * 2.0 + 1e-4)
	assert_bool(_faces_out(shape.verts, shape.index)).is_true()


func test_every_normal_is_one_long() -> void:
	for mesh: Mesh in [_box_mesh(BOX), _cylinder_mesh(), SphereMesh.new(), TorusMesh.new()]:
		# Act
		var shape := PartShapes.of(mesh)

		# Assert
		for n in shape.normals:
			assert_float(n.length()).override_failure_message(mesh.get_class()).is_equal_approx(1.0, 1e-3)


func test_the_same_box_is_worked_out_once() -> void:
	assert_object(PartShapes.of(_box_mesh(BOX))).is_same(PartShapes.of(_box_mesh(BOX)))


func test_round_parts_get_more_sides_the_wider_they_are_within_limits() -> void:
	assert_int(PartShapes.sides_for(0.001)).is_equal(PartShapes.FEWEST_SIDES)
	assert_int(PartShapes.sides_for(100.0)).is_equal(PartShapes.MOST_SIDES)
	assert_int(PartShapes.sides_for(0.5)).is_greater(PartShapes.sides_for(0.25))


func test_smoothing_rounds_a_gentle_edge_and_keeps_a_sharp_one() -> void:
	for degrees: float in [20.0, 80.0]:
		# Arrange: two triangles that share an edge along x, the second tipped down by `degrees`.
		var tip := deg_to_rad(degrees)
		var points := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD,
			Vector3.RIGHT, Vector3.ZERO, Vector3(0.0, -sin(tip), cos(tip))])

		# Act
		var normals := PartShapes.smooth_normals(points, PartShapes.SMOOTH_DEGREES, false)

		# Assert: the shared corner leans halfway over a gentle edge only.
		var lean := rad_to_deg(normals[0].angle_to(Vector3.UP))
		assert_float(lean).is_equal_approx(degrees * 0.5 if degrees < PartShapes.SMOOTH_DEGREES else 0.0, 0.1)


func test_a_hull_merges_its_parts_into_one_surface() -> void:
	# Arrange
	var hull := HullBuilder.new()
	assert_bool(hull.is_empty()).is_true()

	# Act
	hull.add(_box_mesh(BOX), Transform3D.IDENTITY, WHITE).add(_cylinder_mesh(), Transform3D(Basis(), Vector3.UP * 3.0), ORANGE)
	var mesh := hull.mesh()

	# Assert
	assert_int(mesh.get_surface_count()).is_equal(1)
	assert_float(mesh.get_aabb().end.y).is_equal_approx(3.0 + HEIGHT * 0.5, 1e-3)
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_int(verts.size()).is_equal(PartShapes.of(_box_mesh(BOX)).verts.size() + PartShapes.of(_cylinder_mesh()).verts.size())


func test_a_mirrored_part_still_faces_outward() -> void:
	# Arrange
	var place := Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3(2.0, 0.0, 0.0))

	# Act
	var arrays := HullBuilder.new().add(_box_mesh(BOX), place, WHITE).mesh().surface_get_arrays(0)

	# Assert
	assert_bool(_faces_out(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX], place.origin)).is_true()


func test_a_parts_colour_says_what_it_is_made_of() -> void:
	# Arrange
	var wide := Vector3(2.0, 2.0, 0.1)
	var small := Vector3(0.2, 0.2, 0.2)

	# Act / Assert: red is bare metal, green the pattern, blue the glow, alpha the roughness.
	assert_float(HullBuilder.finish_of(HullBuilder.CELLS, wide, 0.0).g).is_equal(HullBuilder.PATTERN_CELLS)
	assert_float(HullBuilder.finish_of(HullBuilder.MIRROR, wide, 0.0).r).is_equal(1.0)
	assert_float(HullBuilder.finish_of(WHITE, wide, 0.0).g).is_equal(HullBuilder.PATTERN_SHEETS)
	assert_float(HullBuilder.finish_of(WHITE, small, 0.0).g).is_equal(0.0)
	assert_float(HullBuilder.finish_of(DARK_GREY, small, 0.0).r).is_greater(0.5)
	assert_float(HullBuilder.finish_of(ORANGE, small, 0.0).r).is_equal(0.0)
	assert_float(HullBuilder.finish_of(ORANGE, small, HullBuilder.GLOW_MOST * 0.5).b).is_equal_approx(0.5, 1e-4)
