class_name Placement
extends Node3D
## Machine placement: while a recipe is selected and the build menu is closed, a translucent
## ghost follows the aim point on the 2 m grid, green when the spot is valid and red when not,
## with the reason on the HUD. A node-only machine (the Sabatier plant) snaps to the centre of the
## free resource node under the aim and is red anywhere else; it stands over the dome on legs, so
## the slope and deposit checks skip that node. An outside-the-rim machine (the outpost shelter) is red
## anywhere its footprint reaches inside the crater rim. An outdoor-only machine (the launch pad, and each id in
## `outdoor_only`) is red where its footprint touches a base piece. R turns the ghost a quarter turn and the machine is built
## facing that way. Left click, F or Enter places it and takes the cost; the right mouse button cancels. The cost
## comes from the backpack first, then from storage in range (`Player.pay`); a storage crate gives no terraform
## boost. Placed machines are plain data in `Machines`; this node builds a `Machine` node for every entry that is
## added and frees it when the entry is removed.
## With no recipe selected, aiming at a built machine within the `deconstruct` reach shows the hold prompt; holding X
## for `hold_seconds` removes it and refunds its cost (see `deconstruct`). Base pieces (`BasePieces`) snap to the base
## grid instead, give no terraform boost and are deconstructed the same way. A launch pad needs flatter ground
## (`travel.pad_max_spread`) clear of the base; the hopper snaps to the centre of the launch pad under the aim and is
## red anywhere else or while one already stands (`Hopper`), and a pad with the hopper on it is not deconstructed.
##
## Implements: design/game-brief.md (Features items 4, 31, First minute); design/gdd/inventory-crafting.md (Core Rule 10).

const GHOST_VALID := Color(0.3, 1.0, 0.4, 0.45)
const GHOST_INVALID := Color(1.0, 0.25, 0.2, 0.45)
const MARCH_STEP := 0.5
const BISECT_STEPS := 6
const SAMPLES := 3
const PAD_HEIGHT := 0.05
## Keys the `deconstruct` tuning block must hold.
const DECONSTRUCT_KEYS := ["hold_seconds", "reach", "aim_height", "prompt_format", "done_format"]

## The `scenery` tuning block, handed to every new machine (sapling and seeder settings).
var growth: Dictionary
## Age in seconds given to machines added while it is set (debug `--patch_age`).
var start_age: float = 0.0
## Quarter turns the ghost, and the next machine placed, is turned (0-3). For a wall-like base piece an odd
## count puts it on an edge running along z.
var turns: int = 0
## The base pieces; base piece recipes snap to its grid instead of the machine grid.
var base: BasePieces
## The site's frame: the aim is turned into the local map and the ghost and machines are placed through it.
var frame := SiteFrame.flat()
## Nothing is built farther than this from the landing zone (on the planet, where the site's own ground ends).
var build_radius := INF
## The `travel` tuning block: the launch pad's flatness and outdoor rule, and the hopper's pad and one-hopper rules
## (see `Hopper`).
var travel: Dictionary

var _player: Player
var _terrain: Terrain
var _pod: DropPod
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
var _pad: Dictionary = {}
var _piece: Dictionary = {}
var _dc: Dictionary
var _target: Dictionary = {}
var _hold: float = 0.0


## Wires the placement to the player's data and the world. `cfg` is the `placement` tuning block and
## `deconstruct` the `deconstruct` block.
func setup(player: Player, terrain: Terrain, pod: DropPod, terraform: Terraform, cfg: Dictionary,
		deconstruct_cfg: Dictionary) -> void:
	_dc = deconstruct_cfg
	_player = player
	_terraform = terraform
	_terrain = terrain
	_pod = pod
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
	_machines.machine_removed.connect(_on_machine_removed)


func _on_machine_removed(entry: Dictionary) -> void:
	for child: Node in get_children():
		if child is Machine and is_same(child.entry, entry):
			child.queue_free()
	if _player.recipes.on_node(entry["id"]):
		var node := ResourceNode.nearest(self, Vector2(entry["x"], entry["z"]), INF, false)
		if node != null and SiteFrame.feet_of(node).distance_to(Vector2(entry["x"], entry["z"])) <= node.dome_radius:
			node.occupied = false


func _on_machine_added(entry: Dictionary) -> void:
	claim_node(entry)
	add_machine_node(entry)


## Builds the node of placed machine `entry` under this placement, standing on the ground, or on the floor of a base and in the
## light of its lamps.
func add_machine_node(entry: Dictionary) -> void:
	var machine := Machine.new()
	add_child(machine)
	var at := Vector2(entry["x"], entry["z"])
	var footing := _footing(entry["id"], at)
	machine.setup(entry, footing.x, growth, start_age, footing.y)
	if _floor_at(at) > -INF:
		RoomLamp.reach(machine)
	frame.wrap(machine)
	if frame.on_planet:
		machine.stand_effects(frame.basis_at(SiteFrame.local_position(machine)))


## Height of the base floor at `at`, or -INF.
func _floor_at(at: Vector2) -> float:
	return base.floor_top(at) if base != null else -INF


## How machine `id` stands with its middle at `at`: flat on the floor of a base, else as `BakedMachines.footing` says.
func _footing(id: String, at: Vector2) -> Vector2:
	var floor_y := _floor_at(at)
	return Vector2(floor_y, 0.0) if floor_y > -INF else BakedMachines.footing(id, at, _terrain)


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
	var node := ResourceNode.nearest(self, at, INF, true)
	if node != null and SiteFrame.feet_of(node).distance_to(at) <= node.dome_radius:
		return node
	return null


func _unhandled_input(event: InputEvent) -> void:
	if _menu.selected_recipe == "" or _menu.is_open or _player.terminal_panel.is_open or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed(&"rotate"):
		rotate_ghost()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"cancel_place"):
		_menu.selected_recipe = ""
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"place") or event.is_action_pressed(&"mine"):
		_place(_menu.selected_recipe)
		get_viewport().set_input_as_handled()


## Turns the ghost, and the next machine placed, a quarter turn.
func rotate_ghost() -> void:
	turns = posmod(turns + 1, 4)


func _process(delta: float) -> void:
	var id := _menu.selected_recipe
	_update_deconstruct(delta if id == "" else -1.0)
	if id == "" or _menu.is_open or _player.terminal_panel.is_open or _player.transfer_screen.is_open:
		_ghost.visible = false
		_hud.placement_note = ""
		return
	var ray := _local_ray()
	var origin: Vector3 = ray[0]
	var aim: Vector3 = ray[1]
	var hit := _aim_point(origin, aim)
	var label := _player.recipes.label_of(id)
	if _player.is_indoors():
		_ghost.visible = false
		_reason = "can't build inside the pod — step outside"
		_show_note(label)
		return
	if not hit.is_finite():
		_ghost.visible = false
		_reason = "not aimed at the ground"
		_show_note(label)
		return
	_piece = {}
	if base != null and BasePieces.is_piece(id):
		_piece = base.snap(id, hit, turns)
		_spot = Vector2(_piece["x"], _piece["z"])
		_reason = _check_piece(origin.distance_to(hit))
		_show_ghost(id)
		_show_note(label)
		return
	var grid: float = _cfg["grid"]
	_spot = Vector2(roundf(hit.x / grid) * grid, roundf(hit.z / grid) * grid)
	_node = _node_at(Vector2(hit.x, hit.z)) if _player.recipes.on_node(id) else null
	if _node != null:
		_spot = SiteFrame.feet_of(_node)
	_pad = {}
	if id == travel["hopper_recipe"]:
		var pad_id: String = travel["pad_recipe"]
		_pad = Hopper.pad_under(_machines.list, Vector2(hit.x, hit.z), pad_id, _machines.size_of(pad_id))
		if not _pad.is_empty():
			_spot = Vector2(_pad["x"], _pad["z"])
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
			_ghost.add_child(model)
			_ghost_models[id] = model
			if BasePieces.is_piece(id):
				model.scale = base.model_scale(id)
			else:
				var pad := MeshInstance3D.new()
				var plate := BoxMesh.new()
				plate.size = Vector3(_machines.size_of(id), PAD_HEIGHT, _machines.size_of(id))
				pad.mesh = plate
				pad.material_override = _ghost_material
				pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				model.add_child(pad)
		_ghost_models[id].visible = true
		_shown_id = id
	_ghost_material.albedo_color = GHOST_VALID if _reason == "" else GHOST_INVALID
	if _piece.is_empty():
		var footing := _footing(id, _spot)
		BakedMachines.show_under(_ghost_models[id], footing.y, false)
		frame.place(_ghost, Transform3D(Basis(Vector3.UP, turns * PI * 0.5), Vector3(_spot.x, footing.x, _spot.y)))
	else:
		frame.place_rigid(_ghost, Transform3D(Basis(Vector3.UP, BasePieces.yaw_of(_piece)),
			Vector3(_piece["x"], _piece["y"], _piece["z"])), base.anchor_for(_piece))
	_ghost.visible = true


## The camera's ray in the site's local map, as [origin, unit direction]: building and aiming work there, so they
## are the same on the flat sites and on the planet.
func _local_ray() -> Array[Vector3]:
	var origin := frame.to_local(_camera.global_position)
	var aim := (frame.basis_at(origin).inverse() * -_camera.global_basis.z).normalized()
	return [origin, aim]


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
	if _spot.length() > build_radius:
		return _cfg["outside_site_reason"]
	if id == travel["hopper_recipe"]:
		var refusal := Hopper.place_reason(_machines.list, _pad, travel)
		return refusal if refusal != "" else _menu.reason(id, -1.0)
	if _player.recipes.on_node(id) and _node == null:
		return _cfg["off_node_reason"]
	var half := _machines.size_of(id) * 0.5
	if _player.recipes.outside_rim(id) and _terrain.inside_rim(_spot.limit_length(maxf(_spot.length() - half * sqrt(2.0), 0.0))):
		return _cfg["inside_rim_reason"]
	var low := INF
	var high := -INF
	var level := _machines.level_of(id)
	for i in SAMPLES:
		for j in SAMPLES:
			var x := _spot.x + level * (float(i) / (SAMPLES - 1) - 0.5)
			var z := _spot.y + level * (float(j) / (SAMPLES - 1) - 0.5)
			var h := maxf(_terrain.height_at(x, z), _floor_at(Vector2(x, z)))
			low = minf(low, h)
			high = maxf(high, h)
	var spread := float(travel["pad_max_spread"]) if id == travel["pad_recipe"] else float(_cfg["max_slope_spread"])
	if _node == null and high - low > spread:
		return "too steep — find flatter ground"
	var outdoor_only: bool = id == travel["pad_recipe"] or (_cfg["outdoor_only"] as Array).has(id)
	if outdoor_only and base != null and base.list.any(func(entry: Dictionary) -> bool:
			return absf(float(entry["x"]) - _spot.x) < half + base.grid * 0.5 \
				and absf(float(entry["z"]) - _spot.y) < half + base.grid * 0.5):
		return travel["pad_outdoor_reason"] if id == travel["pad_recipe"] else _cfg["outdoor_reason"]
	if _pod != null and _pod.contains(Vector2(clampf(0.0, _spot.x - half, _spot.x + half), clampf(0.0, _spot.y - half, _spot.y + half))):
		return "inside the pod — build outside"
	if _machines.overlaps(id, _spot):
		return "overlaps another machine"
	for node in SiteWorld.group_in(SiteWorld.of(self), self, &"deposits"):
		var deposit := node as Deposit
		if deposit == _node:
			continue
		var at := SiteFrame.feet_of(deposit)
		var nearest := Vector2(clampf(at.x, _spot.x - half, _spot.x + half), clampf(at.y, _spot.y - half, _spot.y + half))
		if nearest.distance_to(at) < deposit.collide_radius:
			return "overlaps a deposit"
	return _menu.reason(id, -1.0)


## Why the base piece in `_piece` cannot go there, or "" when it can: the base rules, then (for a foundation) the
## pod, machines and deposits on its cell, then the build menu's lock and cost.
func _check_piece(distance: float) -> String:
	if distance > float(_cfg["reach"]):
		return "too far — step closer"
	if _spot.length() > build_radius:
		return _cfg["outside_site_reason"]
	var reason := base.check(_piece)
	if reason != "":
		return reason
	if BasePieces.ROLES[_piece["id"]] == "foundation":
		var half := base.grid * 0.5
		if _pod != null and _pod.contains(Vector2(clampf(0.0, _spot.x - half, _spot.x + half), clampf(0.0, _spot.y - half, _spot.y + half))):
			return "inside the pod — build outside"
		for entry: Dictionary in _machines.list:
			var reach := half + _machines.size_of(entry["id"]) * 0.5
			if absf(_spot.x - float(entry["x"])) < reach and absf(_spot.y - float(entry["z"])) < reach:
				return "overlaps another machine"
		for node in SiteWorld.group_in(SiteWorld.of(self), self, &"deposits"):
			var deposit := node as Deposit
			var at := SiteFrame.feet_of(deposit)
			var nearest := Vector2(clampf(at.x, _spot.x - half, _spot.x + half), clampf(at.y, _spot.y - half, _spot.y + half))
			if nearest.distance_to(at) < deposit.collide_radius:
				return "overlaps a deposit"
	return _menu.reason(_piece["id"], -1.0)


func _place(id: String) -> void:
	if _reason != "":
		return
	if not _piece.is_empty():
		_player.pay(_player.recipes.cost_of(id))
		_player.recipes.add_built(id)
		base.add(_piece)
		_hud.show_message("%s built" % _player.recipes.label_of(id))
		return
	_player.pay(_player.recipes.cost_of(id))
	_player.recipes.add_built(id)
	_machines.add(id, _spot.x, _spot.y, turns)
	if _boosts(id):
		_terraform.add(float(_cfg["terraform_boost"]))
	_hud.show_message("%s built" % _player.recipes.label_of(id))


## True when placing machine `id` gives the terraform boost: not a storage crate, launch pad or hopper.
func _boosts(id: String) -> bool:
	return id not in [_player.storage.crate_recipe, travel["pad_recipe"], travel["hopper_recipe"]]


## Tracks the machine under the aim and the X hold on it; a negative `delta` (a recipe is selected) clears both.
func _update_deconstruct(delta: float) -> void:
	var target := {}
	if delta >= 0.0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _player.is_processing_unhandled_input() \
			and not (_menu.is_open or _player.terminal_panel.is_open or _player.transfer_screen.is_open \
			or _player.inventory_panel.is_open or _player.station_open()):
		target = aimed_machine()
	if not is_same(target, _target):
		_target = target
		_hold = 0.0
	if _target.is_empty():
		_hud.deconstruct_prompt = ""
		_hud.deconstruct_progress = -1.0
		return
	_hold = _hold + delta if Input.is_action_pressed(&"deconstruct") else 0.0
	if _hold >= float(_dc["hold_seconds"]):
		var done := _target
		_target = {}
		_hold = 0.0
		_hud.deconstruct_prompt = ""
		_hud.deconstruct_progress = -1.0
		deconstruct(done)
		return
	_hud.deconstruct_prompt = str(_dc["prompt_format"]) % _player.recipes.label_of(_target["id"]).to_upper()
	_hud.deconstruct_progress = _hold / float(_dc["hold_seconds"]) if _hold > 0.0 else -1.0


## The built machine whose box (`aim_height` tall, as wide as the level ground it asks for) the camera ray meets first within
## the `deconstruct` reach, or an empty dictionary.
func aimed_machine() -> Dictionary:
	var ray := _local_ray()
	var origin: Vector3 = ray[0]
	var aim: Vector3 = ray[1]
	var best := float(_dc["reach"])
	var found := {}
	for entry: Dictionary in _machines.list:
		var size := _machines.level_of(entry["id"])
		var ground := float(entry.get("y", _terrain.height_at(entry["x"], entry["z"])))
		var height := MachineModels.PAD_TOP if entry["id"] == travel["pad_recipe"] else float(_dc["aim_height"])
		var box := AABB(Vector3(float(entry["x"]) - size * 0.5, ground - PAD_HEIGHT, float(entry["z"]) - size * 0.5),
			Vector3(size, height + PAD_HEIGHT, size))
		var hit: Variant = box.intersects_ray(origin, aim)
		if hit == null:
			continue
		var distance := origin.distance_to(hit)
		if distance <= best:
			best = distance
			found = entry
	if base != null:
		var piece := base.aimed(origin, aim, best)
		if not piece.is_empty():
			found = piece
	return found


## Removes machine `entry` and refunds its full recipe cost (what the next copy would cost once it is gone): into
## the backpack first, then storage in pull range of the player, nearest first, and what is left, with anything
## the machine held (a crate's contents, a Sabatier plant's store), as a small cache where it stood. The terraform
## boost its placing gave is taken back. A placed station also refunds what its queued jobs were paid, and a
## storage locker's contents drop with the cache.
func deconstruct(entry: Dictionary) -> void:
	var id: String = entry["id"]
	var piece := BasePieces.is_piece(id)
	if piece:
		var refusal := base.remove_reason(entry, _machines)
		if refusal != "":
			_hud.show_message(refusal)
			return
		base.remove(entry)
	else:
		var refusal := Hopper.remove_reason(_machines.list, entry, _machines.size_of(travel["pad_recipe"]), travel)
		if refusal != "":
			_hud.show_message(refusal)
			return
		_machines.remove(entry)
	_player.recipes.remove_built(id)
	var refund := _player.recipes.cost_of(id).duplicate()
	var queued: Dictionary = entry.get("queued", {})
	for material: String in queued:
		refund[material] = int(refund.get(material, 0)) + int(queued[material])
	var left: Dictionary = entry.get("spill", {}).duplicate()
	var near := _player.storage.in_range(_player.site_feet(), _player.storage.pull_range)
	for material: String in refund:
		var rest: int = int(refund[material]) - _player.backpack.add(material, int(refund[material]))
		for unit: Dictionary in near:
			if rest <= 0:
				break
			rest -= unit["box"].add(material, rest)
		if rest > 0:
			left[material] = int(left.get(material, 0)) + rest
	if not left.is_empty():
		var ground := float(entry["y"]) if piece else maxf(_terrain.height_at(entry["x"], entry["z"]), _floor_at(Vector2(entry["x"], entry["z"])))
		_player.stack_dropped.emit(Vector3(entry["x"], ground, entry["z"]), left)
	_player.refresh_available()
	if _boosts(id) and not piece:
		_terraform.add(-float(_cfg["terraform_boost"]))
	_hud.show_message(str(_dc["done_format"]) % _player.recipes.label_of(id))
