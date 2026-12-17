class_name Growables
extends Node3D
## Scenery that comes and goes with the terraform meter a little at a time: frost melting, mist
## in the basin, teal puddles, lichen, grass and shrubs. Each kind is one MultiMeshInstance3D;
## every instance has its own start inside the kind's percent range and grows (or melts, or fades
## in for mist) over a short window, so the world changes between any two 5% steps instead of
## popping at stage lines. Layout is drawn once from the look-only generator; instances are only
## rescaled when the meter has moved by `update_epsilon`. No collision, so nothing here blocks
## the player, mining or placement; instances under a placed machine are hidden.
##
## Implements: design/game-brief.md (Features item 7, Look and references), story 007.

## Keys every `scenery.kinds` entry carries.
const KIND_KEYS: Array[String] = ["shape", "where", "count", "clump", "clump_radius", "radius", "avoid_basin",
	"from", "to", "grow", "melt", "size", "aspect", "colors", "roughness"]
## Extra keys each `where` rule reads from its kind.
const WHERE_KEYS: Dictionary[String, Array] = {"anywhere": [], "flat": ["max_slope"], "slope": ["min_slope"],
	"low": ["probe", "dip"], "basin": ["y"]}
## Known `shape` values.
const SHAPES: Array[String] = ["plate", "blades", "bush", "billboard"]
const TRIES := 30
const SLOPE_PROBE := 0.5
const LOW_PROBES := 6
const PLATE_LIFT := 0.05
const STEM_SINK := 0.05
const MACHINE_MARGIN := 0.3


## One kind of scenery: its MultiMesh and the per-instance layout.
class Kind:
	var multimesh: MultiMesh
	var fade_alpha: bool
	var melt: bool
	var from: float
	var to: float
	var grow: float
	var base: Array[Transform3D] = []
	var colors: PackedColorArray
	var start: PackedFloat32Array
	var shown: PackedFloat32Array
	var hidden: PackedByteArray
	## The frame its instances are placed through (the site's).
	var frame := SiteFrame.flat()

	## Sets every instance to its look at `percent`, touching only those that changed.
	func apply(percent: float) -> void:
		for i in base.size():
			var f := clampf((percent - start[i]) / grow, 0.0, 1.0)
			if melt:
				f = 1.0 - f
			f = 0.0 if hidden[i] else smoothstep(0.0, 1.0, f)
			if f == shown[i]:
				continue
			shown[i] = f
			if fade_alpha:
				multimesh.set_instance_color(i, Color(colors[i], colors[i].a * f))
			else:
				multimesh.set_instance_transform(i, instance_transform(i, f))

	## World transform of instance `i` grown to `f` (0..1): its layout scaled, placed through `frame`.
	func instance_transform(i: int, f: float) -> Transform3D:
		return frame.transform_of(Transform3D(base[i].basis * f, base[i].origin))


## The site's frame every plant and puddle is placed through (set before `setup`).
var frame := SiteFrame.flat()
var _kinds: Array[Kind] = []
var _terrain: Terrain
var _rng: RandomNumberGenerator
var _machines: Machines
var _epsilon: float
var _applied: float
var _basin_at: Vector2
var _basin_radius: float
## Keep-clear circles as (x, z, radius).
var _clear: Array[Vector3] = []


## `cfg` is the `scenery` tuning block, `world` and `deposits` the matching blocks (basin, keep-clear
## spots), `rng` the look-only generator. Follows `terraform`'s published percent from here on.
func setup(cfg: Dictionary, world: Dictionary, deposits: Dictionary, terrain: Terrain, rng: RandomNumberGenerator,
		terraform: Terraform, machines: Machines) -> void:
	_terrain = terrain
	_rng = rng
	_machines = machines
	_epsilon = cfg["update_epsilon"]
	_basin_at = Vector2(world["basin"]["x"], world["basin"]["z"])
	_basin_radius = world["basin"]["radius"]
	_clear.append(Vector3(0.0, 0.0, cfg["clear_habitat"]))
	for entry: Dictionary in deposits["fixed"]:
		_clear.append(Vector3(entry["x"], entry["z"], cfg["clear_deposit"]))
	for area: Dictionary in deposits["areas"]:
		_clear.append(Vector3(area["x"], area["z"], float(area["radius"]) + float(cfg["clear_deposit"])))
	for name: String in cfg["kinds"]:
		_kinds.append(_build_kind(cfg["kinds"][name]))
	_applied = terraform.percent
	for kind: Kind in _kinds:
		kind.apply(_applied)
	terraform.look_applied.connect(_on_look_applied)
	machines.machine_added.connect(_on_machine_added)
	machines.machine_removed.connect(_on_machine_removed)


func _on_look_applied(percent: float) -> void:
	if absf(percent - _applied) < _epsilon and percent < Terraform.MAX:
		return
	for kind: Kind in _kinds:
		if clampf(percent, kind.from, kind.to) != clampf(_applied, kind.from, kind.to):
			kind.apply(percent)
	_applied = percent


func _on_machine_added(entry: Dictionary) -> void:
	for kind: Kind in _kinds:
		if not kind.fade_alpha:
			_hide_under(kind, entry)
			kind.apply(_applied)


## Shows again what a removed machine covered, unless another machine still covers it.
func _on_machine_removed(_entry: Dictionary) -> void:
	for kind: Kind in _kinds:
		if kind.fade_alpha:
			continue
		kind.hidden.fill(0)
		for entry: Dictionary in _machines.list:
			_hide_under(kind, entry)
		kind.apply(_applied)


func _hide_under(kind: Kind, entry: Dictionary) -> void:
	var half := _machines.size_of(entry["id"]) * 0.5 + MACHINE_MARGIN
	for i in kind.base.size():
		var at := kind.base[i].origin
		if absf(at.x - float(entry["x"])) < half and absf(at.z - float(entry["z"])) < half:
			kind.hidden[i] = 1


func _build_kind(cfg: Dictionary) -> Kind:
	var kind := Kind.new()
	kind.fade_alpha = cfg["shape"] == "billboard"
	kind.melt = cfg["melt"]
	kind.from = cfg["from"]
	kind.to = cfg["to"]
	kind.grow = cfg["grow"]
	var spots := _scatter(cfg)
	var palette: Array = cfg["colors"]
	for i in spots.size():
		var p := spots[i]
		kind.base.append(_instance_transform(cfg, p))
		kind.colors.append(Color(palette[_rng.randi() % palette.size()]))
		# Starts are stratified across the range so every slice of it has something growing.
		kind.start.append(kind.from + (kind.to - kind.grow - kind.from) * (i + _rng.randf()) / spots.size())
		kind.shown.append(-1.0)
		kind.hidden.append(0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _shape_mesh(cfg["shape"])
	mm.instance_count = spots.size()
	kind.frame = frame
	for i in spots.size():
		mm.set_instance_transform(i, kind.instance_transform(i, 1.0))
		mm.set_instance_color(i, kind.colors[i])
	kind.multimesh = mm
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _material(cfg)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cfg["shape"] == "bush" \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return kind


## Clump centres anywhere in `radius` (or the basin centre for `basin`), members around them.
func _scatter(cfg: Dictionary) -> PackedVector2Array:
	var spots := PackedVector2Array()
	var in_basin: bool = cfg["where"] == "basin"
	for c in int(cfg["count"]):
		var centre := _basin_at
		if not in_basin:
			centre = Vector2.INF
			for t in TRIES:
				var p := _in_disc(cfg["radius"])
				if _fits(p, cfg):
					centre = p
					break
			if not centre.is_finite():
				continue
		for m in int(cfg["clump"]):
			for t in TRIES:
				var p := centre + _in_disc(cfg["clump_radius"]) if m > 0 or in_basin else centre
				if in_basin or _fits(p, cfg):
					spots.append(p)
					break
	return spots


func _in_disc(radius: float) -> Vector2:
	return Vector2.from_angle(_rng.randf() * TAU) * radius * sqrt(_rng.randf())


func _fits(p: Vector2, cfg: Dictionary) -> bool:
	if p.length() > float(cfg["radius"]) or (cfg["avoid_basin"] and p.distance_to(_basin_at) < _basin_radius):
		return false
	for c: Vector3 in _clear:
		if p.distance_to(Vector2(c.x, c.y)) < c.z:
			return false
	match cfg["where"]:
		"flat":
			return 1.0 - _normal_at(p).y <= float(cfg["max_slope"])
		"slope":
			return 1.0 - _normal_at(p).y >= float(cfg["min_slope"])
		"low":
			var around := 0.0
			for k in LOW_PROBES:
				var q := p + Vector2.from_angle(TAU * k / LOW_PROBES) * float(cfg["probe"])
				around += _terrain.height_at(q.x, q.y)
			return around / LOW_PROBES - _terrain.height_at(p.x, p.y) >= float(cfg["dip"])
	return true


func _normal_at(p: Vector2) -> Vector3:
	var dx := _terrain.height_at(p.x - SLOPE_PROBE, p.y) - _terrain.height_at(p.x + SLOPE_PROBE, p.y)
	var dz := _terrain.height_at(p.x, p.y - SLOPE_PROBE) - _terrain.height_at(p.x, p.y + SLOPE_PROBE)
	return Vector3(dx, 2.0 * SLOPE_PROBE, dz).normalized()


func _instance_transform(cfg: Dictionary, p: Vector2) -> Transform3D:
	var size := _rng.randf_range(cfg["size"][0], cfg["size"][1])
	var aspect: float = cfg["aspect"]
	var yaw := Basis(Vector3.UP, _rng.randf() * TAU)
	var ground := _terrain.height_at(p.x, p.y)
	match cfg["shape"]:
		"plate":
			var tilt := Basis(Quaternion(Vector3.UP, _normal_at(p)))
			return Transform3D(tilt * yaw * Basis.from_scale(Vector3(size, 1.0, size * aspect)),
				Vector3(p.x, ground + PLATE_LIFT, p.y))
		"billboard":
			var y := _rng.randf_range(cfg["y"][0], cfg["y"][1])
			return Transform3D(Basis.from_scale(Vector3(size, size * aspect, 1.0)), Vector3(p.x, y, p.y))
	return Transform3D(yaw * Basis.from_scale(Vector3(size, size * aspect, size)), Vector3(p.x, ground - STEM_SINK, p.y))


func _shape_mesh(shape: String) -> Mesh:
	match shape:
		"plate":
			var plate := CylinderMesh.new()
			plate.top_radius = 0.5
			plate.bottom_radius = 0.5
			plate.height = 0.04
			plate.radial_segments = 7
			plate.rings = 1
			return FlatMesh.flatten(plate)
		"billboard":
			return QuadMesh.new()
		"blades":
			var blade := CylinderMesh.new()
			blade.top_radius = 0.0
			blade.bottom_radius = 0.06
			blade.height = 1.0
			blade.radial_segments = 3
			blade.rings = 1
			var blades: Array[Array] = []
			for k in 3:
				var lean := Basis(Vector3.UP, TAU * k / 3.0) * Basis(Vector3.RIGHT, 0.3)
				blades.append([blade, Transform3D(lean * Basis.from_scale(Vector3(1.0, 0.8 + 0.1 * k, 1.0)),
					Vector3.ZERO) * Transform3D(Basis(), Vector3(0.0, 0.5, 0.0))])
			return _merged(blades)
	var big := SphereMesh.new()
	big.radius = 0.5
	big.height = 0.8
	big.radial_segments = 6
	big.rings = 3
	var small := SphereMesh.new()
	small.radius = 0.35
	small.height = 0.55
	small.radial_segments = 5
	small.rings = 2
	return _merged([[big, Transform3D(Basis(), Vector3(0.0, 0.35, 0.0))],
		[small, Transform3D(Basis(), Vector3(0.35, 0.25, 0.15))]])


## Flat-shaded mesh of `parts` ([Mesh, Transform3D] pairs) merged into one surface.
func _merged(parts: Array[Array]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for part: Array in parts:
		var mesh: Mesh = part[0]
		var xf: Transform3D = part[1]
		for vertex in mesh.get_faces():
			st.add_vertex(xf * vertex)
	st.generate_normals()
	return st.commit()


func _material(cfg: Dictionary) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = cfg["roughness"]
	if cfg["shape"] == "billboard":
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color.WHITE, Color(Color.WHITE, 0.0)])
		var soft := GradientTexture2D.new()
		soft.gradient = fade
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		mat.albedo_texture = soft
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.billboard_keep_scale = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.proximity_fade_enabled = true
		mat.proximity_fade_distance = 2.0
	return mat
