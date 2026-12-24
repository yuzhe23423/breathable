class_name Player
extends CharacterBody3D
## First-person player: walks, looks, sprints and jumps over the crater height field,
## and chips deposits while mining is held. Movement is kinematic against the analytic
## ground (`Terrain.height_at`), so a step taller than `step_height` blocks the way.
##
## Equipment, made at a fabricator and equipped from the backpack, changes movement: the servo boots raise the walk speed and the jetpack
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

## Station key of the fabricator fitted in the pod from the fabricator kit.
const POD_FABRICATOR := "fabricator"
## Emitted when the player touches down after falling, with the downward speed in m/s.
signal landed(speed: float)

const LOOK_SETTLE_FRAMES := 10
## Cosine of the widest angle off the crosshair that still counts as aiming at the dispenser.
const DISPENSER_AIM_DOT := 0.8
const DISPENSER_CHEST := 1.0
## How squarely (cosine) the walk must point at the hopper's ladder, which faces +z, to climb it.
## Capsule height above the eyes, so the head stays inside the body on the planet.
const _HEAD_ROOM := 0.15
const LADDER_PUSH_DOT := 0.5
## Slack when comparing summed frame deltas against the jetpack's per-fuel seconds.
const BURN_EPSILON := 0.0001
const PUFF_WIDTH := 0.42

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
## Storage crates and the pod locker.
var storage: Storage
## Units of each material the player can spend here: the backpack plus every storage in pull range. Refreshed
## each physics frame and after every payment; read it, never write it.
var available: Dictionary = {}
## The storage transfer screen (E at a crate or the locker).
var transfer_screen: TransferScreen
## The hopper screen (E at the hopper): its fuel tank and cargo hold.
var hopper_screen: HopperScreen
## The current site's earlier-unit wreck, or null where there is none.
var wreck: Wreck
## The full-screen map (built by the crater once the world is placed).
var map_screen: MapScreen
## The globe screen (FLY on the hopper screen), set by the crater; null until then.
var globe_screen: GlobeScreen
## The pod fabricator's queue (`stations[POD_FABRICATOR]`), null until the fabricator kit is fitted in the pod.
var fabricator: Fabricator
## The fabricator screen (`station_screens["fabricator"]`).
var fabricator_screen: FabricatorScreen
## Every station's queue by station key: the pod fabricator under `POD_FABRICATOR`, placed ones by
## `BasePieces.station_key`.
var stations: Dictionary[String, Fabricator] = {}
## Share of power each station gets from its grid (0..1), written by `PowerGrid`; a station runs at that speed.
var station_share: Dictionary[String, float] = {}
## Every station's screen by station id (E at the station).
var station_screens: Dictionary[String, FabricatorScreen] = {}
## Stations placed on base floors by `BasePieces.station_key`: their base entries. A placed fabricator, smelter or
## assembler also has its queue and screen under that key in `stations` and `station_screens`.
var placed: Dictionary[String, Dictionary] = {}
## Renders of every machine, material and equipment piece shared by the menus.
var item_icons: ItemIcons
## Oxygen, warmth and hunger.
var needs: Needs
## Build recipes with their built counts.
var recipes: Recipes
## Placed machines (plain data).
var machines: Machines
## The base pieces and their sealed rooms (set by the crater); null before that.
var base: BasePieces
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
## The pod terminal's log panel; mining is ignored while it is open.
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
var _pod: DropPod
var _shelter_id: String
var _pod_cfg: Dictionary
var _no_room := Backpack.new(0, {})
var _shelter_radius: float
var _travel: Dictionary
var _storage_prompt: String
var _station_cfg: Dictionary
var _base_cfg: Dictionary
var _types: Dictionary
var _grids_cfg: Dictionary
var _food: Dictionary
## Movement on the spherical Mars (ADR-0002), or null on the flat sites.
var planet: PlanetWalker = null
## The current site's frame: turns the body's world position into the site's local map.
var site_frame := SiteFrame.flat()
## The site the player is in (`enter_site`); its deposits are the ones the player meets. Null until a site is
## entered: then every deposit in the tree counts (the flat game, where only the current site is in it).
var current_site: SiteWorld
var _fly_key := KEY_NONE
var _yaw: float = PI
var _pitch: float = 0.0
var _velocity_xz: Vector2 = Vector2.ZERO
var _velocity_y: float = 0.0
var _grounded: bool = true
## True while the body climbs the hopper's ladder.
var _climbing := false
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
func setup(tuning: Dictionary, terrain: Terrain, pod: DropPod, terminal_logs: Dictionary) -> void:
	_move = tuning["player"]
	_mining = tuning["mining"]
	_terrain = terrain
	_pod = pod
	_pod_cfg = tuning["pod"]
	position = pod.spawn_position()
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
	hud.sheltered = func() -> bool: return is_sheltered_at(site_feet())
	hud.needs = needs
	hud.camera = _camera
	recipes = Recipes.new(tuning["recipes"])
	machines = Machines.new(tuning["recipes"]["list"], tuning["placement"]["grid"])
	_shelter_id = tuning["shelter"]["recipe"]
	_shelter_radius = tuning["shelter"]["radius"]
	_travel = tuning["travel"]
	equipment = Equipment.new(tuning["equipment"])
	storage = Storage.new(tuning["storage"], types.keys())
	storage.use_hold(_travel)
	machines.machine_added.connect(storage.on_machine_added)
	machines.machine_removed.connect(storage.on_machine_removed)
	var locker_at := pod.locker_position()
	var locker: Backpack = storage.add_locker(Vector2(locker_at.x, locker_at.z), int(_pod_cfg["locker_slots"]))["box"]
	for item: String in _pod_cfg["starter_kit"]:
		locker.add(item, int(_pod_cfg["starter_kit"][item]))
	_storage_prompt = tuning["storage"]["prompt_format"]
	_station_cfg = tuning["stations"]
	_base_cfg = tuning["base"]
	_types = types
	_grids_cfg = tuning["grids"]
	_food = tuning["food"]
	refresh_available()
	build_menu.setup(recipes, available, hud, types, tuning["recipes"]["tabs"], _on_inventory_closed)
	build_menu.backpack_counts = carried
	build_menu.from_storage_format = tuning["storage"]["from_storage_format"]
	terminal_panel = TerminalPanel.new()
	inventory_panel = InventoryPanel.new()
	transfer_screen = TransferScreen.new()
	hopper_screen = HopperScreen.new()
	toasts = ToastStack.new()
	var overlays: Array[Control] = [terminal_panel, inventory_panel, transfer_screen, hopper_screen]
	for screen: FabricatorScreen in station_screens.values():
		overlays.append(screen)
	overlays.append(toasts)
	for overlay: Control in overlays:
		overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Hud.add_child(overlay)
	terminal_panel.setup(terminal_logs, hud)
	inventory_panel.setup(backpack, hud, types, _on_inventory_closed, equipment, recipes, available)
	inventory_panel.equip_requested.connect(equip)
	inventory_panel.unequip_requested.connect(unequip)
	inventory_panel.drop_requested.connect(_on_drop_requested)
	inventory_panel.foods = _food["foods"]
	inventory_panel.eat_requested.connect(eat)
	inventory_panel.usables = [_pod_cfg["kit_id"], _pod_cfg["canister_id"]]
	inventory_panel.use_requested.connect(use_item)
	transfer_screen.setup(backpack, hud, types, _full_message, tuning["storage"]["full_message"], _on_inventory_closed)
	hopper_screen.setup(backpack, hud, types, _full_message, tuning["storage"]["full_message"], _on_inventory_closed)
	hopper_screen.use_travel(_travel)
	for id: String in stations:
		station_screens[id].setup(stations[id], hud, types, available, pay, _station_cfg[id], _on_inventory_closed)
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
	hopper_screen.use_icons(item_icons, tuning["grids"])
	for screen: FabricatorScreen in station_screens.values():
		screen.use_icons(item_icons, tuning["grids"])
	backpack.changed.connect(_on_backpack_changed)
	toasts.setup(tuning["terraform"]["toast_seconds"], int(tuning["hud"]["toast_max_visible"]), tuning["hud"]["toast_max_width"])
	hud.toasts = toasts
	_terminal_range = tuning["terraform"]["terminal_range"]
	_spray.amount = int(_mining["spray_count"])
	_spray.gravity = Vector3(0.0, -float(_move["gravity"]), 0.0)
	_fx = tuning["effects"]
	_spray.mesh = RockShapes.shape(RockShapes.Size.PEBBLE, 0)
	_spray_material.vertex_color_use_as_albedo = true
	_spray_material.vertex_color_is_srgb = true
	_spray_material.roughness = 1.0
	_spray.material_override = _spray_material
	_spray.scale_amount_min = _fx["mining"]["chip_size"][0]
	_spray.scale_amount_max = _fx["mining"]["chip_size"][1]
	_chip_ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_chip_ramp.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	_spray.color_initial_ramp = _chip_ramp
	_build_effects()
	_crunch.stream = _make_crunch()
	capture_mouse()


## True while the player stands inside the pod dome.
func is_indoors() -> bool:
	return _pod != null and _pod.contains(site_feet())


## A queue for station `id` from its `stations` block; a fabricator also makes every equipment piece, each locked
## until its unlock percent.
func _make_station(id: String, key: String) -> Fabricator:
	var cfg: Dictionary = _station_cfg[id]
	var overflow := func() -> Backpack: return _overflow_box(key)
	if id != "fabricator":
		return Fabricator.new(cfg, backpack, overflow)
	cfg = cfg.duplicate()
	var list: Array = cfg["recipes"].duplicate()
	for piece: String in equipment.ids:
		list.append({"id": piece, "cost": equipment.cost_of(piece), "seconds": equipment.craft_seconds, "units": 1})
	cfg["recipes"] = list
	var fab := Fabricator.new(cfg, backpack, overflow)
	for piece: String in equipment.ids:
		fab.unlocks[piece] = equipment.unlock_percent(piece)
	fab.locked_format = equipment.locked_format
	return fab


## Sets up the placed station `entry` when base piece `entry` is one: a queue and screen, or a storage locker
## unit; connect it to `BasePieces.piece_added`.
func on_piece_added(entry: Dictionary) -> void:
	var kind: String = BasePieces.STATION_KINDS.get(entry["id"], "")
	if kind == "":
		return
	var key := BasePieces.station_key(entry)
	entry["key"] = key
	placed[key] = entry
	if kind == "locker":
		storage.add_station_locker(entry, _base_cfg["locker_label_text"])
	elif kind == "queue":
		_add_station(entry["id"], key)


## Fits the fabricator in the pod's slot (what the fabricator kit does there): its queue, screen and model.
func add_pod_fabricator() -> void:
	if stations.has(POD_FABRICATOR):
		return
	_add_station("fabricator", POD_FABRICATOR)
	fabricator = stations[POD_FABRICATOR]
	fabricator_screen = station_screens[POD_FABRICATOR]
	_pod.show_fabricator()


## Uses one `type` from the backpack: the O₂ canister refills oxygen by `pod.canister_o2`, the fabricator kit fits
## a fabricator in the pod's slot or on the sealed-room floor underfoot for free. Returns false, using nothing,
## when it cannot be used here.
func use_item(type: String) -> bool:
	if backpack.count(type) <= 0:
		return false
	if type == _pod_cfg["canister_id"]:
		needs.o2 = minf(needs.o2 + float(_pod_cfg["canister_o2"]), needs.o2_max)
		hud.show_message(_pod_cfg["canister_message"])
	elif type != _pod_cfg["kit_id"] or not _fit_kit():
		return false
	backpack.remove(type, 1)
	return true


func _fit_kit() -> bool:
	var feet := site_feet()
	if _pod != null and _pod.contains(feet):
		if stations.has(POD_FABRICATOR):
			hud.show_message(_pod_cfg["kit_taken_message"])
			return false
		add_pod_fabricator()
		hud.show_message(_pod_cfg["kit_pod_message"])
		return true
	if base == null or not base.sealed_at(feet, site_position().y):
		hud.show_message(_pod_cfg["kit_reason"])
		return false
	var spot := base.snap("fabricator", site_position(), 0)
	var reason := base.check(spot)
	if reason != "":
		hud.show_message(reason.to_upper())
		return false
	base.add(spot)
	hud.show_message(_pod_cfg["kit_room_message"])
	return true


func _add_station(id: String, key: String) -> void:
	stations[key] = _make_station(id, key)
	var screen := FabricatorScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Hud.add_child(screen)
	$Hud.move_child(screen, toasts.get_index())
	screen.setup(stations[key], hud, _types, available, pay, _station_cfg[id], _on_inventory_closed)
	screen.use_icons(item_icons, _grids_cfg)
	station_screens[key] = screen


## The box of the storage unit nearest station `key` within `storage.pull_range`, where its finished parts go when
## the backpack is full; a box with no slots when none is in range, so the station holds its output.
func _overflow_box(key: String) -> Backpack:
	var at := station_position(key)
	var near := storage.in_range(Vector2(at.x, at.z), storage.pull_range)
	return near[0]["box"] if not near.is_empty() else _no_room


## Takes down the placed station `entry`: what its queued jobs were paid goes to the entry's `queued` (refunded
## with it) and a locker's contents to its `spill`; connect it to `BasePieces.piece_removed`.
func on_piece_removed(entry: Dictionary) -> void:
	var key: String = entry.get("key", "")
	if not placed.has(key):
		return
	placed.erase(key)
	if stations.has(key):
		var queued: Dictionary = entry.get_or_add("queued", {})
		for job: Dictionary in stations[key].jobs:
			for material: String in job["paid"]:
				queued[material] = int(queued.get(material, 0)) + int(job["paid"][material])
		station_screens[key].close()
		station_screens[key].queue_free()
		stations.erase(key)
		station_screens.erase(key)
		station_share.erase(key)
	storage.on_machine_removed(entry)


## Station id of station key `key` (the pod fabricator's key is its id).
func kind_of(key: String) -> String:
	return placed[key]["id"] if placed.has(key) else key


## World position of the base of station `key`, placed or in the pod.
func station_position(key: String) -> Vector3:
	if placed.has(key):
		return Vector3(placed[key]["x"], placed[key]["y"], placed[key]["z"])
	return _pod.fabricator_position()


## The nearest placed station whose kind is in `kinds` within `base.station_range` of the player, or empty.
func _placed_at_hand(kinds: Array) -> Dictionary:
	if not _can_reach():
		return {}
	var feet := site_feet()
	var best := float(_base_cfg.get("station_range", 0.0))
	var found := {}
	for entry: Dictionary in placed.values():
		var distance := feet.distance_to(Vector2(entry["x"], entry["z"]))
		if BasePieces.STATION_KINDS[entry["id"]] in kinds and distance <= best:
			best = distance
			found = entry
	return found


## The base entry of the nearest placed station of id `id`, or empty.
func nearest_placed(id: String) -> Dictionary:
	var feet := site_feet()
	var found := {}
	for entry: Dictionary in placed.values():
		if entry["id"] == id and (found.is_empty() or feet.distance_to(Vector2(entry["x"], entry["z"])) \
				< feet.distance_to(Vector2(found["x"], found["z"]))):
			found = entry
	return found


## Opens storage unit `unit` on its screen: the hopper screen for the hopper's hold, else the transfer screen.
func open_storage(unit: Dictionary) -> void:
	if storage.is_hold(unit):
		hopper_screen.open(unit)
	else:
		transfer_screen.open(unit)


## Opens the nearest placed station of id `id` (debug `--open`); false when none is placed.
func open_placed(id: String) -> bool:
	var found := nearest_placed(id)
	if found.is_empty():
		return false
	refresh_available()
	_use_placed(found)
	return true


func _use_placed(entry: Dictionary) -> void:
	build_menu.set_open(false)
	match BasePieces.STATION_KINDS[entry["id"]]:
		"queue":
			inventory_panel.set_open(false)
			station_screens[entry["key"]].open()
		"locker":
			inventory_panel.set_open(false)
			transfer_screen.open(storage.unit_of(entry))
		"terminal":
			inventory_panel.set_open(false)
			terminal_panel.set_open(true)


## True when the ground position `p` (x, z) is under the pod dome or within `shelter.radius` of a built
## outpost shelter, inside a sealed base room at the player's height, or on the floor of the hopper's cabin: oxygen
## and warmth refill there and the storm is shut out.
func is_sheltered_at(p: Vector2) -> bool:
	return (_pod != null and _pod.contains(p)) or machines.in_field(_shelter_id, p, _shelter_radius) \
		or (base != null and base.sealed_at(p, site_position().y)) or _in_cabin(p)


## Points the player at `site`'s ground, pod (null at a site without one), machines, storage and base; connect it to
## `SiteManager.site_changed`. The backpack and equipment stay as they are.
func enter_site(site: SiteWorld) -> void:
	current_site = site
	_terrain = site.terrain
	site_frame = site.frame
	_pod = site.pod
	wreck = site.wreck
	machines = site.machines
	storage = site.storage
	base = site.base
	refresh_available()


## True when the feet stand on the floor of a hopper cabin over ground point `p`.
func _in_cabin(p: Vector2) -> bool:
	var hopper := Hopper.cabin_at(machines.list, p, _travel)
	return not hopper.is_empty() and Hopper.on_cabin_floor(site_position().y, _terrain.height_at(hopper["x"], hopper["z"]))


## Recounts `available` for where the player stands.
func refresh_available() -> void:
	storage.fill_available(available, backpack, site_feet())


## Takes `cost` ({material: units}) from the backpack first, then from storage in pull range, nearest first,
## and recounts `available`. The caller checks `available` covers it.
func pay(cost: Dictionary) -> void:
	storage.take(cost, backpack, site_feet())
	refresh_available()


## Equips piece `id` from the backpack: it leaves the backpack, takes effect and shows its install line. Returns
## false (and changes nothing) when it is already equipped or not carried.
func equip(id: String) -> bool:
	if equipment.owns(id):
		hud.show_message(equipment.owned_message)
		return false
	if backpack.remove(id, 1) < 1:
		return false
	grant_equipment(id)
	hud.show_message(install_lines[id], equipment.install_seconds)
	return true


## Takes equipped piece `id` off into a free backpack slot. Refused with a message when the backpack has no room
## for it or, for the cargo rack, while its extra slots hold anything.
func unequip(id: String) -> bool:
	if not equipment.owns(id):
		return false
	if id == "rack":
		for i in range(_base_slots, backpack.slot_count()):
			if backpack.slots[i]["type"] != "":
				hud.show_message(equipment.rack_busy_message)
				return false
		backpack.set_slot_count(_base_slots)
	if backpack.add(id, 1) < 1:
		if id == "rack":
			backpack.set_slot_count(_base_slots + equipment.rack_slots)
		hud.show_message(_full_message)
		return false
	equipment.revoke(id)
	if id == "tank":
		needs.o2_max = Needs.MAX
		needs.o2 = minf(needs.o2, needs.o2_max)
	return true


## Shows the "backpack full" line on the visor.
func show_backpack_full() -> void:
	hud.show_message(_full_message)


## Eats one `type` (a `food.foods` id) from the backpack, restoring `food.restore` hunger and showing the eat
## message; refuses, with a message, when hunger is already full. Returns true when one was eaten.
func eat(type: String) -> bool:
	if not _food["foods"].has(type) or backpack.count(type) <= 0:
		return false
	if needs.hunger >= Needs.MAX:
		hud.show_message(_food["not_hungry_message"])
		return false
	backpack.remove(type, 1)
	needs.eat(float(_food["restore"]))
	hud.show_message(_food["eaten_format"] % [str(_types[type]["label"]).to_upper(), int(_food["restore"])])
	return true


## The first `food.foods` id with one in the backpack, or "".
func _carried_food() -> String:
	for type: String in _food["foods"]:
		if backpack.count(type) > 0:
			return type
	return ""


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
		stack_dropped.emit(site_position(), counts)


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
	if planet != null:
		var local := position
		planet.place(self, site_frame.to_world(local),
			site_frame.basis_at(local) * Vector3(-sin(_yaw), 0.0, -cos(_yaw)))
	_velocity_xz = Vector2.ZERO
	_velocity_y = 0.0
	_grounded = true


## Locks or unlocks all player input (movement, look, mining, building, the pod panels) while a
## unit's signal is lost; locking also closes the menus and drops a selected recipe.
func set_input_locked(locked: bool) -> void:
	set_physics_process(not locked)
	set_process_unhandled_input(not locked)
	build_menu.set_process_unhandled_input(not locked)
	inventory_panel.set_process_unhandled_input(not locked)
	transfer_screen.set_process_unhandled_input(not locked)
	hopper_screen.set_process_unhandled_input(not locked)
	if map_screen != null:
		map_screen.set_process_unhandled_input(not locked)
	if globe_screen != null:
		globe_screen.set_process_unhandled_input(not locked)
	for screen: FabricatorScreen in station_screens.values():
		screen.set_process_unhandled_input(not locked)
	if locked:
		transfer_screen.close()
		hopper_screen.close()
		for screen: FabricatorScreen in station_screens.values():
			screen.close()
		build_menu.set_open(false)
		build_menu.selected_recipe = ""
		terminal_panel.set_open(false)
		inventory_panel.set_open(false)
		if map_screen != null:
			map_screen.set_open(false)
		if globe_screen != null:
			globe_screen.close()
		hud.refuel_prompt = false
		hud.storage_prompt = ""
		hud.terminal_prompt = false


## A new unit: back in the airlock cradle facing the door with full needs and input unlocked.
func wake(at: Vector2 = Vector2.INF) -> void:
	position = _pod.spawn_position() if not at.is_finite() and _pod != null else Vector3(at.x, _terrain.height_at(at.x, at.y), at.y)
	if at.is_finite():
		position.y = maxf(position.y, _shelter_floor(at))
		if base != null:
			position.y = maxf(position.y, base.floor_top(at))
	if planet != null:
		var world := position if not at.is_finite() and _pod != null else site_frame.to_world(position)
		planet.place(self, world, site_frame.basis_at(site_frame.to_local(world)) * Vector3.BACK)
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
	elif event.is_action_pressed(&"interact") and captured and not _storage_at_hand().is_empty():
		build_menu.set_open(false)
		inventory_panel.set_open(false)
		open_storage(_storage_at_hand())
	elif event.is_action_pressed(&"interact") and captured and _station_at_hand() != "":
		build_menu.set_open(false)
		inventory_panel.set_open(false)
		station_screens[_station_at_hand()].open()
	elif event.is_action_pressed(&"interact") and captured and not inventory_panel.is_open and not terminal_panel.is_open \
			and not _placed_at_hand(["terminal"]).is_empty():
		_use_placed(_placed_at_hand(["terminal"]))
	elif event.is_action_pressed(&"interact") and captured and wreck_at_hand():
		use_wreck()
	elif event.is_action_pressed(&"interact") and captured and needs.hunger < Needs.MAX and _carried_food() != "":
		eat(_carried_food())
	elif event is InputEventMouseButton and event.pressed and not captured:
		capture_mouse()
		_ignore_mine_until_release = true
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and captured and Engine.get_process_frames() >= _look_ignored_until_frame:
		var max_pitch := deg_to_rad(float(_move["max_pitch_deg"]))
		_pitch = clampf(_pitch - event.screen_relative.y * float(_move["mouse_sensitivity"]), -max_pitch, max_pitch)
		_head.rotation.x = _pitch
		if planet != null:
			planet.turn(self, -event.screen_relative.x * float(_move["mouse_sensitivity"]))
		else:
			_yaw -= event.screen_relative.x * float(_move["mouse_sensitivity"])
			rotation.y = _yaw
	elif planet != null and event is InputEventKey and event.pressed and not event.echo and event.keycode == _fly_key:
		planet.flying = not planet.flying


## Runs every station's queue every frame, whether or not the player is near it or able to act.
func _process(delta: float) -> void:
	for id: String in stations:
		stations[id].update(delta * station_share.get(id, 1.0))


## True while any station's screen is open.
func station_open() -> bool:
	return station_screens.values().any(func(screen: FabricatorScreen) -> bool: return screen.is_open)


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
			or hopper_screen.is_open or station_open()):
		inventory_panel.yield_to_other()
	_update_jetpack(delta, captured)
	_show_jet(jet_state == JetState.THRUSTING)
	if planet != null:
		_move_on_planet(delta, dir, speed, accel, captured)
	else:
		_climbing = captured and _on_ladder(Vector2(wish.x, wish.z))
		_move_horizontal(_velocity_xz * delta)
		_move_vertical(delta)
	_update_mining(delta, captured)
	_update_foot_dust(captured and dir != Vector2.ZERO and Input.is_action_pressed(&"sprint"))
	var feet := site_feet()
	refresh_available()
	var room: Dictionary = base.room_at(feet, site_position().y) if base != null else {}
	var in_room: bool = not room.is_empty() and room["status"] == Rooms.Status.SEALED
	hud.room_status = base.status_text(room) if not room.is_empty() else ""
	hud.room_sealed = in_room
	needs.room_share = float(room.get("share", 1.0)) if in_room else 1.0
	needs.update(delta, is_sheltered_at(feet) and not in_room, captured and dir != Vector2.ZERO and Input.is_action_pressed(&"sprint"),
		machines.in_field("o2gen", feet, needs.o2gen_radius), machines.in_field("heater", feet, needs.heater_radius), in_room)
	if needs.hunger < float(_food["auto_below"]) and _carried_food() != "":
		eat(_carried_food())
	hud.heading_deg = planet.heading_deg(self) if planet != null else fposmod(-rad_to_deg(_yaw), 360.0)
	var to_dispenser := (_pod.refuel_position() if _pod != null else Vector3(INF, INF, INF)) + global_basis.y * DISPENSER_CHEST - _camera.global_position
	hud.terminal_prompt = false
	var at_hand := _storage_at_hand()
	hud.storage_prompt = _storage_prompt % str(at_hand["label"]).to_upper() \
		if not at_hand.is_empty() and not transfer_screen.is_open and not hopper_screen.is_open else ""
	var station := _station_at_hand()
	if at_hand.is_empty() and station != "" and not station_screens[station].is_open:
		hud.storage_prompt = _station_cfg[kind_of(station)]["prompt"]
	if hud.storage_prompt == "" and not _placed_at_hand(["terminal"]).is_empty():
		hud.terminal_prompt = not terminal_panel.is_open
	if hud.storage_prompt == "" and not hud.terminal_prompt and wreck_at_hand():
		hud.storage_prompt = wreck.prompt()
	hud.refuel_prompt = _dispenser_distance() <= needs.dispenser_range \
		and to_dispenser.normalized().dot(-_camera.global_basis.z) >= DISPENSER_AIM_DOT


## The body's position in the current site's local map (x east, z south, y the height of the feet).
func site_position() -> Vector3:
	return site_frame.to_local(global_position) if planet != null else position


## The feet's ground position (x, z) in the current site's local map.
func site_feet() -> Vector2:
	var at := site_position()
	return Vector2(at.x, at.z)


## Starts walking on the spherical Mars with `walker`: stands on the ground in direction `at` facing `heading`, the
## camera seeing out to `camera_far` metres; `fly_key` (a key name) toggles free flight.
func enter_planet(walker: PlanetWalker, at: Vector3, heading: Vector3, camera_far: float, fly_key: String) -> void:
	planet = walker
	_fly_key = OS.find_keycode_from_string(fly_key)
	_camera.far = camera_far
	walker.enter(self, at, heading, float(_move["body_radius"]), float(_move["eye_height"]) + _HEAD_ROOM)
	_grounded = false
	_velocity_y = 0.0


## Stands the player on the planet in direction `at`, facing compass `heading_deg` (0 north, 90 east) with the head
## at `pitch_deg` (negative looks down); `height` metres above the ground puts it in free flight there instead.
func place_on_planet(at: Vector3, heading_deg: float, pitch_deg: float, height: float = 0.0) -> void:
	var ll := PlanetFrame.lat_lon(at)
	var a := deg_to_rad(heading_deg)
	var forward := PlanetFrame.north_of(ll.x, ll.y) * cos(a) + PlanetFrame.east_of(ll.y) * sin(a)
	if absf(ll.x) > 89.9:
		forward = Vector3.RIGHT.slide(at.normalized()).normalized()
	planet.place(self, at, forward)
	planet.flying = height > 0.0
	global_position += global_position.normalized() * height
	_pitch = deg_to_rad(pitch_deg)
	_head.rotation.x = _pitch
	_velocity_y = 0.0
	_grounded = false


## The planet step: the jetpack and jumps act on the speed along the local up, which the walker carries.
func _move_on_planet(delta: float, dir: Vector2, speed: float, accel: float, captured: bool) -> void:
	planet.vertical_speed = _velocity_y
	planet.grounded = _grounded
	var lift := 0.0
	if captured and planet.flying:
		lift = Input.get_axis(&"sprint", &"jump")
	var landed_speed := planet.step(self, delta, dir, speed, accel, float(_move["gravity"]), _pitch, lift)
	_velocity_y = planet.vertical_speed
	_grounded = planet.grounded
	_climbing = false
	if landed_speed > 0.0:
		landed.emit(landed_speed)


## True when the current site's wreck is within its interact range of the feet.
func wreck_at_hand() -> bool:
	return _can_reach() and wreck != null and wreck.is_inside_tree() and wreck.in_reach(site_position())


## Presses E on the current site's wreck (`Wreck.use`): reads its plate, else salvages it into the backpack, and
## shows the result on the visor (the log line for `Wreck.read_seconds`).
func use_wreck() -> void:
	if wreck == null:
		return
	var reading := not wreck.is_read or wreck.salvaged
	var text := wreck.use(backpack)
	if reading:
		hud.show_message(text, wreck.read_seconds)
	else:
		hud.show_message(text)


## The nearest storage unit within interact range, or empty.
func _storage_at_hand() -> Dictionary:
	if not _can_reach():
		return {}
	return storage.nearest(site_feet(), storage.interact_range)


## False in free flight over the planet: the body can be far above what its feet are near in the local map, so
## nothing is within reach. Walking (and on the flat sites) the feet are on the ground and ranges read in the map.
func _can_reach() -> bool:
	return planet == null or not planet.flying



## Id of the nearest station within its interact range, or "" for none.
func _station_at_hand() -> String:
	if not _can_reach():
		return ""
	var feet := site_feet()
	var best := INF
	var found := ""
	for id: String in stations:
		var at := station_position(id)
		var distance := feet.distance_to(Vector2(at.x, at.z))
		if distance <= stations[id].interact_range and distance < best:
			best = distance
			found = id
	return found


## Horizontal distance to the nutrient dispenser.
func _dispenser_distance() -> float:
	if _pod == null or not _can_reach():
		return INF
	var at := _pod.refuel_position()
	return site_feet().distance_to(Vector2(at.x, at.z))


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


## Keeps the body out of every shelter's wall, off what stands on its deck and out from under a deck too high to step on.
func _resolve_shelters(to: Vector2, from: Vector2, radius: float) -> Vector2:
	for entry: Dictionary in machines.list:
		if entry["id"] != _shelter_id:
			continue
		var centre := Vector2(entry["x"], entry["z"])
		var turn := int(entry.get("turns", 0)) * PI * 0.5
		to = centre + Shelter.resolve((to - centre).rotated(turn), (from - centre).rotated(turn), radius,
			position.y - _shelter_foot(entry), float(_move["step_height"])).rotated(-turn)
	return to


## Height of the deck or steps of a shelter at `at` (x, z), or -INF where there is none or it lies higher than `most`.
func _shelter_floor(at: Vector2, most := INF) -> float:
	var top := -INF
	for entry: Dictionary in machines.list:
		if entry["id"] != _shelter_id:
			continue
		var local := (at - Vector2(entry["x"], entry["z"])).rotated(int(entry.get("turns", 0)) * PI * 0.5)
		var floor_y := _shelter_foot(entry) + Shelter.floor_at(local)
		if floor_y <= most:
			top = maxf(top, floor_y)
	return top


## Height at which shelter `entry` stands.
func _shelter_foot(entry: Dictionary) -> float:
	return float(entry.get("y", _terrain.height_at(entry["x"], entry["z"])))


func _push_out_of_bodies(to: Vector2, from: Vector2) -> Vector2:
	var radius: float = _move["body_radius"]
	if _pod != null:
		to = _pod.resolve(to, from, radius)
	if wreck != null:
		to = wreck.resolve(to, radius)
	to = _resolve_shelters(to, from, radius)
	var hopper := Hopper.find(machines.list, _travel)
	if not hopper.is_empty():
		var centre := Vector2(hopper["x"], hopper["z"])
		to = centre + Hopper.resolve(to - centre, from - centre, radius, position.y - _cabin_floor(hopper),
			float(_move["step_height"]))
	if base != null:
		to = base.resolve(to, from, radius, position.y)
	for node in SiteWorld.group_in(current_site, self, &"deposits"):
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
	var ground := maxf(_terrain.height_at(position.x, position.z),
		_shelter_floor(Vector2(position.x, position.z), position.y + float(_move["step_height"])))
	if base != null:
		ground = maxf(ground, base.ground_at(Vector2(position.x, position.z), position.y, float(_move["step_height"])))
	var hopper := Hopper.find(machines.list, _travel)
	if not hopper.is_empty():
		var floor_y := _cabin_floor(hopper)
		if Hopper.stands_on_floor(Vector2(position.x - hopper["x"], position.z - hopper["z"]), position.y - floor_y,
				float(_move["step_height"])):
			ground = maxf(ground, floor_y)
		if _climbing:
			position.y = minf(position.y + float(_travel["ladder_speed"]) * delta, floor_y)
			_velocity_y = 0.0
			_grounded = false
			return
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


## Height of the floor of the cabin of hopper entry `hopper`.
func _cabin_floor(hopper: Dictionary) -> float:
	return _terrain.height_at(hopper["x"], hopper["z"]) + MachineModels.HOPPER_CABIN_FLOOR


## True when the body stands against the hopper's ladder below its cabin floor and walks (`wish`) toward it.
func _on_ladder(wish: Vector2) -> bool:
	var hopper := Hopper.find(machines.list, _travel)
	if hopper.is_empty() or wish.length_squared() < 0.0001 or position.y >= _cabin_floor(hopper):
		return false
	var local := Vector2(position.x - hopper["x"], position.z - hopper["z"])
	return Hopper.at_ladder(local, _move["body_radius"]) and wish.normalized().dot(Vector2(0.0, -1.0)) >= LADDER_PUSH_DOT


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
	var mining: Dictionary = _fx["mining"]
	_spray_dust = _make_particles(int(mining["dust_amount"]), mining["dust_lifetime"], mining["dust_speed"],
		mining["dust_size"], mining["dust_spread"], _puff_ramp, Surfaces.puff())
	_spray_dust.top_level = true
	_spray_dust.one_shot = true
	_spray_dust.explosiveness = 1.0
	_spray_dust.emitting = false
	var foot: Dictionary = _fx["foot_dust"]
	var tint := Color(foot["color"])
	var foot_ramp := Gradient.new()
	foot_ramp.colors = PackedColorArray([Color(tint, float(foot["alpha"])), Color(tint, 0.0)])
	_foot_dust = _make_particles(int(foot["amount"]), foot["lifetime"], foot["speed"], foot["size"], foot["spread"],
		foot_ramp, Surfaces.puff())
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
	var nozzles: Array = jet["nozzles"]
	var centre := Vector3.ZERO
	for nozzle: Array in nozzles:
		var flame := _make_particles(int(jet["amount"]), jet["lifetime"], jet["speed"], jet["size"], jet["spread"],
			flame_ramp, Surfaces.fire())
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
		material: Material) -> CPUParticles3D:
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
	Surfaces.dress_particles(particles, PUFF_WIDTH, material)
	add_child(particles)
	return particles


func _show_jet(on: bool) -> void:
	if _jet_light.visible == on:
		return
	_jet_light.visible = on
	for flame in _jet_flames:
		flame.emitting = on


## Dust rises at the feet while walking on open ground (not under the pod or a shelter); sprinting
## runs it `sprint_scale` times faster, so it kicks up more.
func _update_foot_dust(sprinting: bool) -> void:
	var cfg: Dictionary = _fx["foot_dust"]
	var walking := _grounded and _velocity_xz.length() >= float(cfg["min_speed"]) \
		and not is_sheltered_at(site_feet())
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
	var held := captured and not build_menu.is_open and not terminal_panel.is_open and not inventory_panel.is_open and not transfer_screen.is_open and not hopper_screen.is_open and not is_placing() and Input.is_action_pressed(&"mine")
	if _ignore_mine_until_release:
		_ignore_mine_until_release = held
		return
	if not held or _cooldown > 0.0:
		return
	var origin := _camera.global_position
	var aim := -_camera.global_basis.z
	var best: Deposit = null
	var best_distance: float = _mining["range"]
	for node in SiteWorld.group_in(current_site, self, &"deposits"):
		var deposit := node as Deposit
		var distance := deposit.ray_distance(origin, aim)
		if distance >= 0.0 and distance <= best_distance:
			best = deposit
			best_distance = distance
	if best == null:
		return
	_cooldown = _mining["interval"]
	if backpack.free_for(best.yield_item) - int(_incoming.get(best.yield_item, 0)) < best.yield_units:
		show_backpack_full()
		return
	var hit := origin + aim * best_distance
	var type := best.yield_item
	var units := best.yield_units
	var color := best.color
	var freed := best.strike(float(_mining["interval"]))
	_crunch.pitch_scale = randf_range(0.85, 1.15)
	_crunch.play()
	_tint_spray(color)
	_spray.global_position = hit
	_spray.direction = -aim + global_basis.y * 0.6
	_spray.gravity = -global_basis.y * float(_move["gravity"])
	_spray.restart()
	_spray_dust.global_position = hit
	_spray_dust.restart()
	if freed:
		_incoming[type] += units
		_throw_pieces(hit, type, color, units)


func _throw_pieces(start: Vector3, type: String, color: Color, units: int = 1) -> void:
	for i in 3:
		var piece := MeshInstance3D.new()
		piece.mesh = RockShapes.shape(RockShapes.Size.PEBBLE, i)
		piece.scale = Vector3.ONE * (0.2 if i == 0 else 0.1)
		piece.material_override = Surfaces.mineral({&"tint": color, &"dust": 0.0, &"tile": 0.3})
		get_parent().add_child(piece)
		var from := start + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.3), randf_range(-0.2, 0.2))
		piece.global_position = from
		var tween := piece.create_tween()
		tween.tween_method(_fly_piece.bind(piece, from), 0.0, 1.0, float(_mining["piece_flight_time"])) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if i == 0:
			tween.tween_callback(_collect.bind(type, units))
		tween.tween_callback(piece.queue_free)


func _fly_piece(t: float, piece: Node3D, from: Vector3) -> void:
	var target := _camera.global_position - global_basis.y * 0.3
	piece.global_position = from.lerp(target, t) + global_basis.y * sin(t * PI) * 0.4
	piece.rotation += Vector3(0.2, 0.3, 0.1)


func _collect(type: String, units: int = 1) -> void:
	_incoming[type] -= units
	if backpack.add(type, units) == 0:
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
