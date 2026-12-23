class_name DustWall
extends Node3D
## The storm front on the horizon: a few strips of boiling dust, one behind the other, curved into an arc upwind of the
## pod, torn along the top. The whole wall rises from the ground as the forecast runs out and thins away as the storm's
## own fog takes over. It stands round the map's centre just past the outer boundary (`world.boundary`), at the edge of the
## walkable land. Its shader gives it its billows; it ignores scene fog so it stays readable at that distance, and takes
## the hour's light like anything else.
##
## Implements: design/gdd/dust-storms.md (Visual/Audio: Forecast), story 013.

## Keys the `storm.wall` block must carry.
const KEYS: Array[String] = ["layers", "radius", "height", "base_y", "arc_deg", "segments", "jitter", "alpha", "back_alpha",
	"color"]
const SHADER := preload("res://src/look/spatial_env_dustfront.gdshader")
## Metres each strip's billows are shifted along from the one in front of it.
const SHIFT := 137.0

## The site's frame the wall's points are bent onto (set before `setup`).
var frame := SiteFrame.flat()
var _material := ShaderMaterial.new()
var _alpha: float


## `cfg` is the `storm.wall` block; `wind_deg` the storm's wind (the wall stands where it blows from).
func setup(cfg: Dictionary, wind_deg: float, visual_rng: RandomNumberGenerator) -> void:
	_alpha = cfg["alpha"]
	_material.shader = SHADER
	_material.set_shader_parameter(&"noise_map", LookTextures.get_texture(LookTextures.NOISE))
	_material.set_shader_parameter(&"color", Color(cfg["color"]))
	_material.set_shader_parameter(&"ragged", float(cfg["jitter"]))
	var wind := deg_to_rad(wind_deg)
	var upwind := atan2(cos(wind), -sin(wind))
	var layers := int(cfg["layers"])
	var segments := int(cfg["segments"])
	var arc := deg_to_rad(cfg["arc_deg"])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The far strips first, so the near ones blend over them.
	for layer in range(layers - 1, -1, -1):
		var t := float(layer) / maxf(layers - 1, 1.0)
		var radius := lerpf(cfg["radius"][0], cfg["radius"][1], t)
		var height := lerpf(cfg["height"][0], cfg["height"][1], t) * visual_rng.randf_range(0.9, 1.0)
		var shift := layer * SHIFT + visual_rng.randf() * SHIFT
		var first := (layers - 1 - layer) * (segments + 1) * 2
		for i in segments + 1:
			var angle := upwind + (float(i) / segments - 0.5) * arc
			var way := Vector3(cos(angle), 0.0, sin(angle))
			var flat := way * radius
			var foot := frame.to_world(flat + Vector3.UP * float(cfg["base_y"]))
			var top := frame.to_world(flat + Vector3.UP * height)
			var along := (frame.to_world(flat + Vector3(-way.z, 0.0, way.x)) - frame.to_world(flat)).normalized()
			# The strips thin out toward the arc's ends.
			var thick := lerpf(1.0, float(cfg["back_alpha"]), t) * smoothstep(0.0, 0.18, 0.5 - absf(float(i) / segments - 0.5))
			for k in 2:
				tool.set_normal(along.cross((top - foot).normalized()))
				tool.set_tangent(Plane(along, 1.0))
				tool.set_uv(Vector2(angle * radius + shift, k))
				tool.set_uv2(Vector2(height - float(cfg["base_y"]), 0.0))
				tool.set_color(Color(1.0, 1.0, 1.0, thick))
				tool.add_vertex(foot if k == 0 else top)
			if i < segments:
				var a := first + i * 2
				for corner: int in [a, a + 1, a + 2, a + 1, a + 3, a + 2]:
					tool.add_index(corner)
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = _material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = 200.0
	add_child(instance)
	add_to_group(SitePhoto.LEFT_OUT)
	visible = false


## Sets the wall: `rise` 0..1 is how far it has climbed and `fade` 0..1 how much of it still shows. A `rise` of 0 or
## `fade` of 0 hides it.
func set_state(rise: float, fade: float) -> void:
	visible = rise > 0.0 and fade > 0.0
	scale.y = maxf(rise, 0.001)
	_material.set_shader_parameter(&"opacity", _alpha * rise * fade)
