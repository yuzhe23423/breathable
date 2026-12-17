class_name DropPod
extends Node3D
## The drop pod the unit wakes in at the crater floor: a white capsule with orange bands, a small window
## and a hatch facing +z with a short ramp, on a scorch ring beside its spent parachute. Inside: the cradle
## with the unit number stencilled on it, the supply locker, a REFUEL fuel port, the "UNITS 01-12" manifest
## plate and a slot where the fabricator kit fits. Built from code so its size comes from the `pod` tuning block.
##
## Implements: design/gdd/base-building.md (Drop pod rules 1-4, rule 9); design/game-brief.md (Features 37).

const SEGMENTS := 24
const SHELL_WHITE := Color("e8e4dc")
const TRIM_ORANGE := Color("e0742a")
const FLOOR_GREY := Color("8c857e")
const DARK := Color("4b4a50")
const GREY := Color("5d5e66")
const GLASS := Color("2c4a5a")
const CYAN := Color("7fe8ff")
const SCORCH := Color("2e2420")
const STENCIL_INK := Color("1e1e22")
const PLATE_INK := Color("fff1dc")
const SHELL_THICKNESS := 0.12
const BAND_HEIGHTS: Array[float] = [0.45, 0.85]
const BAND_HALF := 0.09
## Interior places, as (angle from the hatch in degrees, distance from the centre in metres).
const LOCKER_PLACE := Vector2(125.0, 1.85)
const REFUEL_PLACE := Vector2(-125.0, 2.3)
const MANIFEST_PLACE := Vector2(-72.0, 2.36)
const FABRICATOR_PLACE := Vector2(68.0, 1.7)
const WINDOW_ANGLE_DEG := 90.0
const PORT_HEIGHT := 1.1
const PLATE_HEIGHT := 1.55
const FABRICATOR_SCALE := 0.75

var _radius: float
var _height: float
var _door_half: float
var _cradle_z: float
var _stencil := Label3D.new()
var _stencil_format: String
var _fabricator_slot: Node3D
var _fabricator_model: Node3D
var _manifest_at := Vector3.ZERO


## Builds the shell, floor, hatch, ramp, scorch ring, parachute and the interior from the `pod` tuning block.
func setup(cfg: Dictionary) -> void:
	_radius = cfg["radius"]
	_height = cfg["height"]
	_door_half = cfg["door_half_width"]
	_cradle_z = cfg["cradle_z"]
	_stencil_format = cfg["stencil_format"]
	_add_ground(float(cfg["scorch_radius"]))
	_add_shell(float(cfg["door_height"]))
	_add_hatch(float(cfg["door_height"]), float(cfg["ramp_length"]))
	_add_parachute()
	_add_cradle()
	_add_locker()
	_add_refuel_port(cfg["refuel_text"])
	_add_manifest(cfg["manifest_text"])
	_add_fabricator_slot()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, _height - 0.3, 0.0)
	lamp.light_color = Color("ffe2b8")
	lamp.light_energy = 0.8
	lamp.omni_range = _radius * 2.2
	add_child(lamp)


## Where the unit wakes: in the cradle, feet on the floor.
func spawn_position() -> Vector3:
	return to_global(Vector3(0.0, 0.0, _cradle_z))


## Radius of the capsule, in metres.
func get_radius() -> float:
	return _radius


## True when the ground position `p` (x, z) is inside the capsule.
func contains(p: Vector2) -> bool:
	var at := SiteFrame.local_position(self)
	return p.distance_to(Vector2(at.x, at.z)) < _radius


## World position of the base of the REFUEL fuel port's wall.
func refuel_position() -> Vector3:
	return _place(REFUEL_PLACE)


## World position of the supply locker's base.
func locker_position() -> Vector3:
	return _place(LOCKER_PLACE)


## World position of the fabricator slot (where the fabricator kit fits).
func fabricator_position() -> Vector3:
	return _place(FABRICATOR_PLACE)


## World positions of the clue props seen by looking at them (the manifest plate).
func clue_positions() -> Array[Vector3]:
	return [_manifest_at]


## Stencils unit number `unit` on the cradle.
func set_unit(unit: int) -> void:
	_stencil.text = _stencil_format % unit


## Shows the fabricator in its slot (the fabricator kit was fitted).
func show_fabricator() -> void:
	_fabricator_slot.visible = false
	_fabricator_model.visible = true


## Keeps a body (xz position `p`, previous position `prev`) out of the shell; the hatch on the +z side is
## open. Returns the corrected position.
func resolve(p: Vector2, prev: Vector2, body_radius: float) -> Vector2:
	var at := SiteFrame.local_position(self)
	var centre := Vector2(at.x, at.z)
	var local := p - centre
	if absf(local.length() - _radius) >= body_radius or local.length() < 0.0001:
		return p
	if local.y > 0.0 and absf(local.x) < _door_half - body_radius:
		return p
	var target := _radius - body_radius if (prev - centre).length() < _radius else _radius + body_radius
	return centre + local.normalized() * target


func _place(place: Vector2) -> Vector3:
	var a := deg_to_rad(place.x)
	return to_global(Vector3(sin(a), 0.0, cos(a)) * place.y)


## A stand at interior place `place` turned to face the centre.
func _stand_at(place: Vector2) -> Node3D:
	var stand := Node3D.new()
	var a := deg_to_rad(place.x)
	stand.position = Vector3(sin(a), 0.0, cos(a)) * place.y
	stand.rotation.y = a + PI
	add_child(stand)
	return stand


func _add_ground(scorch_radius: float) -> void:
	var scorch := CylinderMesh.new()
	scorch.top_radius = scorch_radius
	scorch.bottom_radius = scorch_radius
	scorch.height = 0.02
	scorch.radial_segments = SEGMENTS
	scorch.rings = 1
	_add_part(FlatMesh.flatten(scorch), Vector3(0.0, 0.02, 0.0), SCORCH)
	var floor_disc := CylinderMesh.new()
	floor_disc.top_radius = _radius
	floor_disc.bottom_radius = _radius
	floor_disc.height = 0.08
	floor_disc.radial_segments = SEGMENTS
	floor_disc.rings = 1
	_add_part(FlatMesh.flatten(floor_disc), Vector3(0.0, 0.04, 0.0), FLOOR_GREY)


## Wall panels round the circle with a gap for the hatch, orange bands, a window, and a conical roof.
func _add_shell(door_height: float) -> void:
	var width := 2.0 * _radius * sin(PI / SEGMENTS) + 0.02
	for i in SEGMENTS:
		var a := TAU * i / SEGMENTS
		var holder := Node3D.new()
		holder.rotation.y = a
		add_child(holder)
		var in_door := cos(a) > 0.0 and absf(sin(a) * _radius) < _door_half
		var bottom := door_height if in_door else 0.0
		_add_part(FlatMesh.flatten(_box(Vector3(width, _height - bottom, SHELL_THICKNESS))),
			Vector3(0.0, (_height + bottom) * 0.5, _radius), SHELL_WHITE, holder)
		for band in BAND_HEIGHTS:
			var y := band * _height
			if y > bottom:
				_add_part(FlatMesh.flatten(_box(Vector3(width, BAND_HALF * 2.0, SHELL_THICKNESS + 0.04))),
					Vector3(0.0, y, _radius), TRIM_ORANGE, holder)
		if is_equal_approx(rad_to_deg(a), WINDOW_ANGLE_DEG):
			_add_part(FlatMesh.flatten(_box(Vector3(width * 0.7, 0.45, SHELL_THICKNESS + 0.06))),
				Vector3(0.0, 1.6, _radius), GLASS, holder)
	var roof := CylinderMesh.new()
	roof.top_radius = _radius * 0.35
	roof.bottom_radius = _radius + 0.08
	roof.height = _radius * 0.45
	roof.radial_segments = SEGMENTS
	roof.rings = 1
	_add_part(FlatMesh.flatten(roof), Vector3(0.0, _height + roof.height * 0.5, 0.0), SHELL_WHITE)
	var cap := CylinderMesh.new()
	cap.top_radius = _radius * 0.3
	cap.bottom_radius = _radius * 0.36
	cap.height = 0.16
	cap.radial_segments = SEGMENTS
	cap.rings = 1
	_add_part(FlatMesh.flatten(cap), Vector3(0.0, _height + roof.height + 0.08, 0.0), TRIM_ORANGE)
	for i in 4:
		var strut := Node3D.new()
		strut.rotation.y = PI * 0.25 + i * PI * 0.5
		add_child(strut)
		var leg := MeshInstance3D.new()
		leg.mesh = FlatMesh.flatten(_box(Vector3(0.14, 1.2, 0.14)))
		leg.position = Vector3(0.0, 0.5, _radius + 0.35)
		leg.rotation.x = deg_to_rad(28.0)
		leg.material_override = _material(GREY)
		strut.add_child(leg)
		_add_part(FlatMesh.flatten(_box(Vector3(0.4, 0.06, 0.4))), Vector3(0.0, 0.03, _radius + 0.62), GREY, strut)


## Orange door posts and the open hatch lying as a ramp down to the ground.
func _add_hatch(door_height: float, ramp_length: float) -> void:
	var z := sqrt(maxf(_radius * _radius - _door_half * _door_half, 0.0))
	for side in [-1.0, 1.0]:
		_add_part(FlatMesh.flatten(_box(Vector3(0.14, door_height, 0.3))), Vector3(side * _door_half, door_height * 0.5, z),
			TRIM_ORANGE)
	_add_part(FlatMesh.flatten(_box(Vector3(_door_half * 2.0 + 0.14, 0.14, 0.3))), Vector3(0.0, door_height, z), TRIM_ORANGE)
	var ramp := MeshInstance3D.new()
	ramp.mesh = FlatMesh.flatten(_box(Vector3(_door_half * 2.0 - 0.1, 0.07, ramp_length)))
	ramp.position = Vector3(0.0, 0.06, _radius + ramp_length * 0.5)
	ramp.rotation.x = -atan2(0.06, ramp_length)
	ramp.material_override = _material(GREY)
	add_child(ramp)
	for side in [-1.0, 1.0]:
		_add_part(FlatMesh.flatten(_box(Vector3(0.06, 0.08, ramp_length))),
			Vector3(side * (_door_half - 0.08), 0.12, _radius + ramp_length * 0.5), TRIM_ORANGE)


## The spent parachute lying deflated behind the pod, its lines running back to the roof.
func _add_parachute() -> void:
	var folds := [[Vector3(-1.4, 0.06, -_radius - 2.6), 0.2, TRIM_ORANGE], [Vector3(-0.3, 0.1, -_radius - 3.2), -0.15, SHELL_WHITE],
		[Vector3(0.9, 0.07, -_radius - 2.9), 0.35, TRIM_ORANGE], [Vector3(0.1, 0.05, -_radius - 4.2), -0.3, SHELL_WHITE]]
	for fold: Array in folds:
		var cloth := MeshInstance3D.new()
		cloth.mesh = FlatMesh.flatten(_box(Vector3(1.8, 0.08, 1.4)))
		cloth.position = fold[0]
		cloth.rotation = Vector3(0.06, fold[1], 0.08)
		cloth.material_override = _material(fold[2])
		add_child(cloth)
	for x in [-0.4, 0.4]:
		var line := MeshInstance3D.new()
		var from := Vector3(x, _height * 0.6, -_radius - 0.05)
		var to := Vector3(x * 2.0, 0.08, -_radius - 2.2)
		line.mesh = FlatMesh.flatten(_box(Vector3(0.02, 0.02, from.distance_to(to))))
		line.position = (from + to) * 0.5
		line.look_at_from_position(line.position, to, Vector3.UP)
		line.material_override = _material(SHELL_WHITE)
		add_child(line)


## The cradle the unit wakes in: a dark plate, orange rails and back panel with the unit number stencilled on it.
func _add_cradle() -> void:
	_add_part(FlatMesh.flatten(_box(Vector3(1.0, 0.1, 1.2))), Vector3(0.0, 0.13, _cradle_z), DARK)
	var back_z := _cradle_z - 0.75
	_add_part(FlatMesh.flatten(_box(Vector3(1.3, 2.1, 0.14))), Vector3(0.0, 1.1, back_z), TRIM_ORANGE)
	for side in [-1.0, 1.0]:
		_add_part(FlatMesh.flatten(_box(Vector3(0.1, 0.9, 1.2))), Vector3(side * 0.6, 0.55, _cradle_z), TRIM_ORANGE)
	_stencil.font_size = 96
	_stencil.pixel_size = 0.004
	_stencil.modulate = STENCIL_INK
	_stencil.outline_size = 0
	_stencil.position = Vector3(0.0, 1.45, back_z + 0.08)
	add_child(_stencil)
	var strip := MeshInstance3D.new()
	strip.mesh = FlatMesh.flatten(_box(Vector3(0.9, 0.06, 0.04)))
	strip.position = Vector3(0.0, 1.95, back_z + 0.08)
	strip.material_override = _material(CYAN, true)
	add_child(strip)


func _add_locker() -> void:
	var stand := _stand_at(LOCKER_PLACE)
	_add_part(FlatMesh.flatten(_box(Vector3(0.9, 1.7, 0.5))), Vector3(0.0, 0.93, 0.0), SHELL_WHITE, stand)
	_add_part(FlatMesh.flatten(_box(Vector3(0.94, 0.08, 0.54))), Vector3(0.0, 1.8, 0.0), TRIM_ORANGE, stand)
	_add_part(FlatMesh.flatten(_box(Vector3(0.92, 0.08, 0.52))), Vector3(0.0, 0.45, 0.0), TRIM_ORANGE, stand)
	_add_part(FlatMesh.flatten(_box(Vector3(0.03, 1.5, 0.02))), Vector3(0.0, 0.95, 0.26), DARK, stand)
	for side in [-1.0, 1.0]:
		_add_part(FlatMesh.flatten(_box(Vector3(0.04, 0.26, 0.05))), Vector3(side * 0.08, 1.05, 0.27), TRIM_ORANGE, stand)


## The fuel port where a food tray would be: a wall panel with a nozzle socket under its REFUEL label.
func _add_refuel_port(text: String) -> void:
	var stand := _stand_at(REFUEL_PLACE)
	_add_part(FlatMesh.flatten(_box(Vector3(0.6, 0.7, 0.12))), Vector3(0.0, PORT_HEIGHT, 0.0), GREY, stand)
	_add_part(FlatMesh.flatten(_box(Vector3(0.5, 0.05, 0.3))), Vector3(0.0, PORT_HEIGHT - 0.28, 0.12), DARK, stand)
	var socket := CylinderMesh.new()
	socket.top_radius = 0.07
	socket.bottom_radius = 0.09
	socket.height = 0.16
	socket.radial_segments = 8
	socket.rings = 1
	var nozzle := MeshInstance3D.new()
	nozzle.mesh = FlatMesh.flatten(socket)
	nozzle.position = Vector3(0.0, PORT_HEIGHT, 0.12)
	nozzle.rotation.x = PI * 0.5
	nozzle.material_override = _material(TRIM_ORANGE)
	stand.add_child(nozzle)
	var label := _label(text, 40)
	label.position = Vector3(0.0, PORT_HEIGHT + 0.25, 0.07)
	stand.add_child(label)


## The manifest plate listing the units this pod was stocked for.
func _add_manifest(text: String) -> void:
	var stand := _stand_at(MANIFEST_PLACE)
	_add_part(FlatMesh.flatten(_box(Vector3(0.6, 0.42, 0.04))), Vector3(0.0, PLATE_HEIGHT, 0.0), DARK, stand)
	var label := _label(text, 28)
	label.position = Vector3(0.0, PLATE_HEIGHT, 0.03)
	stand.add_child(label)
	_manifest_at = label.global_position if label.is_inside_tree() else to_global(stand.position + Vector3.UP * PLATE_HEIGHT)


## The empty fabricator slot (a marked floor plate) and the fabricator model shown once the kit is fitted.
func _add_fabricator_slot() -> void:
	var stand := _stand_at(FABRICATOR_PLACE)
	_fabricator_slot = Node3D.new()
	stand.add_child(_fabricator_slot)
	_add_part(FlatMesh.flatten(_box(Vector3(0.9, 0.04, 0.7))), Vector3(0.0, 0.1, 0.0), DARK, _fabricator_slot)
	for side in [-1.0, 1.0]:
		_add_part(FlatMesh.flatten(_box(Vector3(0.9, 0.05, 0.06))), Vector3(0.0, 0.12, side * 0.35), TRIM_ORANGE,
			_fabricator_slot)
	_fabricator_model = MachineModels.build("fabricator")
	_fabricator_model.scale = Vector3.ONE * FABRICATOR_SCALE
	_fabricator_model.position.y = 0.08
	_fabricator_model.visible = false
	stand.add_child(_fabricator_model)


func _label(text: String, size: int) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.004
	label.modulate = PLATE_INK
	return label


func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


func _material(color: Color, glow: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	if glow:
		mat.emission_enabled = true
		mat.emission = color
	return mat


func _add_part(mesh: Mesh, at: Vector3, color: Color, parent: Node3D = self) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = _material(color)
	parent.add_child(node)
