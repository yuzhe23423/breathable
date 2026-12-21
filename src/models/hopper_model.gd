class_name HopperModel
extends RefCounted
## The methalox hopper, rebuilt in code from its image-to-3D scan (the scan was the measuring stick only): a
## chamfered-octagon cabin on a tapered octagonal body, four two-part legs on orange pads, a bell nozzle, a ladder and
## landing at the door, an awning, cyan windows and a cap with an antenna. Metres, Y up, standing on the ground at
## y = 0, door toward +Z. The sizes the game walks on (cabin floor and walls, door, landing, ladder, legs) are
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
	return {"shell": ModelKit.material(Color.WHITE, 0.85), "metal": ModelKit.material(Color.WHITE, 0.6),
		"glow": cyan, "lamp": warm}


## Builds the hopper. `opts` is unused; it is there for the model lab.
static func build(_opts: Dictionary = {}) -> Node3D:
	var k := ModelKit.new()
	var f := MachineModels.HOPPER_CABIN_FLOOR
	var outer := MachineModels.HOPPER_CABIN_OUTER
	var cabin := cabin_outline()
	var inner := ModelKit.inset(cabin, WALL)
	var roof := f + MachineModels.HOPPER_CABIN_ROOF
	_cabin(k, cabin, inner, f, roof)
	_body(k, f)
	_legs(k)
	_door_side(k, f, outer)
	_top(k, cabin, roof)
	var root := k.build(materials())
	root.name = "Hopper"
	return root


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


static func _legs(k: ModelKit) -> void:
	var spread := MachineModels.HOPPER_LEG_SPREAD
	var foot_y := MachineModels.PAD_TOP
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var top := Vector3(sx * LEG_TOP_OUT, LEG_TOP_Y, sz * LEG_TOP_OUT)
			var foot := Vector3(sx * spread, foot_y + FOOT_HEIGHT, sz * spread)
			var knee := top.lerp(foot, LEG_KNEE)
			_strut(k, top, knee.lerp(foot, 0.08), LEG_UPPER, MachineModels.GREY)
			_strut(k, knee, foot, LEG_LOWER, MachineModels.GREY)
			k.add("shell", ModelKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(FOOT_RADIUS, 0.0),
				Vector2(FOOT_RADIUS, FOOT_HEIGHT * 0.6), Vector2(FOOT_RADIUS * 0.8, FOOT_HEIGHT), Vector2(0.0, FOOT_HEIGHT)]), 10),
				ModelKit.at(foot.x, foot_y, foot.z), MachineModels.ORANGE)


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
