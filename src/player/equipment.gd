class_name Equipment
extends RefCounted
## Body equipment made at a fabricator: servo boots, a bigger O₂ tank, a jetpack and a cargo rack. A made piece is a
## backpack item until equipped; an equipped piece is kept by every later unit. Holds the costs, unlocks and effect values from the
## `equipment` block of tuning.json and which pieces are owned; callers pass in carried counts and
## terraform percent, the same way as `Recipes`.
##
## Implements: design/gdd/expansion.md (Core Rule 8, Jetpack states); design/gdd/inventory-crafting.md
## (Core Rule 2).

## Every equipment id, in the order the tuning list must give them.
const IDS: Array[String] = ["boots", "tank", "jetpack", "rack"]
## Keys every list entry needs.
const ENTRY_KEYS := ["id", "label", "unlock_percent", "cost"]
## Keys of the `equipment` tuning block.
const KEYS := ["list", "boots_walk_speed", "tank_o2_max", "install_seconds", "jetpack", "rack_slots", "craft_seconds",
	"slot_text", "owned_message", "rack_busy_message", "locked_format"]
## Keys of the `equipment.jetpack` tuning block.
const JETPACK_KEYS := ["thrust", "max_seconds", "seconds_per_fuel", "fuel"]

## Equipment ids in menu order.
var ids: Array[String] = []
## Walk speed, in m/s, with the servo boots (sprint multiplies it as usual).
var boots_walk_speed: float
## Oxygen capacity with the bigger tank.
var tank_o2_max: float
## Seconds the install line stays on the visor.
var install_seconds: float
## Upward acceleration of the jetpack, in m/s², on top of gravity.
var jet_thrust: float
## Seconds of thrust allowed per airtime.
var jet_max_seconds: float
## Seconds of thrust that burn one unit of fuel.
var jet_seconds_per_fuel: float
## Carried item the jetpack burns.
var jet_fuel: String
## Backpack slots the cargo rack adds.
var rack_slots: int
## Seconds a fabricator takes to make one piece.
var craft_seconds: float
## Body slot line of a piece not equipped and not carried.
var slot_text: String
## Refusal when equipping a piece already equipped.
var owned_message: String
## Refusal when taking the cargo rack off while its slots hold anything.
var rack_busy_message: String
## Fabricator refusal for a piece still locked, with its unlock percent.
var locked_format: String

var _entries: Dictionary = {}
var _owned: Dictionary = {}


## Takes the `equipment` block of tuning.json.
func _init(config: Dictionary) -> void:
	for entry: Dictionary in config["list"]:
		var id: String = entry["id"]
		ids.append(id)
		_entries[id] = entry
		_owned[id] = false
	boots_walk_speed = config["boots_walk_speed"]
	tank_o2_max = config["tank_o2_max"]
	install_seconds = config["install_seconds"]
	var jet: Dictionary = config["jetpack"]
	jet_thrust = jet["thrust"]
	jet_max_seconds = jet["max_seconds"]
	jet_seconds_per_fuel = jet["seconds_per_fuel"]
	jet_fuel = jet["fuel"]
	rack_slots = int(config["rack_slots"])
	craft_seconds = config["craft_seconds"]
	slot_text = config["slot_text"]
	owned_message = config["owned_message"]
	rack_busy_message = config["rack_busy_message"]
	locked_format = config["locked_format"]


## True when `id` is a known piece.
func has(id: String) -> bool:
	return _entries.has(id)


## Display name of a piece.
func label_of(id: String) -> String:
	return _entries[id]["label"]


## Terraform percent at which a piece unlocks.
func unlock_percent(id: String) -> float:
	return _entries[id]["unlock_percent"]


## True once terraform progress has reached the piece's threshold.
func is_unlocked(id: String, terraform_percent: float) -> bool:
	return terraform_percent >= unlock_percent(id)


## Material cost of a piece; it never grows, as each piece is crafted once.
func cost_of(id: String) -> Dictionary:
	return _entries[id]["cost"]


## Materials still short, as {material: units short}; empty when affordable.
func missing(id: String, carried: Dictionary) -> Dictionary:
	var short := {}
	var cost := cost_of(id)
	for material: String in cost:
		var lacking: int = int(cost[material]) - int(carried.get(material, 0))
		if lacking > 0:
			short[material] = lacking
	return short


## True when the piece is owned.
func owns(id: String) -> bool:
	return _owned.get(id, false)


## Marks the piece equipped.
func grant(id: String) -> void:
	_owned[id] = true


## Marks the piece no longer equipped.
func revoke(id: String) -> void:
	_owned[id] = false
