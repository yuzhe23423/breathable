class_name CliffCarver
extends RefCounted
## Carves the steep parts of a smooth ground mesh into layered rock. The steep triangles are cut into pieces no longer
## than `piece` metres, then each point is pushed in or out along the way the slope faces: every bed rises upright and
## steps back at its top, hard beds stand out and soft ones fall back, and upright joints break each bed into blocks.
## The ground the player stands on (`Terrain.height_at`) does not change; the rock keeps within about a metre of it.
##
## Every patch also gets plainer shapes for far away (`FAR`): a cliff full of triangles a few pixels wide costs the
## graphics card twice what it should.
##
## The rock's shading eases to the smooth ground's where the rock starts, and a triangle's cuts depend only on its own
## edges, so neighbours (in the same mesh or the next) always meet. A patch's outer edge is cut the same in every shape, so
## a near patch meets a far one. Only reads its own settings after `_init`, so one carver serves every worker thread.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   var carver := CliffCarver.new(tuning["world"]["cliffs"], terrain_seed)          # a crater's rim and mesas
##   var tall := CliffCarver.new(tuning["world"]["cliffs"], terrain_seed, 2.5)       # canyon walls, all 2.5 times as big
##   carver.carve(steep, verts, normals, colors, rocks, wets, rocky, terrain.height_at, rect, carved)

## Number keys of the `world.cliffs` block, all > 0: the longest edge of a carved piece; the thinnest and thickest bed;
## how much of its run each bed's step takes (1: upright faces and flat ledges); how far hard beds stand out; how far
## blocks stand out and their width; how far beds bend up and down along the wall and over what distance; how rough the
## faces are.
const KEYS: Array[String] = ["piece", "bed_min", "bed_max", "ledge", "hard", "joint", "joint_width", "bend",
	"bend_length", "rough"]
## Metres of height after which the pattern of beds repeats (at scale 1, as all lengths here).
const PERIOD := 40.0
## The slope (a normal's up part) where rock starts to show and where it is whole.
const ROCK_FROM := 0.80
const ROCK_FULL := 0.62
## How far (metres, at scale 1) a point may be pushed out of the ground and into it.
const MOST_OUT := 0.7
const MOST_IN := 1.3
## How dark the deepest recess gets, and how much a bed's own shade may vary.
const RECESS_DARK := 0.5
const BED_SHADE := 0.16
## An edge that drops farther than this (metres, at scale 1) is cut where the true ground is, not along the straight
## line: the wall is narrower than the grid's cells there. The ground is read off a grid this fine.
const TALL := 0.9
const FINE := 0.25
## Share of a carved face's own flat direction in its shading; the rest is smoothed over its neighbours.
const FACET := 0.35
## Ground so jagged that one call would cut it into more corners than this is left in larger pieces.
const MOST_CORNERS := 1500000
## The plainer shapes: how many times as long their pieces are, and how far off the true shape (metres, at scale 1) each
## may look. The engine shows one once that is too small to see.
const FAR: Array[Vector2] = [Vector2(2.0, 0.17), Vector2(5.0, 0.45)]


## Carved triangles, three points each, in the ground mesh's terms.
class Carved:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var wets := PackedFloat32Array()
	## How open to the sky each point is, 0..1.
	var opens := PackedFloat32Array()
	## Where each shape's points end: the full one's first, then those of the plainer ones (`FAR`).
	var ends := PackedInt32Array()


## The points of the triangles being cut.
class Points:
	var at := PackedVector3Array()
	var facing := PackedVector3Array()
	var paint := PackedColorArray()
	var bare := PackedColorArray()
	var wet := PackedFloat32Array()
	var weight := PackedFloat32Array()
	## The sides of the patch each lies on, one bit a side: an edge whose ends share a side runs along it.
	var sides := PackedByteArray()

	func copy() -> Points:
		var other := Points.new()
		other.at = at.duplicate()
		other.facing = facing.duplicate()
		other.paint = paint.duplicate()
		other.bare = bare.duplicate()
		other.wet = wet.duplicate()
		other.weight = weight.duplicate()
		other.sides = sides.duplicate()
		return other


## The true ground over a patch, read off a grid `FINE` metres apart whose heights are each worked out once: the cuts
## of a wall ask for the same few spots again and again.
class TrueGround:
	var _height_at: Callable
	var _first: Vector2i
	var _wide: int
	var _deep: int
	var _heights := PackedFloat32Array()

	func _init(height_at: Callable, rect: Rect2) -> void:
		_height_at = height_at
		_first = Vector2i(floori(rect.position.x / FINE), floori(rect.position.y / FINE))
		_wide = ceili(rect.end.x / FINE) - _first.x + 2
		_deep = ceili(rect.end.y / FINE) - _first.y + 2
		_heights.resize(_wide * _deep)
		_heights.fill(NAN)

	func at(x: float, z: float) -> float:
		var gx := x / FINE - _first.x
		var gz := z / FINE - _first.y
		var i := clampi(floori(gx), 0, _wide - 2)
		var j := clampi(floori(gz), 0, _deep - 2)
		return lerpf(lerpf(_height(i, j), _height(i + 1, j), gx - i), lerpf(_height(i, j + 1), _height(i + 1, j + 1), gx - i),
			gz - j)

	func _height(i: int, j: int) -> float:
		var k := j * _wide + i
		if is_nan(_heights[k]):
			_heights[k] = float(_height_at.call((_first.x + i) * FINE, (_first.y + j) * FINE))
		return _heights[k]


var _scale: float
var _fit: bool
var _limit: float
var _ledge: float
var _hard: float
var _joint: float
var _bend: float
var _rough: float
var _edges := PackedFloat32Array()
var _stand := PackedFloat32Array()
var _shade := PackedFloat32Array()
var _bends := FastNoiseLite.new()
var _blocks := FastNoiseLite.new()
var _faces := FastNoiseLite.new()


## `cfg` is a `cliffs` block (`KEYS`); `rock_seed` fixes the beds and joints; `scale` stretches every length in it, for
## bigger walls. With `fit`, points between the grid's own are moved onto the true ground: for walls only a cell or two
## of the grid wide.
func _init(cfg: Dictionary, rock_seed: int, scale := 1.0, fit := false) -> void:
	_scale = scale
	_fit = fit
	_limit = pow(float(cfg["piece"]) * scale, 2.0)
	_ledge = float(cfg["ledge"])
	_hard = float(cfg["hard"])
	_joint = float(cfg["joint"])
	_bend = float(cfg["bend"])
	_rough = float(cfg["rough"])
	var gen := RandomNumberGenerator.new()
	gen.seed = rock_seed
	var thin := float(cfg["bed_min"])
	var thick := float(cfg["bed_max"])
	var y := 0.0
	while y < PERIOD:
		_edges.append(y)
		# Mostly thin beds, now and then a thick hard one.
		var t := pow(gen.randf(), 2.0)
		_stand.append(clampf(t * 1.3 + gen.randf_range(-0.75, 0.35), -1.0, 1.0))
		_shade.append(gen.randf_range(-1.0, 1.0))
		y += lerpf(thin, thick, t)
	_edges.append(PERIOD + 0.001)
	_bends.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_bends.seed = rock_seed + 1
	_bends.frequency = 1.0 / float(cfg["bend_length"])
	_bends.fractal_octaves = 3
	_blocks.noise_type = FastNoiseLite.TYPE_CELLULAR
	_blocks.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	_blocks.fractal_type = FastNoiseLite.FRACTAL_NONE
	_blocks.seed = rock_seed + 2
	_blocks.frequency = 1.0 / float(cfg["joint_width"])
	_faces.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_faces.seed = rock_seed + 3
	_faces.frequency = 0.55
	_faces.fractal_octaves = 3


## How much of the ground with a normal `up` parts up is rock: 0 on gentle ground, 1 on steep faces.
static func rockiness(up: float) -> float:
	return 1.0 - smoothstep(ROCK_FULL, ROCK_FROM, up)


## How many times as big as in the settings every length of this rock is.
func size() -> float:
	return _scale


## Cuts and carves the triangles `steep` (indices into the arrays after it, clockwise seen from outside) and adds them to
## `out`, in full and in the plainer shapes of `FAR`. `colors` is each point's colour where it lies flat and `rocks`
## where it stands steep, `wets` its hollow depth and `rocky` its `rockiness`. `ground` (x, z -> height) is the true
## ground, which the cuts of a tall wall follow.
## `rect` is the mesh's patch of ground: on its edges the shading stays flat, as the neighbouring mesh's half of it is
## not known here.
func carve(steep: PackedInt32Array, verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray,
		rocks: PackedColorArray, wets: PackedFloat32Array, rocky: PackedFloat32Array, ground: Callable, rect: Rect2,
		out: Carved) -> void:
	var true_ground := TrueGround.new(ground, rect)
	var points := Points.new()
	var known: Dictionary[int, int] = {}
	var faces := PackedInt32Array()
	for id in steep:
		if not known.has(id):
			known[id] = points.at.size()
			points.at.append(verts[id])
			points.facing.append(normals[id])
			points.paint.append(colors[id])
			points.bare.append(rocks[id])
			points.wet.append(wets[id])
			points.weight.append(rocky[id])
			points.sides.append(_sides_of(verts[id], rect))
		faces.append(known[id])
	_carve_shape(1.0, faces.duplicate(), points.copy(), true_ground, out)
	for shape in FAR:
		_carve_shape(shape.x, faces.duplicate(), points.copy(), true_ground, out)


# Which sides of `rect` the point `p` lies on, one bit each.
static func _sides_of(p: Vector3, rect: Rect2) -> int:
	return int(absf(p.x - rect.position.x) < 0.01) | int(absf(p.x - rect.end.x) < 0.01) << 1 \
		| int(absf(p.z - rect.position.y) < 0.01) << 2 | int(absf(p.z - rect.end.y) < 0.01) << 3


# One shape of a patch: cuts the triangles `stack` of `points` (both are used up) into pieces `longer` times as long as
# the full shape's, but no longer than those along the patch's outer edge, carves them and adds them to `out`.
func _carve_shape(longer: float, stack: PackedInt32Array, points: Points, true_ground: TrueGround, out: Carved) -> void:
	var limit := _limit * longer * longer
	var at := points.at
	var facing := points.facing
	var paint := points.paint
	var bare := points.bare
	var wet := points.wet
	var weight := points.weight
	var sides := points.sides
	var middles: Dictionary[int, int] = {}
	var pieces := PackedInt32Array()
	while not stack.is_empty():
		var top := stack.size()
		var a := stack[top - 3]
		var b := stack[top - 2]
		var c := stack[top - 1]
		stack.resize(top - 3)
		var ab := at[a].distance_squared_to(at[b]) > (limit if sides[a] & sides[b] == 0 else _limit)
		var bc := at[b].distance_squared_to(at[c]) > (limit if sides[b] & sides[c] == 0 else _limit)
		var ca := at[c].distance_squared_to(at[a]) > (limit if sides[c] & sides[a] == 0 else _limit)
		var cuts := int(ab) + int(bc) + int(ca)
		if cuts == 0 or pieces.size() > MOST_CORNERS:
			pieces.append(a)
			pieces.append(b)
			pieces.append(c)
			continue
		# Turn the triangle so that a single cut lies on (a, b), and a single whole edge on (c, a).
		while (cuts == 1 and not ab) or (cuts == 2 and ca):
			var first := a
			a = b
			b = c
			c = first
			var was := ab
			ab = bc
			bc = ca
			ca = was
		var ends: Array[Vector2i] = [Vector2i(a, b)]
		if cuts > 1:
			ends.append(Vector2i(b, c))
		if cuts > 2:
			ends.append(Vector2i(c, a))
		var mids := PackedInt32Array()
		for e in ends:
			var key := mini(e.x, e.y) * 0x1000000 + maxi(e.x, e.y)
			var m: int = middles.get(key, -1)
			if m < 0:
				m = at.size()
				middles[key] = m
				# Beyond an edge without rock lies smooth ground, whose mesh runs straight along it.
				at.append(_halfway(at[e.x], at[e.y], true_ground) if weight[e.x] + weight[e.y] > 0.0 else (at[e.x] + at[e.y]) * 0.5)
				facing.append((facing[e.x] + facing[e.y]).normalized())
				paint.append(paint[e.x].lerp(paint[e.y], 0.5))
				bare.append(bare[e.x].lerp(bare[e.y], 0.5))
				wet.append((wet[e.x] + wet[e.y]) * 0.5)
				weight.append((weight[e.x] + weight[e.y]) * 0.5)
				sides.append(sides[e.x] & sides[e.y])
			mids.append(m)
		if cuts == 1:
			stack.append_array(PackedInt32Array([a, mids[0], c, mids[0], b, c]))
		elif cuts == 3:
			stack.append_array(PackedInt32Array([a, mids[0], mids[2], mids[0], b, mids[1], mids[2], mids[1], c,
				mids[0], mids[1], mids[2]]))
		elif at[a].distance_squared_to(at[mids[1]]) < at[mids[0]].distance_squared_to(at[c]):
			stack.append_array(PackedInt32Array([mids[0], b, mids[1], a, mids[0], mids[1], a, mids[1], c]))
		else:
			stack.append_array(PackedInt32Array([mids[0], b, mids[1], a, mids[0], c, mids[0], mids[1], c]))
	var count := at.size()
	var opens := PackedFloat32Array()
	opens.resize(count)
	var moved := at.duplicate()
	for k in count:
		opens[k] = 1.0
		if weight[k] <= 0.0:
			continue
		var n := facing[k]
		var out_way := Vector3(n.x, 0.0, n.z).normalized()
		var push := _push(at[k], n) * weight[k]
		moved[k] = at[k] + out_way * push
		opens[k] = 1.0 - RECESS_DARK * smoothstep(0.0, 0.9, -push / _scale)
	var smooth := PackedVector3Array()
	smooth.resize(count)
	var corners := pieces.size()
	var flats := PackedVector3Array()
	@warning_ignore("integer_division")
	flats.resize(corners / 3)
	for t in range(0, corners, 3):
		var a := pieces[t]
		var b := pieces[t + 1]
		var c := pieces[t + 2]
		var turn := (moved[c] - moved[a]).cross(moved[b] - moved[a])
		@warning_ignore("integer_division")
		flats[t / 3] = turn.normalized()
		smooth[a] += turn
		smooth[b] += turn
		smooth[c] += turn
	for k in count:
		var up := 1.0
		if sides[k] != 0:
			smooth[k] = Vector3.ZERO
			if weight[k] > 0.0:
				up = _true_up(at[k], true_ground) if _fit else facing[k].y
		else:
			smooth[k] = smooth[k].normalized()
			up = smooth[k].y
		# Dust lies wherever the finished rock lies flat enough; the smooth ground's own points keep their colour.
		if weight[k] > 0.0:
			paint[k] = paint[k].lerp(bare[k], rockiness(up))
	var from := out.verts.size()
	out.verts.resize(from + corners)
	out.normals.resize(from + corners)
	out.colors.resize(from + corners)
	out.wets.resize(from + corners)
	out.opens.resize(from + corners)
	for t in range(0, corners, 3):
		var a := pieces[t]
		var b := pieces[t + 1]
		var c := pieces[t + 2]
		@warning_ignore("integer_division")
		var flat := flats[t / 3]
		var lit := 1.0 + BED_SHADE * _shade[_bed((at[a] + at[b] + at[c]) / 3.0)] * minf(weight[a], minf(weight[b], weight[c]))
		for k in 3:
			var id := pieces[t + k]
			var tint := paint[id]
			# The outer edge of a plain shape keeps the full one's jags, which would show as a line up the wall.
			var rock := facing[id] if longer > 1.0 and sides[id] != 0 else (smooth[id] * (1.0 - FACET) + flat * FACET).normalized()
			out.verts[from + t + k] = moved[id]
			out.normals[from + t + k] = facing[id].lerp(rock, minf(weight[id] * 1.5, 1.0)).normalized()
			out.colors[from + t + k] = Color(tint.r * lit, tint.g * lit, tint.b * lit, tint.a)
			out.wets[from + t + k] = wet[id]
			out.opens[from + t + k] = opens[id]
	out.ends.append(out.verts.size())


# The point halfway from `a` to `b`: along the straight line, or, on an edge taller than the grid can follow, along the
# true ground between them (the same one whichever way round the edge is asked for).
func _halfway(a: Vector3, b: Vector3, true_ground: TrueGround) -> Vector3:
	var flat := Vector2(b.x - a.x, b.z - a.z).length()
	if not _fit or absf(a.y - b.y) < TALL * _scale or flat < FINE * 0.5:
		return (a + b) * 0.5
	var from := a if a < b else b
	var to := b if a < b else a
	var steps := clampi(ceili(flat / (FINE * 0.75)), 2, 12)
	var spots := PackedVector3Array([from])
	var runs := PackedFloat32Array([0.0])
	for s in range(1, steps + 1):
		var q := from.lerp(to, float(s) / steps)
		if s < steps:
			q.y = true_ground.at(q.x, q.z)
		runs.append(runs[s - 1] + q.distance_to(spots[s - 1]))
		spots.append(q)
	var half := runs[steps] * 0.5
	var k := clampi(runs.bsearch(half), 1, steps)
	return spots[k - 1].lerp(spots[k], (half - runs[k - 1]) / maxf(runs[k] - runs[k - 1], 0.0001))


# The up part of the true ground's normal at `p`.
func _true_up(p: Vector3, true_ground: TrueGround) -> float:
	var x := (true_ground.at(p.x + FINE, p.z) - true_ground.at(p.x - FINE, p.z)) / (2.0 * FINE)
	var z := (true_ground.at(p.x, p.z + FINE) - true_ground.at(p.x, p.z - FINE)) / (2.0 * FINE)
	return 1.0 / sqrt(1.0 + x * x + z * z)


# Height of `p` (at scale 1) within the repeating pattern of beds, which bend up and down along the wall.
func _level(p: Vector3) -> float:
	var y := p.y + _bend * _bends.get_noise_2d(p.x, p.z)
	return y - floorf(y / PERIOD) * PERIOD


func _bed(p: Vector3) -> int:
	return clampi(_edges.bsearch(_level(p / _scale), false) - 1, 0, _stand.size() - 1)


# How far point `at` of a slope facing `n` goes out (+) or in (-), in metres.
func _push(at: Vector3, n: Vector3) -> float:
	var p := at / _scale
	var level := _level(p)
	var k := clampi(_edges.bsearch(level, false) - 1, 0, _stand.size() - 1)
	var thick := _edges[k + 1] - _edges[k]
	var up := (level - _edges[k]) / thick
	# A slope runs `lean` metres back for each metre it climbs; giving that back makes a bed's face upright.
	var lean := clampf(n.y / maxf(sqrt(n.x * n.x + n.z * n.z), 0.2), 0.0, 1.4)
	var push := (up - 0.5) * thick * lean * _ledge
	push += _stand[k] * _hard * minf(thick, 1.2)
	push += _blocks.get_noise_2d(p.x + k * 31.7, p.z - k * 17.9) * _joint * minf(thick, 1.4)
	push += _faces.get_noise_3d(p.x, p.y * 1.6, p.z) * _rough
	return clampf(push, -MOST_IN, MOST_OUT) * _scale
