class_name MachineModels
extends RefCounted
## Low-poly, flat-shaded models of the 8 machines, centred on their footprint with the ground
## at y = 0. Palette follows the habitat (white shell, orange trim) with one accent per machine.
## Meshes and materials are built once per machine id and shared by every instance.
##
## Implements: design/game-brief.md (Look and references, Features item 4).

const WHITE := Color("e8e4dc")
const SHADE := Color("d6d1c6")
const ORANGE := Color("e0742a")
const GREY := Color("5d5e66")
const DARK := Color("4b4a50")
const CYAN := Color("7fe8ff")
const FLAME := Color("ff5a14")
const ICE_BLUE := Color("a8e4ff")
const SOLAR_BLUE := Color("2f5fb0")
const GLASS := Color(0.7, 0.95, 0.85, 0.35)
const LEAF := Color("4fae4a")
const SPROUT := Color("5ed04a")
const SULFUR := Color("ecd13c")
const LIME := Color("8be04e")
const SOIL := Color("4a3426")
const STICK := Color("7a5230")
## Local position of the oxygen generator's vent stack top, where vapour rises.
const O2GEN_VENT := Vector3(0.3, 3.55, 0.0)
## Local position of the tip of the seeder's spout, where green bits spray out.
const SEEDER_SPOUT := Vector3(0.38, 0.92, 0.0)
## Meta key on the nursery's sapling pivots (one Node3D per sapling at its base, in growth order).
const SAPLING_META := &"sapling"

static var _parts: Dictionary = {}
static var _materials: Dictionary = {}


## Builds a node with the model of machine `id`. When `override` is given every part uses it
## (the ghost) and casts no shadow.
static func build(id: String, override: Material = null) -> Node3D:
	if not _parts.has(id):
		_parts[id] = _make_parts(id)
	var root := Node3D.new()
	var pivots: Dictionary[int, Node3D] = {}
	for part: Dictionary in _parts[id]:
		var node := MeshInstance3D.new()
		node.mesh = part["mesh"]
		node.transform = part["transform"]
		if override != null:
			node.material_override = override
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			node.material_override = part["material"]
		if not part.has("sapling"):
			root.add_child(node)
			continue
		var index: int = part["sapling"]
		if not pivots.has(index):
			pivots[index] = Node3D.new()
			pivots[index].position = part["pivot"]
			pivots[index].set_meta(SAPLING_META, true)
			root.add_child(pivots[index])
		node.transform = node.transform.translated(-part["pivot"])
		pivots[index].add_child(node)
	return root


static func _make_parts(id: String) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	match id:
		"o2gen":
			_box(parts, Vector3(1.8, 0.5, 1.8), Vector3(0.0, -0.05, 0.0), ORANGE)
			_cyl(parts, 0.7, 0.7, 2.0, Vector3(0.0, 1.2, 0.0), WHITE)
			_cyl(parts, 0.25, 0.7, 0.5, Vector3(0.0, 2.45, 0.0), SHADE)
			_cyl(parts, 0.74, 0.74, 0.14, Vector3(0.0, 1.0, 0.0), ORANGE)
			_cyl(parts, 0.12, 0.12, 1.1, Vector3(0.3, 2.95, 0.0), GREY, 6)
			_box(parts, Vector3(0.32, 0.08, 0.32), Vector3(0.3, 3.52, 0.0), ORANGE)
			for side in [-1.0, 1.0]:
				_box(parts, Vector3(0.5, 0.14, 0.05), Vector3(0.0, 1.5, side * 0.71), CYAN, 1.5)
		"heater":
			_box(parts, Vector3(1.8, 0.5, 1.8), Vector3(0.0, -0.05, 0.0), ORANGE)
			_box(parts, Vector3(1.7, 0.9, 1.4), Vector3(0.0, 0.65, 0.0), WHITE)
			_box(parts, Vector3(1.8, 0.1, 1.5), Vector3(0.0, 1.15, 0.0), ORANGE)
			_box(parts, Vector3(0.5, 0.35, 0.5), Vector3(-0.45, 1.38, 0.0), GREY)
			for side in [-1.0, 1.0]:
				_box(parts, Vector3(1.4, 0.65, 0.06), Vector3(0.0, 0.65, side * 0.71), DARK)
				for y in [0.42, 0.58, 0.74, 0.9]:
					_box(parts, Vector3(1.3, 0.07, 0.05), Vector3(0.0, y, side * 0.74), FLAME, 2.5)
		"melter":
			_box(parts, Vector3(2.8, 0.5, 2.8), Vector3(0.0, -0.05, 0.0), ORANGE)
			for k in 3:
				var a := float(k) / 3.0 * TAU
				_cyl(parts, 0.12, 0.12, 0.7, Vector3(sin(a) * 0.9, 0.55, cos(a) * 0.9), GREY, 6)
			_cyl(parts, 1.6, 1.0, 0.6, Vector3(0.0, 1.2, 0.0), WHITE, 10)
			_cyl(parts, 1.66, 1.66, 0.08, Vector3(0.0, 1.54, 0.0), ORANGE, 10)
			_cyl(parts, 1.4, 1.4, 0.05, Vector3(0.0, 1.5, 0.0), ICE_BLUE, 10, 0.7)
			_cyl(parts, 0.13, 0.13, 0.9, Vector3(1.5, 1.0, 0.0), ORANGE, 6, 0.0, Vector3(0.0, 0.0, 90.0))
			_cyl(parts, 0.13, 0.13, 0.9, Vector3(1.85, 0.55, 0.0), ORANGE, 6)
		"mirror":
			_box(parts, Vector3(1.6, 0.5, 1.6), Vector3(0.0, -0.05, 0.0), ORANGE)
			_cyl(parts, 0.5, 0.5, 0.6, Vector3(0.0, 0.5, 0.0), WHITE)
			_cyl(parts, 0.12, 0.12, 3.4, Vector3(0.0, 2.2, 0.0), GREY, 6)
			_box(parts, Vector3(0.3, 0.3, 0.3), Vector3(0.0, 3.9, 0.0), ORANGE)
			_box(parts, Vector3(3.4, 0.08, 2.4), Vector3(0.0, 4.2, 0.0), ORANGE, 0.0, Vector3(35.0, 0.0, 0.0))
			_box(parts, Vector3(3.1, 0.1, 2.1), Vector3(0.0, 4.24, 0.04), SOLAR_BLUE, 0.6, Vector3(35.0, 0.0, 0.0))
		"greenhouse":
			_box(parts, Vector3(5.4, 0.5, 4.0), Vector3(0.0, -0.05, 0.0), ORANGE)
			_box(parts, Vector3(4.4, 0.45, 2.6), Vector3(0.0, 0.45, 0.0), SOIL)
			for i in 5:
				for side in [-1.0, 1.0]:
					_cyl(parts, 0.0, 0.45, 0.9, Vector3(-1.8 + 0.9 * i, 1.0, side * 0.5), LEAF if i % 2 == 0 else SPROUT, 5, 0.15)
			_cyl(parts, 1.9, 1.9, 5.0, Vector3(0.0, 0.2, 0.0), GLASS, 8, 0.0, Vector3(0.0, 0.0, 90.0))
			for i in 5:
				_torus(parts, 1.86, 1.96, Vector3(-2.4 + 1.2 * i, 0.2, 0.0), ORANGE, Vector3(0.0, 0.0, 90.0))
		"processor":
			_box(parts, Vector3(2.6, 0.5, 2.6), Vector3(0.0, -0.05, 0.0), ORANGE)
			_cyl(parts, 0.6, 0.85, 3.6, Vector3(0.0, 2.0, 0.0), WHITE)
			_cyl(parts, 0.84, 0.84, 0.2, Vector3(0.0, 0.9, 0.0), SULFUR, 8, 0.4)
			_cyl(parts, 0.72, 0.72, 0.2, Vector3(0.0, 2.2, 0.0), SULFUR, 8, 0.4)
			_torus(parts, 1.05, 1.3, Vector3(0.0, 3.0, 0.0), ORANGE)
			_box(parts, Vector3(2.2, 0.05, 0.2), Vector3(0.0, 3.0, 0.0), DARK)
			_box(parts, Vector3(0.2, 0.05, 2.2), Vector3(0.0, 3.0, 0.0), DARK)
			_cyl(parts, 0.55, 0.55, 0.5, Vector3(0.0, 4.05, 0.0), SHADE)
			_cyl(parts, 0.28, 0.28, 1.5, Vector3(0.0, 5.0, 0.0), GREY, 6)
			_cyl(parts, 0.34, 0.34, 0.1, Vector3(0.0, 5.8, 0.0), ORANGE, 6)
			_box(parts, Vector3(0.5, 0.9, 0.5), Vector3(-0.95, 0.65, 0.0), ORANGE)
		"seeder":
			_box(parts, Vector3(1.8, 0.4, 1.8), Vector3(0.0, -0.1, 0.0), ORANGE)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_cyl(parts, 0.06, 0.06, 1.5, Vector3(sx * 0.6, 0.95, sz * 0.6), GREY, 5)
			_cyl(parts, 0.9, 0.2, 1.1, Vector3(0.0, 2.1, 0.0), WHITE)
			_cyl(parts, 0.95, 0.95, 0.08, Vector3(0.0, 2.68, 0.0), ORANGE)
			_cyl(parts, 0.85, 0.85, 0.04, Vector3(0.0, 2.64, 0.0), LIME, 8, 0.8)
			_cyl(parts, 0.09, 0.09, 0.7, Vector3(0.2, 1.22, 0.0), DARK, 5, 0.0, Vector3(0.0, 0.0, 31.0))
		"nursery":
			_box(parts, Vector3(3.4, 1.2, 2.2), Vector3(0.0, 0.3, 0.0), SHADE)
			_box(parts, Vector3(3.5, 0.1, 2.3), Vector3(0.0, 0.95, 0.0), ORANGE)
			_box(parts, Vector3(3.1, 0.12, 1.9), Vector3(0.0, 1.0, 0.0), SOIL)
			for i in 4:
				for j in 2:
					var height := 1.0 + 0.25 * float((i * 3 + j) % 3)
					var at := Vector3(-1.2 + 0.8 * i, 1.0, -0.5 + 1.0 * j)
					_cyl(parts, 0.035, 0.035, height, at + Vector3(0.0, height * 0.5, 0.0), STICK, 4)
					_cyl(parts, 0.0, 0.3, 0.45, at + Vector3(0.0, height + 0.15, 0.0), SPROUT, 5, 0.2)
					for part: Dictionary in parts.slice(-2):
						part["sapling"] = i * 2 + j
						part["pivot"] = at
	return parts


static func _box(parts: Array[Dictionary], size: Vector3, at: Vector3, color: Color,
		glow: float = 0.0, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(parts, mesh, at, color, glow, rot_deg)


static func _cyl(parts: Array[Dictionary], top: float, bottom: float, height: float, at: Vector3,
		color: Color, segments: int = 8, glow: float = 0.0, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	_add(parts, mesh, at, color, glow, rot_deg)


static func _torus(parts: Array[Dictionary], inner: float, outer: float, at: Vector3, color: Color,
		rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 10
	mesh.ring_segments = 4
	_add(parts, mesh, at, color, 0.0, rot_deg)


static func _add(parts: Array[Dictionary], mesh: Mesh, at: Vector3, color: Color, glow: float,
		rot_deg: Vector3) -> void:
	var key := "%s/%s" % [color.to_html(true), glow]
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		if color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_BACK
		if glow > 0.0:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = glow
		_materials[key] = mat
	parts.append({
		"mesh": FlatMesh.flatten(mesh),
		"material": _materials[key],
		"transform": Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))), at)})
