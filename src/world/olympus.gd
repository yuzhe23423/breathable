class_name Olympus
extends MeshInstance3D
## Olympus Mons on a plains region's horizon (its `plains.olympus` block): a huge, low shield volcano
## with gentle flanks and a summit caldera, scenery only (no collision, far outside the play bounds).
## Real fog would bury it at this range, so it skips fog and imitates it: its colour is hazed toward
## the live fog colour, and it fades out as the fog thickens past the clear-day density (dust storms).
##
## Implements: design/gdd/expansion.md (Core Rule 10), story 021.

## Keys the `olympus` block carries.
const KEYS: Array[String] = ["x", "z", "base_y", "radius", "height", "caldera_radius", "caldera_depth", "segments",
	"rings", "color", "haze", "alpha", "fade_power", "camera_far"]

var _env: Environment
var _clear_density: float
var _rock: Color
var _haze: float
var _alpha: float
var _fade_power: float
var _material := StandardMaterial3D.new()


## Builds the shield from `cfg` (the `olympus` block). `env` is the environment whose fog it imitates
## and `clear_density` the clear-day fog density it is fully shown at (`light.fog_density`).
func setup(cfg: Dictionary, env: Environment, clear_density: float) -> void:
	_env = env
	_clear_density = clear_density
	_rock = Color(cfg["color"])
	_haze = cfg["haze"]
	_alpha = cfg["alpha"]
	_fade_power = cfg["fade_power"]
	position = Vector3(cfg["x"], cfg["base_y"], cfg["z"])
	mesh = _build_mesh(cfg)
	_material.disable_fog = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.roughness = 1.0
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_process(0.0)


func _process(_delta: float) -> void:
	var clear := clampf(_clear_density / maxf(_env.fog_density, 0.000001), 0.0, 1.0)
	var color := _rock.lerp(_env.fog_light_color, _haze)
	color.a = _alpha * pow(clear, _fade_power)
	_material.albedo_color = color
	visible = color.a > 0.01


## Height over the base at distance `r` from the summit: a broad dome (steepest at its foot, where the
## basal scarp is) with the caldera sunk into its top.
static func profile(cfg: Dictionary, r: float) -> float:
	var s := clampf(r / float(cfg["radius"]), 0.0, 1.0)
	var caldera: float = cfg["caldera_radius"]
	return float(cfg["height"]) * (1.0 - s * s) - float(cfg["caldera_depth"]) * (1.0 - smoothstep(caldera * 0.6, caldera, r))


func _build_mesh(cfg: Dictionary) -> ArrayMesh:
	var segments := int(cfg["segments"])
	var rings := int(cfg["rings"])
	var radius: float = cfg["radius"]
	var caldera: float = cfg["caldera_radius"]
	# Rings bunch toward the summit so the caldera keeps its shape.
	var radii := PackedFloat32Array([0.0, caldera * 0.6, caldera * 0.85, caldera])
	for k in rings:
		radii.append(lerpf(caldera, radius, pow(float(k + 1) / rings, 1.4)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in radii.size() - 1:
		for i in segments:
			var a0 := TAU * i / segments
			var a1 := TAU * (i + 1) / segments
			var p00 := _point(cfg, radii[k], a0)
			var p01 := _point(cfg, radii[k], a1)
			var p10 := _point(cfg, radii[k + 1], a0)
			var p11 := _point(cfg, radii[k + 1], a1)
			for v: Vector3 in [p00, p10, p11, p00, p11, p01]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _point(cfg: Dictionary, r: float, angle: float) -> Vector3:
	return Vector3(cos(angle) * r, profile(cfg, r), sin(angle) * r)
