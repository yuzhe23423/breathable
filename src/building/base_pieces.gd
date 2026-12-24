class_name BasePieces
extends Node3D
## Base pieces on the `base.grid` cell grid, aligned to the world origin: foundations, roofs and cradles sit on
## cells, walls, window walls and airlock doors on cell edges (see `Rooms` for the cell and edge keys). Holds the
## placed pieces as plain entries ({id, x, z, y, cell, edge, axis, turns}; y is the floor top), builds a model for each,
## re-runs the sealed-room check after every add and remove, slides airlock doors open while the player is near,
## and answers the player's floor, wall-collision and sealed-room questions. Crafted stations are cell pieces too,
## allowed only on the floor of a sealed room, one per cell.
##
## Implements: design/gdd/base-building.md (rules 5-10, Edge Cases); design/game-brief.md (Features items 34-35).

## Emitted after a piece is added or removed and the rooms are recomputed.
signal changed
## Emitted after piece `entry` is added.
signal piece_added(entry: Dictionary)
## Emitted after piece `entry` is taken out.
signal piece_removed(entry: Dictionary)
## Role of each base piece recipe.
const ROLES := {"foundation": "foundation", "wall": "wall", "window_wall": "wall", "airlock": "airlock", "roof": "roof",
	"cradle": "cradle", "fabricator": "station", "storage_locker": "station", "terminal": "station",
	"smelter": "station", "assembler": "station", "printer": "station", "bioreactor": "station"}
## What each crafted station does: a part queue (with the `stations` tuning block of the same id), a storage locker
## the terminal (terraform notes and logs) or an algae bioreactor (`Bioreactors`).
const STATION_KINDS := {"fabricator": "queue", "smelter": "queue", "assembler": "queue", "printer": "queue",
	"storage_locker": "locker", "terminal": "terminal", "bioreactor": "bioreactor"}
## Keys the `base` tuning block must hold.
const CFG_KEYS := ["grid", "wall_height", "floor_lift", "max_slope_spread", "o2_refill", "warmth_refill",
	"door_range", "door_speed", "aim_depth", "sealed_text", "missing_wall_text", "missing_roof_text", "no_airlock_text",
	"occupied_reason", "need_foundation_reason", "station_reason", "roof_reason", "walls_reason", "sealed_room_reason",
	"station_range", "locker_label_text", "lamp"]
const SAMPLES := 3
const ROOF_THICKNESS := 0.25
const DOOR_PASS := 0.9
## Parts nobody places: they close the gaps the pieces leave between them. A pier stands where the cut corners of floor tiles meet, where
## a wall's post stands or where the ground drops away under a floor, a cap lies where those of roof slabs meet, and a step carries an
## airlock's outer side.
const PIER := "foundation_pier"
const CAP := "roof_cap"
const STEP := "airlock_step"
## How far a pier reaches below the floor, how tall it is and how far it reaches from its middle, in metres; and how many more at most
## stand one below the other under it.
const PIER_DEEP := 1.2
const PIER_TALL := 1.165
const PIER_HALF := 0.287
const LEGS_MOST := 12
## Walls along z stand this much higher, in metres, so that where two posts cross their tops never share a plane.
const CROSSING_LIFT := 0.0015

## The sealed-room state, recomputed on every change.
var rooms := Rooms.new()
## Placed pieces, oldest first.
var list: Array[Dictionary] = []
## Cell size in metres.
var grid: float = 3.0
## The parts that close the gaps now: {node, place, anchor} by what and where ("foundation_pier@3,4", "airlock_step@h:3:4").
var fillers: Dictionary[String, Dictionary] = {}

## The site's frame the pieces are placed through. Pieces of one connected structure share the frame of the first
## piece placed (its `anchor`), so they meet exactly and the structure is rigid (ADR-0002 decision 5).
var frame := SiteFrame.flat()

var _cfg: Dictionary
var _terrain: Terrain
var _watch: Node3D
var _cells: Dictionary = {}
var _edges: Dictionary = {}
var _lamps: Array[OmniLight3D] = []


## Takes the `base` tuning block, the terrain and the node whose nearness opens airlock doors (the player).
func setup(cfg: Dictionary, terrain: Terrain, watch: Node3D) -> void:
	_cfg = cfg
	_terrain = terrain
	_watch = watch
	grid = float(cfg["grid"])


## True when recipe `id` is a base piece.
static func is_piece(id: String) -> bool:
	return ROLES.has(id)


## Key of the station in `entry`, unique while it stands (one station per cell).
static func station_key(entry: Dictionary) -> String:
	return "%s@%d,%d" % [entry["id"], entry["cell"].x, entry["cell"].y]


static func _on_edge(id: String) -> bool:
	return ROLES.get(id, "") in ["wall", "airlock"]


## The cell holding ground point (x, z).
func cell_at(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / grid), floori(z / grid))


## Where piece `id` goes when aimed at `at` with the ghost turned `turns` quarter turns: the cell under the aim, or
## for an edge piece the nearest edge of that cell running along x (even turns) or z (odd turns). A foundation sits
## `floor_lift` above the highest ground of its cell, or level with a neighbouring foundation the ground stays under.
func snap(id: String, at: Vector3, turns: int) -> Dictionary:
	var cell := cell_at(at.x, at.z)
	var spot := {"id": id, "cell": cell, "edge": "", "axis": ""}
	if _on_edge(id):
		if posmod(turns, 2) == 0:
			var j := cell.y + (1 if at.z / grid - cell.y >= 0.5 else 0)
			spot["edge"] = Rooms.edge_key("h", cell.x, j)
			spot["axis"] = "h"
			spot["x"] = (cell.x + 0.5) * grid
			spot["z"] = j * grid
		else:
			var i := cell.x + (1 if at.x / grid - cell.x >= 0.5 else 0)
			spot["edge"] = Rooms.edge_key("v", i, cell.y)
			spot["axis"] = "v"
			spot["x"] = i * grid
			spot["z"] = (cell.y + 0.5) * grid
		var y := -INF
		for side: Vector2i in Rooms.edge_cells(spot["edge"]):
			if _has(side, "foundation"):
				y = maxf(y, float(_cells[side]["foundation"]["y"]))
		spot["y"] = y if y > -INF else _terrain.height_at(spot["x"], spot["z"])
		return spot
	spot["x"] = (cell.x + 0.5) * grid
	spot["z"] = (cell.y + 0.5) * grid
	if ROLES[id] == "station":
		spot["turns"] = posmod(turns, 4)
	if ROLES[id] == "foundation":
		var high := _level(cell)[1]
		spot["y"] = high + float(_cfg["floor_lift"])
		for pair: Array in Rooms.cell_edges(cell):
			if _has(pair[1], "foundation") and high <= float(_cells[pair[1]]["foundation"]["y"]):
				spot["y"] = float(_cells[pair[1]]["foundation"]["y"])
				break
	elif _has(cell, "foundation"):
		spot["y"] = float(_cells[cell]["foundation"]["y"])
	else:
		spot["y"] = _terrain.height_at(spot["x"], spot["z"])
	return spot


## [lowest, highest] terrain height sampled over `cell`.
func _level(cell: Vector2i) -> Array[float]:
	var low := INF
	var high := -INF
	for a in SAMPLES:
		for b in SAMPLES:
			var h := _terrain.height_at((cell.x + float(a) / (SAMPLES - 1)) * grid, (cell.y + float(b) / (SAMPLES - 1)) * grid)
			low = minf(low, h)
			high = maxf(high, h)
	return [low, high]


func _has(cell: Vector2i, layer: String) -> bool:
	return _cells.has(cell) and _cells[cell].has(layer)


## Why the piece in `spot` (from `snap`) cannot be built there, from the base rules alone, or "".
func check(spot: Dictionary) -> String:
	var cell: Vector2i = spot["cell"]
	match ROLES[spot["id"]]:
		"foundation":
			if _has(cell, "foundation"):
				return _cfg["occupied_reason"]
			var level := _level(cell)
			if level[1] - level[0] > float(_cfg["max_slope_spread"]):
				return "too steep — find flatter ground"
		"wall", "airlock":
			if _edges.has(spot["edge"]):
				return _cfg["occupied_reason"]
			if not Rooms.edge_cells(spot["edge"]).any(func(side: Vector2i) -> bool: return _has(side, "foundation")):
				return _cfg["need_foundation_reason"]
		_:
			var role: String = ROLES[spot["id"]]
			if role == "station" and (not _has(cell, "foundation") or not rooms.is_sealed(cell)):
				return _cfg["sealed_room_reason"]
			if not _has(cell, "foundation"):
				return _cfg["need_foundation_reason"]
			if _has(cell, role) or (role in ["station", "cradle"] and (_has(cell, "station") or _has(cell, "cradle"))):
				return _cfg["occupied_reason"]
	return ""


## Adds the piece in `spot` (from `snap`), builds its model and recomputes the rooms; returns its entry.
func add(spot: Dictionary) -> Dictionary:
	var entry := spot.duplicate()
	entry["open"] = 0.0
	list.append(entry)
	if entry["edge"] != "":
		_edges[entry["edge"]] = entry
	else:
		if not _cells.has(entry["cell"]):
			_cells[entry["cell"]] = {}
		_cells[entry["cell"]][ROLES[entry["id"]]] = entry
	entry["anchor"] = anchor_for(entry)
	var model := MachineModels.build(entry["id"])
	RoomLamp.reach(model, ROLES[entry["id"]] not in ["station", "cradle"])
	add_child(model)
	frame.place_rigid(model, local_transform(entry), entry["anchor"])
	entry["node"] = model
	_fill_round(entry)
	_recompute()
	piece_added.emit(entry)
	return entry


## The local transform of piece `entry`'s model: at its spot, turned by its yaw, scaled to the grid.
func local_transform(entry: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw_of(entry)) * Basis.from_scale(model_scale(entry["id"])),
		Vector3(entry["x"], float(entry["y"]) + (CROSSING_LIFT if entry["axis"] == "v" else 0.0), entry["z"]))


## Re-places every piece's model through `frame` (after the frame changes).
func replace_models() -> void:
	for entry in list:
		if is_instance_valid(entry.get("node")):
			frame.place_rigid(entry["node"], local_transform(entry), entry["anchor"])
	for key in fillers:
		frame.place_rigid(fillers[key]["node"], fillers[key]["place"], fillers[key]["anchor"])
	_hang_lamps()


## The anchor of the structure `entry` joins: that of a piece it touches (in its cell, on its cell's edges, or the
## foundation across an edge), else its own spot, starting a new structure.
func anchor_for(entry: Dictionary) -> Vector3:
	var cells: Array[Vector2i] = []
	if entry["edge"] != "":
		cells = Rooms.edge_cells(entry["edge"])
	else:
		cells = [entry["cell"]]
		for pair: Array in Rooms.cell_edges(entry["cell"]):
			cells.append(pair[1])
	for other in list:
		if is_same(other, entry) or not other.has("anchor"):
			continue
		var touches: bool = cells.has(other["cell"]) if other["edge"] == "" \
			else Rooms.edge_cells(other["edge"]).any(func(c: Vector2i) -> bool: return cells.has(c))
		if touches:
			return other["anchor"]
	return Vector3(entry["x"], entry["y"], entry["z"])


## Takes `entry` out, frees its model and recomputes the rooms.
func remove(entry: Dictionary) -> void:
	for i in list.size():
		if is_same(list[i], entry):
			list.remove_at(i)
			break
	if entry["edge"] != "":
		_edges.erase(entry["edge"])
	elif _cells.has(entry["cell"]):
		_cells[entry["cell"]].erase(ROLES[entry["id"]])
		if _cells[entry["cell"]].is_empty():
			_cells.erase(entry["cell"])
	if is_instance_valid(entry.get("node")):
		entry["node"].queue_free()
	_fill_round(entry)
	_recompute()
	piece_removed.emit(entry)


# Puts up or takes down what closes the gaps round `entry`, which came or went.
func _fill_round(entry: Dictionary) -> void:
	var corners: Array[Vector2i]
	var edges: Array[String]
	if entry["edge"] == "":
		var cell: Vector2i = entry["cell"]
		corners = [cell, cell + Vector2i.RIGHT, cell + Vector2i.DOWN, cell + Vector2i.ONE]
		edges.assign(Rooms.cell_edges(cell).map(func(pair: Array) -> String: return pair[0]))
	else:
		corners = Rooms.edge_ends(entry["edge"])
		edges = [entry["edge"]]
	for corner in corners:
		_fill_corner(corner)
	for edge in edges:
		_fill_doorstep(edge)


# A pier under corner `corner` of the grid and a cap over it, where they are needed: where pieces meet, where a wall's post stands and
# where the ground drops away under a floor. Where the levels differ the highest counts.
func _fill_corner(corner: Vector2i) -> void:
	var tiles: Array[Dictionary] = []
	var slabs: Array[Dictionary] = []
	for cell: Vector2i in [corner, corner + Vector2i.LEFT, corner + Vector2i.UP, corner - Vector2i.ONE]:
		if _has(cell, "foundation"):
			tiles.append(_cells[cell]["foundation"])
		if _has(cell, "roof"):
			slabs.append(_cells[cell]["roof"])
	var post := [Rooms.edge_key("h", corner.x, corner.y), Rooms.edge_key("h", corner.x - 1, corner.y), Rooms.edge_key("v", corner.x, corner.y),
		Rooms.edge_key("v", corner.x, corner.y - 1)].any(func(edge: String) -> bool: return _edges.has(edge))
	var name_at := "@%d,%d" % [corner.x, corner.y]
	var at := Vector2(corner) * grid
	var none: Array[Dictionary] = []
	var legs := 0
	for tile in tiles:
		legs = maxi(legs, _legs_under(at, float(tile["y"])))
	_fill(PIER + name_at, PIER, at, _shuffled(corner), tiles if tiles.size() > 1 or ((post or legs > 0) and not tiles.is_empty()) else none, legs)
	_fill(CAP + name_at, CAP, at, _shuffled(corner), slabs if slabs.size() > 1 else none)


# The step under the outer side of the airlock on `edge`, if there is one with a floor on one side only.
func _fill_doorstep(edge: String) -> void:
	var on: Array[Dictionary] = []
	var at := Vector2.ZERO
	var yaw := 0.0
	if _edges.has(edge) and ROLES[_edges[edge]["id"]] == "airlock":
		var sides := Rooms.edge_cells(edge)
		var floors := sides.map(func(side: Vector2i) -> bool: return _has(side, "foundation"))
		if floors[0] != floors[1]:
			on.append(_edges[edge])
			at = Vector2(on[0]["x"], on[0]["z"])
			yaw = yaw_of(on[0]) + (0.0 if floors[0] else PI)
	_fill(STEP + "@" + edge, STEP, at, yaw, on)


# How many more piers it takes under the one at `at` (x, z) of a floor at height `y` until they stand in the ground.
func _legs_under(at: Vector2, y: float) -> int:
	var low := INF
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var spot := at + side * PIER_HALF
		low = minf(low, _terrain.height_at(spot.x, spot.y))
	return clampi(ceili((y - PIER_DEEP - low) / PIER_TALL), 0, LEGS_MOST)


# Stands part `id` at `at` (x, z), turned by `yaw`, level with the highest of the pieces `on` and with `legs` more like it below, or
# takes the one called `key` away when there are none.
func _fill(key: String, id: String, at: Vector2, yaw: float, on: Array[Dictionary], legs := 0) -> void:
	if on.is_empty() or not BakedMachines.has(id):
		if fillers.has(key):
			(fillers[key]["node"] as Node3D).queue_free()
			fillers.erase(key)
		return
	var y := -INF
	for entry in on:
		y = maxf(y, float(entry["y"]))
	if not fillers.has(key):
		var model := MachineModels.build(id)
		if id != STEP:
			RoomLamp.reach(model, true)
		add_child(model)
		var under := Node3D.new()
		model.add_child(under)
		fillers[key] = {"node": model, "legs": under}
	_lengthen(fillers[key]["legs"], id, legs)
	fillers[key]["place"] = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(model_scale(id)), Vector3(at.x, y, at.y))
	fillers[key]["anchor"] = on[0]["anchor"]
	frame.place_rigid(fillers[key]["node"], fillers[key]["place"], fillers[key]["anchor"])


# Puts `count` more of part `id` under `legs`, one below the other.
static func _lengthen(legs: Node3D, id: String, count: int) -> void:
	for n in range(legs.get_child_count(), count):
		var leg := MachineModels.build(id)
		leg.position.y = -(n + 1) * PIER_TALL
		legs.add_child(leg)
	while legs.get_child_count() > count:
		var leg := legs.get_child(-1)
		legs.remove_child(leg)
		leg.queue_free()


# One of the four quarter turns, picked by `cell`: pieces alike on all four sides are laid so that their stains don't repeat.
static func _shuffled(cell: Vector2i) -> float:
	return posmod(cell.x * 7 + cell.y * 13 + cell.x * cell.y, 4) * PI * 0.5


## Why `entry` may not be deconstructed now, or "": a foundation keeps a station, cradle or machine on it, its roof,
## and walls that stand on no other foundation.
func remove_reason(entry: Dictionary, machines: Machines) -> String:
	if ROLES[entry["id"]] != "foundation":
		return ""
	var cell: Vector2i = entry["cell"]
	var square := Rect2(Vector2(cell) * grid, Vector2(grid, grid))
	if _has(cell, "cradle") or _has(cell, "station") or machines.list.any(func(m: Dictionary) -> bool: return square.has_point(Vector2(m["x"], m["z"]))):
		return _cfg["station_reason"]
	if _has(cell, "roof"):
		return _cfg["roof_reason"]
	for pair: Array in Rooms.cell_edges(cell):
		if _edges.has(pair[0]) and not _has(pair[1], "foundation"):
			return _cfg["walls_reason"]
	return ""


func _recompute() -> void:
	var foundations := {}
	var roofs := {}
	for cell: Vector2i in _cells:
		if _cells[cell].has("foundation"):
			foundations[cell] = true
		if _cells[cell].has("roof"):
			roofs[cell] = true
	var edges := {}
	for key: String in _edges:
		edges[key] = Rooms.Edge.AIRLOCK if ROLES[_edges[key]["id"]] == "airlock" else Rooms.Edge.WALL
	rooms.compute(foundations, edges, roofs)
	_hang_lamps()
	changed.emit()


# Lights every roofed part of the rooms afresh.
func _hang_lamps() -> void:
	for lamp in _lamps:
		lamp.queue_free()
	_lamps.clear()
	for room in rooms.list:
		var roofed: Array[Vector2i] = []
		roofed.assign(room["cells"].filter(func(cell: Vector2i) -> bool: return _has(cell, "roof")))
		for share in RoomLamp.shares(roofed):
			var roof: Dictionary = _cells[share[0]]["roof"]
			var middle := Vector2.ZERO
			for cell: Vector2i in share:
				middle += (Vector2(cell) + Vector2.ONE * 0.5) * grid / share.size()
			var lamp := RoomLamp.make(_cfg["lamp"], false, share.size())
			add_child(lamp)
			frame.place_rigid(lamp, Transform3D(Basis(), Vector3(middle.x, float(roof["y"]) + lamp.position.y, middle.y)), roof["anchor"])
			_lamps.append(lamp)


## Scale for the model of piece `id` (modelled at `MachineModels.PIECE_SIZE`).
func model_scale(id: String) -> Vector3:
	if ROLES.get(id, "") in ["cradle", "station"]:
		return Vector3.ONE
	var across := grid / MachineModels.PIECE_SIZE
	return Vector3(across, float(_cfg["wall_height"]) / MachineModels.PIECE_SIZE, across)


## Turn about +y of the model of `spot`: edges along z are turned a quarter, a station by its own quarter turns; floors and roofs,
## alike on all four sides, by one that depends on their cell.
static func yaw_of(spot: Dictionary) -> float:
	if spot.has("turns"):
		return int(spot["turns"]) * PI * 0.5
	if ROLES[spot["id"]] in ["foundation", "roof"]:
		return _shuffled(spot["cell"])
	return PI * 0.5 if spot.get("axis", "") == "v" else 0.0


## Floor top of the foundation at ground point `p`, or -INF.
func floor_top(p: Vector2) -> float:
	var cell := cell_at(p.x, p.y)
	return float(_cells[cell]["foundation"]["y"]) if _has(cell, "foundation") else -INF


## Highest walkable surface at `p` for feet at `feet_y`: the foundation top always, a roof top only from above
## (within `step` of the feet); -INF when there is none.
func ground_at(p: Vector2, feet_y: float, step: float) -> float:
	var cell := cell_at(p.x, p.y)
	var top := floor_top(p)
	if _has(cell, "roof"):
		var roof := float(_cells[cell]["roof"]["y"]) + float(_cfg["wall_height"]) + ROOF_THICKNESS * 0.5
		if feet_y >= roof - step:
			top = maxf(top, roof)
	return top


## The room whose floor the feet at (`p`, `feet_y`) stand on below its roof line, or an empty dictionary.
func room_at(p: Vector2, feet_y: float) -> Dictionary:
	var top := floor_top(p)
	if top == -INF or feet_y < top - 0.5 or feet_y > top + float(_cfg["wall_height"]):
		return {}
	return rooms.room_of(cell_at(p.x, p.y))


## True when the feet at (`p`, `feet_y`) are inside a sealed room.
func sealed_at(p: Vector2, feet_y: float) -> bool:
	var room := room_at(p, feet_y)
	return not room.is_empty() and room["status"] == Rooms.Status.SEALED


## The HUD line for `room`: SEALED or the first thing missing.
func status_text(room: Dictionary) -> String:
	match room["status"]:
		Rooms.Status.SEALED:
			return _cfg["sealed_text"]
		Rooms.Status.MISSING_WALL:
			return _cfg["missing_wall_text"]
		Rooms.Status.MISSING_ROOF:
			return _cfg["missing_roof_text"]
	return _cfg["no_airlock_text"]


## Ground positions (x, z) of every cradle in a sealed room: wake-up points.
func wake_points() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for entry in list:
		if ROLES[entry["id"]] == "cradle" and rooms.is_sealed(entry["cell"]):
			out.append(Vector2(entry["x"], entry["z"]))
	return out


## Keeps a body of `radius` at feet height `feet_y` from passing through walls, window walls and closed airlock
## doors when it moves from `from` to `to` (x, z); an open door leaves its doorway clear.
func resolve(to: Vector2, from: Vector2, radius: float, feet_y: float) -> Vector2:
	var height := float(_cfg["wall_height"])
	var gap := MachineModels.DOOR_WIDTH * grid / MachineModels.PIECE_SIZE * 0.5
	for key: String in _edges:
		var entry: Dictionary = _edges[key]
		var base_y: float = entry["y"]
		if feet_y >= base_y + height or feet_y < base_y - height:
			continue
		var along_x: bool = entry["axis"] == "h"
		var line: float = entry["z"] if along_x else entry["x"]
		var mid: float = entry["x"] if along_x else entry["z"]
		var t := to.x if along_x else to.y
		var n := to.y if along_x else to.x
		var was := from.y if along_x else from.x
		if absf(n - line) >= radius or absf(t - mid) > grid * 0.5:
			continue
		if ROLES[entry["id"]] == "airlock" and float(entry["open"]) >= DOOR_PASS and absf(t - mid) < gap - radius:
			continue
		var pushed := line - radius if was < line else line + radius
		if along_x:
			to.y = pushed
		else:
			to.x = pushed
	return to


## The piece whose box the ray (origin, unit direction) meets first within `reach`, or an empty dictionary.
func aimed(origin: Vector3, aim: Vector3, reach: float) -> Dictionary:
	var found := {}
	var best := reach
	var height := float(_cfg["wall_height"])
	var depth := float(_cfg["aim_depth"])
	for entry in list:
		var at := Vector3(entry["x"], entry["y"], entry["z"])
		var box: AABB
		match ROLES[entry["id"]]:
			"foundation":
				box = AABB(at - Vector3(grid * 0.5, depth, grid * 0.5), Vector3(grid, depth, grid))
			"roof":
				box = AABB(at + Vector3(-grid * 0.5, height, -grid * 0.5), Vector3(grid, ROOF_THICKNESS, grid))
			"cradle":
				box = AABB(at + Vector3(-0.9, 0.0, -1.4), Vector3(1.8, 2.2, 2.6))
			"station":
				box = AABB(at + Vector3(-0.85, 0.0, -0.85), Vector3(1.7, 2.4, 1.7))
			_:
				var half := Vector3(grid * 0.5, 0.0, depth * 0.5) if entry["axis"] == "h" else Vector3(depth * 0.5, 0.0, grid * 0.5)
				box = AABB(at - half, Vector3(half.x * 2.0, height, half.z * 2.0))
		var hit: Variant = box.intersects_ray(origin, aim)
		if hit == null:
			continue
		var distance := origin.distance_to(hit)
		if distance <= best:
			best = distance
			found = entry
	return found


## Builds a sealed-by-design room of `size` cells with its north-west cell at `corner`: foundations, roofs, walls on
## every outer edge and an airlock in the middle of the south edge; `open` leaves the first north wall out.
## Returns the piece ids built, for the caller's recipe counts (debug `--room`).
func build_room(corner: Vector2i, size: Vector2i, open: bool) -> Array[String]:
	var ids: Array[String] = []
	var level := -INF
	for i in size.x:
		for j in size.y:
			level = maxf(level, _level(corner + Vector2i(i, j))[1] + float(_cfg["floor_lift"]))
	for i in size.x:
		for j in size.y:
			var at := Vector3((corner.x + i + 0.5) * grid, 0.0, (corner.y + j + 0.5) * grid)
			var spot := snap("foundation", at, 0)
			if not _has(spot["cell"], "foundation"):
				spot["y"] = level
				add(spot)
				ids.append("foundation")
			ids.append_array(_try("roof", at, 0))
	for i in size.x:
		var north := Vector3((corner.x + i + 0.5) * grid, 0.0, (corner.y + 0.1) * grid)
		var south := Vector3((corner.x + i + 0.5) * grid, 0.0, (corner.y + size.y - 0.1) * grid)
		if not (open and i == 0):
			ids.append_array(_try("wall", north, 0))
		ids.append_array(_try("airlock" if i == size.x / 2 else "wall", south, 0))
	for j in size.y:
		ids.append_array(_try("wall", Vector3((corner.x + 0.1) * grid, 0.0, (corner.y + j + 0.5) * grid), 1))
		ids.append_array(_try("wall", Vector3((corner.x + size.x - 0.1) * grid, 0.0, (corner.y + j + 0.5) * grid), 1))
	return ids


func _try(id: String, at: Vector3, turns: int) -> Array[String]:
	var spot := snap(id, at, turns)
	if check(spot) != "":
		return []
	add(spot)
	return [id]


func _process(delta: float) -> void:
	if _watch == null:
		return
	var watched: Vector3 = (_watch as Player).site_position() if _watch is Player else _watch.global_position
	var near := Vector2(watched.x, watched.z)
	for key: String in _edges:
		var entry: Dictionary = _edges[key]
		if ROLES[entry["id"]] != "airlock":
			continue
		var close := near.distance_to(Vector2(entry["x"], entry["z"])) <= float(_cfg["door_range"]) \
			and absf(watched.y - float(entry["y"])) < float(_cfg["wall_height"])
		entry["open"] = move_toward(float(entry["open"]), 1.0 if close else 0.0, float(_cfg["door_speed"]) * delta)
		for child: Node in entry["node"].get_children():
			if child.has_meta(MachineModels.DOOR_META):
				child.position.x = float(entry["open"]) * float(child.get_meta(MachineModels.DOOR_META))
