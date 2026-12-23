class_name SiteBackdrop
extends MeshInstance3D
## The far ground of a preset site, from just inside its walkable tiles out to `backdrop_reach`
## (`SiteTerrain.backdrop_arrays`): the parts of the real landform too big to walk, such as Olympus's far pit walls,
## Candor's far wall or Jezero's rim. Scenery only (no collision). The scene's fog would bury it, so its shader thins the
## air beyond the tiles' edge by the terrain block's `haze_mult`; a dust storm still swallows it. Its corners lie too far
## apart to carry the beds in a steep face, so the shader draws those by height.
##
## Implements: design/gdd/mars-travel.md (Site Looks), stories 047 and 048.

const SHADER := preload("res://src/travel/site_backdrop.gdshader")


## Builds the mesh from `arrays`; `cfg` is the site's `terrain` block (its `half` is the tiles' edge and `haze_mult` the
## thinning beyond it).
func setup(arrays: Array, cfg: Dictionary) -> void:
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = built
	var material := ShaderMaterial.new()
	material.shader = SHADER
	Surfaces.dress_ground(material)
	material.set_shader_parameter(&"seam", float(cfg["half"]))
	material.set_shader_parameter(&"haze_mult", float(cfg["haze_mult"]))
	var beds := [Color(cfg["colors"]["steep_a"]), Color(cfg["colors"]["steep_b"])]
	var middle: Color = (beds[0] as Color).lerp(beds[1], 0.5)
	material.set_shader_parameter(&"bed_height", float(cfg["band_height"]))
	material.set_shader_parameter(&"bed_light", _against(beds[0], middle))
	material.set_shader_parameter(&"bed_dark", _against(beds[1], middle))
	if cfg.has("band_c_height"):
		material.set_shader_parameter(&"third_height", float(cfg["band_c_height"]))
		material.set_shader_parameter(&"third_bed", _against(Color(cfg["colors"]["band_c"]), middle))
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_group(SitePhoto.LEFT_OUT)


# How the light `color` sends back compares with `middle`'s, channel by channel.
static func _against(color: Color, middle: Color) -> Vector3:
	var a := color.srgb_to_linear()
	var b := middle.srgb_to_linear()
	return Vector3(a.r / b.r, a.g / b.g, a.b / b.b)
