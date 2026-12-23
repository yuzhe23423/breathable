class_name NorthCap
extends Node3D
## A region (a `world.regions` entry: Erebus Montes, Phlegra Montes, Amazonis Planitia) as a place: a toast
## naming it when the player walks in, a toast naming the home crater (Arcadia Planitia) when they walk
## back down its pass into it, the wind-swept cold (the region's warmth drain multiplier) while they stay, talus heaped at the foot of its massifs, and its
## response to the terraform meter: the exposed glacier ice of the scarp bands thins (the ground
## shader's `cap_thaw`) and meltwater channels run down the aprons, a stretch at a time. Talus
## and channels are laid out once from the look-only generator and have no collision. The massifs,
## aprons and scarps themselves are terrain (`Terrain`, the region's `ice` block). A `plains` region has
## no massifs: its terraform response is wet flow hollows (the same `cap_thaw`), moss gathering in them
## (the ground shader's `hollow_moss`, its `plains.moss` range) and puddles filling them one by one
## (`plains.puddles`); its `plains.olympus` block puts Olympus Mons on the horizon.
##
## Implements: design/gdd/expansion.md (Core Rules 2, 9 and 10), stories 015, 020 and 021.

## Keys the `north_cap` tuning block carries.
const KEYS: Array[String] = ["exit_margin", "thaw", "channels", "shards"]
## Keys of `north_cap.thaw`.
const THAW_KEYS: Array[String] = ["from", "to", "strength", "color", "moss_scale"]
## Keys of `north_cap.channels`.
const CHANNEL_KEYS: Array[String] = ["count", "start_radius", "segments", "segment_length", "width", "turn_deg",
	"max_drop", "from", "to", "grow", "lift", "color", "flow"]
## Keys of `north_cap.shards` (their colours are the region's `shard_colors`).
const SHARD_KEYS: Array[String] = ["per_cliff", "spread", "height", "width", "tilt_deg", "sink"]
## Keys of a plains region's `plains.puddles`.
const PUDDLE_KEYS: Array[String] = ["count", "tries", "min_hollow", "size", "aspect", "from", "to", "grow", "lift", "color"]
## Talus takes this many of the boulder shapes at each region.
const TALUS_SHAPES := 3
## A channel's mesh has this many steps to a segment, and reaches this far past the water's width so its banks can fray.
const CHANNEL_STEPS := 3
const BANK_REACH := 1.5
## Percent one stretch of a channel takes to fill, in segments' worth of its length.
const STRETCH_TAKES := 3.0
const PUDDLE_RINGS := 3
const PUDDLE_SIDES := 18

## True while the player is in the region (entered inside `cap_radius`, left past it plus `exit_margin`).
var inside: bool = false

var _returning: bool = false
var _last_along: float = 0.0
var _home_line: float
var _max_stride: float

var _cfg: Dictionary
var _region: Dictionary
var _toast: Dictionary
var _home: Dictionary
var _terrain: Terrain
var _player: Player
var _ground: ShaderMaterial
var _cap: Vector2
var _radius: float
## What the region's meltwater (channels or puddles) is drawn with, and the percent the first of it comes at.
var _melt := MeshInstance3D.new()
var _melt_from: float


## `cfg` is the shared `north_cap` tuning block, `region` this region's `world.regions` entry, `toast`
## the toast_notes.json entry its `toast` key names, `home` the `home` entry, `rng` the look-only
## generator and `ground` the ground material (shared by every region, so they all set the same thaw).
## Follows `terraform`'s published percent from here on.
func setup(cfg: Dictionary, region: Dictionary, toast: Dictionary, home: Dictionary, terrain: Terrain,
		rng: RandomNumberGenerator, terraform: Terraform, player: Player, ground: ShaderMaterial) -> void:
	_cfg = cfg
	_region = region
	_toast = toast
	_home = home
	_terrain = terrain
	_player = player
	_ground = ground
	_cap = Vector2(region["cap_x"], region["cap_z"])
	_radius = region["cap_radius"]
	_home_line = region["pass_start"]
	_max_stride = region["pass_wall"]
	_ground.set_shader_parameter("thaw_strength", cfg["thaw"]["strength"])
	_ground.set_shader_parameter("thaw_color", Color(cfg["thaw"]["color"]))
	_ground.set_shader_parameter("cap_moss_scale", cfg["thaw"]["moss_scale"])
	if region["kind"] == "plains":
		_build_puddles(region["plains"]["puddles"], rng)
	else:
		_build_shards(region["ice"]["cliffs"], rng)
		_build_channels(rng)
	_on_look_applied(terraform.percent)
	terraform.look_applied.connect(_on_look_applied)


## Bends everything built here, which was laid out in the flat local map, onto the round planet through `frame`: every
## rock whole, the meltwater corner by corner.
func wrap_onto(frame: SiteFrame) -> void:
	for part in get_children():
		if part is MultiMeshInstance3D:
			frame.wrap_multimesh(part as MultiMeshInstance3D)
	if _melt.mesh == null:
		return
	var arrays := _melt.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		normals[i] = frame.basis_at(points[i]).y
		points[i] = frame.to_world(points[i])
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var bent := ArrayMesh.new()
	bent.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_melt.mesh = bent
	_melt.global_transform = Transform3D.IDENTITY


func _process(_delta: float) -> void:
	var d := _player.site_feet().distance_to(_cap)
	if not inside and d <= _radius:
		inside = true
		_player.toasts.push(_toast["header"], _toast["body"])
		_player.needs.region_warmth_mult = float(_region["warmth_mult"])
	elif inside and d > _radius + float(_cfg["exit_margin"]):
		inside = false
		_returning = true
		_player.needs.region_warmth_mult = 1.0
	# The home toast needs a walk down the pass after leaving the region: crossing the crater-side
	# mouth inward by less than a stride. A respawn jumps further, and clears the flag silently.
	var along := _player.site_feet().dot(_cap.normalized())
	if along < _home_line:
		if _returning and _last_along >= _home_line and _last_along - along < _max_stride:
			_player.toasts.push(_home["header"], _home["body"])
		_returning = false
	_last_along = along


func _on_look_applied(percent: float) -> void:
	var thaw: Dictionary = _cfg["thaw"]
	_ground.set_shader_parameter("cap_thaw", clampf((percent - float(thaw["from"])) / (float(thaw["to"]) - float(thaw["from"])), 0.0, 1.0))
	if _region["kind"] == "plains":
		var moss: Dictionary = _region["plains"]["moss"]
		_ground.set_shader_parameter("hollow_moss", clampf((percent - float(moss["from"])) / (float(moss["to"]) - float(moss["from"])), 0.0, 1.0))
	_melt.visible = percent > _melt_from
	(_melt.material_override as ShaderMaterial).set_shader_parameter(&"percent", percent)


## Talus heaped along both long sides of every massif: broken blocks, half sunk, the big ones closest in.
func _build_shards(cliffs: Array, rng: RandomNumberGenerator) -> void:
	var cfg: Dictionary = _cfg["shards"]
	var palette: Array = _region["shard_colors"]
	var heaps: Array[RockRows] = []
	for k in TALUS_SHAPES:
		heaps.append(RockRows.new())
	var tilt := deg_to_rad(cfg["tilt_deg"])
	for cliff: Dictionary in cliffs:
		var at := Vector2(cliff["x"], cliff["z"])
		var radial := (at - _cap).normalized()
		var tangent := Vector2(-radial.y, radial.x)
		for n in int(cfg["per_cliff"]):
			var side := 1.0 if n % 2 == 0 else -1.0
			var out := rng.randf()
			var p := at + radial * side * (float(cliff["width"]) * 0.5 + out * float(cfg["spread"])) \
				+ tangent * rng.randf_range(-0.5, 0.5) * float(cliff["length"])
			var big := rng.randf() * (1.0 - out)
			var tall := lerpf(cfg["height"][0], cfg["height"][1], big)
			var wide := lerpf(cfg["width"][0], cfg["width"][1], big) * rng.randf_range(0.85, 1.2)
			var lean := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf() * tilt)
			var ground := _terrain.height_at(p.x, p.y)
			var lift := tall * (0.42 - float(cfg["sink"]))
			var tint := Surfaces.ground_tone(Color(palette[rng.randi() % palette.size()])).lightened(rng.randf_range(0.0, 0.12))
			var dust: Color = _terrain.face_look(Vector3(p.x, ground, p.y), 1.0, 0.0)[0]
			var form := lean * Basis.from_scale(Vector3(wide, tall, wide * rng.randf_range(0.7, 1.0)))
			heaps[n % TALUS_SHAPES].add(Transform3D(form, Vector3(p.x, ground + lift, p.y)), tint, dust, -lift)
	for k in TALUS_SHAPES:
		add_child(heaps[k].node(RockShapes.shape(RockShapes.Size.BOULDER, k * 2 + 1), Surfaces.rock()))


## Channels start at random spots and wander outward (down the aprons) segment by segment, ending
## early where the ground drops or climbs more than `max_drop` in one segment (a massif or scarp).
func _build_channels(rng: RandomNumberGenerator) -> void:
	var cfg: Dictionary = _cfg["channels"]
	var count := int(cfg["count"])
	var seg_count := int(cfg["segments"])
	var length: float = cfg["segment_length"]
	var turn := deg_to_rad(cfg["turn_deg"])
	var span := float(cfg["to"]) - float(cfg["grow"]) - float(cfg["from"])
	var per_segment := float(cfg["grow"]) / seg_count
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var laid := 0
	for c in count:
		var angle := rng.randf() * TAU
		var p := _cap + Vector2.from_angle(angle) * rng.randf_range(cfg["start_radius"][0], cfg["start_radius"][1])
		var start := float(cfg["from"]) + span * (c + rng.randf()) / count
		var course := PackedVector2Array([p])
		for k in seg_count:
			angle += rng.randf_range(-turn, turn)
			var q := p + Vector2.from_angle(angle) * length
			if absf(_terrain.height_at(q.x, q.y) - _terrain.height_at(p.x, p.y)) > float(cfg["max_drop"]):
				break
			course.append(q)
			p = q
		if course.size() > 1:
			laid = _lay_channel(tool, laid, course, start, per_segment, cfg)
	_add_melt(tool, laid, cfg, per_segment * STRETCH_TAKES, float(cfg["flow"]))


# Drapes the smoothed line through `course` over the ground as a ribbon, narrow at its spring; returns the vertices laid.
func _lay_channel(tool: SurfaceTool, first: int, course: PackedVector2Array, start: float, per_segment: float, cfg: Dictionary) -> int:
	var rows := (course.size() - 1) * CHANNEL_STEPS + 1
	var half := float(cfg["width"]) * 0.5 * BANK_REACH
	for row in rows:
		var k := mini(floori(float(row) / CHANNEL_STEPS), course.size() - 2)
		var t := float(row) / CHANNEL_STEPS - k
		var before := course[maxi(k - 1, 0)]
		var after := course[mini(k + 2, course.size() - 1)]
		var at := course[k].cubic_interpolate(course[k + 1], before, after, t)
		var ahead := course[k].cubic_interpolate(course[k + 1], before, after, t + 0.05) - at
		var side := Vector2(-ahead.y, ahead.x).normalized()
		var wide := half * smoothstep(-0.6, 2.0, float(row) / CHANNEL_STEPS)
		for column: int in [-1, 0, 1]:
			var p := at + side * wide * column
			_lay_point(tool, p, float(cfg["lift"]), Vector2(absi(column), float(row) / CHANNEL_STEPS * float(cfg["segment_length"])),
				start + per_segment * row / CHANNEL_STEPS)
	for row in rows - 1:
		for column in 2:
			var a := first + row * 3 + column
			for corner: int in [a, a + 3, a + 1, a + 1, a + 3, a + 4]:
				tool.add_index(corner)
	return first + rows * 3


## Puddles at random spots deep enough in a flow hollow (`min_hollow`), each filling in over `grow`
## percent at its own point of the from..to range; spots that never find a hollow are dropped.
func _build_puddles(cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var count := int(cfg["count"])
	var from: float = cfg["from"]
	var span := float(cfg["to"]) - float(cfg["grow"]) - from
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var laid := 0
	for c in count:
		for i in int(cfg["tries"]):
			var p := _cap + Vector2.from_angle(rng.randf() * TAU) * _radius * sqrt(rng.randf())
			if _terrain.hollow_at(p.x, p.y) < float(cfg["min_hollow"]):
				continue
			var size := rng.randf_range(cfg["size"][0], cfg["size"][1])
			laid = _lay_puddle(tool, laid, p, rng.randf() * TAU, Vector2(size, size * float(cfg["aspect"])) * 0.5 * BANK_REACH,
				from + span * (c + rng.randf()) / count, float(cfg["lift"]))
			break
	_add_melt(tool, laid, cfg, float(cfg["grow"]), 0.0)


# Drapes an oval pool of half-widths `reach`, turned by `turn`, over the ground at `p`; returns the vertices laid.
func _lay_puddle(tool: SurfaceTool, first: int, p: Vector2, turn: float, reach: Vector2, start: float, lift: float) -> int:
	for ring in PUDDLE_RINGS + 1:
		for side in PUDDLE_SIDES:
			var out := float(ring) / PUDDLE_RINGS
			var way := Vector2.from_angle(TAU * side / PUDDLE_SIDES) * reach * out
			_lay_point(tool, p + way.rotated(turn), lift, Vector2(out, 0.0), start)
	for ring in PUDDLE_RINGS:
		for side in PUDDLE_SIDES:
			var a := first + ring * PUDDLE_SIDES + side
			var b := first + ring * PUDDLE_SIDES + (side + 1) % PUDDLE_SIDES
			for corner: int in [a, a + PUDDLE_SIDES, b, b, a + PUDDLE_SIDES, b + PUDDLE_SIDES]:
				tool.add_index(corner)
	return first + (PUDDLE_RINGS + 1) * PUDDLE_SIDES


# One corner of the meltwater `lift` metres over the ground at `p`; `uv` and `start` as the rill shader reads them.
func _lay_point(tool: SurfaceTool, p: Vector2, lift: float, uv: Vector2, start: float) -> void:
	tool.set_uv(uv)
	tool.set_uv2(Vector2(start, 0.0))
	tool.set_normal(Vector3.UP)
	tool.add_vertex(Vector3(p.x, _terrain.height_at(p.x, p.y) + lift, p.y))


func _add_melt(tool: SurfaceTool, laid: int, cfg: Dictionary, takes: float, flow: float) -> void:
	_melt_from = cfg["from"]
	if laid > 0:
		_melt.mesh = tool.commit()
	_melt.material_override = Surfaces.rill(Color(cfg["color"]), takes, flow)
	_melt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_melt)
