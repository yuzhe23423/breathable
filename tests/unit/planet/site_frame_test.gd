extends GdUnitTestSuite
## The site frame places nodes that are not in the tree yet (a site builds its deposits and water before it is added):
## on the flat sites a wrapped node keeps its position, and on the planet it lands where its local position wraps to.
## Values come from docs/architecture/adr-0002-spherical-world.md (decision 5) and story 057.

const LOCAL := Vector3(120.0, 4.0, -80.0)
const PLANET_RADIUS := 5000.0
const LIFT := 30.0
const AT := Vector2(18.4, 226.8)
const TOLERANCE := 0.001


func test_wrapping_a_node_out_of_the_tree_on_the_flat_sites_keeps_its_position() -> void:
	# Arrange
	var node: Node3D = auto_free(Node3D.new())
	node.position = LOCAL
	# Act
	SiteFrame.flat().wrap(node)
	# Assert
	assert_vector(node.position).is_equal_approx(LOCAL, Vector3.ONE * TOLERANCE)
	assert_vector(SiteFrame.local_position(node)).is_equal_approx(LOCAL, Vector3.ONE * TOLERANCE)


func test_wrapping_a_node_out_of_the_tree_on_the_planet_places_it_where_its_local_position_wraps_to() -> void:
	# Arrange
	var frame := SiteFrame.on_sphere(AT.x, AT.y, PLANET_RADIUS, LIFT)
	var node: Node3D = auto_free(Node3D.new())
	node.position = LOCAL
	# Act
	frame.wrap(node)
	# Assert
	assert_vector(node.position).is_equal_approx(frame.to_world(LOCAL), Vector3.ONE * TOLERANCE)
	assert_vector(SiteFrame.local_position(node)).is_equal_approx(LOCAL, Vector3.ONE * TOLERANCE)
