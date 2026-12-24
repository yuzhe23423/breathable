class_name PowerGrid
extends Node3D
## The power grid and the Sabatier plants. Every frame it gathers the sources (the pod's power cell, solar
## panels following the day curve and the storm, the fission reactor), batteries, power poles and loads (placed
## machines from `loads` while working, the pod stations while a job runs, one `life_support_kw` per sealed
## room), groups them with `GridSolver` and writes each load's share of power: `share` on a machine entry,
## `Player.station_share` per station, `share` on a sealed room. Machines and stations run at speed × share.
## A Sabatier plant on a grid makes one `item` every `seconds_per_unit` × share, scaled by the terraform meter's
## `machine_rate_mult`, into its own store of `store_max`; walking within `collect_range` and pressing interact
## moves the store into the player's inventory. Its label shows the store, or "NO POWER" at share 0. Near a grid
## the HUD shows its supply, demand and battery charge, and POWER LOW while its life support is short. A plant within
## `travel.fill_range` of the hopper's pad pours its store into the hopper's tank every frame until the tank is full.
##
## Implements: design/gdd/base-building.md (rules 17-22), design/gdd/expansion.md (Sabatier plant), story 039,
## design/gdd/mars-travel.md (rule 7).

## Keys the `power` tuning block must hold.
const KEYS := ["plant_id", "item", "seconds_per_unit", "store_max", "collect_range", "label_height", "label_font_size",
	"no_power_text", "store_format", "full_format", "prompt_format", "collected_format", "link_range", "hours_per_sol",
	"cell_kw", "sources", "solar_id", "storm_factor", "battery_id", "battery_kwh", "battery_kw", "pole_id", "loads",
	"station_loads", "placed_station_loads", "life_support_kw", "gauge_format", "battery_format", "no_battery_text", "low_text"]
const LABEL_PIXEL_SIZE := 0.01
const LABEL_OUTLINE := 12

## Plant records, oldest first: {entry, store, progress, powered, label}.
var plants: Array[Dictionary] = []
## Grids found by the last tick: {supply, life, other, life_share, share, battery_kw, life_short, stored,
## capacity, members: Array[Vector2], reaches: Array[float]}.
var grids: Array[Dictionary] = []
## Charge, in kWh, a newly placed battery bank starts with (0 in play; `--battery` for evidence).
var battery_start: float = 0.0
## The `travel` tuning block; while empty no plant fills the hopper's tank.
var travel: Dictionary = {}

var _cfg: Dictionary
var _item_label: String
## The grid's site frame: its solar output follows the sun over the site's centre.
var frame := SiteFrame.flat()
var _player: Player
## Multiplier on solar output at this grid's site (its preset `solar_mult`; 1 at home).
var solar_mult: float = 1.0
var _machines: Machines
var _terraform: Terraform
var _terrain: Terrain
var _pod: DropPod
var _day_night: DayNight
var _storm: DustStorm
var _day_seconds: float
var _near: Dictionary = {}


## `cfg` is the `power` tuning block, `items` the `items` block (for the made item's name) and `day_cfg` the
## `day` block (night length and sol length for the solar curve and battery hours).
func setup(cfg: Dictionary, items: Dictionary, player: Player, terraform: Terraform, terrain: Terrain,
		pod: DropPod, day_night: DayNight, storm: DustStorm, day_cfg: Dictionary) -> void:
	configure(cfg)
	_item_label = items[cfg["item"]]["label"]
	_player = player
	_machines = player.machines
	_terraform = terraform
	_terrain = terrain
	_pod = pod
	_day_night = day_night
	_storm = storm
	_day_seconds = float(day_cfg["day_seconds"])
	_machines.machine_added.connect(_on_machine_added)
	_machines.machine_removed.connect(_on_machine_removed)


## Sets the `power` tuning block alone (`setup` calls it), for catching up plants without a scene.
func configure(cfg: Dictionary) -> void:
	_cfg = cfg


## Records each plant's power share as the player leaves this grid's site; `catch_up` produces at it.
func note_departure() -> void:
	for plant: Dictionary in plants:
		plant["away_share"] = float(plant["entry"].get("share", 0.0))


## Adds what each plant made in `elapsed` seconds away at its departure share, up to `store_max`
## (design/gdd/mars-travel.md Formulas "Away production").
func catch_up(elapsed: float) -> void:
	for plant: Dictionary in plants:
		plant["store"] = AwaySim.production(int(plant["store"]), int(_cfg["store_max"]), elapsed,
			float(_cfg["seconds_per_unit"]), float(plant.get("away_share", 0.0)))


## Methalox (or the configured item) waiting in the plant at `index` of `plants`.
func store_of(index: int) -> int:
	return plants[index]["store"]


## Sets the store of the plant at `index` of `plants` to `count`, clamped to 0..`store_max` (debug and evidence).
func set_store(index: int, count: int) -> void:
	plants[index]["store"] = clampi(count, 0, int(_cfg["store_max"]))
	_show(plants[index])


## Output of one solar panel's worth of sun now, 0..1: the sun's height (0 at sunrise, sunset and night, 1 at
## noon) times the site's `solar_mult` and the storm's factor for its size, blended in by the storm's strength (no
## storm factor at a site without storms).
func sun_factor() -> float:
	var sun := clampf(_day_night.signal_at(frame.to_world(Vector3.ZERO)), 0.0, 1.0) * solar_mult
	if _storm == null:
		return sun
	var factors: Dictionary = _cfg["storm_factor"]
	var size := _storm.get_size()
	if factors.has(size):
		sun *= lerpf(1.0, float(factors[size]), _storm.strength)
	return sun


func _on_machine_added(entry: Dictionary) -> void:
	if entry["id"] == _cfg["battery_id"]:
		entry["charge"] = clampf(battery_start, 0.0, float(_cfg["battery_kwh"]))
	if entry["id"] != _cfg["plant_id"]:
		return
	entry["running"] = false
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = int(_cfg["label_font_size"])
	label.pixel_size = LABEL_PIXEL_SIZE
	label.outline_size = LABEL_OUTLINE
	label.outline_modulate = PlayerHud.SHADOW
	add_child(label)
	_player.site_frame.place(label, Transform3D(Basis(), Vector3(entry["x"], float(entry.get("y", _terrain.height_at(entry["x"], entry["z"]))) + float(_cfg["label_height"]), entry["z"])))
	var plant := {"entry": entry, "store": 0, "progress": 0.0, "powered": false, "label": label}
	plants.append(plant)
	_show(plant)


func _on_machine_removed(entry: Dictionary) -> void:
	for i in plants.size():
		var plant := plants[i]
		if is_same(plant["entry"], entry):
			if int(plant["store"]) > 0:
				var spill: Dictionary = entry.get_or_add("spill", {})
				spill[_cfg["item"]] = int(spill.get(_cfg["item"], 0)) + int(plant["store"])
			plant["label"].queue_free()
			plants.remove_at(i)
			if is_same(_near, plant):
				_near = {}
			return


func _process(delta: float) -> void:
	_tick(delta)
	var store_max := int(_cfg["store_max"])
	var seconds := float(_cfg["seconds_per_unit"])
	for plant: Dictionary in plants:
		var share := float(plant["entry"].get("share", 0.0))
		var powered := share > 0.0
		if powered and plant["store"] < store_max:
			plant["progress"] += delta * _terraform.machine_rate_mult * share
			while plant["progress"] >= seconds and plant["store"] < store_max:
				plant["progress"] -= seconds
				plant["store"] += 1
			if plant["store"] >= store_max:
				plant["progress"] = 0.0
		_fill_hopper(plant)
		plant["powered"] = powered
		plant["entry"]["running"] = powered and plant["store"] < store_max
		plant["entry"]["idle"] = plant["store"] >= store_max
		_show(plant)
	_update_prompt()
	_update_hud()


# Pours the plant's store into the tank of every hopper whose pad centre is within `travel.fill_range`.
func _fill_hopper(plant: Dictionary) -> void:
	if travel.is_empty() or plant["store"] <= 0 or not Hopper.tank_takes(_cfg["item"], travel):
		return
	var at := Vector2(plant["entry"]["x"], plant["entry"]["z"])
	for entry: Dictionary in _machines.list:
		if entry["id"] == travel["hopper_recipe"] and at.distance_to(Vector2(entry["x"], entry["z"])) <= float(travel["fill_range"]):
			plant["store"] -= Hopper.pour(entry, int(plant["store"]), travel)


## Builds the node list, groups it into grids, solves each grid for this frame and writes the shares back.
func _tick(delta: float) -> void:
	var reach := float(_cfg["link_range"])
	var sources: Dictionary = _cfg["sources"]
	var loads: Dictionary = _cfg["loads"]
	var station_loads: Dictionary = _cfg["station_loads"]
	# A site without a pod keeps the cell's slot (index 0) with no reach and no output.
	var cell_reach := _pod.get_radius() + reach if _pod != null else 0.0
	var nodes: Array = [{"pos": Vector2.ZERO, "reach": cell_reach, "kind": GridSolver.Kind.SOURCE}]
	var refs: Array[Dictionary] = [{"kw": float(_cfg["cell_kw"]) if _pod != null else 0.0}]
	for entry: Dictionary in _machines.list:
		var id: String = entry["id"]
		var at := Vector2(entry["x"], entry["z"])
		if sources.has(id):
			nodes.append({"pos": at, "reach": reach, "kind": GridSolver.Kind.SOURCE})
			refs.append({"kw": float(sources[id]) * (sun_factor() if id == _cfg["solar_id"] else 1.0)})
		elif id == _cfg["battery_id"]:
			nodes.append({"pos": at, "reach": reach, "kind": GridSolver.Kind.BATTERY})
			refs.append({"entry": entry})
		elif id == _cfg["pole_id"]:
			nodes.append({"pos": at, "reach": reach, "kind": GridSolver.Kind.POLE})
			refs.append({})
		elif loads.has(id):
			nodes.append({"pos": at, "reach": 0.0, "kind": GridSolver.Kind.LOAD})
			refs.append({"entry": entry, "kw": 0.0 if entry.get("idle", false) else float(loads[id])})
	for id: String in _player.stations:
		if station_loads.has(id):
			var station: Fabricator = _player.stations[id]
			var p := _player.station_position(id)
			var busy := not station.jobs.is_empty() and not station.waiting
			nodes.append({"pos": Vector2(p.x, p.z), "reach": 0.0, "kind": GridSolver.Kind.LOAD})
			refs.append({"station": id, "kw": float(station_loads[id]) if busy else 0.0})
	var placed_loads: Dictionary = _cfg["placed_station_loads"]
	for key: String in _player.placed:
		var entry: Dictionary = _player.placed[key]
		if not _player.base.rooms.is_sealed(entry["cell"]):
			_player.station_share[key] = 0.0
			continue
		var kw := float(placed_loads.get(entry["id"], 0.0))
		if kw <= 0.0:
			continue
		if entry.get("idle", false) or (_player.stations.has(key) and (_player.stations[key].jobs.is_empty() or _player.stations[key].waiting)):
			kw = 0.0
		nodes.append({"pos": Vector2(entry["x"], entry["z"]), "reach": 0.0, "kind": GridSolver.Kind.LOAD})
		refs.append({"station": key, "kw": kw})
	if _player.base != null:
		for room: Dictionary in _player.base.rooms.list:
			if room["status"] != Rooms.Status.SEALED:
				continue
			var sum := Vector2.ZERO
			for cell: Vector2i in room["cells"]:
				sum += (Vector2(cell) + Vector2(0.5, 0.5)) * _player.base.grid
			nodes.append({"pos": sum / float(room["cells"].size()), "reach": 0.0, "kind": GridSolver.Kind.LOAD})
			refs.append({"room": room, "kw": float(_cfg["life_support_kw"]), "life": true})
	var ids := GridSolver.group(nodes)
	grids.clear()
	for g in (ids.max() + 1 if not ids.is_empty() else 0):
		grids.append({"supply": 0.0, "life": 0.0, "other": 0.0, "batteries": [], "members": [], "reaches": []})
	for i in nodes.size():
		if ids[i] < 0:
			continue
		var grid: Dictionary = grids[ids[i]]
		match nodes[i]["kind"]:
			GridSolver.Kind.LOAD:
				grid["life" if refs[i].get("life", false) else "other"] += float(refs[i]["kw"])
				continue
			GridSolver.Kind.SOURCE:
				grid["supply"] += float(refs[i]["kw"])
			GridSolver.Kind.BATTERY:
				grid["batteries"].append(refs[i]["entry"])
		grid["members"].append(nodes[i]["pos"])
		grid["reaches"].append(nodes[i]["reach"])
	var hours := delta / _day_seconds * float(_cfg["hours_per_sol"])
	var capacity := float(_cfg["battery_kwh"])
	for grid: Dictionary in grids:
		var charges: Array[float] = []
		for entry: Dictionary in grid["batteries"]:
			charges.append(float(entry["charge"]))
		grid.merge(GridSolver.step(grid["supply"], grid["life"], grid["other"], charges, capacity,
			float(_cfg["battery_kw"]), hours), true)
		var stored := 0.0
		for k in charges.size():
			grid["batteries"][k]["charge"] = charges[k]
			stored += charges[k]
		grid["stored"] = stored
		grid["capacity"] = capacity * charges.size()
	for i in nodes.size():
		if nodes[i]["kind"] != GridSolver.Kind.LOAD:
			continue
		var share := 0.0
		if ids[i] >= 0:
			share = float(grids[ids[i]]["life_share" if refs[i].get("life", false) else "share"])
		if refs[i].has("room"):
			refs[i]["room"]["share"] = share
		elif refs[i].has("station"):
			_player.station_share[refs[i]["station"]] = share
		else:
			refs[i]["entry"]["share"] = share


## The gauge shows the first grid with a member whose reach covers the player.
func _update_hud() -> void:
	var feet := _player.site_feet()
	var near: Dictionary = {}
	var best := INF
	for grid: Dictionary in grids:
		for k in grid["members"].size():
			var d := feet.distance_to(grid["members"][k])
			if d <= float(grid["reaches"][k]) and d < best:
				best = d
				near = grid
	var hud := _player.hud
	if near.is_empty():
		hud.power_line = ""
		hud.power_alert = ""
		return
	hud.power_line = _cfg["gauge_format"] % [near["supply"], near["life"] + near["other"]]
	hud.battery_fill = near["stored"] / near["capacity"] if near["capacity"] > 0.0 else -1.0
	hud.battery_line = _cfg["battery_format"] % roundi(hud.battery_fill * 100.0) if hud.battery_fill >= 0.0 \
		else _cfg["no_battery_text"]
	hud.power_alert = _cfg["low_text"] if near["life_short"] else ""


func _unhandled_input(event: InputEvent) -> void:
	if _near.is_empty() or not event.is_action_pressed(&"interact") or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var item: String = _cfg["item"]
	var count := _player.backpack.add(item, int(_near["store"]))
	get_viewport().set_input_as_handled()
	if count == 0:
		_player.show_backpack_full()
		return
	_player.hud.show_message(_cfg["collected_format"] % [count, _item_label])
	_near["store"] -= count
	_near["entry"]["running"] = _near["powered"]
	_show(_near)
	_update_prompt()


## The nearest plant in collect range with something stored becomes the interact target.
func _update_prompt() -> void:
	_near = {}
	if _player.is_processing_unhandled_input():
		var feet := _player.site_feet()
		var best := float(_cfg["collect_range"])
		for plant: Dictionary in plants:
			var distance := feet.distance_to(Vector2(plant["entry"]["x"], plant["entry"]["z"]))
			if plant["store"] > 0 and distance <= best:
				best = distance
				_near = plant
	_player.hud.collect_prompt = "" if _near.is_empty() else _cfg["prompt_format"] % _near["store"]


func _show(plant: Dictionary) -> void:
	var label: Label3D = plant["label"]
	var store_max := int(_cfg["store_max"])
	if not plant["powered"]:
		label.text = _cfg["no_power_text"]
		label.modulate = Surfaces.label_ink(PlayerHud.REFUSE_RED)
	else:
		label.text = (_cfg["full_format"] if plant["store"] >= store_max else _cfg["store_format"]) % [plant["store"], store_max]
		label.modulate = Surfaces.label_ink(PlayerHud.CODE_GREEN)
