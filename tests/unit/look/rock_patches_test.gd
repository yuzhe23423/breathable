extends GdUnitTestSuite
## Rocks gathered by patch of ground: a rock and the shadow it casts only close by stand where it was put, and what wraps
## the rocks onto the round planet moves each once and takes the shadow along.

const DUST := Color(0.6, 0.3, 0.2)
## Metres across: a rock whose shadows end sooner than it does, and one that casts them always.
const MIDDLING := 0.6
const LARGE := 1.4
const PLACES: Array[Vector3] = [Vector3(30.0, 0.5, -70.0), Vector3(35.0, 0.2, -60.0), Vector3(-90.0, 1.0, 12.0)]
const PLANET_RADIUS := 3000.0
const LATITUDE := 20.0
const LONGITUDE := 40.0


## Rocks of both sizes at every one of `PLACES`, standing under a node in the tree.
func _rocks() -> Node3D:
	var rocks := RockPatches.new()
	for at in PLACES:
		for across: float in [MIDDLING, LARGE]:
			rocks.add(Transform3D(Basis.from_scale(Vector3.ONE * across), at), across, 0, Color.GRAY, DUST, 0.0)
	var parent: Node3D = auto_free(Node3D.new())
	add_child(parent)
	RockPatches.stand(parent, rocks.rows())
	return parent


func _drawn(parent: Node3D) -> Array[Node]:
	return parent.find_children("*", "MultiMeshInstance3D", true, false)


func test_every_rock_and_its_shadow_stand_where_the_rock_was_put() -> void:
	# Act
	var parent := _rocks()

	# Assert
	var standing: Array[Vector3] = []
	for node: MultiMeshInstance3D in _drawn(parent):
		var rows := node.multimesh.buffer
		for k in range(0, rows.size(), RockRows.WIDTH):
			standing.append(node.global_transform * Vector3(rows[k + 3], rows[k + 7], rows[k + 11]))
	# Each place holds a middling rock, its shadow and a large rock.
	assert_int(standing.size()).is_equal(PLACES.size() * 3)
	for at in standing:
		assert_bool(PLACES.any(func(place: Vector3) -> bool: return place.distance_to(at) < 0.001)).is_true()


func test_wrapping_onto_the_planet_moves_every_rock_once_and_its_shadow_with_it() -> void:
	# Arrange
	var parent := _rocks()
	var frame := SiteFrame.on_sphere(LATITUDE, LONGITUDE, PLANET_RADIUS, 0.0)
	var wrapped: Array[MultiMesh] = []

	# Act
	for part in parent.get_children():
		wrapped.append((part as MultiMeshInstance3D).multimesh)
		frame.wrap_multimesh(part as MultiMeshInstance3D)

	# Assert: a wrap writes the world places into the rocks' own rows, so none may be wrapped again or drawn off the origin.
	for heap in wrapped:
		assert_int(wrapped.count(heap)).is_equal(1)
	for node: MultiMeshInstance3D in _drawn(parent):
		assert_array(wrapped).contains([node.multimesh])
		assert_that(node.global_transform).is_equal(Transform3D.IDENTITY)
