class_name Cache
extends Node3D
## The prop left where a suit unit's signal was lost: a crate with a canister strapped beside it and a tall shaft of
## light so it can be found again; a stack dropped from the backpack is a small one with no light. Look only; `Respawn` owns its contents.
##
## Implements: design/game-brief.md (Goal & fail state).

const CRATE_SIZE := Vector3(0.9, 0.55, 0.65)
const CRATE_COLOR := Color("5b5f66")
## How deep it has settled into the ground, so that no edge of it hangs in the air on a slope.
const SETTLED := 0.07
const TRIM_ORANGE := Color("ff9a3c")
const CANISTER_RADIUS := 0.16
const CANISTER_HEIGHT := 0.7
const CANISTER_COLOR := Color("cfd6da")
const BEACON_HEIGHT := 14.0
const BEACON_RADIUS := 0.05
const BEACON_COLOR := Color("7fe8ff")
const LIGHT_ENERGY := 1.5
const LIGHT_RANGE := 5.0
const SMALL_SCALE := 0.6

## A small cache (one dropped stack): smaller, with no beacon. Set before it enters the tree.
var small: bool = false


func _ready() -> void:
	var hull := HullBuilder.new()
	var crate := BoxMesh.new()
	crate.size = CRATE_SIZE
	hull.add(crate, Transform3D(Basis(), Vector3(0.0, CRATE_SIZE.y * 0.5, 0.0)), CRATE_COLOR)
	for side: float in [-1.0, 1.0]:
		var band := BoxMesh.new()
		band.size = Vector3(0.08, CRATE_SIZE.y + 0.04, CRATE_SIZE.z + 0.04)
		hull.add(band, Transform3D(Basis(), Vector3(side * CRATE_SIZE.x * 0.3, CRATE_SIZE.y * 0.5, 0.0)), TRIM_ORANGE)
	var canister := CylinderMesh.new()
	canister.top_radius = CANISTER_RADIUS
	canister.bottom_radius = CANISTER_RADIUS
	canister.height = CANISTER_HEIGHT
	hull.add(canister, Transform3D(Basis(), Vector3(CRATE_SIZE.x * 0.5 + CANISTER_RADIUS + 0.05, CANISTER_HEIGHT * 0.5, 0.1)),
		CANISTER_COLOR)
	var body := hull.node()
	body.position.y = -SETTLED
	add_child(body)
	if small:
		scale = Vector3.ONE * SMALL_SCALE
		return
	var beam := Surfaces.beam(BEACON_COLOR, BEACON_HEIGHT, BEACON_RADIUS)
	beam.position.y = CRATE_SIZE.y
	add_child(beam)
	var lamp := OmniLight3D.new()
	lamp.light_color = BEACON_COLOR
	lamp.light_energy = LIGHT_ENERGY
	lamp.omni_range = LIGHT_RANGE
	lamp.position.y = CRATE_SIZE.y + 0.6
	add_child(lamp)
