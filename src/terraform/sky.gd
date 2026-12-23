class_name WorldLook
extends RefCounted
## Applies the terraform meter to the look of the world: sky (its clouds too), fog, ambient and sun colour,
## the crater-basin water and the moss tint on the ground. Colours and levels are blended by
## percent between the keyframes of the `terraform` tuning block. A daylight factor from the
## sol clock (`DayNight`) is composed on top: sky, fog and ambient blend toward the `day.night`
## colours as it falls and the sun warms toward `day.dusk_sun` around sunrise and sunset. It
## only pushes values into the objects it was given; callers decide when. A storm blend from
## `DustStorm` goes on last: it multiplies the fog densities by the storm size's factors and pulls
## the fog toward the `storm.fog_color` and fades out the fog's aerial perspective and sun scatter (they
## would pull the clear sky's colours and the sun's glow through the dust); at 0 the look is exactly the
## storm-free one.
##
## Implements: design/game-brief.md (Look and references), story 005.

const COLOR_KEYS: Array[String] = ["sky_top", "sky_horizon", "ground_horizon", "ground_bottom",
	"fog_color", "fog_albedo", "ambient", "sun"]
## Keyframe keys every entry of `terraform.keyframes` must carry.
const KEYFRAME_KEYS: Array[String] = ["at", "fog_density_mult", "water_level", "clouds"] + COLOR_KEYS
## Keys `day.night` must carry: the colours each terraform colour blends to at full night.
const NIGHT_KEYS: Array[String] = ["sky_top", "sky_horizon", "ground_horizon", "ground_bottom", "fog_color", "ambient"]
## Share of the ambient light that comes from the sky at night; the rest is the plain ambient colour. By day all of it
## comes from the sky.
const NIGHT_SKY_SHARE := 0.1
## The haze shines round the sun in full from this share of full daylight (one over it) on.
const SCATTER_FROM := 4.0

var _frames: Array[Dictionary] = []
var _env: Environment
var _sky_material: ShaderMaterial
var _sun: DirectionalLight3D
var _ground: ShaderMaterial
var _water: MeshInstance3D
var _fog_density: float
var _volumetric_density: float
var _moss_start: float
var _water_visible_from: float
## Terraform colours for the current percent, before daylight is composed on.
var _base: Dictionary = {}
var _night: Dictionary = {}
var _dusk_sun: Color
var _dusk_mix: float
var _day: float = 1.0
var _dusk: float = 0.0
var _sky_affect: float
var _aerial: float
var _sun_scatter: float
## Terraform fog density multiplier and volumetric albedo for the current percent, before the storm.
var _density_mult: float = 1.0
var _albedo: Color
var _storm: float = 0.0
var _storm_fog_mult: float = 1.0
var _storm_volumetric_mult: float = 1.0
var _storm_color: Color
var _storm_sky_affect: float
var _storm_energy: float
var _storm_sun: float
## Brightness of the sky and of the ambient light, by day (x) and at night (y).
var _sky_energy: Vector2
var _ambient_energy: Vector2


## `cfg` is the `terraform` block, `light` the `light` block (base fog densities), `day` the `day`
## block (night and dusk colours), `storm` the `storm` block (storm fog colour and sky blend). The scene objects are those
## built by the crater.
func setup(cfg: Dictionary, light: Dictionary, day: Dictionary, storm: Dictionary, env: Environment,
		sky_material: ShaderMaterial, sun: DirectionalLight3D, ground: ShaderMaterial, water: MeshInstance3D) -> void:
	_env = env
	_sky_material = sky_material
	_sun = sun
	_ground = ground
	_water = water
	_fog_density = light["fog_density"]
	_volumetric_density = light["volumetric_fog_density"]
	_sky_affect = light["fog_sky_affect"]
	_aerial = light["fog_aerial_perspective"]
	_sun_scatter = light["fog_sun_scatter"]
	_sky_energy = Vector2(light["sky_energy"], light["sky_energy_night"])
	_ambient_energy = Vector2(light["ambient_energy"], light["ambient_energy_night"])
	_storm_color = Color(storm["fog_color"])
	_storm_sky_affect = storm["sky_affect"]
	_storm_energy = storm["fog_energy"]
	_storm_sun = storm["sun_left"]
	_moss_start = cfg["moss"]["start"]
	_water_visible_from = cfg["water"]["visible_from"]
	for raw: Dictionary in cfg["keyframes"]:
		var frame := {"at": float(raw["at"]), "fog_density_mult": float(raw["fog_density_mult"]),
			"water_level": float(raw["water_level"]), "clouds": float(raw["clouds"])}
		for key: String in COLOR_KEYS:
			frame[key] = Color(raw[key])
		_frames.append(frame)
	for key: String in NIGHT_KEYS:
		_night[key] = Color(day["night"][key])
	_dusk_sun = Color(day["dusk_sun"])
	_dusk_mix = day["dusk_mix"]
	_ground.set_shader_parameter("moss_strength", cfg["moss"]["strength"])
	_ground.set_shader_parameter("moss_dark", Color(cfg["moss"]["color_dark"]))
	_ground.set_shader_parameter("moss_light", Color(cfg["moss"]["color_light"]))
	_ground.set_shader_parameter("pool_color", Color(cfg["water"]["color"]))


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
	for key: String in NIGHT_KEYS + ["sun"]:
		_base[key] = a[key].lerp(b[key], t)
	_push_colors()
	_sky_material.set_shader_parameter("cloud_cover", lerpf(a["clouds"], b["clouds"], t))
	_density_mult = lerpf(a["fog_density_mult"], b["fog_density_mult"], t)
	_albedo = a["fog_albedo"].lerp(b["fog_albedo"], t)
	_push_fog()
	_water.visible = percent >= _water_visible_from
	_water.position.y = lerpf(a["water_level"], b["water_level"], t)
	_ground.set_shader_parameter("lake", Vector4(_water.position.x, _water.position.z, _water.scale.x if _water.visible else 0.0,
		_water.position.y))
	_ground.set_shader_parameter("moss", clampf((percent - _moss_start) / (100.0 - _moss_start), 0.0, 1.0))


## Composes daylight on the terraform colours: `day` 1 is full day (the plain terraform look), 0 full
## night; `dusk` 1 is the sun on the horizon.
func set_daylight(day: float, dusk: float) -> void:
	_day = day
	_dusk = dusk
	_push_colors()


## Storm blend last set by `set_storm`: 0 clear, 1 full storm.
func get_storm() -> float:
	return _storm


## Composes a dust storm on top: `strength` 0 is clear (the look above, exactly), 1 full storm.
## `fog_mult` and `volumetric_mult` are the storm size's fog density factors reached at strength 1.
func set_storm(strength: float, fog_mult: float, volumetric_mult: float) -> void:
	_storm = strength
	_storm_fog_mult = fog_mult
	_storm_volumetric_mult = volumetric_mult
	_push_fog()
	_push_colors()


func _push_fog() -> void:
	# Densities blend geometrically so a quarter-strength storm reads as a quarter of the way there by eye.
	_env.fog_density = _fog_density * _density_mult * pow(_storm_fog_mult, _storm)
	_env.fog_sky_affect = lerpf(_sky_affect, _storm_sky_affect, _storm)
	_env.fog_aerial_perspective = _aerial * (1.0 - _storm)
	if _env.volumetric_fog_enabled:
		_env.volumetric_fog_albedo = _albedo.lerp(_storm_color, _storm)
		_env.volumetric_fog_density = _volumetric_density * _density_mult * pow(_storm_volumetric_mult, _storm)


func _push_colors() -> void:
	var lit := {}
	for key: String in NIGHT_KEYS:
		lit[key] = (_night[key] as Color).lerp(_base[key], _day)
	_sky_material.set_shader_parameter("sky_top_color", lit["sky_top"])
	_sky_material.set_shader_parameter("sky_horizon_color", lit["sky_horizon"])
	_sky_material.set_shader_parameter("ground_horizon_color", lit["ground_horizon"])
	_sky_material.set_shader_parameter("ground_bottom_color", lit["ground_bottom"])
	_sky_material.set_shader_parameter("energy", lerpf(_sky_energy.y, _sky_energy.x, _day))
	_sky_material.set_shader_parameter("daylight", _day)
	_sky_material.set_shader_parameter("dusk", _dusk)
	_sky_material.set_shader_parameter("clear_air", 1.0 - _storm)
	# Storm dust takes the night fog colour in the dark so it does not glow.
	_env.fog_light_color = (lit["fog_color"] as Color).lerp((_night["fog_color"] as Color).lerp(_storm_color, _day), _storm)
	_env.fog_light_energy = lerpf(1.0, _storm_energy, _storm * _day)
	# The haze shines toward a sun that has set, too (on the round planet it always stands somewhere), unless told not to.
	_env.fog_sun_scatter = _sun_scatter * (1.0 - _storm) * minf(1.0, _day * SCATTER_FROM)
	# Lit by the dimmed sun alone, the storm's haze near the eye would hide the bright dust behind it in the dark.
	_env.volumetric_fog_emission = _env.fog_light_color
	_env.volumetric_fog_emission_energy = _env.fog_light_energy * _storm
	_env.ambient_light_color = lit["ambient"]
	_env.ambient_light_sky_contribution = lerpf(NIGHT_SKY_SHARE, 1.0, _day)
	_env.ambient_light_energy = lerpf(_ambient_energy.y, _ambient_energy.x, _day)
	# The dust lets only a part of the sunlight through, and the rest glows in the air.
	var through := lerpf(1.0, _storm_sun, _storm)
	_sun.light_color = ((_base["sun"] as Color).lerp(_dusk_sun, _dusk * _dusk_mix).srgb_to_linear() * through).linear_to_srgb()
