class_name Hopper
extends RefCounted
## Launch pad and methalox hopper rules, as pure functions over the placed machine list (`Machines.list`) and the
## `travel` tuning block: the hopper stands only on the centre of a launch pad and only one exists, a pad cannot be
## deconstructed while the hopper stands on it, and the hopper's cabin is a shelter. Its fuel tank takes methalox
## only, up to `tank` (`tank_heavy` once a heavy tank is fitted, kept as the entry's `heavy_tank`), and keeps it in
## the hopper entry's `tank`. Its hull, legs, ladder and cabin walls are solid; the cabin is reached up the ladder
## below the door in its front (+z) wall.
##
## Implements: design/gdd/mars-travel.md (rules 5, 6, 7, 8, 20; Edge Cases "Hopper pad deconstructed").

## Keys the `travel` tuning block must hold.
const CFG_KEYS := ["pad_recipe", "hopper_recipe", "pad_max_spread", "cabin_radius", "needs_pad_reason",
	"one_hopper_reason", "remove_hopper_first_reason", "pad_outdoor_reason", "fuel_item", "tank", "hold_slots",
	"hold_stack", "fill_range", "hold_label", "tank_format", "tank_only_message", "tank_full_message", "tank_hint_text",
	"fly_text", "hold_footer_text", "tank_heavy", "heavy_tank_item", "heavy_fitted_format", "heavy_already_message",
	"ladder_speed"]
## How far below the cabin floor, in metres, the feet may be and still count as on it.
const FLOOR_TOLERANCE := 0.05
## Half the thickness of the cabin walls, and the console against the back wall: its half-width and the line of its
## front edge, from the model.
const WALL_HALF := 0.04
const CONSOLE_HALF := HopperModel.CONSOLE.x * 0.5
const CONSOLE_FRONT := -(MachineModels.HOPPER_CABIN_HALF - HopperModel.CONSOLE.z)
## How far out from the ladder, beyond the body touching it, a body still counts as at the ladder.
const LADDER_REACH := 0.15


## The launch pad entry in `list` whose square footprint (`pad_size` metres a side) holds ground point `at`, or an
## empty dictionary.
static func pad_under(list: Array[Dictionary], at: Vector2, pad_id: String, pad_size: float) -> Dictionary:
	var half := pad_size * 0.5
	for entry: Dictionary in list:
		if entry["id"] == pad_id and absf(at.x - float(entry["x"])) <= half and absf(at.y - float(entry["z"])) <= half:
			return entry
	return {}


## Copies of machine `id` in `list`.
static func count_of(list: Array[Dictionary], id: String) -> int:
	return list.filter(func(entry: Dictionary) -> bool: return entry["id"] == id).size()


## Why a hopper cannot go on `pad` (the pad under the aim, or empty), or "" when it can: only one hopper may exist,
## and it needs a pad.
static func place_reason(list: Array[Dictionary], pad: Dictionary, cfg: Dictionary) -> String:
	if count_of(list, cfg["hopper_recipe"]) > 0:
		return cfg["one_hopper_reason"]
	if pad.is_empty():
		return cfg["needs_pad_reason"]
	return ""


## Why machine `entry` cannot be deconstructed, or "" when it can: a launch pad with a hopper standing on its
## footprint (`pad_size` metres a side) is refused.
static func remove_reason(list: Array[Dictionary], entry: Dictionary, pad_size: float, cfg: Dictionary) -> String:
	if entry["id"] != cfg["pad_recipe"]:
		return ""
	var half := pad_size * 0.5
	for other: Dictionary in list:
		if other["id"] == cfg["hopper_recipe"] and absf(float(other["x"]) - float(entry["x"])) <= half \
				and absf(float(other["z"]) - float(entry["z"])) <= half:
			return cfg["remove_hopper_first_reason"]
	return ""


## The hopper entry whose cabin (`cfg.cabin_radius` around the hopper's centre) holds ground point `at`, or an
## empty dictionary.
static func cabin_at(list: Array[Dictionary], at: Vector2, cfg: Dictionary) -> Dictionary:
	for entry: Dictionary in list:
		if entry["id"] == cfg["hopper_recipe"] and Vector2(entry["x"], entry["z"]).distance_to(at) <= float(cfg["cabin_radius"]):
			return entry
	return {}


## True when feet at height `feet_y` are on the floor of a hopper cabin standing on ground at `ground_y` (the ground
## under the hopper's centre); the floor is `MachineModels.HOPPER_CABIN_FLOOR` above it.
static func on_cabin_floor(feet_y: float, ground_y: float) -> bool:
	return feet_y >= ground_y + MachineModels.HOPPER_CABIN_FLOOR - FLOOR_TOLERANCE


## The hopper entry in `list`, or an empty dictionary when none is built.
static func find(list: Array[Dictionary], cfg: Dictionary) -> Dictionary:
	for entry: Dictionary in list:
		if entry["id"] == cfg["hopper_recipe"]:
			return entry
	return {}


## Where a body of `radius` moving from `from` to `to` ends up, both relative to the hopper's centre, with its feet
## `feet` metres above the cabin floor. Lower than `step` below the floor, the hull, legs and ladder are solid; from
## there up to the roof the cabin walls and the console are, with the doorway open; above the roof nothing is. The hull
## and the walls follow the model's outlines (`HopperModel.body_outline`, `HopperModel.cabin_outline`).
static func resolve(to: Vector2, from: Vector2, radius: float, feet: float, step: float) -> Vector2:
	if feet < -step:
		to = _out_of_outline(to, HopperModel.body_outline(), radius)
		var leg := MachineModels.HOPPER_LEG_SPREAD
		for corner: Vector2 in [Vector2(leg, leg), Vector2(-leg, leg), Vector2(leg, -leg), Vector2(-leg, -leg)]:
			to = _off_segment(to, from, corner, corner, radius + MachineModels.HOPPER_LEG_RADIUS)
		var ladder := MachineModels.HOPPER_CABIN_OUTER + MachineModels.HOPPER_LADDER_OUT
		to = _off_segment(to, from, Vector2(-MachineModels.HOPPER_LADDER_HALF, ladder),
			Vector2(MachineModels.HOPPER_LADDER_HALF, ladder), radius)
	elif feet < MachineModels.HOPPER_CABIN_ROOF:
		for wall: Array in _walls():
			to = _off_segment(to, from, wall[0], wall[1], radius)
	return to


## True when ground point `p`, relative to the hopper's centre, is over the cabin floor or the landing outside its door.
static func over_floor(p: Vector2) -> bool:
	var half := MachineModels.HOPPER_CABIN_OUTER
	return Geometry2D.is_point_in_polygon(p, HopperModel.cabin_outline()) \
		or (absf(p.x) <= MachineModels.HOPPER_DOOR_HALF and p.y > 0.0 and p.y <= half + MachineModels.HOPPER_LANDING)


## True when feet `feet` metres above the cabin floor, over ground point `p` relative to the hopper's centre, stand
## on the floor: over it, and no more than `step` below it, so the floor is reached up the ladder, never from the ground.
static func stands_on_floor(p: Vector2, feet: float, step: float) -> bool:
	return over_floor(p) and feet >= -step


## True when a body of `radius` at `p`, relative to the hopper's centre, stands against the ladder below the door.
static func at_ladder(p: Vector2, radius: float) -> bool:
	var ladder := MachineModels.HOPPER_CABIN_OUTER + MachineModels.HOPPER_LADDER_OUT
	return absf(p.x) <= MachineModels.HOPPER_LADDER_HALF + radius * 0.5 and p.y >= ladder \
		and p.y <= ladder + radius + LADDER_REACH


## The cabin's wall lines (along the middle of each wall of its octagon, the front one split by the doorway) and the
## console's front edge, as [from, to] pairs.
static func _walls() -> Array:
	var mid := ModelKit.inset(HopperModel.cabin_outline(), WALL_HALF)
	var front := MachineModels.HOPPER_CABIN_OUTER - WALL_HALF
	var door := MachineModels.HOPPER_DOOR_HALF
	var walls := [[Vector2(-CONSOLE_HALF, CONSOLE_FRONT), Vector2(CONSOLE_HALF, CONSOLE_FRONT)]]
	for i in mid.size():
		var a := mid[i]
		var b := mid[(i + 1) % mid.size()]
		if absf(a.y - front) < 0.001 and absf(b.y - front) < 0.001:
			var left := Vector2(minf(a.x, b.x), front)
			var right := Vector2(maxf(a.x, b.x), front)
			walls.append([left, Vector2(-door, front)])
			walls.append([Vector2(door, front), right])
		else:
			walls.append([a, b])
	return walls


## `to` pushed out to `reach` from the nearest point of segment `a`-`b`, toward the side `from` came from when `to`
## lies on the segment.
static func _off_segment(to: Vector2, from: Vector2, a: Vector2, b: Vector2, reach: float) -> Vector2:
	var ab := b - a
	var t := clampf((to - a).dot(ab) / ab.length_squared(), 0.0, 1.0) if ab.length_squared() > 0.0 else 0.0
	var near := a + ab * t
	var away := to - near
	if away.length() >= reach:
		return to
	if away.length() < 0.0001:
		away = from - near
	if away.length() < 0.0001:
		away = Vector2(0.0, 1.0)
	return near + away.normalized() * reach


## `to` moved to the nearest edge of convex `outline` grown by `radius`, when it is inside it.
static func _out_of_outline(to: Vector2, outline: PackedVector2Array, radius: float) -> Vector2:
	var grown := ModelKit.inset(outline, -radius)
	if not Geometry2D.is_point_in_polygon(to, grown):
		return to
	var best := to
	var best_d := INF
	for i in grown.size():
		var near := Geometry2D.get_closest_point_to_segment(to, grown[i], grown[(i + 1) % grown.size()])
		if near.distance_to(to) < best_d:
			best_d = near.distance_to(to)
			best = near
	return best


## Units of `offered` a tank holding `tank` of `tank_max` takes: as much as fits, never fewer than 0.
static func fill(tank: int, tank_max: int, offered: int) -> int:
	return maxi(mini(offered, tank_max - tank), 0)


## True when the fuel tank takes item `type`: only `cfg.fuel_item` (methalox).
static func tank_takes(type: String, cfg: Dictionary) -> bool:
	return type == cfg["fuel_item"]


## Methalox in the tank of hopper entry `entry`.
static func tank_of(entry: Dictionary) -> int:
	return int(entry.get("tank", 0))


## Takes `fuel` methalox out of the tank of hopper entry `entry` for a hop. Returns false, taking nothing, when the
## tank holds less.
static func burn(entry: Dictionary, fuel: int) -> bool:
	if tank_of(entry) < fuel:
		return false
	entry["tank"] = tank_of(entry) - fuel
	return true


## Size of the tank of hopper entry `entry`: `cfg.tank_heavy` once a heavy tank is fitted, else `cfg.tank`.
static func tank_max(entry: Dictionary, cfg: Dictionary) -> int:
	return int(cfg["tank_heavy"]) if entry.get("heavy_tank", false) else int(cfg["tank"])


## Fits a heavy tank (`cfg.heavy_tank_item`) from `pack` to hopper entry `entry`, once: spends one and raises the
## tank to `cfg.tank_heavy`, keeping the fuel in it. Returns false, spending nothing, when one is already fitted or
## the pack holds none.
static func fit_heavy(entry: Dictionary, pack: Backpack, cfg: Dictionary) -> bool:
	if entry.get("heavy_tank", false) or pack.count(cfg["heavy_tank_item"]) < 1:
		return false
	pack.remove(cfg["heavy_tank_item"], 1)
	entry["heavy_tank"] = true
	return true


## Pours up to `offered` methalox into the tank of hopper entry `entry` (`tank_max` at most) and returns how much it
## took; the caller removes that much from where it came.
static func pour(entry: Dictionary, offered: int, cfg: Dictionary) -> int:
	var taken := fill(tank_of(entry), tank_max(entry, cfg), offered)
	entry["tank"] = tank_of(entry) + taken
	return taken
