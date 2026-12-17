class_name Storage
extends RefCounted
## Every storage the player can reach: placed storage crates, the pod locker and the hopper's cargo hold. Each unit is a
## `Backpack` with its own slot count and one stack limit for every material, at a fixed ground position.
## It also answers the nearby pull: what the backpack plus every unit in range holds, and taking a cost from
## the backpack first, then from the units in range, nearest first. Units are never touched by a death.
## Plain data only, so it is unit-testable.
##
## Implements: design/gdd/inventory-crafting.md (Core Rules 4-7, 11).

## Keys of the `storage` tuning block.
const KEYS := ["crate_recipe", "crate_slots", "locker_slots", "stack_limit", "pull_range", "interact_range",
	"crate_label", "locker_label", "prompt_format", "from_storage_format", "full_message"]

## Units in the order they were added (the locker first), each {label: String, at: Vector2, box: Backpack,
## entry: Dictionary}; `entry` is a crate's machine entry and empty for the locker.
var units: Array[Dictionary] = []
## Recipe id of the storage crate.
var crate_recipe: String
## Metres within which a unit's contents count for building and crafting.
var pull_range: float
## Metres within which the interact key opens a unit.
var interact_range: float
## Recipe id of the hopper, whose cargo hold is a unit; empty until `use_hold`.
var hopper_recipe: String = ""

var _cfg: Dictionary
var _limits: Dictionary = {}
var _hold_cfg: Dictionary = {}
var _hold_limits: Dictionary = {}


## Takes the `storage` tuning block and every material name (each gets the block's `stack_limit`).
func _init(cfg: Dictionary, materials: Array) -> void:
	_cfg = cfg
	crate_recipe = cfg["crate_recipe"]
	pull_range = cfg["pull_range"]
	interact_range = cfg["interact_range"]
	for type: String in materials:
		_limits[type] = int(cfg["stack_limit"])


## Takes the `travel` tuning block: a placed hopper gets a cargo hold unit labelled `hold_label` with `hold_slots`
## slots and one stack limit of `hold_stack` for every material.
func use_hold(travel: Dictionary) -> void:
	_hold_cfg = travel
	hopper_recipe = travel["hopper_recipe"]
	for type: String in _limits:
		_hold_limits[type] = int(travel["hold_stack"])


## True when `unit` is the hopper's cargo hold.
func is_hold(unit: Dictionary) -> bool:
	return hopper_recipe != "" and not unit.is_empty() and unit["entry"].get("id", "") == hopper_recipe


## Adds the pod's supply locker with `slots` slots at ground position `at` and returns its unit.
func add_locker(at: Vector2, slots: int) -> Dictionary:
	return _add(_cfg["locker_label"], slots, at, {})


## Adds a storage locker unit labelled `label` for the placed station `entry` (a base piece).
func add_station_locker(entry: Dictionary, label: String) -> Dictionary:
	return _add(label, int(_cfg["locker_slots"]), Vector2(entry["x"], entry["z"]), entry)


## The unit of machine or station `entry`, or empty.
func unit_of(entry: Dictionary) -> Dictionary:
	for unit: Dictionary in units:
		if is_same(unit["entry"], entry):
			return unit
	return {}


## Adds a crate unit for machine `entry` when it is a storage crate, or a cargo hold unit when it is the hopper;
## connect it to `Machines.machine_added`.
func on_machine_added(entry: Dictionary) -> void:
	if entry["id"] == crate_recipe:
		_add(_cfg["crate_label"], int(_cfg["crate_slots"]), Vector2(entry["x"], entry["z"]), entry)
	elif hopper_recipe != "" and entry["id"] == hopper_recipe:
		_add(_hold_cfg["hold_label"], int(_hold_cfg["hold_slots"]), Vector2(entry["x"], entry["z"]), entry, _hold_limits)


## Removes the unit of machine `entry` and adds whatever it held (and a hopper's tank fuel) to the entry's `spill`;
## connect it to `Machines.machine_removed`.
func on_machine_removed(entry: Dictionary) -> void:
	if Hopper.tank_of(entry) > 0 and not _hold_cfg.is_empty():
		var fuel: String = _hold_cfg["fuel_item"]
		var tank_spill: Dictionary = entry.get_or_add("spill", {})
		tank_spill[fuel] = int(tank_spill.get(fuel, 0)) + Hopper.tank_of(entry)
		entry["tank"] = 0
	for i in units.size():
		if is_same(units[i]["entry"], entry):
			var held: Dictionary = units[i]["box"].take_all()
			var spill: Dictionary = entry.get_or_add("spill", {})
			for type: String in held:
				spill[type] = int(spill.get(type, 0)) + int(held[type])
			units.remove_at(i)
			return


## The units of placed things (crates, station lockers, the hopper's hold), oldest first.
func crates() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for unit: Dictionary in units:
		if not unit["entry"].is_empty():
			out.append(unit)
	return out


## The pod locker's unit, or empty before it is added.
func locker() -> Dictionary:
	for unit: Dictionary in units:
		if unit["entry"].is_empty():
			return unit
	return {}


## Units within `radius` metres of ground position `p`, nearest first.
func in_range(p: Vector2, radius: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for unit: Dictionary in units:
		if p.distance_to(unit["at"]) <= radius:
			out.append(unit)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.distance_to(a["at"]) < p.distance_to(b["at"]))
	return out


## The nearest unit within `radius` metres of `p`, or empty when there is none.
func nearest(p: Vector2, radius: float) -> Dictionary:
	var near := in_range(p, radius)
	return near[0] if not near.is_empty() else {}


## Writes into `out` the units of each material in `backpack` plus every unit within the pull range of `p`.
## Fills the dictionary in place, so a holder of it sees the new counts.
func fill_available(out: Dictionary, backpack: Backpack, p: Vector2) -> void:
	for type: String in backpack.totals:
		out[type] = backpack.count(type)
	for unit: Dictionary in in_range(p, pull_range):
		var box: Backpack = unit["box"]
		for type: String in box.totals:
			out[type] = int(out.get(type, 0)) + box.count(type)


## Takes `cost` ({material: units}) from `backpack` first, then from the units in pull range of `p`, nearest
## first. The caller checks the cost is available first.
func take(cost: Dictionary, backpack: Backpack, p: Vector2) -> void:
	var near := in_range(p, pull_range)
	for material: String in cost:
		var left: int = int(cost[material]) - backpack.remove(material, int(cost[material]))
		for unit: Dictionary in near:
			if left <= 0:
				break
			left -= unit["box"].remove(material, left)


## Takes `cost` ({material: units}) from the units in pull range of `p` only, nearest first. The caller checks
## the cost is there first.
func take_from_units(cost: Dictionary, p: Vector2) -> void:
	var near := in_range(p, pull_range)
	for material: String in cost:
		var left := int(cost[material])
		for unit: Dictionary in near:
			if left <= 0:
				break
			left -= unit["box"].remove(material, left)


## Moves the stack in slot `i` of `from` into `to`, as much as fits. Returns how many units moved.
static func move_slot(from: Backpack, i: int, to: Backpack) -> int:
	if i < 0 or i >= from.slot_count() or from.slots[i]["type"] == "":
		return 0
	var type: String = from.slots[i]["type"]
	return from.remove_at(i, to.add(type, int(from.slots[i]["count"])))


## Moves every unit of `type` in `from` into `to`, as much as fits. Returns how many units moved.
static func move_type(from: Backpack, type: String, to: Backpack) -> int:
	return from.remove(type, to.add(type, from.count(type)))


## Moves everything in `from` that fits into `to`. Returns how many units moved.
static func move_all(from: Backpack, to: Backpack) -> int:
	var moved := 0
	for type: String in from.totals:
		moved += move_type(from, type, to)
	return moved


func _add(label: String, slot_count: int, at: Vector2, entry: Dictionary, limits: Dictionary = {}) -> Dictionary:
	var unit := {"label": label, "at": at, "box": Backpack.new(slot_count, _limits if limits.is_empty() else limits),
		"entry": entry}
	units.append(unit)
	return unit
