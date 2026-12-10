class_name PowerGrid
extends Node3D
## Power units and Sabatier plants. Each power unit powers up to `plants_per_unit` plants within
## `radius` metres. Plants are served oldest first, each by the oldest unit in range that still has
## a free slot, so a plant covered by two units runs once and a third plant near one unit stays dark.
## A powered plant that is not full makes one `item` every `seconds_per_unit`, scaled by the
## terraform meter's `machine_rate_mult` (so dust storms slow it like other machines), into its own
## store of `store_max`. Walking within `collect_range` and pressing interact moves the store into
## the player's inventory. Each plant entry carries `running` (powered and not full), which
## `Terraform` reads so the plant adds its rate only while it runs. A label over each plant shows
## its store, or "NO POWER".
##
## Implements: design/gdd/expansion.md (Core Rules 5-7, States and Transitions: Sabatier plant,
## Edge Cases: power), story 018.

## Keys the `power` tuning block must hold.
const KEYS := ["power_id", "plant_id", "item", "radius", "plants_per_unit", "seconds_per_unit", "store_max",
	"collect_range", "label_height", "label_font_size", "no_power_text", "store_format", "full_format",
	"prompt_format", "collected_format"]
const LABEL_PIXEL_SIZE := 0.01
const LABEL_OUTLINE := 12

## Plant records, oldest first: {entry, store, progress, powered, label}.
var plants: Array[Dictionary] = []

var _cfg: Dictionary
var _item_label: String
var _player: Player
var _machines: Machines
var _terraform: Terraform
var _terrain: Terrain
var _near: Dictionary = {}


## `cfg` is the `power` tuning block and `items` the `items` block (for the made item's name).
func setup(cfg: Dictionary, items: Dictionary, player: Player, terraform: Terraform, terrain: Terrain) -> void:
	_cfg = cfg
	_item_label = items[cfg["item"]]["label"]
	_player = player
	_machines = player.machines
	_terraform = terraform
	_terrain = terrain
	_machines.machine_added.connect(_on_machine_added)
	_machines.machine_removed.connect(_on_machine_removed)


## Methalox (or the configured item) waiting in the plant at `index` of `plants`.
func store_of(index: int) -> int:
	return plants[index]["store"]


## Sets the store of the plant at `index` of `plants` to `count`, clamped to 0..`store_max` (debug and evidence).
func set_store(index: int, count: int) -> void:
	plants[index]["store"] = clampi(count, 0, int(_cfg["store_max"]))
	_show(plants[index])


func _on_machine_added(entry: Dictionary) -> void:
	if entry["id"] != _cfg["plant_id"]:
		return
	entry["running"] = false
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = int(_cfg["label_font_size"])
	label.pixel_size = LABEL_PIXEL_SIZE
	label.outline_size = LABEL_OUTLINE
	label.outline_modulate = PlayerHud.SHADOW
	label.position = Vector3(entry["x"], _terrain.height_at(entry["x"], entry["z"]) + float(_cfg["label_height"]), entry["z"])
	add_child(label)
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
	var units: Array[Vector2] = []
	for entry: Dictionary in _machines.list:
		if entry["id"] == _cfg["power_id"]:
			units.append(Vector2(entry["x"], entry["z"]))
	var load: Array[int] = []
	load.resize(units.size())
	load.fill(0)
	var store_max := int(_cfg["store_max"])
	var seconds := float(_cfg["seconds_per_unit"])
	for plant: Dictionary in plants:
		var at := Vector2(plant["entry"]["x"], plant["entry"]["z"])
		var powered := false
		for i in units.size():
			if load[i] < int(_cfg["plants_per_unit"]) and units[i].distance_to(at) <= float(_cfg["radius"]):
				load[i] += 1
				powered = true
				break
		if powered and plant["store"] < store_max:
			plant["progress"] += delta * _terraform.machine_rate_mult
			while plant["progress"] >= seconds and plant["store"] < store_max:
				plant["progress"] -= seconds
				plant["store"] += 1
			if plant["store"] >= store_max:
				plant["progress"] = 0.0
		plant["powered"] = powered
		plant["entry"]["running"] = powered and plant["store"] < store_max
		_show(plant)
	_update_prompt()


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
		var feet := Vector2(_player.position.x, _player.position.z)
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
		label.modulate = PlayerHud.REFUSE_RED
	else:
		label.text = (_cfg["full_format"] if plant["store"] >= store_max else _cfg["store_format"]) % [plant["store"], store_max]
		label.modulate = PlayerHud.CODE_GREEN
