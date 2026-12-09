class_name Deposit
extends Node3D
## A minable deposit (ice, iron, rock, sulfur or glacier ice). Each chip removes one unit and
## shrinks it; when the last unit goes it announces `mined_out` and is removed
## (`DepositRespawn` brings a new one back elsewhere in its area).
##
## Implements: design/game-brief.md (First minute, mining).

## Emitted once, by the chip that takes the last unit, just before the deposit frees itself.
signal mined_out

const MIN_SCALE := 0.55
const PUNCH_SCALE := 1.15
const PUNCH_TIME := 0.15

## Deposit kind: "ice", "iron", "rock", "sulfur" or "deep_ice".
var type: String
## Units still inside.
var units: int
## Radius of the sphere the mining ray tests against.
var pick_radius: float
## Radius that blocks the player's body.
var collide_radius: float
## Chunk and spray colour.
var color: Color

var _max_units: int
var _center_height: float
var _body := Node3D.new()


## Configures this deposit from its `deposits.types` entry and builds the model.
## `visual_rng` only shapes the look; it must not be the gameplay generator.
func setup(deposit_type: String, cfg: Dictionary, visual_rng: RandomNumberGenerator) -> void:
	type = deposit_type
	units = int(cfg["units"])
	_max_units = units
	pick_radius = cfg["radius"]
	collide_radius = cfg["collide_radius"]
	_center_height = cfg["height"]
	color = Color(cfg["color"])
	add_to_group(&"deposits")
	add_child(_body)
	match type:
		"ice":
			_build_ice(visual_rng)
		"iron":
			_build_blobs(visual_rng, 3, 0.55, 1.4)
		"rock":
			_build_blobs(visual_rng, 2, 0.5, 1.0)
		"sulfur":
			_build_sulfur(visual_rng)
		"deep_ice":
			_build_deep_ice(visual_rng)
	rotation.y = visual_rng.randf() * TAU


## World-space point the mining ray aims at.
func center() -> Vector3:
	return global_position + Vector3.UP * _center_height


## Distance along the ray (origin, unit direction) to this deposit, or -1.0 on a miss.
func ray_distance(origin: Vector3, direction: Vector3) -> float:
	var to_center := center() - origin
	var along := to_center.dot(direction)
	if along < 0.0:
		return -1.0
	var off_sq := to_center.length_squared() - along * along
	if off_sq > pick_radius * pick_radius:
		return -1.0
	return along - sqrt(pick_radius * pick_radius - off_sq)


## One mining stroke of `seconds` (the mining interval). Returns true when it frees a unit for the
## player; a normal deposit gives one unit per stroke.
func strike(_seconds: float) -> bool:
	chip()
	return true


## Removes one unit. Returns true when that emptied the deposit (it then frees itself).
func chip() -> bool:
	units -= 1
	if units <= 0:
		mined_out.emit()
		queue_free()
		return true
	var rest := Vector3.ONE * lerpf(MIN_SCALE, 1.0, float(units) / _max_units)
	_body.scale = rest * PUNCH_SCALE
	create_tween().tween_property(_body, "scale", rest, PUNCH_TIME)
	return false


func _material(tint: Color, glow: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.7
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = glow
	return mat


func _add_mesh(mesh: Mesh, tint: Color, glow: float, at: Vector3, tilt: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = FlatMesh.flatten(mesh)
	node.material_override = _material(tint, glow)
	node.position = at
	node.rotation = tilt
	_body.add_child(node)
	return node


func _build_ice(rng: RandomNumberGenerator) -> void:
	for i in 4:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = rng.randf_range(0.25, 0.45)
		cone.height = rng.randf_range(1.0, 1.9)
		cone.radial_segments = 5
		cone.rings = 1
		var angle := i * TAU / 4.0 + rng.randf() * 0.6
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(0.15, 0.5)
		var tilt := Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.25, 0.25))
		var tint := color.lerp(Color.WHITE, rng.randf_range(0.0, 0.5))
		_add_mesh(cone, tint, 0.15, offset + Vector3.UP * (cone.height * 0.5 - 0.1), tilt)


## Broken slabs of clean white-blue glacier ice on a dark base, like the scarp band it is dug from.
func _build_deep_ice(rng: RandomNumberGenerator) -> void:
	var base := CylinderMesh.new()
	base.bottom_radius = 0.85
	base.top_radius = 0.6
	base.height = 0.35
	base.radial_segments = 6
	base.rings = 1
	_add_mesh(base, color.darkened(0.55), 0.0, Vector3.UP * 0.1)
	for i in 4:
		var slab := BoxMesh.new()
		slab.size = Vector3(rng.randf_range(0.4, 0.6), rng.randf_range(0.8, 1.5), rng.randf_range(0.28, 0.42))
		var angle := i * TAU / 4.0 + rng.randf() * 0.5
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(0.15, 0.4)
		var tilt := Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		var tint := color.lerp(Color.WHITE, rng.randf_range(0.25, 0.7))
		_add_mesh(slab, tint, 0.4, offset + Vector3.UP * (slab.size.y * 0.5 + 0.05), tilt)


func _build_blobs(rng: RandomNumberGenerator, count: int, size: float, spread: float) -> void:
	for i in count:
		var blob := SphereMesh.new()
		blob.radius = size
		blob.height = size * 2.0
		blob.radial_segments = 6
		blob.rings = 3
		var angle := i * TAU / count + rng.randf() * 0.8
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * (spread * 0.35 * rng.randf_range(0.5, 1.0))
		var tint := color.lightened(rng.randf_range(-0.08, 0.1))
		var node := _add_mesh(blob, tint, 0.0, offset + Vector3.UP * size * 0.5)
		node.scale = Vector3(rng.randf_range(0.9, 1.3), rng.randf_range(0.6, 0.9), rng.randf_range(0.9, 1.3))
		node.rotation.y = rng.randf() * TAU


func _build_sulfur(rng: RandomNumberGenerator) -> void:
	var mound := CylinderMesh.new()
	mound.bottom_radius = 0.9
	mound.top_radius = 0.35
	mound.height = 0.6
	mound.radial_segments = 6
	mound.rings = 1
	_add_mesh(mound, color.darkened(0.3), 0.0, Vector3.UP * 0.2)
	var chimney := CylinderMesh.new()
	chimney.bottom_radius = 0.35
	chimney.top_radius = 0.18
	chimney.height = rng.randf_range(0.5, 0.8)
	chimney.radial_segments = 6
	chimney.rings = 1
	_add_mesh(chimney, color, 0.3, Vector3.UP * (0.5 + chimney.height * 0.5))
