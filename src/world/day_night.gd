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
## `span_deg` is how many degrees of sky the moon's longest axis spans from the eye (the real size seen from the
## surface of Mars, or a bright star's point for a moon whose real size is under a pixel).
const MOON_KEYS: Array[String] = ["span_deg", "stretch", "lumpiness", "color", "laps", "peak_time", "heading_deg", "peak_deg"]
const MOON_SHADER := preload("res://src/look/spatial_env_moon.gdshader")
const STAR_KEYS: Array[String] = ["count", "distance", "point_size", "min_height", "brightness", "rarity", "fade"]
## Stars run from blue-white to orange.
const STAR_COOL := Color(0.72, 0.82, 1.0)
const STAR_WARM := Color(1.0, 0.82, 0.64)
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
## The planet's one sun while walking the spherical Mars (ADR-0002 decision 7): the sun then stands where it really is
## for each place, `time_of_day` is home's clock and the HUD shows the local time where the player stands. Null on the
## flat sites.
var planet_sun: PlanetSun = null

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
var _star_material: ShaderMaterial
var _moons: Array[MeshInstance3D] = []
var _moon_cfgs: Array[Dictionary] = []
var _moon_material := ShaderMaterial.new()
var _applied_day: float = -1.0


## `cfg` is the `day` block. `noon_dir` points at the sun at noon (the fixed sun of the pre-cycle
## look), so midday keeps that look. Builds the stars, moons and the lamp on `camera`; `rng` is the
## visual generator (star layout, moon lumps).
## Drives site `sun` and terraform `look` from now on (`SiteManager.site_changed`).
func set_site(sun: DirectionalLight3D, look: WorldLook) -> void:
	_sun = sun
	_look = look
	# The new look starts in full day; forget the last daylight sent so the next frame composes it.
	_applied_day = -1.0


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
		# Bright stars are rare: most of the sky's stars are near the faint end.
		var glow := lerpf(stars["brightness"][0], stars["brightness"][1], pow(rng.randf(), float(stars["rarity"])))
		colors.append(Color(STAR_COOL.lerp(STAR_WARM, rng.randf()), glow))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var star_mesh := ArrayMesh.new()
	star_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	_star_material = Surfaces.stars(float(stars["point_size"]))
	_stars = MeshInstance3D.new()
	_stars.mesh = star_mesh
	_stars.material_override = _star_material
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars)

	# Lumpy low-poly moons: a coarse sphere with each corner pushed in or out, faces flat-tinted
	# from a fixed lit side so they read as rock while staying unshaded (no light needed at night).
	_moon_material.shader = MOON_SHADER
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
		var stretch := Vector3(moon["stretch"][0], moon["stretch"][1], moon["stretch"][2])
		# The sphere mesh is 1 m across, so scaling by the span's chord at `moon_distance` over the longest stretch
		# makes the longest axis span `span_deg`.
		var chord := 2.0 * tan(deg_to_rad(float(moon["span_deg"])) * 0.5) * float(cfg["moon_distance"])
		body.scale = stretch * chord / maxf(stretch.x, maxf(stretch.y, stretch.z))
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


## The sun's height signal at world point `at`: 1 at the noon height of the old fixed sun, 0 on the horizon, negative
## at night. On the flat sites it is `elevation_signal` of the clock; on the planet it is the real sun's height over
## `at`'s horizon, so night cold, solar output and daylight follow where things stand.
func signal_at(at: Vector3) -> float:
	if planet_sun == null:
		return elevation_signal(time_of_day, _night_fraction)
	return clampf(planet_sun.sun_dir(sol, time_of_day).dot(at.normalized()) / sin(_noon_elevation), -1.0, 1.0)


## Moves the clock on by `hours` game hours on a sol of `sol_hours` hours, counting every sol that passes.
func advance_hours(hours: float, sol_hours: float) -> void:
	time_of_day += hours / sol_hours
	while time_of_day >= 1.0:
		time_of_day -= 1.0
		sol += 1


func _process(delta: float) -> void:
	time_of_day += delta / day_seconds
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		sol += 1
	# The stars and moons ride with whichever camera draws (the player's, or the hop's riding camera).
	var view := get_viewport().get_camera_3d()
	var eye := (view if view != null else _camera).global_position
	var signal_now := signal_at(eye)
	var sky_fade: Array = _cfg["sky_fade"]
	var sun_fade: Array = _cfg["sun_fade"]
	var day := smoothstep(sky_fade[0], sky_fade[1], signal_now)
	var ramp := float(_cfg["drain_ramp"])
	_needs.night = 1.0 - smoothstep(-ramp, ramp, signal_now)
	_hud.time_of_day = planet_sun.local_time(eye, time_of_day) if planet_sun != null else time_of_day
	_hud.sol = sol
	_hud.is_night = signal_now < 0.0

	# The sun climbs to the old fixed sun at noon and swings a full turn of azimuth per sol.
	if planet_sun != null:
		_sun.global_basis = Basis.looking_at(-planet_sun.sun_dir(sol, time_of_day))
	else:
		var elevation := signal_now * _noon_elevation
		var flat := Vector3(_noon_dir.x, 0.0, _noon_dir.z).normalized().rotated(Vector3.UP, TAU * (0.5 - time_of_day))
		var sun_dir := flat * cos(elevation) + Vector3.UP * sin(elevation)
		_sun.basis = Basis.looking_at(-sun_dir)
	# On the planet the one sun always shines: it lights only what faces it, so the night side stays dark on its own
	# while the day side, seen from anywhere, stays lit.
	_sun.light_energy = _sun_energy * (1.0 if planet_sun != null else smoothstep(sun_fade[0], sun_fade[1], signal_now))
	_sun.visible = _sun.light_energy > 0.0
	Surfaces.set_sun(_sun.global_basis.z if _sun.visible else Vector3.DOWN)
	if day != _applied_day and (absf(day - _applied_day) > float(_cfg["look_epsilon"]) or day == 0.0 or day == 1.0):
		_applied_day = day
		_look.set_daylight(day, 1.0 - absf(clampf(signal_now * 4.0, -1.0, 1.0)))

	# Storm dust hides the stars and moons as it hides the rim.
	var dark := clampf(1.0 - day * float(_cfg["stars"]["fade"]), 0.0, 1.0) * (1.0 - _look.get_storm())
	var sky := Basis.IDENTITY
	if planet_sun != null:
		var ll := PlanetFrame.lat_lon(eye)
		var axes := PlanetFrame.site_axes(ll.x, ll.y)
		sky = Basis(axes["east"], axes["centre"], axes["south"])
	_stars.visible = dark > 0.0
	_star_material.set_shader_parameter(&"shown", dark)
	_stars.global_position = eye
	_moon_material.set_shader_parameter(&"shown", dark)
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
		_moons[i].global_position = eye + sky * (peak * cos(phase) + across * sin(phase)) * float(_cfg["moon_distance"])
		_moons[i].look_at(eye, sky.y)

	_lamp.light_energy = _lamp_energy * (1.0 - day)
	_lamp.visible = _lamp.light_energy > 0.0
