class_name Player
extends Node3D
## First-person player: walks, looks, sprints and jumps over the crater height field,
## and chips deposits while mining is held. Movement is kinematic against the analytic
## ground (`Terrain.height_at`), so a step taller than `step_height` blocks the way.
##
## Equipment crafted at the habitat changes movement: the servo boots raise the walk speed and the jetpack
## thrusts up while jump is held in the air.
##
## Effects (`effects` tuning): dust at the feet while walking on open ground, chips and a dust puff in the
## struck deposit's colours when mining, and flames with a glow under the jetpack while it thrusts.
##
## Implements: design/game-brief.md (Features 1, First minute); design/gdd/expansion.md (Core Rule 8).

## Emitted when a flying piece reaches the player and a carried count rises.
signal unit_collected(type: String, count: int)
## Emitted when the player drops a backpack stack (`counts` is {type: count}) at `at` (feet height).
signal stack_dropped(at: Vector3, counts: Dictionary)
## Emitted after the player refuels at the dispenser.
signal refuelled
## Emitted when the player touches down after falling, with the downward speed in m/s.
signal landed(speed: float)

const LOOK_SETTLE_FRAMES := 10
## Cosine of the widest angle off the crosshair that still counts as aiming at the dispenser.
const DISPENSER_AIM_DOT := 0.8
const DISPENSER_CHEST := 1.0
## Slack when comparing summed frame deltas against the jetpack's per-fuel seconds.
const BURN_EPSILON := 0.0001
const PUFF_RADIUS := 0.1

## Jetpack state: IDLE (grounded, or in the air not thrusting), THRUSTING (jump held in the air with fuel
## and time left) and SPENT (time or fuel ran out; no thrust until landing).
enum JetState { IDLE, THRUSTING, SPENT }

## Carried units by material: every deposit type and every made item (`items`, e.g. methalox). This is
## `backpack.totals`: read it, change the load only through `backpack`.
var carried: Dictionary = {}
## The slots the carried load sits in.
var backpack: Backpack
## The backpack panel (Tab).
var inventory_panel: InventoryPanel
## Storage crates and the habitat locker.
var storage: Storage
## Units of each material the player can spend here: the backpack plus every storage in pull range. Refreshed
## each physics frame and after every payment; read it, never write it.
var available: Dictionary = {}
## The storage transfer screen (E at a crate or the locker).
var transfer_screen: TransferScreen
## The habitat fabricator's queue.
var fabricator: Fabricator
## The fabricator screen (E at the fabricator).
var fabricator_screen: FabricatorScreen
## Renders of every machine, material and equipment piece shared by the menus.
var item_icons: ItemIcons
## Oxygen, warmth and hunger.
var needs: Needs
## Build recipes with their built counts.
var recipes: Recipes
## Placed machines (plain data).
var machines: Machines
## Equipment owned by the body; the player node is reused by every unit, so it survives death.
var equipment: Equipment
## Visor lines shown when a piece is installed, by equipment id (the `equipment` block of toast_notes.json).
var install_lines: Dictionary = {}
## Current jetpack state.
var jet_state: JetState = JetState.IDLE
## On-screen overlay (aim ticks, counts, marker).
@onready var hud: PlayerHud = $Hud/PlayerHud
## The build menu; mining is ignored while it is open.
@onready var build_menu: BuildMenu = $Hud/BuildMenu
## The habitat terminal's log panel; mining is ignored while it is open.
var terminal_panel: TerminalPanel
## Terraform toast notes at top centre.
var toasts: ToastStack

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D
@onready var _spray: CPUParticles3D = $Spray
@onready var _crunch: AudioStreamPlayer = $Crunch

var _move: Dictionary
var _terminal_range: float
var _mining: Dictionary
var _base_slots: int
var _full_message: String
var _incoming: Dictionary = {}
var _terrain: Terrain
var _habitat: Habitat
var _shelter_id: String
var _shelter_radius: float
var _storage_prompt: String
var _fabricator_prompt: String
var _yaw: float = PI
var _pitch: float = 0.0
var _velocity_xz: Vector2 = Vector2.ZERO
var _velocity_y: float = 0.0
var _grounded: bool = true
var _cooldown: float = 0.0
var _ignore_mine_until_release: bool = false
var _look_ignored_until_frame: int = 0
var _spray_material := StandardMaterial3D.new()
var _jet_seconds: float = 0.0
var _jet_burn: float = 0.0
var _fx: Dictionary
var _chip_ramp := Gradient.new()
var _puff_ramp := Gradient.new()
var _spray_dust: CPUParticles3D
var _foot_dust: CPUParticles3D
var _jet_flames: Array[CPUParticles3D] = []
var _jet_light: OmniLight3D


## Places the player in the airlock cradle facing the door and applies tuning. `terminal_logs` is the
## parsed terminal_logs.json.
func setup(tuning: Dictionary, terrain: Terrain, habitat: Habitat, terminal_logs: Dictionary) -> void:
	_move = tuning["player"]
	_mining = tuning["mining"]
	_terrain = terrain
	_habitat = habitat
	position = habitat.spawn_position()
	_head.position.y = _move["eye_height"]
	_camera.fov = _move["fov"]
	rotation.y = _yaw
	var types: Dictionary = tuning["deposits"]["types"].duplicate()
	types.merge(tuning["items"])
	var pack: Dictionary = tuning["backpack"]
	_base_slots = int(pack["slots"])
	_full_message = pack["full_message"]
	backpack = Backpack.new(_base_slots, pack["stack_limits"])
	carried = backpack.totals
	for type: String in types:
		_incoming[type] = 0
	needs = Needs.new(tuning["needs"], tuning["day"])
	hud.setup(types, tuning["hud"])
	hud.sheltered = func() -> bool: return is_sheltered_at(Vector2(position.x, position.z))
	hud.needs = needs
	hud.camera = _camera
	recipes = Recipes.new(tuning["recipes"])
	machines = Machines.new(tuning["recipes"]["list"], tuning["placement"]["grid"])
	_shelter_id = tuning["shelter"]["recipe"]
	_shelter_radius = tuning["shelter"]["radius"]
	equipment = Equipment.new(tuning["equipment"])
	storage = Storage.new(tuning["storage"], types.keys())
	machines.machine_added.connect(storage.on_machine_added)
	machines.machine_removed.connect(storage.on_machine_removed)
	var locker_at := habitat.locker_position()
	storage.add_locker(Vector2(locker_at.x, locker_at.z))
	_storage_prompt = tuning["storage"]["prompt_format"]
	fabricator = Fabricator.new(tuning["fabricator"], backpack, storage.locker()["box"])
	_fabricator_prompt = tuning["fabricator"]["prompt"]
	refresh_available()
	build_menu.setup(recipes, available, hud, types, tuning["recipes"]["tabs"], _on_inventory_closed)
	build_menu.backpack_counts = carried
	build_menu.from_storage_format = tuning["storage"]["from_storage_format"]
	terminal_panel = TerminalPanel.new()
	inventory_panel = InventoryPanel.new()
	transfer_screen = TransferScreen.new()
	fabricator_screen = FabricatorScreen.new()
	toasts = ToastStack.new()
	for overlay: Control in [terminal_panel, inventory_panel, transfer_screen, fabricator_screen, toasts]:
		overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Hud.add_child(overlay)
	terminal_panel.setup(terminal_logs, hud)
	inventory_panel.setup(backpack, hud, types, _on_inventory_closed, equipment, recipes, available, is_indoors)
	inventory_panel.craft_requested.connect(craft_equipment)
	inventory_panel.drop_requested.connect(_on_drop_requested)
	transfer_screen.setup(backpack, hud, types, _full_message, tuning["storage"]["full_message"], _on_inventory_closed)
	fabricator_screen.setup(fabricator, hud, types, available, pay, tuning["fabricator"], _on_inventory_closed)
	item_icons = ItemIcons.new()
	add_child(item_icons)
	var icon_ids: Array[String] = []
	icon_ids.assign(types.keys())
	icon_ids.append_array(recipes.ids)
	icon_ids.append_array(equipment.ids)
	icon_ids.append(InventoryPanel.FIGURE)
	item_icons.setup(types, icon_ids, int(tuning["grids"]["icon_px"]))
	build_menu.use_icons(item_icons, tuning["grids"])
	inventory_panel.use_icons(item_icons, tuning["grids"])
	transfer_screen.use_icons(item_icons, tuning["grids"])
	fabricator_screen.use_icons(item_icons, tuning["grids"])
	backpack.changed.connect(_on_backpack_changed)
	toasts.setup(tuning["terraform"]["toast_seconds"], int(tuning["hud"]["toast_max_visible"]), tuning["hud"]["toast_max_width"])
	hud.toasts = toasts
	_terminal_range = tuning["terraform"]["terminal_range"]
	_spray.amount = int(_mining["spray_count"])
	_spray.gravity = Vector3(0.0, -float(_move["gravity"]), 0.0)
	_fx = tuning["effects"]
	_spray.mesh = BoxMesh.new()
	_spray_material.vertex_color_use_as_albedo = true
	_spray.material_override = _spray_material
	_spray.scale_amount_min = _fx["mining"]["chip_size"][0]
	_spray.scale_amount_max = _fx["mining"]["chip_size"][1]
	_chip_ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_chip_ramp.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	_spray.color_initial_ramp = _chip_ramp
	_build_effects()
	_crunch.stream = _make_crunch()
	capture_mouse()


## True while the player stands inside the habitat dome.
func is_indoors() -> bool:
	return _habitat.contains(Vector2(position.x, position.z))


## True when the ground position `p` (x, z) is under the habitat dome or within `shelter.radius` of a built
## outpost shelter: oxygen and warmth refill there and the storm is shut out.
func is_sheltered_at(p: Vector2) -> bool:
	return _habitat.contains(p) or machines.in_field(_shelter_id, p, _shelter_radius)


## Recounts `available` for where the player stands.
func refresh_available() -> void:
	storage.fill_available(available, backpack, Vector2(position.x, position.z))


## Takes `cost` ({material: units}) from the backpack first, then from storage in pull range, nearest first,
## and recounts `available`. The caller checks `available` covers it.
func pay(cost: Dictionary) -> void:
	storage.take(cost, backpack, Vector2(position.x, position.z))
	refresh_available()


## Crafts equipment `id` when it can be crafted: takes the cost (backpack first, then storage in range),
## applies the piece and shows its install line. Returns false (and changes nothing) when it is owned, locked
## or short of materials.
func craft_equipment(id: String) -> bool:
	refresh_available()
	if not equipment.can_craft(id, hud.terraform_percent, available):
		return false
	pay(equipment.cost_of(id))
	equipment.grant(id)
	_apply_equipment(id)
	hud.show_message(install_lines[id], equipment.install_seconds)
	return true


## Shows the "backpack full" line on the visor.
func show_backpack_full() -> void:
	hud.show_message(_full_message)


## Gives equipment `id` with no cost and no install line (debug and evidence captures).
func grant_equipment(id: String) -> void:
	equipment.grant(id)
	_apply_equipment(id)


## The bigger tank raises the oxygen capacity and keeps the current amount; the cargo rack adds backpack
## slots; the boots and the jetpack are read each physics frame.
func _apply_equipment(id: String) -> void:
	if id == "tank":
		needs.o2_max = equipment.tank_o2_max
	elif id == "rack":
		backpack.set_slot_count(_base_slots + equipment.rack_slots)


func _on_backpack_changed() -> void:
	for type: String in carried:
		hud.set_count(type, carried[type])


func _on_inventory_closed() -> void:
	capture_mouse()
	_ignore_mine_until_release = true


## Drops the stack in slot `index` as a small cache at the player's feet; ignored while placing.
func _on_drop_requested(index: int) -> void:
	if is_placing():
		return
	var counts := backpack.drop_slot(index)
	if not counts.is_empty():
		stack_dropped.emit(position, counts)


## The first-person camera.
func get_camera() -> Camera3D:
	return _camera


## True while a recipe is selected, which turns mining input into placing.
func is_placing() -> bool:
	return build_menu.selected_recipe != ""


## Moves the player to (x, z) on the ground, looking along `yaw_deg` (0 faces -z,
## 180 faces +z) and `pitch_deg` (negative looks down).
func place(at: Vector2, yaw_deg: float, pitch_deg: float) -> void:
	position = Vector3(at.x, _terrain.height_at(at.x, at.y), at.y)
	_yaw = deg_to_rad(yaw_deg)
	_pitch = deg_to_rad(pitch_deg)
	rotation.y = _yaw
	_head.rotation.x = _pitch
	_velocity_xz = Vector2.ZERO
	_velocity_y = 0.0
	_grounded = true


## Locks or unlocks all player input (movement, look, mining, building, the habitat panels) while a
## unit's signal is lost; locking also closes the menus and drops a selected recipe.
func set_input_locked(locked: bool) -> void:
	set_physics_process(not locked)
	set_process_unhandled_input(not locked)
	build_menu.set_process_unhandled_input(not locked)
	inventory_panel.set_process_unhandled_input(not locked)
	transfer_screen.set_process_unhandled_input(not locked)
	fabricator_screen.set_process_unhandled_input(not locked)
	if locked:
		transfer_screen.close()
		fabricator_screen.close()
		build_menu.set_open(false)
		build_menu.selected_recipe = ""
		terminal_panel.set_open(false)
		inventory_panel.set_open(false)
		hud.refuel_prompt = false
		hud.storage_prompt = ""
		hud.terminal_prompt = false


## A new unit: back in the airlock cradle facing the door with full needs and input unlocked.
func wake(at: Vector2 = Vector2.INF) -> void:
	position = _habitat.spawn_position() if not at.is_finite() else Vector3(at.x, _terrain.height_at(at.x, at.y), at.y)
	_yaw = PI
	_pitch = 0.0
	rotation.y = _yaw
	_head.rotation.x = _pitch
	_velocity_xz = Vector2.ZERO
	_velocity_y = 0.0
	_grounded = true
	needs.refill()
	set_input_locked(false)


## Capturing warps the cursor to the window centre, and that warp can arrive as one large
## mouse-motion event that would spin the view; motion is ignored for a few frames.
func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_look_ignored_until_frame = Engine.get_process_frames() + LOOK_SETTLE_FRAMES


func _unhandled_input(event: InputEvent) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed(&"release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed(&"interact") and captured and _dispenser_distance() <= needs.dispenser_range:
		needs.refuel()
		refuelled.emit()
	elif event.is_action_pressed(&"interact") and captured and _terminal_distance() <= _terminal_range:
		build_menu.set_open(false)
		inventory_panel.set_open(false)
		terminal_panel.set_open(true)
	elif event.is_action_pressed(&"interact") and captured and not _storage_at_hand().is_empty():
		build_menu.set_open(false)
		inventory_panel.set_open(false)
		transfer_screen.open(_storage_at_hand())
	elif event.is_action_pressed(&"interact") and captured and _fabricator_distance() <= fabricator.interact_range:
		build_menu.set_open(false)
		inventory_panel.set_open(false)
		fabricator_screen.open()
	elif event is InputEventMouseButton and event.pressed and not captured:
		capture_mouse()
		_ignore_mine_until_release = true
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and captured and Engine.get_process_frames() >= _look_ignored_until_frame:
		var max_pitch := deg_to_rad(float(_move["max_pitch_deg"]))
		_yaw -= event.relative.x * float(_move["mouse_sensitivity"])
		_pitch = clampf(_pitch - event.relative.y * float(_move["mouse_sensitivity"]), -max_pitch, max_pitch)
		rotation.y = _yaw
		_head.rotation.x = _pitch


## Runs the fabricator's queue every frame, whether or not the player is near it or able to act.
func _process(delta: float) -> void:
	fabricator.update(delta)


func _physics_process(delta: float) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var dir := Vector2.ZERO
	var speed: float = equipment.boots_walk_speed if equipment.owns("boots") else float(_move["walk_speed"])
	if captured:
		dir = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		if Input.is_action_pressed(&"sprint"):
			speed *= float(_move["sprint_multiplier"])
	var wish := Vector3(dir.x, 0.0, dir.y).rotated(Vector3.UP, _yaw) * speed
	var accel: float = _move["ground_accel"] if _grounded else _move["air_accel"]
	_velocity_xz = _velocity_xz.move_toward(Vector2(wish.x, wish.z), accel * delta)
	if captured and _grounded and Input.is_action_just_pressed(&"jump"):
		_velocity_y = _move["jump_speed"]
		_grounded = false
	if inventory_panel.is_open and (build_menu.is_open or terminal_panel.is_open or transfer_screen.is_open \
			or fabricator_screen.is_open):
		inventory_panel.yield_to_other()
	_update_jetpack(delta, captured)
	_show_jet(jet_state == JetState.THRUSTING)
	_move_horizontal(_velocity_xz * delta)
	_move_vertical(delta)
	_update_mining(delta, captured)
	_update_foot_dust(captured and dir != Vector2.ZERO and Input.is_action_pressed(&"sprint"))
	var feet := Vector2(position.x, position.z)
	refresh_available()
	needs.update(delta, is_sheltered_at(feet), captured and dir != Vector2.ZERO and Input.is_action_pressed(&"sprint"),
		machines.in_field("o2gen", feet, needs.o2gen_radius), machines.in_field("heater", feet, needs.heater_radius))
	hud.heading_deg = fposmod(-rad_to_deg(_yaw), 360.0)
	var to_dispenser := _habitat.dispenser_position() + Vector3.UP * DISPENSER_CHEST - _camera.global_position
	hud.terminal_prompt = _terminal_distance() <= _terminal_range and not terminal_panel.is_open
	var at_hand := _storage_at_hand()
	hud.storage_prompt = _storage_prompt % str(at_hand["label"]).to_upper() \
		if not at_hand.is_empty() and not transfer_screen.is_open else ""
	if at_hand.is_empty() and _fabricator_distance() <= fabricator.interact_range and not fabricator_screen.is_open:
		hud.storage_prompt = _fabricator_prompt
	hud.refuel_prompt = _dispenser_distance() <= needs.dispenser_range \
		and to_dispenser.normalized().dot(-_camera.global_basis.z) >= DISPENSER_AIM_DOT


## The nearest storage unit within interact range, or empty.
func _storage_at_hand() -> Dictionary:
	return storage.nearest(Vector2(position.x, position.z), storage.interact_range)


## Horizontal distance to the log terminal.
func _terminal_distance() -> float:
	var at := _habitat.terminal_position()
	return Vector2(position.x, position.z).distance_to(Vector2(at.x, at.z))


## Horizontal distance to the fabricator.
func _fabricator_distance() -> float:
	var at := _habitat.fabricator_position()
	return Vector2(position.x, position.z).distance_to(Vector2(at.x, at.z))


## Horizontal distance to the nutrient dispenser.
func _dispenser_distance() -> float:
	var at := _habitat.dispenser_position()
	return Vector2(position.x, position.z).distance_to(Vector2(at.x, at.z))


func _move_horizontal(step: Vector2) -> void:
	if step == Vector2.ZERO:
		return
	var from := Vector2(position.x, position.z)
	var candidates: Array[Vector2] = [from + step, from + Vector2(step.x, 0.0), from + Vector2(0.0, step.y)]
	var keep_velocity: Array[Vector2] = [Vector2.ONE, Vector2(1.0, 0.0), Vector2(0.0, 1.0)]
	for i in candidates.size():
		if candidates[i] == from:
			continue
		var to := _clamp_to_world(_push_out_of_bodies(candidates[i], from))
		if to != from and _can_step(from, to):
			position.x = to.x
			position.z = to.y
			_velocity_xz *= keep_velocity[i]
			return
	_velocity_xz = Vector2.ZERO


## Keeps the body out of every shelter's dome wall; the doorway on the +z side is open.
func _resolve_shelters(to: Vector2, from: Vector2, radius: float) -> Vector2:
	var wall := MachineModels.SHELTER_RADIUS
	for entry: Dictionary in machines.list:
		if entry["id"] != _shelter_id:
			continue
		var centre := Vector2(entry["x"], entry["z"])
		var p := to - centre
		if absf(p.length() - wall) >= radius or p.length() < 0.0001:
			continue
		var local := p.rotated(int(entry.get("turns", 0)) * PI * 0.5)
		if local.y > 0.0 and absf(local.x) < MachineModels.SHELTER_DOOR_HALF_WIDTH - radius:
			continue
		var target := wall - radius if (from - centre).length() < wall else wall + radius
		to = centre + p.normalized() * target
	return to


func _push_out_of_bodies(to: Vector2, from: Vector2) -> Vector2:
	var radius: float = _move["body_radius"]
	to = _habitat.resolve(to, from, radius)
	to = _resolve_shelters(to, from, radius)
	for node in get_tree().get_nodes_in_group(&"deposits"):
		var deposit := node as Deposit
		var at := Vector2(deposit.global_position.x, deposit.global_position.z)
		var offset := to - at
		var reach := deposit.collide_radius + radius
		if offset.length() < reach and offset.length() > 0.0001:
			to = at + offset.normalized() * reach
	return to


func _clamp_to_world(to: Vector2) -> Vector2:
	return _terrain.clamp_to_play_area(to)


## False when the ground at, or a probe distance ahead of, `to` rises above the
## feet by more than a step.
func _can_step(from: Vector2, to: Vector2) -> bool:
	var move := to - from
	if move.length_squared() < 0.0000001:
		return true
	var ahead := to + move.normalized() * float(_move["step_probe"])
	var rise := maxf(_terrain.height_at(to.x, to.y), _terrain.height_at(ahead.x, ahead.y)) - position.y
	return rise <= float(_move["step_height"])


func _move_vertical(delta: float) -> void:
	var ground := _terrain.height_at(position.x, position.z)
	if _grounded and position.y - ground > float(_move["step_height"]):
		_grounded = false
	if _grounded:
		position.y = ground
		_velocity_y = 0.0
		return
	_velocity_y -= float(_move["gravity"]) * delta
	position.y += _velocity_y * delta
	if position.y <= ground:
		position.y = ground
		landed.emit(-_velocity_y)
		_velocity_y = 0.0
		_grounded = true


## Thrust while jump is held in the air, up to `jet_max_seconds` per airtime and only with fuel carried.
## Thrust seconds add up across airtimes and each `jet_seconds_per_fuel` of them removes one whole unit.
func _update_jetpack(delta: float, captured: bool) -> void:
	if _grounded:
		_jet_seconds = 0.0
		jet_state = JetState.IDLE
		return
	if jet_state == JetState.SPENT or not equipment.owns("jetpack"):
		return
	var fuel := equipment.jet_fuel
	if not (captured and Input.is_action_pressed(&"jump")) or int(carried[fuel]) <= 0:
		jet_state = JetState.IDLE
		return
	var step := minf(delta, equipment.jet_max_seconds - _jet_seconds)
	_velocity_y += equipment.jet_thrust * step
	_jet_seconds += step
	_jet_burn += step
	jet_state = JetState.THRUSTING
	if _jet_burn >= equipment.jet_seconds_per_fuel - BURN_EPSILON:
		_jet_burn = maxf(_jet_burn - equipment.jet_seconds_per_fuel, 0.0)
		backpack.remove(fuel, 1)
	if _jet_seconds >= equipment.jet_max_seconds or int(carried[fuel]) <= 0:
		jet_state = JetState.SPENT


## Builds the foot dust, the mining dust puff and the jetpack flames with their glow from `effects`.
func _build_effects() -> void:
	var puff := SphereMesh.new()
	puff.radius = PUFF_RADIUS
	puff.height = PUFF_RADIUS * 2.0
	puff.radial_segments = 5
	puff.rings = 3
	var soft := StandardMaterial3D.new()
	soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.vertex_color_use_as_albedo = true
	var mining: Dictionary = _fx["mining"]
	_spray_dust = _make_particles(int(mining["dust_amount"]), mining["dust_lifetime"], mining["dust_speed"],
		mining["dust_size"], mining["dust_spread"], _puff_ramp, puff, soft)
	_spray_dust.top_level = true
	_spray_dust.one_shot = true
	_spray_dust.explosiveness = 1.0
	_spray_dust.emitting = false
	var foot: Dictionary = _fx["foot_dust"]
	var tint := Color(foot["color"])
	var foot_ramp := Gradient.new()
	foot_ramp.colors = PackedColorArray([Color(tint, float(foot["alpha"])), Color(tint, 0.0)])
	_foot_dust = _make_particles(int(foot["amount"]), foot["lifetime"], foot["speed"], foot["size"], foot["spread"],
		foot_ramp, puff, soft)
	_foot_dust.top_level = true
	_foot_dust.emitting = false
	var jet: Dictionary = _fx["jetpack"]
	var names: Array = jet["colors"]
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in names.size():
		offsets.append(float(i) / float(names.size() - 1))
		colors.append(Color(names[i]))
	var flame_ramp := Gradient.new()
	flame_ramp.offsets = offsets
	flame_ramp.colors = colors
	var hot := soft.duplicate() as StandardMaterial3D
	hot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var nozzles: Array = jet["nozzles"]
	var centre := Vector3.ZERO
	for nozzle: Array in nozzles:
		var flame := _make_particles(int(jet["amount"]), jet["lifetime"], jet["speed"], jet["size"], jet["spread"],
			flame_ramp, puff, hot)
		flame.position = Vector3(nozzle[0], nozzle[1], nozzle[2])
		flame.direction = Vector3.DOWN
		flame.local_coords = true
		flame.emitting = false
		_jet_flames.append(flame)
		centre += flame.position / float(nozzles.size())
	_jet_light = OmniLight3D.new()
	_jet_light.position = centre
	_jet_light.light_color = Color(jet["light_color"])
	_jet_light.light_energy = jet["light_energy"]
	_jet_light.omni_range = jet["light_range"]
	_jet_light.visible = false
	add_child(_jet_light)


func _make_particles(amount: int, lifetime: float, speed: Array, size: Array, spread: float, ramp: Gradient,
		mesh: Mesh, material: Material) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.direction = Vector3.UP
	particles.spread = spread
	particles.gravity = Vector3.ZERO
	particles.initial_velocity_min = speed[0]
	particles.initial_velocity_max = speed[1]
	particles.scale_amount_min = size[0]
	particles.scale_amount_max = size[1]
	particles.color_ramp = ramp
	particles.mesh = mesh
	particles.material_override = material
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles


func _show_jet(on: bool) -> void:
	if _jet_light.visible == on:
		return
	_jet_light.visible = on
	for flame in _jet_flames:
		flame.emitting = on


## Dust rises at the feet while walking on open ground (not under the habitat or a shelter); sprinting
## runs it `sprint_scale` times faster, so it kicks up more.
func _update_foot_dust(sprinting: bool) -> void:
	var cfg: Dictionary = _fx["foot_dust"]
	var walking := _grounded and _velocity_xz.length() >= float(cfg["min_speed"]) \
		and not is_sheltered_at(Vector2(position.x, position.z))
	_foot_dust.global_position = global_position
	_foot_dust.speed_scale = float(cfg["sprint_scale"]) if sprinting else 1.0
	if _foot_dust.emitting != walking:
		_foot_dust.emitting = walking


## Chips take the struck deposit's colour, darker and lighter by `effects.mining.shade`; the dust puff is
## the lighter tone, fading out.
func _tint_spray(color: Color) -> void:
	var shade: float = _fx["mining"]["shade"]
	_chip_ramp.colors = PackedColorArray([color.darkened(shade), color, color.lightened(shade)])
	var dust := color.lightened(shade)
	_puff_ramp.colors = PackedColorArray([Color(dust, float(_fx["mining"]["dust_alpha"])), Color(dust, 0.0)])


func _update_mining(delta: float, captured: bool) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	var held := captured and not build_menu.is_open and not terminal_panel.is_open and not inventory_panel.is_open and not transfer_screen.is_open and not is_placing() and Input.is_action_pressed(&"mine")
	if _ignore_mine_until_release:
		_ignore_mine_until_release = held
		return
	if not held or _cooldown > 0.0:
		return
	var origin := _camera.global_position
	var aim := -_camera.global_basis.z
	var best: Deposit = null
	var best_distance: float = _mining["range"]
	for node in get_tree().get_nodes_in_group(&"deposits"):
		var deposit := node as Deposit
		var distance := deposit.ray_distance(origin, aim)
		if distance >= 0.0 and distance <= best_distance:
			best = deposit
			best_distance = distance
	if best == null:
		return
	_cooldown = _mining["interval"]
	if backpack.free_for(best.type) - int(_incoming.get(best.type, 0)) <= 0:
		show_backpack_full()
		return
	var hit := origin + aim * best_distance
	var type := best.type
	var color := best.color
	var freed := best.strike(float(_mining["interval"]))
	_crunch.pitch_scale = randf_range(0.85, 1.15)
	_crunch.play()
	_tint_spray(color)
	_spray.global_position = hit
	_spray.direction = -aim + Vector3.UP * 0.6
	_spray.restart()
	_spray_dust.global_position = hit
	_spray_dust.restart()
	if freed:
		_incoming[type] += 1
		_throw_pieces(hit, type, color)


func _throw_pieces(start: Vector3, type: String, color: Color) -> void:
	for i in 3:
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3.ONE * (0.2 if i == 0 else 0.1)
		piece.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		piece.material_override = mat
		get_parent().add_child(piece)
		var from := start + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.3), randf_range(-0.2, 0.2))
		piece.global_position = from
		var tween := piece.create_tween()
		tween.tween_method(_fly_piece.bind(piece, from), 0.0, 1.0, float(_mining["piece_flight_time"])) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if i == 0:
			tween.tween_callback(_collect.bind(type))
		tween.tween_callback(piece.queue_free)


func _fly_piece(t: float, piece: Node3D, from: Vector3) -> void:
	var target := _camera.global_position + Vector3.DOWN * 0.3
	piece.global_position = from.lerp(target, t) + Vector3.UP * sin(t * PI) * 0.4
	piece.rotation += Vector3(0.2, 0.3, 0.1)


func _collect(type: String) -> void:
	_incoming[type] -= 1
	if backpack.add(type, 1) == 0:
		show_backpack_full()
		return
	unit_collected.emit(type, carried[type])


## A short filtered-noise burst with a decaying envelope; audio only, so it uses its own generator.
func _make_crunch() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.16)
	var noise := RandomNumberGenerator.new()
	noise.seed = 1
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		var t := float(i) / count
		low += (noise.randf_range(-1.0, 1.0) - low) * 0.3
		var crackle := noise.randf_range(-1.0, 1.0) if noise.randf() < 0.03 else 0.0
		var sample := (low * 1.8 + crackle) * pow(1.0 - t, 3.0)
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream
