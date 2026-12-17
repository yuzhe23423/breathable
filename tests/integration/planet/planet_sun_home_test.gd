extends GdUnitTestSuite
## Home on the spherical Mars under the planet's one sun: the light shines from where the sun really is, and night
## cold, solar output and the HUD clock follow the sun's height over where the player and the grid stand.
## Values come from docs/architecture/adr-0002-spherical-world.md (decision 7) and story 058.

const CRATER_SCENE := "res://src/world/crater.tscn"
const HOME_NOON := 0.5
const HOME_MIDNIGHT := 0.0
const SETTLE_FRAMES := 3
const DIRECTION_TOLERANCE_DEG := 0.5
const CLOCK_TOLERANCE := 0.002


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


## Sets home's clock to `time_of_day`, holds it there and lets the frames that follow it run.
func _at_time(crater: Node3D, time_of_day: float) -> DayNight:
	var day_night: DayNight = crater._day_night
	day_night.day_seconds = INF
	day_night.time_of_day = time_of_day
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	return day_night


func test_the_light_shines_from_the_planet_suns_direction() -> void:
	# Arrange
	var crater := _crater_on_planet()
	# Act
	var day_night := await _at_time(crater, HOME_NOON)
	# Assert
	var toward_sun := (crater._sun as DirectionalLight3D).global_basis.z
	var want := day_night.planet_sun.sun_dir(day_night.sol, day_night.time_of_day)
	assert_float(rad_to_deg(toward_sun.angle_to(want))).is_less(DIRECTION_TOLERANCE_DEG)
	await _free(crater)


func test_at_home_noon_there_is_no_night_cold_and_solar_runs() -> void:
	# Arrange
	var crater := _crater_on_planet()
	# Act
	var day_night := await _at_time(crater, HOME_NOON)
	# Assert
	assert_float(day_night._needs.night).is_less(0.01)
	assert_float((crater._power_grid as PowerGrid).sun_factor()).is_greater(0.5)
	assert_bool((crater.get_node("Player") as Player).hud.is_night).is_false()
	await _free(crater)


func test_at_home_midnight_night_cold_is_full_and_solar_stops() -> void:
	# Arrange
	var crater := _crater_on_planet()
	# Act
	var day_night := await _at_time(crater, HOME_MIDNIGHT)
	# Assert
	assert_float(day_night._needs.night).is_greater(0.99)
	assert_float((crater._power_grid as PowerGrid).sun_factor()).is_equal(0.0)
	assert_bool((crater.get_node("Player") as Player).hud.is_night).is_true()
	await _free(crater)


func test_the_hud_clock_shows_local_time_where_the_player_stands() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	# Act
	var day_night := await _at_time(crater, HOME_NOON)
	# Assert
	var want := day_night.planet_sun.local_time(player.get_camera().global_position, day_night.time_of_day)
	assert_float(player.hud.time_of_day).is_equal_approx(want, CLOCK_TOLERANCE)
	assert_float(player.hud.time_of_day).is_equal_approx(HOME_NOON, 0.01)
	await _free(crater)


func test_at_home_midnight_the_sun_still_lights_the_far_side_of_the_planet() -> void:
	# Arrange
	var crater := _crater_on_planet()
	# Act
	await _at_time(crater, HOME_MIDNIGHT)
	# Assert
	var sun: DirectionalLight3D = crater._sun
	assert_bool(sun.visible).is_true()
	assert_float(sun.light_energy).is_greater(0.0)
	await _free(crater)
