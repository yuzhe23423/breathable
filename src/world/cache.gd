class_name Cache
extends Node3D
## The prop left where a suit unit's signal was lost: a low-poly crate with a canister strapped
## beside it and a tall beacon so it can be found again; a stack dropped from the backpack is a small one
## with no beacon. Look only; `Respawn` owns its contents.
##
## Implements: design/game-brief.md (Goal & fail state).

const CRATE_SIZE := Vector3(0.9, 0.55, 0.65)
const CRATE_COLOR := Color("5b5f66")
const TRIM_ORANGE := Color("ff9a3c")
const CANISTER_RADIUS := 0.16
const CANISTER_HEIGHT := 0.7
const CANISTER_COLOR := Color("cfd6da")
const BEACON_HEIGHT := 14.0
const BEACON_RADIUS := 0.05
const BEACON_COLOR := Color("7fe8ff")
const LIGHT_ENERGY := 1.5
const LIGHT_RANGE := 5.0
const SMALL_SCALE := 0.6

## A small cache (one dropped stack): smaller, with no beacon. Set before it enters the tree.
var small: bool = false


func _ready() -> void:
	var crate := BoxMesh.new()
	crate.size = CRATE_SIZE
	_add_part(crate, Vector3(0.0, CRATE_SIZE.y * 0.5, 0.0), CRATE_COLOR)
	for side: float in [-1.0, 1.0]:
		var band := BoxMesh.new()
		band.size = Vector3(0.08, CRATE_SIZE.y + 0.04, CRATE_SIZE.z + 0.04)
		_add_part(band, Vector3(side * CRATE_SIZE.x * 0.3, CRATE_SIZE.y * 0.5, 0.0), TRIM_ORANGE)
	var canister := CylinderMesh.new()
	canister.top_radius = CANISTER_RADIUS
	canister.bottom_radius = CANISTER_RADIUS
	canister.height = CANISTER_HEIGHT
	canister.radial_segments = 6
	canister.rings = 1
	_add_part(canister, Vector3(CRATE_SIZE.x * 0.5 + CANISTER_RADIUS + 0.05, CANISTER_HEIGHT * 0.5, 0.1), CANISTER_COLOR)
	if small:
		scale = Vector3.ONE * SMALL_SCALE
		return
	var glow := StandardMaterial3D.new()
	glow.albedo_color = BEACON_COLOR
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.disable_fog = true
	var rod := CylinderMesh.new()
	rod.top_radius = BEACON_RADIUS
	rod.bottom_radius = BEACON_RADIUS
	rod.height = BEACON_HEIGHT
	rod.radial_segments = 4
	rod.rings = 1
	var beam := MeshInstance3D.new()
	beam.mesh = rod
	beam.material_override = glow
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = CRATE_SIZE.y + BEACON_HEIGHT * 0.5
	add_child(beam)
	var lamp := OmniLight3D.new()
	lamp.light_color = BEACON_COLOR
	lamp.light_energy = LIGHT_ENERGY
	lamp.omni_range = LIGHT_RANGE
	lamp.position.y = CRATE_SIZE.y + 0.6
	add_child(lamp)


func _add_part(mesh: Mesh, at: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	part.mesh = FlatMesh.flatten(mesh)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	part.material_override = mat
	part.position = at
	add_child(part)
