extends GdUnitTestSuite
## Unit tests for how a menu icon frames its model (`ItemIcons.bounds_of`).
##
## Covers: design/game-brief.md (Look and references).

## The legs a machine has on a slope reach at least this much further down than the machine itself, in metres.
const LEGS := 0.2


func test_what_is_hidden_takes_no_room_in_the_icon() -> void:
	var with_legs := 0
	for id in BakedMachines.IDS:
		# Arrange
		var model: Node3D = auto_free(BakedMachines.build(id))
		var under := model.get_node_or_null(BakedMachines.UNDER) as MeshInstance3D

		# Act
		var box := ItemIcons.bounds_of(model)

		# Assert
		assert_bool(box.grow(0.001).encloses((model.get_node("Body") as MeshInstance3D).get_aabb())).is_true()
		if under != null:
			with_legs += 1
			assert_float(box.position.y).override_failure_message("%s: its legs are in the picture" % id).is_greater(under.get_aabb().position.y + LEGS)
	assert_int(with_legs).is_greater(0)


func test_a_model_without_meshes_gets_a_metre_of_room() -> void:
	# Act
	var box := ItemIcons.bounds_of(auto_free(Node3D.new()))

	# Assert
	assert_vector(box.size).is_equal(Vector3.ONE)
