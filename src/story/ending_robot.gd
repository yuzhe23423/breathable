class_name EndingRobot
extends Node3D
## The player's body as the ending reveals it: a low-poly, flat-shaded robot in the suit's white and
## orange palette, a metal head with two glowing eyes, holding its round gold-visor helmet in its
## right hand. Faces -z with its feet at y = 0. Look only: the ending drives `pose`.
##
## Implements: design/game-brief.md (Features item 11, Look and references), story 011.

const METAL := Color("8d9098")
const GOLD := Color("d9a441")
const EYE := Color("7fe8ff")
const EYE_OFF := Color("1d2a30")
## Height of the eyes above the feet.
const EYE_HEIGHT := 1.64
const HIP_HEIGHT := 0.74
const NECK_HEIGHT := 0.72
const SHOULDER := Vector3(0.4, 0.64, 0.0)

var _hips := Node3D.new()
var _neck := Node3D.new()
var _arm_right := Node3D.new()
var _arm_left := Node3D.new()
var _helmet := Node3D.new()
var _eye_material := StandardMaterial3D.new()
var _materials: Dictionary = {}
var _hold_arm: float
var _slump_arm: float
var _slump_head: float
var _slump_roll: float
var _slump_lean: float
var _helmet_turn: float
var _eye_energy: float


## Builds the parts; `cfg` is the `ending` tuning block (hold and slump angles, eye energy).
func build(cfg: Dictionary) -> void:
	_hold_arm = deg_to_rad(float(cfg["hold_arm_deg"]))
	_slump_arm = deg_to_rad(float(cfg["slump_arm_deg"]))
	_slump_head = deg_to_rad(float(cfg["slump_head_deg"]))
	_slump_roll = deg_to_rad(float(cfg["slump_roll_deg"]))
	_slump_lean = deg_to_rad(float(cfg["slump_lean_deg"]))
	_helmet_turn = deg_to_rad(float(cfg["helmet_turn_deg"]))
	_eye_energy = cfg["eye_energy"]
	var white := MachineModels.WHITE
	var orange := MachineModels.ORANGE
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(0.2, 0.72, 0.24), Vector3(side * 0.14, 0.36, 0.0), white)
		_box(self, Vector3(0.24, 0.14, 0.32), Vector3(side * 0.14, 0.07, -0.03), orange)
	_hips.position.y = HIP_HEIGHT
	add_child(_hips)
	_box(_hips, Vector3(0.46, 0.16, 0.28), Vector3(0.0, 0.04, 0.0), MachineModels.GREY)
	_box(_hips, Vector3(0.62, 0.6, 0.38), Vector3(0.0, 0.4, 0.0), white)
	_box(_hips, Vector3(0.64, 0.08, 0.4), Vector3(0.0, 0.5, 0.0), orange)
	_box(_hips, Vector3(0.22, 0.14, 0.03), Vector3(0.0, 0.32, -0.2), MachineModels.DARK)
	_box(_hips, Vector3(0.48, 0.5, 0.2), Vector3(0.0, 0.42, 0.28), MachineModels.SHADE)
	_neck.position.y = NECK_HEIGHT
	_hips.add_child(_neck)
	_cylinder(_neck, 0.07, 0.07, 0.12, Vector3(0.0, 0.04, 0.0), MachineModels.DARK)
	_box(_neck, Vector3(0.34, 0.28, 0.3), Vector3(0.0, EYE_HEIGHT - HIP_HEIGHT - NECK_HEIGHT, 0.0), METAL)
	_box(_neck, Vector3(0.3, 0.1, 0.02), Vector3(0.0, 0.18, -0.155), MachineModels.DARK)
	_eye_material.emission_enabled = true
	for side: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(0.07, 0.05, 0.03)
		eye.mesh = shape
		eye.material_override = _eye_material
		eye.position = Vector3(side * 0.075, 0.18, -0.165)
		_neck.add_child(eye)
	_cylinder(_neck, 0.012, 0.012, 0.18, Vector3(0.11, 0.4, 0.05), MachineModels.DARK)
	_box(_neck, Vector3(0.05, 0.05, 0.05), Vector3(0.11, 0.5, 0.05), orange)
	for arm: Node3D in [_arm_left, _arm_right]:
		var side := -1.0 if arm == _arm_left else 1.0
		arm.position = Vector3(side * SHOULDER.x, SHOULDER.y, SHOULDER.z)
		_hips.add_child(arm)
		_box(arm, Vector3(0.18, 0.16, 0.2), Vector3.ZERO, orange)
		_box(arm, Vector3(0.15, 0.62, 0.16), Vector3(0.0, -0.33, 0.0), white)
		_box(arm, Vector3(0.17, 0.08, 0.18), Vector3(0.0, -0.58, 0.0), orange)
		_box(arm, Vector3(0.13, 0.12, 0.14), Vector3(0.0, -0.69, 0.0), MachineModels.GREY)
	_arm_left.rotation.z = -0.08
	_helmet.position = Vector3(0.12, -0.84, -0.04)
	_arm_right.add_child(_helmet)
	var shell := SphereMesh.new()
	shell.radius = 0.23
	shell.height = 0.48
	shell.radial_segments = 10
	shell.rings = 6
	_part(_helmet, FlatMesh.flatten(shell), Vector3.ZERO, white)
	var visor := SphereMesh.new()
	visor.radius = 0.24
	visor.height = 0.48
	visor.radial_segments = 10
	visor.rings = 6
	# Slightly narrower than the shell and pushed forward, so only its front half shows: one gold face.
	var gold := _part(_helmet, FlatMesh.flatten(visor), Vector3(0.0, 0.02, -0.035), GOLD)
	gold.scale = Vector3(0.9, 0.78, 1.0)
	var glossy := gold.material_override as StandardMaterial3D
	glossy.metallic = 0.5
	glossy.roughness = 0.15
	_cylinder(_helmet, 0.2, 0.2, 0.06, Vector3(0.0, -0.2, 0.0), orange)
	pose(0.0, 1.0)


## `slump` 0..1 lowers the helmet arm, tilts the head and leans the body forward; `glow` 0..1 is
## the eye brightness.
func pose(slump: float, glow: float) -> void:
	_hips.rotation.x = -_slump_lean * slump
	_neck.rotation = Vector3(-_slump_head * slump, 0.0, _slump_roll * slump)
	_arm_right.rotation.x = lerpf(_hold_arm, _slump_arm, slump)
	# Undo the arm's and body's pitch so the visor stays level, turned `helmet_turn_deg` across the body.
	_helmet.basis = Basis(Vector3.RIGHT, -_arm_right.rotation.x - _hips.rotation.x) * Basis(Vector3.UP, _helmet_turn)
	_eye_material.albedo_color = EYE_OFF.lerp(EYE, glow)
	_eye_material.emission = EYE
	_eye_material.emission_energy_multiplier = _eye_energy * glow


## Shows or hides the head (hidden while the camera is inside it).
func set_head_visible(shown: bool) -> void:
	_neck.visible = shown


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	_part(parent, shape, at, color)


func _cylinder(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, color: Color) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = 8
	shape.rings = 1
	_part(parent, FlatMesh.flatten(shape), at, color)


func _part(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.7
		_materials[color] = material
	part.material_override = _materials[color]
	part.position = at
	parent.add_child(part)
	return part
