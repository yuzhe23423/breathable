class_name Recipes
extends RefCounted
## The machine recipes: costs, terraform unlocks and how many copies of each are built.
## Each extra copy built multiplies every material cost by `cost_growth`, rounded up.
## It owns no player state; callers pass in the carried counts and terraform percent.
##
## Implements: design/game-brief.md (Features item 3).

## Recipe ids in menu order.
var ids: Array[String] = []
## Cost multiplier per copy already built.
var cost_growth: float

var _entries: Dictionary = {}
var _where_found: Dictionary
var _built: Dictionary = {}


## Takes the "recipes" block of tuning.json.
func _init(config: Dictionary) -> void:
	cost_growth = config["cost_growth"]
	_where_found = config["where_found"]
	for entry: Dictionary in config["list"]:
		var id: String = entry["id"]
		ids.append(id)
		_entries[id] = entry
		_built[id] = 0


## True when `id` is a known recipe.
func has(id: String) -> bool:
	return _entries.has(id)


## Display name of a recipe.
func label_of(id: String) -> String:
	return _entries[id]["label"]


## True when the recipe's machine may only stand on a free resource node (`on_node` in its entry).
func on_node(id: String) -> bool:
	return _entries[id].get("on_node", false)


## True when the recipe's machine may only stand outside the crater rim (`outside_rim` in its entry).
func outside_rim(id: String) -> bool:
	return _entries[id].get("outside_rim", false)


## Terraform percent at which a recipe unlocks.
func unlock_percent(id: String) -> float:
	return _entries[id]["unlock_percent"]


## Where a material is found, as shown in missing-item hints.
func where_found(material: String) -> String:
	return _where_found[material]


## True once terraform progress has reached the recipe's threshold.
func is_unlocked(id: String, terraform_percent: float) -> bool:
	return terraform_percent >= unlock_percent(id)


## Copies of `id` built so far.
func built_count(id: String) -> int:
	return _built[id]


## Records one more copy built; story 004 calls this when a machine is placed.
func add_built(id: String) -> void:
	_built[id] += 1


## Records one copy fewer, when a machine is deconstructed; never below zero.
func remove_built(id: String) -> void:
	_built[id] = maxi(_built[id] - 1, 0)


## Material costs of the next copy: ceili(base x cost_growth ^ copies built) per material. A recipe's own
## `cost_growth` (base pieces: 1, a flat cost) overrides the shared one.
func cost_of(id: String) -> Dictionary:
	var base: Dictionary = _entries[id]["cost"]
	var factor := pow(float(_entries[id].get("cost_growth", cost_growth)), _built[id])
	var cost := {}
	for material: String in base:
		cost[material] = ceili(float(base[material]) * factor)
	return cost


## Materials still short for the next copy, as {material: units short}; empty when affordable.
func missing(id: String, carried: Dictionary) -> Dictionary:
	var cost := cost_of(id)
	var short := {}
	for material: String in cost:
		var lacking: int = cost[material] - int(carried.get(material, 0))
		if lacking > 0:
			short[material] = lacking
	return short


## True when the recipe is unlocked and every material is carried.
func can_build(id: String, terraform_percent: float, carried: Dictionary) -> bool:
	return is_unlocked(id, terraform_percent) and missing(id, carried).is_empty()
