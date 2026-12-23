extends GdUnitTestSuite
## The four far sites on the spherical Mars: each landing zone stands at its real latitude and longitude, its own ground
## is drawn by the planet's tiles (no site mesh, backdrop or edge rise), its deposits, boulders and wreck stand upright
## on that ground, and the walks from home to the polar cap and from Olympus to Valles climb no step steeper than the
## walker can.
## Values come from docs/architecture/adr-0002-spherical-world.md (decisions 2, 3, 5) and story 057.

const TUNING_PATH := "res://src/data/tuning.json"
const CRATER_SCENE := "res://src/world/crater.tscn"
const FAR_SITES: Array[String] = ["polar", "olympus", "valles", "jezero"]
const LANDING_TOLERANCE := 1.0
const GROUND_TOLERANCE := 0.05
const UPRIGHT_TOLERANCE_DEG := 0.5
const STEEPEST := 0.917
## Metres between ground samples along a walk.
const WALK_STEP := 1.0
const ROCK_SAMPLES := 30
## The farthest deposit stands at least this far from the landing zone (they scatter over the site).
const DEPOSIT_SPREAD := 20.0
## Where the walks enter the walled sites, in each site's local map (x east, z south), 1300 m out so the leg there
## stays clear of the site's blend: the polar trough from the east-south-east, along its floor (its wall stands to the
## north), and the Candor floor of Valles from the south, the side its walls leave open.
const POLAR_APPROACH := Vector3(1201.0, 0.0, 497.5)
const VALLES_APPROACH := Vector3(0.0, 0.0, 1300.0)
## Latitude and longitude the Olympus-to-Valles walk passes, south of the Tharsis volcanoes: the straight line climbs
## their flanks, part of the ground ADR-0002 expects to be too steep to climb at relief 5.
const THARSIS_SOUTH := Vector2(-15.0, 250.0)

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


func _ground(crater: Node3D) -> PlanetGround:
	return crater.get_node("PlanetView").tiles._ground


func _planet_entry(crater: Node3D, id: String) -> Dictionary:
	return (crater._sites as SiteManager)._presets[id]["planet"]


func _lat_lon(id: String) -> Vector2:
	var at := Sites.find(_tuning["travel"]["sites"], id)
	return Vector2(float(at["lat"]), float(at["lon"]))


## How far world point `p` stands off the planet ground beyond where local point `local` stands off `site`'s ground.
func _off_ground(crater: Node3D, site: SiteWorld, p: Vector3, local: Vector3) -> float:
	return p.length() - float(_tuning["planet"]["radius"]) - _ground(crater).height(p) \
		- (local.y - site.terrain.height_at(local.x, local.z))


func _tilt(up: Vector3, p: Vector3) -> float:
	return rad_to_deg(up.normalized().angle_to(p.normalized()))


## Steepest rise per metre along the ground's great circle from `from` to `to` (directions), sampled every
## `WALK_STEP` m.
func _steepest_on_walk(ground: PlanetGround, from: Vector3, to: Vector3) -> float:
	var radius := float(_tuning["planet"]["radius"])
	var length := from.angle_to(to) * radius
	var count := ceili(length / WALK_STEP)
	var steepest := 0.0
	var last := ground.height(from)
	for i in range(1, count + 1):
		var t := float(i) / count
		var h := ground.height(from.slerp(to, t))
		steepest = maxf(steepest, absf(h - last) / (length / count))
		last = h
	return steepest


func test_each_landing_zone_stands_at_its_latitude_and_longitude_on_its_own_ground() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var radius := float(_tuning["planet"]["radius"])
	# Act / Assert
	for id in FAR_SITES:
		var entry := _planet_entry(crater, id)
		var frame: SiteFrame = entry["frame"]
		var terrain: SiteTerrain = entry["terrain"]
		var landing := frame.to_world(Vector3(0.0, terrain.height_at(0.0, 0.0), 0.0))
		var want := PlanetFrame.dir(_lat_lon(id).x, _lat_lon(id).y)
		assert_float(landing.normalized().angle_to(want) * radius).override_failure_message("%s landing off" % id) \
			.is_less(LANDING_TOLERANCE)
		assert_float(_ground(crater).height(want)).override_failure_message("%s ground not its own" % id) \
			.is_equal_approx(terrain.height_at(0.0, 0.0) + frame.lift, 0.01)
		assert_bool(terrain.edge_rise).is_false()
		# What is worked out from its ground is kept on disk under its name.
		assert_str(terrain.id).is_equal(id)
	await _free(crater)


func test_a_far_site_on_the_planet_builds_no_ground_mesh_or_backdrop() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var sites: SiteManager = crater._sites
	# Act
	sites.travel("polar")
	await get_tree().process_frame
	# Assert
	var site := sites.current()
	assert_str(site.site_id).is_equal("polar")
	for child in site.get_children():
		assert_bool(child is SiteBackdrop).is_false()
		if child is MeshInstance3D:
			assert_object((child as MeshInstance3D).mesh).override_failure_message("ground mesh built").is_null()
	await _free(crater)


func test_far_site_deposits_boulders_and_wrecks_stand_upright_on_the_ground() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var sites: SiteManager = crater._sites
	var checked := 0
	for id in FAR_SITES:
		# Act
		sites.travel(id)
		await get_tree().process_frame
		var site := sites.current()
		# Assert
		for child in site.get_children():
			if child is Deposit or child is Wreck:
				var local := SiteFrame.local_position(child)
				var p: Vector3 = child.global_position
				assert_float(absf(_off_ground(crater, site, p, local))) \
					.override_failure_message("%s %s off the ground" % [id, child.name]).is_less(GROUND_TOLERANCE)
				assert_float(_tilt(child.global_basis.y, p)).override_failure_message("%s %s tilted" % [id, child.name]) \
					.is_less(UPRIGHT_TOLERANCE_DEG)
				checked += 1
			elif child is SiteRocks:
				var locals: Array[Transform3D] = (child as SiteRocks).local_transforms
				for i in mini(locals.size(), ROCK_SAMPLES):
					var local := locals[i].origin
					var shown := site.frame.transform_of(locals[i])
					assert_float(absf(_off_ground(crater, site, shown.origin, local))) \
						.override_failure_message("%s rock off the ground" % id).is_less(GROUND_TOLERANCE)
					assert_float(rad_to_deg(shown.basis.y.angle_to(site.frame.basis_at(local) * locals[i].basis.y))) \
						.is_less(UPRIGHT_TOLERANCE_DEG)
					checked += 1
		assert_object(site.wreck).is_not_null()
		var spread := site.get_children().filter(func(n: Node) -> bool: return n is Deposit).map(
			func(d: Deposit) -> float: return SiteFrame.feet_of(d).length())
		assert_float(spread.max()).override_failure_message("%s deposits all at the landing" % id) \
			.is_greater(DEPOSIT_SPREAD)
	assert_int(checked).is_greater(40)
	await _free(crater)


## Directions along a walk into `id` that ends at its landing zone, entering past `approach` (a local point outside its
## play area, the side its own walls leave open).
func _route_in(crater: Node3D, id: String, approach: Vector3) -> Array[Vector3]:
	var frame: SiteFrame = _planet_entry(crater, id)["frame"]
	return [frame.to_world(approach).normalized(), frame.to_world(Vector3.ZERO).normalized()]


func test_the_walks_home_to_the_polar_cap_and_olympus_to_valles_climb_no_step_steeper_than_0_917() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var ground := _ground(crater)
	var home := (crater.get_node("SiteWorld") as SiteWorld).frame.to_world(Vector3.ZERO).normalized()
	var olympus := PlanetFrame.dir(_lat_lon("olympus").x, _lat_lon("olympus").y)
	var to_polar: Array[Vector3] = [home]
	to_polar.append_array(_route_in(crater, "polar", POLAR_APPROACH))
	var to_valles: Array[Vector3] = [olympus, PlanetFrame.dir(THARSIS_SOUTH.x, THARSIS_SOUTH.y)]
	to_valles.append_array(_route_in(crater, "valles", VALLES_APPROACH))
	# Act
	var steepest := Vector2.ZERO
	for i in to_polar.size() - 1:
		steepest.x = maxf(steepest.x, _steepest_on_walk(ground, to_polar[i], to_polar[i + 1]))
	for i in to_valles.size() - 1:
		steepest.y = maxf(steepest.y, _steepest_on_walk(ground, to_valles[i], to_valles[i + 1]))
	# Assert
	assert_float(steepest.x).override_failure_message("home to polar: %.3f" % steepest.x).is_less(STEEPEST)
	assert_float(steepest.y).override_failure_message("Olympus to Valles: %.3f" % steepest.y).is_less(STEEPEST)
	await _free(crater)
