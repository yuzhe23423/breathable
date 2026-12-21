class_name HopperRig
extends Node3D
## The hopper model's moving parts and the poses a hop puts them in. `HopperModel.build` returns one of these as the
## model's root: the legs fold up on hinges at the body, the door swings shut, the nozzle burns (a flame, its light and,
## on the ground, dust at the pad), the feet's shocks take the touchdown, the beacon on the antenna blinks and the cabin
## lamp dims in flight. `flight_pose` turns a moment of the hop into a pose; `apply` shows it. Every rig in the tree is
## in `GROUP`, so the flight drives the real hopper and its flying copy alike.
##
## Implements: design/gdd/mars-travel.md (rules 6, 11), the hopper motions chosen on 2026-12-18.

## Group every hopper rig joins when it enters the tree.
const GROUP := "hopper_rigs"
## Keys the `travel.hopper_motion` tuning block must hold.
const MOTION_KEYS := ["door_seconds", "fold_seconds", "coast_burn_share", "ignite_seconds", "touchdown_seconds",
	"lamp_flight", "beacon_period", "beacon_on_share", "flame_flicker"]
## The pose of a hopper standing on its pad.
const REST := {"legs": 0.0, "door": 0.0, "burn": 0.0, "compress": 0.0, "lamp": 1.0, "beacon": 0.0, "flicker": 1.0}

## False on a copy that never stands on the ground (the hop's flying copy): its burn raises no dust.
var ground_effects := true

var _frame: Node3D
var _legs: Array[Node3D] = []
var _door: Node3D
var _flame: Node3D
var _flame_light: OmniLight3D
var _flame_light_energy := 1.0
var _dust: CPUParticles3D
var _lamp: StandardMaterial3D
var _lamp_energy := 1.0
var _beacon: StandardMaterial3D
var _beacon_energy := 1.0
var _pose: Dictionary = REST.duplicate()


## Takes the parts `HopperModel.build` made: the frame (everything that rides on the legs), the leg hinges (each with
## a "Shock" child and the metas `hinge` and `foot`), the door's hinge, the flame (with its light), the dust and the
## lamp and beacon materials.
func bind(frame: Node3D, legs: Array[Node3D], door: Node3D, flame: Node3D, dust: CPUParticles3D, lamp: StandardMaterial3D,
		beacon: StandardMaterial3D) -> void:
	_frame = frame
	_legs = legs
	_door = door
	_flame = flame
	_flame_light = flame.get_node_or_null("Light") as OmniLight3D
	if _flame_light != null:
		_flame_light_energy = _flame_light.light_energy
	_dust = dust
	_lamp = lamp
	_lamp_energy = lamp.emission_energy_multiplier
	_beacon = beacon
	_beacon_energy = beacon.emission_energy_multiplier
	apply(REST)


func _enter_tree() -> void:
	add_to_group(GROUP)


## The pose last applied.
func pose() -> Dictionary:
	return _pose.duplicate()


## Shows `pose` (any of the `REST` keys; missing ones keep their rest value): `legs` 0 down to 1 folded, `door` 0 open
## to 1 shut, `burn` 0 to 1 (`flicker` scales the flame), `compress` 0 to 1 of the shocks' travel, `lamp` the share
## of the cabin lamp's brightness, `beacon` 0 dark or 1 lit.
func apply(pose: Dictionary) -> void:
	_pose = REST.duplicate()
	_pose.merge(pose, true)
	if _frame == null:
		return
	var compress := float(_pose["compress"]) * HopperModel.SHOCK_TRAVEL * (1.0 - float(_pose["legs"]))
	_frame.position.y = -compress
	var fold := deg_to_rad(HopperModel.LEG_FOLD_DEG) * float(_pose["legs"])
	for leg: Node3D in _legs:
		var hinge: Vector3 = leg.get_meta("hinge")
		var along: Vector3 = (leg.get_meta("foot") as Vector3).normalized()
		leg.transform.basis = Basis(hinge, fold)
		# the lower strut slides up into the upper so the foot stays on the ground as the frame sinks
		(leg.get_node("Shock") as Node3D).position = along * (compress / along.y if along.y < -0.01 else 0.0)
	_door.rotation.y = (1.0 - float(_pose["door"])) * deg_to_rad(HopperModel.DOOR_OPEN_DEG)
	var burn := float(_pose["burn"])
	_flame.visible = burn > 0.01
	_flame.scale = Vector3(lerpf(0.6, 1.0, burn), maxf(burn * float(_pose["flicker"]), 0.001), lerpf(0.6, 1.0, burn))
	if _flame_light != null:
		_flame_light.light_energy = _flame_light_energy * burn
	if _dust != null and _dust.is_inside_tree():
		_dust.emitting = ground_effects and burn > 0.2
	_lamp.emission_energy_multiplier = _lamp_energy * float(_pose["lamp"])
	_beacon.emission_energy_multiplier = _beacon_energy * float(_pose["beacon"])


## The pose `t` seconds into a hop of `total` seconds whose launch burn takes the first `launch` seconds and landing
## burn the last `landing`, timed by `motion` (the `travel.hopper_motion` block). The door shuts at the start and opens
## at the end; the engine lights once it is shut and burns through the launch, the first and last `coast_burn_share`
## of the coast and the landing until touchdown, `touchdown_seconds` before the end, when the shocks take the weight;
## the legs fold up over `fold_seconds` as the coast starts and are down again as it ends; the lamp dims and the beacon
## blinks while the door is shut. Outside 0..`total` it is `REST`.
static func flight_pose(t: float, total: float, launch: float, landing: float, motion: Dictionary) -> Dictionary:
	if t < 0.0 or t >= total:
		return REST.duplicate()
	var door_s := float(motion["door_seconds"])
	var coast_from := launch
	var coast_to := total - landing
	var touchdown := total - float(motion["touchdown_seconds"])
	var door := minf(smoothstep(0.0, door_s, t), 1.0 - smoothstep(total - door_s, total, t))
	var burn := 0.0
	if t < coast_from:
		burn = smoothstep(door_s, door_s + float(motion["ignite_seconds"]), t)
	elif t < coast_to:
		var f := (t - coast_from) / maxf(coast_to - coast_from, 0.001)
		var share := float(motion["coast_burn_share"])
		burn = maxf(1.0 - smoothstep(0.0, share, f), smoothstep(1.0 - share, 1.0, f))
	else:
		burn = 1.0 - smoothstep(touchdown, touchdown + float(motion["ignite_seconds"]), t)
	var fold_s := float(motion["fold_seconds"])
	var legs := 0.0
	if t >= coast_from and t < coast_to:
		legs = minf(smoothstep(coast_from, coast_from + fold_s, t), 1.0 - smoothstep(coast_to - fold_s, coast_to, t))
	var compress := 0.0
	if t >= touchdown:
		compress = sin(PI * clampf((t - touchdown) / maxf(total - touchdown, 0.001), 0.0, 1.0))
	var period := float(motion["beacon_period"])
	var beacon := 1.0 if door > 0.5 and fposmod(t, period) < period * float(motion["beacon_on_share"]) else 0.0
	var flicker := 1.0 + float(motion["flame_flicker"]) * sin(t * 53.0) * sin(t * 17.3)
	return {"legs": legs, "door": door, "burn": burn, "compress": compress,
		"lamp": lerpf(1.0, float(motion["lamp_flight"]), door), "beacon": beacon, "flicker": flicker}
