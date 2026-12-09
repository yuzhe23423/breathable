class_name Lander
extends Node3D
## A low-poly decommission lander for the ending: white hull with an orange band, four splayed
## legs, an engine bell with a flame and light, and a ring of dust puffs on the ground below it.
## The node sits on the ground; `show_state` lifts the craft and sets the flame and dust. Look only.
##
## Implements: design/game-brief.md (Features item 11), story 011.

const FLAME := Color("ffb347")
const DUST := Color("c9a27a")
const PUFFS := 9
const LIGHT_ENERGY := 6.0
const LIGHT_RANGE := 14.0

var _craft := Node3D.new()
var _flame: MeshInstance3D
var _light := OmniLight3D.new()
var _dust := Node3D.new()
var _dust_material := StandardMaterial3D.new()


## Builds the hull, legs, engine, flame and dust.
func build() -> void:
	add_child(_craft)
	_part(_cylinder(0.95, 1.1, 1.4), Vector3(0.0, 1.75, 0.0), MachineModels.WHITE)
	_part(_cylinder(0.35, 0.95, 0.7), Vector3(0.0, 2.8, 0.0), MachineModels.SHADE)
	_part(_cylinder(1.13, 1.13, 0.2), Vector3(0.0, 1.45, 0.0), MachineModels.ORANGE)
	_part(_cylinder(0.25, 0.5, 0.5), Vector3(0.0, 0.85, 0.0), MachineModels.DARK)
	var window := BoxMesh.new()
	window.size = Vector3(0.5, 0.3, 0.1)
	_part(window, Vector3(0.0, 2.15, -0.98), MachineModels.DARK)
	for i in 4:
		var angle := TAU * (i + 0.5) / 4.0
		var out := Vector3(sin(angle), 0.0, cos(angle))
		var leg := BoxMesh.new()
		leg.size = Vector3(0.12, 1.5, 0.12)
		var strut := _part(leg, out * 1.15 + Vector3.UP * 0.75, MachineModels.GREY)
		strut.rotate(out.cross(Vector3.UP).normalized(), 0.45)
		_part(_cylinder(0.28, 0.28, 0.06), out * 1.45 + Vector3.UP * 0.03, MachineModels.GREY)
	var flame_material := StandardMaterial3D.new()
	flame_material.albedo_color = Color(FLAME, 0.85)
	flame_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_material.disable_fog = true
	_flame = MeshInstance3D.new()
	_flame.mesh = _cylinder(0.45, 0.05, 1.8)
	_flame.material_override = flame_material
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.position.y = -0.2
	_craft.add_child(_flame)
	_light.light_color = FLAME
	_light.omni_range = LIGHT_RANGE
	_light.position.y = -0.4
	_craft.add_child(_light)
	_dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_material.roughness = 1.0
	add_child(_dust)
	var puff := SphereMesh.new()
	puff.radius = 0.7
	puff.height = 1.0
	puff.radial_segments = 6
	puff.rings = 3
	var puff_mesh := FlatMesh.flatten(puff)
	for i in PUFFS:
		var cloud := MeshInstance3D.new()
		cloud.mesh = puff_mesh
		cloud.material_override = _dust_material
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.rotation.y = TAU * i / PUFFS
		_dust.add_child(cloud)


## Lifts the craft `altitude` metres off the ground with the engine at `glow` (0..1); `dust` (0..1)
## is the dust cloud's opacity and `spread` its radius in metres.
func show_state(altitude: float, glow: float, dust: float, spread: float) -> void:
	_craft.position.y = altitude
	_flame.visible = glow > 0.0
	_flame.scale = Vector3(1.0, maxf(glow, 0.01), 1.0)
	_light.light_energy = LIGHT_ENERGY * glow
	_dust.visible = dust > 0.0
	_dust_material.albedo_color = Color(DUST, dust * 0.8)
	var count := _dust.get_child_count()
	for i in count:
		var cloud := _dust.get_child(i) as MeshInstance3D
		var angle := TAU * i / count
		cloud.position = Vector3(sin(angle) * spread, 0.3, cos(angle) * spread)
		cloud.scale = Vector3.ONE * (0.7 + spread * 0.25)


func _cylinder(top: float, bottom: float, height: float) -> ArrayMesh:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = 8
	shape.rings = 1
	return FlatMesh.flatten(shape)


func _part(mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	part.material_override = material
	part.position = at
	_craft.add_child(part)
	return part
