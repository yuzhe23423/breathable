class_name Machine
extends Node3D
## A placed machine's scene node, built from its entry in `Machines`. Holds the model and, for
## the oxygen generator, the vapour wisp and the distance-attenuated hiss. The machine's effect
## on the player lives in `Needs` (read from the `Machines` data), not here.
##
## Implements: design/game-brief.md (First minute: it starts hissing, a faint wisp of vapour rises).

const HISS_RATE := 22050
const HISS_SECONDS := 1.5
const HISS_CROSSFADE := 0.2
const HISS_MAX_DISTANCE := 30.0
const HISS_UNIT_SIZE := 3.0
const HISS_VOLUME_DB := -14.0
const VAPOUR_COLOR := Color(1.0, 1.0, 1.0, 0.45)

static var _hiss: AudioStreamWAV
static var _vapour_material: StandardMaterial3D
static var _vapour_mesh: SphereMesh
static var _vapour_fade: Gradient

## Machine id from the `recipes` list.
var id: String


## Builds the model for `entry` ({id, x, z}) standing at `ground_y`.
func setup(entry: Dictionary, ground_y: float) -> void:
	id = entry["id"]
	position = Vector3(entry["x"], ground_y, entry["z"])
	add_child(MachineModels.build(id))
	if id == "o2gen":
		_add_vapour()
		_add_hiss()


func _add_vapour() -> void:
	if _vapour_mesh == null:
		_vapour_mesh = SphereMesh.new()
		_vapour_mesh.radius = 0.14
		_vapour_mesh.height = 0.28
		_vapour_mesh.radial_segments = 5
		_vapour_mesh.rings = 3
		_vapour_material = StandardMaterial3D.new()
		_vapour_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_vapour_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_vapour_material.vertex_color_use_as_albedo = true
		_vapour_fade = Gradient.new()
		_vapour_fade.colors = PackedColorArray([VAPOUR_COLOR, Color(VAPOUR_COLOR, 0.0)])
	var vapour := CPUParticles3D.new()
	vapour.position = MachineModels.O2GEN_VENT
	vapour.amount = 10
	vapour.lifetime = 2.6
	vapour.direction = Vector3.UP
	vapour.spread = 14.0
	vapour.initial_velocity_min = 0.5
	vapour.initial_velocity_max = 0.9
	vapour.gravity = Vector3(0.15, 0.1, 0.0)
	vapour.scale_amount_min = 0.8
	vapour.scale_amount_max = 1.6
	vapour.color_ramp = _vapour_fade
	vapour.mesh = _vapour_mesh
	vapour.material_override = _vapour_material
	vapour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vapour)


func _add_hiss() -> void:
	if _hiss == null:
		_hiss = _make_hiss()
	var player := AudioStreamPlayer3D.new()
	player.stream = _hiss
	player.position = MachineModels.O2GEN_VENT
	player.max_distance = HISS_MAX_DISTANCE
	player.unit_size = HISS_UNIT_SIZE
	player.volume_db = HISS_VOLUME_DB
	player.autoplay = true
	add_child(player)


## A seamless loop of high-passed noise; audio only, so it uses its own generator.
func _make_hiss() -> AudioStreamWAV:
	var count := int(HISS_RATE * HISS_SECONDS)
	var fade := int(HISS_RATE * HISS_CROSSFADE)
	var noise := RandomNumberGenerator.new()
	noise.seed = 2
	var raw := PackedFloat32Array()
	raw.resize(count + fade)
	var low := 0.0
	for i in count + fade:
		var white := noise.randf_range(-1.0, 1.0)
		low += (white - low) * 0.15
		raw[i] = (white - low) * 0.7
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var sample := raw[i]
		if i < fade:
			var t := float(i) / fade
			sample = raw[i] * sqrt(t) + raw[count + i] * sqrt(1.0 - t)
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 26000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = HISS_RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	return stream
