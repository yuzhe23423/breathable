class_name Respawn
extends Node
## Death and the next suit unit. When oxygen or warmth reaches 0 the player's input locks, the
## visor shows "signal lost", the carried load drops as a cache where the player fell, and after
## the delay a new unit wakes with full needs and its equipment at the shelter nearest where the last
## one fell: the habitat's airlock cradle, or the centre of a built outpost shelter. Walking back to the cache picks
## the load up again. Nothing else in the run changes. Owns the unit number and the cache as plain
## data; the cache prop and its HUD marker only show it.
##
## Implements: design/game-brief.md (Goal & fail state, Challenge).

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
## Recipe id of the outpost shelter; built ones are wake points alongside the habitat.
var shelter_id: String = ""

var _player: Player
var _signal_lost: SignalLost
var _delay: float
var _pickup_radius: float
var _cache: Cache
var _fell_at := Vector2.ZERO


## Reads the `death` tuning block and adds the signal-lost overlay to the player's HUD layer.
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
	elif _cache != null and Vector2(_player.position.x, _player.position.z).distance_to(
			Vector2(cache_position.x, cache_position.z)) <= _pickup_radius:
		_recover()


func _die() -> void:
	is_dead = true
	_fell_at = Vector2(_player.position.x, _player.position.z)
	_player.set_input_locked(true)
	var dropped := {}
	for type: String in _player.carried:
		if _player.carried[type] > 0:
			dropped[type] = _player.carried[type]
			_player.carried[type] = 0
			_player.hud.set_count(type, 0)
	if not dropped.is_empty():
		drop_cache(_player.position, dropped)
	_signal_lost.show_for(_delay)
	unit_died.emit(unit_number)
	get_tree().create_timer(_delay, false).timeout.connect(_wake)


func _wake() -> void:
	unit_number += 1
	_player.wake(nearest_shelter(_fell_at))
	is_dead = false
	_player.hud.show_message(ONLINE_FORMAT % unit_number)
	unit_respawned.emit(unit_number)


## Ground position (x, z) of the built outpost shelter nearest `at`, or Vector2.INF when the habitat
## (at the origin) is at least as near.
func nearest_shelter(at: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_distance := at.length()
	for entry: Dictionary in _player.machines.list:
		var centre := Vector2(entry["x"], entry["z"])
		if entry["id"] == shelter_id and centre.distance_to(at) < best_distance:
			best = centre
			best_distance = centre.distance_to(at)
	return best


func _recover() -> void:
	var counts := cache_counts
	for type: String in counts:
		_player.carried[type] += counts[type]
		_player.hud.set_count(type, _player.carried[type])
	cache_counts = {}
	_cache.queue_free()
	_cache = null
	_player.hud.show_message(RECOVERED_MESSAGE)
	cache_recovered.emit(counts)
