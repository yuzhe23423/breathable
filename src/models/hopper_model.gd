class_name HopperModel
extends RefCounted
## The methalox hopper, rebuilt in code from its image-to-3D scan (the scan was the measuring stick only): a
## chamfered-octagon cabin on a tapered octagonal body, four two-part legs on orange pads, a bell nozzle, a ladder and
## landing at the door, an awning, cyan windows and a cap with an antenna. Metres, Y up, standing on the ground at
## y = 0, door toward +Z. The root is a `HopperRig`: the legs, door, flame and dust are its moving parts. The sizes the game walks on (cabin floor and walls, door, landing, ladder, legs) are
## `MachineModels.HOPPER_*`; the rest are named here, taken from the scan scaled to the cabin's real width.
##
## Implements: design/gdd/mars-travel.md (rule 6), the 2026-12-17 picture approved on the model approvals board.

## Corners cut off the cabin's square (and the body's) so it reads as the picture's octagon while every face keeps
## the door's width; metres off each corner along both sides.
const CABIN_CUT := 0.52
## Wall thickness of the cabin.
const WALL := 0.08
## Height of the doorway above the cabin floor.
const DOOR_HEIGHT := 1.7
## The lower body: half-width at its widest, where its widest section starts and ends (above the ground), how far its
## base is drawn in, and where its base is.
const BODY_HALF := 1.5
const BODY_CUT := 0.62
const BODY_WIDE_FROM := 1.75
const BODY_WIDE_TO := 2.2
const BODY_BASE := 1.1
const BODY_BASE_IN := 0.42
## The nozzle's bell: its radius at the mouth and at the throat, and where its mouth is.
const NOZZLE_MOUTH := 0.46
const NOZZLE_THROAT := 0.2
const NOZZLE_BOTTOM := 0.55
## Where each leg meets the body (out from the centre on each axis, and up), the strut thicknesses (upper, lower),
## where the upper strut gives way to the lower (share of the leg), and the foot pad's radius and thickness.
const LEG_TOP_OUT := 1.1
const LEG_TOP_Y := 1.8
const LEG_UPPER := 0.21
const LEG_LOWER := 0.14
const LEG_KNEE := 0.5
const FOOT_RADIUS := 0.36
const FOOT_HEIGHT := 0.1
## The cap on the roof: its height, how far its top is drawn in, and the corner cut of its top.
const CAP_HEIGHT := 0.28
const CAP_IN := 0.3
const CAP_TOP_CUT := 0.38
const ANTENNA := 0.55
## Bands: orange at the cabin's base and roof and round the body's widest section; how far they stand proud.
const BAND := 0.13
const BAND_PROUD := 0.03
## Windows on the cabin's two sides: width and height, and their centre above the cabin floor.
const WINDOW_W := 0.46
const WINDOW_H := 0.36
const WINDOW_Y := 1.25
## How far apart the ladder's rungs are.
const RUNG_STEP := 0.3
## The console against the back wall: width, height and depth (the game's collision keeps you off its front edge).
const CONSOLE := Vector3(1.2, 0.6, 0.4)
## How far each leg swings up on its hinge when folded for flight, and how far the shocks let the body sink at
## touchdown (metres).
const LEG_FOLD_DEG := 120.0
const SHOCK_TRAVEL := 0.12
## The door leaf's thickness, and how far it swings out from the doorway when open (it stands along the landing).
const DOOR_LEAF := 0.06
const DOOR_OPEN_DEG := 90.0
## The flame under the nozzle at full burn: its length, its colour (outside and in its hot core) and its light's
## brightness and reach.
const FLAME_LENGTH := 1.6
const FLAME_COLOR := Color("ff7a1e")
const FLAME_CORE := Color("fff0b0")
const FLAME_LIGHT := 3.0
const FLAME_LIGHT_RANGE := 7.0
## The beacon on the antenna: its size and colour.
const BEACON := 0.09
const BEACON_COLOR := Color("ff4a3a")
## The dust a burn raises at the pad: how much, for how long, from what ring round the hopper, how fast it spreads,
## its puff size and colour.
const DUST_AMOUNT := 120
const DUST_LIFETIME := 1.6
const DUST_RING := Vector2(0.6, 1.4)
const DUST_SPEED := Vector2(3.0, 6.0)
const DUST_SIZE := Vector2(1.2, 2.6)
const DUST_COLOR := Color("dcbb98")


## The cabin's outside outline seen from above, as (x, z): a square of side `2 * HOPPER_CABIN_OUTER` with its corners
## cut. The game's collision walks the same outline.
static func cabin_outline() -> PackedVector2Array:
	var outer := MachineModels.HOPPER_CABIN_OUTER
	return ModelKit.cut_corners(ModelKit.rect(outer * 2.0, outer * 2.0), CABIN_CUT)


## The lower body's outline at its widest, as (x, z); nothing walks through it.
static func body_outline() -> PackedVector2Array:
	return ModelKit.cut_corners(ModelKit.rect(BODY_HALF * 2.0, BODY_HALF * 2.0), BODY_CUT)


## Materials by class: one draw call each. The shell's white, orange and greys come from vertex tints.
static func materials() -> Dictionary:
	var cyan := ModelKit.material(MachineModels.CYAN, 0.4)
	cyan.emission_enabled = true
	cyan.emission = MachineModels.CYAN
	cyan.emission_energy_multiplier = 0.9
	var warm := ModelKit.material(MachineModels.WINDOW_WARM, 0.4)
	warm.emission_enabled = true
	warm.emission = MachineModels.WINDOW_WARM
	warm.emission_energy_multiplier = 1.5
	var beacon := ModelKit.material(BEACON_COLOR, 0.4)
	beacon.emission_enabled = true
	beacon.emission = BEACON_COLOR
	beacon.emission_energy_multiplier = 3.0
	var flame := StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame.cull_mode = BaseMaterial3D.CULL_DISABLED
	flame.vertex_color_use_as_albedo = true
	flame.albedo_color = Color(Color.WHITE, 0.8)
	return {"shell": ModelKit.material(Color.WHITE, 0.85), "metal": ModelKit.material(Color.WHITE, 0.6),
		"glow": cyan, "lamp": warm, "beacon": beacon, "flame": flame}


## Builds the hopper as a `HopperRig` standing at rest. `opts` may set a pose for the model lab (`HopperRig.REST`
## keys, e.g. {"legs": 1.0}, and "ground": false for a copy that raises no dust).
static func build(opts: Dictionary = {}) -> Node3D:
	var k := ModelKit.new()
	var f := MachineModels.HOPPER_CABIN_FLOOR
	var outer := MachineModels.HOPPER_CABIN_OUTER
	var cabin := cabin_outline()
	var inner := ModelKit.inset(cabin, WALL)
	var roof := f + MachineModels.HOPPER_CABIN_ROOF
	_cabin(k, cabin, inner, f, roof)
	_body(k, f)
	_door_side(k, f, outer)
	_top(k, cabin, roof)
	var mats := materials()
	var frame := k.build(mats)
	frame.name = "Frame"
	var legs := _legs(mats)
	for leg: Node3D in legs:
		frame.add_child(leg)
	var door := _door(mats, f, outer)
	frame.add_child(door)
	var flame := _flame(mats)
	frame.add_child(flame)
	var rig := HopperRig.new()
	rig.name = "Hopper"
	rig.add_child(frame)
	var dust := _dust()
	rig.add_child(dust)
	rig.ground_effects = bool(opts.get("ground", true))
	rig.bind(frame, legs, door, flame, dust, mats["lamp"], mats["beacon"])
	var pose := opts.duplicate()
	pose.erase("ground")
	if not pose.is_empty():
		rig.apply(pose)
	return rig


static func _cabin(k: ModelKit, cabin: PackedVector2Array, inner: PackedVector2Array, f: float, roof: float) -> void:
	var outer := MachineModels.HOPPER_CABIN_OUTER
	var door := MachineModels.HOPPER_DOOR_HALF
	k.add("shell", ModelKit.prism(cabin, roof - f, 0.0, [inner]), ModelKit.at(0.0, f), MachineModels.WHITE)
	# the doorway, cut through the front wall only
	k.carve(ModelKit.slab(PackedVector2Array([Vector2(-door, outer - 0.3), Vector2(door, outer - 0.3),
		Vector2(door, outer + 0.3), Vector2(-door, outer + 0.3)]), f + 0.001, f + DOOR_HEIGHT))
	for side: float in [-1.0, 1.0]:
		k.add("metal", ModelKit.box(0.06, DOOR_HEIGHT, WALL + 0.04), ModelKit.at(side * (door + 0.03), f, outer - WALL * 0.5),
			MachineModels.GREY)
	k.add("metal", ModelKit.box(door * 2.0 + 0.12, 0.06, WALL + 0.04), ModelKit.at(0.0, f + DOOR_HEIGHT, outer - WALL * 0.5),
		MachineModels.GREY)
	# floor, ceiling and the bands at the cabin's base and roof
	k.add("shell", ModelKit.prism(inner, 0.12), ModelKit.at(0.0, f - 0.12), MachineModels.SHADE)
	k.add("shell", ModelKit.prism(inner, 0.06), ModelKit.at(0.0, roof - 0.06), MachineModels.SHADE)
	_band(k, cabin, f - BAND, MachineModels.ORANGE)
	_band(k, cabin, f, MachineModels.SHADE, 0.12, 0.015)
	_band(k, cabin, roof - BAND - 0.08, MachineModels.ORANGE)
	# windows through the side walls, framed
	for place: Transform3D in [ModelKit.at(outer - WALL * 0.5, f + WINDOW_Y, 0.0, PI * 0.5),
			ModelKit.at(-(outer - WALL * 0.5), f + WINDOW_Y, 0.0, PI * 0.5)]:
		k.add("metal", ModelKit.box(WINDOW_W + 0.1, WINDOW_H + 0.1, WALL + 0.03), place * ModelKit.at(0.0, -(WINDOW_H + 0.1) * 0.5),
			MachineModels.GREY)
		k.add("glow", ModelKit.box(WINDOW_W, WINDOW_H, WALL + 0.05), place * ModelKit.at(0.0, -WINDOW_H * 0.5))
	# the console against the back wall, its screen and the ceiling lamp
	var back := -(MachineModels.HOPPER_CABIN_HALF - CONSOLE.z * 0.5)
	k.add("metal", ModelKit.box(CONSOLE.x, CONSOLE.y, CONSOLE.z, 0.03), ModelKit.at(0.0, f, back), MachineModels.GREY)
	k.add("glow", ModelKit.box(CONSOLE.x - 0.3, 0.04, 0.3), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-30.0)),
		Vector3(0.0, f + CONSOLE.y + 0.02, back)))
	k.add("lamp", ModelKit.box(1.2, 0.04, 0.3), ModelKit.at(0.0, roof - 0.1))


static func _body(k: ModelKit, f: float) -> void:
	var wide := body_outline()
	var base := ModelKit.inset(wide, BODY_BASE_IN)
	var top := ModelKit.inset(wide, BODY_HALF - MachineModels.HOPPER_CABIN_OUTER + 0.02)
	k.add("shell", ModelKit.loft(base, wide, BODY_WIDE_FROM - BODY_BASE, false), ModelKit.at(0.0, BODY_BASE), MachineModels.WHITE)
	k.add("shell", ModelKit.prism(wide, BODY_WIDE_TO - BODY_WIDE_FROM), ModelKit.at(0.0, BODY_WIDE_FROM), MachineModels.WHITE)
	k.add("shell", ModelKit.loft(wide, top, f - BAND - BODY_WIDE_TO), ModelKit.at(0.0, BODY_WIDE_TO), MachineModels.WHITE)
	k.add("metal", ModelKit.prism(base, 0.05), ModelKit.at(0.0, BODY_BASE - 0.05), MachineModels.DARK)
	_band(k, wide, BODY_WIDE_FROM, MachineModels.ORANGE)
	# the nozzle's bell under the body
	k.add("metal", ModelKit.lathe(PackedVector2Array([Vector2(0.0, NOZZLE_BOTTOM), Vector2(NOZZLE_MOUTH, NOZZLE_BOTTOM),
		Vector2(NOZZLE_MOUTH * 0.85, NOZZLE_BOTTOM + 0.18), Vector2(NOZZLE_THROAT * 1.25, NOZZLE_BOTTOM + 0.38),
		Vector2(NOZZLE_THROAT, BODY_BASE - 0.05), Vector2(0.0, BODY_BASE - 0.05)]), 12), Transform3D.IDENTITY, MachineModels.DARK)


# The four legs, each a hinge at the body (metas `hinge`, the axis it folds up about, and `foot`, where the top of the foot
# pad's centre is from the hinge) holding its upper strut and a "Shock": the lower strut and foot pad, which slides along the leg.
static func _legs(mats: Dictionary) -> Array[Node3D]:
	var spread := MachineModels.HOPPER_LEG_SPREAD
	var foot_y := MachineModels.PAD_TOP
	var legs: Array[Node3D] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var top := Vector3(sx * LEG_TOP_OUT, LEG_TOP_Y, sz * LEG_TOP_OUT)
			var foot := Vector3(sx * spread, foot_y + FOOT_HEIGHT, sz * spread) - top
			var knee := foot * LEG_KNEE
			var upper := ModelKit.new()
			_strut(upper, Vector3.ZERO, knee.lerp(foot, 0.08), LEG_UPPER, MachineModels.GREY)
			var lower := ModelKit.new()
			_strut(lower, knee, foot, LEG_LOWER, MachineModels.GREY)
			lower.add("shell", ModelKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(FOOT_RADIUS, 0.0),
				Vector2(FOOT_RADIUS, FOOT_HEIGHT * 0.6), Vector2(FOOT_RADIUS * 0.8, FOOT_HEIGHT), Vector2(0.0, FOOT_HEIGHT)]), 10),
				ModelKit.at(foot.x, foot.y - FOOT_HEIGHT, foot.z), MachineModels.ORANGE)
			var leg := upper.build(mats)
			leg.name = "Leg%d" % legs.size()
			leg.position = top
			var shock := lower.build(mats)
			shock.name = "Shock"
			leg.add_child(shock)
			leg.set_meta("hinge", Vector3(sx, 0.0, sz).normalized().cross(Vector3.UP).normalized())
			leg.set_meta("foot", foot)
			legs.append(leg)
	return legs


# The door leaf on its hinge at the doorway's +x side: shut it fills the doorway, open it swings out to stand along the
# landing's edge.
static func _door(mats: Dictionary, f: float, outer: float) -> Node3D:
	var half := MachineModels.HOPPER_DOOR_HALF
	var k := ModelKit.new()
	k.add("shell", ModelKit.box(half * 2.0 - 0.02, DOOR_HEIGHT - 0.02, DOOR_LEAF), ModelKit.at(-half, 0.0, -WALL * 0.5),
		MachineModels.WHITE)
	k.add("shell", ModelKit.box(half * 2.0 - 0.02, 0.1, DOOR_LEAF + 0.01), ModelKit.at(-half, DOOR_HEIGHT * 0.45, -WALL * 0.5),
		MachineModels.ORANGE)
	k.add("glow", ModelKit.box(0.3, 0.3, DOOR_LEAF + 0.02), ModelKit.at(-half, DOOR_HEIGHT * 0.62, -WALL * 0.5))
	var door := k.build(mats)
	door.name = "Door"
	door.position = Vector3(half, f, outer)
	return door


# The flame under the nozzle's mouth, pointing down, with its light; scaled by the burn.
static func _flame(mats: Dictionary) -> Node3D:
	var k := ModelKit.new()
	k.add("flame", ModelKit.lathe(PackedVector2Array([Vector2(0.0, -FLAME_LENGTH), Vector2(NOZZLE_MOUTH * 0.5, -FLAME_LENGTH * 0.5),
		Vector2(NOZZLE_MOUTH * 0.85, -0.05), Vector2(NOZZLE_MOUTH * 0.85, 0.0), Vector2(0.0, 0.0)]), 12), Transform3D.IDENTITY,
		FLAME_COLOR)
	k.add("flame", ModelKit.lathe(PackedVector2Array([Vector2(0.0, -FLAME_LENGTH * 0.45), Vector2(NOZZLE_MOUTH * 0.45, -0.1),
		Vector2(NOZZLE_MOUTH * 0.5, 0.0), Vector2(0.0, 0.0)]), 10), ModelKit.at(0.0, -0.02), FLAME_CORE)
	var flame := k.build(mats)
	flame.name = "Flame"
	flame.position.y = NOZZLE_BOTTOM
	for node: Node in flame.get_children():
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.set_meta(MachineModels.NO_DUST_META, true)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = FLAME_COLOR
	light.light_energy = FLAME_LIGHT
	light.omni_range = FLAME_LIGHT_RANGE
	light.position.y = -FLAME_LENGTH * 0.4
	flame.add_child(light)
	return flame


# Dust thrown out across the pad while the engine burns on the ground.
static func _dust() -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.name = "Dust"
	dust.position.y = MachineModels.PAD_TOP + 0.1
	dust.emitting = false
	dust.amount = DUST_AMOUNT
	dust.lifetime = DUST_LIFETIME
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_height = 0.1
	dust.emission_ring_radius = DUST_RING.y
	dust.emission_ring_inner_radius = DUST_RING.x
	dust.direction = Vector3.UP
	dust.spread = 25.0
	dust.initial_velocity_min = 0.5
	dust.initial_velocity_max = 1.5
	dust.radial_accel_min = DUST_SPEED.x
	dust.radial_accel_max = DUST_SPEED.y
	dust.damping_min = 1.5
	dust.damping_max = 2.5
	dust.gravity = Vector3(0.0, -0.4, 0.0)
	dust.scale_amount_min = DUST_SIZE.x
	dust.scale_amount_max = DUST_SIZE.y
	var fade := Gradient.new()
	fade.set_color(0, Color(DUST_COLOR, 0.85))
	fade.set_color(1, Color(DUST_COLOR, 0.0))
	dust.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE
	dust.mesh = puff
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = soft
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust.material_override = mat
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dust


static func _door_side(k: ModelKit, f: float, outer: float) -> void:
	var door := MachineModels.HOPPER_DOOR_HALF
	var landing := MachineModels.HOPPER_LANDING
	# the landing outside the door, the awning above it and the ladder down to the pad
	k.add("metal", ModelKit.box(door * 2.0 + 0.1, 0.07, landing), ModelKit.at(0.0, f - 0.07, outer + landing * 0.5), MachineModels.GREY)
	k.add("shell", ModelKit.box(door * 2.0 + 0.3, 0.07, 0.42), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(16.0)),
		Vector3(0.0, f + DOOR_HEIGHT + 0.14, outer + 0.2)), MachineModels.ORANGE)
	var z := outer + MachineModels.HOPPER_LADDER_OUT
	var half := MachineModels.HOPPER_LADDER_HALF
	var bottom := MachineModels.PAD_TOP
	for sx: float in [-1.0, 1.0]:
		k.add("metal", ModelKit.box(0.05, f - bottom, 0.05), ModelKit.at(sx * half, bottom, z), MachineModels.GREY)
	for i in floori((f - bottom - 0.1) / RUNG_STEP):
		k.add("metal", ModelKit.box(half * 2.0, 0.04, 0.04), ModelKit.at(0.0, bottom + RUNG_STEP * (i + 1) - 0.02, z), MachineModels.GREY)
	k.add("metal", ModelKit.box(half * 2.0 + 0.05, 0.05, z - outer - landing + 0.05), ModelKit.at(0.0, f - 0.12,
		(outer + landing + z) * 0.5), MachineModels.GREY)


static func _top(k: ModelKit, cabin: PackedVector2Array, roof: float) -> void:
	var rim := ModelKit.inset(cabin, -0.04)
	var half := MachineModels.HOPPER_CABIN_OUTER + 0.04 - CAP_IN
	var top := ModelKit.cut_corners(ModelKit.rect(half * 2.0, half * 2.0), CAP_TOP_CUT)
	k.add("shell", ModelKit.loft(rim, top, CAP_HEIGHT), ModelKit.at(0.0, roof), MachineModels.WHITE)
	k.add("metal", ModelKit.box(0.05, ANTENNA, 0.05), ModelKit.at(0.0, roof + CAP_HEIGHT), MachineModels.GREY)
	k.add("metal", ModelKit.box(0.1, 0.06, 0.1, 0.01), ModelKit.at(0.0, roof + CAP_HEIGHT + ANTENNA), MachineModels.GREY)
	k.add("beacon", ModelKit.box(BEACON, BEACON, BEACON, 0.01), ModelKit.at(0.0, roof + CAP_HEIGHT + ANTENNA + 0.06))


# A band round `outline` from `y`, standing `proud` out from it, `height` tall, tinted `tint`.
static func _band(k: ModelKit, outline: PackedVector2Array, y: float, tint: Color, height := BAND, proud := BAND_PROUD) -> void:
	k.add("shell", ModelKit.prism(ModelKit.inset(outline, -proud), height, 0.0, [outline]), ModelKit.at(0.0, y), tint)


# A square strut `thick` across from `a` to `b`.
static func _strut(k: ModelKit, a: Vector3, b: Vector3, thick: float, tint: Color) -> void:
	var along := b - a
	var up := along.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(side, up, side.cross(up))
	k.add("metal", ModelKit.box(thick, along.length(), thick), Transform3D(basis, a), tint)
