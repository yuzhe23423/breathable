class_name Rooms
extends RefCounted
## Sealed-room check for base pieces, as pure logic on grid keys. A room is a 4-connected set of foundation
## cells (shared walls between cells do not split it). It is sealed when every outer edge (an edge with a room
## cell on one side and no foundation on the other) holds a wall, window wall or airlock door, every cell has a
## roof, and at least one outer edge is an airlock door. A door's open or closed state never matters.
## Cells are Vector2i (i, j): the square [i, i+1] x [j, j+1] in grid units. Edges are keys from `edge_key`:
## "h:i:j" runs along x at z = j (from x = i to i + 1), "v:i:j" runs along z at x = i (from z = j to j + 1).
##
## Implements: design/gdd/base-building.md (rule 6, Edge Cases "Two rooms sharing a wall").

## What an edge holds: a closing piece or the way in.
enum Edge { WALL, AIRLOCK }
## Why a room is not sealed, in the order the HUD reports them.
enum Status { SEALED, MISSING_WALL, MISSING_ROOF, NO_AIRLOCK }

## Rooms found by the last `compute`: {cells: Array[Vector2i], status: Status, open_edges: Array[String]}.
var list: Array[Dictionary] = []

var _room_of: Dictionary = {}


## Key of the edge along `axis` ("h" or "v") at grid line (i, j).
static func edge_key(axis: String, i: int, j: int) -> String:
	return "%s:%d:%d" % [axis, i, j]


## The four edges of `cell` with the neighbour across each: [[edge key, neighbour cell], ...].
static func cell_edges(cell: Vector2i) -> Array:
	return [
		[edge_key("h", cell.x, cell.y), cell + Vector2i(0, -1)],
		[edge_key("h", cell.x, cell.y + 1), cell + Vector2i(0, 1)],
		[edge_key("v", cell.x, cell.y), cell + Vector2i(-1, 0)],
		[edge_key("v", cell.x + 1, cell.y), cell + Vector2i(1, 0)],
	]


## The two cells either side of edge `key`.
static func edge_cells(key: String) -> Array[Vector2i]:
	var parts := key.split(":")
	var i := parts[1].to_int()
	var j := parts[2].to_int()
	if parts[0] == "h":
		return [Vector2i(i, j - 1), Vector2i(i, j)]
	return [Vector2i(i - 1, j), Vector2i(i, j)]


## The two grid corners edge `key` runs between.
static func edge_ends(key: String) -> Array[Vector2i]:
	var parts := key.split(":")
	var from := Vector2i(parts[1].to_int(), parts[2].to_int())
	return [from, from + (Vector2i.RIGHT if parts[0] == "h" else Vector2i.DOWN)]


## Rebuilds `list` from the foundation cells ({Vector2i: anything}), the closed edges ({edge key: Edge}) and the
## roofed cells ({Vector2i: anything}).
func compute(foundations: Dictionary, edges: Dictionary, roofs: Dictionary) -> void:
	list.clear()
	_room_of.clear()
	for start: Vector2i in foundations:
		if _room_of.has(start):
			continue
		var index := list.size()
		var cells: Array[Vector2i] = [start]
		_room_of[start] = index
		var k := 0
		while k < cells.size():
			for pair: Array in cell_edges(cells[k]):
				var next: Vector2i = pair[1]
				if foundations.has(next) and not _room_of.has(next):
					_room_of[next] = index
					cells.append(next)
			k += 1
		list.append(_judge(cells, foundations, edges, roofs))


func _judge(cells: Array[Vector2i], foundations: Dictionary, edges: Dictionary, roofs: Dictionary) -> Dictionary:
	var open_edges: Array[String] = []
	var airlock := false
	var roofed := true
	for cell in cells:
		if not roofs.has(cell):
			roofed = false
		for pair: Array in cell_edges(cell):
			if foundations.has(pair[1]):
				continue
			if not edges.has(pair[0]):
				open_edges.append(pair[0])
			elif edges[pair[0]] == Edge.AIRLOCK:
				airlock = true
	var status := Status.SEALED
	if not open_edges.is_empty():
		status = Status.MISSING_WALL
	elif not roofed:
		status = Status.MISSING_ROOF
	elif not airlock:
		status = Status.NO_AIRLOCK
	return {"cells": cells, "status": status, "open_edges": open_edges}


## The room holding `cell`, or an empty dictionary.
func room_of(cell: Vector2i) -> Dictionary:
	return list[_room_of[cell]] if _room_of.has(cell) else {}


## True when `cell` belongs to a sealed room.
func is_sealed(cell: Vector2i) -> bool:
	var room := room_of(cell)
	return not room.is_empty() and room["status"] == Status.SEALED
