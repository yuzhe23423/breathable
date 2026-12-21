extends GdUnitTestSuite
## Seeing the planet from space: above the atmosphere the planet shows against black, so the site's fog no longer
## tints the sky and no fog hangs round the camera; back on the ground the site's volumetric fog returns.
## Values come from docs/architecture/adr-0002-spherical-world.md (decision 10: "the sky turns black above about
## 6 km") and the 2026-12-17 request to match the real planet view.

const CRATER_SCENE := "res://src/world/crater.tscn"
const VALLES := Vector2(-7.0, 290.0)
## Well above `planet.space_height` (metres over the ground).
const IN_SPACE_M := 11000.0
## Frames for the day/night and sky scripts to push their fog settings at least once.
const SETTLE_FRAMES := 30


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


# The environment the planet view is drawing with: the current site's.
func _drawn_env(crater: Node3D) -> Environment:
	return (crater._planet_view as PlanetView)._env


func _settle() -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame


func test_from_space_the_fog_tints_neither_the_sky_nor_the_view() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	# Act
	player.place_on_planet(PlanetFrame.dir(VALLES.x, VALLES.y), 0.0, -89.0, IN_SPACE_M)
	await _settle()
	# Assert
	var env := _drawn_env(crater)
	assert_float(env.fog_sky_affect).is_equal(0.0)
	assert_bool(env.volumetric_fog_enabled).is_false()
	await _free(crater)


func test_back_on_the_ground_the_volumetric_fog_returns() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	await _settle()
	var on_ground := _drawn_env(crater).volumetric_fog_enabled
	player.place_on_planet(PlanetFrame.dir(VALLES.x, VALLES.y), 0.0, -89.0, IN_SPACE_M)
	await _settle()
	# Act
	player.place_on_planet(PlanetFrame.dir(VALLES.x, VALLES.y), 0.0, 0.0)
	await _settle()
	# Assert
	var env := _drawn_env(crater)
	assert_bool(on_ground).is_true()
	assert_bool(env.volumetric_fog_enabled).is_true()
	assert_float(env.fog_sky_affect).is_equal(0.0)
	await _free(crater)
