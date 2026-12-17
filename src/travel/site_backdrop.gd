class_name SiteBackdrop
extends MeshInstance3D
## The far ground of a preset site, from just inside its walkable tiles out to `backdrop_reach`
## (`SiteTerrain.backdrop_arrays`): the parts of the real landform too big to walk, such as Olympus's far pit walls,
## Candor's far wall or Jezero's rim. Scenery only (no collision). Real fog would bury it, so its shader skips fog
## and hazes it itself, matching the live fog colour and density up to the tiles' edge and thinning beyond it by the
## terrain block's `haze_mult`, so a dust storm still swallows it.
##
## Implements: design/gdd/mars-travel.md (Site Looks), stories 047 and 048.

const SHADER := preload("res://src/travel/site_backdrop.gdshader")

var _env: Environment
var _material := ShaderMaterial.new()


## Builds the mesh from `arrays` and hazes it with `env`'s fog; `cfg` is the site's `terrain` block (its `half` is
## the tiles' edge and `haze_mult` the thinning beyond it).
func setup(arrays: Array, env: Environment, cfg: Dictionary) -> void:
	_env = env
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = built
	_material.shader = SHADER
	_material.set_shader_parameter("seam", float(cfg["half"]))
	_material.set_shader_parameter("haze_mult", float(cfg["haze_mult"]))
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_process(0.0)


func _process(_delta: float) -> void:
	_material.set_shader_parameter("haze_color", _env.fog_light_color)
	_material.set_shader_parameter("density", _env.fog_density)
