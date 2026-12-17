extends GdUnitTestSuite
## Sites run by distance on the spherical Mars: all five sites stay in the tree, a site runs only while the player is
## within `planet.active_radius` of it (settling its away time when it starts again), the nearest site becomes current
## past `planet.switch_margin`, deposit and node queries ask a site, and a new unit wakes at the nearest wake point at
## any site.
## Values come from docs/architecture/adr-0002-spherical-world.md (decision 8) and story 059.

const TUNING_PATH := "res://src/data/tuning.json"
const CRATER_SCENE := "res://src/world/crater.tscn"
const SITE_COUNT := 5
const SETTLE_FRAMES := 3
## Seconds of play the idle and terraform checks watch.
const WATCH_SECONDS := 1.5
const PROBE_SECONDS := 0.05
const POWER_SPOT := Vector2(30.0, 30.0)
const O2GEN_SPOT := Vector2(40.0, 30.0)
const SHELTER_SPOT := Vector2(-40.0, 40.0)

var _tuning: Dictionary


func before() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func _crater_on_planet() -> Node3D:
	Title.next_load = Title.Load.PLAY
	PlanetView.force_planet = true
	var crater: Node3D = (load(CRATER_SCENE) as PackedScene).instantiate()
	add_child(crater)
	return crater


func _free(crater: Node3D) -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	crater.queue_free()
	await get_tree().process_frame


func _sites(crater: Node3D) -> SiteManager:
	return crater._sites


func _site(crater: Node3D, id: String) -> SiteWorld:
	for site in _sites(crater).all():
		if site.site_id == id:
			return site
	return null


## Stands the player on the ground `offset` m east of `id`'s landing zone and lets the sites follow.
func _stand_at(crater: Node3D, id: String, offset: float = 0.0) -> void:
	var site := _site(crater, id)
	var player: Player = crater.get_node("Player")
	player.place_on_planet(site.frame.to_world(Vector3(offset, 0.0, 0.0)), 0.0, 0.0)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame


func _running(site: SiteWorld) -> bool:
	return site.process_mode != Node.PROCESS_MODE_DISABLED


func _wait_seconds(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func test_all_five_sites_are_in_the_tree_and_only_home_runs_at_the_start() -> void:
	# Arrange
	var crater := _crater_on_planet()
	# Act
	await get_tree().process_frame
	# Assert
	var sites := _sites(crater).all()
	assert_int(sites.size()).is_equal(SITE_COUNT)
	for site in sites:
		assert_bool(site.is_inside_tree()).is_true()
		var home := site.site_id == _sites(crater).home_id()
		assert_bool(_running(site)).override_failure_message("%s running" % site.site_id).is_equal(home)
	await _free(crater)


func test_walking_to_a_site_starts_it_settles_it_and_makes_it_current() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var polar := _site(crater, "polar")
	var changed: Array[String] = []
	_sites(crater).site_changed.connect(func(site: SiteWorld) -> void: changed.append(site.site_id))
	# Act
	await _stand_at(crater, "polar")
	# Assert
	assert_bool(_running(polar)).is_true()
	assert_float(polar.left_at).is_equal(-1.0)
	assert_str(_sites(crater).current().site_id).is_equal("polar")
	assert_bool(_running(_site(crater, _sites(crater).home_id()))).is_false()
	assert_array(changed).contains(["polar"])
	var player: Player = crater.get_node("Player")
	assert_object(player.current_site).is_same(polar)
	assert_object(player.map_screen.site).is_same(polar)
	await _free(crater)


func test_the_current_site_changes_only_past_the_switch_margin() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var sites := _sites(crater)
	var home := _site(crater, sites.home_id())
	var polar := _site(crater, "polar")
	var margin := float(_tuning["planet"]["switch_margin"])
	var a := home.frame.to_world(Vector3.ZERO)
	var b := polar.frame.to_world(Vector3.ZERO)
	var half := a.slerp(b, 0.5)
	var step := (margin * 0.5) / sites.along(home, b)
	# Act
	sites.follow(a.slerp(b, 0.5 + step * 0.5))
	var within_margin := sites.current().site_id
	sites.follow(a.slerp(b, 0.5 + step * 1.5))
	var past_margin := sites.current().site_id
	# Assert
	assert_float(absf(sites.along(home, half) - sites.along(polar, half))).is_less(1.0)
	assert_str(within_margin).is_equal(home.site_id)
	assert_str(past_margin).is_equal("polar")
	await _free(crater)


func test_an_o2_generator_at_olympus_idles_while_the_player_is_at_jezero_and_terraform_still_rises() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var olympus := _site(crater, "olympus")
	await _stand_at(crater, "olympus")
	olympus.machines.add("power", POWER_SPOT.x, POWER_SPOT.y, 0)
	olympus.machines.add("o2gen", O2GEN_SPOT.x, O2GEN_SPOT.y, 0)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var probe := Timer.new()
	probe.wait_time = PROBE_SECONDS
	probe.autostart = true
	olympus.add_child(probe)
	var ticks: Array[int] = [0]
	probe.timeout.connect(func() -> void: ticks[0] += 1)
	# Act
	await _stand_at(crater, "jezero")
	var terraform: Terraform = crater._terraform
	var before := terraform.percent
	ticks[0] = 0
	await _wait_seconds(WATCH_SECONDS)
	# Assert
	assert_bool(_running(olympus)).is_false()
	assert_int(ticks[0]).is_equal(0)
	assert_float(terraform.percent).is_greater(before)
	await _free(crater)


func test_at_home_deposit_and_node_queries_count_nothing_from_another_site() -> void:
	# Arrange
	var crater := _crater_on_planet()
	await get_tree().process_frame
	var home := _site(crater, _sites(crater).home_id())
	var placement: Placement = home.get_children().filter(func(n: Node) -> bool: return n is Placement)[0]
	# Act
	var deposits := SiteWorld.group_in(home, crater, &"deposits")
	var nodes := ResourceNode.all_in(placement)
	var everywhere := get_tree().get_nodes_in_group(&"deposits")
	# Assert
	assert_int(deposits.size()).is_greater(0)
	assert_int(everywhere.size()).is_greater(deposits.size())
	for node in deposits:
		assert_object(SiteWorld.of(node)).is_same(home)
	for node in nodes:
		assert_object(SiteWorld.of(node)).is_same(home)
	assert_object((crater.get_node("Player") as Player).map_screen.site).is_same(home)
	await _free(crater)


func test_a_new_unit_wakes_at_the_nearest_wake_point_at_any_site() -> void:
	# Arrange
	var crater := _crater_on_planet()
	await get_tree().process_frame
	var valles := _site(crater, "valles")
	var shelter := String(_tuning["shelter"]["recipe"])
	valles.machines.add(shelter, SHELTER_SPOT.x, SHELTER_SPOT.y, 0)
	var home := _site(crater, _sites(crater).home_id())
	# Act
	var near_valles: Vector2 = crater._wake_on_planet(valles.frame.to_world(Vector3(60.0, 0.0, 0.0)))
	var current_after_valles := _sites(crater).current().site_id
	var near_home: Vector2 = crater._wake_on_planet(home.frame.to_world(Vector3(20.0, 0.0, 20.0)))
	var current_after_home := _sites(crater).current().site_id
	# Assert
	assert_vector(near_valles).is_equal(SHELTER_SPOT)
	assert_str(current_after_valles).is_equal("valles")
	assert_bool(near_home.is_finite()).is_false()
	assert_str(current_after_home).is_equal(home.site_id)
	await _free(crater)
