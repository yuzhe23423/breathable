class_name StoneField
extends Node3D
## Real stones round the camera, standing exactly where the ground's picture paints them: `ground_stones.json` lists the
## stones of the picture's 24 m tile, and a stone shows where the ground is stonier than its threshold, as in
## mars_ground.gdshaderinc, whose painted stones take over farther off. Small stones stand only close by, larger ones
## farther out. The patches are worked out on worker threads as the camera moves, and dropped behind it. Look only: no
## collision, nothing to mine.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   var stones := StoneField.new()
##   site.add_child(stones)
##   stones.setup(terrain, site.frame, func(area: Rect2) -> Array[Vector3]: return site.claimed(area))

const LIST_PATH := "res://src/data/ground_stones.json"
## Each ring: stones at least `least` metres wide (and narrower than the next ring's), in patches `patch` metres a side
## (a whole share of the tile), out to `reach` metres; those nearer than `casts` metres cast shadows.
const RINGS: Array[Dictionary] = [
	{"least": 0.06, "patch": 6.0, "reach": 12.0, "casts": 7.0, "shape": RockShapes.Size.PEBBLE},
	{"least": 0.15, "patch": 12.0, "reach": 24.0, "casts": 14.0, "shape": RockShapes.Size.STONE},
	{"least": 0.25, "patch": 24.0, "reach": 48.0, "casts": 30.0, "shape": RockShapes.Size.STONE}]
## Numbers per stone in the list: x, z, width, depth, turn, threshold, tone.
const LISTED := 7
## The steepest ground stones lie on (the up part of its normal), measured over this many metres.
const LEAST_UP := 0.78
const PROBE := 0.4
## How much of a stone's height is in the ground, its height against its width, and how far it leans (radians).
const SUNK := Vector2(0.26, 0.44)
const TALL := Vector2(0.55, 0.95)
const LEAN := 0.28
## How far a stone's colour goes to that of the ground it lies on.
const OF_THE_GROUND := 0.3
## Patches made ready for the graphics card per frame, and those cleared away: many at once would hold up the frame.
const PER_FRAME := 2
const CLEARED_PER_FRAME := 1
## No patch has this place.
const NOWHERE := Vector2i(1 << 30, 0)


## One patch being worked out on a worker thread, and what came of it: rows by shape.
class Patch:
	var ring: int
	var at: Vector2i
	## Circles no stone may stand in, shared by every patch asked for at the same time.
	var clear: Array[Vector3]
	var rows: Dictionary[int, RockRows] = {}
	var task := -1
	## The camera moved on, or the patch was asked for again, before this one was ready.
	var dropped := false


static var _tones: Array[Color] = []
static var _tile := 0.0
# By ring, then by patch within the tile: the listed stones' numbers.
static var _listed: Array[Array] = []

var _terrain: Terrain
var _frame: SiteFrame
var _claimed: Callable
## Metres from the middle of the site's map within which stones are laid.
var _bounds: float
## By (ring, patch x, patch z): the patch's node, or null while it is being worked out.
var _patches: Dictionary[Vector3i, Node3D] = {}
var _waiting: Array[Patch] = []
## Patches out of use, hidden until they are cleared away.
var _leaving: Array[Node3D] = []
var _here: Array[Vector2i] = []


## Stands stones on `terrain`, placed in the world by `frame`. `claimed` (Rect2 -> Array[Vector3]) gives the circles
## (x, z, radius) of the site's map that are built on or taken up, where no stone may stand.
func setup(terrain: Terrain, frame: SiteFrame, claimed: Callable) -> void:
	_terrain = terrain
	_frame = frame
	_claimed = claimed
	_bounds = terrain.play_radius() + float(RINGS[-1]["reach"])
	# The title shows the site while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	LookTextures.prepare_zones()
	_read_list()
	for ring in RINGS:
		_here.append(NOWHERE)
		for k in RockShapes.VARIANTS:
			RockShapes.shape(ring["shape"], k)


## Lays the stones round `at` (x, z) afresh, after something was built or removed within `radius` metres of it.
func refresh(at: Vector2, radius: float) -> void:
	var again: Array[Vector3i] = []
	for key: Vector3i in _patches.keys():
		if _area_of(key).grow(radius).has_point(at):
			_drop(key)
			again.append(key)
	_ask(again)


func _process(_delta: float) -> void:
	for k in mini(_leaving.size(), CLEARED_PER_FRAME):
		(_leaving.pop_back() as Node3D).queue_free()
	var camera := get_viewport().get_camera_3d()
	if camera == null or _terrain == null:
		return
	var local := _frame.to_local(camera.global_position)
	var eye := Vector2(local.x, local.z)
	if eye.length() > _bounds:
		_clear()
		return
	var missing: Array[Vector3i] = []
	for ring in RINGS.size():
		var side: float = RINGS[ring]["patch"]
		var here := Vector2i(floori(eye.x / side), floori(eye.y / side))
		if here != _here[ring]:
			_here[ring] = here
			_follow(ring, here, missing)
	_ask(missing)
	var made := 0
	for k in range(_waiting.size() - 1, -1, -1):
		if made >= PER_FRAME:
			break
		if WorkerThreadPool.is_task_completed(_waiting[k].task):
			WorkerThreadPool.wait_for_task_completion(_waiting[k].task)
			_show(_waiting[k])
			_waiting.remove_at(k)
			made += 1


# Adds the patches of `ring` round the camera's patch `here` that are missing to `missing`, nearest first, and drops those
# left behind.
func _follow(ring: int, here: Vector2i, missing: Array[Vector3i]) -> void:
	var side: float = RINGS[ring]["patch"]
	var steps := ceili(float(RINGS[ring]["reach"]) / side)
	for key: Vector3i in _patches.keys():
		if key.x != ring:
			continue
		var away := maxi(absi(key.y - here.x), absi(key.z - here.y))
		if away > steps + 1:
			_drop(key)
		elif _patches[key] != null:
			_shade(_patches[key], ring, away)
	for r in steps + 1:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var key := Vector3i(ring, here.x + dx, here.y + dz)
				if maxi(absi(dx), absi(dz)) == r and not _patches.has(key):
					missing.append(key)


# Drops every patch, for a camera that has left the site.
func _clear() -> void:
	for key: Vector3i in _patches.keys():
		_drop(key)
	_here.fill(NOWHERE)


# Has the patches `keys` worked out. What is built is asked for once for all of them: going through the site takes longer
# than anything else here.
func _ask(keys: Array[Vector3i]) -> void:
	if keys.is_empty():
		return
	var all := _area_of(keys[0])
	for key in keys:
		all = all.merge(_area_of(key))
	var clear: Array[Vector3] = _claimed.call(all)
	for key in keys:
		var patch := Patch.new()
		patch.ring = key.x
		patch.at = Vector2i(key.y, key.z)
		patch.clear = clear
		patch.task = WorkerThreadPool.add_task(_fill.bind(patch))
		_patches[key] = null
		_waiting.append(patch)


# The ground (x, z) that patch `key` covers.
static func _area_of(key: Vector3i) -> Rect2:
	var side: float = RINGS[key.x]["patch"]
	return Rect2(key.y * side, key.z * side, side, side)


func _drop(key: Vector3i) -> void:
	if _patches[key] != null:
		_patches[key].visible = false
		_leaving.append(_patches[key])
	else:
		for patch in _waiting:
			if patch.ring == key.x and patch.at == Vector2i(key.y, key.z):
				patch.dropped = true
	_patches.erase(key)


func _show(patch: Patch) -> void:
	if patch.dropped:
		return
	var holder := Node3D.new()
	add_child(holder)
	for shape in patch.rows:
		var node := patch.rows[shape].node(RockShapes.shape(RINGS[patch.ring]["shape"], shape), Surfaces.rock())
		holder.add_child(node)
	_patches[Vector3i(patch.ring, patch.at.x, patch.at.y)] = holder
	var here := _here[patch.ring]
	_shade(holder, patch.ring, maxi(absi(patch.at.x - here.x), absi(patch.at.y - here.y)))


# Turns the shadows of a patch `away` patches from the camera on or off.
func _shade(holder: Node3D, ring: int, away: int) -> void:
	var near := (away - 0.5) * float(RINGS[ring]["patch"]) < float(RINGS[ring]["casts"])
	for node: GeometryInstance3D in holder.get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# On a worker thread: every stone of `patch` that shows.
func _fill(patch: Patch) -> void:
	var side: float = RINGS[patch.ring]["patch"]
	var per := roundi(_tile / side)
	var within := Vector2i(posmod(patch.at.x, per), posmod(patch.at.y, per))
	var tile := Vector2(floorf(float(patch.at.x) / per), floorf(float(patch.at.y) / per)) * _tile
	var stones: PackedFloat32Array = _listed[patch.ring][within.y * per + within.x]
	var gen := RandomNumberGenerator.new()
	gen.seed = hash(patch.at) + patch.ring
	var area := _area_of(Vector3i(patch.ring, patch.at.x, patch.at.y))
	var clear: Array[Vector3] = []
	for circle in patch.clear:
		if area.grow(circle.z).has_point(Vector2(circle.x, circle.y)):
			clear.append(circle)
	for k in range(0, stones.size(), LISTED):
		var p := tile + Vector2(stones[k], stones[k + 1])
		var pick := gen.randi()
		if _terrain.stoniness_at(p) * LookTextures.stony_at(p) <= stones[k + 5] or not _is_free(p, stones[k + 2], clear):
			continue
		var ground := _terrain.height_at(p.x, p.y)
		var slope := Vector2(_terrain.height_at(p.x + PROBE, p.y) - ground, _terrain.height_at(p.x, p.y + PROBE) - ground) / PROBE
		if 1.0 / sqrt(1.0 + slope.length_squared()) < LEAST_UP:
			continue
		var wide := stones[k + 2]
		var tall := wide * gen.randf_range(TALL.x, TALL.y)
		var lean := Basis(Vector3.RIGHT.rotated(Vector3.UP, gen.randf() * TAU), gen.randf() * LEAN)
		var lift := tall * (0.42 - gen.randf_range(SUNK.x, SUNK.y))
		var form := Transform3D(lean * Basis(Vector3.UP, -stones[k + 4]) * Basis.from_scale(Vector3(wide, tall, stones[k + 3])),
			Vector3(p.x, ground + lift, p.y))
		var dust: Color = _terrain.face_look(Vector3(p.x, ground, p.y), 1.0, 0.0)[0]
		var tint := _tones[int(stones[k + 6])].lerp(Surfaces.ground_tone(dust), OF_THE_GROUND).lightened(gen.randf_range(0.0, 0.08))
		var shape := posmod(pick, 2) + posmod(patch.at.x + patch.at.y * 3, RockShapes.VARIANTS - 1)
		if not patch.rows.has(shape):
			patch.rows[shape] = RockRows.new()
		patch.rows[shape].add(_frame.transform_of(form), tint, dust, -lift)


func _is_free(p: Vector2, wide: float, clear: Array[Vector3]) -> bool:
	for circle in clear:
		if p.distance_to(Vector2(circle.x, circle.y)) < circle.z + wide * 0.5:
			return false
	return true


func _exit_tree() -> void:
	for patch in _waiting:
		WorkerThreadPool.wait_for_task_completion(patch.task)
		_patches.erase(Vector3i(patch.ring, patch.at.x, patch.at.y))
	_waiting.clear()
	_here.fill(NOWHERE)


# Sorts the listed stones by ring and by the patch of the tile they stand in.
static func _read_list() -> void:
	if not _listed.is_empty():
		return
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LIST_PATH))
	_tile = float(list["tile"])
	for tone: String in list["tones"]:
		_tones.append(Color(tone))
	for ring in RINGS.size():
		var per := roundi(_tile / float(RINGS[ring]["patch"]))
		var most := float(RINGS[ring + 1]["least"]) if ring + 1 < RINGS.size() else INF
		var patches: Array[PackedFloat32Array] = []
		for k in per * per:
			patches.append(PackedFloat32Array())
		for stone: Array in list["stones"]:
			var wide := float(stone[2])
			if wide < float(RINGS[ring]["least"]) or wide >= most:
				continue
			var side := float(RINGS[ring]["patch"])
			var at := mini(int(float(stone[1]) / side), per - 1) * per + mini(int(float(stone[0]) / side), per - 1)
			for number: float in stone:
				patches[at].append(number)
		_listed.append(patches)
