class_name Fabricator
extends RefCounted
## A station (fabricator, smelter, assembler): turns materials into parts, one job at a time from a short queue. The caller
## pays a job's cost when it is queued; the job records what was paid so removing it refunds exactly that.
## A finished job's parts go to the backpack, else the pod locker; when neither has room the job waits
## (and the queue behind it) until one does. Jobs run whether or not anyone is watching. Plain data only, so
## it is unit-testable.
##
## Implements: design/gdd/inventory-crafting.md (Core Rule 8, Edge Cases).

## Emitted after the queue changes: a job queued, removed or finished.
signal changed

## Keys of each `stations` tuning block.
const KEYS := ["queue_size", "interact_range", "label", "prompt", "waiting_message", "queue_full_message",
	"no_room_message", "missing_format", "recipes"]
## Keys of each recipe of a station (`makes`, the item made, is optional and defaults to `id`).
const RECIPE_KEYS := ["id", "cost", "seconds", "units"]

## Recipe ids in menu order.
var ids: Array[String] = []
## Most jobs the queue holds, the running one included.
var queue_size: int
## Metres within which the interact key opens the station.
var interact_range: float
## Queued jobs, the running one first, each {id: String, paid: Dictionary}.
var jobs: Array[Dictionary] = []
## Seconds worked on the running job (held at its full time while it waits for space).
var elapsed: float = 0.0
## True while the running job is done but neither the backpack nor the locker has room for its parts.
var waiting: bool = false

## Terraform percent each locked recipe needs, by recipe id (the equipment pieces at a fabricator).
var unlocks: Dictionary = {}
## Refusal for a recipe still locked, with its unlock percent.
var locked_format: String = ""
var _entries: Dictionary = {}
var _backpack: Backpack
var _locker_of: Callable


## Takes the station's `stations` tuning block, the backpack and `locker`, a `func() -> Backpack` giving the box
## finished parts and refunds go to when the backpack is full.
func _init(cfg: Dictionary, backpack: Backpack, locker: Callable) -> void:
	queue_size = int(cfg["queue_size"])
	interact_range = cfg["interact_range"]
	_backpack = backpack
	_locker_of = locker
	for entry: Dictionary in cfg["recipes"]:
		ids.append(entry["id"])
		_entries[entry["id"]] = entry


## Raw materials one job of part `id` costs, as {material: units}.
func cost_of(id: String) -> Dictionary:
	var cost := {}
	for material: String in _entries[id]["cost"]:
		cost[material] = int(_entries[id]["cost"][material])
	return cost


## Item one job of recipe `id` makes: its `makes`, else the id itself.
func item_of(id: String) -> String:
	return _entries[id].get("makes", id)


## Seconds one job of part `id` takes.
func seconds_of(id: String) -> float:
	return float(_entries[id]["seconds"])


## Parts one job of `id` makes.
func units_of(id: String) -> int:
	return int(_entries[id]["units"])


## True when no more jobs fit in the queue.
func is_full() -> bool:
	return jobs.size() >= queue_size


## How far the running job is, 0 to 1; 0 when the queue is empty.
func progress() -> float:
	if jobs.is_empty():
		return 0.0
	return clampf(elapsed / seconds_of(jobs[0]["id"]), 0.0, 1.0)


## Adds a job for part `id` at the back of the queue; `paid` is what the caller took for it (refunded on
## removal). Returns false, adding nothing, when the queue is full.
func enqueue(id: String, paid: Dictionary) -> bool:
	if is_full() or not _entries.has(id):
		return false
	jobs.append({"id": id, "paid": paid.duplicate()})
	changed.emit()
	return true


## True when the last job's refund fits in the backpack and locker together.
func can_refund_last() -> bool:
	if jobs.is_empty():
		return false
	var paid: Dictionary = jobs[-1]["paid"]
	for material: String in paid:
		if _backpack.free_for(material) + _locker().free_for(material) < int(paid[material]):
			return false
	return true


## Removes the last queued job (the running one when it is alone) and refunds what was paid for it to the
## backpack, then the locker. Returns false, changing nothing, when the queue is empty or the refund does not fit.
func remove_last() -> bool:
	if not can_refund_last():
		return false
	var job: Dictionary = jobs.pop_back()
	for material: String in job["paid"]:
		var left: int = int(job["paid"][material]) - _backpack.add(material, int(job["paid"][material]))
		_locker().add(material, left)
	if jobs.is_empty():
		elapsed = 0.0
		waiting = false
	changed.emit()
	return true


## Advances the running job by `delta` seconds; a done job delivers its parts when they fit, else waits.
func update(delta: float) -> void:
	if jobs.is_empty():
		return
	var id: String = jobs[0]["id"]
	elapsed = minf(elapsed + delta, seconds_of(id))
	if elapsed < seconds_of(id):
		return
	var units := units_of(id)
	var item := item_of(id)
	waiting = _backpack.free_for(item) + _locker().free_for(item) < units
	if waiting:
		return
	_locker().add(item, units - _backpack.add(item, units))
	jobs.pop_front()
	elapsed = 0.0
	changed.emit()


func _locker() -> Backpack:
	return _locker_of.call()
