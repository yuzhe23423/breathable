class_name GridSolver
extends RefCounted
## Power-grid logic with no scene access, so it can be tested on plain data. `group` finds the grids: every
## source, battery and pole links every other one within its reach (the longer of the two reaches), linked parts
## form one grid, and a load joins the grid of the nearest member that reaches it. `step` runs one tick of one
## grid: life support is served first, every other load gets the share left (supply plus battery output divided
## by their demand), batteries take any surplus and cover any shortfall, each at up to its rate.
##
## Implements: design/gdd/base-building.md (rules 17-20), story 039.

## What a node is to the grid. Only sources, batteries and poles carry links; loads attach.
enum Kind { SOURCE, BATTERY, POLE, LOAD }


## Grid index for each of `nodes` ({pos: Vector2, reach: float, kind: Kind}), counting from 0 in the order the
## grids are first met; a load no member reaches gets -1.
static func group(nodes: Array) -> Array[int]:
	var ids: Array[int] = []
	ids.resize(nodes.size())
	ids.fill(-1)
	var count := 0
	for i in nodes.size():
		if nodes[i]["kind"] == Kind.LOAD or ids[i] >= 0:
			continue
		ids[i] = count
		var stack: Array[int] = [i]
		while not stack.is_empty():
			var a: int = stack.pop_back()
			for b in nodes.size():
				if ids[b] < 0 and nodes[b]["kind"] != Kind.LOAD and _linked(nodes[a], nodes[b]):
					ids[b] = count
					stack.append(b)
		count += 1
	for i in nodes.size():
		if nodes[i]["kind"] != Kind.LOAD:
			continue
		var at: Vector2 = nodes[i]["pos"]
		var best := INF
		for m in nodes.size():
			if nodes[m]["kind"] == Kind.LOAD:
				continue
			var distance := at.distance_to(nodes[m]["pos"])
			if distance <= float(nodes[m]["reach"]) and distance < best:
				best = distance
				ids[i] = ids[m]
	return ids


static func _linked(a: Dictionary, b: Dictionary) -> bool:
	var at: Vector2 = a["pos"]
	return at.distance_to(b["pos"]) <= maxf(float(a["reach"]), float(b["reach"]))


## One tick of one grid lasting `hours`. `supply` is the sources' output, `life` the life-support demand and
## `other` every other load's demand, all in kW. `charges` holds each battery's stored kWh (0..`capacity`) and is
## updated in place; each battery moves at most `rate` kW, surplus and shortfall split by how much each can take
## or give. Returns {life_share, share (0..1), battery_kw (positive while charging), life_short}.
static func step(supply: float, life: float, other: float, charges: Array[float], capacity: float, rate: float,
		hours: float) -> Dictionary:
	var can_give: Array[float] = []
	var can_take: Array[float] = []
	var give_total := 0.0
	var take_total := 0.0
	for charge in charges:
		var give := (rate if charge > 0.0 else 0.0) if hours <= 0.0 else minf(rate, charge / hours)
		var take := (rate if charge < capacity else 0.0) if hours <= 0.0 else minf(rate, (capacity - charge) / hours)
		can_give.append(give)
		can_take.append(take)
		give_total += give
		take_total += take
	var available := supply + give_total
	var life_share := 1.0 if life <= 0.0 else minf(1.0, available / life)
	var rest := maxf(available - life * life_share, 0.0)
	var share := 1.0 if other <= 0.0 else minf(1.0, rest / other)
	var flow := supply - life * life_share - other * share
	var moved := 0.0
	if flow > 0.0 and take_total > 0.0:
		moved = minf(flow, take_total)
		for k in charges.size():
			charges[k] = minf(capacity, charges[k] + moved * can_take[k] / take_total * hours)
	elif flow < 0.0 and give_total > 0.0:
		moved = -minf(-flow, give_total)
		for k in charges.size():
			charges[k] = maxf(0.0, charges[k] + moved * can_give[k] / give_total * hours)
	return {"life_share": life_share, "share": share, "battery_kw": moved, "life_short": life_share < 1.0}
