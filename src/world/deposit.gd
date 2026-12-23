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

## Deposit kind: a `deposits.types` key, such as "ice", "rock", "dry_ice" or "basalt".
var type: String
## Units still inside.
var units: int
## Radius of the sphere the mining ray tests against.
var pick_radius: float
## Radius that blocks the player's body.
var collide_radius: float
## Chunk and spray colour.
var color: Color
## Second colour of the model, where its type uses one (`deposits.types.<type>.accent`).
var accent: Color
## Material one stroke gives (`deposits.types.<type>.yield.item`; the deposit type itself without a yield).
var yield_item: String
## Units of `yield_item` one stroke gives (`yield.units`, else 1).
var yield_units: int = 1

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
	accent = Color(cfg["accent"])
	var gives := yield_of(type, cfg)
	yield_item = gives["item"]
	yield_units = gives["units"]
	add_to_group(&"deposits")
	add_child(_body)
	_body.add_child(OreModel.build(type, color, accent, visual_rng))
	rotation.y = visual_rng.randf() * TAU


## What one hit on a deposit of type `deposit_type` (its `deposits.types` entry `cfg`) gives: {item, units}, from
## the entry's `yield` block, else one of the deposit's own material.
static func yield_of(deposit_type: String, cfg: Dictionary) -> Dictionary:
	var gives: Dictionary = cfg.get("yield", {})
	return {"item": str(gives.get("item", deposit_type)), "units": int(gives.get("units", 1))}


## World-space point the mining ray aims at.
func center() -> Vector3:
	return global_position + global_basis.y * _center_height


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


func _material(tint: Color, glow: float, roughness: float = 0.7) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = roughness
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = glow
	return mat


func _add_mesh(mesh: Mesh, tint: Color, glow: float, at: Vector3, tilt: Vector3 = Vector3.ZERO,
		roughness: float = 0.7) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = FlatMesh.flatten(mesh)
	node.material_override = _material(tint, glow, roughness)
	node.position = at
	node.rotation = tilt
	_body.add_child(node)
	return node


## `mesh` with every corner pushed up to `amount` off its place (shared corners move together), so
## primitives read as broken rock and ice rather than clean geometric solids.
func _jagged(mesh: Mesh, rng: RandomNumberGenerator, amount: float) -> ArrayMesh:
	var moved := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex: Vector3 in mesh.get_faces():
		var key := vertex.snapped(Vector3.ONE * 0.001)
		if not moved.has(key):
			moved[key] = vertex + Vector3(rng.randf_range(-amount, amount), rng.randf_range(-amount, amount) * 0.6,
				rng.randf_range(-amount, amount))
		st.add_vertex(moved[key])
	return st.commit()


func _slab(bottom: float, top: float, height: float, sides: int) -> CylinderMesh:
	var slab := CylinderMesh.new()
	slab.bottom_radius = bottom
	slab.top_radius = top
	slab.height = height
	slab.radial_segments = sides
	slab.rings = 1
	return slab


## Point `local` in the frame of a part placed at `at` with rotation `tilt`.
func _on_part(at: Vector3, tilt: Vector3, local: Vector3) -> Vector3:
	return at + Basis.from_euler(tilt) * local
