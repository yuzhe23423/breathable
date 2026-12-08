class_name WorldLook
extends RefCounted
## Applies the terraform meter to the look of the world: sky, fog, ambient and sun colour,
## the crater-basin water and the moss tint on the ground. Colours and levels are blended by
## percent between the keyframes of the `terraform` tuning block. It only pushes values into
## the objects it was given; callers decide when (the percent changing).
##
## Implements: design/game-brief.md (Look and references), story 005.

const COLOR_KEYS: Array[String] = ["sky_top", "sky_horizon", "ground_horizon", "ground_bottom",
	"fog_color", "fog_albedo", "ambient", "sun"]
## Keyframe keys every entry of `terraform.keyframes` must carry.
const KEYFRAME_KEYS: Array[String] = ["at", "fog_density_mult", "water_level"] + COLOR_KEYS

var _frames: Array[Dictionary] = []
var _env: Environment
var _sky_material: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _ground: ShaderMaterial
var _water: MeshInstance3D
var _fog_density: float
var _volumetric_density: float
var _moss_start: float
var _water_visible_from: float


## `cfg` is the `terraform` block, `light` the `light` block (base fog densities). The scene
## objects are those built by the crater.
func setup(cfg: Dictionary, light: Dictionary, env: Environment, sky_material: ProceduralSkyMaterial,
		sun: DirectionalLight3D, ground: ShaderMaterial, water: MeshInstance3D) -> void:
	_env = env
	_sky_material = sky_material
	_sun = sun
	_ground = ground
	_water = water
	_fog_density = light["fog_density"]
	_volumetric_density = light["volumetric_fog_density"]
	_moss_start = cfg["moss"]["start"]
	_water_visible_from = cfg["water"]["visible_from"]
	for raw: Dictionary in cfg["keyframes"]:
		var frame := {"at": float(raw["at"]), "fog_density_mult": float(raw["fog_density_mult"]),
			"water_level": float(raw["water_level"])}
		for key: String in COLOR_KEYS:
			frame[key] = Color(raw[key])
		_frames.append(frame)
	_ground.set_shader_parameter("moss_strength", cfg["moss"]["strength"])
	_ground.set_shader_parameter("moss_dark", Color(cfg["moss"]["color_dark"]))
	_ground.set_shader_parameter("moss_light", Color(cfg["moss"]["color_light"]))


## Moves sky, fog, light, water and ground to the look for `percent` (0..100).
func apply(percent: float) -> void:
	var low := 0
	while low < _frames.size() - 1 and _frames[low + 1]["at"] <= percent:
		low += 1
	var high := mini(low + 1, _frames.size() - 1)
	var span: float = _frames[high]["at"] - _frames[low]["at"]
	var t := clampf((percent - float(_frames[low]["at"])) / span, 0.0, 1.0) if span > 0.0 else 0.0
	var a: Dictionary = _frames[low]
	var b: Dictionary = _frames[high]
	_sky_material.sky_top_color = a["sky_top"].lerp(b["sky_top"], t)
	_sky_material.sky_horizon_color = a["sky_horizon"].lerp(b["sky_horizon"], t)
	_sky_material.ground_horizon_color = a["ground_horizon"].lerp(b["ground_horizon"], t)
	_sky_material.ground_bottom_color = a["ground_bottom"].lerp(b["ground_bottom"], t)
	_env.fog_light_color = a["fog_color"].lerp(b["fog_color"], t)
	_env.ambient_light_color = a["ambient"].lerp(b["ambient"], t)
	_sun.light_color = a["sun"].lerp(b["sun"], t)
	var density := lerpf(a["fog_density_mult"], b["fog_density_mult"], t)
	_env.fog_density = _fog_density * density
	if _env.volumetric_fog_enabled:
		_env.volumetric_fog_albedo = a["fog_albedo"].lerp(b["fog_albedo"], t)
		_env.volumetric_fog_density = _volumetric_density * density
	_water.visible = percent >= _water_visible_from
	_water.position.y = lerpf(a["water_level"], b["water_level"], t)
	_ground.set_shader_parameter("moss", clampf((percent - _moss_start) / (100.0 - _moss_start), 0.0, 1.0))
