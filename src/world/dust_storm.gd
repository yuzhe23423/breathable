class_name DustStorm
extends Node3D
## Thin dust storms: at seeded intervals a storm front blows through for `duration` seconds,
## ramping in and out over `ramp_seconds`. While it blows, `WorldLook` thickens and tints the fog,
## `Needs` drains warmth faster and streaks of dust blow past the camera. Pauses with the tree
## (title, pause menu); `stop` clears it at once for good (the ending). Values come from the
## `storm` tuning block.
##
## Implements: design/game-brief.md (Your systems: dust storms), story 012.

## Emitted when a storm front starts to roll in.
signal storm_started
## Emitted when a storm has fully cleared on its own.
signal storm_ended

## Keys `storm.dust` must carry.
const DUST_KEYS: Array[String] = ["amount", "lifetime", "box", "speed", "spread_deg", "wind_deg", "size", "color", "alpha"]

## Storm strength now, 0 (clear) to 1 (full storm).
var strength: float = 0.0
## Seconds of play until the next storm starts; counts down only while clear.
var until_next: float

var _cfg: Dictionary
## Storm timing generator, seeded once from the gameplay generator so the same seed gives the same
## storm times whatever else draws from it later.
var _rng := RandomNumberGenerator.new()
var _look: WorldLook
var _needs: Needs
var _camera: Camera3D
var _dust := CPUParticles3D.new()
var _dust_material := StandardMaterial3D.new()
var _dust_alpha: float
## Seconds into the current storm; negative while clear.
var _age: float = -1.0


## `cfg` is the `storm` block. `rng` is the gameplay generator (storm times), `visual_rng` the
## look-only one (dust particle seed). The dust follows `camera`.
func setup(cfg: Dictionary, rng: RandomNumberGenerator, visual_rng: RandomNumberGenerator, look: WorldLook,
		needs: Needs, camera: Camera3D) -> void:
	_cfg = cfg
	_rng.seed = rng.randi()
	until_next = _rng.randf_range(cfg["first_after"][0], cfg["first_after"][1])
	_look = look
	_needs = needs
	_camera = camera
	needs.storm_warmth_mult = cfg["warmth_mult"]

	# Thin wide billboards blown along the wind in world space: they read as sideways streaks.
	var dust: Dictionary = cfg["dust"]
	_dust_alpha = dust["alpha"]
	_dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_material.vertex_color_use_as_albedo = true
	_dust_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_dust_material.albedo_color = Color(Color(dust["color"]), 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(dust["size"][0], dust["size"][1])
	quad.material = _dust_material
	var wind := deg_to_rad(dust["wind_deg"])
	_dust.mesh = quad
	_dust.amount = dust["amount"]
	_dust.lifetime = dust["lifetime"]
	_dust.preprocess = dust["lifetime"]
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(dust["box"][0], dust["box"][1], dust["box"][2])
	_dust.direction = Vector3(sin(wind), 0.0, -cos(wind))
	_dust.spread = dust["spread_deg"]
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = dust["speed"][0]
	_dust.initial_velocity_max = dust["speed"][1]
	_dust.use_fixed_seed = true
	_dust.seed = visual_rng.randi()
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.emitting = false
	add_child(_dust)


## Starts a storm `age` seconds in: 0 rolls in from clear, `ramp_seconds` is full strength at once.
func start(age: float) -> void:
	_age = age
	_dust.emitting = true
	storm_started.emit()


## Clears any storm at once and stops storms for good (the ending).
func stop() -> void:
	_clear()
	set_process(false)


func _process(delta: float) -> void:
	if _age < 0.0:
		until_next -= delta
		if until_next <= 0.0:
			start(0.0)
		return
	_age += delta
	var duration := float(_cfg["duration"])
	if _age >= duration:
		_clear()
		until_next = _rng.randf_range(_cfg["interval"][0], _cfg["interval"][1])
		storm_ended.emit()
		return
	_dust.global_position = _camera.global_position
	_set_strength(smoothstep(0.0, _cfg["ramp_seconds"], minf(_age, duration - _age)))


func _clear() -> void:
	_age = -1.0
	_dust.emitting = false
	_set_strength(0.0)


func _set_strength(value: float) -> void:
	if value == strength:
		return
	strength = value
	_look.set_storm(value)
	_needs.storm = value
	_dust_material.albedo_color.a = _dust_alpha * value
