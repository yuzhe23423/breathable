extends GdUnitTestSuite
## The site map's photo: it takes in what stands on a site but nothing hidden or kept off the map, lets go of all of it,
## keeps to its most pixels in the window's own shape, and is drawn again only when the view changes.
## Implements: design/game-brief.md (Features item 39); production/epics/breathable/story-040-map.md.

const MOST_PIXELS := 1000000.0
const MAP_CFG := {
	"outside_color": "#060403", "light_deg": 315.0, "light_elevation_deg": 45.0,
	"photo": {"pixels": MOST_PIXELS, "sun_energy": 3.0, "sky_energy": 0.6, "sky_color": "#d9b591", "from_height": 400.0,
		"to_height": -120.0},
}
const LIGHT_CFG := {"exposure": 0.5, "white": 8.0, "contrast": 1.6, "saturation": 1.0, "shadow_blur": 1.0,
	"shadow_normal_bias": 2.0}
const CENTRE := Vector2(12.0, -30.0)
const EXTENT := Vector2(400.0, 200.0)
const SMALL_WINDOW := Vector2(800.0, 400.0)
const LARGE_WINDOW := Vector2(3200.0, 1600.0)
const SHAPE_TOLERANCE := 0.01

var _photo: SitePhoto
var _site: Node3D


func before_test() -> void:
	_photo = auto_free(SitePhoto.new(MAP_CFG, LIGHT_CFG))
	add_child(_photo)
	_site = auto_free(Node3D.new())
	add_child(_site)


func _stand(under: Node, node: Node3D = null) -> Node3D:
	var thing := node if node != null else MeshInstance3D.new()
	if thing is MeshInstance3D:
		(thing as MeshInstance3D).mesh = BoxMesh.new()
	under.add_child(thing)
	return thing


func test_take_in_shows_meshes_at_any_depth() -> void:
	# Arrange
	var machine := _stand(_site, Node3D.new())
	_stand(machine)
	_stand(_site)
	_stand(_site, MultiMeshInstance3D.new())

	# Act
	_photo.take_in(_site)

	# Assert
	assert_int(_photo._twins.size()).is_equal(3)


func test_take_in_leaves_out_hidden_things_and_what_is_off_the_map() -> void:
	# Arrange
	var hidden := _stand(_site)
	hidden.visible = false
	_stand(hidden)
	var beam := _stand(_site)
	beam.add_to_group(SitePhoto.LEFT_OUT)
	_stand(beam)

	# Act
	_photo.take_in(_site)

	# Assert
	assert_int(_photo._twins.size()).is_equal(0)


func test_take_in_again_replaces_the_last_picture_s_things() -> void:
	# Arrange
	var first := _stand(_site)
	_stand(_site)
	_photo.take_in(_site)
	first.visible = false

	# Act
	_photo.take_in(_site)

	# Assert
	assert_int(_photo._twins.size()).is_equal(1)


func test_let_go_keeps_nothing() -> void:
	# Arrange
	_stand(_site)
	_photo.take_in(_site)
	_photo.aim(CENTRE, EXTENT, SMALL_WINDOW)

	# Act
	_photo.let_go()

	# Assert
	assert_int(_photo._twins.size()).is_equal(0)
	assert_vector(_photo.size).is_equal(Vector2i(2, 2))


func test_aim_small_window_gets_a_pixel_for_each_of_its_own() -> void:
	# Act
	_photo.aim(CENTRE, EXTENT, SMALL_WINDOW)

	# Assert
	assert_vector(_photo.size).is_equal(Vector2i(SMALL_WINDOW))


func test_aim_large_window_keeps_its_shape_within_the_most_pixels() -> void:
	# Act
	_photo.aim(CENTRE, EXTENT, LARGE_WINDOW)

	# Assert
	var size := Vector2(_photo.size)
	assert_float(size.x * size.y).is_less_equal(MOST_PIXELS)
	assert_float(size.x / size.y).is_equal_approx(LARGE_WINDOW.x / LARGE_WINDOW.y, SHAPE_TOLERANCE)


func test_aim_same_view_again_draws_nothing() -> void:
	# Arrange
	_photo.aim(CENTRE, EXTENT, SMALL_WINDOW)
	_photo.render_target_update_mode = SubViewport.UPDATE_DISABLED

	# Act
	_photo.aim(CENTRE, EXTENT, SMALL_WINDOW)

	# Assert
	assert_int(_photo.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)


func test_aim_other_view_draws_once_more() -> void:
	# Arrange
	_photo.aim(CENTRE, EXTENT, SMALL_WINDOW)
	_photo.render_target_update_mode = SubViewport.UPDATE_DISABLED

	# Act
	_photo.aim(CENTRE + Vector2.RIGHT, EXTENT, SMALL_WINDOW)

	# Assert
	assert_int(_photo.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)
