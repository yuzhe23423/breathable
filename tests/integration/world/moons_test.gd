extends GdUnitTestSuite
## The two moons in the night sky at their real sizes: Phobos spans what it does seen from the surface of Mars, and
## Deimos, whose true size is under a pixel, shows as a point no bigger than a bright star.
## Values come from NASA's Phobos and Deimos fact sheets (Phobos 26 km long, 5,989 km above the surface at the
## zenith; Deimos 15 km long, 20,063 km above) and the 2026-12-17 request to match real Mars.

const CRATER_SCENE := "res://src/world/crater.tscn"
const SETTLE_FRAMES := 3
## Phobos's long axis seen from the surface at the zenith: 2 * atan(13 km / 5,989 km).
const PHOBOS_REAL_DEG := 0.25
## The moons' lumps make the drawn body up to this much longer or shorter than its configured span.
const LUMP_TOLERANCE := 0.3
## Deimos's true 0.04° is under a pixel; it is drawn as a point at most this wide.
const DEIMOS_MAX_DEG := 0.2


func _crater() -> Node3D:
	Title.next_load = Title.Load.PLAY
	var crater: Node3D = (load(CRATER_SCENE) as PackedScene).instantiate()
	add_child(crater)
	return crater


func _free(crater: Node3D) -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	crater.queue_free()
	await get_tree().process_frame


# Degrees the longest axis of moon `body` spans from the eye, `distance` metres away.
func _span_deg(body: MeshInstance3D, distance: float) -> float:
	var size := body.get_aabb().size * body.scale
	return rad_to_deg(2.0 * atan(maxf(size.x, maxf(size.y, size.z)) * 0.5 / distance))


func _moon(day_night: DayNight, moon_name: String) -> MeshInstance3D:
	for i in day_night._moon_cfgs.size():
		if day_night._moon_cfgs[i]["name"] == moon_name:
			return day_night._moons[i]
	return null


func test_phobos_spans_its_real_size_seen_from_the_surface() -> void:
	# Arrange
	var crater := _crater()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var day_night: DayNight = crater._day_night
	# Act
	var span := _span_deg(_moon(day_night, "Phobos"), float(day_night._cfg["moon_distance"]))
	# Assert
	assert_float(span).is_between(PHOBOS_REAL_DEG * (1.0 - LUMP_TOLERANCE), PHOBOS_REAL_DEG * (1.0 + LUMP_TOLERANCE))
	await _free(crater)


func test_deimos_shows_as_a_point_no_wider_than_a_bright_star() -> void:
	# Arrange
	var crater := _crater()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var day_night: DayNight = crater._day_night
	# Act
	var span := _span_deg(_moon(day_night, "Deimos"), float(day_night._cfg["moon_distance"]))
	# Assert
	assert_float(span).is_less_equal(DEIMOS_MAX_DEG)
	await _free(crater)
