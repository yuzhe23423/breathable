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
## Second colour of the model: frost base (ice), ore veins (iron), dark strata (rock), host rock
## (sulfur) or dust crust (glacier ice).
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
	match type:
		"ice":
			_build_ice(visual_rng)
		"iron":
			_build_iron(visual_rng)
		"rock":
			_build_strata(visual_rng)
		"sulfur":
			_build_sulfur(visual_rng)
		"deep_ice":
			_build_deep_ice(visual_rng)
		"silica_sand":
			_build_dunes(visual_rng)
		"al_ore":
			_build_anorthosite(visual_rng)
		"perchlorate":
			_build_salt(visual_rng)
		"dry_ice":
			_build_dry_ice(visual_rng)
		"basalt":
			_build_basalt(visual_rng)
		"hematite":
			_build_hematite(visual_rng)
		"sulfate":
			_build_sulfate(visual_rng)
		"clay":
			_build_clay(visual_rng)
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


func _ball(radius: float, segments: int, rings: int) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = segments
	ball.rings = rings
	return ball


func _slab(bottom: float, top: float, height: float, sides: int) -> CylinderMesh:
	var slab := CylinderMesh.new()
	slab.bottom_radius = bottom
	slab.top_radius = top
	slab.height = height
	slab.radial_segments = sides
	slab.rings = 1
	return slab


## An open-bottomed crystal: a `sides`-sided prism narrowing slightly to a pointed tip at `height`.
func _crystal(radius: float, height: float, sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shaft := height * 0.72
	var tip := Vector3.UP * height
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides)) * radius
		var b := Vector3(cos(TAU * (i + 1) / sides), 0.0, sin(TAU * (i + 1) / sides)) * radius
		var a_top := a * 0.85 + Vector3.UP * shaft
		var b_top := b * 0.85 + Vector3.UP * shaft
		for corner: Vector3 in [a, b, b_top, a, b_top, a_top, a_top, b_top, tip]:
			st.add_vertex(corner)
	return st.commit()


## Rotation that leans a mesh's up axis by `lean` radians toward ground direction `toward`.
func _lean(toward: Vector3, lean: float) -> Vector3:
	var flat := Vector3(toward.x, 0.0, toward.z).normalized()
	return Vector3(flat.z * lean, 0.0, -flat.x * lean)


## Point `local` in the frame of a part placed at `at` with rotation `tilt`.
func _on_part(at: Vector3, tilt: Vector3, local: Vector3) -> Vector3:
	return at + Basis.from_euler(tilt) * local


## A cluster of clear pale-blue crystals, two tall ones in the middle, on a low frosty base.
func _build_ice(rng: RandomNumberGenerator) -> void:
	_add_mesh(_jagged(_slab(0.8, 0.62, 0.22, 7), rng, 0.07), accent, 0.08, Vector3.UP * 0.05, Vector3.ZERO, 0.95)
	var count := 7
	for i in count:
		var tall := i < 2
		var height := rng.randf_range(1.15, 1.6) if tall else rng.randf_range(0.45, 0.95)
		var radius := rng.randf_range(0.14, 0.19) if tall else rng.randf_range(0.08, 0.13)
		var angle := i * TAU / count + rng.randf() * 0.5
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var offset := out * (rng.randf_range(0.0, 0.15) if tall else rng.randf_range(0.28, 0.52))
		var tint := color.lerp(Color(0.42, 0.74, 1.0), rng.randf_range(0.25, 0.55))
		var tilt := _lean(out, rng.randf_range(0.05, 0.2) if tall else rng.randf_range(0.3, 0.6))
		tilt.y = rng.randf() * TAU
		_add_mesh(_crystal(radius, height, 6), tint, 0.3, offset + Vector3.UP * 0.08, tilt, 0.1)


## A cluster of dark rust boulders with bright ore nuggets and veins breaking through their faces.
func _build_iron(rng: RandomNumberGenerator) -> void:
	var count := 3
	for i in count:
		var size := rng.randf_range(0.4, 0.55)
		var angle := i * TAU / count + rng.randf() * 0.7
		var at := Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(0.22, 0.42) + Vector3.UP * size * 0.45
		var lump := _add_mesh(_jagged(_ball(size, 6, 3), rng, size * 0.22), color.darkened(rng.randf_range(0.4, 0.55)), 0.0, at)
		lump.scale = Vector3(rng.randf_range(1.0, 1.25), rng.randf_range(0.75, 1.0), rng.randf_range(1.0, 1.25))
		lump.rotation.y = rng.randf() * TAU
		for k in 3:
			var turn := rng.randf() * TAU
			var out := Vector3(cos(turn), rng.randf_range(0.3, 1.0), sin(turn)).normalized()
			var nugget := _add_mesh(_jagged(_ball(rng.randf_range(0.12, 0.18), 4, 2), rng, 0.03),
				accent.lerp(color, rng.randf_range(0.0, 0.2)), 0.8, at + out * size * 0.8,
				Vector3(rng.randf(), rng.randf() * TAU, rng.randf()), 0.4)
			if k == 0:
				nugget.scale = Vector3(2.8, 0.6, 0.9)


## A stack of grey-brown strata slabs, each smaller and shifted, alternating light and dark bands,
## with a broken block leaning on one side.
func _build_strata(rng: RandomNumberGenerator) -> void:
	var y := 0.0
	var radius := 0.78
	for i in 4:
		var height := rng.randf_range(0.16, 0.24)
		var shift := Vector3(rng.randf_range(-0.08, 0.08), 0.0, rng.randf_range(-0.08, 0.08))
		var tint := (color if i % 2 == 0 else accent).lightened(rng.randf_range(0.0, 0.08))
		var layer := _add_mesh(_jagged(_slab(radius, radius * 0.9, height, rng.randi_range(5, 6)), rng, 0.04), tint, 0.0,
			shift + Vector3.UP * (y + height * 0.5),
			Vector3(rng.randf_range(-0.06, 0.06), rng.randf() * TAU, rng.randf_range(-0.06, 0.06)), 0.9)
		layer.scale = Vector3(1.0, 1.0, rng.randf_range(0.72, 0.9))
		y += height * 0.95
		radius *= rng.randf_range(0.76, 0.86)
	var block := BoxMesh.new()
	block.size = Vector3(rng.randf_range(0.3, 0.4), rng.randf_range(0.5, 0.65), rng.randf_range(0.25, 0.35))
	var side := rng.randf() * TAU
	var out := Vector3(cos(side), 0.0, sin(side))
	_add_mesh(_jagged(block, rng, 0.05), color.darkened(0.1), 0.0, out * 0.62 + Vector3.UP * block.size.y * 0.4,
		_lean(out, -0.35), 0.9)


## A pale host rock crusted with bright yellow sulfur and a spray of small yellow crystals on top.
func _build_sulfur(rng: RandomNumberGenerator) -> void:
	var semi := Vector3(0.75, 0.34, 0.68)
	var center := Vector3.UP * 0.18
	var host := _add_mesh(_jagged(_ball(1.0, 7, 3), rng, 0.15), accent, 0.0, center, Vector3(0.0, rng.randf() * TAU, 0.0), 0.95)
	host.scale = semi
	for i in 3:
		var angle := i * TAU / 3.0 + rng.randf() * 0.8
		var out := Vector3(cos(angle) * 0.7, rng.randf_range(0.55, 0.8), sin(angle) * 0.7).normalized()
		var crust := _add_mesh(_jagged(_ball(rng.randf_range(0.22, 0.3), 6, 2), rng, 0.04), color, 0.15,
			center + Vector3(out.x * semi.x, out.y * semi.y, out.z * semi.z) * 0.92, Vector3(0.0, rng.randf() * TAU, 0.0), 0.6)
		crust.scale = Vector3(1.3, 0.4, 1.1)
	var count := 7
	for i in count:
		var big := i < 2
		var angle := i * TAU / count + rng.randf() * 0.6
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var at := out * (rng.randf_range(0.0, 0.12) if big else rng.randf_range(0.15, 0.38))
		var height := rng.randf_range(0.5, 0.7) if big else rng.randf_range(0.22, 0.42)
		var tilt := _lean(out, rng.randf_range(0.2, 0.6))
		tilt.y = rng.randf() * TAU
		_add_mesh(_crystal(rng.randf_range(0.1, 0.14) if big else rng.randf_range(0.05, 0.09), height, 4),
			color.lightened(rng.randf_range(0.0, 0.2)), 0.35, at + Vector3.UP * (center.y + semi.y * 0.75), tilt, 0.3)


## Broken slabs of bright blue glacier ice on a dark dust base, some still capped with the dust
## crust of the scarp band they are dug from.
func _build_deep_ice(rng: RandomNumberGenerator) -> void:
	_add_mesh(_jagged(_slab(0.88, 0.62, 0.35, 6), rng, 0.08), accent, 0.0, Vector3.UP * 0.1, Vector3.ZERO, 0.95)
	for i in 4:
		var slab := BoxMesh.new()
		slab.size = Vector3(rng.randf_range(0.45, 0.65), rng.randf_range(0.95, 1.6), rng.randf_range(0.3, 0.45))
		var angle := i * TAU / 4.0 + rng.randf() * 0.5
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(0.15, 0.4)
		var tilt := Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		var at := offset + Vector3.UP * (slab.size.y * 0.5 + 0.05)
		_add_mesh(_jagged(slab, rng, 0.06), color.lerp(Color.WHITE, rng.randf_range(0.2, 0.45)), 0.6, at, tilt, 0.2)
		if i % 2 == 0:
			var crust := BoxMesh.new()
			crust.size = Vector3(slab.size.x * 1.1, 0.1, slab.size.z * 1.15)
			_add_mesh(_jagged(crust, rng, 0.03), accent, 0.0, _on_part(at, tilt, Vector3.UP * slab.size.y * 0.5), tilt, 0.95)


## Low pale dune mounds of silica sand.
func _build_dunes(rng: RandomNumberGenerator) -> void:
	for i in 3:
		var angle := i * TAU / 3.0 + rng.randf() * 0.8
		var radius := 0.8 if i == 0 else rng.randf_range(0.42, 0.6)
		var at := Vector3(cos(angle), 0.0, sin(angle)) * (0.0 if i == 0 else rng.randf_range(0.45, 0.65))
		var mound := _add_mesh(_jagged(_ball(radius, 8, 4), rng, radius * 0.06), color.lerp(accent, rng.randf_range(0.0, 0.45)),
			0.0, at, Vector3(0.0, rng.randf() * TAU, 0.0), 0.98)
		mound.scale = Vector3(1.3, 0.42, 1.0)


## Pale lavender-grey anorthosite boulders with glassy feldspar crystals breaking through their faces.
func _build_anorthosite(rng: RandomNumberGenerator) -> void:
	var count := 3
	for i in count:
		var size := rng.randf_range(0.38, 0.55)
		var angle := i * TAU / count + rng.randf() * 0.7
		var at := Vector3(cos(angle), 0.0, sin(angle)) * rng.randf_range(0.2, 0.4) + Vector3.UP * size * 0.5
		var block := BoxMesh.new()
		block.size = Vector3.ONE * size * 1.5
		var boulder := _add_mesh(_jagged(block, rng, size * 0.25), color.lightened(rng.randf_range(0.0, 0.12)), 0.0, at,
			Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)), 0.8)
		boulder.scale = Vector3(1.0, rng.randf_range(0.7, 0.95), rng.randf_range(0.85, 1.1))
		for k in 2:
			var turn := rng.randf() * TAU
			var out := Vector3(cos(turn), rng.randf_range(0.4, 0.9), sin(turn)).normalized()
			_add_mesh(_crystal(rng.randf_range(0.06, 0.1), rng.randf_range(0.25, 0.4), 4), accent, 0.25,
				at + out * size * 0.7, _lean(out, 0.9), 0.3)


## Flat white-pink perchlorate salt crusts on the ground, studded with small cubic crystals.
func _build_salt(rng: RandomNumberGenerator) -> void:
	for i in 4:
		var angle := i * TAU / 4.0 + rng.randf() * 0.6
		var radius := 0.75 if i == 0 else rng.randf_range(0.3, 0.45)
		var at := Vector3(cos(angle), 0.0, sin(angle)) * (0.0 if i == 0 else rng.randf_range(0.4, 0.65)) + Vector3.UP * 0.05
		_add_mesh(_jagged(_slab(radius, radius * 0.8, 0.12, 6), rng, 0.05), accent.lerp(color, rng.randf_range(0.2, 0.9)),
			0.0, at, Vector3(0.0, rng.randf() * TAU, 0.0), 0.9)
	for k in 9:
		var turn := rng.randf() * TAU
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * rng.randf_range(0.08, 0.17)
		_add_mesh(cube, color.lerp(Color.WHITE, rng.randf_range(0.0, 0.6)), 0.2,
			Vector3(cos(turn), 0.0, sin(turn)) * rng.randf_range(0.0, 0.6) + Vector3.UP * 0.15,
			Vector3(rng.randf(), rng.randf() * TAU, rng.randf()), 0.4)


## Pale white-blue slabs of CO2 frost, tilted and stacked, each with a brighter rime on top.
func _build_dry_ice(rng: RandomNumberGenerator) -> void:
	for i in 4:
		var angle := i * TAU / 4.0 + rng.randf() * 0.8
		var width := 0.6 if i == 0 else rng.randf_range(0.32, 0.46)
		var thick := rng.randf_range(0.16, 0.28)
		var lift := thick * 0.5 + (0.2 if i == 0 else 0.0)
		var at := Vector3(cos(angle), 0.0, sin(angle)) * (0.0 if i == 0 else rng.randf_range(0.4, 0.62)) + Vector3.UP * lift
		var tilt := Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25))
		var slab := BoxMesh.new()
		slab.size = Vector3(width * 1.6, thick, width * 1.1)
		_add_mesh(_jagged(slab, rng, 0.04), color.lerp(accent, rng.randf_range(0.0, 0.4)), 0.12, at, tilt, 0.25)
		var rime := BoxMesh.new()
		rime.size = Vector3(width * 1.45, 0.03, width * 0.95)
		_add_mesh(rime, accent, 0.3, _on_part(at, tilt, Vector3.UP * thick * 0.5), tilt, 0.15)


## A cluster of dark six-sided basalt columns of uneven height with paler weathered tops.
func _build_basalt(rng: RandomNumberGenerator) -> void:
	for i in 7:
		var off := Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / 6.0 + PI / 6.0) * 0.34
		var height := rng.randf_range(0.5, 1.1) * (1.3 if i == 0 else 1.0)
		var lean := Vector3(rng.randf_range(-0.06, 0.06), 0.0, rng.randf_range(-0.06, 0.06))
		_add_mesh(_slab(0.19, 0.19, height, 6), color.lightened(rng.randf_range(0.0, 0.1)), 0.0,
			Vector3(off.x, height * 0.5, off.y), lean, 0.85)
		_add_mesh(_slab(0.18, 0.18, 0.03, 6), accent, 0.0, _on_part(Vector3(off.x, height * 0.5, off.y), lean,
			Vector3.UP * height * 0.5), lean, 0.6)


## A low dark mound studded with clusters of small grey-red hematite spherules.
func _build_hematite(rng: RandomNumberGenerator) -> void:
	var mound := _add_mesh(_jagged(_ball(0.8, 8, 4), rng, 0.08), color.darkened(0.45), 0.0, Vector3.ZERO, Vector3.ZERO, 0.95)
	mound.scale = Vector3(1.0, 0.4, 1.0)
	for i in 22:
		var turn := rng.randf() * TAU
		var out := sqrt(rng.randf()) * 0.85
		var top := 0.32 * sqrt(maxf(1.0 - out * out / 0.64, 0.0))
		_add_mesh(_ball(rng.randf_range(0.08, 0.15), 6, 3), color.lerp(accent, rng.randf_range(0.0, 0.6)), 0.05,
			Vector3(cos(turn) * out, top + 0.04, sin(turn) * out), Vector3.ZERO, 0.35)


## A tilted outcrop of thin pale yellow-white sulfate layers, each a little smaller than the one below.
func _build_sulfate(rng: RandomNumberGenerator) -> void:
	var tilt := Vector3(rng.randf_range(0.2, 0.35), rng.randf() * TAU, rng.randf_range(-0.1, 0.1))
	for i in 6:
		var slab := BoxMesh.new()
		slab.size = Vector3(rng.randf_range(1.5, 1.7) - i * 0.14, 0.14, rng.randf_range(0.9, 1.0) - i * 0.08)
		_add_mesh(_jagged(slab, rng, 0.03), color if i % 2 == 0 else accent, 0.06,
			_on_part(Vector3.ZERO, tilt, Vector3.UP * (0.07 + i * 0.15)), tilt, 0.8)


## Smooth, rounded pale grey-green clay mounds, one large and two small.
func _build_clay(rng: RandomNumberGenerator) -> void:
	for i in 3:
		var size := 0.8 if i == 0 else rng.randf_range(0.42, 0.55)
		var angle := i * TAU / 3.0 + rng.randf() * 0.6
		var at := Vector3(cos(angle), 0.0, sin(angle)) * (0.0 if i == 0 else rng.randf_range(0.6, 0.8))
		var lump := _add_mesh(_ball(size, 16, 8), color.lerp(accent, rng.randf_range(0.0, 0.4)), 0.0, at, Vector3.ZERO, 0.95)
		lump.scale = Vector3(1.25, 0.5, 1.0)
