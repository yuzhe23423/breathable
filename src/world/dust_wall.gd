class_name DustWall
extends Node3D
## The storm front on the horizon: a few layers of low-poly, see-through ochre planes curved into an
## arc upwind of the player, each with a ragged top and a soft fade. The whole wall rises from the
## ground as the forecast runs out and thins away as the storm's own fog takes over. It follows the
## camera's position on the ground so it always stands at the horizon. Layout uses the look-only
## generator; the wall ignores scene fog so its colour stays readable at that distance.
##
## Implements: design/gdd/dust-storms.md (Visual/Audio: Forecast), story 013.

## Keys the `storm.wall` block must carry.
const KEYS: Array[String] = ["layers", "radius", "height", "base_y", "arc_deg", "segments", "jitter", "alpha", "top_alpha",
	"color", "night_color"]

var _day_color: Color
var _night_color: Color
var _material := StandardMaterial3D.new()
var _alpha: float
var _camera: Camera3D


## `cfg` is the `storm.wall` block; `wind_deg` the storm's wind (the wall stands where it blows from);
## `camera` is followed on the ground plane.
func setup(cfg: Dictionary, wind_deg: float, camera: Camera3D, visual_rng: RandomNumberGenerator) -> void:
	_camera = camera
	_day_color = Color(cfg["color"])
	_night_color = Color(cfg["night_color"])
	_alpha = cfg["alpha"]
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.vertex_color_use_as_albedo = true
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.disable_fog = true
	var wind := deg_to_rad(wind_deg)
	var upwind := atan2(cos(wind), -sin(wind))
	var layers := int(cfg["layers"])
	var segments := int(cfg["segments"])
	var arc := deg_to_rad(cfg["arc_deg"])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in layers:
		var t := float(layer) / maxf(layers - 1, 1.0)
		var radius := lerpf(cfg["radius"][0], cfg["radius"][1], t)
		var height := lerpf(cfg["height"][0], cfg["height"][1], t)
		var layer_alpha := lerpf(1.0, 0.55, t)
		var tops: Array[float] = []
		for i in segments + 1:
			tops.append(height * (1.0 - float(cfg["jitter"]) * visual_rng.randf()))
		for i in segments:
			var corners: Array[Vector3] = []
			var colors: Array[Color] = []
			for k in 4:
				var column := i + (k & 1)
				var angle := upwind + (float(column) / segments - 0.5) * arc
				var top := k >= 2
				corners.append(Vector3(cos(angle) * radius, tops[column] if top else float(cfg["base_y"]), sin(angle) * radius))
				colors.append(Color(1.0, 1.0, 1.0, layer_alpha * (float(cfg["top_alpha"]) if top else 1.0)))
			for k: int in [0, 1, 2, 1, 3, 2]:
				tool.set_color(colors[k])
				tool.add_vertex(corners[k])
	_mesh_instance(tool.commit())
	visible = false


## Sets the wall: `rise` 0..1 is how far it has climbed, `fade` 0..1 how much of it still shows and
## `daylight` 0..1 (1 day) picks its colour. A `rise` of 0 or `fade` of 0 hides it.
func set_state(rise: float, fade: float, daylight: float) -> void:
	visible = rise > 0.0 and fade > 0.0
	scale.y = maxf(rise, 0.001)
	_material.albedo_color = _night_color.lerp(_day_color, daylight)
	_material.albedo_color.a = _alpha * rise * fade


func _process(_delta: float) -> void:
	if visible:
		global_position = Vector3(_camera.global_position.x, 0.0, _camera.global_position.z)


func _mesh_instance(mesh: Mesh) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = 200.0
	add_child(instance)
