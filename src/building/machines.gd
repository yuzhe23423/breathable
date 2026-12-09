class_name Machines
extends RefCounted
## The placed machines as plain data: a list of {id, x, z} dictionaries on the ground plane.
## Machine nodes are built from these entries, and the overlap and field checks read them.
## Footprints are square, in grid cells; yaw is not stored because machines are never rotated.
## An entry may also carry `running` (false while the machine is idle); `PowerGrid` writes it for
## Sabatier plants and `Terraform` adds no rate for an entry whose `running` is false.
##
## Implements: design/game-brief.md (Features item 4).

## Emitted after an entry is appended.
signal machine_added(entry: Dictionary)

## Placed machines, oldest first.
var list: Array[Dictionary] = []

var _sizes: Dictionary[String, float] = {}


## Takes the `recipes.list` entries (for `footprint`, in cells) and the grid size in metres.
func _init(recipe_list: Array, grid: float) -> void:
	for entry: Dictionary in recipe_list:
		var id: String = entry["id"]
		_sizes[id] = float(entry["footprint"]) * grid


## Side length in metres of the square footprint of machine `id`.
func size_of(id: String) -> float:
	return _sizes[id]


## Appends a machine at ground position (x, z) and returns its entry.
func add(id: String, x: float, z: float) -> Dictionary:
	var entry := {"id": id, "x": x, "z": z}
	list.append(entry)
	machine_added.emit(entry)
	return entry


## True when a footprint of machine `id` centred at `at` overlaps a placed machine
## (touching edges do not count).
func overlaps(id: String, at: Vector2) -> bool:
	var half: float = _sizes[id] * 0.5
	for entry: Dictionary in list:
		var other: String = entry["id"]
		var reach: float = half + _sizes[other] * 0.5
		if absf(at.x - float(entry["x"])) < reach and absf(at.y - float(entry["z"])) < reach:
			return true
	return false


## True when `p` (x, z) is within `radius` metres of any placed machine of type `id`.
func in_field(id: String, p: Vector2, radius: float) -> bool:
	for entry: Dictionary in list:
		if entry["id"] == id and Vector2(entry["x"], entry["z"]).distance_to(p) <= radius:
			return true
	return false
