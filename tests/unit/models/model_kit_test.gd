extends GdUnitTestSuite
## The model kit's shapes face outward, stand on y = 0 at their stated size, merge into one mesh per material class,
## and cut and cap where asked. Copied from the image-to-godot skill with the kit.

const Kit := preload("res://src/models/model_kit.gd")
const W := 4.0
const H := 3.0
const D := 2.0
const BEVEL := 0.2


# Every triangle of `geo` faces away from `centre`.
func _faces_out(geo: Kit.Geo, centre: Vector3) -> bool:
	for i in range(0, geo.verts.size(), 3):
		var a := geo.verts[i]
		var n := (geo.verts[i + 1] - a).cross(geo.verts[i + 2] - a)
		var mid := (a + geo.verts[i + 1] + geo.verts[i + 2]) / 3.0
		if n.dot(mid - centre) <= 0.0:
			return false
	return true


func _bounds(geo: Kit.Geo) -> AABB:
	var box := AABB(geo.verts[0], Vector3.ZERO)
	for v in geo.verts:
		box = box.expand(v)
	return box


func _cap_area(geo: Kit.Geo, y: float) -> float:
	var area := 0.0
	for i in range(0, geo.verts.size(), 3):
		var a := geo.verts[i]
		var b := geo.verts[i + 1]
		var c := geo.verts[i + 2]
		if is_equal_approx(a.y, y) and is_equal_approx(b.y, y) and is_equal_approx(c.y, y):
			area += (b - a).cross(c - a).length() * 0.5
	return area


func test_a_chamfered_box_faces_outward_on_every_side() -> void:
	# Arrange / Act
	var geo := Kit.box(W, H, D, BEVEL)
	# Assert
	assert_bool(_faces_out(geo, Vector3(0.0, H * 0.5, 0.0))).is_true()


func test_a_box_stands_on_the_ground_at_its_size() -> void:
	# Arrange / Act
	var box := _bounds(Kit.box(W, H, D, BEVEL))
	# Assert
	assert_vector(box.position).is_equal_approx(Vector3(-W * 0.5, 0.0, -D * 0.5), Vector3.ONE * 1e-4)
	assert_vector(box.size).is_equal_approx(Vector3(W, H, D), Vector3.ONE * 1e-4)


func test_a_footprint_drawn_either_way_round_still_faces_outward() -> void:
	# Arrange
	var clockwise := Kit.rect(W, D)
	clockwise.reverse()
	# Act
	var geo := Kit.prism(clockwise, H)
	# Assert
	assert_bool(_faces_out(geo, Vector3(0.0, H * 0.5, 0.0))).is_true()


func test_a_lathed_closed_solid_faces_outward() -> void:
	# Arrange / Act
	var geo := Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, H), Vector2(0.0, H)]), 12)
	# Assert
	assert_bool(_faces_out(geo, Vector3(0.0, H * 0.5, 0.0))).is_true()


func test_a_prism_with_a_hole_leaves_the_hole_open_in_its_caps() -> void:
	# Arrange
	var hole := Kit.rect(1.0, 1.0)
	# Act
	var geo := Kit.prism(Kit.rect(W, W), H, 0.0, [hole])
	# Assert
	assert_float(_cap_area(geo, H)).is_equal_approx(W * W - 1.0, 1e-3)
	assert_float(_cap_area(geo, 0.0)).is_equal_approx(W * W - 1.0, 1e-3)


func test_inset_moves_every_side_of_a_rectangle_in_by_the_distance() -> void:
	# Arrange / Act
	var inner := Kit.inset(Kit.rect(W, D), 0.5)
	# Assert
	assert_vector(Vector3(inner[0].x, 0.0, inner[0].y)).is_equal_approx(Vector3(-W * 0.5 + 0.5, 0.0, -D * 0.5 + 0.5),
		Vector3.ONE * 1e-4)


func test_each_material_class_becomes_one_mesh_however_many_parts_it_has() -> void:
	# Arrange
	var kit := Kit.new()
	for i in 5:
		kit.add("wall", Kit.box(1.0, 1.0, 1.0), Kit.at(i * 2.0))
	kit.add("trim", Kit.ring(0.5, 0.6, 0.1, 8))
	# Act
	var root: Node3D = auto_free(kit.build({"wall": Color.WHITE, "trim": Color.ORANGE}))
	# Assert
	assert_int(root.get_child_count()).is_equal(2)
	assert_int((root.get_node("wall") as MeshInstance3D).mesh.get_surface_count()).is_equal(1)


func test_built_triangles_are_clockwise_seen_from_their_normal_as_godot_draws_front_faces() -> void:
	# Arrange
	var kit := Kit.new().add("wall", Kit.box(W, H, D))
	# Act
	var root: Node3D = auto_free(kit.build({"wall": Color.WHITE}))
	# Assert
	var arrays := (root.get_node("wall") as MeshInstance3D).mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in range(0, v.size(), 3):
		assert_float((v[i + 1] - v[i]).cross(v[i + 2] - v[i]).dot(n[i])).is_less(0.0)
	for i in range(0, v.size(), 3):
		var mid := (v[i] + v[i + 1] + v[i + 2]) / 3.0
		assert_float(n[i].dot(mid - Vector3(0.0, H * 0.5, 0.0))).is_greater(0.0)


func test_a_mirrored_part_still_faces_outward() -> void:
	# Arrange
	var kit := Kit.new().add("wall", Kit.box(W, H, D, BEVEL), Kit.at(0.0, 0.0, 0.0, 0.0, Vector3(-1.0, 1.0, 1.0)))
	# Act
	var root: Node3D = auto_free(kit.build({"wall": Color.WHITE}))
	# Assert
	var arrays := (root.get_node("wall") as MeshInstance3D).mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in range(0, v.size(), 3):
		var mid := (v[i] + v[i + 1] + v[i + 2]) / 3.0
		assert_float(n[i].dot(mid - Vector3(0.0, H * 0.5, 0.0))).is_greater(0.0)


func test_carving_a_passage_removes_the_wall_inside_it_only() -> void:
	# Arrange
	var kit := Kit.new().add("wall", Kit.box(W, H, D))
	# Act
	kit.carve(Kit.slab(Kit.rect(1.0, D * 2.0), -1.0, 1.0))
	var root: Node3D = auto_free(kit.build({"wall": Color.WHITE}))
	# Assert
	var v: PackedVector3Array = (root.get_node("wall") as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0, v.size(), 3):
		var mid := (v[i] + v[i + 1] + v[i + 2]) / 3.0
		assert_bool(absf(mid.x) < 0.5 and mid.y < 1.0).is_false()
