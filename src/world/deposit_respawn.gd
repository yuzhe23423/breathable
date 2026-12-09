class_name DepositRespawn
extends Node
## Lays deposits out in their areas and brings each mined-out one back, after a delay, at a new
## free spot in the same area. The initial layout and every respawn share one placement rule and
## draw only from the seeded gameplay generator, so the same seed and the same play give the same
## layout.
##
## Implements: design/game-brief.md (Features item 6), story 006.

const PLACE_TRIES := 400

## Seconds from a deposit running out to its replacement appearing, for areas without their own
## `respawn_seconds`.
var delay: float
## When >= 0, replaces every area's delay (debug arg); -1.0 leaves the tuning values in force.
var delay_override: float = -1.0
## Placed machines a new deposit must keep clear of; null until the player exists.
var machines: Machines

var _cfg: Dictionary
var _rng: RandomNumberGenerator
var _habitat: Habitat
var _spawn: Callable


## `cfg` is the `deposits` tuning block, `rng` the gameplay generator and `spawn` a
## `func(type: String, at: Vector2) -> Deposit` that builds and adds one deposit.
func setup(cfg: Dictionary, rng: RandomNumberGenerator, habitat: Habitat, spawn: Callable) -> void:
	_cfg = cfg
	_rng = rng
	_habitat = habitat
	_spawn = spawn
	delay = cfg["respawn_seconds"]


## Places `area["count"]` deposits of `area["type"]` in the area; a deposit with no free spot is skipped.
func fill(area: Dictionary) -> void:
	for i in int(area["count"]):
		var spot := _find_spot(area)
		if spot.is_finite():
			track(_spawn.call(area["type"], spot), area)


## Makes `deposit` come back in `area` (x, z, radius, optional inner_radius and respawn_seconds,
## type) once mined out.
func track(deposit: Deposit, area: Dictionary) -> void:
	deposit.mined_out.connect(_on_mined_out.bind(area))


func _on_mined_out(area: Dictionary) -> void:
	var wait := delay_override if delay_override >= 0.0 else float(area.get("respawn_seconds", delay))
	get_tree().create_timer(wait, false).timeout.connect(_respawn.bind(area))


## With no free spot right now (the area is crowded with machines), it tries again after another delay.
func _respawn(area: Dictionary) -> void:
	var spot := _find_spot(area)
	if spot.is_finite():
		track(_spawn.call(area["type"], spot), area)
	else:
		_on_mined_out(area)


## A uniformly random free spot in the area's disc (or ring, with `inner_radius`), or Vector2.INF.
func _find_spot(area: Dictionary) -> Vector2:
	var center := Vector2(area["x"], area["z"])
	var inner := float(area.get("inner_radius", 0.0))
	var outer := float(area["radius"])
	for i in PLACE_TRIES:
		var angle := _rng.randf() * TAU
		var spot := center + Vector2.from_angle(angle) * sqrt(lerpf(inner * inner, outer * outer, _rng.randf()))
		if _is_free(area["type"], spot):
			return spot
	return Vector2.INF


## Outside the habitat, `min_spacing` from every deposit and clear of every machine footprint
## (the same deposit-versus-footprint test placement uses).
func _is_free(type: String, spot: Vector2) -> bool:
	if _habitat.contains(spot):
		return false
	for node in get_tree().get_nodes_in_group(&"deposits"):
		var other := node as Deposit
		if Vector2(other.global_position.x, other.global_position.z).distance_to(spot) < float(_cfg["min_spacing"]):
			return false
	if machines == null:
		return true
	var collide := float(_cfg["types"][type]["collide_radius"])
	for entry: Dictionary in machines.list:
		var half := machines.size_of(entry["id"]) * 0.5
		var x := float(entry["x"])
		var z := float(entry["z"])
		var nearest := Vector2(clampf(spot.x, x - half, x + half), clampf(spot.y, z - half, z + half))
		if nearest.distance_to(spot) < collide:
			return false
	return true
