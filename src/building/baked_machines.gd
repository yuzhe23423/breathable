class_name BakedMachines
extends RefCounted
## Machines put together offline from real parts (`tools/machine-models`) and saved as scenes: one mesh for each set of parts
## that moves together, with `KIND_META` naming what draws it, a plainer shape that only casts the shadow (`SHADE`), and a
## mask that says where the machine has aged (`MachineSkins`). `MachineModels.build` hands these out for every id listed in `IDS`.
##
## Implements: design/game-brief.md (Look and references).
##
## Usage:
##   if BakedMachines.has("smelter"):
##       add_child(BakedMachines.build("smelter"))

const FOLDER := "res://assets/models/machines"
## Machines saved in `FOLDER`: `<id>.scn` and `<id>_mask.png` each.
const IDS: Array[String] = ["smelter", "shelter", "heater", "o2gen", "solar", "battery", "pole", "power", "melter", "co2x", "sabatier",
	"crate", "processor", "fabricator", "storage_locker", "terminal", "assembler", "printer", "cradle", "launch_pad", "greenhouse",
	"foundation", "wall", "window_wall", "roof", "airlock", "foundation_pier", "roof_cap", "airlock_step"]
## Meta on each mesh saying what draws it: "skin" the machine's own skins, "fire" the inside of a furnace, "lamp" a steady
## signal lamp, "status" the lamp that blinks while the machine runs, "beacon" an amber light behind a moulded lens, "lantern" a
## bulb behind tinted glass, "glass" clear glass, "tinted" glass that colours what shows through it, "water" a liquid standing in
## it, "ice" ice, "plant" living leaves, "drawn" the thin lines and flush screws on its faces, "shade" nothing: it only casts
## the shadow.
const KIND_META := &"kind"
## Meta on what holds the glass of lanterns: how far their bulbs light it (across, up).
const BULB_REACH_META := &"bulb_reach"
## Meta beside it when their glass is clear: the bulb's radius, half its height, and how far under its middle the lamp's floor lies.
const BULB_SIZE_META := &"bulb_size"
const FIRE_SHADER := preload("res://src/look/spatial_machine_fire.gdshader")
const BEACON_SHADER := preload("res://src/look/spatial_beacon.gdshader")
const LANTERN_SHADER := preload("res://src/look/spatial_lantern.gdshader")
const WATER_SHADER := preload("res://src/look/spatial_machine_water.gdshader")
const GLASS_SHADER := preload("res://src/look/spatial_machine_glass.gdshader")
const TINT_SHADER := preload("res://src/look/spatial_machine_tint.gdshader")
const LEAF_SHADER := preload("res://src/look/spatial_machine_leaf.gdshader")
const DRAWN_SHADER := preload("res://src/look/spatial_machine_drawn.gdshader")
## Lines and flush screws are too faint to see beyond this many metres.
const DRAWN_SEEN := 45.0
## The widest pool a machine can hold, in metres from its middle to its wall; the water shader carries the same number.
const POOL_MOST := 4.0
## How ice floating in a machine looks (`Surfaces.ice`).
const ICE_FINISH: Dictionary[StringName, Variant] = {&"milky": 0.16, &"frosted": 0.10, &"through": 0.7, &"dust": 0.0, &"gap": 0.04}
const LAMP_GLASS := Color("124a1e")
const LAMP_LIGHT := Color("23c24a")
const LAMP_ENERGY := 0.9
## Coarser versions of a mesh take over at this share of the distance Godot would wait for.
const LOD_BIAS := 0.6
## Machines that stand on the highest ground within this many metres of their middle: what is under them (legs, a skirt)
## reaches down to the rest, so no ground shows through a floor or a base.
const STANDS_OVER: Dictionary[String, float] = {"shelter": 4.28, "heater": 1.0, "o2gen": 0.98, "solar": 0.72, "battery": 0.9,
	"pole": 0.67, "power": 2.07, "melter": 2.0, "co2x": 0.77, "sabatier": 5.32, "crate": 0.95, "processor": 1.64, "greenhouse": 2.99}
## The most such a machine is raised over the ground under its middle, in metres.
const LIFT_MOST := 0.75
## The mesh that casts a machine's shadow, itself never seen.
const SHADE := "Shade"
## The mesh of what is under a machine. It only shows where the ground falls more than `UNDER_FROM` metres below the machine.
const UNDER := "Under"
const UNDER_FROM := 0.02
## What is under a machine casts a shadow of its own once the ground falls this many metres.
const UNDER_SHADE_FROM := 0.15
## The render layer machines are drawn on, so a lamp inside a case can leave them out.
const LAYER := 1 << 1
const RINGS := 3
const SPOKES := 16

static var _scenes: Dictionary[String, PackedScene] = {}
static var _fire: ShaderMaterial
static var _lamp: StandardMaterial3D
static var _beacon: ShaderMaterial
static var _lantern: ShaderMaterial
static var _water: ShaderMaterial
static var _glass: ShaderMaterial
static var _tint: ShaderMaterial
static var _drawn: ShaderMaterial
static var _leaf: ShaderMaterial


## Whether machine `id` has a baked model.
static func has(id: String) -> bool:
	return id in IDS


## A new copy of the model of machine `id`, what is under it hidden (`show_under`); copies share their meshes and materials.
static func build(id: String) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load(FOLDER.path_join("%s.scn" % id)) as PackedScene
	var model := _scenes[id].instantiate() as Node3D
	var skin := MachineSkins.material(load(FOLDER.path_join("%s_mask.png" % id)) as Texture2D)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.lod_bias = LOD_BIAS
		mesh.layers = LAYER
		if mesh.name == UNDER:
			mesh.visible = false
		match String(mesh.get_meta(KIND_META)):
			"skin":
				mesh.material_override = skin
			"fire":
				mesh.material_override = _fire_material()
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"lamp":
				mesh.material_override = _lamp_material()
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"beacon":
				if _beacon == null:
					_beacon = ShaderMaterial.new()
					_beacon.shader = BEACON_SHADER
				mesh.material_override = _beacon
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"lantern":
				light_lantern(mesh)
			"water", "ice":
				wet(mesh, String(mesh.get_meta(KIND_META)))
			"glass", "tinted":
				glaze(mesh, mesh.get_meta(KIND_META) == "tinted")
			"plant":
				mesh.material_override = _leaf_material()
			"drawn":
				line(mesh)
			"status":
				mesh.material_override = _lamp_material()
				mesh.set_meta(MachineModels.BLINK_META, true)
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model


## Shows what is under `model` (legs, a skirt) when the ground falls `gap` metres below the machine, and hides it on level ground;
## it casts a shadow when it stands clear of the ground, unless `shades` is false.
static func show_under(model: Node3D, gap: float, shades := true) -> void:
	var under := model.get_node_or_null(UNDER) as MeshInstance3D
	if under == null:
		return
	under.visible = gap > UNDER_FROM
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shades and gap > UNDER_SHADE_FROM else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How machine `id` stands with its middle at `at` (x, z) on `terrain`: x the height of its foot, y how far the ground under it
## falls below that.
static func footing(id: String, at: Vector2, terrain: Terrain) -> Vector2:
	var middle := terrain.height_at(at.x, at.y)
	if not STANDS_OVER.has(id):
		return Vector2(middle, 0.0)
	var high := middle
	var low := middle
	for ring in RINGS:
		var r := STANDS_OVER[id] * (ring + 1) / RINGS
		for spoke in SPOKES:
			var a := TAU * spoke / SPOKES
			var ground := terrain.height_at(at.x + cos(a) * r, at.y + sin(a) * r)
			high = maxf(high, ground)
			low = minf(low, ground)
	high = minf(high, middle + LIFT_MOST)
	return Vector2(high, high - low)


## Lights `mesh`, the glass of lanterns, by the bulbs its corners name.
static func light_lantern(mesh: MeshInstance3D) -> void:
	if _lantern == null:
		_lantern = ShaderMaterial.new()
		_lantern.shader = LANTERN_SHADER
	mesh.material_override = _lantern
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_instance_shader_parameter(&"bulb_reach", mesh.get_parent().get_meta(BULB_REACH_META) as Vector2)
	mesh.set_instance_shader_parameter(&"bulb_size", mesh.get_parent().get_meta(BULB_SIZE_META, Vector3.ZERO) as Vector3)


## Draws `mesh` as `what` its machine holds, "water" or "ice", in its corners' colours.
static func wet(mesh: MeshInstance3D, what: String) -> void:
	if what == "water" and _water == null:
		_water = ShaderMaterial.new()
		_water.shader = WATER_SHADER
		_water.set_shader_parameter("noise_map", LookTextures.get_texture(LookTextures.NOISE))
	mesh.material_override = _water if what == "water" else Surfaces.ice(ICE_FINISH)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Draws `mesh` as clear glass, in its corners' tint; `tinted` glass also takes the rest out of the light that comes through it.
static func glaze(mesh: MeshInstance3D, tinted := false) -> void:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = GLASS_SHADER
		_glass.set_shader_parameter("noise_map", LookTextures.get_texture(LookTextures.NOISE))
	if tinted and _tint == null:
		_tint = ShaderMaterial.new()
		_tint.shader = TINT_SHADER
		_tint.next_pass = _glass.duplicate()
		_tint.next_pass.render_priority = 1
	mesh.material_override = _tint if tinted else _glass
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Draws `mesh` as thin lines and flush screws lying on a machine's faces.
static func line(mesh: MeshInstance3D) -> void:
	if _drawn == null:
		_drawn = ShaderMaterial.new()
		_drawn.shader = DRAWN_SHADER
	mesh.material_override = _drawn
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end = DRAWN_SEEN


static func _leaf_material() -> ShaderMaterial:
	if _leaf == null:
		_leaf = ShaderMaterial.new()
		_leaf.shader = LEAF_SHADER
		_leaf.set_shader_parameter("noise_map", LookTextures.get_texture(LookTextures.NOISE))
	return _leaf


static func _fire_material() -> ShaderMaterial:
	if _fire == null:
		_fire = ShaderMaterial.new()
		_fire.shader = FIRE_SHADER
		_fire.set_shader_parameter("skin_colour", LookTextures.get_texture(MachineSkins.COLOUR))
		_fire.set_shader_parameter("noise_map", LookTextures.get_texture(LookTextures.NOISE))
	return _fire


static func _lamp_material() -> StandardMaterial3D:
	if _lamp == null:
		_lamp = StandardMaterial3D.new()
		_lamp.albedo_color = LAMP_GLASS
		_lamp.roughness = 0.12
		_lamp.emission_enabled = true
		_lamp.emission = LAMP_LIGHT
		_lamp.emission_energy_multiplier = LAMP_ENERGY
	return _lamp
