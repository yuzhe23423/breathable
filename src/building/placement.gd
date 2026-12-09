class_name Placement
extends Node3D
## Machine placement: while a recipe is selected and the build menu is closed, a translucent
## ghost follows the aim point on the 2 m grid, green when the spot is valid and red when not,
## with the reason on the HUD. A node-only machine (the Sabatier plant) snaps to the centre of the
## free resource node under the aim and is red anywhere else; it stands over the dome on legs, so
## the slope and deposit checks skip that node. An outside-the-rim machine (the outpost shelter) is red
## anywhere its footprint reaches inside the crater rim. Left click, F or Enter places it and takes the cost; right
## mouse button or picking the recipe again cancels. Placed machines are plain data in
## `Machines`; this node builds a `Machine` node for every entry that is added.
##
## Implements: design/game-brief.md (Features item 4, First minute).

const GHOST_VALID := Color(0.3, 1.0, 0.4, 0.45)
const GHOST_INVALID := Color(1.0, 0.25, 0.2, 0.45)
const MARCH_STEP := 0.5
const BISECT_STEPS := 6
const SAMPLES := 3
const PAD_HEIGHT := 0.05

## The `scenery` tuning block, handed to every new machine (sapling and seeder settings).
var growth: Dictionary
## Age in seconds given to machines added while it is set (debug `--patch_age`).
var start_age: float = 0.0

var _player: Player
var _terrain: Terrain
var _habitat: Habitat
var _cfg: Dictionary
var _machines: Machines
var _menu: BuildMenu
var _hud: PlayerHud
var _terraform: Terraform
var _camera: Camera3D
var _ghost := Node3D.new()
var _ghost_material := StandardMaterial3D.new()
var _ghost_models: Dictionary = {}
var _shown_id: String = ""
var _spot := Vector2.ZERO
var _reason: String = ""
var _node: ResourceNode = null


## Wires the placement to the player's data and the world. `cfg` is the `placement` tuning block.
func setup(player: Player, terrain: Terrain, habitat: Habitat, terraform: Terraform, cfg: Dictionary) -> void:
	_player = player
	_terraform = terraform
	_terrain = terrain
	_habitat = habitat
	_cfg = cfg
	_machines = player.machines
	_menu = player.build_menu
	_hud = player.hud
	_camera = player.get_camera()
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost.visible = false
	add_child(_ghost)
	_machines.machine_added.connect(_on_machine_added)


func _on_machine_added(entry: Dictionary) -> void:
	claim_node(entry)
	var machine := Machine.new()
	add_child(machine)
	machine.setup(entry, _terrain.height_at(entry["x"], entry["z"]), growth, start_age)


## Marks the free resource node under a node-only machine's `entry` as occupied (none when the
## entry is not node-only or no free node's dome covers its centre).
func claim_node(entry: Dictionary) -> void:
	if not _player.recipes.on_node(entry["id"]):
		return
	var node := _node_at(Vector2(entry["x"], entry["z"]))
	if node != null:
		node.occupied = true


## The free node whose dome covers `at`, or null.
func _node_at(at: Vector2) -> ResourceNode:
	var node := ResourceNode.nearest(get_tree(), at, INF, true)
	if node != null and Vector2(node.global_position.x, node.global_position.z).distance_to(at) <= node.dome_radius:
		return node
	return null


func _unhandled_input(event: InputEvent) -> void:
	if _menu.selected_recipe == "" or _menu.is_open or _player.terminal_panel.is_open or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed(&"cancel_place"):
		_menu.selected_recipe = ""
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"place") or event.is_action_pressed(&"mine"):
		_place(_menu.selected_recipe)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	var id := _menu.selected_recipe
	if id == "" or _menu.is_open or _player.terminal_panel.is_open:
		_ghost.visible = false
		_hud.placement_note = ""
		return
	var origin := _camera.global_position
	var aim := -_camera.global_basis.z
	var hit := _aim_point(origin, aim)
	var label := _player.recipes.label_of(id)
	if not hit.is_finite():
		_ghost.visible = false
		_reason = "not aimed at the ground"
		_show_note(label)
		return
	var grid: float = _cfg["grid"]
	_spot = Vector2(roundf(hit.x / grid) * grid, roundf(hit.z / grid) * grid)
	_node = _node_at(Vector2(hit.x, hit.z)) if _player.recipes.on_node(id) else null
	if _node != null:
		_spot = Vector2(_node.global_position.x, _node.global_position.z)
	_reason = _check(id, origin.distance_to(hit))
	_show_ghost(id)
	_show_note(label)


func _show_note(label: String) -> void:
	_hud.placement_ok = _reason == ""
	_hud.placement_note = "%s — %s" % [label, "click / F / Enter to place" if _reason == "" else _reason]


func _show_ghost(id: String) -> void:
	if id != _shown_id:
		if _ghost_models.has(_shown_id):
			_ghost_models[_shown_id].visible = false
		if not _ghost_models.has(id):
			var model := MachineModels.build(id, _ghost_material)
			var pad := MeshInstance3D.new()
			var plate := BoxMesh.new()
			plate.size = Vector3(_machines.size_of(id), PAD_HEIGHT, _machines.size_of(id))
			pad.mesh = plate
			pad.material_override = _ghost_material
			pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			model.add_child(pad)
			_ghost.add_child(model)
			_ghost_models[id] = model
		_ghost_models[id].visible = true
		_shown_id = id
	_ghost_material.albedo_color = GHOST_VALID if _reason == "" else GHOST_INVALID
	_ghost.position = Vector3(_spot.x, _terrain.height_at(_spot.x, _spot.y), _spot.y)
	_ghost.visible = true


## First point where the ray (origin, unit direction) meets the ground within `ray_limit`,
## or Vector3.INF when it never does.
func _aim_point(origin: Vector3, aim: Vector3) -> Vector3:
	var limit: float = _cfg["ray_limit"]
	var below_prev := 0.0
	var d := MARCH_STEP
	while d <= limit:
		var p := origin + aim * d
		if p.y <= _terrain.height_at(p.x, p.z):
			var near := below_prev
			var far := d
			for i in BISECT_STEPS:
				var mid := (near + far) * 0.5
				var q := origin + aim * mid
				if q.y <= _terrain.height_at(q.x, q.z):
					far = mid
				else:
					near = mid
			var found := origin + aim * far
			return Vector3(found.x, _terrain.height_at(found.x, found.z), found.z)
		below_prev = d
		d += MARCH_STEP
	return Vector3.INF


## Why machine `id` cannot go on the snapped spot, or "" when it can.
func _check(id: String, distance: float) -> String:
	if distance > float(_cfg["reach"]):
		return "too far — step closer"
	if _player.recipes.on_node(id) and _node == null:
		return _cfg["off_node_reason"]
	var half := _machines.size_of(id) * 0.5
	if _player.recipes.outside_rim(id) and _terrain.inside_rim(_spot.limit_length(maxf(_spot.length() - half * sqrt(2.0), 0.0))):
		return _cfg["inside_rim_reason"]
	var low := INF
	var high := -INF
	for i in SAMPLES:
		for j in SAMPLES:
			var x := _spot.x - half + _machines.size_of(id) * i / (SAMPLES - 1)
			var z := _spot.y - half + _machines.size_of(id) * j / (SAMPLES - 1)
			var h := _terrain.height_at(x, z)
			low = minf(low, h)
			high = maxf(high, h)
	if _node == null and high - low > float(_cfg["max_slope_spread"]):
		return "too steep — find flatter ground"
	if _habitat.contains(Vector2(clampf(0.0, _spot.x - half, _spot.x + half), clampf(0.0, _spot.y - half, _spot.y + half))):
		return "inside the habitat — build outside"
	if _machines.overlaps(id, _spot):
		return "overlaps another machine"
	for node in get_tree().get_nodes_in_group(&"deposits"):
		var deposit := node as Deposit
		if deposit == _node:
			continue
		var at := Vector2(deposit.global_position.x, deposit.global_position.z)
		var nearest := Vector2(clampf(at.x, _spot.x - half, _spot.x + half), clampf(at.y, _spot.y - half, _spot.y + half))
		if nearest.distance_to(at) < deposit.collide_radius:
			return "overlaps a deposit"
	return _menu.reason(id, -1.0)


func _place(id: String) -> void:
	if _reason != "":
		return
	var cost := _player.recipes.cost_of(id)
	for material: String in cost:
		_player.carried[material] -= cost[material]
		_hud.set_count(material, _player.carried[material])
	_player.recipes.add_built(id)
	_machines.add(id, _spot.x, _spot.y)
	_terraform.add(float(_cfg["terraform_boost"]))
	_hud.show_message("%s built" % _player.recipes.label_of(id))
