class_name Respawn
extends Node
## Death and the next suit unit. When oxygen or warmth reaches 0 the player's input locks, the
## visor shows "signal lost", the carried load drops as a cache where the player fell, and after
## the delay a new unit wakes with full needs and its equipment at the shelter nearest where the last
## one fell: the pod's airlock cradle, or the centre of a built outpost shelter. Walking back to the cache picks
## the load up again, as much of it as fits in the backpack. Stacks dropped from the backpack lie as
## small caches picked up the same way. Nothing else in the run changes. Owns the unit number and the cache as plain
## data; the cache prop and its HUD marker only show it.
##
## Implements: design/game-brief.md (Goal & fail state, Challenge); design/gdd/inventory-crafting.md
## (Core Rules 3 and 11, Edge Cases).

## Emitted when the player's oxygen or warmth reaches 0.
signal unit_died(unit: int)
## Emitted when the next unit wakes.
signal unit_respawned(unit: int)
## Emitted when the player walks into the cache and takes its load back.
signal cache_recovered(counts: Dictionary)

const ONLINE_FORMAT := "SUIT UNIT %02d ONLINE"
const RECOVERED_MESSAGE := "CACHE RECOVERED"
const MARKER_LABEL := "Cache"

## Number of the unit in use; the first unit is `death.first_respawn_unit` - 1.
var unit_number: int
## True from death until the next unit wakes.
var is_dead: bool = false
## Where the cache lies (feet height); meaningful only while `cache_counts` is not empty.
var cache_position: Vector3 = Vector3.ZERO
## Material counts in the cache by deposit type; empty when there is no cache.
var cache_counts: Dictionary = {}
## Recipe id of the outpost shelter; built ones are wake points alongside the pod.
var shelter_id: String = ""

var _player: Player
var _signal_lost: SignalLost
var _delay: float
var _pickup_radius: float
var _cache: Cache
var _fell_at := Vector2.ZERO
var _cache_armed: bool = true
## Dropped stacks: {node: Cache, counts: Dictionary, armed: bool}. A cache only arms once the player has
## stepped out of its pickup radius, so one dropped (or left over) at the feet is not taken straight back.
var _stacks: Array[Dictionary] = []


## Reads the `death` tuning block and adds the signal-lost overlay to the player's HUD layer.
## False while the player is at a site without the home pod; set on `SiteManager.site_changed`.
var pod_here: bool = true
## Called when a unit dies at a site with no pod and no shelter, before it wakes at the home pod (switches home).
var go_home: Callable
## On the planet: called with the world point where the last unit fell, makes the site of the nearest wake point at
## any site current and returns that point (local x, z; Vector2.INF for its pod). Unset on the flat sites.
var wake_on_planet: Callable
var _fell_world: Vector3


func setup(cfg: Dictionary, player: Player) -> void:
	_player = player
	_delay = cfg["signal_lost_seconds"]
	_pickup_radius = cfg["pickup_radius"]
	unit_number = int(cfg["first_respawn_unit"]) - 1
	_signal_lost = SignalLost.new()
	_signal_lost.set_anchors_preset(Control.PRESET_FULL_RECT)
	_signal_lost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.get_node("Hud").add_child(_signal_lost)


## Puts the cache at `at` holding `counts`, merged with any cache already lying elsewhere
## (the old prop goes; one cache, one marker).
func drop_cache(at: Vector3, counts: Dictionary) -> void:
	for type: String in counts:
		cache_counts[type] = cache_counts.get(type, 0) + counts[type]
	cache_position = at
	if _cache == null:
		_cache = Cache.new()
		get_parent().add_child(_cache)
	_cache.position = at
	_player.hud.cache_target = _cache
	_player.hud.cache_label = MARKER_LABEL


func _process(_delta: float) -> void:
	if is_dead:
		return
	if _player.needs.o2 <= 0.0 or _player.needs.warmth <= 0.0:
		_die()
		return
	if _cache != null:
		if not _within(cache_position):
			_cache_armed = true
		elif _cache_armed:
			_recover()
	for stack: Dictionary in _stacks.duplicate():
		var node: Cache = stack["node"]
		if not _within(node.position):
			stack["armed"] = true
		elif stack["armed"]:
			var taken := _take(stack["counts"])
			if stack["counts"].is_empty():
				node.queue_free()
				_stacks.erase(stack)
			else:
				stack["armed"] = false
				_player.show_backpack_full()
			if not taken.is_empty():
				cache_recovered.emit(taken)


## Leaves `counts` ({type: count}) as a small cache at `at`; the player must step away before it can be
## picked up.
func drop_stack(at: Vector3, counts: Dictionary) -> void:
	var node := Cache.new()
	node.small = true
	get_parent().add_child(node)
	_player.site_frame.place(node, Transform3D(Basis(), at))
	_stacks.append({"node": node, "counts": counts.duplicate(), "armed": false})


func _within(at: Vector3) -> bool:
	return _player.site_feet().distance_to(Vector2(at.x, at.z)) <= _pickup_radius


## Moves as much of `counts` into the backpack as fits, leaving the rest in `counts`; returns what was taken.
func _take(counts: Dictionary) -> Dictionary:
	var taken := {}
	for type: String in counts.keys():
		var n := _player.backpack.add(type, int(counts[type]))
		if n > 0:
			taken[type] = n
		counts[type] -= n
		if counts[type] <= 0:
			counts.erase(type)
	return taken


func _die() -> void:
	is_dead = true
	_fell_at = _player.site_feet()
	_fell_world = _player.global_position
	_player.set_input_locked(true)
	var dropped := _player.backpack.take_all()
	if not dropped.is_empty():
		drop_cache(_player.site_position(), dropped)
	_signal_lost.show_for(_delay)
	unit_died.emit(unit_number)
	get_tree().create_timer(_delay, false).timeout.connect(_wake)


func _wake() -> void:
	unit_number += 1
	var at: Vector2
	if wake_on_planet.is_valid():
		at = wake_on_planet.call(_fell_world)
	else:
		at = nearest_shelter(_fell_at)
		if not at.is_finite() and not pod_here and go_home.is_valid():
			go_home.call()
	_player.wake(at)
	is_dead = false
	_player.hud.show_message(ONLINE_FORMAT % unit_number)
	unit_respawned.emit(unit_number)


## Ground position (x, z) of the built outpost shelter or sealed-room cradle nearest `at`, or Vector2.INF when the pod
## (at the origin) is at least as near.
func nearest_shelter(at: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_distance := at.length() if pod_here else INF
	for entry: Dictionary in _player.machines.list:
		var centre := Vector2(entry["x"], entry["z"])
		if entry["id"] == shelter_id and centre.distance_to(at) < best_distance:
			best = centre
			best_distance = centre.distance_to(at)
	if _player.base != null:
		for point: Vector2 in _player.base.wake_points():
			if point.distance_to(at) < best_distance:
				best = point
				best_distance = point.distance_to(at)
	return best


## Takes what fits; a remainder stays in the cache until the player steps out and back in.
func _recover() -> void:
	var taken := _take(cache_counts)
	if not cache_counts.is_empty():
		_cache_armed = false
		_player.show_backpack_full()
		if not taken.is_empty():
			cache_recovered.emit(taken)
		return
	_cache.queue_free()
	_cache = null
	_player.hud.show_message(RECOVERED_MESSAGE)
	cache_recovered.emit(taken)
