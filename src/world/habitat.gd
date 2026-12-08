class_name Habitat
extends Node3D
## White habitat dome with orange trim and a door facing +z, plus the airlock cradle
## the player wakes in. Built from code so its size comes from tuning.json.
##
## Implements: design/game-brief.md (First minute: wake in the habitat airlock).

const SEGMENTS := 48
const RINGS := 10
const DOME_WHITE := Color("e8e4dc")
const DOME_SHADE := Color("d6d1c6")
const TRIM_ORANGE := Color("e0742a")
const FLOOR_GREY := Color("8c857e")
const CRADLE_DARK := Color("4b4a50")
const DISPENSER_GREY := Color("5d5e66")
const DISPENSER_ANGLE_DEG := 55.0
const DISPENSER_RADIUS := 6.2
const TERMINAL_ANGLE_DEG := -55.0
const TERMINAL_RADIUS := 6.0
const TERMINAL_CYAN := Color("7fe8ff")

var _radius: float
var _door_gap: float = 0.0
var _cradle_z: float


## Builds the dome, floor, door frame and cradle from the `world.habitat` config.
func setup(cfg: Dictionary) -> void:
	_radius = cfg["radius"]
	_cradle_z = cfg["cradle_z"]
	var door_half_width: float = cfg["door_half_width"]
	var door_height: float = cfg["door_height"]
	var dome := MeshInstance3D.new()
	dome.mesh = _build_dome(door_half_width, door_height)
	var dome_mat := StandardMaterial3D.new()
	dome_mat.vertex_color_use_as_albedo = true
	dome_mat.vertex_color_is_srgb = true
	dome_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome_mat.roughness = 0.8
	dome.material_override = dome_mat
	add_child(dome)
	_add_floor()
	_add_door_frame(door_height)
	_add_cradle()
	_add_dispenser()
	_add_terminal()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, _radius * 0.7, -1.0)
	lamp.light_color = Color("ffe2b8")
	lamp.light_energy = 0.9
	lamp.omni_range = _radius * 1.6
	add_child(lamp)


## Where the player wakes up: in the cradle, feet on the floor.
func spawn_position() -> Vector3:
	return Vector3(0.0, 0.0, _cradle_z)


## True when the ground position `p` (x, z) is inside the dome.
func contains(p: Vector2) -> bool:
	return p.length() < _radius


## World position of the nutrient dispenser's base, against the dome wall.
func dispenser_position() -> Vector3:
	var a := deg_to_rad(DISPENSER_ANGLE_DEG)
	return to_global(Vector3(sin(a), 0.0, -cos(a)) * DISPENSER_RADIUS)


## World position of the log terminal's base, against the dome wall opposite the dispenser.
func terminal_position() -> Vector3:
	var a := deg_to_rad(TERMINAL_ANGLE_DEG)
	return to_global(Vector3(sin(a), 0.0, -cos(a)) * TERMINAL_RADIUS)


## Keeps a body (xz position `p`, previous position `prev`) out of the dome wall;
## the door gap is open. Returns the corrected position.
func resolve(p: Vector2, prev: Vector2, body_radius: float) -> Vector2:
	if absf(p.length() - _radius) >= body_radius:
		return p
	if p.y > 0.0 and absf(p.x) < _door_gap - body_radius:
		return p
	var target := _radius - body_radius if prev.length() < _radius else _radius + body_radius
	return p.normalized() * target


func _build_dome(door_half_width: float, door_height: float) -> ArrayMesh:
	var seg := TAU / SEGMENTS
	var limit := asin(door_half_width / _radius)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k in RINGS:
		var e0 := float(k) / RINGS * PI * 0.5
		var e1 := float(k + 1) / RINGS * PI * 0.5
		for i in SEGMENTS:
			var a0 := i * seg
			var a1 := (i + 1) * seg
			var ac := wrapf(a0 + seg * 0.5, -PI, PI)
			var yc := _radius * sin((e0 + e1) * 0.5)
			if absf(ac) < limit and yc < door_height:
				_door_gap = maxf(_door_gap, _radius * sin(absf(ac) + seg * 0.5))
				continue
			var color := TRIM_ORANGE if k == 0 else (DOME_WHITE if i % 2 == 0 else DOME_SHADE)
			st.set_color(color)
			var p00 := _dome_point(e0, a0)
			var p10 := _dome_point(e0, a1)
			var p01 := _dome_point(e1, a0)
			var p11 := _dome_point(e1, a1)
			for v in [p00, p01, p11, p00, p11, p10]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _dome_point(elevation: float, azimuth: float) -> Vector3:
	return Vector3(
		_radius * cos(elevation) * sin(azimuth),
		_radius * sin(elevation),
		_radius * cos(elevation) * cos(azimuth))


func _add_floor() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = _radius - 0.1
	disc.bottom_radius = _radius - 0.1
	disc.height = 0.06
	disc.radial_segments = SEGMENTS
	disc.rings = 1
	_add_part(FlatMesh.flatten(disc), Vector3(0.0, 0.03, 0.0), FLOOR_GREY)


func _add_door_frame(door_height: float) -> void:
	for side in [-1.0, 1.0]:
		var post := BoxMesh.new()
		post.size = Vector3(0.3, door_height, 0.5)
		var x: float = side * _door_gap
		var z := sqrt(maxf(_radius * _radius - x * x, 0.0))
		_add_part(FlatMesh.flatten(post), Vector3(x, door_height * 0.5, z), TRIM_ORANGE)
	var lintel := BoxMesh.new()
	lintel.size = Vector3(_door_gap * 2.0 + 0.3, 0.3, 0.5)
	var lz := sqrt(maxf(_radius * _radius - _door_gap * _door_gap, 0.0))
	_add_part(FlatMesh.flatten(lintel), Vector3(0.0, door_height, lz), TRIM_ORANGE)


func _add_cradle() -> void:
	var plate := BoxMesh.new()
	plate.size = Vector3(1.6, 0.12, 2.4)
	_add_part(FlatMesh.flatten(plate), Vector3(0.0, 0.06, _cradle_z), CRADLE_DARK)
	var back := BoxMesh.new()
	back.size = Vector3(1.8, 2.2, 0.2)
	_add_part(FlatMesh.flatten(back), Vector3(0.0, 1.1, _cradle_z - 1.3), TRIM_ORANGE)
	for side in [-1.0, 1.0]:
		var rail := BoxMesh.new()
		rail.size = Vector3(0.15, 0.9, 2.4)
		_add_part(FlatMesh.flatten(rail), Vector3(side * 0.9, 0.5, _cradle_z), TRIM_ORANGE)
	var strip := BoxMesh.new()
	strip.size = Vector3(1.2, 0.08, 0.05)
	var strip_mesh := MeshInstance3D.new()
	strip_mesh.mesh = FlatMesh.flatten(strip)
	strip_mesh.position = Vector3(0.0, 1.9, _cradle_z - 1.19)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("7fe8ff")
	glow.emission_enabled = true
	glow.emission = Color("7fe8ff")
	strip_mesh.material_override = glow
	add_child(strip_mesh)


func _add_dispenser() -> void:
	var stand := Node3D.new()
	var base := dispenser_position() - global_position
	stand.position = base
	stand.rotation.y = atan2(-base.x, -base.z)
	add_child(stand)
	var body := BoxMesh.new()
	body.size = Vector3(0.9, 1.7, 0.6)
	_add_part(FlatMesh.flatten(body), Vector3(0.0, 0.91, 0.0), DISPENSER_GREY, stand)
	var cap := BoxMesh.new()
	cap.size = Vector3(1.0, 0.12, 0.7)
	_add_part(FlatMesh.flatten(cap), Vector3(0.0, 1.82, 0.0), TRIM_ORANGE, stand)
	var slot := BoxMesh.new()
	slot.size = Vector3(0.4, 0.14, 0.1)
	_add_part(FlatMesh.flatten(slot), Vector3(0.0, 0.85, 0.3), CRADLE_DARK, stand)
	var tray := BoxMesh.new()
	tray.size = Vector3(0.5, 0.05, 0.28)
	_add_part(FlatMesh.flatten(tray), Vector3(0.0, 0.66, 0.4), TRIM_ORANGE, stand)
	var screen := BoxMesh.new()
	screen.size = Vector3(0.55, 0.35, 0.03)
	var screen_mesh := MeshInstance3D.new()
	screen_mesh.mesh = FlatMesh.flatten(screen)
	screen_mesh.position = Vector3(0.0, 1.35, 0.31)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("7dff8f")
	glow.emission_enabled = true
	glow.emission = Color("7dff8f")
	screen_mesh.material_override = glow
	stand.add_child(screen_mesh)


func _add_terminal() -> void:
	var stand := Node3D.new()
	var base := terminal_position() - global_position
	stand.position = base
	stand.rotation.y = atan2(-base.x, -base.z)
	add_child(stand)
	var desk := BoxMesh.new()
	desk.size = Vector3(1.3, 0.95, 0.7)
	_add_part(FlatMesh.flatten(desk), Vector3(0.0, 0.475, 0.0), DISPENSER_GREY, stand)
	var top := BoxMesh.new()
	top.size = Vector3(1.4, 0.08, 0.8)
	_add_part(FlatMesh.flatten(top), Vector3(0.0, 0.99, 0.0), TRIM_ORANGE, stand)
	var keys := BoxMesh.new()
	keys.size = Vector3(0.7, 0.04, 0.22)
	_add_part(FlatMesh.flatten(keys), Vector3(0.0, 1.05, 0.2), CRADLE_DARK, stand)
	var arm := BoxMesh.new()
	arm.size = Vector3(0.12, 0.5, 0.12)
	_add_part(FlatMesh.flatten(arm), Vector3(0.0, 1.28, -0.15), CRADLE_DARK, stand)
	var frame := BoxMesh.new()
	frame.size = Vector3(1.0, 0.65, 0.08)
	var screen_pivot := Node3D.new()
	screen_pivot.position = Vector3(0.0, 1.65, -0.1)
	screen_pivot.rotation.x = deg_to_rad(-18.0)
	stand.add_child(screen_pivot)
	_add_part(FlatMesh.flatten(frame), Vector3.ZERO, CRADLE_DARK, screen_pivot)
	var screen := BoxMesh.new()
	screen.size = Vector3(0.88, 0.52, 0.03)
	var screen_mesh := MeshInstance3D.new()
	screen_mesh.mesh = FlatMesh.flatten(screen)
	screen_mesh.position = Vector3(0.0, 0.0, 0.045)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = TERMINAL_CYAN
	glow.emission_enabled = true
	glow.emission = TERMINAL_CYAN
	screen_mesh.material_override = glow
	screen_pivot.add_child(screen_mesh)


func _add_part(mesh: Mesh, at: Vector3, color: Color, parent: Node3D = self) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	node.material_override = mat
	parent.add_child(node)
