extends GdUnitTestSuite
## The spherical Mars in the scene tree: ground tiles built from their keys, collision only on the finest tiles and not
## while flying, and the player's body walking on the radial up without ever falling under the ground.
## Values come from design/gdd/walkable-planet.md (rules 1, 2, 9), docs/architecture/adr-0002-spherical-world.md
## (decisions 4, 6), story 053 and src/data/mars_color_4ppd.md.

const TUNING_PATH := "res://src/data/tuning.json"
const HOME := Vector2(47.0, 176.0)
## The dark Syrtis Major plateau, well inside one biome box and away from every site.
const SYRTIS_MAJOR := Vector2(8.375, 69.375)
## Places the scripted walk visits: both poles, the far side from home and the Tharsis bulge.
const WALK_SPOTS: Array[Vector2] = [Vector2(89.5, 0.0), Vector2(-89.5, 0.0), Vector2(-47.0, 356.0), Vector2(0.0, 245.0)]
const WALK_SECONDS := 3.0
const WALK_SPEED := 5.0
const BODY_RADIUS := 0.4
const BODY_HEIGHT := 1.8
const GRAVITY := 3.71
## Tile building runs on worker threads, so a busy machine takes longer; collision must arrive within this.
const MAX_WAIT_MSEC := 30000
## How far below the walk speed the distance covered may fall (turning out of the way of rocks, accelerating).
const WALK_SHORTFALL := 0.5

var _cfg: Dictionary
var _ground: PlanetGround


func before() -> void:
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	_cfg = tuning["planet"]
	_ground = PlanetGround.from_config(_cfg)


func _world(at: Vector3) -> Dictionary:
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.global_position = at
	var tiles := PlanetTiles.new()
	root.add_child(tiles)
	tiles.setup(_ground, _cfg)
	tiles.camera = camera
	return {"root": root, "camera": camera, "tiles": tiles}


func _wait_for_ground(tiles: PlanetTiles, at: Vector3) -> bool:
	var until := Time.get_ticks_msec() + MAX_WAIT_MSEC
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if tiles.has_ground_body(at):
			await get_tree().physics_frame
			return true
	return false


func _body(root: Node3D) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	root.add_child(body)
	return body


func test_a_tile_built_twice_from_its_key_is_the_same() -> void:
	# Arrange
	var key := Vector4i(2, 5, 7, 11)
	# Act
	var a := PlanetTiles.build_tile(_ground, key, _cfg)
	var b := PlanetTiles.build_tile(_ground, key, _cfg)
	# Assert
	assert_bool(a["vertices"] == b["vertices"]).is_true()
	assert_bool(a["colors"] == b["colors"]).is_true()
	assert_int(a["vertices"].size()).is_greater(0)


func test_only_the_finest_tiles_carry_collision_faces() -> void:
	# Arrange
	var finest := int(_cfg["max_level"])
	# Act
	var coarse := PlanetTiles.build_tile(_ground, Vector4i(0, finest - 1, 3, 3), _cfg)
	var fine := PlanetTiles.build_tile(_ground, Vector4i(0, finest, 6, 6), _cfg)
	# Assert
	assert_int(coarse["faces"].size()).is_equal(0)
	assert_int(fine["faces"].size()).is_equal(int(_cfg["tile_grid"]) * int(_cfg["tile_grid"]) * 6)


func test_ground_colour_is_the_real_mars_colour_darkened_on_slopes() -> void:
	# Arrange
	var at := PlanetFrame.dir(SYRTIS_MAJOR.x, SYRTIS_MAJOR.y)
	# Act
	var flat := PlanetTiles.ground_color(_ground, at, 0.0, 1.0, _cfg)
	var steep := PlanetTiles.ground_color(_ground, at, 0.0, 0.6, _cfg)
	# Assert
	assert_bool(flat.is_equal_approx(_ground.color_at(at))).is_true()
	assert_float(steep.get_luminance()).is_less(flat.get_luminance())


func test_tiles_under_the_camera_get_collision_when_walking() -> void:
	# Arrange
	var at := PlanetFrame.dir(HOME.x, HOME.y) * (float(_cfg["radius"]) + 2.0)
	var world := _world(at)
	# Act
	var ready: bool = await _wait_for_ground(world["tiles"], at)
	# Assert
	assert_bool(ready).is_true()


func test_no_collision_is_built_while_flying() -> void:
	# Arrange
	var at := PlanetFrame.dir(HOME.x, HOME.y) * (float(_cfg["radius"]) + 2.0)
	var world := _world(at)
	var tiles: PlanetTiles = world["tiles"]
	tiles.flying = true
	# Act
	for i in 120:
		await get_tree().process_frame
	# Assert
	assert_int(tiles.stats["built"]).is_greater(30)
	assert_bool(tiles.has_ground_body(at)).is_false()


func test_the_body_walks_at_full_speed_at_both_poles_the_far_side_and_tharsis_without_a_rescue() -> void:
	for spot in WALK_SPOTS:
		# Arrange
		var d := PlanetFrame.dir(spot.x, spot.y)
		var at := d * (float(_cfg["radius"]) + _ground.height(d) + 1.0)
		var world := _world(at)
		var ready: bool = await _wait_for_ground(world["tiles"], at)
		assert_bool(ready).override_failure_message("no ground at %s" % spot).is_true()
		var body := _body(world["root"])
		var walker := PlanetWalker.new(_ground, _cfg)
		var heading := PlanetFrame.east_of(spot.y) if absf(spot.x) < 89.0 else Vector3.RIGHT.slide(d).normalized()
		walker.enter(body, d, heading, BODY_RADIUS, BODY_HEIGHT)
		var start := body.global_position
		var dt := 1.0 / Engine.physics_ticks_per_second
		# Act
		for i in int(WALK_SECONDS * Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			walker.step(body, dt, Vector2(0.0, -1.0), WALK_SPEED, 40.0, GRAVITY, 0.0, 0.0)
			world["camera"].global_position = body.global_position
		# Assert
		var walked := PlanetFrame.ground_distance(start.normalized(), body.global_position.normalized(),
			float(_cfg["radius"]))
		assert_int(walker.rescues).override_failure_message("rescued at %s" % spot).is_equal(0)
		assert_bool(walker.grounded).override_failure_message("not standing at %s" % spot).is_true()
		assert_float(walked).override_failure_message("walked %.1f m at %s" % [walked, spot]) \
			.is_greater(WALK_SPEED * WALK_SECONDS * WALK_SHORTFALL)
		world["root"].queue_free()
		await get_tree().process_frame


func test_the_body_waits_on_the_ground_until_its_collision_exists() -> void:
	# Arrange
	var d := PlanetFrame.dir(HOME.x, HOME.y)
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	var body := _body(root)
	var walker := PlanetWalker.new(_ground, _cfg)
	walker.ground_ready = func(_at: Vector3) -> bool: return false
	walker.enter(body, d, PlanetFrame.east_of(HOME.y), BODY_RADIUS, BODY_HEIGHT)
	# Act
	for i in 30:
		await get_tree().physics_frame
		walker.step(body, 1.0 / Engine.physics_ticks_per_second, Vector2(0.0, -1.0), WALK_SPEED, 40.0, GRAVITY, 0.0,
			0.0)
	# Assert
	assert_int(walker.rescues).is_equal(0)
	assert_float(walker.altitude(body)).is_equal_approx(float(_cfg["walk_clearance"]), 0.01)
	assert_float(PlanetFrame.ground_distance(d, body.global_position.normalized(), float(_cfg["radius"]))).is_less(0.01)


func test_a_body_under_the_ground_is_lifted_back_above_it() -> void:
	# Arrange
	var d := PlanetFrame.dir(HOME.x, HOME.y)
	var at := d * (float(_cfg["radius"]) + _ground.height(d) + 1.0)
	var world := _world(at)
	await _wait_for_ground(world["tiles"], at)
	var body := _body(world["root"])
	var walker := PlanetWalker.new(_ground, _cfg)
	walker.enter(body, d, PlanetFrame.east_of(HOME.y), BODY_RADIUS, BODY_HEIGHT)
	body.global_position = d * (float(_cfg["radius"]) + _ground.height(d) - 5.0)
	# Act
	await get_tree().physics_frame
	walker.step(body, 1.0 / Engine.physics_ticks_per_second, Vector2.ZERO, WALK_SPEED, 40.0, GRAVITY, 0.0, 0.0)
	# Assert
	assert_int(walker.rescues).is_equal(1)
	assert_float(walker.altitude(body)).is_greater(0.0)
