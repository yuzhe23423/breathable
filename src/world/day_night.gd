class_name DayNight
extends Node3D
## The sol clock: advances the time of day and drives everything that follows it: the sun's
## path and energy, the daylight factor `WorldLook` composes over the terraform colours, the
## star field, the two moons, the player's headlamp and the night blend of the needs drains.
## Time of day runs 0..1 with 0 = midnight and 0.5 = noon; the night is centred on midnight
## and lasts `night_fraction` of the day. Values come from the `day` tuning block.
##
## Implements: design/game-brief.md (Features 8, Challenge), story 008.

## Keys every entry of `day.moons` must carry.
const MOON_KEYS: Array[String] = ["radius", "stretch", "lumpiness", "color", "laps", "peak_time", "heading_deg", "peak_deg"]
const STAR_KEYS: Array[String] = ["count", "distance", "point_size", "min_height", "brightness", "fade"]
const LAMP_KEYS: Array[String] = ["energy", "range", "angle_deg", "attenuation", "color", "tilt_deg", "offset"]
const MOON_SEGMENTS := 8
const MOON_RINGS := 4
## Side of a moon that reads as sunlit (mesh space) and how dark the far side gets.
const MOON_LIT_SIDE := Vector3(-0.6, 0.5, 0.6)
const MOON_SHADE_MIN := 0.35

## Time of day, 0..1 (0 = midnight, 0.5 = noon).
var time_of_day: float
## Length of a full sol in seconds.
var day_seconds: float
## Sol number shown on the HUD; rises at each midnight.
var sol: int = 1

var _cfg: Dictionary
var _night_fraction: float
var _noon_dir: Vector3
var _noon_elevation: float
var _sun: DirectionalLight3D
var _sun_energy: float
var _look: WorldLook
var _camera: Camera3D
var _needs: Needs
var _hud: PlayerHud
var _lamp: SpotLight3D
var _lamp_energy: float
var _stars: MeshInstance3D
var _star_material := StandardMaterial3D.new()
var _moons: Array[MeshInstance3D] = []
var _moon_cfgs: Array[Dictionary] = []
var _moon_material := StandardMaterial3D.new()
var _applied_day: float = -1.0


## `cfg` is the `day` block. `noon_dir` points at the sun at noon (the fixed sun of the pre-cycle
## look), so midday keeps that look. Builds the stars, moons and the lamp on `camera`; `rng` is the
## visual generator (star layout, moon lumps).
func setup(cfg: Dictionary, noon_dir: Vector3, sun: DirectionalLight3D, sun_energy: float, look: WorldLook,
		camera: Camera3D, needs: Needs, hud: PlayerHud, rng: RandomNumberGenerator) -> void:
	_cfg = cfg
	time_of_day = cfg["start_time"]
	day_seconds = cfg["day_seconds"]
	_night_fraction = cfg["night_fraction"]
	_noon_dir = noon_dir.normalized()
	_noon_elevation = asin(_noon_dir.y)
	_sun = sun
	_sun_energy = sun_energy
	_look = look
	_camera = camera
	_needs = needs
	_hud = hud

	var stars: Dictionary = cfg["stars"]
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for i in int(stars["count"]):
		var y := rng.randf_range(stars["min_height"], 1.0)
		var around := rng.randf() * TAU
		var flat := sqrt(1.0 - y * y)
		points.append(Vector3(cos(around) * flat, y, sin(around) * flat) * float(stars["distance"]))
		var glow := rng.randf_range(stars["brightness"][0], stars["brightness"][1])
		colors.append(Color(glow, glow, glow))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var star_mesh := ArrayMesh.new()
	star_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	_star_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_material.vertex_color_use_as_albedo = true
	_star_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_material.disable_fog = true
	_star_material.use_point_size = true
	_star_material.point_size = stars["point_size"]
	_stars = MeshInstance3D.new()
	_stars.mesh = star_mesh
	_stars.material_override = _star_material
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars)

	# Lumpy low-poly moons: a coarse sphere with each corner pushed in or out, faces flat-tinted
	# from a fixed lit side so they read as rock while staying unshaded (no light needed at night).
	_moon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_moon_material.vertex_color_use_as_albedo = true
	_moon_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_moon_material.disable_fog = true
	var lit := MOON_LIT_SIDE.normalized()
	for moon: Dictionary in cfg["moons"]:
		var sphere := SphereMesh.new()
		sphere.radial_segments = MOON_SEGMENTS
		sphere.rings = MOON_RINGS
		var lumps := {}
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var faces := sphere.get_faces()
		var base := Color(moon["color"])
		for f in range(0, faces.size(), 3):
			var tri: Array[Vector3] = []
			for corner: Vector3 in [faces[f], faces[f + 1], faces[f + 2]]:
				var key := corner.snappedf(0.001)
				if not lumps.has(key):
					lumps[key] = 1.0 + rng.randf_range(-1.0, 1.0) * float(moon["lumpiness"])
				tri.append(corner * float(lumps[key]))
			var shade := lerpf(MOON_SHADE_MIN, 1.0, maxf((tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized().dot(lit), 0.0))
			st.set_color(Color(base.r * shade, base.g * shade, base.b * shade))
			for corner: Vector3 in tri:
				st.add_vertex(corner)
		var body := MeshInstance3D.new()
		body.mesh = st.commit()
		body.material_override = _moon_material
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.scale = Vector3(moon["stretch"][0], moon["stretch"][1], moon["stretch"][2]) * float(moon["radius"])
		add_child(body)
		_moons.append(body)
		_moon_cfgs.append(moon)

	var lamp: Dictionary = cfg["lamp"]
	_lamp = SpotLight3D.new()
	_lamp_energy = lamp["energy"]
	_lamp.light_color = Color(lamp["color"])
	_lamp.spot_range = lamp["range"]
	_lamp.spot_angle = lamp["angle_deg"]
	_lamp.spot_attenuation = lamp["attenuation"]
	_lamp.shadow_enabled = false
	_lamp.position = Vector3(lamp["offset"][0], lamp["offset"][1], lamp["offset"][2])
	_lamp.rotation.x = deg_to_rad(lamp["tilt_deg"])
	camera.add_child(_lamp)


## Sun height signal for time of day `t`: 1 at noon, 0 at sunrise and sunset, negative at night
## (the night spans `night_fraction` of the day around midnight).
static func elevation_signal(t: float, night_fraction: float) -> float:
	var b := cos(PI * night_fraction)
	return (-cos(TAU * t) + b) / (1.0 + b)


func _process(delta: float) -> void:
	time_of_day += delta / day_seconds
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		sol += 1
	var signal_now := elevation_signal(time_of_day, _night_fraction)
	var sky_fade: Array = _cfg["sky_fade"]
	var sun_fade: Array = _cfg["sun_fade"]
	var day := smoothstep(sky_fade[0], sky_fade[1], signal_now)
	var ramp := float(_cfg["drain_ramp"])
	_needs.night = 1.0 - smoothstep(-ramp, ramp, signal_now)
	_hud.time_of_day = time_of_day
	_hud.sol = sol
	_hud.is_night = signal_now < 0.0

	# The sun climbs to the old fixed sun at noon and swings a full turn of azimuth per sol.
	var elevation := signal_now * _noon_elevation
	var flat := Vector3(_noon_dir.x, 0.0, _noon_dir.z).normalized().rotated(Vector3.UP, TAU * (0.5 - time_of_day))
	var sun_dir := flat * cos(elevation) + Vector3.UP * sin(elevation)
	_sun.basis = Basis.looking_at(-sun_dir)
	_sun.light_energy = _sun_energy * smoothstep(sun_fade[0], sun_fade[1], signal_now)
	_sun.visible = _sun.light_energy > 0.0
	if day != _applied_day and (absf(day - _applied_day) > float(_cfg["look_epsilon"]) or day == 0.0 or day == 1.0):
		_applied_day = day
		_look.set_daylight(day, 1.0 - absf(clampf(signal_now * 4.0, -1.0, 1.0)))

	# Storm dust hides the stars and moons as it hides the rim.
	var dark := clampf(1.0 - day * float(_cfg["stars"]["fade"]), 0.0, 1.0) * (1.0 - _look.get_storm())
	var eye := _camera.global_position
	_stars.visible = dark > 0.0
	_star_material.albedo_color.a = dark
	_stars.global_position = eye
	_moon_material.albedo_color.a = dark
	for i in _moons.size():
		var moon := _moon_cfgs[i]
		_moons[i].visible = dark > 0.0
		# Each moon runs a great circle through its peak point (heading, peak elevation), topping it
		# at `peak_time` and rising and setting `laps` times a sol.
		var heading := deg_to_rad(moon["heading_deg"])
		var peak_up := deg_to_rad(moon["peak_deg"])
		var peak := Vector3(sin(heading) * cos(peak_up), sin(peak_up), -cos(heading) * cos(peak_up))
		var across := Vector3(-cos(heading), 0.0, -sin(heading))
		var phase := TAU * float(moon["laps"]) * (time_of_day - float(moon["peak_time"]))
		_moons[i].global_position = eye + (peak * cos(phase) + across * sin(phase)) * float(_cfg["moon_distance"])
		_moons[i].look_at(eye)

	_lamp.light_energy = _lamp_energy * (1.0 - day)
	_lamp.visible = _lamp.light_energy > 0.0
