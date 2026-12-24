class_name Producers
extends Node3D
## Machines that make an item on their own, on the power grid at its share (`share` on the entry, 1 when it draws none): each `producers.list` entry names a machine id, the
## item it makes, the seconds per unit and the most it holds. Every placed machine of that id fills its own
## store, scaled by the terraform meter's `machine_rate_mult` like the Sabatier plant, and shows it on a label;
## walking within `collect_range` and pressing interact moves the store into the backpack. A removed machine
## spills its store with the refund.
##
## Implements: design/gdd/base-building.md (rules 12-13), story 034.

## Keys the `producers` tuning block must hold.
const KEYS := ["collect_range", "label_font_size", "store_format", "full_format", "prompt_format",
	"collected_format", "list"]
## Keys each entry of `producers.list` must hold.
const ENTRY_KEYS := ["machine", "item", "seconds_per_unit", "store_max", "label_height"]
const LABEL_PIXEL_SIZE := 0.01
const LABEL_OUTLINE := 12

## Producer records, oldest first: {entry, kind, store, progress, label}.
var producers: Array[Dictionary] = []

var _cfg: Dictionary
var _kinds: Dictionary = {}
var _item_labels: Dictionary = {}
var _player: Player
var _terraform: Terraform
var _terrain: Terrain
var _near: Dictionary = {}
var _prompting: bool = false


## `cfg` is the `producers` tuning block and `items` the `items` block (for the made items' names).
func setup(cfg: Dictionary, items: Dictionary, player: Player, terraform: Terraform, terrain: Terrain) -> void:
	_cfg = cfg
	for kind: Dictionary in cfg["list"]:
		_kinds[kind["machine"]] = kind
	for item: String in items:
		_item_labels[item] = items[item]["label"]
	_player = player
	_terraform = terraform
	_terrain = terrain
	player.machines.machine_added.connect(_on_machine_added)
	player.machines.machine_removed.connect(_on_machine_removed)


## Sets the store of the producer at `index` of `producers` to `count`, clamped to its store size (debug and evidence).
func set_store(index: int, count: int) -> void:
	producers[index]["store"] = clampi(count, 0, int(producers[index]["kind"]["store_max"]))
	_show(producers[index])


## Records each producer's power share as the player leaves this site; `catch_up` produces at it.
func note_departure() -> void:
	for producer: Dictionary in producers:
		producer["away_share"] = float(producer["entry"].get("share", 1.0))


## Adds what each producer made in `elapsed` seconds away at its departure share, up to its `store_max`
## (design/gdd/mars-travel.md Formulas "Away production").
func catch_up(elapsed: float) -> void:
	for producer: Dictionary in producers:
		var kind: Dictionary = producer["kind"]
		producer["store"] = AwaySim.production(int(producer["store"]), int(kind["store_max"]), elapsed,
			float(kind["seconds_per_unit"]) / Boosts.mult_of(producer["entry"]), float(producer.get("away_share", 1.0)))


func _on_machine_added(entry: Dictionary) -> void:
	if not _kinds.has(entry["id"]):
		return
	var kind: Dictionary = _kinds[entry["id"]]
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = int(_cfg["label_font_size"])
	label.pixel_size = LABEL_PIXEL_SIZE
	label.outline_size = LABEL_OUTLINE
	label.outline_modulate = PlayerHud.SHADOW
	add_child(label)
	_player.site_frame.place(label, Transform3D(Basis(), Vector3(entry["x"], float(entry.get("y", _terrain.height_at(entry["x"], entry["z"]))) + float(kind["label_height"]), entry["z"])))
	var producer := {"entry": entry, "kind": kind, "store": 0, "progress": 0.0, "label": label}
	producers.append(producer)
	_show(producer)


func _on_machine_removed(entry: Dictionary) -> void:
	for i in producers.size():
		var producer := producers[i]
		if is_same(producer["entry"], entry):
			var item: String = producer["kind"]["item"]
			if int(producer["store"]) > 0:
				var spill: Dictionary = entry.get_or_add("spill", {})
				spill[item] = int(spill.get(item, 0)) + int(producer["store"])
			producer["label"].queue_free()
			producers.remove_at(i)
			if is_same(_near, producer):
				_near = {}
			return


func _process(delta: float) -> void:
	for producer: Dictionary in producers:
		var store_max := int(producer["kind"]["store_max"])
		var seconds := float(producer["kind"]["seconds_per_unit"])
		if producer["store"] < store_max:
			producer["progress"] += delta * _terraform.machine_rate_mult * float(producer["entry"].get("share", 1.0)) \
				* Boosts.mult_of(producer["entry"])
			while producer["progress"] >= seconds and producer["store"] < store_max:
				producer["progress"] -= seconds
				producer["store"] += 1
			if producer["store"] >= store_max:
				producer["progress"] = 0.0
		producer["entry"]["idle"] = producer["store"] >= store_max
		_show(producer)
	_update_prompt()


## True while a producer in range with something stored holds the interact key (its collect prompt is up).
func has_target() -> bool:
	return not _near.is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if _near.is_empty() or not event.is_action_pressed(&"interact") or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var item: String = _near["kind"]["item"]
	var count := _player.backpack.add(item, int(_near["store"]))
	get_viewport().set_input_as_handled()
	if count == 0:
		_player.show_backpack_full()
		return
	_player.hud.show_message(_cfg["collected_format"] % [count, _item_labels[item]])
	_near["store"] -= count
	_show(_near)
	_update_prompt()


## The nearest producer in collect range with something stored becomes the interact target. The prompt is
## cleared only when this node set it, so the Sabatier plants' prompt is left alone.
func _update_prompt() -> void:
	_near = {}
	if _player.is_processing_unhandled_input():
		var feet := _player.site_feet()
		var best := float(_cfg["collect_range"])
		for producer: Dictionary in producers:
			var distance := feet.distance_to(Vector2(producer["entry"]["x"], producer["entry"]["z"]))
			if producer["store"] > 0 and distance <= best:
				best = distance
				_near = producer
	if not _near.is_empty():
		_player.hud.collect_prompt = _cfg["prompt_format"] % [_near["store"],
			str(_item_labels[_near["kind"]["item"]]).to_upper()]
		_prompting = true
	elif _prompting:
		_player.hud.collect_prompt = ""
		_prompting = false


func _show(producer: Dictionary) -> void:
	var label: Label3D = producer["label"]
	var store_max := int(producer["kind"]["store_max"])
	var name := str(_item_labels[producer["kind"]["item"]]).to_upper()
	label.text = (_cfg["full_format"] if producer["store"] >= store_max else _cfg["store_format"]) % [name, producer["store"], store_max]
	label.modulate = Surfaces.label_ink(PlayerHud.CODE_GREEN)
