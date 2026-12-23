class_name SiteManager
extends Node
## Keeps one `SiteWorld` per visited landing site and switches between them (ADR-0001). On the flat sites only the
## current site is in the tree; the others are detached with `remove_child` and kept in memory, so each is found as it
## was left. On the spherical Mars (`spread_on_planet`, ADR-0002 decision 8) every site stays in the tree, runs only
## while the player is near it, and walking makes the nearest one current.
## Travel carries the hopper (its tank fuel in the entry, its cargo hold unit) to the target site; game-wide systems
## re-point their references in a `site_changed` handler. A site the player leaves keeps producing at the power
## shares it had (design/gdd/mars-travel.md rule 15): its stores are caught up by `settle` when it is attached again.
## Not thread-safe: call from the main thread.
##
## Usage:
##   var sites := SiteManager.new()
##   add_child(sites)
##   sites.setup(home_site, self, player, tuning["travel"])
##   sites.add_preset("testflat", preset)
##   sites.site_changed.connect(_on_site_changed)
##   sites.travel("testflat")

## Emitted after `site` is attached and the hopper (if any) has landed, before the player is moved.
signal site_changed(site: SiteWorld)

var _sites: Dictionary[String, SiteWorld] = {}
## Called with a site's world right after its first build is attached (before the hopper lands) to add the
## per-site game systems whose inputs the crater root owns; may be left unset.
var builder: Callable
var _presets: Dictionary[String, Dictionary] = {}
var _current: SiteWorld
# The ground of a site about to be visited for the first time (`prepare`).
var _ahead: SiteTerrain
var _home_id: String
var _world_root: Node
var _player: Player
var _travel: Dictionary
var _seconds: float = 0.0

## True on the spherical Mars (`spread_on_planet`): every site stays in the tree, runs while the player is near it
## and the current site is the one whose centre is nearest.
var on_planet := false
var _radius: float
var _active_radius: float
var _switch_margin: float
var _view_radius := INF
## Seconds of game time the away simulation measures with; returns a float. Defaults to the seconds this node has
## processed (paused time does not count); tests inject a fake clock.
var clock: Callable


func _init() -> void:
	clock = game_seconds


func _process(delta: float) -> void:
	_seconds += delta
	if on_planet and _player != null:
		follow(_player.global_position)


## Seconds of unpaused game time since this node entered the tree.
func game_seconds() -> float:
	return _seconds


## Registers `home` (already attached under `world_root`) as the current site. `player` may be null (tests).
func setup(home: SiteWorld, world_root: Node, player: Player, travel_cfg: Dictionary) -> void:
	_current = home
	_home_id = home.site_id
	_sites[home.site_id] = home
	_world_root = world_root
	_player = player
	_travel = travel_cfg


## Puts every preset site on the planet (ADR-0002 decision 8, story 059): each is built now through its preset's
## planet frame and stays in the tree, idle (`PROCESS_MODE_DISABLED`) while the player is more than
## `planet.active_radius` m from its centre along the ground; `cfg` is the tuning `planet` block. The current site
## stays current.
func spread_on_planet(cfg: Dictionary) -> void:
	on_planet = true
	_radius = float(cfg["radius"])
	_active_radius = float(cfg["active_radius"])
	_switch_margin = float(cfg["switch_margin"])
	_view_radius = float(cfg["site_view_radius"])
	for id: String in _presets:
		if _sites.has(id) or not _presets[id].has("planet"):
			continue
		var site := _build(id)
		_world_root.add_child(site)
		if builder.is_valid():
			builder.call(site)
		site.show_as_current(false)
		_set_running(site, false)
	if _player != null:
		_player.enter_site(_current)
	follow(_current.frame.to_world(Vector3.ZERO))


## On the planet: runs each site within `planet.active_radius` m of world point `at` along the ground (and the
## current one), idles the rest, and makes the site whose centre is nearest current once it is nearer than the
## current one's by more than `planet.switch_margin` m.
func follow(at: Vector3) -> void:
	var nearest := _current
	var nearest_along := along(_current, at)
	for site: SiteWorld in _sites.values():
		var gap := along(site, at)
		if gap < nearest_along:
			nearest = site
			nearest_along = gap
	if nearest != _current and nearest_along + _switch_margin < along(_current, at):
		_make_current(nearest)
	for site: SiteWorld in _sites.values():
		var gap := along(site, at)
		_set_running(site, site == _current or gap <= _active_radius)
		# A site's objects are drawn only within `site_view_radius`: past it they are below the horizon from the
		# ground (a 5 km planet's horizon is 130 m away at eye height, 1.7 km from 300 m up) and too small to see
		# from higher.
		site.visible = site == _current or gap <= _view_radius


## Metres along the ground from `site`'s landing zone to world point `at`.
func along(site: SiteWorld, at: Vector3) -> float:
	return site.frame.to_world(Vector3.ZERO).angle_to(at) * _radius


## Every built site, current or not.
func all() -> Array[SiteWorld]:
	var out: Array[SiteWorld] = []
	out.assign(_sites.values())
	return out


## Registers the preset a site is built from on its first visit (`SiteWorld.build`).
func add_preset(site_id: String, preset: Dictionary) -> void:
	_presets[site_id] = preset


## Registers an already built, detached site.
func add_site(site: SiteWorld) -> void:
	_sites[site.site_id] = site


## The site in the tree.
func current() -> SiteWorld:
	return _current


## The id of the home site.
func home_id() -> String:
	return _home_id


## Every visited site that is not the current one (detached), for the away simulation.
func away() -> Array[SiteWorld]:
	var out: Array[SiteWorld] = []
	for site: SiteWorld in _sites.values():
		if site != _current:
			out.append(site)
	return out


## True when `site_id` has been visited or has a preset.
func knows(site_id: String) -> bool:
	return _sites.has(site_id) or _presets.has(site_id)


## Starts working out the ground of `site_id` on the worker threads when it has not been visited yet, so that landing there
## does not hold the game up; the hop's coast waits for it (`is_prepared`).
func prepare(site_id: String) -> void:
	var preset: Dictionary = _presets.get(site_id, {})
	if on_planet or _sites.has(site_id) or not preset.has("terrain") or (_ahead != null and _ahead.id == site_id):
		return
	_drop_ahead()
	_ahead = SiteWorld.ground_of(preset, site_id)
	_ahead.prepare_ground()


## Whether `travel` to `site_id` would not have to wait for ground that `prepare` started on.
func is_prepared(site_id: String) -> bool:
	return _ahead == null or _ahead.id != site_id or _ahead.ground_ready()


## Detaches the current site, attaches `site_id`'s (built from its preset on the first visit), lands the hopper there
## when `carry_hopper` (on the player's pad, else the landing zone, else the nearest clear flat spot within
## `travel.landing_search` m), emits `site_changed` and stands the player beside the hopper (or on the landing spot).
## `carry_hopper` false (a respawn) leaves the hopper where it is.
func travel(site_id: String, carry_hopper: bool = true) -> void:
	if _current != null and site_id == _current.site_id:
		return
	if not knows(site_id):
		push_error("SiteManager.travel: no site or preset '%s'" % site_id)
		return
	var hopper := _take_hopper(_current) if carry_hopper else {}
	var target: SiteWorld = _sites.get(site_id)
	var fresh := target == null
	if fresh:
		target = _build(site_id)
	if on_planet:
		_set_running(target, true)
		if fresh:
			_world_root.add_child(target)
			if builder.is_valid():
				builder.call(target)
		_current.show_as_current(false)
		target.show_as_current(true)
		_current = target
	else:
		_depart(_current)
		_world_root.remove_child(_current)
		_world_root.add_child(target)
		_world_root.move_child(target, 0)
		if fresh and builder.is_valid():
			builder.call(target)
		_current = target
		settle(target)
		target.left_at = -1.0
	var spot := landing_spot(target)
	if not hopper.is_empty():
		_put_hopper(target, hopper, spot)
	site_changed.emit(target)
	if _player != null:
		_player.place(spot + Vector2(0.0, float(_travel["arrive_offset"])) if not hopper.is_empty() else spot, 0.0, 0.0)


## Where a hopper lands at `site`: the centre of the first launch pad there with no hopper on it, else the landing
## zone when clear, else the nearest clear flat spot within `travel.landing_search` m (the zone when none is).
func landing_spot(site: SiteWorld) -> Vector2:
	var pad_id: String = _travel["pad_recipe"]
	for entry: Dictionary in site.machines.list:
		if entry["id"] == pad_id:
			var centre := Vector2(entry["x"], entry["z"])
			if Hopper.cabin_at(site.machines.list, centre, _travel).is_empty():
				return centre
	var step := float(_travel["landing_step"])
	var reach := float(_travel["landing_search"])
	var ring := 0.0
	while ring <= reach:
		var count := maxi(1, ceili(TAU * ring / step))
		for i in count:
			var at := site.landing_zone + Vector2.from_angle(TAU * i / count) * ring
			if is_clear(site, at):
				return at
		ring += step
	return site.landing_zone


## True when a hopper footprint centred at `at` overlaps no machine, pod or base piece, lies in the play area and
## its ground varies by no more than `travel.pad_max_spread` m.
func is_clear(site: SiteWorld, at: Vector2) -> bool:
	var id: String = _travel["hopper_recipe"]
	var half := site.machines.size_of(id) * 0.5
	if site.machines.overlaps(id, at) or site.terrain.clamp_to_play_area(at) != at:
		return false
	var heights: Array[float] = []
	for corner: Vector2 in [Vector2.ZERO, Vector2(half, half), Vector2(-half, half), Vector2(half, -half), Vector2(-half, -half)]:
		var p := at + corner
		if site.pod != null and site.pod.contains(p):
			return false
		if site.base != null and site.base.sealed_at(p, site.terrain.height_at(p.x, p.y)):
			return false
		heights.append(site.terrain.height_at(p.x, p.y))
	return heights.max() - heights.min() <= float(_travel["pad_max_spread"])


## Takes the hopper out of `site` without spilling: its machine entry (with the tank fuel) leaves the machine list,
## its cargo hold unit leaves storage and its node is freed. Empty when the site has no hopper.
## Applies what `site`'s producers made since it was left (or last settled), up to their store limits, and restarts
## its away time from now. Does nothing for a site that is current or was never left.
func settle(site: SiteWorld) -> void:
	if site.left_at < 0.0:
		return
	var now: float = clock.call()
	var elapsed := now - site.left_at
	site.left_at = now
	if site.power_grid != null:
		site.power_grid.catch_up(elapsed)
	if site.producers != null:
		site.producers.catch_up(elapsed)
	if site.bioreactors != null:
		site.bioreactors.catch_up(elapsed, site.storage)


func _build(site_id: String) -> SiteWorld:
	var site := SiteWorld.new()
	site.name = "SiteWorld_" + site_id
	site.site_id = site_id
	site.build(_presets[site_id], _ahead if _ahead != null and _ahead.id == site_id else null)
	_drop_ahead()
	_sites[site_id] = site
	return site


# Lets go of the ground made ahead; the worker threads must be done with it first.
func _drop_ahead() -> void:
	if _ahead != null:
		_ahead.finish_ground()
		_ahead = null


## Starts `site` again (settling what it made while idle) or idles it, remembering when.
func _set_running(site: SiteWorld, on: bool) -> void:
	var running := site.process_mode != Node.PROCESS_MODE_DISABLED
	if on == running:
		return
	if on:
		site.process_mode = Node.PROCESS_MODE_INHERIT
		settle(site)
		site.left_at = -1.0
	else:
		_depart(site)
		site.process_mode = Node.PROCESS_MODE_DISABLED


func _make_current(site: SiteWorld) -> void:
	_current.show_as_current(false)
	site.show_as_current(true)
	_current = site
	site_changed.emit(site)


func _depart(site: SiteWorld) -> void:
	site.left_at = clock.call()
	if site.power_grid != null:
		site.power_grid.note_departure()
	if site.producers != null:
		site.producers.note_departure()
	if site.bioreactors != null:
		site.bioreactors.note_departure()


func _take_hopper(site: SiteWorld) -> Dictionary:
	for i in site.machines.list.size():
		var entry: Dictionary = site.machines.list[i]
		if entry["id"] == _travel["hopper_recipe"]:
			var unit := site.storage.unit_of(entry)
			site.machines.list.remove_at(i)
			for k in site.storage.units.size():
				if is_same(site.storage.units[k], unit):
					site.storage.units.remove_at(k)
					break
			site.hide_machine(entry)
			return {"entry": entry, "unit": unit}
	return {}


func _put_hopper(site: SiteWorld, hopper: Dictionary, at: Vector2) -> void:
	var entry: Dictionary = hopper["entry"]
	entry["x"] = at.x
	entry["z"] = at.y
	site.machines.list.append(entry)
	if not hopper["unit"].is_empty():
		hopper["unit"]["at"] = at
		site.storage.units.append(hopper["unit"])
	site.show_machine(entry)


func _exit_tree() -> void:
	if _ahead != null:
		_ahead.finish_ground()
	for site: SiteWorld in away():
		if is_instance_valid(site) and site.get_parent() == null:
			site.free()
	_sites.clear()
