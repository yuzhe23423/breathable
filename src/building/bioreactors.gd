class_name Bioreactors
extends Node3D
## Algae bioreactors placed in sealed base rooms (the `food.bioreactor` tuning block). Each one takes its
## `inputs` from the storage units within `storage.pull_range` of it (never the backpack) and turns them into
## `units` of `item` every `seconds` × its power share, holding up to `store_max`. It waits, and draws no power,
## while it is full or the inputs are missing, and shows that on its label. Walking within `collect_range` and
## pressing interact moves the store into the backpack; a removed bioreactor spills its store with the refund.
##
## Implements: design/gdd/base-building.md (stations table, rule 18, edge case "A bioreactor with no ice or CO₂
## nearby"), story 037.

## Keys the `food.bioreactor` tuning block must hold.
const KEYS := ["id", "item", "inputs", "units", "seconds", "store_max", "label_height", "label_font_size",
	"collect_range", "store_format", "full_format", "needs_text", "no_power_text", "prompt_format", "collected_format"]
const LABEL_PIXEL_SIZE := 0.01
const LABEL_OUTLINE := 12

## Bioreactor records, oldest first: {entry, store, progress, waiting, label}.
var reactors: Array[Dictionary] = []

var _cfg: Dictionary
var _item_labels: Dictionary = {}
var _player: Player
var _near: Dictionary = {}
var _prompting: bool = false


## `cfg` is the `food.bioreactor` tuning block and `items` the `items` block (for the made item's name); placed
## pieces come from `base`.
func setup(cfg: Dictionary, items: Dictionary, player: Player, base: BasePieces) -> void:
	_cfg = cfg
	for item: String in items:
		_item_labels[item] = items[item]["label"]
	_player = player
	base.piece_added.connect(_on_piece_added)
	base.piece_removed.connect(_on_piece_removed)


## Sets every bioreactor's store to `count`, clamped to its store size (debug and evidence).
func set_store(count: int) -> void:
	for reactor: Dictionary in reactors:
		reactor["store"] = clampi(count, 0, int(_cfg["store_max"]))


## Records each bioreactor's station power share as the player leaves this site; `catch_up` runs at it.
func note_departure() -> void:
	for reactor: Dictionary in reactors:
		reactor["away_share"] = float(_player.station_share.get(reactor["entry"].get("key", ""), 0.0))


## Runs the cycles each bioreactor finished in `elapsed` seconds away at its departure share: each takes its inputs
## from `storage` (the site's) in pull range and adds `units`, stopping when the store would pass `store_max` or the
## inputs run out (design/gdd/mars-travel.md rule 15).
func catch_up(elapsed: float, storage: Storage) -> void:
	var units := int(_cfg["units"])
	for reactor: Dictionary in reactors:
		var room := maxi(0, floori(float(int(_cfg["store_max"]) - int(reactor["store"])) / units))
		var cycles := AwaySim.production(0, room, elapsed, float(_cfg["seconds"]), float(reactor.get("away_share", 0.0)))
		for i in cycles:
			if not _has_inputs(reactor["entry"], storage):
				break
			storage.take_from_units(_cfg["inputs"], _at(reactor["entry"]))
			reactor["store"] += units


func _on_piece_added(entry: Dictionary) -> void:
	if entry["id"] != _cfg["id"]:
		return
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = int(_cfg["label_font_size"])
	label.pixel_size = LABEL_PIXEL_SIZE
	label.outline_size = LABEL_OUTLINE
	label.outline_modulate = PlayerHud.SHADOW
	label.modulate = Surfaces.label_ink(PlayerHud.CODE_GREEN)
	label.no_depth_test = true
	add_child(label)
	_player.site_frame.place(label, Transform3D(Basis(), Vector3(entry["x"], float(entry["y"]) + float(_cfg["label_height"]), entry["z"])))
	reactors.append({"entry": entry, "store": 0, "progress": 0.0, "waiting": false, "label": label})


func _on_piece_removed(entry: Dictionary) -> void:
	for i in reactors.size():
		var reactor := reactors[i]
		if is_same(reactor["entry"], entry):
			if int(reactor["store"]) > 0:
				var spill: Dictionary = entry.get_or_add("spill", {})
				spill[_cfg["item"]] = int(spill.get(_cfg["item"], 0)) + int(reactor["store"])
			reactor["label"].queue_free()
			reactors.remove_at(i)
			if is_same(_near, reactor):
				_near = {}
			return


func _process(delta: float) -> void:
	for reactor: Dictionary in reactors:
		var entry: Dictionary = reactor["entry"]
		var full := int(reactor["store"]) + int(_cfg["units"]) > int(_cfg["store_max"])
		reactor["waiting"] = not full and not _has_inputs(entry, _player.storage)
		entry["idle"] = full or reactor["waiting"]
		if not entry["idle"]:
			reactor["progress"] += delta * float(_player.station_share.get(entry.get("key", ""), 0.0))
			if reactor["progress"] >= float(_cfg["seconds"]):
				reactor["progress"] = 0.0
				_player.storage.take_from_units(_cfg["inputs"], _at(entry))
				reactor["store"] += int(_cfg["units"])
		_show(reactor)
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
	_player.hud.show_message(_cfg["collected_format"] % [count, _item_labels[item]])
	_near["store"] -= count
	_show(_near)
	_update_prompt()


func _at(entry: Dictionary) -> Vector2:
	return Vector2(entry["x"], entry["z"])


## True when the units of `storage` in pull range of the bioreactor `entry` hold every input.
func _has_inputs(entry: Dictionary, storage: Storage) -> bool:
	var held := {}
	for unit: Dictionary in storage.in_range(_at(entry), storage.pull_range):
		for type: String in _cfg["inputs"]:
			held[type] = int(held.get(type, 0)) + unit["box"].count(type)
	for type: String in _cfg["inputs"]:
		if int(held.get(type, 0)) < int(_cfg["inputs"][type]):
			return false
	return true


## The nearest bioreactor in collect range with something stored becomes the interact target. The prompt is
## cleared only when this node set it, so the other producers' prompts are left alone.
func _update_prompt() -> void:
	_near = {}
	if _player.is_processing_unhandled_input():
		var feet := _player.site_feet()
		var best := float(_cfg["collect_range"])
		for reactor: Dictionary in reactors:
			var distance := feet.distance_to(_at(reactor["entry"]))
			if reactor["store"] > 0 and distance <= best:
				best = distance
				_near = reactor
	if not _near.is_empty():
		_player.hud.collect_prompt = _cfg["prompt_format"] % [_near["store"], str(_item_labels[_cfg["item"]]).to_upper()]
		_prompting = true
	elif _prompting:
		_player.hud.collect_prompt = ""
		_prompting = false


func _show(reactor: Dictionary) -> void:
	var label: Label3D = reactor["label"]
	var store_max := int(_cfg["store_max"])
	var name := str(_item_labels[_cfg["item"]]).to_upper()
	var full := int(reactor["store"]) + int(_cfg["units"]) > store_max
	var text: String = (_cfg["full_format"] if full else _cfg["store_format"]) % [name, reactor["store"], store_max]
	if reactor["waiting"]:
		text += "\n" + _cfg["needs_text"]
	elif not full and float(_player.station_share.get(reactor["entry"].get("key", ""), 0.0)) <= 0.0:
		text += "\n" + _cfg["no_power_text"]
	label.text = text
