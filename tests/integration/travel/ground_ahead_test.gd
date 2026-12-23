extends GdUnitTestSuite
## Working a site's ground out ahead of a first landing: it is the same ground the landing would have made, the site
## counts as prepared once it is there, and sites that need none are prepared at once.

const TUNING_PATH := "res://src/data/tuning.json"
const PRESET := "polar"
const SITE_ID := "small"
const SEED := 44
## Half the side of the small ground, in metres: two tiles each way.
const HALF := 48.0
const WAIT_MSEC := 60000

var _tuning: Dictionary


func before_test() -> void:
	BakeCache.enabled = false
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func after_test() -> void:
	BakeCache.enabled = true


# A preset with a small piece of the polar site's ground, steep wall and all.
func _preset() -> Dictionary:
	var ground: Dictionary = (_tuning["travel"]["presets"][PRESET]["terrain"] as Dictionary).duplicate(true)
	ground["half"] = HALF
	ground["edge_z"] = 20.0
	ground["landing_flat"] = 2.0
	ground["landing_blend"] = 2.0
	ground["backdrop_reach"] = HALF * 4.0
	ground["backdrop_per_side"] = 8
	ground["backdrop_rings"] = 4
	return {"seed": SEED, "world": _tuning["world"], "terrain": ground, "landing": Vector2.ZERO}


func _sites() -> SiteManager:
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var home: SiteWorld = auto_free(SiteWorld.new())
	home.site_id = "arcadia"
	root.add_child(home)
	var sites: SiteManager = auto_free(SiteManager.new())
	root.add_child(sites)
	sites.setup(home, root, null, _tuning["travel"])
	sites.add_preset(SITE_ID, _preset())
	return sites


# The points of every mesh under `parent`, in order.
func _points(parent: Node3D) -> Array:
	return parent.get_children().map(func(part: MeshInstance3D) -> PackedVector3Array:
		return part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])


func test_ground_made_ahead_is_the_ground_made_at_once() -> void:
	# Arrange
	var at_once := SiteWorld.ground_of(_preset(), SITE_ID)
	var ahead := SiteWorld.ground_of(_preset(), SITE_ID)
	var first: Node3D = auto_free(Node3D.new())
	var second: Node3D = auto_free(Node3D.new())

	# Act
	at_once.add_ground(first, null)
	ahead.prepare_ground()
	while not ahead.ground_ready():
		OS.delay_msec(5)
	ahead.add_ground(second, null)

	# Assert
	assert_int(first.get_child_count()).is_greater(0)
	assert_bool(_points(first) == _points(second)).is_true()
	assert_bool(at_once.backdrop == ahead.backdrop).is_true()
	assert_bool(at_once.backdrop == at_once.backdrop_arrays()).is_true()


func test_an_unvisited_site_is_prepared_once_its_ground_is_there() -> void:
	# Arrange
	var sites := _sites()
	var until := Time.get_ticks_msec() + WAIT_MSEC

	# Act
	sites.prepare(SITE_ID)
	var at_first := sites.is_prepared(SITE_ID)
	while not sites.is_prepared(SITE_ID) and Time.get_ticks_msec() < until:
		await get_tree().process_frame

	# Assert
	assert_bool(at_first).is_false()
	assert_bool(sites.is_prepared(SITE_ID)).is_true()


func test_a_site_already_there_needs_no_preparing() -> void:
	# Arrange
	var sites := _sites()

	# Act
	sites.prepare("arcadia")

	# Assert
	assert_bool(sites.is_prepared("arcadia")).is_true()


func test_leaving_the_game_while_ground_is_being_made_waits_for_it() -> void:
	# Arrange
	var sites := _sites()

	# Act
	sites.prepare(SITE_ID)
	var ground := sites._ahead
	sites.get_parent().remove_child(sites)

	# Assert
	assert_bool(ground.ground_ready()).is_true()
