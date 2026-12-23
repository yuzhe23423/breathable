class_name OreModel
extends RefCounted
## The minable deposits rebuilt from their approved pictures and image-to-3D scans (the image-to-godot skill, step 2):
## each type's parts are gathered by material class in a ModelKit, so a deposit draws in one or two meshes. `rng`
## only shapes the look (sizes, turns, scatter), so two deposits of one type differ; `color` and `accent` are the
## type's `deposits.types` colours.
##
## Implements: the ore pictures approved on the model approval board, 2026-12-21.

## Every `deposits.types` key; each has a builder here.
const TYPES := ["ice", "iron", "rock", "hematite", "sulfate", "deep_ice", "sulfur", "basalt", "al_ore", "dry_ice",
	"perchlorate", "silica_sand", "clay"]

static var _unit_balls: Dictionary = {}  # Vector2i(segments, rings) -> see `_unit_ball`


## The model of a deposit of `type` (one of `TYPES`), standing on y = 0 and centred on the origin.
static func build(type: String, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var kit := ModelKit.new()
	match type:
		"ice":
			return _ice(kit, color, accent, rng)
		"hematite":
			return _hematite(kit, color, accent, rng)
		"sulfate":
			return _sulfate(kit, color, accent, rng)
		"deep_ice":
			return _deep_ice(kit, color, accent, rng)
		"iron":
			return _iron(kit, color, accent, rng)
		"rock":
			return _rock(kit, color, accent, rng)
		"sulfur":
			return _sulfur(kit, color, accent, rng)
		"basalt":
			return _basalt(kit, color, accent, rng)
		"al_ore":
			return _al_ore(kit, color, accent, rng)
		"dry_ice":
			return _dry_ice(kit, color, accent, rng)
		"perchlorate":
			return _perchlorate(kit, color, accent, rng)
		"silica_sand":
			return _silica_sand(kit, color, accent, rng)
		"clay":
			return _clay(kit, color, accent, rng)
	push_error("OreModel: no model for deposit type '%s'" % type)
	return Node3D.new()


## A material that glows faintly in its own colour, for crystals and crusts.
static func _glowing(color: Color, roughness: float, glow: float) -> StandardMaterial3D:
	var mat := ModelKit.material(color, roughness)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = glow
	return mat


# Sulfur (scan 2026-12-21): pale blocky host lumps pressed together, the tallest at the back, bright yellow
# sulfur crusts running down its sides where the others meet it, and sprays of small crystals on the two tallest.
const SULFUR_BLOCKS := [  # x, z, radius, height
	[-0.05, -0.2, 0.5, 1.22], [0.26, 0.28, 0.36, 0.72], [-0.44, 0.18, 0.34, 0.5], [0.5, -0.2, 0.3, 0.58],
	[-0.12, 0.46, 0.28, 0.34]]


static func _sulfur(kit: ModelKit, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var tops: Array[Vector3] = []
	var radii: Array[float] = []
	for b: Array in SULFUR_BLOCKS:
		var r: float = b[2] * rng.randf_range(0.92, 1.08)
		var h: float = b[3] * rng.randf_range(0.9, 1.08)
		kit.add("host", _block(rng, r, h, 6), ModelKit.at(b[0], 0.0, b[1], rng.randf() * TAU),
			accent.darkened(rng.randf_range(0.08, 0.18)))
		tops.append(Vector3(b[0], h, b[1]))
		radii.append(r)
	# crusts: thick strips of yellow lumps down the tallest block's sides beside where each other block meets it,
	# one down the second block, and a spill on the ground at their feet
	var back := tops[0]
	for i in range(1, tops.size()):
		var toward := atan2(tops[i].z - back.z, tops[i].x - back.x)
		_crust_strip(kit, rng, back, radii[0], toward + (0.8 if rng.randf() < 0.5 else -0.8),
			minf(tops[i].y * rng.randf_range(1.1, 1.4), back.y * 0.85))
	_crust_strip(kit, rng, back, radii[0], -PI * 0.5 + rng.randf_range(-0.4, 0.4), back.y * 0.8)
	_crust_strip(kit, rng, tops[1], radii[1], rng.randf() * TAU, tops[1].y * 0.9)
	for k in 4:
		var at := tops[1].lerp(tops[2], rng.randf_range(0.3, 0.7)) + Vector3(rng.randf_range(-0.15, 0.15), 0.0, 0.25)
		kit.add("sulfur", _lump(rng, rng.randf_range(0.12, 0.17), 5, 3, 0.2), ModelKit.at(at.x, 0.06, at.z),
			_shade(rng, 0.12))
	# a few nubs of sulfur on the tallest top, and crystal sprays on the two tallest
	for k in 5:
		var at := back + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * radii[0] * 0.5
		kit.add("sulfur", _lump(rng, rng.randf_range(0.025, 0.04), 4, 2, 0.1), ModelKit.at(at.x, back.y, at.z),
			_shade(rng, 0.05))
	for top: Vector3 in [tops[0], tops[1]]:
		var n := 6 if top == tops[0] else 4
		for k in n:
			var a := k * TAU / n + rng.randf() * 0.6
			var out := Vector3(cos(a), 0.0, sin(a))
			var at := top + out * rng.randf_range(0.0, 0.14) - Vector3.UP * 0.02
			var h := rng.randf_range(0.14, 0.3) * (1.2 if k < 2 else 0.8)
			var lean := Basis(Vector3(out.z, 0.0, -out.x), rng.randf_range(0.15, 0.5))
			kit.add("sulfur", _crystal(rng.randf_range(0.035, 0.06), h, 4), Transform3D(lean, at), _shade(rng, 0.06))
	return kit.build({"host": ModelKit.material(Color.WHITE, 0.9), "sulfur": _glowing(color, 0.55, 0.15)})


# Basalt (scan 2026-12-21): a packed bundle of thin six-sided columns on a hex grid, tallest in the middle and
# stepping down to about half that at the edge, each with a pale weathered top. No base disc: the stubs meet the ground.
const BASALT_COLUMN_R := 0.145 # circumradius of one column
const BASALT_PITCH := 0.27     # distance between neighbouring columns' centres
const BASALT_TALL := 1.3       # the middle column
const BASALT_REACH := 0.6      # columns stand within this distance of the middle (19 of them)
const BASALT_CAP := 0.05       # the pale weathered top of each column


static func _basalt(kit: ModelKit, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var cap_tint := accent.lerp(Color(0.88, 0.84, 0.75), 0.7)
	for q in range(-4, 5):
		for s in range(-4, 5):
			var c := Vector2(BASALT_PITCH * (q + s * 0.5), BASALT_PITCH * s * sqrt(3.0) * 0.5)
			if c.length() > BASALT_REACH:
				continue
			var f := 1.0 - c.length() / BASALT_REACH
			var h := BASALT_TALL * (0.36 + 0.64 * f) * rng.randf_range(0.82, 1.1)
			var r := BASALT_COLUMN_R * rng.randf_range(0.88, 1.0)
			var tip := rng.randf() * TAU
			var lean := Basis(Vector3(cos(tip), 0.0, sin(tip)), rng.randf_range(0.0, 0.05))
			var foot := Vector3(c.x, -0.05, c.y)
			var place := Transform3D(lean * Basis(Vector3.UP, PI / 6.0 + rng.randf_range(-0.1, 0.1)), foot)
			kit.add("rock", ModelKit.prism(ModelKit.ngon(6, r), h + 0.015), place, color.darkened(rng.randf_range(0.0, 0.25)))
			kit.add("rock", ModelKit.prism(ModelKit.ngon(6, r * 0.99), BASALT_CAP, 0.015),
				place * Transform3D(Basis.IDENTITY, Vector3.UP * h), cap_tint.darkened(rng.randf_range(0.0, 0.12)))
	return kit.build({"rock": ModelKit.material(Color.WHITE, 0.85)})


# Aluminium ore (scan 2026-12-21): a heap of rounded, faceted lavender-grey anorthosite boulders with clusters of
# white feldspar crystals pushing out between them.
const AL_BOULDERS := [  # x, z, radius
	[0.0, -0.18, 0.5], [-0.46, 0.04, 0.33], [0.46, 0.0, 0.3], [-0.24, 0.42, 0.28], [0.26, 0.42, 0.3],
	[-0.32, -0.46, 0.26], [0.36, -0.42, 0.25], [0.02, 0.2, 0.26]]
const AL_CRYSTALS := [  # x, z of each cluster, between boulders
	[-0.3, -0.05], [0.3, 0.14], [0.0, 0.5], [0.2, -0.55], [-0.5, 0.36]]


static func _al_ore(kit: ModelKit, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	for b: Array in AL_BOULDERS:
		var r: float = b[2] * rng.randf_range(0.9, 1.1)
		var y := r * (0.95 if b == AL_BOULDERS[0] or b == AL_BOULDERS[7] else 0.75)
		kit.add("rock", _lump(rng, r, 6, 3, 0.12), ModelKit.at(b[0], y, b[1], rng.randf() * TAU, Vector3(1.0, 0.92, 1.0)),
			color.lightened(rng.randf_range(-0.04, 0.1)))
	for c: Array in AL_CRYSTALS:
		var at := Vector3(c[0], 0.0, c[1])
		var out := Vector3(at.x, 0.0, at.z).normalized()
		at.y = 0.5 + rng.randf_range(-0.05, 0.12)
		for k in rng.randi_range(3, 4):
			var turn := out.rotated(Vector3.UP, rng.randf_range(-0.9, 0.9))
			var lean := Basis(Vector3(turn.z, 0.0, -turn.x), rng.randf_range(0.35, 0.9))
			kit.add("crystal", _crystal(rng.randf_range(0.07, 0.11), rng.randf_range(0.26, 0.42), 6),
				Transform3D(lean * Basis(Vector3.UP, rng.randf() * TAU), at + turn * 0.03 * k), _shade(rng, 0.08))
	return kit.build({"rock": ModelKit.material(Color.WHITE, 0.8), "crystal": _glowing(accent, 0.3, 0.2)})


## `geo` with every corner moved up to `amount`, shared corners together; corners on the ground stay on it.
static func _rough(geo: ModelKit.Geo, rng: RandomNumberGenerator, amount: float) -> ModelKit.Geo:
	var moved := {}
	for i in geo.verts.size():
		var v := geo.verts[i]
		var key := v.snapped(Vector3.ONE * 0.001)
		if not moved.has(key):
			var lift := 0.0 if v.y < 0.001 else rng.randf_range(-amount, amount) * 0.6
			moved[key] = v + Vector3(rng.randf_range(-amount, amount), lift, rng.randf_range(-amount, amount))
		geo.verts[i] = moved[key]
	return geo


# Dry ice (scan 2026-12-21): a rosette of thick CO2 frost slabs with cut corners, one tall and upright in the
# middle and the rest fanning out round it, the outer ones leaning far over, nearly flat.
const DRY_ICE_PETALS := 7


static func _dry_ice(kit: ModelKit, color: Color, _accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var tint := func() -> Color: return color.lerp(Color(0.72, 0.83, 0.95), rng.randf_range(0.0, 0.35))
	var back := rng.randf() * TAU
	kit.add("ice", _plate(0.72, 1.2 * rng.randf_range(0.92, 1.05), 0.2), _stand(back, 0.1, 0.05, 0.0), tint.call())
	for i in DRY_ICE_PETALS:
		var a := back + PI * 0.35 + i * TAU * 0.85 / DRY_ICE_PETALS + rng.randf_range(-0.15, 0.15)
		var low := i % 3 == 2
		var lean := rng.randf_range(1.0, 1.2) if low else rng.randf_range(0.35, 0.8)
		kit.add("ice", _plate(rng.randf_range(0.55, 0.75), rng.randf_range(0.7, 0.95), rng.randf_range(0.15, 0.2)),
			_stand(a, lean, rng.randf_range(0.08, 0.16), rng.randf_range(-0.6, 0.6)), tint.call())
	return kit.build({"ice": ModelKit.material(Color.WHITE, 0.25)})


## A slab `w` wide, `l` long and `t` thick with its corners cut and its edges chamfered, standing on its short
## bottom edge at the origin, its faces towards ±Z.
static func _plate(w: float, l: float, t: float) -> ModelKit.Geo:
	var g := ModelKit.prism(ModelKit.cut_corners(ModelKit.rect(w, l), minf(w, l) * 0.18), t, t * 0.25)
	var turn := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, Vector3(0.0, -t * 0.5, l * 0.5))
	for i in g.verts.size():
		g.verts[i] = turn * g.verts[i]
	return g


## Where a `plate` goes: leaning `lean` radians out towards azimuth `a`, its foot `out` metres from the middle,
## its face turned `twist` radians from facing straight out.
static func _stand(a: float, lean: float, out: float, twist: float) -> Transform3D:
	var basis := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean) * Basis(Vector3.UP, twist)
	return Transform3D(basis, Vector3(sin(a), 0.0, cos(a)) * out)


# Perchlorate (scan 2026-12-21): a low lobed salt crust, pink mottled with white, sloping into the ground at its
# edge (the picture's raised tile edge is left out), scattered with small cubic salt crystals.
const SALT_R := 0.85
const SALT_H := 0.32


static func _perchlorate(kit: ModelKit, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var phase := rng.randf() * TAU
	var outline := func(scale: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 14:
			var a := i * TAU / 14.0
			pts.append(Vector2(cos(a), sin(a)) * SALT_R * scale * (1.0 + 0.14 * sin(3.0 * a + phase)))
		return pts
	var crust := ModelKit.loft(outline.call(1.0), outline.call(0.72), SALT_H * 0.55, false)
	var top := ModelKit.loft(outline.call(0.72), outline.call(0.4), SALT_H * 0.45, true)
	for i in top.verts.size():
		top.verts[i].y += SALT_H * 0.55
	var pink := color.lerp(Color(0.88, 0.55, 0.58), 0.45)
	kit.add("salt", _rough(crust.merge(top), rng, 0.04), Transform3D.IDENTITY, pink)
	# white patches lying on the crust
	for k in 5:
		var a := k * TAU / 5.0 + rng.randf_range(-0.3, 0.3)
		var d := rng.randf_range(0.2, 0.6)
		var at := Vector3(cos(a) * d, _salt_height(d) - 0.02, sin(a) * d)
		var patch := ModelKit.loft(ModelKit.ngon(6, rng.randf_range(0.16, 0.26), false), ModelKit.ngon(6, 0.1, false),
			0.04)
		kit.add("salt", _rough(patch, rng, 0.01), ModelKit.at(at.x, at.y, at.z, rng.randf() * TAU, Vector3(1.4, 1.0, 1.0)),
			accent.darkened(rng.randf_range(0.0, 0.05)))
	for k in rng.randi_range(13, 17):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 0.7
		var s := rng.randf_range(0.07, 0.14)
		var at := Vector3(cos(a) * d, _salt_height(d) - s * 0.25, sin(a) * d)
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
		kit.add("crystal", ModelKit.box(s, s, s, s * 0.12), Transform3D(turn, at),
			accent.lerp(pink, rng.randf_range(0.0, 0.6)))
	return kit.build({"salt": ModelKit.material(Color.WHITE, 0.85), "crystal": ModelKit.material(Color.WHITE, 0.4)})


## Height of the perchlorate crust's top `d` metres from its middle.
static func _salt_height(d: float) -> float:
	var f := d / SALT_R
	if f < 0.4:
		return SALT_H
	if f < 0.72:
		return lerpf(SALT_H, SALT_H * 0.55, (f - 0.4) / 0.32)
	return SALT_H * 0.55 * maxf(1.0 - (f - 0.72) / 0.28, 0.0)


# Silica sand (scan 2026-12-21): crescent dune ridges with gentle windward backs and steep lee faces on a low
# sand sheet. The picture's square tile is left out so the dunes run into the ground.
const SAND_DUNES := [  # x, z, length, width, height
	[0.0, -0.3, 1.5, 0.55, 0.4], [-0.35, 0.35, 1.0, 0.42, 0.27], [0.45, 0.3, 0.9, 0.38, 0.24]]


static func _silica_sand(kit: ModelKit, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var sheet := ModelKit.loft(ModelKit.ngon(10, 0.92, false), ModelKit.ngon(10, 0.7, false), 0.07)
	kit.add("sand", _rough(sheet, rng, 0.05), ModelKit.at(0, 0, 0, rng.randf() * TAU), color.darkened(0.04))
	var wind := rng.randf_range(-0.25, 0.25)
	for d: Array in SAND_DUNES:
		var s := rng.randf_range(0.9, 1.1)
		kit.add("sand", _dune(d[2] * s, d[3] * s, d[4] * s, d[3] * 0.6),
			ModelKit.at(d[0], 0.04, d[1], wind + rng.randf_range(-0.2, 0.2)), color.lerp(accent, rng.randf_range(0.2, 0.6)))
	return kit.build({"sand": ModelKit.material(Color.WHITE, 0.95)})


## A crescent dune `length` long (along X) bowed `bend` towards +Z at its middle, `width` across and `height` at
## its crest; its back slopes gently up from -Z and its lee face drops steeply towards +Z. The horns taper to
## points.
static func _dune(length: float, width: float, height: float, bend: float) -> ModelKit.Geo:
	var g := ModelKit.Geo.new()
	var shape := [Vector2(-1.0, 0.0), Vector2(-0.55, 0.7), Vector2(-0.15, 1.0), Vector2(0.4, 0.0)]  # (across, up)
	var steps := 10
	var sections: Array = []
	for i in steps + 1:
		var u := lerpf(-1.0, 1.0, float(i) / steps)
		var s := sqrt(maxf(1.0 - u * u, 0.0))
		var mid := Vector3(u * length * 0.5, 0.0, bend * (1.0 - u * u) - bend * 0.5)
		var ring: Array[Vector3] = []
		for c: Vector2 in shape:
			ring.append(mid + Vector3(0.0, c.y * height * s, c.x * width * s))
		sections.append([mid, ring])
	for i in steps:
		var a: Array = sections[i]
		var b: Array = sections[i + 1]
		for k in shape.size() - 1:
			var p0: Vector3 = a[1][k]
			var p1: Vector3 = a[1][k + 1]
			var q1: Vector3 = b[1][k + 1]
			var q0: Vector3 = b[1][k]
			var axis: Vector3 = (a[0] + b[0]) * 0.5
			var out: Vector3 = (p0 + p1 + q0 + q1) * 0.25 - axis + Vector3.UP * 0.01
			g.quad(p0, p1, q1, q0, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, out)
	return g


# Clay (scan 2026-12-21): smooth rounded grey-green mounds, a tall one at the back and two smaller in front, with a
# few pebbles at their feet.
const CLAY_MOUNDS := [  # x, z, radius, height
	[0.0, -0.2, 0.55, 1.0], [-0.4, 0.28, 0.4, 0.55], [0.38, 0.3, 0.42, 0.6]]
const DOME := [Vector2(1.0, 0.0), Vector2(1.03, 0.22), Vector2(0.94, 0.52), Vector2(0.74, 0.78), Vector2(0.42, 0.95),
	Vector2(0.0, 1.0)]


static func _clay(kit: ModelKit, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var turn := ModelKit.at(0, 0, 0, rng.randf() * TAU)
	for m: Array in CLAY_MOUNDS:
		var profile := PackedVector2Array()
		var r: float = m[2] * rng.randf_range(0.92, 1.08)
		var h: float = m[3] * rng.randf_range(0.9, 1.1)
		for p: Vector2 in DOME:
			profile.append(Vector2(p.x * r, p.y * h))
		kit.add("clay", ModelKit.lathe(profile, 11), turn * ModelKit.at(m[0], 0.0, m[1], rng.randf() * TAU),
			color.lerp(accent, rng.randf_range(0.0, 0.35)))
	for k in 5:
		var a := rng.randf() * TAU
		var at := turn * (Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.7, 0.85))
		var s := rng.randf_range(0.05, 0.09)
		kit.add("clay", _lump(rng, s, 5, 3, 0.15), ModelKit.at(at.x, s * 0.5, at.z),
			color.darkened(rng.randf_range(0.0, 0.1)))
	return kit.build({"clay": ModelKit.material(Color.WHITE, 0.95)})


# Ice (scan 2026-12-21): a cluster of six-sided ice crystals with short pointed tips, two tall ones in the middle
# leaning a little apart, a ring of shorter ones leaning out round them, and a few chips of ice at their feet.
const ICE_CRYSTALS := [  # azimuth (turns), foot distance out, height, radius, lean
	[0.0, 0.09, 1.5, 0.21, 0.08], [0.5, 0.11, 1.32, 0.2, 0.14],
	[0.12, 0.36, 0.95, 0.15, 0.44], [0.3, 0.38, 0.8, 0.14, 0.52], [0.6, 0.36, 0.9, 0.15, 0.46],
	[0.78, 0.38, 0.76, 0.14, 0.56], [0.94, 0.42, 0.55, 0.12, 0.6], [0.2, 0.44, 0.48, 0.11, 0.28],
	[0.7, 0.46, 0.44, 0.1, 0.34]]


static func _ice(kit: ModelKit, color: Color, _accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var turn := rng.randf() * TAU
	for c: Array in ICE_CRYSTALS:
		var a: float = c[0] * TAU + turn + rng.randf_range(-0.12, 0.12)
		var out := Vector3(cos(a), 0.0, sin(a))
		var h: float = c[2] * rng.randf_range(0.9, 1.08)
		var lean := Basis(Vector3(out.z, 0.0, -out.x), c[4] + rng.randf_range(-0.06, 0.06))
		var foot: Vector3 = out * c[1] - Vector3.UP * 0.08
		kit.add("ice", _crystal(c[3], h, 6, 0.2, 0.94), Transform3D(lean * Basis(Vector3.UP, rng.randf() * TAU), foot),
			Color.WHITE.lerp(Color(0.8, 0.88, 1.0), rng.randf()))
	for k in 6:
		var a := rng.randf() * TAU
		var at := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.5, 0.72)
		kit.add("ice", _lump(rng, rng.randf_range(0.04, 0.07), 4, 2, 0.2), ModelKit.at(at.x, 0.01, at.z, rng.randf() * TAU),
			_shade(rng, 0.05))
	return kit.build({"ice": _ice_material(color)})


## See-through ice: blends with the ground behind it (a depth pre-pass keeps its own crystals in order), glossy, with
## a pale rim that lights its edges and a faint glow of its own.
static func _ice_material(color: Color) -> StandardMaterial3D:
	var mat := _glowing(Color(color, 0.55), 0.06, 0.06)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	mat.metallic_specular = 0.9
	mat.rim_enabled = true
	mat.rim = 0.6
	mat.rim_tint = 0.2
	return mat


# Hematite (scan 2026-12-22): five rounded, faceted dark-red boulders pressed into a low mound, the biggest in the
# middle, each with a thin grey line of metallic lustre round its top shoulder; small grey kidney-ore nodules sit on
# their tops and a few grey pebbles lie in front.
const HEMATITE_BOULDERS := [  # x, z, radius, height
	[0.0, -0.08, 0.5, 0.7], [-0.53, 0.07, 0.4, 0.48], [0.54, -0.04, 0.4, 0.46], [0.06, 0.5, 0.4, 0.42],
	[-0.12, -0.56, 0.38, 0.44]]


static func _hematite(kit: ModelKit, color: Color, _accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var maroon := Color("6e2a26").lerp(color, 0.3)
	var steel := Color(0.55, 0.57, 0.6)
	for b: Array in HEMATITE_BOULDERS:
		var at := Vector3(b[0], 0.0, b[1])
		var r: float = b[2]
		var h: float = b[3]
		var dirs := _wobble(rng, 9, 0.12)
		var ring := func(s: float) -> PackedVector2Array:
			var pts := PackedVector2Array()
			for d: Vector2 in dirs:
				pts.append(d * s)
			return pts
		var body := ModelKit.loft(ring.call(r * 0.9), ring.call(r * 1.04), h * 0.35, false)
		body.merge(_lifted(ModelKit.loft(ring.call(r * 1.04), ring.call(r * 0.9), h * 0.43, false), h * 0.35))
		body.merge(_lifted(ModelKit.loft(ring.call(r * 0.9), ring.call(r * 0.62), h * 0.22), h * 0.78))
		var place := ModelKit.at(at.x, -0.03, at.z, rng.randf() * TAU)
		kit.add("rock", body, place, _shade(rng, 0.12) * maroon)
		kit.add("metal", ModelKit.loft(ring.call(r * 0.912), ring.call(r * 0.905), 0.022, false), place *
			ModelKit.at(0.0, h * 0.78 - 0.006, 0.0), steel)
		for k in rng.randi_range(2, 3):
			var a := rng.randf() * TAU
			var d := rng.randf_range(0.1, r * 0.45)
			kit.add("metal", _lump(rng, rng.randf_range(0.05, 0.075), 5, 2, 0.15), place * ModelKit.at(cos(a) * d, h - 0.02,
				sin(a) * d), steel.darkened(0.15))
	for k in 3:
		var a := 0.6 + k * 0.28 + rng.randf_range(-0.05, 0.05)
		kit.add("metal", _lump(rng, rng.randf_range(0.04, 0.065), 5, 2, 0.15), ModelKit.at(cos(a) * 0.86, 0.02, sin(a) * 0.86),
			steel.darkened(0.25))
	var metal := ModelKit.material(Color.WHITE, 0.35)
	metal.metallic = 0.5
	return kit.build({"rock": ModelKit.material(Color.WHITE, 0.8), "metal": metal})


# Sulfate (scan 2026-12-22): one big, rounded, faceted pale-yellow boulder in two merged lobes, the higher one at the
# back right, laid down in uneven horizontal layers of cream and pale yellow, with thin white veins running across it.
static func _sulfate(kit: ModelKit, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var yellow := Color("e8c870")
	var cream := color.lerp(accent, 0.3)
	var shades: Array[Color] = [cream, color.lerp(yellow, 0.45), color.lerp(yellow, 0.2), cream.lerp(yellow, 0.3),
		color.lerp(yellow, 0.6), color]
	var lobes := [[Vector2(0.08, -0.06), 0.8, 1.1], [Vector2(-0.24, 0.2), 0.62, 0.8]]
	for lobe: Array in lobes:
		var centre: Vector2 = lobe[0]
		var r: float = lobe[1]
		var h: float = lobe[2]
		var steps := 7
		var spokes := _wobble(rng, 11, 0.06)
		var rings: Array[PackedVector2Array] = []
		for k in steps + 1:
			var f := float(k) / steps
			var s := r * (1.0 if f < 0.3 else sqrt(maxf(0.0, 1.0 - pow((f - 0.3) / 0.72, 2.0))))
			var shift := Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03))
			var pts := PackedVector2Array()
			for d: Vector2 in spokes:
				pts.append(centre + shift * minf(f * 3.0, 1.0) + d * maxf(s, 0.08) * rng.randf_range(0.97, 1.03))
			rings.append(pts)
		for k in steps:
			var y0 := h * k / steps
			var y1 := h * (k + 1) / steps
			kit.add("rock", _lifted(ModelKit.loft(rings[k], rings[k + 1], y1 - y0, k == steps - 1), y0),
				ModelKit.at(0.0, -0.02, 0.0), shades[rng.randi() % shades.size()])
		# white veins wandering over the lobe, from low on one side up across it
		for v in 3:
			var i0 := rng.randi() % spokes.size()
			var path := []
			for k in range(0, steps):
				var i := (i0 + k / 2) % spokes.size()
				var q := rings[k][i]
				var out := (q - centre).normalized()
				path.append(Vector3(q.x + out.x * 0.015, h * k / steps - 0.02 + 0.03, q.y + out.y * 0.015))
			for k in path.size() - 1:
				var a3: Vector3 = path[k]
				var b3: Vector3 = path[k + 1]
				kit.add("rock", ModelKit.box(0.024, a3.distance_to(b3) + 0.02, 0.024), Transform3D(Basis(Quaternion(Vector3.UP,
					(b3 - a3).normalized())), a3 - (b3 - a3).normalized() * 0.01), Color.WHITE)
	return kit.build({"rock": ModelKit.material(Color.WHITE, 0.75)})


# Iron (picture 2026-12-22): a cluster of tall maroon shards leaning out from the middle, the tallest at the back, each
# faceted with a chisel top; steel-grey nodules stud their sides and orange rust runs down them.
const IRON_SHARDS := [  # azimuth (turns), foot distance out, height, radius, lean (radians outwards), rust runs, nodules
	[0.68, 0.1, 1.3, 0.38, 0.04, 6, 24], [0.47, 0.5, 1.05, 0.31, 0.32, 5, 15], [0.97, 0.5, 1.02, 0.28, 0.38, 5, 14],
	[0.83, 0.5, 0.95, 0.24, 0.24, 1, 4], [0.17, 0.44, 0.72, 0.35, 0.14, 7, 15], [0.36, 0.46, 0.64, 0.26, 0.2, 5, 12],
	[0.46, 0.74, 0.44, 0.24, 0.1, 2, 4], [0.03, 0.76, 0.34, 0.2, 0.12, 0, 1], [0.27, 0.72, 0.22, 0.13, 0.0, 0, 0]]


static func _iron(kit: ModelKit, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var maroon := Color("4f2d2c").lerp(color, 0.06)
	var rust := Color("b9500c").lerp(accent, 0.08)
	for s: Array in IRON_SHARDS:
		var turn: float = s[0] * TAU + rng.randf_range(-0.06, 0.06)
		var out := Vector3(cos(turn), 0.0, sin(turn))
		var place := Transform3D(Basis(out.cross(Vector3.DOWN), s[4]), out * s[1] + Vector3.DOWN * 0.1)
		var h: float = s[2] * rng.randf_range(0.95, 1.05) + 0.1
		var dirs := _wobble(rng, 6, 0.1)
		# level rings that only grow, shrink and shift, so every side face is flat and can carry a rust run
		var rings: Array[PackedVector3Array] = []
		for cut: Array in [[0.0, 0.9], [rng.randf_range(0.3, 0.42), 1.0], [rng.randf_range(0.76, 0.84), 0.66]]:
			var shift: Vector3 = Vector3(rng.randf_range(-0.05, 0.05), 0.0, rng.randf_range(-0.05, 0.05)) * cut[0]
			var ring := PackedVector3Array()
			for d in dirs:
				ring.append(Vector3(d.x, 0.0, d.y) * s[3] * cut[1] + shift + Vector3.UP * h * cut[0])
			rings.append(ring)
		var body := _band(rings[0], rings[1])
		body.merge(_band(rings[1], rings[2]))
		kit.add("rock", body, place, maroon.lightened(rng.randf_range(0.0, 0.04)))
		# a chisel top: the last ring drawn in to a small slanted facet, high on one side
		var high := rng.randi() % dirs.size()
		var crest := PackedVector3Array()
		for i in dirs.size():
			var facing: float = (dirs[i].normalized().dot(dirs[high].normalized()) + 1.0) * 0.5
			var rim := rings[2][i]
			crest.append(Vector3(rim.x * lerpf(0.25, 0.8, facing), h * lerpf(0.88, 1.0, facing), rim.z * lerpf(0.25, 0.8, facing)))
		var cap := _band(rings[2], crest)
		cap.merge(_lid(crest))
		kit.add("rock", cap, place, maroon.lightened(0.09))
		for k in int(s[5]):
			_rust_run(kit, rng, rings, place, out if s[1] > 0.2 else Vector3.ZERO, rust.darkened(rng.randf_range(0.0, 0.12)))
		var studs: Array[Vector3] = []
		for k in int(s[6]) * 3:
			if studs.size() >= int(s[6]):
				break
			var i := _outer_face(rng, dirs.size(), rings, place, out if s[1] > 0.2 else Vector3.ZERO)
			var band := 0 if rng.randf() < 0.35 else 1
			var at := place * _on_face(rings, band, i, rng.randf_range(0.12, 0.88), rng.randf_range(0.1, 0.95))
			if at.y < 0.06 or studs.any(func(other: Vector3) -> bool: return other.distance_to(at) < 0.13):
				continue
			studs.append(at)
			kit.add("metal", _lump(rng, rng.randf_range(0.028, 0.06), 5, 2, 0.12), ModelKit.at(at.x, at.y, at.z,
				rng.randf() * TAU), _shade(rng, 0.15))
	var metal := ModelKit.material(Color("7d8a94"), 0.4)
	metal.metallic = 0.3
	return kit.build({"rock": ModelKit.material(Color.WHITE, 0.85), "metal": metal})


## A ragged run of rust down one outer face of a shard, lying just off its surface.
static func _rust_run(kit: ModelKit, rng: RandomNumberGenerator, rings: Array[PackedVector3Array], place: Transform3D,
		out: Vector3, tint: Color) -> void:
	var i := _outer_face(rng, rings[0].size(), rings, place, out)
	var band := 0 if rng.randf() < 0.35 else 1
	var u := rng.randf_range(0.3, 0.7)
	var slant := rng.randf_range(-0.35, 0.35)
	var top := rng.randf_range(0.86, 0.98)
	var length := rng.randf_range(0.5, 0.85)
	var steps := 7
	var wide := rng.randf_range(0.03, 0.055) / _on_face(rings, band, i, 0.0, 0.5).distance_to(_on_face(rings, band, i, 1.0, 0.5))
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var face := _on_face(rings, band, i, 0.5, 0.5)
	var side := _on_face(rings, band, i, 0.9, 0.5) - face
	var normal := side.cross(_on_face(rings, band, i, 0.5, 0.9) - face).normalized()
	if normal.dot(face - Vector3(0.0, face.y, 0.0)) < 0.0:
		normal = -normal
	for k in steps + 1:
		var f := float(k) / steps
		var half := wide * sin(PI * clampf(f * 0.8 + 0.15, 0.0, 1.0)) * rng.randf_range(0.6, 1.2)
		var mid := u + (f - 0.5) * slant + rng.randf_range(-0.04, 0.04)
		left.append(_on_face(rings, band, i, clampf(mid - half, 0.02, 0.98), top - f * length) + normal * 0.006)
		right.append(_on_face(rings, band, i, clampf(mid + half, 0.02, 0.98), top - f * length) + normal * 0.006)
	var g := ModelKit.Geo.new()
	for k in steps:
		g.quad(left[k], right[k], right[k + 1], left[k + 1], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, normal)
	kit.add("rock", g, place, tint)


## The point `u` along (0 to 1) and `v` up side face `i` between rings `band` and `band + 1`.
static func _on_face(rings: Array[PackedVector3Array], band: int, i: int, u: float, v: float) -> Vector3:
	var j := (i + 1) % rings[band].size()
	return rings[band][i].lerp(rings[band][j], u).lerp(rings[band + 1][i].lerp(rings[band + 1][j], u), v)


## A random side face of a shard that doesn't look back at the cluster's middle (any face when `out` is zero).
static func _outer_face(rng: RandomNumberGenerator, n: int, rings: Array[PackedVector3Array], place: Transform3D,
		out: Vector3) -> int:
	for attempt in 12:
		var i := rng.randi() % n
		var away := place.basis * (_on_face(rings, 0, i, 0.5, 0.5) - Vector3.UP * rings[1][0].y * 0.5)
		if away.normalized().dot(out) > -0.2:
			return i
	return 0


# Deep (glacier) ice (scan 2026-12-22): three tall blocks of deep blue ice with chamfered upright edges, side by side
# and leaning a little apart, banded with lighter wavy layers, darker low down, their tops frosted white; chips of
# blue ice lie at their feet.
const DEEP_ICE_BLOCKS := [  # x, z, width, depth, height, lean (radians about z, + tips the top left), turn
	[-0.56, 0.06, 0.58, 0.8, 1.06, 0.1, 0.06], [0.0, -0.05, 0.6, 0.86, 1.2, 0.0, -0.04],
	[0.55, -0.02, 0.54, 0.8, 1.1, -0.11, 0.08]]


static func _deep_ice(kit: ModelKit, color: Color, _accent: Color, rng: RandomNumberGenerator) -> Node3D:
	var low := Color("154a78").lerp(color, 0.05)
	var high := Color("2f86c4").lerp(color, 0.05)
	for b: Array in DEEP_ICE_BLOCKS:
		var place := Transform3D(Basis(Vector3.UP, b[6] + rng.randf_range(-0.04, 0.04)) * Basis(Vector3.BACK, b[5]),
			Vector3(b[0], -0.04, b[1]))
		var body: float = b[4] - 0.08
		var outline := _chipped_rect(rng, b[2], b[3])
		# rings up the block: narrowing a little, each corner nudged, the top tilted and one corner broken off
		var tilt := Vector2(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.04, 0.04))
		var broken := rng.randi() % outline.size()
		var cuts := [0.0, 0.3, 0.52, 0.7, 0.86, 1.0]
		var rings: Array[PackedVector3Array] = []
		for k in cuts.size():
			var f: float = cuts[k]
			var ring := PackedVector3Array()
			for i in outline.size():
				var q := outline[i] * (1.0 - 0.05 * f)
				if k > 0:
					q += Vector2(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.012, 0.012))
				var y := body * f
				if k == cuts.size() - 1:
					y += q.x * tilt.x + q.y * tilt.y
					if i == broken:
						y -= rng.randf_range(0.12, 0.2)
						q *= 0.86
				ring.append(Vector3(q.x, y, q.y))
			rings.append(ring)
		for k in cuts.size() - 1:
			var tint := low.lerp(high, float(k) / (cuts.size() - 2))
			if k % 2 == 1:
				tint = tint.lightened(0.1)
			kit.add("ice", _band(rings[k], rings[k + 1]), place, tint)
		var top := rings[-1]
		var crest := PackedVector3Array()
		for v in top:
			crest.append(Vector3(v.x * 0.88, v.y + rng.randf_range(0.05, 0.08), v.z * 0.9))
		var frost := _band(top, crest)
		frost.merge(_lid(crest))
		kit.add("frost", frost, place, Color.WHITE)
	for k in 5:
		var at := Vector3(rng.randf_range(-0.25, 0.25), 0.03, rng.randf_range(0.55, 0.75))
		kit.add("ice", _lump(rng, rng.randf_range(0.04, 0.08), 5, 2, 0.2), ModelKit.at(at.x, at.y, at.z, rng.randf() * TAU),
			high)
	var ice := ModelKit.material(Color.WHITE, 0.5)
	ice.metallic_specular = 0.4
	return kit.build({"ice": ice, "frost": ModelKit.material(Color("dfeaf5"), 0.9)})


## A `w` by `d` rectangle, centred, with each corner chipped off by a different amount.
static func _chipped_rect(rng: RandomNumberGenerator, w: float, d: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var corner := Vector2(c.x * w * 0.5, c.y * d * 0.5)
		var cut := rng.randf_range(0.04, 0.15)
		var along_x := Vector2(-c.x * cut, 0.0)
		var along_z := Vector2(0.0, -c.y * cut * rng.randf_range(0.6, 1.4))
		# counter-clockwise seen from above (+y): the corner's two cut points in turn
		if c.x * c.y > 0.0:
			pts.append(corner + along_z)
			pts.append(corner + along_x)
		else:
			pts.append(corner + along_x)
			pts.append(corner + along_z)
	return pts


## The side wall between two rings of the same length, each face turned away from the rings' middle.
static func _band(lower: PackedVector3Array, upper: PackedVector3Array) -> ModelKit.Geo:
	var g := ModelKit.Geo.new()
	var mid := Vector3.ZERO
	for v in lower:
		mid += v
	mid /= lower.size()
	var n := lower.size()
	for i in n:
		var a := lower[i]
		var b := lower[(i + 1) % n]
		var c := upper[(i + 1) % n]
		var d := upper[i]
		var out := (a + b + c + d) * 0.25 - Vector3(mid.x, (a.y + c.y) * 0.5, mid.z)
		g.quad(a, b, c, d, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, out)
	return g


## A ring's top face, fanned from its middle and facing up.
static func _lid(ring: PackedVector3Array) -> ModelKit.Geo:
	var g := ModelKit.Geo.new()
	var mid := Vector3.ZERO
	for v in ring:
		mid += v
	mid /= ring.size()
	for i in ring.size():
		g.tri(mid, ring[i], ring[(i + 1) % ring.size()], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector3.UP)
	return g


# Rock (scan 2026-12-21): a pile of grey-brown faceted boulders with flat-cut tops, a big one in the middle and
# four smaller round it, and pebbles scattered at their feet.
const ROCK_BOULDERS := [  # x, z, radius, height
	[0.0, -0.08, 0.42, 0.8], [-0.44, -0.14, 0.3, 0.52], [0.46, -0.22, 0.27, 0.46], [0.36, 0.3, 0.3, 0.46],
	[-0.26, 0.38, 0.27, 0.42]]


static func _rock(kit: ModelKit, color: Color, accent: Color, rng: RandomNumberGenerator) -> Node3D:
	for b: Array in ROCK_BOULDERS:
		var r: float = b[2] * rng.randf_range(0.94, 1.06)
		var h: float = b[3] * rng.randf_range(0.94, 1.06)
		kit.add("rock", _rough(_block(rng, r, h, 7), rng, r * 0.08), ModelKit.at(b[0], -0.04, b[1], rng.randf() * TAU),
			color.lightened(rng.randf_range(-0.08, 0.06)))
	for k in rng.randi_range(7, 9):
		var a := rng.randf() * TAU
		var at := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.62, 0.85)
		var s := rng.randf_range(0.03, 0.075)
		kit.add("rock", _lump(rng, s, 5, 3, 0.2), ModelKit.at(at.x, s * 0.4, at.z, rng.randf() * TAU),
			color.lerp(accent, rng.randf_range(0.0, 0.4)))
	return kit.build({"rock": ModelKit.material(Color.WHITE, 0.9)})


## A strip of sulfur crust down the side of the block standing at `base` (its top centre) with radius `r`, at
## angle `a` round it, from height `from` to the ground: lumps two abreast, wandering a little.
static func _crust_strip(kit: ModelKit, rng: RandomNumberGenerator, base: Vector3, r: float, a: float,
		from: float) -> void:
	var y := from
	while y > 0.04:
		for side: float in [-1.0, 1.0]:
			var turn := a + side * rng.randf_range(0.1, 0.22)
			var spot := base + Vector3(cos(turn), 0.0, sin(turn)) * r * _block_profile(y / base.y) * 1.03
			var size := rng.randf_range(0.11, 0.17)
			kit.add("sulfur", _lump(rng, size, 5, 3, 0.22),
				ModelKit.at(spot.x, y - side * 0.04, spot.z, rng.randf() * TAU), _shade(rng, 0.12))
		y -= rng.randf_range(0.13, 0.18)
		a += rng.randf_range(-0.12, 0.12)


## A near-white vertex tint, up to `dark` darker, so parts sharing a coloured material differ a little.
static func _shade(rng: RandomNumberGenerator, dark: float) -> Color:
	return Color.WHITE.darkened(rng.randf_range(0.0, dark))


## How wide a `block` is at `f` of its height, as a share of its radius: wider low down, narrower at the top.
static func _block_profile(f: float) -> float:
	return lerpf(0.95, 1.08, f / 0.3) if f < 0.3 else lerpf(1.08, 0.8, (f - 0.3) / 0.7)


## A faceted rock block standing on the ground: an irregular `sides`-gon of about `r` that bulges a little a
## third of the way up, narrows to a flat top at `h` and has its top edge chamfered.
static func _block(rng: RandomNumberGenerator, r: float, h: float, sides: int) -> ModelKit.Geo:
	var dirs: Array[Vector2] = []
	for i in sides:
		var a := (i + rng.randf_range(-0.25, 0.25)) * TAU / sides
		dirs.append(Vector2(cos(a), sin(a)) * rng.randf_range(0.82, 1.15))
	var ring := func(scale: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for d: Vector2 in dirs:
			pts.append(d * scale)
		return pts
	var mid_h := h * 0.3
	var edge := minf(0.07, h * 0.15)
	var g := ModelKit.loft(ring.call(r * _block_profile(0.0)), ring.call(r * _block_profile(0.3)), mid_h, false)
	var upper := ModelKit.loft(ring.call(r * _block_profile(0.3)), ring.call(r * 0.8), h - mid_h - edge, false)
	var cap := ModelKit.loft(ring.call(r * 0.8), ring.call(r * 0.8 - edge * 1.3), edge, true)
	for part: Array in [[upper, mid_h], [cap, h - edge]]:
		var geo: ModelKit.Geo = part[0]
		for i in geo.verts.size():
			geo.verts[i].y += part[1]
		g.merge(geo)
	return g


## A Geo from `faces` (triangles as Mesh.get_faces gives them), each turned to face away from `center`.
static func _geo(faces: PackedVector3Array, center := Vector3.ZERO) -> ModelKit.Geo:
	var verts := PackedVector3Array()
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-12:
			continue
		var inward := n.dot((a + b + c) / 3.0 - center) < 0.0
		verts.append(a)
		verts.append(c if inward else b)
		verts.append(b if inward else c)
	var g := ModelKit.Geo.new()
	g.verts = verts
	g.uvs.resize(verts.size())
	return g


## A rough faceted lump of `radius`, centred on the origin.
static func _lump(rng: RandomNumberGenerator, radius: float, segments: int, rings: int,
		roughness: float) -> ModelKit.Geo:
	var ball := _unit_ball(segments, rings)
	var amount := radius * roughness
	var corners: PackedVector3Array = (ball["corners"] as PackedVector3Array).duplicate() # the kept ball stays round
	for i in corners.size():
		corners[i] = corners[i] * radius + Vector3(rng.randf_range(-amount, amount),
			rng.randf_range(-amount, amount) * 0.6, rng.randf_range(-amount, amount))
	var faces := PackedVector3Array()
	for i: int in ball["faces"]:
		faces.append(corners[i])
	return _geo(faces)


## The sphere of radius 1 every lump of that many `segments` and `rings` starts from: its distinct `corners`, in the
## order its triangles first use them, and `faces`, three corner indices a triangle. Made once and kept.
static func _unit_ball(segments: int, rings: int) -> Dictionary:
	var key := Vector2i(segments, rings)
	if not _unit_balls.has(key):
		var ball := SphereMesh.new()
		ball.radial_segments = segments
		ball.rings = rings
		ball.radius = 1.0
		ball.height = 2.0
		var index := {}
		var corners := PackedVector3Array()
		var faces := PackedInt32Array()
		for v: Vector3 in ball.get_faces():
			var place := v.snapped(Vector3.ONE * 0.001)
			if not index.has(place):
				index[place] = corners.size()
				corners.append(v)
			faces.append(index[place])
		_unit_balls[key] = {"corners": corners, "faces": faces}
	return _unit_balls[key]


## An open-bottomed crystal standing on the origin: a `sides`-sided prism narrowing to `taper` of its width, then
## to a tip at `height`; the tip takes `tip_share` of the height.
static func _crystal(radius: float, height: float, sides: int, tip_share := 0.28, taper := 0.85) -> ModelKit.Geo:
	var g := ModelKit.Geo.new()
	var shaft := height * (1.0 - tip_share)
	var tip := Vector3.UP * height
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides)) * radius
		var b := Vector3(cos(TAU * (i + 1) / sides), 0.0, sin(TAU * (i + 1) / sides)) * radius
		var a_top := a * taper + Vector3.UP * shaft
		var b_top := b * taper + Vector3.UP * shaft
		var side := (a + b) * 0.5
		g.quad(a, b, b_top, a_top, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, side)
		g.tri(a_top, b_top, tip, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, side + Vector3.UP * radius)
	return g


## `n` directions round the middle, each turned and stretched a little at random (up to `jitter`), for irregular
## rings.
static func _wobble(rng: RandomNumberGenerator, n: int, jitter: float) -> Array[Vector2]:
	var dirs: Array[Vector2] = []
	for i in n:
		var a := (i + rng.randf_range(-0.25, 0.25)) * TAU / n
		dirs.append(Vector2(cos(a), sin(a)) * rng.randf_range(1.0 - jitter, 1.0 + jitter))
	return dirs


## `geo` moved up by `y` (in place) and returned.
static func _lifted(geo: ModelKit.Geo, y: float) -> ModelKit.Geo:
	for i in geo.verts.size():
		geo.verts[i].y += y
	return geo
