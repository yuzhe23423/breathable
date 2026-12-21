class_name Machine
extends Node3D
## A placed machine's scene node, built from its entry in `Machines`. Holds the model and, for
## the oxygen generator, the vapour wisp and the distance-attenuated hiss; for the nursery, the
## saplings growing one after another; for the seeder, the puffs of green bits. While its entry's
## `running` is not false a machine spins its fans, puffs steam from its vents and blinks its status
## light; all three stop while it is idle. The machine's
## effect on the player lives in `Needs` (read from the `Machines` data), not here.
##
## Implements: design/game-brief.md (First minute: it starts hissing, a faint wisp of vapour rises;
## Features item 7), story 007, story 027.

const HISS_RATE := 22050
const HISS_SECONDS := 1.5
const HISS_CROSSFADE := 0.2
const HISS_MAX_DISTANCE := 30.0
const HISS_UNIT_SIZE := 3.0
const HISS_VOLUME_DB := -14.0
const VAPOUR_COLOR := Color(1.0, 1.0, 1.0, 0.45)
const SPRAY_DIRECTION := Vector3(1.0, 0.4, 0.0)
const SPRAY_EXPLOSIVENESS := 0.9
const SPRAY_BIT_SIZE := 0.08
## Mars surface gravity, so the bits fall like everything else.
const SPRAY_GRAVITY := Vector3(0.0, -3.71, 0.0)
const SAPLING_MIN_SCALE := 0.01
const STEAM_RADIUS := 0.14
## Spread blink phases between machines by position, so a row of them does not blink in step.
const PHASE_X := 0.37
const PHASE_Z := 0.71

static var _hiss: AudioStreamWAV
static var _dust_overlay: StandardMaterial3D
static var _dust_max_alpha: float = 0.0
static var _vapour_material: StandardMaterial3D
static var _vapour_mesh: SphereMesh
static var _vapour_fade: Gradient
static var _spray_mesh: BoxMesh
static var _spray_material: StandardMaterial3D
static var _fx: Dictionary = {}
static var _status_material: StandardMaterial3D
static var _steam_mesh: SphereMesh
static var _steam_material: StandardMaterial3D
static var _steam_fade: Gradient

## Machine id from the `recipes` list.
var id: String
## The `Machines` entry this node shows.
var entry: Dictionary:
	get:
		return _entry

var _saplings: Array[Node3D] = []
var _age: float = 0.0
var _sapling_interval: float
var _sapling_grow: float
var _growing: bool = false
var _entry: Dictionary
var _fans: Array[Node3D] = []
var _lights: Array[MeshInstance3D] = []
var _steams: Array[CPUParticles3D] = []
var _running: bool = true
var _clock: float = 0.0


## Sets the running animations and the shelter lamp from the `effects` tuning block. Call before machines
## are built; machines built without it stand still and the shelter has no lamp.
static func setup_effects(cfg: Dictionary) -> void:
	_fx = cfg
	var look: Dictionary = cfg["machines"]
	var light := Color(look["light_color"])
	_status_material = StandardMaterial3D.new()
	_status_material.albedo_color = light
	_status_material.emission_enabled = true
	_status_material.emission = light
	_status_material.emission_energy_multiplier = look["light_energy"]
	var steam: Dictionary = look["steam"]
	var tint := Color(steam["color"])
	_steam_mesh = SphereMesh.new()
	_steam_mesh.radius = STEAM_RADIUS
	_steam_mesh.height = STEAM_RADIUS * 2.0
	_steam_mesh.radial_segments = 5
	_steam_mesh.rings = 3
	_steam_material = StandardMaterial3D.new()
	_steam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_steam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_steam_material.vertex_color_use_as_albedo = true
	_steam_fade = Gradient.new()
	_steam_fade.colors = PackedColorArray([Color(tint, float(steam["alpha"])), Color(tint, 0.0)])


## Sets the dust layer every machine wears in a storm: `color` is the dust, `max_alpha` its opacity at
## full tint. Call before machines are built; it also clears any tint left by an earlier scene.
static func setup_dust(color: Color, max_alpha: float) -> void:
	_dust_overlay = StandardMaterial3D.new()
	_dust_overlay.albedo_color = Color(color, 0.0)
	_dust_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_overlay.roughness = 1.0
	_dust_max_alpha = max_alpha


## Dusts every machine, placed now or later, by `amount` (0 clean, 1 fully dusty).
static func set_dust(amount: float) -> void:
	if _dust_overlay != null:
		_dust_overlay.albedo_color.a = _dust_max_alpha * clampf(amount, 0.0, 1.0)


## Builds the model for `entry` ({id, x, z, turns}) standing at `ground_y`, turned `turns` quarter turns. `growth` is the `scenery`
## tuning block; `age` is how many seconds old the machine starts (saplings already grown).
func setup(entry: Dictionary, ground_y: float, growth: Dictionary, age: float) -> void:
	id = entry["id"]
	_entry = entry
	position = Vector3(entry["x"], ground_y, entry["z"])
	rotation.y = int(entry.get("turns", 0)) * PI * 0.5
	var model := MachineModels.build(id)
	add_child(model)
	if _dust_overlay != null:
		_overlay_dust(model)
	if id == "o2gen":
		_add_vapour()
		_add_hiss()
	elif id == "seeder":
		_add_spray(growth["seeder"])
	elif id == "shelter":
		_add_lamp()
	elif id == "nursery":
		for child: Node in model.get_children():
			if child.has_meta(MachineModels.SAPLING_META):
				_saplings.append(child)
		_sapling_interval = growth["nursery"]["sapling_interval"]
		_sapling_grow = growth["nursery"]["sapling_grow_seconds"]
		_age = age
		_growing = not _saplings.is_empty()
		_grow_saplings()
	if not _fx.is_empty():
		_collect_animated(model)
		for at: Vector3 in MachineModels.STEAM_VENTS.get(id, []):
			_steams.append(_add_steam(at))
		_clock = fposmod(position.x * PHASE_X + position.z * PHASE_Z, float(_fx["machines"]["blink_period"]))
		_set_running(_entry.get("running", true))
	set_process(_growing or _is_animated())


## Warm light under the shelter dome (`effects.shelter`), so the inside reads as a lit room and glows
## through the windows and the doorway.
func _add_lamp() -> void:
	if _fx.is_empty():
		return
	var cfg: Dictionary = _fx["shelter"]
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, cfg["lamp_height"], 0.0)
	lamp.light_color = Color(cfg["lamp_color"])
	lamp.light_energy = cfg["lamp_energy"]
	lamp.omni_range = cfg["lamp_range"]
	add_child(lamp)


## Finds the model's spinning pivots and status lights; the lights wear the shared status material.
func _collect_animated(node: Node) -> void:
	for child: Node in node.get_children():
		if child.has_meta(MachineModels.SPIN_META):
			_fans.append(child)
		if child is MeshInstance3D and child.has_meta(MachineModels.BLINK_META):
			(child as MeshInstance3D).material_override = _status_material
			_lights.append(child)
		_collect_animated(child)


func _is_animated() -> bool:
	return not (_fans.is_empty() and _lights.is_empty() and _steams.is_empty())


func _set_running(running: bool) -> void:
	_running = running
	for steam in _steams:
		steam.emitting = running
	if not running:
		for light in _lights:
			light.visible = false


## Steam rising from a vent at `at` while the machine runs (`effects.machines.steam`).
func _add_steam(at: Vector3) -> CPUParticles3D:
	var cfg: Dictionary = _fx["machines"]["steam"]
	var steam := CPUParticles3D.new()
	steam.position = at
	steam.amount = int(cfg["amount"])
	steam.lifetime = cfg["lifetime"]
	steam.direction = Vector3.UP
	steam.spread = cfg["spread"]
	steam.initial_velocity_min = cfg["speed"][0]
	steam.initial_velocity_max = cfg["speed"][1]
	steam.gravity = Vector3.ZERO
	steam.scale_amount_min = cfg["size"][0]
	steam.scale_amount_max = cfg["size"][1]
	steam.color_ramp = _steam_fade
	steam.mesh = _steam_mesh
	steam.material_override = _steam_material
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(steam)
	return steam


## Every mesh of `node` draws the shared dust layer over its own material.
func _overlay_dust(node: Node) -> void:
	for child: Node in node.get_children():
		if child is MeshInstance3D and not child.has_meta(MachineModels.NO_DUST_META):
			(child as MeshInstance3D).material_overlay = _dust_overlay
		_overlay_dust(child)


func _process(delta: float) -> void:
	if _growing:
		_age += delta
		_grow_saplings()
	if not _is_animated():
		set_process(_growing)
		return
	var running: bool = _entry.get("running", true)
	if running != _running:
		_set_running(running)
	if not _running:
		return
	_clock += delta
	var look: Dictionary = _fx["machines"]
	var turn: float = float(look["fan_speed"]) * delta
	for fan in _fans:
		fan.rotate_object_local(Vector3.UP, turn * float(fan.get_meta(MachineModels.SPIN_META)))
	var lit := fposmod(_clock, float(look["blink_period"])) < float(look["blink_on"])
	for light in _lights:
		light.visible = lit


## Sapling i grows from 0 to full between i * interval and that plus the grow time.
func _grow_saplings() -> void:
	for i in _saplings.size():
		var s := smoothstep(0.0, 1.0, clampf((_age - i * _sapling_interval) / _sapling_grow, 0.0, 1.0))
		_saplings[i].visible = s > 0.0
		_saplings[i].scale = Vector3.ONE * maxf(s, SAPLING_MIN_SCALE)
	if _age >= (_saplings.size() - 1) * _sapling_interval + _sapling_grow:
		_growing = false


## A burst of green bits from the spout every `puff_seconds` (one particle cycle per puff).
func _add_spray(cfg: Dictionary) -> void:
	if _spray_mesh == null:
		_spray_mesh = BoxMesh.new()
		_spray_mesh.size = Vector3.ONE * SPRAY_BIT_SIZE
		_spray_material = StandardMaterial3D.new()
		_spray_material.albedo_color = Color(cfg["color"])
		_spray_material.roughness = 0.8
	var spray := CPUParticles3D.new()
	spray.position = MachineModels.SEEDER_SPOUT
	spray.amount = cfg["amount"]
	spray.lifetime = cfg["puff_seconds"]
	spray.explosiveness = SPRAY_EXPLOSIVENESS
	spray.direction = SPRAY_DIRECTION
	spray.spread = cfg["spread"]
	spray.initial_velocity_min = cfg["speed_min"]
	spray.initial_velocity_max = cfg["speed_max"]
	spray.gravity = SPRAY_GRAVITY
	spray.mesh = _spray_mesh
	spray.material_override = _spray_material
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)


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


## Turns every particle effect's gravity from the local map's down to `upright`'s (the machine's spot on the planet),
## as each was first set.
func stand_effects(upright: Basis) -> void:
	for node in find_children("*", "CPUParticles3D", true, false):
		var particles := node as CPUParticles3D
		if not particles.has_meta(&"local_gravity"):
			particles.set_meta(&"local_gravity", particles.gravity)
		particles.gravity = upright * Vector3(particles.get_meta(&"local_gravity"))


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
