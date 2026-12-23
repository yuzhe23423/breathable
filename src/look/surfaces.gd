class_name Surfaces
extends RefCounted
## The materials of the realistic look, made and shared in one place, and the few settings every one of them reads
## (project shader globals): the way to the sun, how strongly the ground shows its authored colours, the dust on built
## things and whether the ground is the round planet.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   Surfaces.dress_ground(ground_material)            # gives a ground shader its pictures
##   Surfaces.set_sun(sun.global_basis.z)              # every frame, by DayNight
##   box.material_override = Surfaces.hull()           # what HullBuilder's meshes wear

const SKY_SHADER := preload("res://src/look/sky_env_mars.gdshader")
const ROCK_SHADER := preload("res://src/look/spatial_env_rock.gdshader")
const HULL_SHADER := preload("res://src/look/spatial_env_hull.gdshader")
const MINERAL_SHADER := preload("res://src/look/spatial_env_mineral.gdshader")
const ICE_SHADER := preload("res://src/look/spatial_env_ice.gdshader")
const STAR_SHADER := preload("res://src/look/spatial_env_star.gdshader")
const FILM_SHADER := preload("res://src/look/spatial_env_film.gdshader")
const PUFF_SHADER := preload("res://src/look/spatial_env_puff.gdshader")
const WATER_SHADER := preload("res://src/look/spatial_env_water.gdshader")
const RILL_SHADER := preload("res://src/look/spatial_env_rill.gdshader")
const LEAF_SHADER := preload("res://src/look/spatial_env_leaf.gdshader")
const FLAME_SHADER := preload("res://src/look/spatial_env_flame.gdshader")
const BEAM_SHADER := preload("res://src/look/spatial_env_beam.gdshader")
## How much brighter than its colours burning gas is drawn.
const FIRE_GAIN := 5.0
## How much lighter than its colour a floating label is drawn.
const LABEL_LIFT := 0.45
## A puff's size when it appears and when it is gone, against its own.
const PUFF_SWELL := Vector2(0.55, 1.7)
## Pixels across the soft puff picture, and how wide and thick a puff's middle is.
const PUFF_SIDE := 128
const PUFF_CORE := 0.1
const PUFF_OPACITY := 0.55
const DISC_SIDES := 48

static var _sun := Vector3.ZERO
static var _saturation := 1.0
static var _value := 1.0
static var _rock: ShaderMaterial
static var _hulls: Dictionary[Vector2, ShaderMaterial] = {}
static var _minerals: Dictionary[String, ShaderMaterial] = {}
static var _ices: Dictionary[String, ShaderMaterial] = {}
static var _glasses: Dictionary[Color, StandardMaterial3D] = {}
static var _cloth: ShaderMaterial
static var _puff_look: ShaderMaterial
static var _fire: StandardMaterial3D
static var _swell: Curve
static var _puff_picture: ImageTexture
static var _water_disc: ArrayMesh


## Gives `material` (any shader that includes mars_ground.gdshaderinc) the ground's pictures.
static func dress_ground(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"ground_albedo", LookTextures.get_texture(LookTextures.GROUND_ALBEDO))
	material.set_shader_parameter(&"ground_normal", LookTextures.get_texture(LookTextures.GROUND_NORMAL))
	material.set_shader_parameter(&"ground_zones", LookTextures.get_texture(LookTextures.ZONES))
	material.set_shader_parameter(&"ground_noise", LookTextures.get_texture(LookTextures.NOISE))


## The material of loose rock (`RockRows`), shared by all of it.
static func rock() -> ShaderMaterial:
	if _rock == null:
		_rock = ShaderMaterial.new()
		_rock.shader = ROCK_SHADER
		_rock.set_shader_parameter(&"ground_albedo", LookTextures.get_texture(LookTextures.GROUND_ALBEDO))
		_rock.set_shader_parameter(&"ground_normal", LookTextures.get_texture(LookTextures.GROUND_NORMAL))
	return _rock


## The material of every built surface (`HullBuilder`), shared by all of it. For a mesh tinted by its corners' colours
## alone (`ModelKit`), `rough` and `metal` set the finish of the whole.
static func hull(rough := 0.0, metal := 0.0) -> ShaderMaterial:
	var finish := Vector2(rough, metal)
	if not _hulls.has(finish):
		var material := ShaderMaterial.new()
		material.shader = HULL_SHADER
		material.set_shader_parameter(&"wear_map", LookTextures.get_texture(LookTextures.HULL_WEAR))
		material.set_shader_parameter(&"seam_map", LookTextures.get_texture(LookTextures.HULL_PANELS))
		material.set_shader_parameter(&"rough", rough)
		material.set_shader_parameter(&"metal", metal)
		_hulls[finish] = material
	return _hulls[finish]


## What deposits are made of, for a mesh tinted by its corners' colours. `finish` sets any of the shader's own settings
## (spatial_env_mineral.gdshader): rough, metal, grain, glow, through, dust, tile, tint. One material per finish.
static func mineral(finish: Dictionary[StringName, Variant]) -> ShaderMaterial:
	var key := str(finish)
	if not _minerals.has(key):
		var material := ShaderMaterial.new()
		material.shader = MINERAL_SHADER
		material.set_shader_parameter(&"ground_albedo", LookTextures.get_texture(LookTextures.GROUND_ALBEDO))
		material.set_shader_parameter(&"ground_normal", LookTextures.get_texture(LookTextures.GROUND_NORMAL))
		for setting: StringName in finish:
			material.set_shader_parameter(setting, finish[setting])
		_minerals[key] = material
	return _minerals[key]


## Ice and pale crystals, for a mesh tinted by its corners' colours. `finish` sets any of the shader's own settings
## (spatial_env_ice.gdshader): tint, milky, frosted, through, glow, dust, gap. One material per finish.
static func ice(finish: Dictionary[StringName, Variant]) -> ShaderMaterial:
	var key := str(finish)
	if not _ices.has(key):
		var material := ShaderMaterial.new()
		material.shader = ICE_SHADER
		material.set_shader_parameter(&"ground_noise", LookTextures.get_texture(LookTextures.NOISE))
		material.set_shader_parameter(&"wear_map", LookTextures.get_texture(LookTextures.HULL_WEAR))
		for setting: StringName in finish:
			material.set_shader_parameter(setting, finish[setting])
		_ices[key] = material
	return _ices[key]


## The night's stars: a points mesh whose colours hold each star's tint and, in alpha, its brightness. `size` is the pixels
## across the brightest. Fade them with the shader's `shown`.
static func stars(size: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STAR_SHADER
	material.set_shader_parameter(&"point_size", size)
	return material


## True for the materials that show bare metal on worn edges (`hull`), so a mesh maker knows to mark them.
static func wears(material: Material) -> bool:
	return material is ShaderMaterial and (material as ShaderMaterial).shader == HULL_SHADER


## Clear glass tinted `color` (its alpha is how much it hides), shared by every pane of that colour.
static func glass(color: Color) -> StandardMaterial3D:
	if not _glasses.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.06
		material.metallic_specular = 0.7
		_glasses[color] = material
	return _glasses[color]


## Cloth and other soft stuff tinted by its corners' colours: dusty, and never worn to metal.
static func cloth() -> ShaderMaterial:
	if _cloth == null:
		_cloth = hull(0.92).duplicate() as ShaderMaterial
		_cloth.set_shader_parameter(&"wear", 0.0)
	return _cloth


## A thin ragged patch on the ground, for a disc or plate `reach` metres from its middle to its rim: `cover` how much it
## hides, `ragged` how far its rim is eaten away, `rays` how far it is drawn out from the middle, all 0..1.
static func film(tint: Color, reach: float, cover := 0.9, ragged := 0.55, rough := 0.9, rays := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FILM_SHADER
	material.set_shader_parameter(&"noise_map", LookTextures.get_texture(LookTextures.NOISE))
	material.set_shader_parameter(&"tint", tint)
	material.set_shader_parameter(&"reach", reach)
	material.set_shader_parameter(&"cover", cover)
	material.set_shader_parameter(&"ragged", ragged)
	material.set_shader_parameter(&"rough", rough)
	material.set_shader_parameter(&"rays", rays)
	return material


## The colour to draw a floating label in so that it reads as `color`: the camera's exposure dims whatever is not lit.
static func label_ink(color: Color) -> Color:
	return color.lightened(LABEL_LIFT)


## Standing water of colour `tint`, for `water_disc`; the ground it lies in cuts its shore.
static func water(tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WATER_SHADER
	material.set_shader_parameter(&"noise_map", LookTextures.get_texture(LookTextures.NOISE))
	material.set_shader_parameter(&"tint", tint)
	return material


## A level disc 1 m from its middle to its rim, what water is drawn on.
static func water_disc() -> ArrayMesh:
	if _water_disc == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3.ZERO)
		for k in DISC_SIDES:
			var a := TAU * k / DISC_SIDES
			tool.add_vertex(Vector3(cos(a), 0.0, sin(a)))
		for k in DISC_SIDES:
			for corner: int in [0, 1 + k, 1 + (k + 1) % DISC_SIDES]:
				tool.add_index(corner)
		_water_disc = tool.commit()
	return _water_disc


## Meltwater of colour `tint` draped over the ground (spatial_env_rill.gdshader says what its mesh carries), each stretch
## filling over `takes` percent of the terraform meter and running at `flow` metres a second.
static func rill(tint: Color, takes: float, flow: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = RILL_SHADER
	material.set_shader_parameter(&"noise_map", LookTextures.get_texture(LookTextures.NOISE))
	material.set_shader_parameter(&"tint", tint)
	material.set_shader_parameter(&"takes", takes)
	material.set_shader_parameter(&"flow", flow)
	return material


## Grass and leaves (`PlantShapes`), drawn out to `seen` metres.
static func leaf(seen: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LEAF_SHADER
	material.set_shader_parameter(&"seen", seen)
	return material


## Dust, steam, smoke and mist: soft clouds that face the camera and let the sun shine through, each in its particle's
## colour. Draw it on `puff_mesh`. Duplicate it to set `tint`, `stretch` or `upright` for one effect alone.
static func puff() -> ShaderMaterial:
	if _puff_look == null:
		_puff_look = ShaderMaterial.new()
		_puff_look.shader = PUFF_SHADER
		_puff_look.set_shader_parameter(&"cloud", _cloud())
	return _puff_look


## Burning gas for particles: bright clouds that add their light, each in its particle's colour.
static func fire() -> StandardMaterial3D:
	if _fire == null:
		_fire = StandardMaterial3D.new()
		_fire.albedo_texture = _cloud()
		_fire.albedo_color = Color(FIRE_GAIN, FIRE_GAIN, FIRE_GAIN)
		_fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fire.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fire.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_fire.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_fire.billboard_keep_scale = true
		_fire.vertex_color_use_as_albedo = true
		_fire.vertex_color_is_srgb = true
		_fire.disable_fog = true
	return _fire


## Rocket exhaust for a cone that hangs `reach` metres down from its nozzle at the origin, tinted by its corners' colours.
static func flame(reach: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FLAME_SHADER
	material.set_shader_parameter(&"noise_map", LookTextures.get_texture(LookTextures.NOISE))
	material.set_shader_parameter(&"reach", reach)
	return material


## A shaft of `color` light `tall` metres high standing at the node's origin, for finding a place from afar.
static func beam(color: Color, tall: float, radius: float) -> MeshInstance3D:
	var column := CylinderMesh.new()
	column.top_radius = radius
	column.bottom_radius = radius
	column.height = tall
	column.radial_segments = 16
	column.rings = 1
	column.cap_top = false
	column.cap_bottom = false
	var material := ShaderMaterial.new()
	material.shader = BEAM_SHADER
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"tall", tall)
	var kit := SurfaceTool.new()
	kit.append_from(column, 0, Transform3D(Basis(), Vector3.UP * tall * 0.5))
	var node := MeshInstance3D.new()
	node.mesh = kit.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = tall
	node.add_to_group(SitePhoto.LEFT_OUT)
	return node


## The card a puff `across` metres wide is drawn on.
static func puff_mesh(across: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(across, across)
	return quad


## A flat site's sky material; `WorldLook` sets its colours.
static func sky() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SKY_SHADER
	material.set_shader_parameter(&"cloud_noise", LookTextures.get_texture(LookTextures.NOISE))
	return material


## Tells every surface which way the sun stands (`toward`, world space; `Vector3.ZERO` or below the horizon at night).
static func set_sun(toward: Vector3) -> void:
	if toward.is_equal_approx(_sun):
		return
	_sun = toward
	RenderingServer.global_shader_parameter_set(&"mars_sun_dir", toward)


## Sets how much of the ground's authored colour shows and how bright it is, from the tuning `light` block.
static func set_ground_tone(light: Dictionary) -> void:
	_saturation = float(light["ground_saturation"])
	_value = float(light["ground_value"])
	RenderingServer.global_shader_parameter_set(&"mars_ground_saturation", _saturation)
	RenderingServer.global_shader_parameter_set(&"mars_ground_value", _value)


## Tells every surface whether the ground is the round planet, so dust and light know which way is up.
static func set_round(round_planet: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"mars_round", round_planet)


## Sets the colour of the dust that settles on built things.
static func set_dust_color(color: Color) -> void:
	var linear := color.srgb_to_linear()
	RenderingServer.global_shader_parameter_set(&"mars_dust_color", Vector3(linear.r, linear.g, linear.b))


## Coats every built thing in storm dust, `amount` 0 (none added) to 1.
static func set_storm_dust(amount: float) -> void:
	RenderingServer.global_shader_parameter_set(&"mars_hull_dust", clampf(amount, 0.0, 1.0))


## Sets how far lichen has spread over stones and stony ground, 0 (none) to 1.
static func set_lichen(amount: float) -> void:
	RenderingServer.global_shader_parameter_set(&"mars_lichen", clampf(amount, 0.0, 1.0))


## Draws `particles` as soft clouds `across` metres wide, in `material` (`puff` or `fire`), that turn and swell as they
## drift.
static func dress_particles(particles: CPUParticles3D, across: float, material: Material = puff()) -> void:
	if _swell == null:
		_swell = Curve.new()
		_swell.max_value = PUFF_SWELL.y
		_swell.add_point(Vector2(0.0, PUFF_SWELL.x))
		_swell.add_point(Vector2(1.0, PUFF_SWELL.y))
	particles.mesh = puff_mesh(across)
	particles.material_override = material
	particles.angle_max = 360.0
	particles.scale_amount_curve = _swell
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The authored ground colour `c` as the ground shader shows it (`ground_tone`), for things that must match it, such as
## blocks fallen from a cliff.
static func ground_tone(c: Color) -> Color:
	var lit := c.srgb_to_linear()
	var grey := lit.r * 0.30 + lit.g * 0.59 + lit.b * 0.11
	return Color(lerpf(grey, lit.r, _saturation) * _value, lerpf(grey, lit.g, _saturation) * _value,
		lerpf(grey, lit.b, _saturation) * _value).linear_to_srgb()


# A cloud with a ragged rim, white, thickest in the middle.
static func _cloud() -> ImageTexture:
	if _puff_picture == null:
		var noise := FastNoiseLite.new()
		noise.seed = 7
		noise.frequency = 0.035
		noise.fractal_octaves = 4
		var middle := PUFF_SIDE * 0.5 - 0.5
		var bytes := PackedByteArray()
		bytes.resize(PUFF_SIDE * PUFF_SIDE * 2)
		for y in PUFF_SIDE:
			for x in PUFF_SIDE:
				var out := Vector2(x - middle, y - middle).length() / (PUFF_SIDE * 0.5)
				var thick := 1.0 - smoothstep(PUFF_CORE, 1.0, out + noise.get_noise_2d(x, y) * 0.45)
				var rim := 1.0 - smoothstep(0.8, 1.0, out)
				var at := (y * PUFF_SIDE + x) * 2
				bytes[at] = 255
				bytes[at + 1] = int(thick * thick * rim * PUFF_OPACITY * 255.0)
		var image := Image.create_from_data(PUFF_SIDE, PUFF_SIDE, false, Image.FORMAT_LA8, bytes)
		image.generate_mipmaps()
		_puff_picture = ImageTexture.create_from_image(image)
	return _puff_picture
