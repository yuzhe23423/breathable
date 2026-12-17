extends GdUnitTestSuite
## Building on the spherical Mars: the ghost stands upright on the ground under the aim, base pieces stand each at
## their own point so a room far from home's centre still seals with its pieces meeting, the launch pad and hopper
## checks work in the local map, and nothing is built past where home's own ground ends.
## Values come from docs/architecture/adr-0002-spherical-world.md (decision 5) and story 055.

const TUNING_PATH := "res://src/data/tuning.json"
const CRATER_SCENE := "res://src/world/crater.tscn"
const GROUND_TOLERANCE := 0.05
const UPRIGHT_TOLERANCE_DEG := 0.5
## Widest seam allowed between two pieces that meet (metres).
const SEAM_TOLERANCE := 0.005
## A room's north-west corner about 350 m from home's centre, clear of the regions.
const FAR_ROOM := Vector2(250.0, -245.0)
const ROOM_CELLS := Vector2i(3, 3)
const BUILD_SPOT := Vector2(60.0, 60.0)
const LOOK_DOWN_DEG := -35.0
const FACE_EAST_DEG := 270.0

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


## How far `node` stands off the planet ground beyond where its local height puts it, and its tilt in degrees.
func _stance(crater: Node3D, node: Node3D) -> Vector2:
	var site: SiteWorld = crater.get_node("SiteWorld")
	var local := SiteFrame.local_position(node)
	var p := node.global_position
	var off := p.length() - float(_tuning["planet"]["radius"]) - _ground(crater).height(p) \
		- (local.y - site.terrain.height_at(local.x, local.z))
	return Vector2(off, rad_to_deg(node.global_basis.y.normalized().angle_to(p.normalized())))


## World point of the local point `local` as piece `entry`'s model carries it.
func _through(base: BasePieces, entry: Dictionary, local: Vector3) -> Vector3:
	var own := Transform3D(Basis(Vector3.UP, BasePieces.yaw_of(entry)) * Basis.from_scale(base.model_scale(entry["id"])),
		Vector3(entry["x"], entry["y"], entry["z"]))
	return (entry["node"] as Node3D).global_transform * (own.affine_inverse() * local)


func test_the_ghost_stands_upright_on_the_ground_under_the_aim() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var placement: Placement = crater.get_node("SiteWorld").get_children().filter(
		func(n: Node) -> bool: return n is Placement)[0]
	player.place(BUILD_SPOT, FACE_EAST_DEG, LOOK_DOWN_DEG)
	player.build_menu.selected_recipe = String(_tuning["travel"]["pad_recipe"])
	# Act
	for i in 3:
		await get_tree().process_frame
	# Assert
	var ghost: Node3D = placement._ghost
	assert_bool(ghost.visible).is_true()
	var stance := _stance(crater, ghost)
	assert_float(absf(stance.x)).is_less(GROUND_TOLERANCE)
	assert_float(stance.y).is_less(UPRIGHT_TOLERANCE_DEG)
	assert_float(SiteFrame.local_position(ghost).x).is_greater(BUILD_SPOT.x)
	await _free(crater)


func test_a_room_350_m_from_home_seals_and_its_pieces_meet_with_no_gap() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var base := player.base
	var corner := base.cell_at(FAR_ROOM.x, FAR_ROOM.y)
	# Act
	base.build_room(corner, ROOM_CELLS, false)
	# Assert
	var middle := (Vector2(corner) + Vector2(ROOM_CELLS) * 0.5) * base.grid
	var floors := base.list.filter(func(e: Dictionary) -> bool: return BasePieces.ROLES[e["id"]] == "foundation")
	assert_float(middle.length()).is_greater(340.0)
	assert_bool(base.sealed_at(middle, float(floors[0]["y"]))).is_true()
	var worst := 0.0
	for a: Dictionary in floors:
		for b: Dictionary in floors:
			if b["cell"] == a["cell"] + Vector2i(1, 0):
				var seam := Vector3((a["cell"].x + 1) * base.grid, float(a["y"]), (a["cell"].y + 0.5) * base.grid)
				worst = maxf(worst, _through(base, a, seam).distance_to(_through(base, b, seam)))
	for entry: Dictionary in base.list:
		var stance := _stance(crater, entry["node"])
		assert_float(stance.y).is_less(UPRIGHT_TOLERANCE_DEG)
	assert_float(worst).is_less(SEAM_TOLERANCE)
	await _free(crater)


func test_a_launch_pad_on_the_curve_stands_upright_and_the_hopper_finds_it() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var pad_id := String(_tuning["travel"]["pad_recipe"])
	var spot := FAR_ROOM + Vector2(-30.0, 30.0)
	# Act
	var entry: Dictionary = player.machines.add(pad_id, spot.x, spot.y, 0)
	await get_tree().process_frame
	# Assert
	var node: Machine = crater.get_node("SiteWorld").get_children().filter(func(n: Node) -> bool: return n is Placement)[0] \
		.get_children().filter(func(n: Node) -> bool: return n is Machine and is_same(n.entry, entry))[0]
	var stance := _stance(crater, node)
	assert_float(absf(stance.x)).is_less(GROUND_TOLERANCE)
	assert_float(stance.y).is_less(UPRIGHT_TOLERANCE_DEG)
	var found := Hopper.pad_under(player.machines.list, spot, pad_id, player.machines.size_of(pad_id))
	assert_bool(is_same(found, entry)).is_true()
	await _free(crater)


func test_nothing_is_built_past_where_homes_own_ground_ends() -> void:
	# Arrange
	var crater := _crater_on_planet()
	var player: Player = crater.get_node("Player")
	var placement: Placement = crater.get_node("SiteWorld").get_children().filter(
		func(n: Node) -> bool: return n is Placement)[0]
	var beyond := Vector2(placement.build_radius + 20.0, 0.0)
	player.place(beyond, FACE_EAST_DEG, LOOK_DOWN_DEG)
	player.build_menu.selected_recipe = String(_tuning["travel"]["pad_recipe"])
	# Act
	for i in 3:
		await get_tree().process_frame
	# Assert
	assert_str(player.hud.placement_note).contains(String(_tuning["placement"]["outside_site_reason"]))
	await _free(crater)
