class_name PlantShapes
extends RefCounted
## The shapes of the plants terraforming brings, each about 1 m high, made once and shared: tufts of thin bending grass
## and low bushes whose leaves grow in rounded clumps round branching stems. Vertex colour shades them: dark at the root
## and inside the bush, pale at the tips. Normals lean outward from the plant's middle, so a plant is lit as one soft
## body. Both carry a plainer stand-in for far away.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   multimesh.mesh = PlantShapes.bush(2)

## How many different shapes each plant has.
const VARIANTS := 3
const SHAPE_SEED := 811
const BLADES := 40
const BLADE_STEPS := 3
const BLADE_WIDTH := 0.022
## The far stand-in of a tuft: every so many-th of its blades, drawn this much wider beside them.
const FAR_BLADE_EVERY := 4
const FAR_BLADE_WIDE := 2.8
## A bush's clumps of leaves: how many, how far out and up they sit, and how big they are.
const CLUMPS := 11
const CLUMP_OUT := 0.40
const CLUMP_UP := Vector2(0.14, 0.62)
const CLUMP_SIZE := Vector2(0.17, 0.27)
## Leaves grow in sprigs of three.
const SPRIGS := 250
const LEAF_LENGTH := Vector2(0.070, 0.120)
## The far stand-in of a bush: this many big leaves.
const FAR_LEAVES := 80
const FAR_LEAF := 0.24
## Screen error (metres on the plant) from which the stand-in takes over.
const FAR_ERROR := 0.05
## A leaf is this much wider than half its length, and folds up along its middle by this share of its width.
const LEAF_WIDE := 0.32
const LEAF_FOLD := 0.35

static var _shapes: Dictionary[String, ArrayMesh] = {}


## What a shape is gathered in.
class Leaves:
	extends RefCounted
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var near := PackedInt32Array()
	var far := PackedInt32Array()

	func corner(p: Vector3, normal: Vector3, shade: Color) -> int:
		verts.append(p)
		normals.append(normal)
		colors.append(shade)
		return verts.size() - 1

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = near
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {} if far.is_empty() else {FAR_ERROR: far})
		return made


## A tuft of grass; `pick` (any number) says which.
static func tuft(pick: int) -> ArrayMesh:
	var key := "tuft %d" % posmod(pick, VARIANTS)
	if not _shapes.has(key):
		_shapes[key] = _tuft(posmod(pick, VARIANTS))
	return _shapes[key]


## A leafy bush; `pick` (any number) says which.
static func bush(pick: int) -> ArrayMesh:
	var key := "bush %d" % posmod(pick, VARIANTS)
	if not _shapes.has(key):
		_shapes[key] = _bush(posmod(pick, VARIANTS))
	return _shapes[key]


static func _tuft(variant: int) -> ArrayMesh:
	var gen := RandomNumberGenerator.new()
	gen.seed = SHAPE_SEED + variant
	var out := Leaves.new()
	for k in BLADES:
		var turn := Basis(Vector3.UP, TAU * (k + gen.randf()) / BLADES * 7.0)
		var tall := gen.randf_range(0.45, 1.0)
		var lean := gen.randf_range(0.10, 0.62)
		var root := turn * Vector3(gen.randf_range(-0.05, 0.05), 0.0, sqrt(gen.randf()) * 0.17)
		var pale := gen.randf_range(0.0, 0.2)
		_blade(out, turn, root, tall, lean, pale, 1.0, false)
		if k % FAR_BLADE_EVERY == 0:
			_blade(out, turn, root, tall, lean, pale, FAR_BLADE_WIDE, true)
	return out.mesh()


# One blade of grass `tall` metres long that leaves the ground upright at `root` and bows out by `lean` under its weight.
static func _blade(out: Leaves, turn: Basis, root: Vector3, tall: float, lean: float, pale: float, wide: float,
		stand_in: bool) -> void:
	var first := out.verts.size()
	var steps := 2 if stand_in else BLADE_STEPS
	for step in steps + 1:
		var t := float(step) / steps
		var at := root + turn * Vector3(0.0, tall * (t - 0.22 * lean * t * t * t), tall * lean * t * t)
		var half := BLADE_WIDTH * wide * (1.0 - t * t) * 0.5
		var shade := Color(0.55, 0.47, 0.33).lerp(Color(1.0, 1.0, 0.86).lightened(pale), smoothstep(0.0, 0.6, t))
		var normal := (turn * Vector3(0.0, 0.75, 0.65)).normalized()
		out.corner(at - turn.x * half, (normal - turn.x * 0.35).normalized(), shade)
		if step < steps:
			out.corner(at + turn.x * half, (normal + turn.x * 0.35).normalized(), shade)
	var index := out.far if stand_in else out.near
	for step in steps:
		var a := first + step * 2
		index.append_array(PackedInt32Array([a, a + 1, a + 2]))
		if step < steps - 1:
			index.append_array(PackedInt32Array([a + 1, a + 3, a + 2]))
	if stand_in:
		out.far = index
	else:
		out.near = index


static func _bush(variant: int) -> ArrayMesh:
	var gen := RandomNumberGenerator.new()
	gen.seed = SHAPE_SEED + 100 + variant
	var out := Leaves.new()
	# Each clump: its middle, and in w its radius. The outer ones sit low, so leaves reach the ground all round.
	var clumps: Array[Vector4] = []
	for k in CLUMPS:
		var a := TAU * (k * 0.382 + gen.randf() * 0.08)
		var way := sqrt((k + 0.5) / CLUMPS)
		var up := lerpf(CLUMP_UP.y, CLUMP_UP.x, way * way) * gen.randf_range(0.85, 1.15)
		clumps.append(Vector4(sin(a) * way * CLUMP_OUT, up, cos(a) * way * CLUMP_OUT, gen.randf_range(CLUMP_SIZE.x, CLUMP_SIZE.y)))
		_stem(out, Vector3(sin(a) * 0.03, 0.0, cos(a) * 0.03), Vector3(clumps[k].x, clumps[k].y, clumps[k].z))
	for k in SPRIGS:
		_sprig(out, gen, clumps[k % CLUMPS])
	for k in FAR_LEAVES:
		var at := _spot_on(gen, clumps[k % CLUMPS])
		_leaf(out, gen, at, _outward(at), FAR_LEAF, true)
	return out.mesh()


# A spot on the outer side of `clump`, over the ground.
static func _spot_on(gen: RandomNumberGenerator, clump: Vector4) -> Vector3:
	var middle := Vector3(clump.x, clump.y, clump.z)
	var way := (Vector3(gen.randfn(), gen.randfn(), gen.randfn()).normalized() + _outward(middle) * 0.55 + Vector3(0.0, 0.25, 0.0)).normalized()
	var at := middle + way * clump.w * lerpf(0.55, 1.05, sqrt(gen.randf()))
	at.y = maxf(at.y, 0.05)
	return at


# The way out of the bush at `at`.
static func _outward(at: Vector3) -> Vector3:
	return (at - Vector3(0.0, 0.22, 0.0)).normalized()


# Three leaves from one spot of `clump`.
static func _sprig(out: Leaves, gen: RandomNumberGenerator, clump: Vector4) -> void:
	var at := _spot_on(gen, clump)
	for k in 3:
		_leaf(out, gen, at + Vector3(gen.randfn(0.0, 0.018), gen.randfn(0.0, 0.014), gen.randfn(0.0, 0.018)), _outward(at),
			gen.randf_range(LEAF_LENGTH.x, LEAF_LENGTH.y), false)


# A thin three-sided stem from `root` bowing out to `tip`.
static func _stem(out: Leaves, root: Vector3, tip: Vector3) -> void:
	var rows := 3
	var first := out.verts.size()
	for row in rows + 1:
		var t := float(row) / rows
		var at := root.lerp(tip, t) + Vector3(0.0, 0.12 * sin(t * PI), 0.0) * tip.y
		var thick := lerpf(0.012, 0.004, t)
		for side in 3:
			var way := Vector3(sin(TAU * side / 3.0), 0.0, cos(TAU * side / 3.0))
			out.corner(at + way * thick, way, Color(0.55, 0.42, 0.32))
	for row in rows:
		for side in 3:
			var a := first + row * 3 + side
			var b := first + row * 3 + (side + 1) % 3
			out.near.append_array(PackedInt32Array([a, a + 3, b, b, a + 3, b + 3]))


# One leaf `long` metres long growing at `at`, more or less `outward`: two triangles folded along its middle.
static func _leaf(out: Leaves, gen: RandomNumberGenerator, at: Vector3, outward: Vector3, long: float, stand_in: bool) -> void:
	var way := (outward + Vector3(gen.randf_range(-0.9, 0.9), gen.randf_range(-0.3, 0.9), gen.randf_range(-0.9, 0.9))).normalized()
	way.y = maxf(way.y, (0.01 - at.y) / long)
	var side := way.cross(Vector3(gen.randf_range(-0.6, 0.6), 1.0, gen.randf_range(-0.6, 0.6))).normalized()
	var face := side.cross(way)
	var normal := (face * signf(face.dot(outward) + 0.001) * 0.45 + outward).normalized()
	# Leaves deep in the bush are dark, those at its rim and the young ones pale.
	var open := smoothstep(0.12, 0.66, (at - Vector3(0.0, 0.12, 0.0)).length())
	var shade := Color(0.34, 0.38, 0.32).lerp(Color(1.0, 1.0, 0.90), open * gen.randf_range(0.7, 1.0))
	var half := side * long * LEAF_WIDE * 0.5
	var lift := face * long * LEAF_WIDE * LEAF_FOLD * 0.5
	var a := out.corner(at, normal, shade.darkened(0.15))
	var b := out.corner(at + way * long * 0.45 + half + lift, normal, shade)
	var c := out.corner(at + way * long, normal, shade)
	var d := out.corner(at + way * long * 0.45 - half + lift, normal, shade)
	var faces := PackedInt32Array([a, b, c, a, c, d])
	if stand_in:
		out.far.append_array(faces)
	else:
		out.near.append_array(faces)
