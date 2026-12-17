class_name NorthCap
extends Node3D
## A region (a `world.regions` entry: Erebus Montes, Phlegra Montes, Amazonis Planitia) as a place: a toast
## naming it when the player walks in, a toast naming the home crater (Arcadia Planitia) when they walk
## back down its pass into it, the wind-swept cold (the region's warmth drain multiplier) while they stay, talus heaped at the foot of its massifs, and its
## response to the terraform meter: the exposed glacier ice of the scarp bands thins (the ground
## shader's `cap_thaw`) and teal meltwater channels run down the aprons, a segment at a time. Talus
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
	"max_drop", "from", "to", "grow", "lift", "colors", "roughness"]
## Keys of `north_cap.shards` (their colours are the region's `shard_colors`).
const SHARD_KEYS: Array[String] = ["per_cliff", "spread", "height", "width", "tilt_deg", "roughness"]
## Keys of a plains region's `plains.puddles`.
const PUDDLE_KEYS: Array[String] = ["count", "tries", "min_hollow", "size", "aspect", "from", "to", "grow", "lift",
	"colors", "roughness"]
const SHARD_SINK := 0.4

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
## The site's frame its talus, channels and puddles are placed through (flat until home is wrapped onto the planet).
var frame := SiteFrame.flat()
var _player: Player
var _ground: ShaderMaterial
var _cap: Vector2
var _radius: float
var _channels: MultiMesh
var _segments: Array[Transform3D] = []
var _seg_start := PackedFloat32Array()
var _seg_shown := PackedFloat32Array()
var _seg_grow: float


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
	for i in _segments.size():
		var f := smoothstep(0.0, 1.0, clampf((percent - _seg_start[i]) / _seg_grow, 0.0, 1.0))
		if f == _seg_shown[i]:
			continue
		_seg_shown[i] = f
		_channels.set_instance_transform(i, frame.transform_of(Transform3D(_segments[i].basis * f, _segments[i].origin)))


## Talus blocks heaped along both long sides of every massif.
func _build_shards(cliffs: Array, rng: RandomNumberGenerator) -> void:
	var cfg: Dictionary = _cfg["shards"]
	var palette: Array = _region["shard_colors"]
	var xforms: Array[Transform3D] = []
	var colors := PackedColorArray()
	var tilt := deg_to_rad(cfg["tilt_deg"])
	for cliff: Dictionary in cliffs:
		var at := Vector2(cliff["x"], cliff["z"])
		var radial := (at - _cap).normalized()
		var tangent := Vector2(-radial.y, radial.x)
		for n in int(cfg["per_cliff"]):
			var side := 1.0 if n % 2 == 0 else -1.0
			var p := at + radial * side * (float(cliff["width"]) * 0.5 + rng.randf() * float(cfg["spread"])) \
				+ tangent * rng.randf_range(-0.5, 0.5) * float(cliff["length"])
			var height := rng.randf_range(cfg["height"][0], cfg["height"][1])
			var width := rng.randf_range(cfg["width"][0], cfg["width"][1])
			var lean := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf() * tilt)
			xforms.append(Transform3D(lean * Basis.from_scale(Vector3(width, height, width * 0.7)),
				Vector3(p.x, _terrain.height_at(p.x, p.y) - SHARD_SINK, p.y)))
			colors.append(Color(palette[rng.randi() % palette.size()]))
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.5
	spike.height = 1.0
	spike.radial_segments = 4
	spike.rings = 1
	var mesh := FlatMesh.flatten(spike)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i] * Transform3D(Basis(), Vector3(0.0, 0.5, 0.0)))
		mm.set_instance_color(i, colors[i])
	_add_multimesh(mm, cfg["roughness"], GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


## Channels start at random spots and wander outward (down the aprons) segment by segment, ending
## early where the ground drops or climbs more than `max_drop` in one segment (a massif or scarp).
func _build_channels(rng: RandomNumberGenerator) -> void:
	var cfg: Dictionary = _cfg["channels"]
	var palette: Array = cfg["colors"]
	var count := int(cfg["count"])
	var seg_count := int(cfg["segments"])
	var length: float = cfg["segment_length"]
	var turn := deg_to_rad(cfg["turn_deg"])
	var from: float = cfg["from"]
	var span := float(cfg["to"]) - float(cfg["grow"]) - from
	_seg_grow = float(cfg["grow"]) / seg_count
	var colors := PackedColorArray()
	for c in count:
		var angle := rng.randf() * TAU
		var p := _cap + Vector2.from_angle(angle) * rng.randf_range(cfg["start_radius"][0], cfg["start_radius"][1])
		var start := from + span * (c + rng.randf()) / count
		var color := Color(palette[rng.randi() % palette.size()])
		for k in seg_count:
			angle += rng.randf_range(-turn, turn)
			var q := p + Vector2.from_angle(angle) * length
			var a := Vector3(p.x, _terrain.height_at(p.x, p.y), p.y)
			var b := Vector3(q.x, _terrain.height_at(q.x, q.y), q.y)
			if absf(b.y - a.y) > float(cfg["max_drop"]):
				break
			var along := (b - a).normalized()
			var across := Vector3.UP.cross(along).normalized()
			var basis := Basis(across * float(cfg["width"]), along.cross(across).normalized(), along * length * 1.15)
			_segments.append(Transform3D(basis, (a + b) * 0.5 + Vector3.UP * float(cfg["lift"])))
			_seg_start.append(start + _seg_grow * k)
			_seg_shown.append(-1.0)
			colors.append(color)
			p = q
	var plate := BoxMesh.new()
	plate.size = Vector3(1.0, 0.03, 1.0)
	_add_growing(plate, colors, cfg["roughness"])


## Puddles at random spots deep enough in a flow hollow (`min_hollow`), each filling in over `grow`
## percent at its own point of the from..to range; spots that never find a hollow are dropped.
func _build_puddles(cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var palette: Array = cfg["colors"]
	var count := int(cfg["count"])
	var from: float = cfg["from"]
	var span := float(cfg["to"]) - float(cfg["grow"]) - from
	_seg_grow = cfg["grow"]
	var colors := PackedColorArray()
	for c in count:
		for i in int(cfg["tries"]):
			var p := _cap + Vector2.from_angle(rng.randf() * TAU) * _radius * sqrt(rng.randf())
			if _terrain.hollow_at(p.x, p.y) < float(cfg["min_hollow"]):
				continue
			var size := rng.randf_range(cfg["size"][0], cfg["size"][1])
			var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(size, 1.0, size * float(cfg["aspect"])))
			_segments.append(Transform3D(basis, Vector3(p.x, _terrain.height_at(p.x, p.y) + float(cfg["lift"]), p.y)))
			_seg_start.append(from + span * (c + rng.randf()) / count)
			_seg_shown.append(-1.0)
			colors.append(Color(palette[rng.randi() % palette.size()]))
			break
	var disc := CylinderMesh.new()
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = 0.03
	disc.radial_segments = 9
	disc.rings = 1
	_add_growing(disc, colors, cfg["roughness"])


## The multimesh of growing pieces (channel segments or puddles): one instance per `_segments` entry.
func _add_growing(mesh: Mesh, colors: PackedColorArray, roughness: float) -> void:
	_channels = MultiMesh.new()
	_channels.transform_format = MultiMesh.TRANSFORM_3D
	_channels.use_colors = true
	_channels.mesh = mesh
	_channels.instance_count = _segments.size()
	for i in _segments.size():
		_channels.set_instance_transform(i, _segments[i])
		_channels.set_instance_color(i, colors[i])
	_add_multimesh(_channels, roughness, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _add_multimesh(mm: MultiMesh, roughness: float, shadows: GeometryInstance3D.ShadowCastingSetting) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = roughness
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = shadows
	add_child(node)
