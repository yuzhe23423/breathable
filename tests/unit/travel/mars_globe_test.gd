extends GdUnitTestSuite
## The globe seen from space turns exactly as the markers drawn on it do, whatever it faces.

const TOLERANCE := Vector3(0.0001, 0.0001, 0.0001)
const FACED: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(226.8, 22.0), Vector2(77.5, -60.0), Vector2(359.0, 60.0)]
const PLACES: Array[Vector2] = [Vector2(47.0, 176.0), Vector2(-7.0, 290.0), Vector2(86.0, 0.0), Vector2(-45.0, 123.0)]


# The way to latitude `at.x`, longitude `at.y` from the planet's centre: x to 90 E, y to the north pole, z to 0 E.
func _way(at: Vector2) -> Vector3:
	var lat := deg_to_rad(at.x)
	var lon := deg_to_rad(at.y)
	return Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon))


func test_facing_turns_a_marker_s_place_in_the_picture_back_to_its_place_on_mars() -> void:
	for faced in FACED:
		for place in PLACES:
			# Arrange
			var in_picture := GlobeRules.view_of(place.x, place.y, faced.x, faced.y)

			# Act
			var on_mars := MarsGlobe.facing(faced.x, faced.y) * in_picture

			# Assert
			assert_vector(on_mars).is_equal_approx(_way(place), TOLERANCE)


func test_facing_shows_the_faced_place_in_the_middle() -> void:
	# Act
	var middle := MarsGlobe.facing(226.8, 18.4) * Vector3(0.0, 0.0, 1.0)

	# Assert
	assert_vector(middle).is_equal_approx(_way(Vector2(18.4, 226.8)), TOLERANCE)
