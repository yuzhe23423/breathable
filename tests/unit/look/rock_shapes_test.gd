extends GdUnitTestSuite
## Loose rock's shapes: every one is a solid of about a metre that faces outward, asked for twice it is the same mesh,
## and the rows and patches that carry placed rocks keep each rock's place, colour, size class and visibility.

const LEAST_ACROSS := 0.5
const MOST_ACROSS := 1.5
## Share of its bounding block a shape must fill (a turned-out shape would count as less than nothing).
const FILLED := 0.3
const PLACE := Vector3(50.0, 2.0, -10.0)
const TINT := Color(0.4, 0.3, 0.2)
const DUST := Color(0.7, 0.5, 0.3)
const FOOT := -0.2


# The share of its bounding block `mesh` fills, positive when its faces look outward.
func _filled(mesh: ArrayMesh) -> float:
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var volume := 0.0
	for t in range(0, index.size(), 3):
		# Godot's front faces go clockwise.
		volume += verts[index[t]].dot(verts[index[t + 2]].cross(verts[index[t + 1]])) / 6.0
	var box := mesh.get_aabb().size
	return volume / (box.x * box.y * box.z)


func test_every_shape_is_about_a_metre_across_and_faces_outward() -> void:
	for size: RockShapes.Size in RockShapes.Size.values():
		for k in RockShapes.VARIANTS:
			# Act
			var mesh := RockShapes.shape(size, k)

			# Assert
			var label := "size %d shape %d" % [size, k]
			assert_float(mesh.get_aabb().get_longest_axis_size()).override_failure_message(label) \
				.is_between(LEAST_ACROSS, MOST_ACROSS)
			assert_float(_filled(mesh)).override_failure_message(label).is_greater(FILLED)


func test_the_same_pick_gives_the_same_mesh_and_wraps_round() -> void:
	# Act
	var first := RockShapes.shape(RockShapes.Size.STONE, 3)
	var again := RockShapes.shape(RockShapes.Size.STONE, 3 + RockShapes.VARIANTS)

	# Assert
	assert_object(again).is_same(first)


func test_a_row_holds_the_transform_by_rows_then_colour_dust_and_foot() -> void:
	# Arrange
	var form := Transform3D(Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3(1.0, 2.0, 3.0)), PLACE)
	var rows := RockRows.new()

	# Act
	rows.add(form, TINT, DUST, FOOT)

	# Assert
	assert_int(rows.size()).is_equal(1)
	for row in 3:
		var stored := Vector4(rows.data[row * 4], rows.data[row * 4 + 1], rows.data[row * 4 + 2], rows.data[row * 4 + 3])
		assert_vector(stored).is_equal_approx(Vector4(form.basis.x[row], form.basis.y[row], form.basis.z[row],
			form.origin[row]), Vector4.ONE * 1e-5)
	assert_array(Array(rows.data.slice(12, 16))).is_equal(Array(PackedFloat32Array([TINT.r, TINT.g, TINT.b, 1.0])))
	assert_array(Array(rows.data.slice(16, 20))).is_equal(Array(PackedFloat32Array([DUST.r, DUST.g, DUST.b, FOOT])))


func test_a_rock_goes_to_the_patch_it_stands_on_and_the_class_of_its_width() -> void:
	# Arrange
	var rocks := RockPatches.new()

	# Act: one rock of each class, at the same place.
	for across: float in [0.2, 0.6, 2.0]:
		rocks.add(Transform3D(Basis(), PLACE), across, 0, TINT, DUST, FOOT)
	var kept := rocks.rows()

	# Assert
	assert_int(kept.size()).is_equal(3)
	for kind in kept.size():
		var place: Vector4i = kept[kind][0]
		assert_int(place.z).is_equal(kind)
		assert_vector(Vector2i(place.x, place.y)).is_equal(Vector2i(floori(PLACE.x / RockPatches.PATCH),
			floori(PLACE.z / RockPatches.PATCH)))


func test_joining_two_heaps_keeps_every_rock() -> void:
	# Arrange
	var one := RockPatches.new()
	var other := RockPatches.new()
	one.add(Transform3D(Basis(), PLACE), 0.2, 0, TINT, DUST, FOOT)
	other.add(Transform3D(Basis(), PLACE), 0.2, 0, TINT, DUST, FOOT)
	other.add(Transform3D(Basis(), -PLACE), 2.0, 0, TINT, DUST, FOOT)

	# Act
	one.join(other)

	# Assert
	var rocks := 0
	for entry: Array in one.rows():
		@warning_ignore("integer_division")
		rocks += (entry[1] as PackedFloat32Array).size() / RockRows.WIDTH
	assert_int(rocks).is_equal(3)


func test_stood_rocks_are_drawn_and_cast_shadows_as_far_as_their_size_asks() -> void:
	# Arrange
	var rocks := RockPatches.new()
	for across: float in [0.2, 0.6, 2.0]:
		rocks.add(Transform3D(Basis(), PLACE), across, 0, TINT, DUST, FOOT)
	var parent: Node3D = auto_free(Node3D.new())

	# Act
	RockPatches.stand(parent, rocks.rows())

	# Assert: the small rock, the middling one and under it the twin that casts its shadow nearby, and the boulder.
	var nodes: Array[MultiMeshInstance3D] = []
	nodes.assign(parent.find_children("*", "MultiMeshInstance3D", true, false))
	assert_array(nodes.map(func(n: MultiMeshInstance3D) -> int: return n.cast_shadow)).is_equal([
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, GeometryInstance3D.SHADOW_CASTING_SETTING_ON])
	assert_array(nodes.map(func(n: MultiMeshInstance3D) -> float: return n.visibility_range_end)).is_equal([
		RockPatches.SEEN[0], RockPatches.SEEN[1], RockPatches.CASTS[1], RockPatches.SEEN[2]])
	assert_object(nodes[2].multimesh).is_same(nodes[1].multimesh)
	assert_object(nodes[2].get_parent()).is_same(nodes[1])
	assert_vector(nodes[2].position).is_equal(Vector3.ZERO)
