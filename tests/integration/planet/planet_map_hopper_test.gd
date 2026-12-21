extends GdUnitTestSuite
## The screens on the spherical Mars: the map knows the whole planet (its ground image in real Mars colour, fog cleared where the player
## has stood, the path walked) and shows it as a globe or a flat map; the HUD shows the biome underfoot and the local
## time; a hop costs the same fuel as on the flat sites and lands at the target's landing zone in the same world; walking
## into another site shows its map relief baked ahead, without stopping the game to bake it (story 061).
## Values come from docs/architecture/adr-0002-spherical-world.md (decisions 9, 10) and stories 060 and 061.

const TUNING_PATH := "res://src/data/tuning.json"
const CRATER_SCENE := "res://src/world/crater.tscn"
const SETTLE_FRAMES := 3
const PAD_SPOT := Vector2(60.0, -60.0)
const FULL_TANK := 200
const TARGET := "olympus"
## Seconds past the flight's own length to wait for the landing.
const FLIGHT_SLACK := 2.0
## How close the hopper and the player land to the target's landing spot (metres along the ground).
const LANDING_TOLERANCE := 15.0
const CLOCK_TOLERANCE := 0.01
## The far sites' reliefs bake on worker threads; a busy machine takes longer.
const BAKE_WAIT_MSEC := 60000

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


func _site(crater: Node3D, id: String) -> SiteWorld:
	for site in (crater._sites as SiteManager).all():
		if site.site_id == id:
			return site
	return null


func _lat_lon(id: String) -> Vector2:
	var at := Sites.find(_tuning["travel"]["sites"], id)
	return Vector2(float(at["lat"]), float(at["lon"]))


func _settle() -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func test_the_map_bakes_the_planet_and_clears_fog_where_the_player_has_stood() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var map: PlanetMap = player.map_screen.planet_map
	WorkerThreadPool.wait_for_task_completion(crater._map_bake_task)
	await _settle()
	var valles := _lat_lon("valles")
	var seen_before := map.seen(valles.x, valles.y)
	# Act
	player.place_on_planet(PlanetFrame.dir(valles.x, valles.y), 0.0, 0.0)
	await _settle()
	# Assert
	var pole := map.ground.get_pixelv(map.pixel_of(89.0, 0.0))
	var plains := map.ground.get_pixelv(map.pixel_of(_lat_lon("arcadia").x, _lat_lon("arcadia").y))
	assert_float(pole.get_luminance()).override_failure_message("pole cap not brighter than the plains") \
		.is_greater(plains.get_luminance())
	assert_float(plains.r).override_failure_message("plains not rust").is_greater(plains.b)
	assert_bool(map.seen(_lat_lon("arcadia").x, _lat_lon("arcadia").y)).is_true()
	assert_bool(seen_before).is_false()
	assert_bool(map.seen(valles.x, valles.y)).is_true()
	var last := map.path[map.path.size() - 1]
	assert_float(PlanetFrame.dir(last.x, last.y).angle_to(PlanetFrame.dir(valles.x, valles.y))).is_less(0.01)
	await _free(crater)


func test_walking_into_another_site_shows_its_relief_baked_ahead_without_baking_again() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var screen: MapScreen = player.map_screen
	var polar := _site(crater, "polar")
	var until := Time.get_ticks_msec() + BAKE_WAIT_MSEC
	while not screen._baking.is_empty() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	var baked: ImageTexture = screen._reliefs.get(polar.terrain)
	# Act
	player.place_on_planet(PlanetFrame.dir(_lat_lon("polar").x, _lat_lon("polar").y), 0.0, 0.0)
	await _settle()
	# Assert
	assert_str((crater._sites as SiteManager).current().site_id).is_equal("polar")
	assert_object(baked).override_failure_message("polar's relief was not baked ahead").is_not_null()
	assert_object(screen._terrain_texture).is_same(baked)
	await _free(crater)


func test_the_view_key_shows_the_globe_then_the_flat_map_then_the_site_map() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var screen: MapScreen = (crater.get_node("Player") as Player).map_screen
	screen.set_open(true)
	var shown: Array[bool] = []
	var views: Array[PlanetMapView.View] = []
	var press := InputEventKey.new()
	press.pressed = true
	press.physical_keycode = OS.find_keycode_from_string(String(_tuning["map"]["planet"]["view_key"]))
	# Act
	for i in 3:
		screen._unhandled_input(press)
		views.append(screen.planet_view.view)
		shown.append(screen.planet_view.visible)
	# Assert
	assert_array(views).is_equal([PlanetMapView.View.GLOBE, PlanetMapView.View.FLAT, PlanetMapView.View.SITE])
	assert_array(shown).is_equal([true, true, false])
	screen.set_open(false)
	await _free(crater)


func test_the_hud_shows_the_biome_underfoot_and_the_local_time() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var labels: Dictionary = _tuning["planet"]["biome_labels"]
	await _settle()
	var at_home := player.hud.biome_line
	# Act
	player.place_on_planet(PlanetFrame.dir(_lat_lon("polar").x, _lat_lon("polar").y), 0.0, 0.0)
	await _settle()
	# Assert
	var day_night: DayNight = crater._day_night
	assert_str(at_home).is_equal(String(labels["dust_plains"]))
	assert_str(player.hud.biome_line).is_equal(String(labels["polar_ice"]))
	var local := day_night.planet_sun.local_time(player.get_camera().global_position, day_night.time_of_day)
	assert_float(player.hud.time_of_day).is_equal_approx(local, CLOCK_TOLERANCE)
	await _free(crater)


func test_a_hop_costs_the_same_fuel_and_lands_at_the_targets_landing_zone_on_the_planet() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var travel: Dictionary = _tuning["travel"]
	player.machines.add(String(travel["pad_recipe"]), PAD_SPOT.x, PAD_SPOT.y, 0)
	var hopper: Dictionary = player.machines.add(String(travel["hopper_recipe"]), PAD_SPOT.x, PAD_SPOT.y, 0)
	hopper["tank"] = FULL_TANK
	await _settle()
	var globe: GlobeScreen = crater._globe
	crater._debug_globe(player, TARGET)
	var fuel := int(globe.plan_for(Sites.find(travel["sites"], TARGET))["fuel"])
	var here := Sites.find(travel["sites"], travel["home_site"])
	var want_fuel := Sites.hop_fuel(Sites.distance_km(here, Sites.find(travel["sites"], TARGET),
		float(travel["mars_radius_km"])), int(travel["base_fuel"]), float(travel["km_per_fuel"]))
	# Act
	assert_bool(globe.confirm()).is_true()
	await _wait_seconds(float(travel["flight_seconds"]) + FLIGHT_SLACK)
	# Assert
	var sites: SiteManager = crater._sites
	var target := _site(crater, TARGET)
	assert_int(fuel).is_equal(want_fuel)
	assert_int(Hopper.tank_of(hopper)).is_equal(FULL_TANK - want_fuel)
	assert_str(sites.current().site_id).is_equal(TARGET)
	assert_bool(target.machines.list.has(hopper)).is_true()
	assert_bool(player.machines.list.has(hopper)).is_true()
	var landed := target.frame.to_world(Vector3(float(hopper["x"]), 0.0, float(hopper["z"])))
	var zone := target.frame.to_world(Vector3(target.landing_zone.x, 0.0, target.landing_zone.y))
	assert_float(landed.angle_to(zone) * float(_tuning["planet"]["radius"])).is_less(LANDING_TOLERANCE)
	assert_float(player.global_position.angle_to(zone) * float(_tuning["planet"]["radius"])).is_less(LANDING_TOLERANCE)
	await _free(crater)
