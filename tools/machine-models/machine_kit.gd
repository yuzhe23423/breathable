extends RefCounted
## Puts a machine together from real parts: bevelled plates, spun shells, pipes, hoses, bolts, rivets, weld beads and
## printed marks, each made of one of `MachineSkins`. What it gathers becomes one mesh for each set of parts that moves
## together, and the notes the mask baker (mask.c) works from: which corners share a patch of the mask, which edges rub
## bare, where soot rises, rust runs and steel gets hot. Used offline by `bake.gd`; the game loads what that saves.
##
## Lengths are metres, the machine stands on y = 0 and faces +z. Set the skin first (`use`), then add parts; `push` and
## `pop` move the place parts are added at.

const Marks := preload("res://tools/look-textures/marks.gd")
## A patch of the mask is at least this many pixels a side, with this many pixels between patches.
const LEAST_PATCH := 2.0
const PATCH_GAP := 2
## What is drawn on a face lies this many metres above it.
const LIFT := 0.0007
## How thick dirt lies beside the line where two panels meet.
const JOINT_DIRT := 0.30
const DENSEST := 1400.0
## A worn edge shows this far into the faces it joins, at most.
const EDGE_REACH := 0.045
## Faces meeting flatter than this many degrees share no edge.
const EDGE_DEGREES := 22.0
## Faces meeting flatter than this many degrees are one face laid in pieces.
const FLAT_DEGREES := 3.0
## Corners closer than this are one place (steps per metre).
const WELD := 4000.0
## Metres of curve one side of a round part covers.
const ROUND_STEP := 0.055
const FEWEST_SIDES := 10
const MOST_SIDES := 64
## Kinds of source the baker knows, in its order.
enum { SOOT, DRIP, HEAT, STAIN, DRIFT }
## Added to a corner's skin when its machine is kept up (`neat`).
const NEAT := 32
## Added to a corner's skin when the skin lies turned a quarter, so streaks still run down.
const TURNED := 64
## Added to the skin of a corner that belongs to a closed room: no dust blows in and no storm reaches it.
const INDOORS := 128
## Kinds of body that keep the sky's light off what is under and behind them; glass, lamps and drawn lines let it by.
const SHADES_OTHERS: Array[String] = ["skin", "plant"]


## Parts that move together: one mesh. `kind` says what draws it ("skin", or a name the game knows).
class Body:
	extends RefCounted
	var name := ""
	var kind := "skin"
	var pivot := Transform3D.IDENTITY
	var meta: Dictionary[StringName, Variant] = {}
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var finish := PackedByteArray()
	var chart := PackedVector2Array()
	var patch := PackedInt32Array()
	## Where the bulb behind each corner burns, in the glass of a "lantern".
	var bulbs := PackedVector3Array()
	## In a "drawn" set: the way across the line at each corner (x, y, z, 1), and half its width with how far dirt reaches from its
	## middle, both in metres; for a screw its radius and how bare its head is.
	var across := PackedFloat32Array()
	var extent := PackedVector2Array()
	## The moving set this one lies on, if any.
	var rides := ""
	## Whether it throws a shadow of its own as it moves (`casts`).
	var throws := false
	var index := PackedInt32Array()
	## Rows of parts too fine for the versions for further off: {"thin", "from", "far", "to"}. The corners `from`..`far` of `index` are
	## drawn close by, those `far`..`to` further off in their place, once `thin` metres are less than a pixel.
	var fine: Array[Dictionary] = []

	## `index` without its fine rows and what stands in for them.
	func coarse() -> PackedInt32Array:
		var kept := PackedInt32Array()
		var from := 0
		for f in fine:
			kept.append_array(index.slice(from, f["from"]))
			from = f["to"]
		kept.append_array(index.slice(from))
		return kept


## Lamps the machine carries: {"at", "color", "energy", "range", "inside"}, in the machine's own space.
var lamps: Array[Dictionary] = []
## Every set of parts, the standing body first.
var bodies: Array[Body] = []
var place := Transform3D.IDENTITY
## Turns the skin a quarter on the faces added next (brushed sheet runs up instead of across).
var turned := false
## Whether the machine is kept up: its paint only chips along edges, and what gathers on top of its parts is blown dust.
var neat := false
## Edges of the solids added next that turn by less than this many degrees are shaded round all the way across, as on a bent or
## moulded part, and never wear (0: every edge is a real one).
var soft := 0.0
## The tone handling has polished the very edges of the solids added next to, by its alpha; it fades over their lip.
var polish := Color(0.0, 0.0, 0.0, 0.0)

## How many times finer than its real size the skin lies on the parts added next.
var grain := 1.0

var _body: Body
var _places: Array[Transform3D] = []
var _skin := 0
var _tone := Color.WHITE
var _wear := 0.5
var _gloss := 0.5
## Whether the next parts furnish a closed room.
var indoors := false
var _glow := 0.0
var _dust := 1.0
var _bulb := Vector3.ZERO
var _shift := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
# Patches of the mask: lowest and highest corner in metres, and whether the whole patch shares one value.
var _low := PackedVector2Array()
var _high := PackedVector2Array()
var _small := PackedByteArray()
var _sharp := PackedFloat32Array()
var _open_small := -1
var _detail := 1.0
# Edges: a, b, normal, reach, power; sources: kind, a, b, reach, wide, power.
var _edges := PackedFloat32Array()
var _sources: Array[PackedFloat32Array] = []


func _init(seed_from: String) -> void:
	_rng.seed = hash(seed_from)
	body("body")


# --- what the next parts are made of ---

## The next parts are made of `skin` (MachineSkins.Stuff) in `tone`: `wear` how readily they chip and rust, `gloss` how
## polished (0.5 as the skin is), both 0..1.
func use(skin: MachineSkins.Stuff, tone := Color.WHITE, wear := 0.5, gloss := 0.5) -> void:
	_skin = skin
	_tone = tone
	_wear = wear
	_gloss = gloss
	_glow = 0.0
	_dust = 1.0


## The next parts glow by `power` (times their own colour) and hold `dust` of the dust others do.
func light(power: float, dust := 0.1) -> void:
	_glow = power
	_dust = dust


func clean(dust: float) -> void:
	_dust = dust


## The glass added next is coated: it throws back `share` less of what stands before it.
func coated(share: float) -> void:
	_glow = share * MachineSkins.GLOW_MOST


## The next parts get `times` the mask's usual sharpness: more for worn edges seen close, less for wide plain faces.
func detail(times := 1.0) -> void:
	_detail = times


## Starts a set of parts that moves on its own about `pivot`; `meta` marks its pivot node for the game.
func body(name: String, pivot := Transform3D.IDENTITY, meta: Dictionary[StringName, Variant] = {}, kind := "skin") -> void:
	_body = Body.new()
	_body.name = name
	_body.kind = kind
	_body.pivot = pivot
	_body.meta = meta
	bodies.append(_body)


## Starts the glass of lamps, tinted `tint`: a bulb burns behind it at `bulb` and lights it up to `reach` metres away (across, up). Say
## `bulb_at` before the glass of each further lamp. The glass is frosted, or with a `size` (the bulb's radius, half its height, and how
## far under its middle the lamp's floor lies) clear, so that the bulb shows.
func lantern(name: String, tint: Color, bulb: Vector3, reach: Vector2, size := Vector3.ZERO) -> void:
	var marks: Dictionary[StringName, Variant] = {BakedMachines.BULB_REACH_META: reach}
	if size != Vector3.ZERO:
		marks[BakedMachines.BULB_SIZE_META] = size
	body(name, Transform3D.IDENTITY, marks, "lantern")
	use(MachineSkins.Stuff.PAINT, tint)
	bulb_at(bulb)


## The glass added next hangs round a bulb of its own at `at`.
func bulb_at(at: Vector3) -> void:
	_bulb = place * at


## Something here shines on what is around it. With `inside` the light sits within the machine's case, so it falls on the ground
## and on what stands near but not on machines, whose walls it would shine through. `gleam` 0 leaves out its highlight, for the
## light of a long tube, whose round highlight would give it away; below 0 it is as Godot has it.
func lamp(at: Vector3, color: Color, energy: float, reach: float, inside := false, gleam := -1.0) -> void:
	lamps.append({"at": place * at, "color": color, "energy": energy, "range": reach, "inside": inside, "gleam": gleam})


## A light that falls from `at` along `toward`, `degrees` to each side of it: what shines out of an opening leaves the wall round
## that opening dark.
func beam(at: Vector3, toward: Vector3, color: Color, energy: float, reach: float, degrees: float) -> void:
	lamps.append({"at": place * at, "toward": (place.basis * toward).normalized(), "degrees": degrees, "color": color, "energy": energy, "range": reach,
		"inside": false})


## The moving set begun last throws a shadow of its own, like a door that keeps the sun out. What turns inside a housing needs none.
func casts() -> void:
	_body.throws = true


## Goes back to adding to the set called `name`.
func resume(name: String) -> void:
	for b in bodies:
		if b.name == name:
			_body = b


func push(t: Transform3D) -> void:
	_places.append(place)
	place = place * t


func pop() -> void:
	place = _places.pop_back()


func rand(low: float, high: float) -> float:
	return _rng.randf_range(low, high)


# --- where it ages ---

## Smoke rises from the line `a`-`b`, reaching `reach` metres; `rise` below 1 carries it higher than wide.
func soot(a: Vector3, b: Vector3, reach: float, power := 1.0, rise := 0.5) -> void:
	_source(SOOT, a, b, reach, rise, power)


## Rust or water runs down `reach` metres from the line `a`-`b`, `wide` metres to each side.
func drip(a: Vector3, b: Vector3, reach: float, wide: float, power: float) -> void:
	_source(DRIP, a, b, reach, wide, power)


## Bare sheet takes heat colours within `reach` metres of the line `a`-`b`.
func heat(a: Vector3, b: Vector3, reach: float, power := 1.0, rise := 1.0) -> void:
	_source(HEAT, a, b, reach, rise, power)


## Rust blooms within `reach` metres around `at`.
func stain(at: Vector3, reach: float, power := 0.6) -> void:
	_source(STAIN, at, at, reach, 1.0, power)


## Rust or dust banked up along the line `a`-`b`.
func stain_along(a: Vector3, b: Vector3, reach: float, power := 0.6) -> void:
	_source(STAIN, a, b, reach, 1.0, power)


## Dust banked up along the line `a`-`b`, on what faces it only: for glass and printed sheets, where it shows as dust.
func drift(a: Vector3, b: Vector3, reach: float, power := 0.8) -> void:
	_source(DRIFT, a, b, reach, 1.0, power)


func _source(kind: int, a: Vector3, b: Vector3, reach: float, wide: float, power: float) -> void:
	var p := place * a
	var q := place * b
	_sources.append(PackedFloat32Array([kind, p.x, p.y, p.z, q.x, q.y, q.z, reach, wide, power]))


# --- corners, triangles, patches ---

func _corner(p: Vector3, n: Vector3, uv: Vector2, chart: Vector2) -> int:
	var b := _body
	b.verts.append(place * p)
	b.normals.append((place.basis * n).normalized())
	b.uvs.append(uv * grain)
	b.colors.append(Color(_tone.r, _tone.g, _tone.b, _dust))
	b.finish.append_array(PackedByteArray([_skin + (NEAT if neat else 0) + (TURNED if turned else 0) + (INDOORS if indoors else 0), roundi(clampf(_wear, 0.0, 1.0) * 255.0), roundi(clampf(_gloss, 0.0, 1.0) * 255.0),
		roundi(clampf(_glow / MachineSkins.GLOW_MOST, 0.0, 1.0) * 255.0)]))
	if b.kind == "lantern":
		b.bulbs.append(_bulb)
	var at := _low.size() - 1
	b.chart.append(chart)
	b.patch.append(at)
	_low[at] = _low[at].min(chart)
	_high[at] = _high[at].max(chart)
	return b.verts.size() - 1


## Wears the line `a`-`b` barer than the rest of its part, `reach` metres to each side, on the faces that look toward `out`.
func rub(a: Vector3, b: Vector3, out: Vector3, reach: float, power := 1.0) -> void:
	_edge(a, b, out, reach, power)


## Chips the edge `a`-`b` in a narrow line, here more and there less: for the edges of a `solid` made with `worn` 0.
func scuff(a: Vector3, b: Vector3, out: Vector3, power := 0.7, reach := 0.011) -> void:
	var parts := maxi(1, roundi(a.distance_to(b) / 0.11))
	for k in parts:
		rub(a.lerp(b, float(k) / parts), a.lerp(b, (k + 1.0) / parts), out, reach * rand(0.7, 1.5), power * rand(0.55, 1.1))


## How many corners the set being added to has so far, for `spray`.
func corners() -> int:
	return _body.verts.size()


## Paint carried past its edge by the spray gun: the corners added since there were `first` of them turn to `tone` within `reach`
## metres of `at`, by `power` right at it. It shades from corner to corner, so what it falls on needs corners near `at`.
func spray(first: int, at: Vector3, reach: float, tone: Color, power := 0.8) -> void:
	var middle := place * at
	for k in range(first, _body.verts.size()):
		var part := power * (1.0 - smoothstep(0.0, reach, _body.verts[k].distance_to(middle)))
		var was := _body.colors[k]
		_body.colors[k] = Color(lerpf(was.r, tone.r, part), lerpf(was.g, tone.g, part), lerpf(was.b, tone.b, part), was.a)


## The light of a lamp tube from `a` to `b` on what stands round it: the corners added since there were `first` of them shine in
## `tone` by how much of it falls on them, `power` on a wall facing the tube a decimetre off. Glossy things also mirror it, by
## `sheen`. It shades from corner to corner, as `spray` does.
func shine(first: int, a: Vector3, b: Vector3, tone: Color, power: float, sheen := 0.0) -> void:
	var from := place * a
	var along := (place * b - from).normalized()
	var length := from.distance_to(place * b)
	for k in range(first, _body.verts.size()):
		# what a line of light gives a small flat patch, added up along the line
		var start := along.dot(from - _body.verts[k])
		var across := from - _body.verts[k] - along * start
		var near := maxf(across.length_squared(), 0.0004)
		var to_start := sqrt(near + start * start)
		var to_end := sqrt(near + (start + length) * (start + length))
		var falls := _body.normals[k].dot(across) / near * ((start + length) / to_end - start / to_start) + _body.normals[k].dot(along) * (1.0 / to_start - 1.0 / to_end)
		var glow := maxf(falls, 0.0) * 0.05 * power
		var part := glow / (glow + 0.5)
		var was := _body.colors[k]
		_body.colors[k] = was.lerp(Color(tone.r * (was.r + sheen), tone.g * (was.g + sheen), tone.b * (was.b + sheen), was.a), part)
		_body.finish[k * 4 + 3] = clampi(_body.finish[k * 4 + 3] + roundi(glow / MachineSkins.GLOW_MOST * 255.0), 0, 255)


## What was added since corner `first` and looks along `out` takes on `tone`, by `power` where it looks straight that way: the light
## thrown back at it from something close by.
func glance(first: int, out: Vector3, tone: Color, power: float) -> void:
	var way := (place.basis * out).normalized()
	for k in range(first, _body.verts.size()):
		var share := clampf(_body.normals[k].dot(way), 0.0, 1.0) * power
		var plain := _body.colors[k]
		_body.colors[k] = Color(lerpf(plain.r, tone.r, share), lerpf(plain.g, tone.g, share), lerpf(plain.b, tone.b, share), plain.a)


# Godot's front faces go clockwise; `out` is any direction on the triangle's outer side.
func _tri(a: int, b: int, c: int, out: Vector3) -> void:
	var v := _body.verts
	var cross := (v[b] - v[a]).cross(v[c] - v[a])
	if cross.length_squared() < 1e-16:
		return
	_body.index.append_array(PackedInt32Array([a, c, b]) if cross.dot(place.basis * out) > 0.0 else PackedInt32Array([a, b, c]))


func _quad(a: int, b: int, c: int, d: int, out: Vector3) -> void:
	_tri(a, b, c, out)
	_tri(a, c, d, out)


func _patch() -> void:
	if _open_small >= 0:
		return
	_low.append(Vector2(INF, INF))
	_high.append(Vector2(-INF, -INF))
	_small.append(0)
	_sharp.append(_detail)


## Everything added until `end_small` shares one spot of the mask: for parts too small to age unevenly.
func small() -> void:
	if _open_small < 0:
		_patch()
		_open_small = _low.size() - 1
		_small[_open_small] = 1


func end_small() -> void:
	_open_small = -1


## Slats, fins or wires that can't be told apart from afar, the thinnest thing to be seen among them `thin` metres across: what is
## added from here on is only drawn close by, and what is added between `far_off` and `end_fine` only further off. The second needs
## fewer triangles than the first, or the engine leaves it out.
func fine(thin: float) -> void:
	_body.fine.append({"thin": thin, "from": _body.index.size(), "far": -1, "to": -1})


func far_off() -> void:
	_body.fine[-1]["far"] = _body.index.size()


func end_fine() -> void:
	_body.fine[-1]["to"] = _body.index.size()


## The flat face `points` drawn as a row of slats, for `far_off`: one every `pitch` metres along `along`, each `share` of that wide,
## the first starting at `first` metres (measured along `along` from the origin). `tone` is the slats' own colour.
func slats(points: PackedVector3Array, out: Vector3, along: Vector3, pitch: float, share: float, first: float, tone: Color, gloss := 0.5) -> void:
	use(MachineSkins.Stuff.SLATS, tone, share, gloss)
	small()
	var ids := PackedInt32Array()
	var across := along.cross(out)
	for p in points:
		ids.append(_corner(p, out, Vector2(across.dot(p) / pitch, (along.dot(p) - first) / pitch), Vector2.ZERO))
	for k in range(1, ids.size() - 1):
		_tri(ids[0], ids[k], ids[k + 1], out)
	end_small()


## The flat face `points` drawn as a grating, for `far_off`: bars `share.y` of every `pitch.y` metres along `along`, the first starting at
## `first.y` metres, and across them others `share.x` of every `pitch.x` metres, the first starting at `first.x` (measured along
## `along`.cross(`out`) from the origin).
func grid(points: PackedVector3Array, out: Vector3, along: Vector3, pitch: Vector2, share: Vector2, first: Vector2, tone: Color, dust := 0.3) -> void:
	use(MachineSkins.Stuff.GRID, tone, share.y, share.x)
	clean(dust)
	small()
	var ids := PackedInt32Array()
	var across := along.cross(out)
	for p in points:
		ids.append(_corner(p, out, Vector2((across.dot(p) - first.x) / pitch.x, (along.dot(p) - first.y) / pitch.y), Vector2.ZERO))
	for k in range(1, ids.size() - 1):
		_tri(ids[0], ids[k], ids[k + 1], out)
	end_small()


# The lines and flush screws that lie on the set being added to.
func _drawing() -> Body:
	var rides := "" if _body.meta.is_empty() else _body.name
	for b in bodies:
		if b.kind == "drawn" and b.rides == rides:
			return b
	var made := Body.new()
	made.name = "lines" if rides == "" else rides + "_lines"
	made.kind = "drawn"
	made.rides = rides
	bodies.append(made)
	return made


# A corner of something drawn: `p`, `out` and `across` in the machine's own space.
func _draw_corner(b: Body, p: Vector3, out: Vector3, across: Vector3, way: Vector2, extent: Vector2, tone: Color, what: PackedByteArray) -> void:
	b.verts.append(p)
	b.normals.append(out)
	b.uvs.append(way)
	b.colors.append(tone)
	b.finish.append_array(what)
	b.across.append_array(PackedFloat32Array([across.x, across.y, across.z, 1.0]))
	b.extent.append(extent)
	b.chart.append(Vector2.ZERO)
	b.patch.append(0)


## A thin line from `a` to `b` on a flat face seen from `out`, `wide` metres across, in `tone` (its alpha how plainly it shows). Dirt lies
## along it as far as `reach` metres from its middle, `dirt` thick at the line itself.
func line(a: Vector3, b: Vector3, out: Vector3, tone: Color, wide: float, dirt := 0.0, reach := 0.0) -> void:
	var set := _drawing()
	var n := (place.basis * out).normalized()
	var size := place.basis.get_scale().x
	var lift := n * LIFT * size
	var from := place * a + lift
	var to := place * b + lift
	var aside := (to - from).normalized().cross(n).normalized()
	var at := set.verts.size()
	for c: Array in [[from, -1.0], [to, -1.0], [to, 1.0], [from, 1.0]]:
		_draw_corner(set, c[0], n, aside, Vector2(float(c[1]), 0.0), Vector2(wide * 0.5, reach) * size, tone, PackedByteArray([0, roundi(dirt * 255.0), 0, 0]))
	set.index.append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))


## A screw let in flush: a dark gap, a head `r` metres in radius with it, a hollow in the head and a hexagonal socket in that; `rings` says
## how much of the radius the last three take, `bare` how much of a metal's shine the head (in `tone`) has.
func flush_screw(at: Vector3, axis: Vector3, r: float, tone: Color, rings := Vector3(0.88, 0.50, 0.30), bare := 0.6) -> void:
	var set := _drawing()
	var turn := place.basis * facing(axis)
	var n := turn.y.normalized()
	var size := place.basis.get_scale().x
	var spin := rand(0.0, TAU)
	var aside := (turn.x.normalized() * cos(spin) + turn.z.normalized() * sin(spin)).normalized()
	var middle := place * at + n * LIFT * 1.5 * size
	var from := set.verts.size()
	for way: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		_draw_corner(set, middle, n, aside, way, Vector2(r * size, bare), tone, PackedByteArray([1, roundi(rings.x * 255.0), roundi(rings.y * 255.0), roundi(rings.z * 255.0)]))
	set.index.append_array(PackedInt32Array([from, from + 2, from + 1, from, from + 3, from + 2]))


## The dark lines where panels meet, `wide` metres across: each of `paths` runs from point to point over a flat face seen from `out`.
func joints(paths: Array[PackedVector3Array], out: Vector3, tone: Color, wide := 0.006) -> void:
	for path in paths:
		for k in path.size() - 1:
			var end := (path[k + 1] - path[k]).normalized() * wide * 0.4
			line(path[k] - end, path[k + 1] + end, out, tone, wide, JOINT_DIRT, wide * 2.2)


func _edge(a: Vector3, b: Vector3, n: Vector3, reach: float, power: float) -> void:
	if _open_small >= 0 or power <= 0.0:
		return
	var p := place * a
	var q := place * b
	var w := (place.basis * n).normalized()
	_edges.append_array(PackedFloat32Array([p.x, p.y, p.z, q.x, q.y, q.z, w.x, w.y, w.z, reach, power]))


## The two ways the skin runs on a face looking along `n` (in the machine's own space): level, and down.
static func axes(n: Vector3) -> Array[Vector3]:
	if absf(n.y) > 0.94:
		return [Vector3.RIGHT, Vector3.BACK * signf(n.y)]
	var u := Vector3.UP.cross(n).normalized()
	return [u, u.cross(n).normalized()]


func _uv(p: Vector3, u: Vector3, v: Vector3) -> Vector2:
	var w := place * p
	return Vector2(w.dot(v), w.dot(u)) if turned else Vector2(w.dot(u), w.dot(v))


func _new_shift() -> void:
	_shift = Vector2(_rng.randf(), _rng.randf()) * 4.0


# --- flat-sided parts ---

## Flat faces as one solid. Each edge is shaded round over `lip` metres and rubs bare by `worn`; `outs` names the outward side
## of each face where that is not simply away from the middle.
func solid(faces: Array[PackedVector3Array], lip := 0.012, worn := 1.0, outs := PackedVector3Array()) -> void:
	_new_shift()
	var mid := Vector3.ZERO
	var count := 0
	for f in faces:
		for p in f:
			mid += p
			count += 1
	mid /= maxf(count, 1.0)
	var flat := PackedVector3Array()
	var centres := PackedVector3Array()
	var sums: Dictionary[Vector3i, Vector3] = {}
	for k in faces.size():
		var f := faces[k]
		var centre := Vector3.ZERO
		for p in f:
			centre += p / f.size()
		var normal := normal_of(f)
		if normal.dot(outs[k] if k < outs.size() else centre - mid) < 0.0:
			normal = -normal
		flat.append(normal)
		centres.append(centre)
		for p in f:
			var key := Vector3i((p * WELD).round())
			sums[key] = (sums[key] if sums.has(key) else Vector3.ZERO) + normal
	var met: Dictionary[String, int] = {}
	var joined: Dictionary[String, bool] = {}
	var bent: Dictionary[String, Vector3] = {}
	for k in faces.size():
		for j in faces[k].size():
			var key := _side_key(faces[k], j)
			if not met.has(key):
				met[key] = k
			elif flat[met[key]].dot(flat[k]) > cos(deg_to_rad(FLAT_DEGREES)):
				joined[key] = true
			elif flat[met[key]].dot(flat[k]) > cos(deg_to_rad(soft)):
				joined[key] = true
				bent[key] = flat[met[key]] + flat[k]
	met.clear()
	for k in faces.size():
		var f := faces[k]
		var normal := flat[k]
		var size := f.size()
		var least := INF
		var most := 0.0
		for j in size:
			var length := f[j].distance_to(f[(j + 1) % size])
			least = minf(least, length)
			most = maxf(most, length)
		var inset := minf(lip, least * 0.3) if soft <= 0.0 else _inset(f, joined, lip)
		var way := axes((place.basis * normal).normalized())
		_patch()
		var outer := PackedInt32Array()
		var inner := PackedInt32Array()
		for j in size:
			var p := f[j]
			var back := (f[(j + size - 1) % size] - p).normalized()
			var on := (f[(j + 1) % size] - p).normalized()
			var side_back := _side_key(f, (j + size - 1) % size)
			var side_on := _side_key(f, j)
			var from_back := 0.0 if joined.has(side_back) else inset
			var from_on := 0.0 if joined.has(side_on) else inset
			var round_it := (bent[side_back] if bent.has(side_back) else Vector3.ZERO) + (bent[side_on] if bent.has(side_on) else Vector3.ZERO)
			var q := p + (back * from_on + on * from_back) / maxf(back.cross(on).length(), 0.25)
			var uv := _uv(p, way[0], way[1])
			var uq := _uv(q, way[0], way[1])
			outer.append(_corner(p, sums[Vector3i((p * WELD).round())].normalized(), uv + _shift, uv))
			if polish.a > 0.0:
				var plain := _body.colors[outer[j]]
				_body.colors[outer[j]] = Color(lerpf(plain.r, polish.r, polish.a), lerpf(plain.g, polish.g, polish.a), lerpf(plain.b, polish.b, polish.a), plain.a)
			inner.append(_corner(q, normal if round_it == Vector3.ZERO else round_it.normalized(), uq + _shift, uq))
			var a := f[j]
			var b := f[(j + 1) % size]
			var key := _side_key(f, j)
			if not met.has(key):
				met[key] = k
				continue
			var other := met[key]
			if flat[other].dot(centres[k] - centres[other]) < 0.0 and flat[other].dot(normal) < cos(deg_to_rad(EDGE_DEGREES)) and not bent.has(key):
				_edge(a, b, flat[other] + normal, clampf(most * 0.25, 0.006, EDGE_REACH), worn)
		for j in size:
			var j2 := (j + 1) % size
			_tri(outer[j], outer[j2], inner[j2], normal)
			_tri(outer[j], inner[j2], inner[j], normal)
		for j in range(1, size - 1):
			_tri(inner[0], inner[j], inner[j + 1], normal)


## A block with a slope of its own on every edge: what is left behind all of `planes`, whose normals look out of it.
func hewn(planes: Array[Plane], lip := 0.008, worn := 1.0) -> void:
	const WIDE := 20.0
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var known := PackedVector3Array()
	for k in planes.size():
		var way := axes(planes[k].normal)
		var at := planes[k].normal * planes[k].d
		var face := PackedVector3Array([at - (way[0] + way[1]) * WIDE, at + (way[0] - way[1]) * WIDE, at + (way[0] + way[1]) * WIDE, at + (way[1] - way[0]) * WIDE])
		for j in planes.size():
			if j != k:
				face = _side_of(face, Plane(-planes[j].normal, -planes[j].d))
		# Neighbours work out a corner they share along different edges: it has to be one place for all of them.
		var kept := PackedVector3Array()
		for p in face:
			var corner := p
			for q in known:
				if q.distance_to(p) < 2e-4:
					corner = q
					break
			if corner == p:
				known.append(p)
			if kept.is_empty() or (kept[-1] != corner and kept[0] != corner):
				kept.append(corner)
		if kept.size() >= 3:
			faces.append(kept)
			outs.append(planes[k].normal)
	solid(faces, lip, worn, outs)


# How far in from the sides of `face` the rounding of its edges may reach, at most `lip`: sides joined to their neighbour take none,
# and no side may shrink to under two fifths.
static func _inset(face: PackedVector3Array, joined: Dictionary[String, bool], lip: float) -> float:
	var size := face.size()
	var turns := PackedFloat32Array()
	var takes := PackedFloat32Array()
	for j in size:
		var on := (face[(j + 1) % size] - face[j]).normalized()
		turns.append(tan(minf((face[j] - face[(j + size - 1) % size]).normalized().angle_to(on), 2.6) * 0.5))
		takes.append(0.0 if joined.has(_side_key(face, j)) else 1.0)
	var most := lip
	for j in size:
		var k := (j + 1) % size
		var shrinks := turns[j] * takes[(j + size - 1) % size] + turns[k] * takes[k]
		if shrinks > 0.0:
			most = minf(most, face[j].distance_to(face[k]) * 0.6 / shrinks)
	return most


# Names the side of `face` from corner `j` to the next, the same for every face that shares it.
static func _side_key(face: PackedVector3Array, j: int) -> String:
	var a := Vector3i((face[j] * WELD).round())
	var b := Vector3i((face[(j + 1) % face.size()] * WELD).round())
	return "%s%s" % ([a, b] if a < b else [b, a])


## One flat face, seen from the side `out` is on, with no thickness and no worn edges.
func plane(points: PackedVector3Array, out: Vector3, fresh := true) -> void:
	if fresh:
		_new_shift()
	var normal := normal_of(points)
	if normal.dot(out) < 0.0:
		normal = -normal
	var way := axes((place.basis * normal).normalized())
	_patch()
	var ids := PackedInt32Array()
	for p in points:
		var uv := _uv(p, way[0], way[1])
		ids.append(_corner(p, normal, uv + _shift, uv))
	for k in range(1, ids.size() - 1):
		_tri(ids[0], ids[k], ids[k + 1], normal)


## A box `size` big with its middle at `at`, turned by `turn`; the sides looking along `without` are left out.
func block(at: Vector3, size: Vector3, lip := 0.008, worn := 1.0, turn := Basis.IDENTITY, without: Array[Vector3] = []) -> void:
	var h := size * 0.5
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in 3:
		var o := Vector3.ZERO
		o[k] = h[k]
		var a := Vector3.ZERO
		a[(k + 1) % 3] = h[(k + 1) % 3]
		var b := Vector3.ZERO
		b[(k + 2) % 3] = h[(k + 2) % 3]
		for side: float in [-1.0, 1.0]:
			if without.has(o.sign() * side):
				continue
			faces.append(PackedVector3Array([at + turn * (o * side - a - b), at + turn * (o * side + a - b), at + turn * (o * side + a + b),
				at + turn * (o * side - a + b)]))
			outs.append(turn * o * side)
	solid(faces, lip, worn, outs)


## A hoop: `profile` (a closed convex outline of radius and height) carried round a drum of `sides` flat sides, one of them
## facing +z, through `angles` (from +z toward +x). The radius is to the middle of a side.
func hoop(profile: PackedVector2Array, sides: int, angles: PackedFloat32Array, lip := 0.010, worn := 1.0) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var centre := Vector2.ZERO
	for p in profile:
		centre += p / profile.size()
	for k in angles.size() - 1:
		for j in profile.size():
			var p := profile[j]
			var q := profile[(j + 1) % profile.size()]
			var face := PackedVector3Array([on_drum(p.x, p.y, angles[k], sides), on_drum(p.x, p.y, angles[k + 1], sides),
				on_drum(q.x, q.y, angles[k + 1], sides), on_drum(q.x, q.y, angles[k], sides)])
			faces.append(face)
			outs.append((face[0] + face[1] + face[2] + face[3]) * 0.25 - (on_drum(centre.x, centre.y, angles[k], sides) + on_drum(centre.x, centre.y, angles[k + 1], sides)) * 0.5)
	solid(faces, lip, worn, outs)


## Sides from outline `low` at height `y0` to `high` at `y1` (both x, z; as many corners each); `caps` 1 adds the top, 2 the
## bottom, 3 both.
func loft(low: PackedVector2Array, y0: float, high: PackedVector2Array, y1: float, caps := 1, lip := 0.012, worn := 1.0) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var top := PackedVector3Array()
	var bottom := PackedVector3Array()
	var mid := Vector2.ZERO
	for p in low:
		mid += p / low.size()
	for k in low.size():
		var k2 := (k + 1) % low.size()
		faces.append(PackedVector3Array([Vector3(low[k].x, y0, low[k].y), Vector3(low[k2].x, y0, low[k2].y), Vector3(high[k2].x, y1, high[k2].y),
			Vector3(high[k].x, y1, high[k].y)]))
		var out := (low[k] + low[k2] + high[k] + high[k2]) * 0.25 - mid
		outs.append(Vector3(out.x, 0.0, out.y))
		top.append(Vector3(high[k].x, y1, high[k].y))
		bottom.append(Vector3(low[k].x, y0, low[k].y))
	if caps & 1:
		faces.append(top)
		outs.append(Vector3.UP)
	if caps & 2:
		faces.append(bottom)
		outs.append(Vector3.DOWN)
	solid(faces, lip, worn, outs)


## A stepped block: ground plans `plans` (x, z; as many corners each) at `heights`, followed up the outside, in over the top
## and down again where it is hollow. `caps` 1 closes the last plan, 2 the first, 3 both.
func tiers(plans: Array[PackedVector2Array], heights: PackedFloat32Array, caps := 0, lip := 0.010, worn := 1.0) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var n := plans[0].size()
	var mid := Vector2.ZERO
	for q in plans[0]:
		mid += q / n
	for t in plans.size() - 1:
		var low := plans[t]
		var high := plans[t + 1]
		for k in n:
			var k2 := (k + 1) % n
			var along := low[k2] - low[k] if low[k2].distance_to(low[k]) > high[k2].distance_to(high[k]) else high[k2] - high[k]
			var side := Vector2(-along.y, along.x).normalized()
			if side.dot(low[k] + low[k2] - mid * 2.0) < 0.0:
				side = -side
			var wider := ((high[k] + high[k2]) - (low[k] + low[k2])).dot(side) * 0.5
			var rise := heights[t + 1] - heights[t]
			faces.append(PackedVector3Array([Vector3(low[k].x, heights[t], low[k].y), Vector3(low[k2].x, heights[t], low[k2].y), Vector3(high[k2].x, heights[t + 1], high[k2].y),
				Vector3(high[k].x, heights[t + 1], high[k].y)]))
			outs.append(Vector3(side.x * rise, -wider, side.y * rise))
	for end: Array in [[1, plans.size() - 1, Vector3.UP], [2, 0, Vector3.DOWN]]:
		if caps & int(end[0]):
			var face := PackedVector3Array()
			for p in plans[end[1]]:
				face.append(Vector3(p.x, heights[end[1]], p.y))
			faces.append(face)
			outs.append(end[2])
	solid(faces, lip, worn, outs)


## An upright plate with the convex ground plan `outline` (x, z) and a round hole of radius `r` through it at `centre`; the hole's own
## wall is left to what is fitted in it.
func holed(outline: PackedVector2Array, centre: Vector2, r: float, y0: float, y1: float, sides := 32, lip := 0.008, worn := 1.0) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var corners := PackedFloat32Array()
	for p in outline:
		corners.append(fposmod((p - centre).angle(), TAU))
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var rim := PackedVector2Array([_reach(outline, centre, a0)])
		for j in outline.size():
			if corners[j] > a0 + 1e-4 and corners[j] < a1 - 1e-4:
				rim.append(outline[j])
		rim.append(_reach(outline, centre, a1))
		var face := PackedVector3Array()
		for p: Vector2 in [centre + Vector2.from_angle(a1) * r, centre + Vector2.from_angle(a0) * r]:
			face.append(Vector3(p.x, y1, p.y))
		for p in rim:
			face.append(Vector3(p.x, y1, p.y))
		faces.append(face)
		outs.append(Vector3.UP)
		for j in rim.size() - 1:
			var a := Vector3(rim[j].x, y1, rim[j].y)
			var b := Vector3(rim[j + 1].x, y1, rim[j + 1].y)
			faces.append(PackedVector3Array([a, b, b + Vector3.UP * (y0 - y1), a + Vector3.UP * (y0 - y1)]))
			outs.append((a + b) * 0.5 - Vector3(centre.x, y1, centre.y))
	solid(faces, lip, worn, outs)


# Where the ray at `angle` from `centre` leaves the convex `outline`.
static func _reach(outline: PackedVector2Array, centre: Vector2, angle: float) -> Vector2:
	var way := Vector2.from_angle(angle)
	for k in outline.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(centre, centre + way * 50.0, outline[k], outline[(k + 1) % outline.size()])
		if hit != null:
			return hit
	return centre


## An upright plate or block with the ground plan `outline` (x, z).
func prism(outline: PackedVector2Array, y0: float, y1: float, caps := 3, lip := 0.012, worn := 1.0) -> void:
	loft(outline, y0, outline, y1, caps, lip, worn)


## An upright plate or block like `prism`, whose ground plan `outline` (x, z) may have corners that turn inward.
func carve(outline: PackedVector2Array, y0: float, y1: float, caps := 3, lip := 0.012, worn := 1.0) -> void:
	var plan := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(plan):
		plan.reverse()
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for k in plan.size():
		var a := plan[k]
		var b := plan[(k + 1) % plan.size()]
		faces.append(PackedVector3Array([Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]))
		outs.append(Vector3(b.y - a.y, 0.0, a.x - b.x))
	for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(plan):
		for end: Array in [[1, y1, Vector3.UP], [2, y0, Vector3.DOWN]]:
			if caps & int(end[0]):
				var face := PackedVector3Array()
				for q in piece:
					face.append(Vector3(q.x, end[1], q.y))
				faces.append(face)
				outs.append(end[2])
	solid(faces, lip, worn, outs)


## A plate like `carve` with sloping ends: near the ones named by `ends` (1 top, 2 bottom, 3 both) its sides draw in by `side` metres
## over the last `rise` metres. The other end is left open.
func bevelled(outline: PackedVector2Array, y0: float, y1: float, side: float, rise: float, ends := 1, lip := 0.010, worn := 1.0) -> void:
	var plan := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(plan):
		plan.reverse()
	var small_plan := inset(plan, side)
	var rows: Array[Array] = []
	if ends & 2:
		rows.append([small_plan, y0])
	rows.append([plan, y0 + (rise if ends & 2 else 0.0)])
	rows.append([plan, y1 - (rise if ends & 1 else 0.0)])
	if ends & 1:
		rows.append([small_plan, y1])
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for r in rows.size() - 1:
		var low: PackedVector2Array = rows[r][0]
		var high: PackedVector2Array = rows[r + 1][0]
		var from: float = rows[r][1]
		var to: float = rows[r + 1][1]
		for k in plan.size():
			var j := (k + 1) % plan.size()
			faces.append(PackedVector3Array([Vector3(low[k].x, from, low[k].y), Vector3(low[j].x, from, low[j].y), Vector3(high[j].x, to, high[j].y), Vector3(high[k].x, to, high[k].y)]))
			var out := Vector2(plan[j].y - plan[k].y, plan[k].x - plan[j].x).normalized()
			var lean := (high[k] + high[j] - low[k] - low[j]).dot(out) * 0.5
			outs.append(Vector3(out.x * (to - from), -lean, out.y * (to - from)))
	for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(small_plan):
		for end: Array in [[1, y1, Vector3.UP], [2, y0, Vector3.DOWN]]:
			if ends & int(end[0]):
				var face := PackedVector3Array()
				for q in piece:
					face.append(Vector3(q.x, end[1], q.y))
				faces.append(face)
				outs.append(end[2])
	solid(faces, lip, worn, outs)


## A frame: the ring between ground plans `outer` and `inner` (as many corners each) from `y0` to `y1`.
func frame(outer: PackedVector2Array, inner: PackedVector2Array, y0: float, y1: float, caps := 3, lip := 0.010, worn := 1.0) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	var n := outer.size()
	for k in n:
		var k2 := (k + 1) % n
		var a := Vector3(outer[k].x, 0.0, outer[k].y)
		var b := Vector3(outer[k2].x, 0.0, outer[k2].y)
		var c := Vector3(inner[k2].x, 0.0, inner[k2].y)
		var d := Vector3(inner[k].x, 0.0, inner[k].y)
		var hi := Vector3.UP * y1
		var lo := Vector3.UP * y0
		if caps & 1:
			faces.append(PackedVector3Array([a + hi, b + hi, c + hi, d + hi]))
			outs.append(Vector3.UP)
		if caps & 2:
			faces.append(PackedVector3Array([a + lo, b + lo, c + lo, d + lo]))
			outs.append(Vector3.DOWN)
		faces.append(PackedVector3Array([a + lo, b + lo, b + hi, a + hi]))
		outs.append((a + b) * 0.5 - (c + d) * 0.5)
		faces.append(PackedVector3Array([d + lo, c + lo, c + hi, d + hi]))
		outs.append((c + d) * 0.5 - (a + b) * 0.5)
	solid(faces, lip, worn, outs)


# --- round parts ---

static func sides_for(radius: float) -> int:
	return clampi(roundi(TAU * radius / ROUND_STEP), FEWEST_SIDES, MOST_SIDES)


## A shape spun about y: `profile` holds radius and height, from the middle of the bottom outward and up to the middle of the
## top (inside walls go on down again). Corners sharper than `edge` degrees keep their edge, rounded over `lip`.
func spin(profile: PackedVector2Array, lip := 0.008, worn := 1.0, sides := 0, from := 0.0, sweep := TAU, edge := EDGE_DEGREES) -> void:
	_new_shift()
	var widest := 0.0
	for p in profile:
		widest = maxf(widest, p.x)
	var n := sides if sides > 0 else maxi(3, roundi(sides_for(widest) * sweep / TAU))
	var bands := profile.size() - 1
	var normals: Array[Vector2] = []
	for i in bands:
		var d := (profile[i + 1] - profile[i]).normalized()
		normals.append(Vector2(d.y, -d.x))
	var at_corner: Array[Vector2] = []
	var sharp: Array[bool] = []
	for i in profile.size():
		if i == 0 or i == bands:
			at_corner.append(normals[mini(i, bands - 1)])
			sharp.append(false)
			continue
		at_corner.append((normals[i - 1] + normals[i]).normalized())
		sharp.append(normals[i - 1].dot(normals[i]) < cos(deg_to_rad(edge)))
	var rows: Array[Array] = []
	var run := 0.0
	for i in bands:
		var a := profile[i]
		var b := profile[i + 1]
		var length := a.distance_to(b)
		if i == 0 or sharp[i]:
			rows = []
			rows.append([a, at_corner[i], run])
		if sharp[i]:
			var inset := minf(lip, length * 0.3)
			rows.append([a.move_toward(b, inset), normals[i], run + inset])
		if i + 1 == bands or sharp[i + 1]:
			if sharp[i + 1]:
				var inset := minf(lip, length * 0.3)
				rows.append([b.move_toward(a, inset), normals[i], run + length - inset])
			rows.append([b, at_corner[i + 1], run + length])
			_strip(rows, n, from, sweep, widest)
		else:
			rows.append([b, at_corner[i + 1], run + length])
		run += length
	for i in range(1, bands):
		# convex when the profile turns left on its way up the outside
		if not sharp[i] or (profile[i] - profile[i - 1]).cross(profile[i + 1] - profile[i]) < 0.0 or profile[i].x < 0.004:
			continue
		for k in n:
			var a0 := from + sweep * k / n
			var a1 := from + sweep * (k + 1) / n
			var am := (a0 + a1) * 0.5
			var r := profile[i].x
			_edge(Vector3(sin(a0) * r, profile[i].y, cos(a0) * r), Vector3(sin(a1) * r, profile[i].y, cos(a1) * r),
				Vector3(sin(am) * at_corner[i].x, at_corner[i].y, cos(am) * at_corner[i].x), clampf(r * 0.3, 0.005, EDGE_REACH), worn)


# One run of rows ([radius and height, normal, metres along the profile]) all the way round, as one patch.
func _strip(rows: Array[Array], n: int, from: float, sweep: float, widest: float) -> void:
	_patch()
	var level := 0.0
	var mean := 0.0
	for row in rows:
		level += absf((row[1] as Vector2).y) / rows.size()
		mean += (row[0] as Vector2).x / rows.size()
	var lying := level > 0.9
	var first := _body.verts.size()
	for row in rows:
		var p: Vector2 = row[0]
		var out: Vector2 = row[1]
		for k in n + 1:
			var a := from + sweep * k / n
			var dir := Vector3(sin(a), 0.0, cos(a))
			var spot := dir * p.x + Vector3.UP * p.y
			var uv := Vector2(spot.x, spot.z) if lying else Vector2(a * (widest if mean < widest * 0.6 else mean), -float(row[2]))
			_corner(spot, dir * out.x + Vector3.UP * out.y, (Vector2(uv.y, uv.x) if turned else uv) + _shift, uv)
	for j in rows.size() - 1:
		for k in n:
			var a := first + j * (n + 1) + k
			var b := a + n + 1
			var out: Vector2 = (rows[j][1] as Vector2) + (rows[j + 1][1] as Vector2)
			var am := from + sweep * (k + 0.5) / n
			_quad(a, a + 1, b + 1, b, Vector3(sin(am) * out.x, out.y, cos(am) * out.x))


## A round bar, drum or flange `high` tall standing on `at` along `axis`, with chamfered rims; `caps` 1 closes its far end,
## 2 the near one, 3 both.
func drum(at: Vector3, axis: Vector3, radius: float, high: float, chamfer := 0.003, worn := 1.0, sides := 0, caps := 1) -> void:
	_new_shift()
	var c := minf(chamfer, minf(radius, high) * 0.4)
	var n := sides if sides > 0 else sides_for(radius)
	push(Transform3D(facing(axis), at))
	var rows: Array[Array] = [[Vector2(radius - c, 0.0), Vector2(0.6, -0.8), 0.0], [Vector2(radius, c), Vector2(1.0, 0.0), c * 1.4], [Vector2(radius, high - c), Vector2(1.0, 0.0), high - c],
		[Vector2(radius - c, high), Vector2(0.6, 0.8), high + c]]
	_strip(rows, n, 0.0, TAU, radius)
	for end: Array in [[1, high, 1.0], [2, 0.0, -1.0]]:
		if caps & int(end[0]):
			var up := Vector2(0.0, end[2])
			var cap: Array[Array] = [[Vector2(radius - c, end[1]), up, 0.0], [Vector2(0.0, end[1]), up, radius]]
			_strip(cap, n, 0.0, TAU, radius)
	for y: float in [c * 0.5, high - c * 0.5]:
		for k in n:
			var a0 := TAU * k / n
			var a1 := TAU * (k + 1) / n
			_edge(Vector3(sin(a0) * radius, y, cos(a0) * radius), Vector3(sin(a1) * radius, y, cos(a1) * radius), Vector3(sin((a0 + a1) * 0.5), signf(y - high * 0.5), cos((a0 + a1) * 0.5)),
				clampf(radius * 0.3, 0.005, EDGE_REACH), worn)
	pop()


## A six-sided nut or union, `high` long, standing on `at` along `axis`.
func nut(at: Vector3, axis: Vector3, r: float, high: float) -> void:
	var alone := _open_small < 0
	small()
	push(Transform3D(facing(axis) * Basis(Vector3.UP, _rng.randf() * TAU), at))
	var c := minf(high, r) * 0.14
	_ring(6, Vector2(r * 0.88, 0.0), Vector2(r, c), Vector2(0.45, -0.89), Vector2(0.72, -0.69), true)
	_ring(6, Vector2(r, c), Vector2(r, high - c), Vector2(1.0, 0.0), Vector2(1.0, 0.0), true)
	_ring(6, Vector2(r, high - c), Vector2(r * 0.88, high), Vector2(0.72, 0.69), Vector2(0.45, 0.89), true)
	_ring(6, Vector2(r * 0.88, high), Vector2(0.0, high), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	pop()
	if alone:
		end_small()


## Something soft lying over the rectangle `low`..`high` (x, z), such as paste, soil or snow: `height` gives its height at a spot
## (x, z), and `cols` by `rows` pieces follow that.
func field(low: Vector2, high: Vector2, cols: int, rows: int, height: Callable) -> void:
	const NEAR := 0.002
	_new_shift()
	_patch()
	var first := _body.verts.size()
	var step := (high - low) / Vector2(cols, rows)
	for j in rows + 1:
		for k in cols + 1:
			var p := low + step * Vector2(k, j)
			var y: float = height.call(p)
			var along: float = height.call(p + Vector2(NEAR, 0.0))
			var across: float = height.call(p + Vector2(0.0, NEAR))
			var at := Vector3(p.x, y, p.y)
			var uv := _uv(at, Vector3.RIGHT, Vector3.BACK)
			_corner(at, Vector3(y - along, NEAR, y - across), uv + _shift, uv)
	for j in rows:
		for k in cols:
			var a := first + j * (cols + 1) + k
			_quad(a, a + 1, a + cols + 2, a + cols + 1, Vector3.UP)


## A leaf, for a body of kind "plant": `rows` run from its stalk to its tip, each from its left edge to its right. Its colour goes from
## `stalk` to `tip`, their alpha how open to the sky each end is. `veins` says how plainly its veins show and `through` how much light
## comes through it, both 0..1; how smooth it is comes from `use`.
func leaf(rows: Array[PackedVector3Array], stalk: Color, tip: Color, veins := 0.6, through := 0.5) -> void:
	_patch()
	var wide := rows[0].size()
	var first := _body.verts.size()
	_wear = veins
	_glow = through * MachineSkins.GLOW_MOST
	for j in rows.size():
		var along := float(j) / (rows.size() - 1)
		_tone = stalk.lerp(tip, along)
		_dust = _tone.a
		for k in wide:
			var on := rows[mini(j + 1, rows.size() - 1)][k] - rows[maxi(j - 1, 0)][k]
			var aside := rows[j][mini(k + 1, wide - 1)] - rows[j][maxi(k - 1, 0)]
			_corner(rows[j][k], on.cross(aside), Vector2(2.0 * k / (wide - 1) - 1.0, along), Vector2.ZERO)
	for j in rows.size() - 1:
		for k in wide - 1:
			var a := first + j * wide + k
			_quad(a, a + 1, a + wide + 1, a + wide, place.basis.inverse() * _body.normals[a])


## A round pool of liquid, for a body of kind "water": its middle at `at`, `radius` metres to the wall round it, which stands `wall`
## metres over it and shows in its mirror. The colour set by `use` is the liquid's own.
func pool(at: Vector3, radius: float, wall: float) -> void:
	var sides := sides_for(radius)
	_wear = wall
	_gloss = radius / BakedMachines.POOL_MOST
	_patch()
	var first := _corner(at, Vector3.UP, Vector2.ZERO, Vector2.ZERO)
	for k in sides + 1:
		var way := Vector2.from_angle(TAU * k / sides)
		_corner(at + Vector3(way.x, 0.0, way.y) * radius, Vector3.UP, way, way)
	for k in sides:
		_tri(first, first + 1 + k, first + 2 + k, Vector3.UP)


## A ball squashed to `half` (metres from its middle along each axis).
func ball(at: Vector3, half: Vector3, sides := 0, rows := 0) -> void:
	_new_shift()
	_patch()
	var n := sides if sides > 0 else sides_for(maxf(half.x, half.z))
	var m := rows if rows > 0 else maxi(4, n / 2)
	var r := maxf(half.x, half.z)
	var first := _body.verts.size()
	for j in m + 1:
		var b := PI * j / m - PI * 0.5
		for k in n + 1:
			var a := TAU * k / n
			var dir := Vector3(sin(a) * cos(b), sin(b), cos(a) * cos(b))
			_corner(at + dir * half, (dir / half).normalized(), Vector2(a, -b) * r + _shift, Vector2(a, b) * r)
	for j in m:
		for k in n:
			var a := first + j * (n + 1) + k
			var out := _body.normals[a] + _body.normals[a + n + 2]
			_quad(a, a + 1, a + n + 2, a + n + 1, place.basis.inverse() * out)


## A pipe, cable, hose or bead along `path`; every other ring swells by `ripple`. `laps` repeats of the skin go round it (0:
## the skin at its real size). `closed` joins its ends.
func tube(path: PackedVector3Array, radius: float, sides := 0, ripple := 0.0, laps := 0, closed := false, capped := true) -> void:
	_new_shift()
	_patch()
	var n := sides if sides > 0 else clampi(roundi(TAU * radius / 0.012), 6, 24)
	var last := path.size() - 1
	var side := Vector3.ZERO
	var run := 0.0
	var first := _body.verts.size()
	var tile := MachineSkins.TILE[_skin]
	var stretch := laps * tile / (TAU * radius) if laps > 0 else 1.0
	for k in path.size():
		var before := path[k - 1] if k > 0 else (path[last - 1] if closed else path[0])
		var after := path[k + 1] if k < last else (path[1] if closed else path[last])
		var dir := (after - before).normalized()
		if side == Vector3.ZERO:
			side = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
		side = (side - dir * side.dot(dir)).normalized()
		var up := dir.cross(side)
		if k > 0:
			run += path[k].distance_to(path[k - 1])
		var r := radius * (1.0 + (ripple if k % 2 == 1 else 0.0))
		for j in n + 1:
			var a := TAU * j / n
			var normal := side * cos(a) + up * sin(a)
			_corner(path[k] + normal * r, normal, Vector2(a * radius, run) * stretch + (Vector2.ZERO if laps > 0 else _shift), Vector2(a * radius, run))
	var turn := place.basis.inverse()
	for k in last:
		for j in n:
			var a := first + k * (n + 1) + j
			var b := a + n + 1
			_quad(a, a + 1, b + 1, b, turn * (_body.normals[a] + _body.normals[b + 1]))
	if closed or not capped:
		return
	for end: int in [0, last]:
		var out := (path[end] - path[1 if end == 0 else last - 1]).normalized()
		_patch()
		var ring := PackedInt32Array()
		for j in n:
			var from := first + end * (n + 1) + j
			var spot := turn * (_body.verts[from] - place.origin)
			var a := TAU * j / n
			ring.append(_corner(spot, out, Vector2.from_angle(a) * radius + _shift, Vector2.from_angle(a) * radius))
		for j in range(1, n - 1):
			_tri(ring[0], ring[j], ring[j + 1], out)


# --- fixings ---

## What bolts a machine's corner to the floor round `at` (x, z): two stepped plates in the tone `foot`, the lower one `r` metres to
## its corners, under a nut and the end of its bolt in `metal`.
func anchor(at: Vector2, r: float, foot: Color, metal: Color) -> void:
	var turn := at.angle() + PI / 8.0
	var u := r / 0.099
	var ring := func(wide: float) -> PackedVector2Array:
		var out := ngon(8, wide * u, turn)
		for k in 8:
			out[k] += at
		return out
	var up := func(y: float) -> Vector3: return Vector3(at.x, y * u, at.y)
	use(MachineSkins.Stuff.PAINT, foot, 0.62, 0.42)
	clean(0.7)
	tiers([ring.call(0.098), ring.call(0.099), ring.call(0.095)], [0.0, 0.040 * u, 0.046 * u], 1, 0.004, 0.0)
	tiers([ring.call(0.081), ring.call(0.081), ring.call(0.075)], [0.044 * u, 0.068 * u, 0.074 * u], 1, 0.004, 0.0)
	var rim: PackedVector2Array = ring.call(0.099)
	for k in 8:
		var a := rim[k]
		var b := rim[(k + 1) % 8]
		scuff(Vector3(a.x, 0.041 * u, a.y), Vector3(b.x, 0.041 * u, b.y), Vector3(a.x + b.x - at.x * 2.0, r * 1.2, a.y + b.y - at.y * 2.0).normalized(), 0.75, 0.007)
	use(MachineSkins.Stuff.BRUSHED, metal, 0.20, 0.42)
	clean(0.5)
	drum(up.call(0.073), Vector3.UP, 0.056 * u, 0.007 * u, 0.002, 0.5, 20)
	nut(up.call(0.080), Vector3.UP, 0.049 * u, 0.040 * u)
	drum(up.call(0.119), Vector3.UP, 0.0235 * u, 0.027 * u, 0.005, 0.6, 16)
	stain(up.call(0.078), 0.075 * u, 0.70)
	stain(up.call(0.040), 0.120 * u, 0.75)


## A hexagon bolt head of radius `r` on its washer; `weeps` is how much rust it lets into what it sits on.
func bolt(at: Vector3, axis: Vector3, r: float, weeps := 1.0) -> void:
	var alone := _open_small < 0
	small()
	push(Transform3D(facing(axis) * Basis(Vector3.UP, _rng.randf() * TAU), at))
	_ring(12, Vector2(1.52 * r, 0.0), Vector2(1.46 * r, 0.20 * r), Vector2(0.9, 0.44), Vector2(0.6, 0.8))
	_ring(12, Vector2(1.46 * r, 0.20 * r), Vector2(0.80 * r, 0.21 * r), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	_ring(6, Vector2(r, 0.19 * r), Vector2(r, 0.84 * r), Vector2(1.0, 0.0), Vector2(1.0, 0.0), true)
	_ring(6, Vector2(r, 0.84 * r), Vector2(0.86 * r, r), Vector2(0.72, 0.69), Vector2(0.45, 0.89), true)
	_ring(6, Vector2(0.86 * r, r), Vector2(0.0, 1.01 * r), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	pop()
	if alone:
		end_small()
	_weep(at, axis, r, weeps)


func _weep(at: Vector3, axis: Vector3, r: float, weeps: float) -> void:
	if weeps <= 0.0:
		return
	stain(at, r * _rng.randf_range(2.4, 4.2), weeps * _rng.randf_range(0.45, 0.95))
	if absf((place.basis * axis).normalized().y) < 0.5:
		drip(at, at, _rng.randf_range(4.0, 11.0) * r, r * 1.15, weeps * _rng.randf_range(0.25, 0.75))


## A domed rivet of radius `r`, in the ring of grime that gathers round it.
func rivet(at: Vector3, axis: Vector3, r: float) -> void:
	var alone := _open_small < 0
	small()
	push(Transform3D(facing(axis), at))
	var tone := _tone
	_tone = _tone * Color(0.42, 0.38, 0.34)
	_ring(9, Vector2(1.42 * r, 0.0006), Vector2(0.96 * r, 0.0010), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	_tone = tone
	_ring(9, Vector2(r, 0.0), Vector2(0.76 * r, 0.44 * r), Vector2(1.0, 0.2), Vector2(0.62, 0.78))
	_ring(9, Vector2(0.76 * r, 0.44 * r), Vector2(0.0, 0.62 * r), Vector2(0.62, 0.78), Vector2(0.0, 1.0))
	pop()
	if alone:
		end_small()


## A socket-head screw in its cup washer, for thin panels.
func screw(at: Vector3, axis: Vector3, r: float, weeps := 0.5) -> void:
	var alone := _open_small < 0
	small()
	push(Transform3D(facing(axis), at))
	_ring(10, Vector2(1.46 * r, 0.0), Vector2(1.30 * r, 0.24 * r), Vector2(0.8, 0.6), Vector2(0.3, 0.95))
	_ring(10, Vector2(1.30 * r, 0.24 * r), Vector2(1.0 * r, 0.20 * r), Vector2(-0.1, 1.0), Vector2(-0.2, 0.98))
	_ring(10, Vector2(1.0 * r, 0.20 * r), Vector2(0.90 * r, 0.60 * r), Vector2(1.0, 0.1), Vector2(0.6, 0.8))
	_ring(10, Vector2(0.90 * r, 0.60 * r), Vector2(0.52 * r, 0.62 * r), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	_ring(6, Vector2(0.52 * r, 0.62 * r), Vector2(0.50 * r, 0.16 * r), Vector2(-1.0, 0.1), Vector2(-1.0, 0.1), true)
	_ring(6, Vector2(0.50 * r, 0.16 * r), Vector2(0.0, 0.14 * r), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	pop()
	if alone:
		end_small()
	_weep(at, axis, r, weeps)


## A screw let into a thin panel, flush with it: a pale rim `r` metres wide, the dark line round its head and the socket in it.
func sunk_screw(at: Vector3, axis: Vector3, r := 0.019, weeps := 0.45) -> void:
	var keep := [_skin, _tone, _wear, _gloss, _glow, _dust]
	var alone := _open_small < 0
	small()
	push(Transform3D(facing(axis), at))
	use(MachineSkins.Stuff.BRUSHED, Color("bdbab2"), 0.15, 0.44)
	_dust = 0.35
	_ring(10, Vector2(r, 0.0), Vector2(0.95 * r, 0.12 * r), Vector2(0.9, 0.4), Vector2(0.4, 0.9))
	_ring(10, Vector2(0.95 * r, 0.12 * r), Vector2(0.68 * r, 0.12 * r), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	_ring(10, Vector2(0.58 * r, 0.12 * r), Vector2(0.0, 0.12 * r), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	use(MachineSkins.Stuff.PAINT, Color("2a2723"), 0.0, 0.35)
	_dust = 0.35
	_ring(10, Vector2(0.70 * r, 0.121 * r), Vector2(0.56 * r, 0.121 * r), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	_ring(6, Vector2(0.30 * r, 0.135 * r), Vector2(0.0, 0.135 * r), Vector2(0.0, 1.0), Vector2(0.0, 1.0))
	pop()
	if alone:
		end_small()
	_skin = keep[0]
	_tone = keep[1]
	_wear = keep[2]
	_gloss = keep[3]
	_glow = keep[4]
	_dust = keep[5]
	_weep(at, axis, r * 0.8, weeps)


# A band round y from `low` to `high` (radius, height), shaded from normal `at_low` to `at_high`; `flat` gives each side its
# own facet. A band that ends on the axis closes in a fan.
func _ring(n: int, low: Vector2, high: Vector2, at_low: Vector2, at_high: Vector2, flat := false) -> void:
	var fan := high.x < 1e-6
	var way := at_low + at_high
	var ids := PackedInt32Array()
	for k in n if flat else n + 1:
		for q in 2:
			var a := TAU * k / n
			var am := TAU * (k + 0.5) / n if flat else a
			var p := low if q == 0 else high
			var out := (at_low if q == 0 else at_high).normalized()
			ids.append(_corner(Vector3(sin(a) * p.x, p.y, cos(a) * p.x), Vector3(sin(am) * out.x, out.y, cos(am) * out.x), Vector2(a * low.x, p.y - p.x), Vector2.ZERO))
			if flat:
				a = TAU * (k + 1) / n
				ids.append(_corner(Vector3(sin(a) * p.x, p.y, cos(a) * p.x), Vector3(sin(am) * out.x, out.y, cos(am) * out.x), Vector2(a * low.x, p.y - p.x), Vector2.ZERO))
	for k in n:
		var am := TAU * (k + 0.5) / n
		var out := Vector3(sin(am) * way.x, way.y, cos(am) * way.x)
		var j := k * 4 if flat else k * 2
		var one := ids[j + 1] if flat else ids[j + 2]
		var two := ids[j + 3]
		var three := ids[j + 2] if flat else ids[j + 1]
		_tri(ids[j], one, two, out)
		if not fan:
			_tri(ids[j], two, three, out)


## A weld bead along `path`, laid by hand: one overlapping lump after another.
func weld(path: PackedVector3Array, radius: float, sides := 6) -> void:
	var length := 0.0
	for k in range(1, path.size()):
		length += path[k].distance_to(path[k - 1])
	var lumps := maxi(1, roundi(length / (radius * 1.12)))
	var fine := resample(path, length / (lumps * 3))
	_new_shift()
	_patch()
	var first := _body.verts.size()
	var last := fine.size() - 1
	var run := 0.0
	var side := Vector3.ZERO
	var big := 1.0
	for k in fine.size():
		var dir := (fine[mini(k + 1, last)] - fine[maxi(k - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
		side = (side - dir * side.dot(dir)).normalized()
		var up := dir.cross(side)
		if k > 0:
			run += fine[k].distance_to(fine[k - 1])
		if k % 3 == 0:
			big = _rng.randf_range(0.88, 1.14)
		var swell: float = [0.80, 1.0, 0.99][k % 3] * big * (0.6 if k == 0 or k == last else 1.0)
		var lean: float = [-0.75, -0.15, 0.50][k % 3]
		var slip := (side * _rng.randf_range(-0.10, 0.10) + up * _rng.randf_range(-0.10, 0.10)) * radius
		for j in sides + 1:
			var a := TAU * j / sides
			var normal := side * cos(a) + up * sin(a)
			_corner(fine[k] + slip + normal * radius * swell, (normal + dir * lean).normalized(), Vector2(a * radius, run) + _shift, Vector2(a * radius, run))
	var turn := place.basis.inverse()
	for k in last:
		for j in sides:
			var a := first + k * (sides + 1) + j
			var b := a + sides + 1
			_quad(a, a + 1, b + 1, b, turn * (_body.normals[a] + _body.normals[b + 1]))


## A wire guard over a round opening of radius `reach` at `at`: `rings` rings and `spokes` spokes of wire `wire` metres thick.
func guard(at: Vector3, axis: Vector3, reach: float, rings: int, spokes: int, wire := 0.0016, dish := 0.0) -> void:
	small()
	push(Transform3D(facing(axis), at))
	for k in rings:
		var r := reach * (k + 1.0) / rings
		var lift := dish * (1.0 - pow(r / reach, 2.0))
		var path := PackedVector3Array()
		var n := clampi(roundi(TAU * r / 0.022), 10, 36)
		for j in n + 1:
			path.append(Vector3(sin(TAU * j / n) * r, lift, cos(TAU * j / n) * r))
		tube(path, wire, 4, 0.0, 0, true)
	for k in spokes:
		var a := TAU * k / spokes
		var path := PackedVector3Array()
		for j in 5:
			var r := reach * j / 4.0
			path.append(Vector3(sin(a) * r, dish * (1.0 - pow(r / reach, 2.0)) - wire * 1.6, cos(a) * r))
		tube(path, wire * 1.2, 4, 0.0, 0, false, false)
	pop()
	end_small()


## A fan that turns about the place's own y axis, `speed` times as fast as the game turns a fan, in a set of its own called
## `name` (`resume` afterwards): `blades` twisted blades from `hub` to `reach` metres out, their middle at height `y`, round a
## hub whose nose stands `nose` metres proud.
func rotor(name: String, y: float, hub: float, reach: float, blades: int, nose: float, speed: float) -> void:
	const STOPS := 5
	body(name, Transform3D(place.basis.orthonormalized(), place * Vector3(0.0, y, 0.0)), {MachineModels.SPIN_META: speed})
	var deep := hub * 0.64
	spin(PackedVector2Array([Vector2(hub, y - deep), Vector2(hub, y + deep * 0.72), Vector2(hub * 0.88, y + deep), Vector2(hub * 0.48, y + deep + nose * 0.68), Vector2(hub * 0.2, y + deep + nose * 0.97),
		Vector2(0.0, y + deep + nose)]), 0.004, 0.6, 14)
	for k in blades:
		var faces: Array[PackedVector3Array] = []
		var outs := PackedVector3Array()
		var lead := PackedVector3Array()
		var trail := PackedVector3Array()
		for j in STOPS:
			var t := float(j) / (STOPS - 1)
			var r := lerpf(hub * 0.92, reach, t)
			var mid := TAU * k / blades + 0.42 * t * t
			var half := lerpf(0.16, 0.31, t) * reach / r
			var lift := reach * lerpf(0.150, 0.105, t)
			lead.append(Vector3(sin(mid + half) * r, y + lift, cos(mid + half) * r))
			trail.append(Vector3(sin(mid - half) * r, y - lift, cos(mid - half) * r))
		for j in STOPS - 1:
			faces.append(PackedVector3Array([lead[j], lead[j + 1], trail[j + 1], trail[j]]))
			outs.append(Vector3.UP)
			faces.append(PackedVector3Array([lead[j], lead[j + 1], lead[j + 1] + Vector3.DOWN * 0.004, lead[j] + Vector3.DOWN * 0.004]))
			outs.append((lead[j] - trail[j]) * Vector3(1.0, 0.0, 1.0))
		solid(faces, 0.003, 0.7, outs)


## A fan of broad plain blades that turns as `rotor` does: from its hub, `hub.x` metres to its side and standing from the height
## `hub.y` to `hub.z`, out to `reach`, their middle at height `y`. `root` and `tip` say how wide a blade is at its ends and how far it
## falls across that width; it is `thick` metres through.
func paddles(name: String, y: float, hub: Vector3, reach: float, blades: int, root: Vector2, tip: Vector2, thick: float, speed: float) -> void:
	const ALONG := 5
	const ACROSS := 3
	body(name, Transform3D(place.basis.orthonormalized(), place * Vector3(0.0, y, 0.0)), {MachineModels.SPIN_META: speed})
	var kept := soft
	soft = 30.0
	spin(PackedVector2Array([Vector2(hub.x, hub.y), Vector2(hub.x, hub.z - hub.x * 0.20), Vector2(hub.x * 0.95, hub.z - hub.x * 0.07), Vector2(hub.x * 0.80, hub.z), Vector2(0.0, hub.z)]), 0.004, 0.6)
	for k in blades:
		push(Transform3D(Basis(Vector3.UP, TAU * k / blades), Vector3.ZERO))
		var top: Array[PackedVector3Array] = []
		for j in ALONG:
			var t := float(j) / (ALONG - 1)
			var row := PackedVector3Array()
			for i in ACROSS:
				var s := float(i) / (ACROSS - 1) - 0.5
				var x := s * lerpf(root.x, tip.x, t)
				var z := lerpf(hub.x * 0.92, reach, t)
				if j == ALONG - 1:
					z = sqrt(reach * reach - x * x)
				row.append(Vector3(x, y + s * lerpf(root.y, tip.y, t) + (0.25 - s * s) * tip.x * 0.22, z))
			top.append(row)
		var faces: Array[PackedVector3Array] = []
		var outs := PackedVector3Array()
		var down := Vector3.DOWN * thick
		for j in ALONG - 1:
			for i in ACROSS - 1:
				var a := PackedVector3Array([top[j][i], top[j][i + 1], top[j + 1][i + 1], top[j + 1][i]])
				faces.append(a)
				outs.append(Vector3.UP)
				faces.append(PackedVector3Array([a[0] + down, a[1] + down, a[2] + down, a[3] + down]))
				outs.append(Vector3.DOWN)
			for i: int in [0, ACROSS - 1]:
				faces.append(PackedVector3Array([top[j][i], top[j + 1][i], top[j + 1][i] + down, top[j][i] + down]))
				outs.append(Vector3.RIGHT * (i - 1))
		for i in ACROSS - 1:
			var end := top[ALONG - 1]
			faces.append(PackedVector3Array([end[i], end[i + 1], end[i + 1] + down, end[i] + down]))
			outs.append(Vector3.BACK)
		solid(faces, thick * 0.3, 0.8, outs)
		pop()
	soft = kept


## A long weld where two faces meet: a ridge of bead `half` metres to each side of `path` that stands out along `outs` (a way for
## each corner of the path, or one for all of it), `proud` times as high as it is half wide. `closed` joins its ends: the path then
## ends where it began. `metal` darkens it; when it was `painted` over, that is the paint's colour.
func bead(path: PackedVector3Array, outs: PackedVector3Array, half: float, proud := 0.75, closed := false, metal := Color.WHITE, painted := false) -> void:
	const ACROSS: Array[float] = [-1.62, -0.84, 0.0, 0.84, 1.62]
	var keep := [_skin, _tone, _wear, _gloss, _glow, _dust]
	use(MachineSkins.Stuff.WELD, metal, 0.0 if painted else 0.3)
	_dust = 0.7
	_new_shift()
	_patch()
	var tile := MachineSkins.TILE[_skin]
	var last := path.size() - 1
	var first := _body.verts.size()
	var run := 0.0
	var start := Vector2.ZERO
	for k in path.size():
		var before := path[k - 1] if k > 0 else (path[last - 1] if closed else path[0])
		var after := path[k + 1] if k < last else (path[1] if closed else path[last])
		var dir := (after - before).normalized()
		var out := outs[mini(k, outs.size() - 1)]
		out = (out - dir * out.dot(dir)).normalized()
		var side := dir.cross(out)
		var wobble := Vector2(_rng.randf_range(0.90, 1.12), _rng.randf_range(-0.09, 0.09)) * half
		if k == 0:
			start = wobble
		elif closed and k == last:
			wobble = start
		if k > 0:
			run += path[k].distance_to(path[k - 1])
		for j in ACROSS.size():
			var a := ACROSS[j]
			_corner(path[k] + side * (sin(a) * wobble.x + wobble.y) + out * cos(a) * wobble.x * proud, side * sin(a) * proud + out * cos(a),
				Vector2(tile * j / (ACROSS.size() - 1.0), run + _shift.y), Vector2(half * (j - 2.0), run))
	var turn := place.basis.inverse()
	for k in last:
		for j in ACROSS.size() - 1:
			var a := first + k * ACROSS.size() + j
			var b := a + ACROSS.size()
			_quad(a, a + 1, b + 1, b, turn * (_body.normals[a] + _body.normals[b + 1]))
	_skin = keep[0]
	_tone = keep[1]
	_wear = keep[2]
	_gloss = keep[3]
	_glow = keep[4]
	_dust = keep[5]


## A flat band `wide` metres across and `thick` metres through that lies on `path`; `along` is the way its width runs, `above` a place
## on its outer side.
func strap(path: PackedVector3Array, along: Vector3, wide: float, thick: float, above: Vector3) -> void:
	var alone := _open_small < 0
	small()
	var last := path.size() - 1
	var across := along.normalized() * wide * 0.5
	var ids: Array[PackedInt32Array] = []
	var run := 0.0
	var ways := PackedVector3Array()
	for k in path.size():
		var dir := (path[mini(k + 1, last)] - path[maxi(k - 1, 0)]).normalized()
		var out := along.normalized().cross(dir)
		if ways.is_empty():
			out *= signf(out.dot(above - path[k]) + 1e-9)
		elif out.dot(ways[k - 1]) < 0.0:
			out = -out
		ways.append(out)
		if k > 0:
			run += path[k].distance_to(path[k - 1])
		var row := PackedInt32Array()
		for s: float in [-1.0, 1.0]:
			row.append(_corner(path[k] + out * thick + across * s, out, Vector2(wide * 0.5 * s, run), Vector2.ZERO))
		for s: float in [-1.0, 1.0]:
			row.append(_corner(path[k] + out * thick + across * s, along * s, Vector2(thick, run), Vector2.ZERO))
			row.append(_corner(path[k] + across * s, along * s, Vector2(0.0, run), Vector2.ZERO))
		ids.append(row)
	for k in last:
		var a := ids[k]
		var b := ids[k + 1]
		_quad(a[0], a[1], b[1], b[0], ways[k] + ways[k + 1])
		_quad(a[2], a[3], b[3], b[2], -along)
		_quad(a[4], a[5], b[5], b[4], along)
	if alone:
		end_small()


## The dome of a signal lamp, `half` metres from its middle at `at` along each axis: lit glass in a set of its own called `name`, which
## the game blinks (`kind` "status") or leaves on ("lamp"), over dark glass that shows while it is out. Goes back to "body".
func signal_lamp(name: String, kind: String, at: Vector3, half: Vector3) -> void:
	use(MachineSkins.Stuff.RUBBER, Color("12351c"), 0.0, 0.95)
	_dust = 0.2
	ball(at, half * 0.90, 12, 6)
	body(name, Transform3D.IDENTITY, {}, kind)
	ball(at, half, 16, 8)
	resume("body")


## What only shows where the ground falls away: a ground screw `r` metres thick under each of `spots` (x, z), `deep` metres down, its
## collar under whatever stands on it.
func piles(spots: PackedVector2Array, r: float, deep: float) -> void:
	body("under")
	detail(0.4)
	for p in spots:
		use(MachineSkins.Stuff.STEEL, Color("e6e3dc"), 0.7)
		drum(Vector3(p.x, -deep, p.y), Vector3.UP, r, deep + 0.01, 0.003, 0.6, 12, 0)
		use(MachineSkins.Stuff.PAINT, Color("4b4d50"), 0.5)
		drum(Vector3(p.x, -r * 2.4, p.y), Vector3.UP, r * 1.45, r * 2.4 + 0.004, 0.003, 0.9, 14, 2)
	resume("body")
	detail(1.0)


## Where mark `id` lies on its sheet, and which skin that sheet is.
static func cell_of(id: String) -> Rect2i:
	return Marks.CELLS[id] if Marks.CELLS.has(id) else Marks.CELLS_B[id]


static func sheet_of(id: String) -> MachineSkins.Stuff:
	return MachineSkins.Stuff.MARKS if Marks.CELLS.has(id) else MachineSkins.Stuff.MARKS_B


## The printed or engraved mark `id` (marks.gd), `wide` metres across, centred on `at` and seen along `axis` with `up` above;
## `round` cuts it to a disc, `corner` rounds its corners by so many metres.
func mark(id: String, at: Vector3, axis: Vector3, wide: float, up := Vector3.UP, dust := 1.0, round := false, corner := 0.0, tint := Color.WHITE) -> void:
	var cell := cell_of(id)
	var out := axis.normalized()
	var right := up.cross(out).normalized()
	var over := out.cross(right)
	var half := Vector2(wide, wide * cell.size.y / cell.size.x) * 0.5
	var keep := [_skin, _tone, _dust, _glow, _wear, _gloss, turned]
	turned = false
	use(sheet_of(id), tint, 0.4, 0.5)
	_dust = dust
	_patch()
	var ids := PackedInt32Array()
	var spots := PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	if round:
		spots.clear()
		for k in 24:
			spots.append(Vector2.from_angle(TAU * k / 24.0) * 0.97)
	elif corner > 0.0:
		spots.clear()
		for p in rounded(half * 2.0, corner):
			spots.append(p / half)
	for q in spots:
		var uv := (Vector2(cell.position) + (Vector2(q.x, -q.y) * 0.5 + Vector2(0.5, 0.5)) * Vector2(cell.size)) / Marks.SIDE
		ids.append(_corner(at + right * q.x * half.x + over * q.y * half.y, out, uv, Vector2(q.x * half.x, -q.y * half.y)))
	for k in range(1, ids.size() - 1):
		_tri(ids[0], ids[k], ids[k + 1], out)
	_skin = keep[0]
	_tone = keep[1]
	_dust = keep[2]
	_glow = keep[3]
	_wear = keep[4]
	_gloss = keep[5]
	turned = keep[6]


## A thin metal plate `wide` metres across on a face seen from `out`, with the engraved mark `id` on it, darkened by `tint`.
func plate(id: String, at: Vector3, out: Vector3, wide: float, up := Vector3.UP, metal := Color("a19e97"), tint := Color.WHITE) -> void:
	var cell := cell_of(id)
	var size := Vector2(wide, wide * cell.size.y / cell.size.x)
	var right := up.cross(out).normalized()
	# painted, not bare: its edge is so thin that a dark reflection in it would break into dots a few steps away
	use(MachineSkins.Stuff.PAINT, metal.lightened(0.2), 0.0, 0.5)
	push(Transform3D(Basis(right, out.normalized(), right.cross(out.normalized())), at))
	prism(rounded(size + Vector2.ONE * 0.003, wide * 0.06), 0.0, 0.0035, 0, 0.001, 0.4)
	pop()
	mark(id, at + out.normalized() * 0.0035, out, wide + 0.003, up, 1.0, false, wide * 0.06, tint)


## A flat block with pieces cut out of it, on a grid: `xs` and `zs` are the grid's lines, `rows` its cells from the first z on
## ("#" stands, "." is cut away). Sides along the grid's own border are left out.
func terrace(xs: PackedFloat32Array, zs: PackedFloat32Array, rows: PackedStringArray, y0: float, y1: float, lip := 0.006, worn := 1.0) -> void:
	var faces: Array[PackedVector3Array] = []
	var outs := PackedVector3Array()
	for j in rows.size():
		for i in rows[j].length():
			if rows[j][i] != "#":
				continue
			var a := Vector2(xs[i], zs[j])
			var b := Vector2(xs[i + 1], zs[j + 1])
			faces.append(PackedVector3Array([Vector3(a.x, y1, a.y), Vector3(b.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, b.y)]))
			outs.append(Vector3.UP)
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var row := j + side.y
				var column := i + side.x
				if row < 0 or row >= rows.size() or column < 0 or column >= rows[row].length() or rows[row][column] == "#":
					continue
				var p := Vector2(b.x if side.x > 0 else a.x, b.y if side.y > 0 else a.y)
				var q := Vector2(a.x if side.x < 0 else b.x, a.y if side.y < 0 else b.y)
				faces.append(PackedVector3Array([Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y)]))
				outs.append(Vector3(side.x, 0.0, side.y))
	solid(faces, lip, worn, outs)


## The mark `id` stretched over a panel of `size` metres in the current tone and light.
func panel_mark(id: String, at: Vector3, axis: Vector3, size: Vector2, up := Vector3.UP, dust := -1.0) -> void:
	var out := axis.normalized()
	var right := up.cross(out).normalized()
	var over := out.cross(right)
	_mark_face(id, at, out, right * size.x * 0.5, over * size.y * 0.5, PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]), dust)


## A round light or cover of radius `r`: the bright middle of a lamp tube stretched over it.
func mark_disc(at: Vector3, axis: Vector3, r: float) -> void:
	var way := facing(axis)
	var spots := PackedVector2Array()
	for k in 28:
		spots.append(Vector2.from_angle(TAU * k / 28.0) * Vector2(0.6, 0.75))
	_mark_face("tube", at, axis.normalized(), way.x * r / 0.6, way.z * r / 0.75, spots, -1.0)


func _mark_face(id: String, at: Vector3, out: Vector3, right: Vector3, over: Vector3, spots: PackedVector2Array, dust: float) -> void:
	var cell := cell_of(id)
	var keep := [_skin, _dust, turned]
	_skin = sheet_of(id)
	turned = false
	if dust >= 0.0:
		_dust = dust
	_patch()
	var ids := PackedInt32Array()
	for q in spots:
		var uv := (Vector2(cell.position) + Vector2(0.5, 0.5) + (Vector2(q.x, -q.y) * 0.5 + Vector2(0.5, 0.5)) * Vector2(cell.size - Vector2i.ONE)) / Marks.SIDE
		ids.append(_corner(at + right * q.x + over * q.y, out, uv, Vector2(q.x * right.length(), -q.y * over.length())))
	for k in range(1, ids.size() - 1):
		_tri(ids[0], ids[k], ids[k + 1], out)
	_skin = keep[0]
	_dust = keep[1]
	turned = keep[2]


## A sewn seam of canvas `wide` metres across from `a` to `b`, on a face seen from `out`.
func seam(a: Vector3, b: Vector3, out: Vector3, wide := 0.08, lift := 0.004) -> void:
	var cell: Rect2i = Marks.CELLS["seam"]
	var along := (b - a).normalized()
	var over := out.normalized().cross(along).normalized()
	var length := a.distance_to(b)
	var each := float(cell.size.x) / Marks.SIDE * wide / (float(cell.size.y) / Marks.SIDE)
	var keep := [_skin, _wear, _gloss, turned]
	turned = false
	_skin = MachineSkins.Stuff.SEAM
	var from := 0.0
	while from < length - 1e-4:
		var to := minf(from + each, length)
		_patch()
		var ids := PackedInt32Array()
		for q: Array in [[from, -0.5], [to, -0.5], [to, 0.5], [from, 0.5]]:
			var uv := (Vector2(cell.position) + Vector2((float(q[0]) - from) / each * (cell.size.x - 1) + 0.5, (float(q[1]) + 0.5) * (cell.size.y - 1) + 0.5)) / Marks.SIDE
			ids.append(_corner(a + along * float(q[0]) + over * float(q[1]) * wide + out.normalized() * lift, out, uv, Vector2(q[0], float(q[1]) * wide)))
		_quad(ids[0], ids[1], ids[2], ids[3], out)
		from = to
	_skin = keep[0]
	_wear = keep[1]
	_gloss = keep[2]
	turned = keep[3]


# --- shapes to build with ---

## Adds the faces between two loops of as many corners each to `faces`, all seen from `out`: a plate round a hole.
static func between(outer: PackedVector3Array, inner: PackedVector3Array, out: Vector3, faces: Array[PackedVector3Array], outs: PackedVector3Array) -> void:
	for k in outer.size():
		var k2 := (k + 1) % outer.size()
		faces.append(PackedVector3Array([outer[k], outer[k2], inner[k2], inner[k]]))
		outs.append(out)


## Adds the walls of a hole that looks along `out`: from its rim `rim` in to `deep`, as many corners each.
static func walls(rim: PackedVector3Array, deep: PackedVector3Array, out: Vector3, faces: Array[PackedVector3Array], outs: PackedVector3Array) -> void:
	var middle := Vector3.ZERO
	for p in rim:
		middle += p / rim.size()
	for k in rim.size():
		var k2 := (k + 1) % rim.size()
		faces.append(PackedVector3Array([rim[k], rim[k2], deep[k2], deep[k]]))
		var inward := middle - (rim[k] + rim[k2]) * 0.5
		inward -= out * inward.dot(out)
		outs.append(inward.normalized() + out * 0.4)


## The outward normal of a face whose corners may not all lie in one plane.
static func normal_of(face: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for k in face.size():
		sum += (face[k] - face[0]).cross(face[(k + 1) % face.size()] - face[0])
	return sum.normalized()


## The point `angle` round (from +z toward +x) a drum of `sides` flat sides whose middles lie `r` from the axis.
static func on_drum(r: float, y: float, angle: float, sides: int) -> Vector3:
	var each := TAU / sides
	var off := angle - each * roundf(angle / each)
	return Vector3(sin(angle), 0.0, cos(angle)) * (r / cos(off)) + Vector3.UP * y


## What is left of the flat face `points` when the solid inside all of `planes` (their normals point out of it) is cut away.
static func cut(points: PackedVector3Array, planes: Array[Plane]) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var rest := points
	for plane in planes:
		var beyond := _side_of(rest, plane)
		if beyond.size() >= 3:
			out.append(beyond)
		rest = _side_of(rest, Plane(-plane.normal, -plane.d))
		if rest.size() < 3:
			break
	return out


# The part of a face on the side `plane` points to.
static func _side_of(points: PackedVector3Array, plane: Plane) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in points.size():
		var p := points[k]
		var q := points[(k + 1) % points.size()]
		var a := plane.distance_to(p)
		var b := plane.distance_to(q)
		if a >= 0.0:
			out.append(p)
		if (a > 1e-6 and b < -1e-6) or (a < -1e-6 and b > 1e-6):
			out.append(p.lerp(q, a / (a - b)))
	return out


## A turn that stands y along `axis`.
static func facing(axis: Vector3) -> Basis:
	var y := axis.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


## A rectangle `size` big round the middle with its corners rounded by `r`.
static func rounded(size: Vector2, r: float, steps := 3) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 4:
		var turn := PI * 0.5 * k
		var corner := Vector2(size.x * 0.5 - r, size.y * 0.5 - r) * Vector2(1.0 if k == 0 or k == 3 else -1.0, 1.0 if k < 2 else -1.0)
		for j in steps + 1:
			out.append(corner + Vector2.from_angle(turn + PI * 0.5 * j / steps) * r)
	return out


static func ngon(sides: int, r: float, from := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in sides:
		out.append(Vector2.from_angle(from + TAU * k / sides) * r)
	return out


## The outline `plan` with every side moved `by` metres toward its inside (outward below 0).
static func inset(plan: PackedVector2Array, by: float) -> PackedVector2Array:
	var turn := -1.0 if Geometry2D.is_polygon_clockwise(plan) else 1.0
	var n := plan.size()
	var out := PackedVector2Array()
	for k in n:
		var a := (plan[k] - plan[(k + n - 1) % n]).normalized().orthogonal() * -turn
		var b := (plan[(k + 1) % n] - plan[k]).normalized().orthogonal() * -turn
		out.append(plan[k] + (a + b) * by / (1.0 + a.dot(b)))
	return out


## A rectangle `w` by `d` with its corners cut off `c` from each end.
static func oct(w: float, d: float, c: float) -> PackedVector2Array:
	var x := w * 0.5
	var z := d * 0.5
	return PackedVector2Array([Vector2(-x + c, z), Vector2(x - c, z), Vector2(x, z - c), Vector2(x, -z + c), Vector2(x - c, -z), Vector2(-x + c, -z),
		Vector2(-x, -z + c), Vector2(-x, z - c)])


static func rect(w: float, d: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-w, d) * 0.5, Vector2(w, d) * 0.5, Vector2(w, -d) * 0.5, Vector2(-w, -d) * 0.5])


## `points` with each corner rounded over `r` metres.
static func bend(points: PackedVector3Array, r: float, steps := 6) -> PackedVector3Array:
	var out := PackedVector3Array([points[0]])
	for k in range(1, points.size() - 1):
		var p := points[k]
		var near := minf(r, minf(p.distance_to(points[k - 1]), p.distance_to(points[k + 1])) * 0.49)
		var a := p + (points[k - 1] - p).normalized() * near
		var b := p + (points[k + 1] - p).normalized() * near
		for s in steps + 1:
			var t := float(s) / steps
			out.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	out.append(points[points.size() - 1])
	return out


## A cable hanging from `a` to `b`: it leaves along `leave`, arrives against `arrive` and sags by `sag`.
static func hang(a: Vector3, leave: Vector3, b: Vector3, arrive: Vector3, sag := 0.0, steps := 18) -> PackedVector3Array:
	var out := PackedVector3Array()
	var p := a + leave
	var q := b + arrive
	for k in steps + 1:
		var t := float(k) / steps
		out.append(a.bezier_interpolate(p, q, b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	return out


## `path` in steps of about `step` metres.
static func resample(path: PackedVector3Array, step: float) -> PackedVector3Array:
	var out := PackedVector3Array([path[0]])
	for k in range(1, path.size()):
		var count := maxi(1, roundi(path[k].distance_to(path[k - 1]) / step))
		for s in count:
			out.append(path[k - 1].lerp(path[k], float(s + 1) / count))
	return out


## The outline `plan` at height `y`, closed, as a path.
static func round_the(plan: PackedVector2Array, y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in plan.size() + 1:
		var p := plan[k % plan.size()]
		out.append(Vector3(p.x, y, p.y))
	return out


# --- the mask's layout and the baker's notes ---

## Lays every patch out on a square of `side` pixels as large as fits, and returns each body's UV2 with the pixels per metre
## reached: {"uv2": Array[PackedVector2Array], "density": float}.
func lay_out(side: int) -> Dictionary:
	var low := 20.0
	var high := DENSEST
	var spots := PackedVector4Array()
	for k in 18:
		var density := (low + high) * 0.5
		var tried := _shelves(density, side)
		if tried.is_empty():
			high = density
		else:
			low = density
			spots = tried
	_spots = spots
	var out: Array[PackedVector2Array] = []
	for b in bodies:
		var uv2 := PackedVector2Array()
		uv2.resize(b.verts.size())
		for i in b.verts.size():
			var k := b.patch[i]
			var s := spots[k]
			var t := (b.chart[i] - _low[k]) / (_high[k] - _low[k]).max(Vector2(1e-6, 1e-6))
			if _small[k] == 1:
				t = Vector2(0.5, 0.5)
			var lying := _high[k].x - _low[k].x >= _high[k].y - _low[k].y
			if not lying:
				t = Vector2(t.y, t.x)
			uv2[i] = Vector2(s.x + t.x * s.z, s.y + t.y * s.w) / side
		out.append(uv2)
	return {"uv2": out, "density": low}


var _spots := PackedVector4Array()


# Patches lying on their long side, tallest first, in rows; empty when they do not fit.
func _shelves(density: float, side: int) -> PackedVector4Array:
	var count := _low.size()
	var sizes: Array[Vector3] = []
	for k in count:
		var s := (_high[k] - _low[k]) * density * _sharp[k]
		if _small[k] == 1:
			s = Vector2.ONE * LEAST_PATCH
		sizes.append(Vector3(maxf(LEAST_PATCH, maxf(s.x, s.y)), maxf(LEAST_PATCH, minf(s.x, s.y)), k))
	sizes.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y if a.y != b.y else a.z < b.z)
	var out := PackedVector4Array()
	out.resize(count)
	var x := PATCH_GAP
	var y := PATCH_GAP
	var tall := 0
	for s in sizes:
		var w := ceili(s.x) + PATCH_GAP
		var h := ceili(s.y) + PATCH_GAP
		if w + PATCH_GAP > side:
			return PackedVector4Array()
		if x + w > side:
			x = PATCH_GAP
			y += tall
			tall = 0
		if y + h > side:
			return PackedVector4Array()
		out[int(s.z)] = Vector4(x, y, s.x, s.y)
		x += w
		tall = maxi(tall, h)
	return out


## Writes what mask.c reads to `path`, for a mask of `side` pixels laid out by `lay_out`.
func write_notes(path: String, side: int, uv2: Array[PackedVector2Array]) -> void:
	var verts := PackedFloat32Array()
	var tris := PackedInt32Array()
	var from := 0
	for k in bodies.size():
		var b := bodies[k]
		if b.kind not in SHADES_OTHERS:
			continue
		var count := b.verts.size()
		var at := verts.size()
		verts.resize(at + count * 8)
		for i in count:
			var p := b.verts[i]
			var n := b.normals[i]
			var w := uv2[k][i] * side
			verts[at] = p.x
			verts[at + 1] = p.y
			verts[at + 2] = p.z
			verts[at + 3] = n.x
			verts[at + 4] = n.y
			verts[at + 5] = n.z
			verts[at + 6] = w.x
			verts[at + 7] = w.y
			at += 8
		var began := tris.size()
		for i in range(0, b.index.size(), 3):
			tris.append_array(PackedInt32Array([from + b.index[i], from + b.index[i + 1], from + b.index[i + 2], b.patch[b.index[i]]]))
		# What stands in for fine rows hides nothing from the sky: its patch is written as -1 - patch.
		for f in b.fine:
			for i in range(f["far"], f["to"], 3):
				var t := began + i / 3 * 4 + 3
				tris[t] = -1 - tris[t]
		from += count
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(PackedInt32Array([side, verts.size() / 8, tris.size() / 4, _low.size(), _edges.size() / 11, _sources.size()]).to_byte_array())
	f.store_buffer(verts.to_byte_array())
	f.store_buffer(tris.to_byte_array())
	for k in _low.size():
		var s := _spots[k]
		f.store_32(_small[k])
		f.store_buffer(PackedFloat32Array([floorf(s.x), floorf(s.y), s.z, s.w]).to_byte_array())
	f.store_buffer(_edges.to_byte_array())
	for s in _sources:
		f.store_32(int(s[0]))
		f.store_buffer(s.slice(1).to_byte_array())
	f.close()


## Triangles in every set of parts, seen close by.
func triangles() -> int:
	var sum := 0
	for b in bodies:
		sum += b.index.size() / 3
		for f in b.fine:
			sum -= (int(f["to"]) - int(f["far"])) / 3
	return sum
