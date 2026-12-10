class_name Habitat
extends Node3D
## White habitat dome with orange trim and a door facing +z, plus the airlock cradle
## the player wakes in and the crew bunks along the wall. Built from code so its size
## comes from tuning.json.
##
## Implements: design/game-brief.md (First minute: wake in the habitat airlock; Features 10: empty bunks).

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
## Bunk centres around the wall (0 is -z, the door is at 180), clear of the cradle, dispenser,
## terminal and the door path; one bunk per nameplate.
## The storage locker against the wall between the cradle and the dispenser.
const LOCKER_ANGLE_DEG := 25.0
const LOCKER_RADIUS := 6.0
## The fabricator against the wall between the cradle and the terminal.
const FABRICATOR_ANGLE_DEG := -20.0
const FABRICATOR_RADIUS := 6.0
const WORK_LIGHT := Color("ffb45c")
const BUNK_ANGLES_DEG: Array[float] = [-90.0, -116.0, -142.0, 92.0, 118.0]
const BUNK_RADIUS := 5.9
const MATTRESS_BLUE := Color("6f7d8c")
const PLATE_INK := Color("fff1dc")
const PLATE_HEIGHT := 1.05
const PLATE_FONT_SIZE := 32
const PLATE_PIXEL_SIZE := 0.004
const TRIM_ELEVATIONS_DEG: Array[float] = [30.0, 58.0]
const TRIM_HALF := 0.12
const MAST_HEIGHT := 1.6
const BEACON_SIZE := 0.24
const TANK_RADIUS := 0.55
const TANK_HEIGHT := 1.8
const TANK_X := 2.6
const TANK_Z := -7.25

var _radius: float
var _door_gap: float = 0.0
var _cradle_z: float
var _plates: Array[Vector3] = []


## Builds the dome, floor, door frame, cradle, dispenser, terminal, storage locker, fabricator and one bunk per entry of
## `nameplates` (the bunk's name label) from the `world.habitat` config.
func setup(cfg: Dictionary, nameplates: Array) -> void:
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
	_add_exterior()
	_add_cradle()
	_add_dispenser()
	_add_terminal()
	_add_locker()
	_add_fabricator()
	for i in nameplates.size():
		_add_bunk(BUNK_ANGLES_DEG[i], nameplates[i])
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


## World position of the storage locker's base, against the dome wall.
func locker_position() -> Vector3:
	var a := deg_to_rad(LOCKER_ANGLE_DEG)
	return to_global(Vector3(sin(a), 0.0, -cos(a)) * LOCKER_RADIUS)


## World position of the fabricator's base, against the dome wall.
func fabricator_position() -> Vector3:
	var a := deg_to_rad(FABRICATOR_ANGLE_DEG)
	return to_global(Vector3(sin(a), 0.0, -cos(a)) * FABRICATOR_RADIUS)


## World positions of the bunk nameplates.
func nameplate_positions() -> Array[Vector3]:
	return _plates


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


func _add_locker() -> void:
	var stand := Node3D.new()
	var base := locker_position() - global_position
	stand.position = base
	stand.rotation.y = atan2(-base.x, -base.z)
	add_child(stand)
	var plinth := BoxMesh.new()
	plinth.size = Vector3(1.5, 0.1, 0.7)
	_add_part(FlatMesh.flatten(plinth), Vector3(0.0, 0.05, 0.0), DISPENSER_GREY, stand)
	var body := BoxMesh.new()
	body.size = Vector3(1.4, 1.95, 0.6)
	_add_part(FlatMesh.flatten(body), Vector3(0.0, 1.075, 0.0), DOME_WHITE, stand)
	var cap := BoxMesh.new()
	cap.size = Vector3(1.5, 0.1, 0.7)
	_add_part(FlatMesh.flatten(cap), Vector3(0.0, 2.1, 0.0), TRIM_ORANGE, stand)
	var band := BoxMesh.new()
	band.size = Vector3(1.42, 0.1, 0.62)
	_add_part(FlatMesh.flatten(band), Vector3(0.0, 0.45, 0.0), TRIM_ORANGE, stand)
	var seam := BoxMesh.new()
	seam.size = Vector3(0.03, 1.8, 0.02)
	_add_part(FlatMesh.flatten(seam), Vector3(0.0, 1.1, 0.31), CRADLE_DARK, stand)
	for side in [-1.0, 1.0]:
		var handle := BoxMesh.new()
		handle.size = Vector3(0.05, 0.32, 0.06)
		_add_part(FlatMesh.flatten(handle), Vector3(side * 0.1, 1.15, 0.33), TRIM_ORANGE, stand)
		for y in [1.72, 1.82]:
			var vent := BoxMesh.new()
			vent.size = Vector3(0.4, 0.04, 0.02)
			_add_part(FlatMesh.flatten(vent), Vector3(side * 0.38, y, 0.31), CRADLE_DARK, stand)
	var screen := BoxMesh.new()
	screen.size = Vector3(0.26, 0.16, 0.02)
	var screen_mesh := MeshInstance3D.new()
	screen_mesh.mesh = FlatMesh.flatten(screen)
	screen_mesh.position = Vector3(0.4, 1.35, 0.31)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = TERMINAL_CYAN
	glow.emission_enabled = true
	glow.emission = TERMINAL_CYAN
	screen_mesh.material_override = glow
	stand.add_child(screen_mesh)


## A white bench press: a work bed under an orange-trimmed gantry with a press head and an amber work light.
func _add_fabricator() -> void:
	var stand := Node3D.new()
	var base := fabricator_position() - global_position
	stand.position = base
	stand.rotation.y = atan2(-base.x, -base.z)
	add_child(stand)
	var plinth := BoxMesh.new()
	plinth.size = Vector3(1.5, 0.1, 0.9)
	_add_part(FlatMesh.flatten(plinth), Vector3(0.0, 0.05, 0.0), DISPENSER_GREY, stand)
	var body := BoxMesh.new()
	body.size = Vector3(1.4, 0.8, 0.8)
	_add_part(FlatMesh.flatten(body), Vector3(0.0, 0.5, 0.0), DOME_WHITE, stand)
	var top := BoxMesh.new()
	top.size = Vector3(1.5, 0.08, 0.9)
	_add_part(FlatMesh.flatten(top), Vector3(0.0, 0.94, 0.0), TRIM_ORANGE, stand)
	var bed := BoxMesh.new()
	bed.size = Vector3(0.8, 0.05, 0.5)
	_add_part(FlatMesh.flatten(bed), Vector3(0.0, 1.0, 0.05), CRADLE_DARK, stand)
	for side in [-1.0, 1.0]:
		var post := BoxMesh.new()
		post.size = Vector3(0.14, 1.0, 0.3)
		_add_part(FlatMesh.flatten(post), Vector3(side * 0.6, 1.48, -0.2), DOME_WHITE, stand)
		var drawer := BoxMesh.new()
		drawer.size = Vector3(0.5, 0.04, 0.02)
		_add_part(FlatMesh.flatten(drawer), Vector3(side * 0.33, 0.62, 0.41), CRADLE_DARK, stand)
	var beam := BoxMesh.new()
	beam.size = Vector3(1.4, 0.18, 0.36)
	_add_part(FlatMesh.flatten(beam), Vector3(0.0, 2.04, -0.17), TRIM_ORANGE, stand)
	var ram := BoxMesh.new()
	ram.size = Vector3(0.12, 0.35, 0.12)
	_add_part(FlatMesh.flatten(ram), Vector3(0.0, 1.78, 0.0), CRADLE_DARK, stand)
	var head := BoxMesh.new()
	head.size = Vector3(0.5, 0.14, 0.36)
	_add_part(FlatMesh.flatten(head), Vector3(0.0, 1.55, 0.02), DOME_SHADE, stand)
	var lamp := BoxMesh.new()
	lamp.size = Vector3(0.9, 0.04, 0.08)
	var lamp_mesh := MeshInstance3D.new()
	lamp_mesh.mesh = FlatMesh.flatten(lamp)
	lamp_mesh.position = Vector3(0.0, 1.93, 0.02)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = WORK_LIGHT
	glow.emission_enabled = true
	glow.emission = WORK_LIGHT
	glow.emission_energy_multiplier = 2.0
	lamp_mesh.material_override = glow
	stand.add_child(lamp_mesh)
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.8, 0.25)
	light.light_color = WORK_LIGHT
	light.light_energy = 0.8
	light.omni_range = 1.8
	stand.add_child(light)


## A low-poly bunk along the wall at `angle_deg` with a headboard nameplate facing the room.
func _add_bunk(angle_deg: float, nameplate: String) -> void:
	var a := deg_to_rad(angle_deg)
	var stand := Node3D.new()
	stand.position = Vector3(sin(a), 0.0, -cos(a)) * BUNK_RADIUS
	stand.rotation.y = atan2(-stand.position.x, -stand.position.z)
	add_child(stand)
	var frame := BoxMesh.new()
	frame.size = Vector3(2.0, 0.35, 0.9)
	_add_part(FlatMesh.flatten(frame), Vector3(0.0, 0.2, 0.0), DISPENSER_GREY, stand)
	var mattress := BoxMesh.new()
	mattress.size = Vector3(1.9, 0.14, 0.8)
	_add_part(FlatMesh.flatten(mattress), Vector3(0.0, 0.44, 0.02), MATTRESS_BLUE, stand)
	var pillow := BoxMesh.new()
	pillow.size = Vector3(0.4, 0.1, 0.6)
	_add_part(FlatMesh.flatten(pillow), Vector3(-0.7, 0.56, 0.02), DOME_WHITE, stand)
	var headboard := BoxMesh.new()
	headboard.size = Vector3(2.0, 1.3, 0.08)
	_add_part(FlatMesh.flatten(headboard), Vector3(0.0, 0.65, -0.49), TRIM_ORANGE, stand)
	var plate := BoxMesh.new()
	plate.size = Vector3(0.9, 0.2, 0.03)
	_add_part(FlatMesh.flatten(plate), Vector3(0.0, PLATE_HEIGHT, -0.435), CRADLE_DARK, stand)
	var label := Label3D.new()
	label.text = nameplate
	label.font_size = PLATE_FONT_SIZE
	label.pixel_size = PLATE_PIXEL_SIZE
	label.modulate = PLATE_INK
	label.position = Vector3(0.0, PLATE_HEIGHT, -0.415)
	stand.add_child(label)
	_plates.append(label.global_position)


## Outside details: orange trim bands round the dome, a mast with a beacon on top and two tanks at the back.
func _add_exterior() -> void:
	for elevation_deg in TRIM_ELEVATIONS_DEG:
		var e := deg_to_rad(elevation_deg)
		var band := TorusMesh.new()
		band.inner_radius = _radius * cos(e) - TRIM_HALF
		band.outer_radius = _radius * cos(e) + TRIM_HALF
		band.rings = SEGMENTS
		band.ring_segments = 4
		_add_part(FlatMesh.flatten(band), Vector3(0.0, _radius * sin(e), 0.0), TRIM_ORANGE)
	var mast := CylinderMesh.new()
	mast.top_radius = 0.06
	mast.bottom_radius = 0.09
	mast.height = MAST_HEIGHT
	mast.radial_segments = 5
	mast.rings = 1
	_add_part(FlatMesh.flatten(mast), Vector3(0.0, _radius + MAST_HEIGHT * 0.5 - 0.1, 0.0), DISPENSER_GREY)
	var beacon := BoxMesh.new()
	beacon.size = Vector3.ONE * BEACON_SIZE
	_add_part(FlatMesh.flatten(beacon), Vector3(0.0, _radius + MAST_HEIGHT, 0.0), TRIM_ORANGE)
	for side in [-1.0, 1.0]:
		var tank := CylinderMesh.new()
		tank.top_radius = TANK_RADIUS
		tank.bottom_radius = TANK_RADIUS
		tank.height = TANK_HEIGHT
		tank.radial_segments = 8
		tank.rings = 1
		_add_part(FlatMesh.flatten(tank), Vector3(side * TANK_X, TANK_HEIGHT * 0.5, TANK_Z), DOME_WHITE)
		var band := CylinderMesh.new()
		band.top_radius = TANK_RADIUS + 0.03
		band.bottom_radius = TANK_RADIUS + 0.03
		band.height = 0.16
		band.radial_segments = 8
		band.rings = 1
		_add_part(FlatMesh.flatten(band), Vector3(side * TANK_X, TANK_HEIGHT * 0.7, TANK_Z), TRIM_ORANGE)


func _add_part(mesh: Mesh, at: Vector3, color: Color, parent: Node3D = self) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	node.material_override = mat
	parent.add_child(node)
