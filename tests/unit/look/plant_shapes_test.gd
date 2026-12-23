extends GdUnitTestSuite
## The plants' shapes: tufts and bushes about a metre tall that stand on the ground, one surface each, kept once made.

const LEAST_TALL := 0.5
const MOST_TALL := 1.4
const UNDER := -0.1


func test_every_plant_stands_on_the_ground_about_a_metre_tall() -> void:
	for k in PlantShapes.VARIANTS:
		for mesh: ArrayMesh in [PlantShapes.tuft(k), PlantShapes.bush(k)]:
			# Act
			var box := mesh.get_aabb()

			# Assert
			assert_int(mesh.get_surface_count()).is_equal(1)
			assert_float(box.position.y).is_greater(UNDER)
			assert_float(box.end.y).is_between(LEAST_TALL, MOST_TALL)


func test_the_same_pick_gives_the_same_plant() -> void:
	assert_object(PlantShapes.bush(1)).is_same(PlantShapes.bush(1 + PlantShapes.VARIANTS))
	assert_object(PlantShapes.tuft(0)).is_not_same(PlantShapes.bush(0))
