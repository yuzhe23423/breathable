class_name PlanetTour
extends Node
## Development aid for story 061: a scripted tour of the spherical Mars that measures what it costs. It stands at
## home and at each far site, walks out of home, stands on the open planet, hangs 9 km up and flies the 12 s hop at
## 300 m from home to Olympus, then quits. For each leg it prints one line,
## `TOUR <leg> frames=<n> avg_ms=<a> p99_ms=<p> max_ms=<m> tiles_max_ms=<t> pop_min_m=<d>`: frame times, the most
## time the tiles' bookkeeping took in one frame and the nearest a tile was swapped in. `TOUR_DONE` ends the log.
## Every number comes from the `tour` list given to `setup`.
##
## Implements: story 061 (performance tour).

## Keys every leg of the tour carries.
const LEG_KEYS: Array[String] = ["label", "kind", "settle", "measure"]

var _legs: Array
var _player: Player
var _tiles: PlanetTiles
var _home: Vector3
var _sites: Array
var _radius: float
var _walk_speed: float
var _index := -1
var _clock := 0.0
var _times := PackedFloat32Array()
var _last_usec := 0
var _from := Vector3.ZERO
var _to := Vector3.ZERO


## Tours `legs` (each {label, kind, settle, measure, ...}: kind "stand" at `lat`/`lon`, "site" at globe site `site`,
## "walk" from home heading east, "up" `metres` over home, "hop" from home to globe site `site` at `metres` up) with
## `player` over `tiles`; `home` is home's landing zone (world), `sites` the `travel.sites` list, `radius` the
## planet's and `walk_speed` metres a second.
func setup(legs: Array, player: Player, tiles: PlanetTiles, home: Vector3, sites: Array, radius: float,
		walk_speed: float) -> void:
	_legs = legs
	_player = player
	_tiles = tiles
	_home = home
	_sites = sites
	_radius = radius
	_walk_speed = walk_speed
	_next()


func _process(delta: float) -> void:
	if _index >= _legs.size():
		return
	var leg: Dictionary = _legs[_index]
	_clock += delta
	var now := Time.get_ticks_usec()
	var spent := (now - _last_usec) / 1000.0
	_last_usec = now
	var settle := float(leg["settle"])
	var measure := float(leg["measure"])
	if leg["kind"] in ["walk", "hop"]:
		var t := clampf(_clock / maxf(settle + measure, 0.001), 0.0, 1.0)
		var at := _from.slerp(_to, t) if leg["kind"] == "hop" else _from.rotated(_walk_axis(), _clock * _walk_speed / _radius)
		_player.place_on_planet(at, 90.0, 0.0, float(leg.get("metres", 0.0)))
	if _clock < settle:
		return
	if _times.is_empty():
		_tiles.reset_peaks()
	if _clock <= settle + measure:
		_times.append(spent)
		return
	_report(String(leg["label"]))
	_next()


func _next() -> void:
	_index += 1
	_clock = 0.0
	_times = PackedFloat32Array()
	_last_usec = Time.get_ticks_usec()
	if _index >= _legs.size():
		print("TOUR_DONE")
		get_tree().quit()
		return
	var leg: Dictionary = _legs[_index]
	var metres := float(leg.get("metres", 0.0))
	match String(leg["kind"]):
		"stand":
			_player.place_on_planet(PlanetFrame.dir(float(leg["lat"]), float(leg["lon"])), 0.0, 0.0)
		"site":
			var site := Sites.find(_sites, String(leg["site"]))
			_player.place_on_planet(PlanetFrame.dir(float(site["lat"]), float(site["lon"])), 0.0, 0.0)
		"walk":
			_from = _home.normalized()
		"up":
			_player.place_on_planet(_home, 0.0, -30.0, metres)
		"hop":
			var site := Sites.find(_sites, String(leg["site"]))
			_from = _home.normalized()
			_to = PlanetFrame.dir(float(site["lat"]), float(site["lon"]))
			_player.place_on_planet(_from, 90.0, 0.0, metres)


# Axis the walk turns about: east from home along its parallel's great circle.
func _walk_axis() -> Vector3:
	var ll := PlanetFrame.lat_lon(_home)
	return _home.normalized().cross(PlanetFrame.east_of(ll.y)).normalized()


func _report(label: String) -> void:
	var sorted := _times.duplicate()
	sorted.sort()
	var total := 0.0
	for t in sorted:
		total += t
	var count := maxi(sorted.size(), 1)
	var p99 := sorted[mini(int(sorted.size() * 0.99), sorted.size() - 1)] if not sorted.is_empty() else 0.0
	print("TOUR %s frames=%d avg_ms=%.2f p99_ms=%.2f max_ms=%.2f tiles_max_ms=%.2f pop_min_m=%.1f" % [label,
		sorted.size(), total / count, p99, sorted[sorted.size() - 1] if not sorted.is_empty() else 0.0,
		_tiles.stats["frame_max_ms"], minf(_tiles.stats["pop_min_m"], 99999.0)])
