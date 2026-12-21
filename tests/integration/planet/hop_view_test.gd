extends GdUnitTestSuite
## The hop's coast on the spherical Mars is seen in 3D: a camera rides with a copy of the hopper along the great circle,
## high enough at mid-flight that the planet shows as a globe below, while the hopper on the pad is hidden; after the
## landing the player's own camera and visor are back.
## Values come from design/gdd/mars-travel.md (rule 11), docs/architecture/adr-0002-spherical-world.md (decision 10)
## and the 2026-12-17 request to see the real planet and the hopper in flight.

const TUNING_PATH := "res://src/data/tuning.json"
const CRATER_SCENE := "res://src/world/crater.tscn"
const PAD_SPOT := Vector2(60.0, -60.0)
const FULL_TANK := 200
const TARGET := "olympus"
## How much of the peak height the camera must have reached at mid-flight.
const PEAK_SHARE := 0.8
## Seconds past the flight's own length to wait for the landing.
const FLIGHT_SLACK := 1.0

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


func _wait_seconds(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _hop(crater: Node3D) -> Player:
	var player: Player = crater.get_node("Player")
	var travel: Dictionary = _tuning["travel"]
	player.machines.add(String(travel["pad_recipe"]), PAD_SPOT.x, PAD_SPOT.y, 0)
	var hopper: Dictionary = player.machines.add(String(travel["hopper_recipe"]), PAD_SPOT.x, PAD_SPOT.y, 0)
	hopper["tank"] = FULL_TANK
	return player


# The real hopper's machine nodes standing in the current site.
func _pad_hoppers(crater: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node: Node in (crater._sites as SiteManager).current().find_children("*", "Machine", true, false):
		if (node as Machine).entry["id"] == _tuning["travel"]["hopper_recipe"]:
			out.append(node as Node3D)
	return out


func test_mid_flight_a_camera_rides_high_over_the_planet_with_the_hopper_in_view() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player := _hop(crater)
	for i in 3:
		await get_tree().process_frame
	var travel: Dictionary = _tuning["travel"]
	var radius := float(_tuning["planet"]["radius"])
	var ground: PlanetGround = crater.get_node("PlanetView").tiles._ground
	crater._debug_globe(player, TARGET)
	# Act
	assert_bool(crater._globe.confirm()).is_true()
	await _wait_seconds(float(travel["flight_seconds"]) * 0.5)
	# Assert
	var camera := get_viewport().get_camera_3d()
	var at := camera.global_position
	assert_object(camera).is_not_same(player.get_camera())
	assert_float(at.length() - radius - ground.height(at)).is_greater(float(travel["hop_view_peak_m"]) * PEAK_SHARE)
	var model: Node3D = crater._hop_view.model
	assert_bool(model.is_visible_in_tree()).is_true()
	assert_float(at.distance_to(model.global_position)).is_less_equal(float(travel["hop_view_far_m"]) + 1.0)
	assert_bool(camera.is_position_behind(model.global_position)).is_false()
	for node in _pad_hoppers(crater):
		assert_bool(node.is_visible_in_tree()).is_false()
	await _free(crater)


func test_after_the_landing_the_players_camera_and_visor_are_back() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player := _hop(crater)
	for i in 3:
		await get_tree().process_frame
	crater._debug_globe(player, TARGET)
	# Act
	assert_bool(crater._globe.confirm()).is_true()
	await _wait_seconds(float(_tuning["travel"]["flight_seconds"]) + FLIGHT_SLACK)
	# Assert
	assert_object(get_viewport().get_camera_3d()).is_same(player.get_camera())
	assert_bool(player.hud.is_visible_in_tree()).is_true()
	assert_bool(crater._hop_view.model.is_visible_in_tree()).is_false()
	await _free(crater)
