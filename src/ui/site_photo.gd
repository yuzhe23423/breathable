class_name SitePhoto
extends SubViewport
## A site from straight above, as an orbiter photographs it: the picture on the site map. What stands on the site is shown
## a second time in a world of this viewport's own, with the same meshes and surfaces, so nothing is built or loaded
## twice; there the air is clear and the sun stands still, whatever the hour and the weather.
##
## Implements: design/game-brief.md (Features item 39); production/epics/breathable/story-040-map.md.
##
## Usage:
##   photo.take_in(site)                                     # what stands there now
##   photo.aim(Vector2(12, -30), Vector2(500, 250), pixels)  # frames a piece of it; drawn with the next frame
##   photo.let_go()                                          # the map was closed

## Keys of the tuning `map.photo` block: the most pixels of a picture, how strong the sun and the light from the sky are,
## the sky light's colour, and the heights (metres) the picture is taken from and reaches down to.
const KEYS: Array[String] = ["pixels", "sun_energy", "sky_energy", "sky_color", "from_height", "to_height"]
## What is in this group, and all below it, is left out: things that hang in the air, mark a spot or close the horizon.
const LEFT_OUT := &"off_the_map"

var _most: float
var _camera := Camera3D.new()
var _twins: Array[RID] = []
var _view: Array = []


## Takes the tuning blocks `map` (its `photo` block and the light's direction) and `light` (the picture's tone, that of
## the game).
func _init(map: Dictionary, light: Dictionary) -> void:
	var cfg: Dictionary = map["photo"]
	_most = cfg["pixels"]
	own_world_3d = true
	size = Vector2i(2, 2)
	render_target_update_mode = UPDATE_DISABLED
	screen_space_aa = SCREEN_SPACE_AA_SMAA
	mesh_lod_threshold = 1.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(map["outside_color"])
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(cfg["sky_color"])
	env.ambient_light_energy = cfg["sky_energy"]
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = light["exposure"]
	env.tonemap_agx_white = light["white"]
	env.tonemap_agx_contrast = light["contrast"]
	env.adjustment_enabled = true
	env.adjustment_saturation = light["saturation"]
	_camera.environment = env
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_camera.position.y = cfg["from_height"]
	_camera.far = float(cfg["from_height"]) - float(cfg["to_height"])
	add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-deg_to_rad(float(map["light_elevation_deg"])), PI - deg_to_rad(float(map["light_deg"])), 0.0)
	sun.light_energy = cfg["sun_energy"]
	sun.shadow_enabled = true
	sun.shadow_blur = light["shadow_blur"]
	sun.shadow_normal_bias = light["shadow_normal_bias"]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = _camera.far
	add_child(sun)


## Collects what stands on `site` now.
func take_in(site: Node3D) -> void:
	let_go()
	var world := world_3d.scenario if world_3d != null else find_world_3d().scenario
	var home := site.global_transform.affine_inverse()
	var waiting: Array[Node] = [site]
	while not waiting.is_empty():
		var node: Node = waiting.pop_back()
		if node.is_in_group(LEFT_OUT) or (node is Node3D and not (node as Node3D).visible):
			continue
		waiting.append_array(node.get_children())
		if node is MeshInstance3D or node is MultiMeshInstance3D:
			_show_again(node as GeometryInstance3D, world, home)


# Shows `node` in this viewport's `world` too; `home` leads from the game's world to the site's own ground.
func _show_again(node: GeometryInstance3D, world: RID, home: Transform3D) -> void:
	var twin := RenderingServer.instance_create2(node.get_base(), world)
	RenderingServer.instance_set_transform(twin, home * node.global_transform)
	RenderingServer.instance_geometry_set_cast_shadows_setting(twin, node.cast_shadow as RenderingServer.ShadowCastingSetting)
	RenderingServer.instance_geometry_set_lod_bias(twin, node.lod_bias)
	if node.material_override != null:
		RenderingServer.instance_geometry_set_material_override(twin, node.material_override.get_rid())
	_twins.append(twin)


## Lets go of everything collected and of the picture's memory.
func let_go() -> void:
	for twin in _twins:
		RenderingServer.free_rid(twin)
	_twins.clear()
	_view = []
	size = Vector2i(2, 2)


## Frames `extent` metres (east to west, north to south) round the ground position `centre` in a picture made for `pixels`
## of the window, and has it drawn with the next frame. The same view again draws nothing.
func aim(centre: Vector2, extent: Vector2, pixels: Vector2) -> void:
	var view := [centre, extent, pixels]
	if view == _view or pixels.x < 1.0 or pixels.y < 1.0:
		return
	_view = view
	size = Vector2i(pixels * minf(sqrt(_most / (pixels.x * pixels.y)), 1.0)).max(Vector2i(2, 2))
	_camera.position = Vector3(centre.x, _camera.position.y, centre.y)
	_camera.size = extent.y
	render_target_update_mode = UPDATE_ONCE


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for twin in _twins:
			RenderingServer.free_rid(twin)
