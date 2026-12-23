extends GdUnitTestSuite
## Home on the spherical Mars: its ground comes from its own generator at wrapped points and fades into the real
## ground, and everything it owns stands on that ground, upright, at the same local positions as on the flat crater.
## Values come from design/gdd/walkable-planet.md (rules 3–5, 13), docs/architecture/adr-0002-spherical-world.md
## (decisions 2, 3, 5) and story 054.

const TUNING_PATH := "res://src/data/tuning.json"
const CRATER_SCENE := "res://src/world/crater.tscn"
## Seed-7 resource nodes in home's local map (Erebus, then Phlegra), as the flat crater has always placed them.
const SEED_7_NODES: Array[Vector2] = [Vector2(55.94, -266.68), Vector2(59.43, -223.31), Vector2(16.03, -296.00),
	Vector2(-191.11, 51.29), Vector2(-259.30, -21.73)]
const POSITION_TOLERANCE := 0.01
const GROUND_TOLERANCE := 0.05
const UPRIGHT_TOLERANCE_DEG := 0.5
const MAX_SLOPE := 0.917
const WALK_STEP := 0.5
const DIRECTIONS := 8

var _tuning: Dictionary


func before() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func _home() -> Vector2:
	for site: Dictionary in _tuning["travel"]["sites"]:
		if site["id"] == _tuning["travel"]["home_site"]:
			return Vector2(float(site["lat"]), float(site["lon"]))
	return Vector2.ZERO


## Home's ground on the planet without the rest of the game: its terrain, frame and the planet ground.
func _home_ground() -> Dictionary:
	var cfg: Dictionary = _tuning["planet"]
	var terrain := Terrain.new(_tuning["world"])
	terrain.edge_rise = false
	var ground := PlanetGround.from_config(cfg)
	var home := _home()
	var lift := ground.real_height(PlanetFrame.dir(home.x, home.y)) - terrain.height_at(0.0, 0.0)
	var frame := SiteFrame.on_sphere(home.x, home.y, float(cfg["radius"]), lift)
	ground.add_site(frame, terrain, terrain.play_radius(), float(cfg["blend"]), int(cfg["home_extra_levels"]))
	return {"terrain": terrain, "ground": ground, "frame": frame}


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


func test_inside_home_the_ground_is_homes_own_raised_by_the_frame_lift() -> void:
	# Arrange
	var home := _home_ground()
	var frame: SiteFrame = home["frame"]
	var terrain: Terrain = home["terrain"]
	var ground: PlanetGround = home["ground"]
	var worst := 0.0
	# Act
	for at: Vector2 in [Vector2(0, 0), Vector2(40, -30), Vector2(-120, 85), Vector2(200, 150), Vector2(-50, -300)]:
		var world := frame.to_world(Vector3(at.x, 0.0, at.y))
		worst = maxf(worst, absf(ground.height(world) - (terrain.height_at(at.x, at.y) + frame.lift)))
	# Assert
	assert_float(worst).is_less(0.001)


func test_home_fades_into_the_real_ground_with_no_step_steeper_than_0_917_in_eight_directions() -> void:
	# Arrange
	var home := _home_ground()
	var frame: SiteFrame = home["frame"]
	var terrain: Terrain = home["terrain"]
	var ground: PlanetGround = home["ground"]
	var from := terrain.play_radius()
	var to := from + float(_tuning["planet"]["blend"]) + 50.0
	var steepest := 0.0
	# Act
	for k in DIRECTIONS:
		var dir := Vector2.from_angle(TAU * k / DIRECTIONS)
		var last := ground.height(frame.to_world(Vector3(dir.x * from, 0.0, dir.y * from)))
		var s := from + WALK_STEP
		while s <= to:
			var h := ground.height(frame.to_world(Vector3(dir.x * s, 0.0, dir.y * s)))
			steepest = maxf(steepest, absf(h - last) / WALK_STEP)
			last = h
			s += WALK_STEP
	# Assert
	assert_float(steepest).is_less_equal(MAX_SLOPE)


func test_past_the_blend_the_ground_is_the_real_ground() -> void:
	# Arrange
	var home := _home_ground()
	var frame: SiteFrame = home["frame"]
	var terrain: Terrain = home["terrain"]
	var ground: PlanetGround = home["ground"]
	var s := terrain.play_radius() + float(_tuning["planet"]["blend"]) + 1.0
	# Act
	var world := frame.to_world(Vector3(s, 0.0, 0.0))
	# Assert
	assert_float(ground.height(world)).is_equal(ground.real_height(world))


func test_home_resource_nodes_keep_their_seed_7_local_positions_on_the_planet() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var found: Array[Vector2] = []
	# Act
	for node in crater.get_node("SiteWorld").get_children():
		if node is ResourceNode:
			found.append(SiteFrame.feet_of(node))
	# Assert
	for want in SEED_7_NODES:
		var near := found.any(func(at: Vector2) -> bool: return at.distance_to(want) < POSITION_TOLERANCE)
		assert_bool(near).override_failure_message("no node at %s; found %s" % [want, found]).is_true()
	await _free(crater)


func test_every_home_object_stands_on_the_planet_ground_upright() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var site: SiteWorld = crater.get_node("SiteWorld")
	var ground: PlanetGround = crater.get_node("PlanetView").tiles._ground
	var radius := float(_tuning["planet"]["radius"])
	var checked := 0
	# Act / Assert
	for node in site.get_children():
		if not (node is Deposit or node is ResourceNode or node is DropPod):
			continue
		var local := SiteFrame.local_position(node)
		var p: Vector3 = node.global_position
		var flat_offset := local.y - site.terrain.height_at(local.x, local.z)
		var sphere_offset := p.length() - radius - ground.height(p)
		assert_float(absf(sphere_offset - flat_offset)).override_failure_message("%s off the ground by %.3f m" % [
			node.name, sphere_offset - flat_offset]).is_less(GROUND_TOLERANCE)
		var tilt := rad_to_deg(node.global_basis.y.normalized().angle_to(p.normalized()))
		assert_float(tilt).override_failure_message("%s tilted %.2f°" % [node.name, tilt]).is_less(UPRIGHT_TOLERANCE_DEG)
		checked += 1
	assert_int(checked).is_greater(20)
	await _free(crater)


func test_on_the_planet_home_builds_no_ground_mesh_and_no_edge_rise() -> void:
	# Arrange / Act
	var crater := _crater_on_planet()
	var site: SiteWorld = crater.get_node("SiteWorld")
	# The lake's surface is the one mesh that stands there by itself.
	var meshes := site.get_children().filter(func(n: Node) -> bool:
		return n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh and n != crater._water)
	# Assert
	assert_int(meshes.size()).is_equal(0)
	assert_bool(site.terrain.edge_rise).is_false()
	await _free(crater)
