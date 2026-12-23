class_name Lander
extends Node3D
## The decommission lander of the ending: white hull with an orange band, four splayed legs, an engine bell with a flame
## and light, and dust blown out in a ring on the ground below it. The node sits on the ground; `show_state` lifts the
## craft and sets the flame and dust. Look only.
##
## Implements: design/game-brief.md (Features item 11), story 011.

const FLAME := Color("ffb347")
const FLAME_LENGTH := 2.4
const FLAME_MOUTH := 0.46
const DUST := Color("c9a27a")
const PUFFS := 40
const PUFF_WIDTH := 2.6
## Puffs of one ring stand up to this far in from its rim (as a share) and this high.
const PUFF_SPREAD := 0.55
const PUFF_HEIGHT := 0.9
const LAYOUT_SEED := 11
const LIGHT_ENERGY := 6.0
const LIGHT_RANGE := 14.0

var _craft := Node3D.new()
var _flame: Node3D
var _light := OmniLight3D.new()
var _dust := MultiMeshInstance3D.new()
# Each puff's place in the ring: angle, share of the radius, height, size.
var _puffs: Array[Vector4] = []


## Builds the hull, legs, engine, flame and dust.
func build() -> void:
	add_child(_craft)
	var hull := HullBuilder.new()
	hull.add(_drum(0.95, 1.1, 1.4), _up(1.75), MachineModels.WHITE)
	hull.add(_drum(0.35, 0.95, 0.7), _up(2.8), MachineModels.SHADE)
	hull.add(_drum(0.3, 0.36, 0.12), _up(3.2), MachineModels.GREY)
	hull.add(_drum(1.13, 1.13, 0.2), _up(1.45), MachineModels.ORANGE)
	hull.add(_drum(1.0, 1.0, 0.07), _up(2.44), MachineModels.GREY)
	hull.add(_drum(0.25, 0.5, 0.5), _up(0.85), MachineModels.DARK)
	hull.add(_box(Vector3(0.62, 0.42, 0.08)), Transform3D(Basis(), Vector3(0.0, 2.15, -0.97)), MachineModels.GREY)
	hull.add(_box(Vector3(0.5, 0.3, 0.1)), Transform3D(Basis(), Vector3(0.0, 2.15, -0.98)), HullBuilder.PANE)
	for i in 4:
		var angle := TAU * (i + 0.5) / 4.0
		var out := Vector3(sin(angle), 0.0, cos(angle))
		var side := out.cross(Vector3.UP).normalized()
		hull.add(_box(Vector3(0.12, 1.5, 0.12)), Transform3D(Basis(side, 0.45), out * 1.15 + Vector3.UP * 0.75), MachineModels.GREY)
		hull.add(_drum(0.035, 0.035, 1.05), Transform3D(Basis(side, 1.0), out * 1.12 + Vector3.UP * 0.55), MachineModels.SHADE)
		hull.add(_drum(0.24, 0.28, 0.07), Transform3D(Basis(), out * 1.45 + Vector3.UP * 0.035), MachineModels.GREY)
	_craft.add_child(hull.node())
	var kit := ModelKit.new()
	kit.add("flame", ModelKit.lathe(PackedVector2Array([Vector2(0.0, -FLAME_LENGTH), Vector2(FLAME_MOUTH * 0.8, -FLAME_LENGTH * 0.45),
		Vector2(FLAME_MOUTH, 0.0)]), 20), Transform3D.IDENTITY, FLAME)
	kit.add("flame", ModelKit.lathe(PackedVector2Array([Vector2(0.0, -FLAME_LENGTH * 0.5), Vector2(FLAME_MOUTH * 0.55, 0.0)]), 16),
		Transform3D.IDENTITY, Color.WHITE)
	_flame = kit.build({"flame": Surfaces.flame(FLAME_LENGTH)})
	(_flame.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.position.y = 0.62
	_craft.add_child(_flame)
	_light.light_color = FLAME
	_light.omni_range = LIGHT_RANGE
	_light.position.y = -0.4
	_craft.add_child(_light)
	var layout := RandomNumberGenerator.new()
	layout.seed = LAYOUT_SEED
	for i in PUFFS:
		_puffs.append(Vector4(TAU * (i + layout.randf()) / PUFFS, 1.0 - PUFF_SPREAD * layout.randf(), PUFF_HEIGHT * layout.randf(),
			layout.randf_range(0.7, 1.5)))
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_colors = true
	cloud.use_custom_data = true
	cloud.mesh = Surfaces.puff_mesh(PUFF_WIDTH)
	cloud.instance_count = PUFFS
	for i in PUFFS:
		cloud.set_instance_custom_data(i, Color(_puffs[i].x * 3.0, 0.0, 0.0, 0.0))
	_dust.multimesh = cloud
	_dust.material_override = Surfaces.puff()
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)


## Lifts the craft `altitude` metres off the ground with the engine at `glow` (0..1); `dust` (0..1)
## is the dust cloud's opacity and `spread` its radius in metres.
func show_state(altitude: float, glow: float, dust: float, spread: float) -> void:
	_craft.position.y = altitude
	_flame.visible = glow > 0.0
	_flame.scale = Vector3(1.0, maxf(glow, 0.01), 1.0)
	_light.light_energy = LIGHT_ENERGY * glow
	_dust.visible = dust > 0.0
	if not _dust.visible:
		return
	var swell := 0.7 + spread * 0.25
	for i in PUFFS:
		var puff := _puffs[i]
		var at := Vector3(sin(puff.x), 0.0, cos(puff.x)) * spread * puff.y + Vector3.UP * (0.3 + puff.z * swell)
		_dust.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * swell * puff.w), at))
		_dust.multimesh.set_instance_color(i, Color(DUST, dust))


func _drum(top: float, bottom: float, height: float) -> CylinderMesh:
	var drum := CylinderMesh.new()
	drum.top_radius = top
	drum.bottom_radius = bottom
	drum.height = height
	return drum


func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


func _up(y: float) -> Transform3D:
	return Transform3D(Basis(), Vector3.UP * y)
