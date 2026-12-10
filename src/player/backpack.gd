class_name Backpack
extends RefCounted
## The player's backpack: a fixed number of slots, each holding one material up to that material's stack
## limit. A pickup tops up existing stacks of its material before taking a free slot; whatever does not fit
## is refused, and the caller decides what happens to it. Holds plain data only, so it is unit-testable.
##
## Implements: design/gdd/inventory-crafting.md (Core Rules 1-3, 11).

## Emitted after any change to the slots or their number.
signal changed

## Keys of the `backpack` tuning block.
const KEYS := ["slots", "stack_limits", "full_message"]

## Slots in order, each {type: String, count: int}; an empty slot has type "" and count 0.
var slots: Array[Dictionary] = []
## Units carried by material, for every known material (0 when none). Kept in step with `slots`; read it,
## never write it.
var totals: Dictionary = {}

var _limits: Dictionary = {}


## `slot_count` free slots; `limits` maps each material to its stack limit (materials missing from it
## cannot be carried).
func _init(slot_count: int, limits: Dictionary) -> void:
	for type: String in limits:
		_limits[type] = int(limits[type])
		totals[type] = 0
	set_slot_count(slot_count)


## Number of slots.
func slot_count() -> int:
	return slots.size()


## Changes the number of slots. Growing adds free slots at the end; shrinking only removes trailing free
## slots, so nothing carried is lost.
func set_slot_count(n: int) -> void:
	while slots.size() < n:
		slots.append({"type": "", "count": 0})
	while slots.size() > n and slots[-1]["type"] == "":
		slots.pop_back()
	changed.emit()


## Stack limit of `type`, or 0 when it cannot be carried.
func limit_of(type: String) -> int:
	return _limits.get(type, 0)


## Units of `type` carried.
func count(type: String) -> int:
	return totals.get(type, 0)


## Units of `type` that would still fit: room left in its stacks plus whole free slots.
func free_for(type: String) -> int:
	var limit := limit_of(type)
	var room := 0
	for slot: Dictionary in slots:
		if slot["type"] == type:
			room += limit - int(slot["count"])
		elif slot["type"] == "":
			room += limit
	return room


## Adds up to `n` units of `type`, existing stacks first, then free slots in order. Returns how many went in.
func add(type: String, n: int) -> int:
	var limit := limit_of(type)
	if limit <= 0 or n <= 0:
		return 0
	var left := n
	for pass_free: bool in [false, true]:
		for slot: Dictionary in slots:
			if left <= 0:
				break
			if slot["type"] == "" and pass_free:
				slot["type"] = type
			if slot["type"] != type:
				continue
			var put := mini(left, limit - int(slot["count"]))
			slot["count"] += put
			left -= put
	var added := n - left
	if added > 0:
		totals[type] += added
		changed.emit()
	return added


## Removes up to `n` units of `type`, from the last stacks first; an emptied slot becomes free. Returns how
## many came out.
func remove(type: String, n: int) -> int:
	var left := n
	for i in range(slots.size() - 1, -1, -1):
		var slot := slots[i]
		if left <= 0:
			break
		if slot["type"] != type:
			continue
		var take := mini(left, int(slot["count"]))
		slot["count"] -= take
		left -= take
		if slot["count"] == 0:
			slot["type"] = ""
	var removed := n - left
	if removed > 0:
		totals[type] -= removed
		changed.emit()
	return removed


## Removes up to `n` units from slot `i` only; an emptied slot becomes free. Returns how many came out.
func remove_at(i: int, n: int) -> int:
	if i < 0 or i >= slots.size() or slots[i]["type"] == "" or n <= 0:
		return 0
	var type: String = slots[i]["type"]
	var take := mini(n, int(slots[i]["count"]))
	slots[i]["count"] -= take
	if slots[i]["count"] == 0:
		slots[i]["type"] = ""
	totals[type] -= take
	changed.emit()
	return take


## Sets the carried amount of `type` to `n` (or as much of it as fits). Returns the new amount.
func set_amount(type: String, n: int) -> int:
	remove(type, count(type))
	add(type, n)
	return count(type)


## Empties slot `i` and returns what it held as {type: count}; empty when the slot was free.
func drop_slot(i: int) -> Dictionary:
	if i < 0 or i >= slots.size() or slots[i]["type"] == "":
		return {}
	var type: String = slots[i]["type"]
	var n: int = slots[i]["count"]
	slots[i] = {"type": "", "count": 0}
	totals[type] -= n
	changed.emit()
	return {type: n}


## Empties every slot and returns what they held as {type: count}.
func take_all() -> Dictionary:
	var out := {}
	for type: String in totals:
		if totals[type] > 0:
			out[type] = totals[type]
			totals[type] = 0
	for i in slots.size():
		slots[i] = {"type": "", "count": 0}
	changed.emit()
	return out
