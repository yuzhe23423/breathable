class_name Growables
extends Node3D
## Scenery that comes and goes with the terraform meter a little at a time: frost melting off the ground, mist in the
## basin, pools rising in the hollows, lichen on stones, grass and shrubs. Frost, lichen and pools are `painted` by the
## ground and rock shaders. The others are kinds of instances: every instance has its own start inside its kind's percent range and
## grows over a short window, so the world changes between any two 5% steps instead of popping at stage lines. The
## graphics card works the growing out from one number, so a change of the meter costs next to nothing here. Layout is
## drawn once from a seed of the look-only generator, on the worker threads, and kept on disk (`BakeCache`). No
## collision, so nothing here blocks the player, mining or placement; instances under a placed machine are hidden.
##
## Implements: design/game-brief.md (Features item 7, Look and references), story 007.

## Keys every `scenery.kinds` entry carries.
const KIND_KEYS: Array[String] = ["shape", "where", "count", "clump", "clump_radius", "radius", "avoid_basin",
	"from", "to", "grow", "size", "aspect", "colors"]
## Extra keys each `where` rule reads from its kind.
const WHERE_KEYS: Dictionary[String, Array] = {"flat": ["max_slope"], "basin": ["y"]}
## Known `shape` values.
const SHAPES: Array[String] = ["tuft", "bush", "mist"]
## What the shaders paint, and the keys of each `scenery.painted` entry.
const PAINTED: Array[String] = ["frost", "lichen", "pools"]
const PAINTED_KEYS: Array[String] = ["from", "to"]
const TRIES := 30
const SLOPE_PROBE := 0.5
const STEM_SINK := 0.02
const MACHINE_MARGIN := 0.3
## Metres a side of the patches of ground whose plants are drawn together, and how far off each shape is drawn (0: always).
const PATCH := 28.0
const SEEN: Dictionary[String, float] = {"tuft": 72.0, "bush": 150.0}
## How far off (metres) each shape still casts a shadow; the others cast none.
const CASTS: Dictionary[String, float] = {"bush": 60.0}
## Mist thins out over this many metres before it reaches the eye.
const MIST_NEAR := 7.0
const BAKED_BY: Array[String] = ["res://src/terraform/growables.gd"]


## One kind of scenery: where its instances stand and what draws them.
class Kind:
	var shape: String
	var from: float
	var to: float
	var grow: float
	## Where each instance stands in the site's space, full grown.
	var base: Array[Transform3D] = []
	var colors: PackedColorArray
	## Per instance: the percent it starts at and one number of its own.
	var start: PackedFloat32Array
	var own: PackedFloat32Array
	var hidden: PackedByteArray
	## The MultiMeshes that draw it, and each instance's MultiMesh and row there.
	var patches: Array[MultiMesh] = []
	var patch_of: PackedInt32Array
	var row_of: PackedInt32Array
	var nodes: Array[MultiMeshInstance3D] = []
	var material: ShaderMaterial
	## The frame its instances are placed through (the site's).
	var frame := SiteFrame.flat()

	## Shows the kind as it is at `percent`.
	func apply(percent: float) -> void:
		for node in nodes:
			node.visible = percent > from
		if shape != "mist":
			material.set_shader_parameter(&"percent", percent)
			return
		for i in base.size():
			var f := smoothstep(0.0, 1.0, clampf((percent - start[i]) / grow, 0.0, 1.0))
			patches[patch_of[i]].set_instance_color(row_of[i], Color(colors[i], colors[i].a * f))

	## Shows or hides instance `i`.
	func set_hidden(i: int, on: bool) -> void:
		hidden[i] = 1 if on else 0
		patches[patch_of[i]].set_instance_custom_data(row_of[i], custom_of(i))

	## What the shaders read per instance: the percent it starts at and the percent it takes, its own number, 1 while shown.
	func custom_of(i: int) -> Color:
		return Color(start[i], grow, own[i], 1.0 - hidden[i])

	## World transform of instance `i` grown to `f` (0..1): its layout scaled, placed through `frame`.
	func instance_transform(i: int, f: float) -> Transform3D:
		return frame.transform_of(Transform3D(base[i].basis * f, base[i].origin))


## The site's frame every plant and pool is placed through (set before `setup`).
var frame := SiteFrame.flat()
var _kinds: Array[Kind] = []
var _painted: Dictionary
var _ground: ShaderMaterial
var _terrain: Terrain
var _machines: Machines
var _basin_at: Vector2
var _basin_radius: float
## Keep-clear circles as (x, z, radius).
var _clear: Array[Vector3] = []


## `cfg` is the `scenery` tuning block, `world` and `deposits` the matching blocks (basin, keep-clear spots); takes one
## draw from `rng` (the look-only generator). Frost and pools are painted on `ground`. Follows `terraform`'s published percent from
## here on.
func setup(cfg: Dictionary, world: Dictionary, deposits: Dictionary, terrain: Terrain, rng: RandomNumberGenerator,
		terraform: Terraform, machines: Machines, ground: ShaderMaterial) -> void:
	_terrain = terrain
	_machines = machines
	_ground = ground
	_painted = cfg["painted"]
	_basin_at = Vector2(world["basin"]["x"], world["basin"]["z"])
	_basin_radius = world["basin"]["radius"]
	_clear.append(Vector3(0.0, 0.0, cfg["clear_habitat"]))
	for entry: Dictionary in deposits["fixed"]:
		_clear.append(Vector3(entry["x"], entry["z"], cfg["clear_deposit"]))
	for area: Dictionary in deposits["areas"]:
		_clear.append(Vector3(area["x"], area["z"], float(area["radius"]) + float(cfg["clear_deposit"])))
	var layout_seed := rng.randi()
	var made_for := terrain.bake_key([cfg["kinds"], _clear, layout_seed], BAKED_BY)
	var baked: Variant = BakeCache.fetch("plants-home", made_for)
	if baked == null:
		baked = _lay_out(cfg["kinds"], layout_seed)
		BakeCache.store("plants-home", made_for, baked)
	for name: String in cfg["kinds"]:
		_kinds.append(_build_kind(cfg["kinds"][name], baked[name]))
	_on_look_applied(terraform.percent)
	terraform.look_applied.connect(_on_look_applied)
	machines.machine_added.connect(_on_machine_added)
	machines.machine_removed.connect(_on_machine_removed)


func _on_look_applied(percent: float) -> void:
	for kind: Kind in _kinds:
		kind.apply(percent)
	_ground.set_shader_parameter(&"frost_lying", 1.0 - _painted_share("frost", percent))
	_ground.set_shader_parameter(&"pools", _painted_share("pools", percent))
	Surfaces.set_lichen(_painted_share("lichen", percent))


# How far `percent` is through the range of the painted scenery `id`, 0..1.
func _painted_share(id: String, percent: float) -> float:
	var range_of: Dictionary = _painted[id]
	return clampf(inverse_lerp(float(range_of["from"]), float(range_of["to"]), percent), 0.0, 1.0)


func _on_machine_added(entry: Dictionary) -> void:
	for kind: Kind in _kinds:
		if kind.shape != "mist":
			_hide_under(kind, entry)


## Shows again what a removed machine covered, unless another machine still covers it.
func _on_machine_removed(_entry: Dictionary) -> void:
	for kind: Kind in _kinds:
		for i in kind.base.size():
			if kind.hidden[i] == 1:
				kind.set_hidden(i, false)
		if kind.shape != "mist":
			for entry: Dictionary in _machines.list:
				_hide_under(kind, entry)


func _hide_under(kind: Kind, entry: Dictionary) -> void:
	var half := _machines.size_of(entry["id"]) * 0.5 + MACHINE_MARGIN
	for i in kind.base.size():
		var at := kind.base[i].origin
		if absf(at.x - float(entry["x"])) < half and absf(at.z - float(entry["z"])) < half:
			kind.set_hidden(i, true)


# Where every instance of every kind stands: per kind the lists `forms`, `own`, `tints` (numbers of its colours) and `starts`.
func _lay_out(kinds: Dictionary, layout_seed: int) -> Dictionary:
	var names: Array = kinds.keys()
	var laid: Array[Dictionary] = []
	for k in names.size():
		laid.append({})
	var job := func(k: int) -> void:
		var gen := RandomNumberGenerator.new()
		gen.seed = layout_seed + k
		_lay_kind(kinds[names[k]], gen, laid[k])
	BakeCache.for_each(names.size(), job)
	var out := {}
	for k in names.size():
		out[names[k]] = laid[k]
	return out


func _lay_kind(cfg: Dictionary, gen: RandomNumberGenerator, into: Dictionary) -> void:
	var forms: Array[Transform3D] = []
	var own := PackedFloat32Array()
	var tints := PackedInt32Array()
	var starts := PackedFloat32Array()
	var spots := _scatter(cfg, gen)
	var from := float(cfg["from"])
	var span := float(cfg["to"]) - float(cfg["grow"]) - from
	for i in spots.size():
		own.append(gen.randf())
		forms.append(_instance_transform(cfg, spots[i], gen))
		tints.append(gen.randi())
		# Starts are stratified across the range so every slice of it has something growing.
		starts.append(from + span * (float(i) + gen.randf()) / float(spots.size()))
	into["forms"] = forms
	into["own"] = own
	into["tints"] = tints
	into["starts"] = starts


## Clump centres anywhere in `radius` (or the basin centre for `basin`), members around them.
func _scatter(cfg: Dictionary, gen: RandomNumberGenerator) -> PackedVector2Array:
	var spots := PackedVector2Array()
	var in_basin: bool = String(cfg["where"]) == "basin"
	for c in int(cfg["count"]):
		var centre := _basin_at
		if not in_basin:
			centre = Vector2.INF
			for t in TRIES:
				var p := _in_disc(cfg["radius"], gen)
				if _fits(p, cfg):
					centre = p
					break
			if not centre.is_finite():
				continue
		for m in int(cfg["clump"]):
			for t in TRIES:
				var p := centre + _in_disc(cfg["clump_radius"], gen) if m > 0 or in_basin else centre
				if in_basin or _fits(p, cfg):
					spots.append(p)
					break
	return spots


func _in_disc(radius: float, gen: RandomNumberGenerator) -> Vector2:
	return Vector2.from_angle(gen.randf() * TAU) * radius * sqrt(gen.randf())


func _fits(p: Vector2, cfg: Dictionary) -> bool:
	if p.length() > float(cfg["radius"]) or (cfg["avoid_basin"] and p.distance_to(_basin_at) < _basin_radius):
		return false
	for c: Vector3 in _clear:
		if p.distance_to(Vector2(c.x, c.y)) < c.z:
			return false
	return String(cfg["where"]) != "flat" or 1.0 - _normal_at(p).y <= float(cfg["max_slope"])


func _normal_at(p: Vector2) -> Vector3:
	var dx := _terrain.height_at(p.x - SLOPE_PROBE, p.y) - _terrain.height_at(p.x + SLOPE_PROBE, p.y)
	var dz := _terrain.height_at(p.x, p.y - SLOPE_PROBE) - _terrain.height_at(p.x, p.y + SLOPE_PROBE)
	return Vector3(dx, 2.0 * SLOPE_PROBE, dz).normalized()


func _instance_transform(cfg: Dictionary, p: Vector2, gen: RandomNumberGenerator) -> Transform3D:
	var size := gen.randf_range(cfg["size"][0], cfg["size"][1])
	var aspect: float = cfg["aspect"]
	var yaw := Basis(Vector3.UP, gen.randf() * TAU)
	if String(cfg["shape"]) == "mist":
		var y := gen.randf_range(cfg["y"][0], cfg["y"][1])
		return Transform3D(Basis.from_scale(Vector3(size, size * aspect, 1.0)), Vector3(p.x, y, p.y))
	# Plants lean a little with the slope, but mostly grow straight up.
	var lean := Basis(Quaternion(Vector3.UP, Vector3.UP.slerp(_normal_at(p), 0.35)))
	return Transform3D(lean * yaw * Basis.from_scale(Vector3(size, size * aspect, size)),
		Vector3(p.x, _terrain.height_at(p.x, p.y) - STEM_SINK, p.y))


func _build_kind(cfg: Dictionary, laid: Dictionary) -> Kind:
	var kind := Kind.new()
	kind.shape = cfg["shape"]
	kind.from = cfg["from"]
	kind.to = cfg["to"]
	kind.grow = cfg["grow"]
	kind.frame = frame
	kind.material = _material(cfg)
	kind.start = laid["starts"]
	kind.own = laid["own"]
	var palette: Array[Color] = []
	for color: String in cfg["colors"]:
		palette.append(Color(color))
	var tints: PackedInt32Array = laid["tints"]
	var whole := not SEEN.has(kind.shape)
	var rows: Dictionary[Vector2i, PackedInt32Array] = {}
	for form: Transform3D in laid["forms"]:
		var i := kind.base.size()
		kind.base.append(form)
		kind.colors.append(palette[posmod(tints[i], palette.size())])
		var place := Vector2i.ZERO if whole else Vector2i(floori(form.origin.x / PATCH), floori(form.origin.z / PATCH))
		if not rows.has(place):
			rows[place] = PackedInt32Array()
		rows[place].append(i)
	kind.hidden.resize(kind.base.size())
	kind.patch_of.resize(kind.base.size())
	kind.row_of.resize(kind.base.size())
	for place in rows:
		_build_patch(kind, rows[place])
	return kind


# One MultiMesh for the instances `rows` of `kind`.
func _build_patch(kind: Kind, rows: PackedInt32Array) -> void:
	var box := AABB(kind.base[rows[0]].origin, Vector3.ZERO)
	var tallest := 0.0
	for i in rows:
		box = box.expand(kind.base[i].origin)
		tallest = maxf(tallest, kind.base[i].basis.y.length())
	# The node stands in the middle of its plants, so how far off it is says how far off they are.
	var stand := frame.transform_of(Transform3D(Basis(), box.get_center()))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = _shape_mesh(kind.shape, kind.patches.size())
	many.instance_count = rows.size()
	var back := stand.affine_inverse()
	for row in rows.size():
		var i := rows[row]
		kind.patch_of[i] = kind.patches.size()
		kind.row_of[i] = row
		many.set_instance_transform(row, back * kind.instance_transform(i, 1.0))
		many.set_instance_color(row, kind.colors[i])
		many.set_instance_custom_data(row, kind.custom_of(i))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = kind.material
	node.transform = stand
	# Each plant has shrunk to nothing `SEEN` metres off, the whole patch once its nearest one has.
	node.visibility_range_end = SEEN[kind.shape] + box.size.length() * 0.5 if SEEN.has(kind.shape) else 0.0
	# The shapes are 1 m high; the engine takes how far off a plainer one will do from the node, not from each plant.
	node.lod_bias = tallest
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	kind.patches.append(many)
	kind.nodes.append(node)
	if CASTS.has(kind.shape):
		# A shadow needs no more than the plain stand-in of each plant.
		var shadow := MultiMeshInstance3D.new()
		shadow.multimesh = many
		shadow.material_override = kind.material
		shadow.transform = stand
		shadow.lod_bias = 0.0
		shadow.visibility_range_end = CASTS[kind.shape]
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(shadow)
		kind.nodes.append(shadow)


func _shape_mesh(shape: String, pick: int) -> Mesh:
	match shape:
		"tuft":
			return PlantShapes.tuft(pick)
		"bush":
			return PlantShapes.bush(pick)
	return Surfaces.puff_mesh(1.0)


func _material(cfg: Dictionary) -> ShaderMaterial:
	match cfg["shape"]:
		"tuft", "bush":
			return Surfaces.leaf(SEEN[cfg["shape"]])
	var mist := Surfaces.puff().duplicate() as ShaderMaterial
	mist.set_shader_parameter(&"upright", true)
	mist.set_shader_parameter(&"near_fade", MIST_NEAR)
	return mist
