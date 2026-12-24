class_name Boosts
extends Node3D
## One-time machine upgrades from the cross-site materials: standing by a placed machine named in a `boosts.list`
## rule with that rule's item in the backpack, the interact key spends one item and multiplies the machine's
## output by the rule's `mult` (clay soil doubles a greenhouse, sulfate fertiliser a seeder or nursery). The
## multiplier lives on the machine entry as `boost`, so `Terraform`, `Producers` and `AwaySim` read it wherever the
## machine's site is; a machine takes one boost only, and removing it loses the boost. A boosted machine shows a
## small "×2" label. The producers' collect prompt keeps the interact key while it is up.
##
## Implements: design/gdd/mars-travel.md (rule 20), story 050.
##
## Usage:
##   var boosts := Boosts.new()
##   site.add_child(boosts)
##   boosts.setup(tuning["boosts"], tuning["items"], player, producers, terrain)

## Keys the `boosts` tuning block must hold.
const KEYS := ["range", "prompt_format", "applied_format", "label_format", "label_font_size", "label_heights", "list"]
## Keys each `boosts.list` rule must hold.
const RULE_KEYS := ["item", "machines", "mult"]
const LABEL_PIXEL_SIZE := 0.01
const LABEL_OUTLINE := 12

var _cfg: Dictionary
var _item_labels: Dictionary = {}
var _player: Player
var _machines: Machines
var _producers: Producers
var _terrain: Terrain
## Labels of the boosted machines as {entry, label}, matched by identity (entries change as machines run).
var _labels: Array[Dictionary] = []
var _near: Dictionary = {}
var _rule: Dictionary = {}
var _prompting := false


## The multiplier on machine `entry`'s output: its `boost`, 1 when it has none.
static func mult_of(entry: Dictionary) -> float:
	return float(entry.get("boost", 1.0))


## `mult` as the labels show it: "2" for a whole number, else as written ("1.5").
static func mult_text(mult: float) -> String:
	return str(int(mult)) if mult == floorf(mult) else str(mult)


## The rule of `rules` that boosts machine id `machine_id`, or {} when none does.
static func rule_for(rules: Array, machine_id: String) -> Dictionary:
	for rule: Dictionary in rules:
		if (rule["machines"] as Array).has(machine_id):
			return rule
	return {}


## True when `entry` can still take `rule`: the rule names its machine and it has no boost yet.
static func can_take(entry: Dictionary, rule: Dictionary) -> bool:
	return not rule.is_empty() and (rule["machines"] as Array).has(entry["id"]) and not entry.has("boost")


## Spends one of `rule`'s item from `pack` to boost `entry`, once. Returns false (nothing spent) when the entry
## cannot take the rule or the pack holds none of the item.
static func give(entry: Dictionary, rule: Dictionary, pack: Backpack) -> bool:
	if not can_take(entry, rule) or pack.count(rule["item"]) < 1:
		return false
	pack.remove(rule["item"], 1)
	entry["boost"] = float(rule["mult"])
	return true


## `cfg` is the `boosts` tuning block and `items` the `items` block (for the item names). Watches the player's
## machines at this site, from `producers` (whose collect prompt wins) and on `terrain` (for label heights).
func setup(cfg: Dictionary, items: Dictionary, player: Player, producers: Producers, terrain: Terrain) -> void:
	_cfg = cfg
	for item: String in items:
		_item_labels[item] = items[item]["label"]
	_player = player
	_machines = player.machines
	_producers = producers
	_terrain = terrain
	_machines.machine_removed.connect(_on_machine_removed)
	for entry: Dictionary in _machines.list:
		if entry.has("boost"):
			_show(entry)


## Boosts `entry` with its rule from the backpack (`give`) and shows the result on the visor. Returns true when
## the boost took.
func apply(entry: Dictionary) -> bool:
	var rule := rule_for(_cfg["list"], entry["id"])
	if not give(entry, rule, _player.backpack):
		return false
	_show(entry)
	_player.hud.show_message(_cfg["applied_format"] % [str(_item_labels[rule["item"]]).to_upper(),
		mult_text(float(rule["mult"]))])
	return true


func _process(_delta: float) -> void:
	_update_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if _near.is_empty() or not event.is_action_pressed(&"interact") or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if _producers != null and _producers.has_target():
		return
	get_viewport().set_input_as_handled()
	apply(_near)
	_update_prompt()


## The nearest machine in `range` that can take a boost the backpack holds the item for becomes the interact
## target, unless a producer's collect prompt is up. The prompt is cleared only when this node set it.
func _update_prompt() -> void:
	_near = {}
	_rule = {}
	if _player.is_processing_unhandled_input() and (_producers == null or not _producers.has_target()):
		var feet := _player.site_feet()
		var best := float(_cfg["range"])
		for entry: Dictionary in _machines.list:
			var rule := rule_for(_cfg["list"], entry["id"])
			if not can_take(entry, rule) or _player.backpack.count(rule["item"]) < 1:
				continue
			var distance := feet.distance_to(Vector2(entry["x"], entry["z"]))
			if distance <= best:
				best = distance
				_near = entry
				_rule = rule
	if not _near.is_empty():
		_player.hud.collect_prompt = _cfg["prompt_format"] % [str(_item_labels[_rule["item"]]).to_upper(),
			mult_text(float(_rule["mult"]))]
		_prompting = true
	elif _prompting:
		_player.hud.collect_prompt = ""
		_prompting = false


func _show(entry: Dictionary) -> void:
	if _labels.any(func(pair: Dictionary) -> bool: return is_same(pair["entry"], entry)):
		return
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = int(_cfg["label_font_size"])
	label.pixel_size = LABEL_PIXEL_SIZE
	label.outline_size = LABEL_OUTLINE
	label.outline_modulate = PlayerHud.SHADOW
	label.modulate = Surfaces.label_ink(PlayerHud.CODE_GREEN)
	label.text = _cfg["label_format"] % mult_text(mult_of(entry))
	var height := float(_cfg["label_heights"].get(entry["id"], 2.0))
	add_child(label)
	_player.site_frame.place(label, Transform3D(Basis(), Vector3(entry["x"], float(entry.get("y", _terrain.height_at(entry["x"], entry["z"]))) + height, entry["z"])))
	_labels.append({"entry": entry, "label": label})


func _on_machine_removed(entry: Dictionary) -> void:
	for i in _labels.size():
		if is_same(_labels[i]["entry"], entry):
			_labels[i]["label"].queue_free()
			_labels.remove_at(i)
			break
	if is_same(_near, entry):
		_near = {}
