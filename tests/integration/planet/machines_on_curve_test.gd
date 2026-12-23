extends GdUnitTestSuite
## Machines and effects on the spherical Mars: machines, storage, poles, plants and dropped stacks stand upright on
## the ground through home's frame, ranges keep their values in the local map (and nothing is within reach from high
## above), and storms and particles fall along the local up.
## Values come from docs/architecture/adr-0002-spherical-world.md (decision 5) and story 056.

const TUNING_PATH := "res://src/data/tuning.json"
const CRATER_SCENE := "res://src/world/crater.tscn"
const GROUND_TOLERANCE := 0.05
const UPRIGHT_TOLERANCE_DEG := 0.5
## Machines spread round home, clear of the pod, the basin and the regions.
const MACHINE_SPOTS := {"o2gen": Vector2(40.0, 80.0), "crate": Vector2(-60.0, 120.0), "pole": Vector2(150.0, 90.0),
	"power": Vector2(170.0, 140.0), "seeder": Vector2(-140.0, 160.0)}
const CRATE_SPOT := Vector2(100.0, 100.0)
## Where `--place` puts a machine before the planet starts.
const START_SPOT := Vector2(120.0, 100.0)
const FACE_EAST_DEG := 270.0
const SAMPLES_PER_KIND := 40
## Metres over the pod the player flies (free flight) to find nothing within reach.
const FLY_HEIGHT := 60.0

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


func test_machines_placed_at_start_on_the_planet_stand_on_the_ground_where_placed() -> void:
	# Arrange
	Title.next_args = PackedStringArray(["--planet", "--place=solar:%s:%s" % [START_SPOT.x, START_SPOT.y]])
	var crater := _crater_on_planet()
	await get_tree().process_frame
	var placement: Node = crater._placement
	# Act
	var machine: Machine = _child_of(placement, Machine)
	# Assert
	var local := SiteFrame.local_position(machine)
	assert_vector(Vector2(local.x, local.z)).is_equal_approx(START_SPOT, Vector2.ONE * GROUND_TOLERANCE)
	assert_float(absf(_off_ground(crater, machine.global_position, local))).is_less(GROUND_TOLERANCE)
	await _free(crater)


func _site(crater: Node3D) -> SiteWorld:
	return crater.get_node("SiteWorld")


func _child_of(parent: Node, type: Variant) -> Node:
	for child in parent.get_children():
		if is_instance_of(child, type):
			return child
	return null


## How far world point `p` stands off the planet ground beyond where local point `local` stands off home's ground.
func _off_ground(crater: Node3D, p: Vector3, local: Vector3) -> float:
	var site := _site(crater)
	var ground: PlanetGround = crater.get_node("PlanetView").tiles._ground
	return p.length() - float(_tuning["planet"]["radius"]) - ground.height(p) \
		- (local.y - site.terrain.height_at(local.x, local.z))


func _tilt(basis: Basis, p: Vector3) -> float:
	return rad_to_deg(basis.y.normalized().angle_to(p.normalized()))


func test_machines_storage_poles_and_plants_stand_upright_on_the_ground() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var placement: Placement = _child_of(_site(crater), Placement)
	# Act
	for id: String in MACHINE_SPOTS:
		player.machines.add(id, MACHINE_SPOTS[id].x, MACHINE_SPOTS[id].y, 0)
	await get_tree().process_frame
	# Assert
	var checked := 0
	for node in placement.get_children():
		if node is Machine:
			var p: Vector3 = node.global_position
			assert_float(absf(_off_ground(crater, p, SiteFrame.local_position(node)))) \
				.override_failure_message("%s off the ground" % node.entry["id"]).is_less(GROUND_TOLERANCE)
			assert_float(_tilt(node.global_basis, p)).override_failure_message("%s tilted" % node.entry["id"]) \
				.is_less(UPRIGHT_TOLERANCE_DEG)
			checked += 1
	assert_int(checked).is_equal(MACHINE_SPOTS.size())
	await _free(crater)


func test_machine_particles_fall_along_the_local_up() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var placement: Placement = _child_of(_site(crater), Placement)
	# Act
	player.machines.add("seeder", MACHINE_SPOTS["seeder"].x, MACHINE_SPOTS["seeder"].y, 0)
	await get_tree().process_frame
	# Assert
	var falling := 0
	for machine in placement.get_children().filter(func(n: Node) -> bool: return n is Machine):
		for node in machine.find_children("*", "CPUParticles3D", true, false):
			var particles := node as CPUParticles3D
			var local_g: Vector3 = particles.get_meta(&"local_gravity", Vector3.ZERO)
			if local_g.y >= 0.0:
				continue
			var frame := _site(crater).frame
			var want := frame.basis_at(SiteFrame.local_position(machine)) * local_g
			assert_vector(particles.gravity).is_equal_approx(want, Vector3.ONE * 0.001)
			assert_float(particles.gravity.normalized().dot(-(machine as Node3D).global_position.normalized())) \
				.is_greater(0.9)
			falling += 1
	assert_int(falling).is_greater(0)
	await _free(crater)


func test_grown_plants_stand_upright_on_the_ground() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var growables: Growables = _site(crater).growables
	var checked := 0
	# Act / Assert
	for kind in growables._kinds:
		for i in mini(kind.base.size(), SAMPLES_PER_KIND):
			var local: Vector3 = kind.base[i].origin
			var shown: Transform3D = kind.instance_transform(i, 1.0)
			assert_float(absf(_off_ground(crater, shown.origin, local))).is_less(GROUND_TOLERANCE)
			var want := growables.frame.basis_at(local) * kind.base[i].basis.y
			assert_float(rad_to_deg(shown.basis.y.angle_to(want))).is_less(UPRIGHT_TOLERANCE_DEG)
			checked += 1
	assert_int(checked).is_greater(20)
	await _free(crater)


func test_a_dropped_stack_lands_upright_on_the_ground() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var at := Vector3(CRATE_SPOT.x, _site(crater).terrain.height_at(CRATE_SPOT.x, CRATE_SPOT.y), CRATE_SPOT.y)
	# Act
	player.stack_dropped.emit(at, {"ice": 1})
	await get_tree().process_frame
	# Assert
	var caches := crater.find_children("*", "Cache", true, false)
	assert_int(caches.size()).is_greater(0)
	var cache: Node3D = caches[caches.size() - 1]
	assert_vector(SiteFrame.local_position(cache)).is_equal_approx(at, Vector3.ONE * 0.001)
	assert_float(absf(_off_ground(crater, cache.global_position, at))).is_less(GROUND_TOLERANCE)
	assert_float(_tilt(cache.global_basis, cache.global_position)).is_less(UPRIGHT_TOLERANCE_DEG)
	await _free(crater)


func test_storage_pull_keeps_its_range_in_the_local_map() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var pull := float(_tuning["storage"]["pull_range"])
	player.machines.add("crate", CRATE_SPOT.x, CRATE_SPOT.y, 0)
	# Act
	player.place(CRATE_SPOT + Vector2(pull - 2.0, 0.0), FACE_EAST_DEG, 0.0)
	var near := player.storage.in_range(player.site_feet(), pull).size()
	player.place(CRATE_SPOT + Vector2(pull + 2.0, 0.0), FACE_EAST_DEG, 0.0)
	var far := player.storage.in_range(player.site_feet(), pull).size()
	# Assert
	assert_int(near).is_greater(0)
	assert_int(far).is_equal(0)
	await _free(crater)


func test_storm_dust_stands_along_the_local_up() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var storm: DustStorm = _child_of(_site(crater), DustStorm)
	var camera := (crater.get_node("Player") as Player).get_camera()
	# Act
	storm.start(0.0)
	for i in 3:
		await get_tree().process_frame
	# Assert
	assert_array(storm._blown).is_not_empty()
	for dust in storm._blown:
		assert_float(rad_to_deg(dust.global_basis.y.angle_to(camera.global_position.normalized()))).is_less(1.0)
	await _free(crater)


func test_nothing_is_within_reach_while_flying_high_over_the_pod() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var site := _site(crater)
	var under_pod := site.frame.to_world(SiteFrame.local_position(site.pod))
	# Act
	player.place_on_planet(under_pod, 0.0, -89.0, FLY_HEIGHT)
	for i in 3:
		await get_tree().process_frame
	# Assert
	assert_str(player.hud.storage_prompt).is_empty()
	assert_bool(player.hud.refuel_prompt).is_false()
	await _free(crater)
