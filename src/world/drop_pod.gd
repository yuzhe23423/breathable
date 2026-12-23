class_name DropPod
extends Node3D
## The drop pod the unit wakes in at the crater floor: a white capsule with orange bands, a small window
## and a hatch facing +z with a short ramp, on a scorch ring beside its spent parachute. Inside: the cradle
## with the unit number stencilled on it, the supply locker, a REFUEL fuel port, the "UNITS 01-12" manifest
## plate and a slot where the fabricator kit fits. Built from code so its size comes from the `pod` tuning block.
##
## Implements: design/gdd/base-building.md (Drop pod rules 1-4, rule 9); design/game-brief.md (Features 37).

const SEGMENTS := 24
const SHELL_WHITE := Color("e8e4dc")
const TRIM_ORANGE := Color("e0742a")
const FLOOR_GREY := Color("8c857e")
const DARK := Color("4b4a50")
const GREY := Color("5d5e66")
const GLASS := HullBuilder.PANE
const CYAN := Color("7fe8ff")
const SCORCH := Color("2e2420")
const STENCIL_INK := Color("1e1e22")
const PLATE_INK := Color("fff1dc")
const SHELL_THICKNESS := 0.12
const BAND_HEIGHTS: Array[float] = [0.45, 0.85]
const BAND_HALF := 0.09
## Interior places, as (angle from the hatch in degrees, distance from the centre in metres).
const LOCKER_PLACE := Vector2(125.0, 1.85)
const REFUEL_PLACE := Vector2(-125.0, 2.3)
const MANIFEST_PLACE := Vector2(-72.0, 2.36)
const FABRICATOR_PLACE := Vector2(68.0, 1.7)
const WINDOW_ANGLE_DEG := 90.0
const PORT_HEIGHT := 1.1
const PLATE_HEIGHT := 1.55
const FABRICATOR_SCALE := 0.75
## Soot reaches this many scorch radii out, thinning, just over the ground.
const SCORCH_REACH := 1.25
const SCORCH_LIFT := 0.03
const STRIP_GLOW := 1.2
## The ceiling lamp's lit disc and the rim round it.
const LAMP_RADIUS := 0.3
const LAMP_RIM := 0.045
const LAMP_GLOW := 2.0
## Lettering on the pod's plates is drawn this many times finer than its size asks for, so it stays sharp close by.
const PRINT_FINE := 4
## Small jets round the shell that steadied the pod on its way down: how many clusters, and their height as a share.
const JET_CLUSTERS := 4
const JET_HEIGHT := 0.72
## The parachute's cloth: where it lies behind the pod (metres past the shell), its radius, and how it is sewn and drawn.
const CANOPY_BEHIND := 3.3
const CANOPY_RADIUS := 2.5
const CANOPY_GORES := 20
const CANOPY_STEPS := 6
const CANOPY_RINGS := 26
## How high the air caught under the cloth lifts it, and the height and spacing of its wrinkles.
const CANOPY_AIR := 0.24
const CANOPY_WRINKLE := 0.045
const CANOPY_WRINKLES := 8.5
const CANOPY_SEED := 5
const CORDS := 8

var _radius: float
var _height: float
var _door_half: float
var _cradle_z: float
var _stencil := Label3D.new()
var _stencil_format: String
var _fabricator_slot: Node3D
var _fabricator_model: Node3D
var _manifest_at := Vector3.ZERO
# The pod's own parts, drawn as one mesh.
var _hull := HullBuilder.new()


## Builds the shell, floor, hatch, ramp, scorch ring, parachute and the interior from the `pod` tuning block.
func setup(cfg: Dictionary) -> void:
	_radius = cfg["radius"]
	_height = cfg["height"]
	_door_half = cfg["door_half_width"]
	_cradle_z = cfg["cradle_z"]
	_stencil_format = cfg["stencil_format"]
	_add_ground(float(cfg["scorch_radius"]))
	_add_shell(float(cfg["door_height"]))
	_add_hatch(float(cfg["door_height"]), float(cfg["ramp_length"]))
	_add_parachute()
	_add_cradle()
	_add_locker()
	_add_refuel_port(cfg["refuel_text"])
	_add_manifest(cfg["manifest_text"])
	_add_fabricator_slot()
	_add_part(_drum(LAMP_RADIUS + LAMP_RIM, LAMP_RADIUS + LAMP_RIM, 0.05), Vector3(0.0, _height - 0.05, 0.0), GREY)
	_add_part(_drum(LAMP_RADIUS, LAMP_RADIUS, 0.05), Vector3(0.0, _height - 0.06, 0.0), Color(cfg["lamp"]["color"]),
		Transform3D.IDENTITY, Basis.IDENTITY, LAMP_GLOW)
	add_child(_hull.node())
	add_child(RoomLamp.make(cfg["lamp"], true))


## Where the unit wakes: in the cradle, feet on the floor.
func spawn_position() -> Vector3:
	return to_global(Vector3(0.0, 0.0, _cradle_z))


## Radius of the capsule, in metres.
func get_radius() -> float:
	return _radius


## True when the ground position `p` (x, z) is inside the capsule.
func contains(p: Vector2) -> bool:
	var at := SiteFrame.local_position(self)
	return p.distance_to(Vector2(at.x, at.z)) < _radius


## World position of the base of the REFUEL fuel port's wall.
func refuel_position() -> Vector3:
	return _place(REFUEL_PLACE)


## World position of the supply locker's base.
func locker_position() -> Vector3:
	return _place(LOCKER_PLACE)


## World position of the fabricator slot (where the fabricator kit fits).
func fabricator_position() -> Vector3:
	return _place(FABRICATOR_PLACE)


## World positions of the clue props seen by looking at them (the manifest plate).
func clue_positions() -> Array[Vector3]:
	return [_manifest_at]


## Stencils unit number `unit` on the cradle.
func set_unit(unit: int) -> void:
	_stencil.text = _stencil_format % unit


## Shows the fabricator in its slot (the fabricator kit was fitted).
func show_fabricator() -> void:
	_fabricator_slot.visible = false
	_fabricator_model.visible = true


## Keeps a body (xz position `p`, previous position `prev`) out of the shell; the hatch on the +z side is
## open. Returns the corrected position.
func resolve(p: Vector2, prev: Vector2, body_radius: float) -> Vector2:
	var at := SiteFrame.local_position(self)
	var centre := Vector2(at.x, at.z)
	var local := p - centre
	if absf(local.length() - _radius) >= body_radius or local.length() < 0.0001:
		return p
	if local.y > 0.0 and absf(local.x) < _door_half - body_radius:
		return p
	var target := _radius - body_radius if (prev - centre).length() < _radius else _radius + body_radius
	return centre + local.normalized() * target


func _place(place: Vector2) -> Vector3:
	var a := deg_to_rad(place.x)
	return to_global(Vector3(sin(a), 0.0, cos(a)) * place.y)


## A stand at interior place `place` turned to face the centre.
func _stand_at(place: Vector2) -> Node3D:
	var stand := Node3D.new()
	var a := deg_to_rad(place.x)
	stand.position = Vector3(sin(a), 0.0, cos(a)) * place.y
	stand.rotation.y = a + PI
	add_child(stand)
	return stand


func _add_ground(scorch_radius: float) -> void:
	var soot := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * scorch_radius * SCORCH_REACH * 2.0
	soot.mesh = sheet
	soot.material_override = Surfaces.film(SCORCH, scorch_radius * SCORCH_REACH, 0.62, 0.7, 0.95, 0.85)
	soot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	soot.position.y = SCORCH_LIFT
	add_child(soot)
	_add_part(_drum(_radius, _radius, 0.08), Vector3(0.0, 0.04, 0.0), FLOOR_GREY)


## Wall panels round the circle with a gap for the hatch, orange bands, a framed window, steadying jets, and a conical
## roof with ribs, a docking collar and an aerial.
func _add_shell(door_height: float) -> void:
	var width := 2.0 * _radius * sin(PI / SEGMENTS) + 0.02
	for i in SEGMENTS:
		var a := TAU * i / SEGMENTS
		var turn := Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
		var in_door := cos(a) > 0.0 and absf(sin(a) * _radius) < _door_half
		var bottom := door_height if in_door else 0.0
		_add_part(_box(Vector3(width, _height - bottom, SHELL_THICKNESS)), Vector3(0.0, (_height + bottom) * 0.5, _radius),
			SHELL_WHITE, turn)
		_add_part(_box(Vector3(width * 0.62, 0.07, SHELL_THICKNESS + 0.02)), Vector3(0.0, _height - 0.12, _radius), GREY, turn)
		if bottom == 0.0:
			_add_part(_box(Vector3(width, 0.1, SHELL_THICKNESS + 0.08)), Vector3(0.0, 0.05, _radius), DARK, turn)
		for band in BAND_HEIGHTS:
			var y := band * _height
			if y > bottom:
				_add_part(_box(Vector3(width, BAND_HALF * 2.0, SHELL_THICKNESS + 0.04)), Vector3(0.0, y, _radius), TRIM_ORANGE, turn)
		if is_equal_approx(rad_to_deg(a), WINDOW_ANGLE_DEG):
			_add_part(_box(Vector3(width * 0.94, 0.62, SHELL_THICKNESS + 0.05)), Vector3(0.0, 1.6, _radius), GREY, turn)
			_add_part(_box(Vector3(width * 0.7, 0.42, SHELL_THICKNESS + 0.08)), Vector3(0.0, 1.6, _radius), GLASS, turn)
			for x: float in [-0.41, 0.41]:
				for y: float in [-0.26, 0.0, 0.26]:
					_add_part(_drum(0.016, 0.016, SHELL_THICKNESS + 0.08), Vector3(x * width, 1.6 + y, _radius), DARK,
						turn, Basis(Vector3.RIGHT, PI * 0.5))
	var roof := _radius * 0.45
	_add_part(_drum(_radius * 0.35, _radius + 0.08, roof), Vector3(0.0, _height + roof * 0.5, 0.0), SHELL_WHITE)
	_add_part(_drum(_radius + 0.12, _radius + 0.12, 0.07), Vector3(0.0, _height, 0.0), GREY)
	_add_part(_drum(_radius * 0.3, _radius * 0.36, 0.16), Vector3(0.0, _height + roof + 0.08, 0.0), TRIM_ORANGE)
	_add_part(_drum(_radius * 0.22, _radius * 0.24, 0.14), Vector3(0.0, _height + roof + 0.22, 0.0), GREY)
	_add_part(_drum(0.008, 0.014, 1.1), Vector3(_radius * 0.18, _height + roof + 0.75, 0.0), DARK)
	var slope := atan2(roof, _radius * 0.65 + 0.08)
	var run := Vector2(_radius * 0.65 + 0.08, roof).length()
	for i in SEGMENTS / 2:
		var turn := Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / (SEGMENTS / 2)), Vector3.ZERO)
		_add_part(_box(Vector3(0.05, 0.03, run * 0.96)), Vector3(0.0, _height + roof * 0.5 + 0.012, _radius * 0.675 + 0.04), GREY, turn,
			Basis(Vector3.RIGHT, slope))
	for i in JET_CLUSTERS:
		_add_jets(Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / JET_CLUSTERS), Vector3.ZERO))
	for i in 4:
		var turn := Transform3D(Basis(Vector3.UP, PI * 0.25 + i * PI * 0.5), Vector3.ZERO)
		_add_part(_box(Vector3(0.14, 1.2, 0.14)), Vector3(0.0, 0.5, _radius + 0.35), GREY, turn, Basis(Vector3.RIGHT, deg_to_rad(-28.0)))
		_add_part(_drum(0.035, 0.035, 0.7), Vector3(0.0, 0.34, _radius + 0.26), SHELL_WHITE, turn, Basis(Vector3.RIGHT, deg_to_rad(-52.0)))
		_add_part(_box(Vector3(0.26, 0.22, 0.12)), Vector3(0.0, 1.0, _radius + 0.09), GREY, turn)
		_add_part(_drum(0.24, 0.27, 0.07), Vector3(0.0, 0.035, _radius + 0.62), GREY, turn)
		_add_part(_drum(0.07, 0.1, 0.1), Vector3(0.0, 0.11, _radius + 0.62), DARK, turn)


# A cluster of four small nozzles on a mount, on the shell where `turn` faces.
func _add_jets(turn: Transform3D) -> void:
	var y := JET_HEIGHT * _height
	_add_part(_box(Vector3(0.34, 0.26, 0.16)), Vector3(0.0, y, _radius + 0.09), GREY, turn)
	for side: float in [-1.0, 1.0]:
		_add_part(_drum(0.028, 0.055, 0.12), Vector3(side * 0.21, y, _radius + 0.1), DARK, turn, Basis(Vector3.BACK, side * PI * 0.5))
		_add_part(_drum(0.028, 0.055, 0.12), Vector3(0.0, y + side * 0.17, _radius + 0.1), DARK, turn,
			Basis(Vector3.RIGHT, 0.0 if side < 0.0 else PI))


## Orange door posts and the open hatch lying as a ramp down to the ground.
func _add_hatch(door_height: float, ramp_length: float) -> void:
	var z := sqrt(maxf(_radius * _radius - _door_half * _door_half, 0.0))
	for side: float in [-1.0, 1.0]:
		_add_part(_box(Vector3(0.14, door_height, 0.3)), Vector3(side * _door_half, door_height * 0.5, z), TRIM_ORANGE)
		_add_part(_box(Vector3(0.05, door_height - 0.1, 0.05)), Vector3(side * (_door_half - 0.07), door_height * 0.5, z + 0.12), DARK)
		_add_part(_drum(0.035, 0.035, 0.2), Vector3(side * (_door_half - 0.2), 0.1, z + 0.12), GREY, Transform3D.IDENTITY,
			Basis(Vector3.BACK, PI * 0.5))
	_add_part(_box(Vector3(_door_half * 2.0 + 0.14, 0.14, 0.3)), Vector3(0.0, door_height, z), TRIM_ORANGE)
	var lean := Basis(Vector3.RIGHT, -atan2(0.06, ramp_length))
	_add_part(_box(Vector3(_door_half * 2.0 - 0.1, 0.07, ramp_length)), Vector3(0.0, 0.06, _radius + ramp_length * 0.5), GREY,
		Transform3D.IDENTITY, lean)
	var treads := floori(ramp_length / 0.16)
	for k in treads:
		_add_part(_box(Vector3(_door_half * 2.0 - 0.3, 0.016, 0.035)), Vector3(0.0, 0.102, _radius + ramp_length * (k + 0.5) / treads),
			DARK, Transform3D.IDENTITY, lean)
	for side: float in [-1.0, 1.0]:
		_add_part(_box(Vector3(0.06, 0.08, ramp_length)), Vector3(side * (_door_half - 0.08), 0.12, _radius + ramp_length * 0.5),
			TRIM_ORANGE)


## The spent parachute lying crumpled behind the pod, its cords running back to the roof.
func _add_parachute() -> void:
	var middle := Vector3(-0.2, 0.0, -_radius - CANOPY_BEHIND)
	var cloth := MeshInstance3D.new()
	cloth.mesh = _canopy()
	cloth.material_override = Surfaces.cloth()
	cloth.position = middle
	add_child(cloth)
	var knot := Vector3(0.0, 0.1, -_radius - 0.45)
	for side: float in [-0.4, 0.4]:
		_add_cord(Vector3(side, _height * 0.6, -_radius - 0.05), knot, 0.014)
	for k in CORDS:
		var a := PI * (0.12 + 0.76 * k / (CORDS - 1))
		_add_cord(knot, middle + Vector3(cos(a), 0.0, sin(a)) * CANOPY_RADIUS * 0.72 + Vector3.UP * 0.05, 0.006)


func _add_cord(from: Vector3, to: Vector3, thick: float) -> void:
	var along := (to - from).normalized()
	var across := along.cross(Vector3.UP).normalized()
	_add_part(_drum(thick, thick, from.distance_to(to)), Vector3.ZERO, SHELL_WHITE, Transform3D(Basis(), (from + to) * 0.5),
		Basis(across, along, across.cross(along)))


# The canopy: gores of cloth, white and orange in turn, lying in soft wrinkles over pockets of air, its rim drawn in
# unevenly.
func _canopy() -> ArrayMesh:
	var air := FastNoiseLite.new()
	air.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	air.seed = CANOPY_SEED
	air.frequency = 0.5
	air.fractal_octaves = 2
	var rim := FastNoiseLite.new()
	rim.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rim.seed = CANOPY_SEED
	rim.frequency = 0.9
	rim.fractal_octaves = 2
	var columns := CANOPY_GORES * CANOPY_STEPS
	var at := func(ring: float, column: int) -> Vector3:
		var a := TAU * column / columns
		var way := Vector3(sin(a), 0.0, cos(a))
		var out := ring / CANOPY_RINGS
		# The rim is drawn in unevenly, and bows in a little between two cords.
		var drawn := 0.84 + 0.20 * rim.get_noise_2d(way.x * 1.4 + 20.0, way.z * 1.4) - 0.05 * absf(sin(a * CANOPY_GORES * 0.5)) * out
		var p := way * out * CANOPY_RADIUS * drawn
		var lift := smoothstep(-0.15, 0.6, air.get_noise_2d(p.x, p.z)) * CANOPY_AIR
		# The wrinkles bend across the way the wind blew it, and flatten where air stretches it.
		var over := p.x * 0.8 + p.z * 0.6 + 0.55 * air.get_noise_2d(p.x * 1.6 + 9.0, p.z * 1.6)
		var wrinkle := pow(0.5 + 0.5 * sin(over * CANOPY_WRINKLES), 1.6) * CANOPY_WRINKLE * (1.2 - lift / CANOPY_AIR)
		var seam := pow(1.0 - absf(sin(a * CANOPY_GORES * 0.5)), 4.0) * 0.015 * out
		return p + Vector3.UP * (0.012 + (lift + wrinkle + seam) * smoothstep(1.0, 0.72, out))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for gore in CANOPY_GORES:
		var tint := TRIM_ORANGE if gore % 2 == 0 else SHELL_WHITE
		for step in CANOPY_STEPS + 1:
			var column := gore * CANOPY_STEPS + step
			for ring in range(1, CANOPY_RINGS + 1):
				var p: Vector3 = at.call(ring, column)
				var across: Vector3 = at.call(ring, column + 1) - at.call(ring, column - 1)
				var outward: Vector3 = at.call(ring + 0.5, column) - at.call(ring - 0.5, column)
				tool.set_normal(outward.cross(across).normalized())
				tool.set_uv(Vector2(p.x, p.z))
				tool.set_color(tint)
				tool.add_vertex(p)
	for gore in CANOPY_GORES:
		for step in CANOPY_STEPS:
			var first := (gore * (CANOPY_STEPS + 1) + step) * CANOPY_RINGS
			for ring in CANOPY_RINGS - 1:
				var a := first + ring
				var b := a + CANOPY_RINGS
				for corner: int in [a, b, a + 1, b, b + 1, a + 1]:
					tool.add_index(corner)
	return tool.commit()


## The cradle the unit wakes in: a dark plate, orange rails and back panel with the unit number stencilled on it.
func _add_cradle() -> void:
	_add_part(_box(Vector3(1.0, 0.1, 1.2)), Vector3(0.0, 0.13, _cradle_z), DARK)
	var back_z := _cradle_z - 0.75
	_add_part(_box(Vector3(1.3, 2.1, 0.14)), Vector3(0.0, 1.1, back_z), TRIM_ORANGE)
	for side: float in [-1.0, 1.0]:
		_add_part(_box(Vector3(0.1, 0.9, 1.2)), Vector3(side * 0.6, 0.55, _cradle_z), TRIM_ORANGE)
		_add_part(_drum(0.028, 0.028, 1.15), Vector3(side * 0.6, 1.02, _cradle_z), GREY, Transform3D.IDENTITY, Basis(Vector3.RIGHT, PI * 0.5))
	_stencil.font_size = 96
	_stencil.pixel_size = 0.0031
	_stencil.modulate = STENCIL_INK
	_stencil.outline_size = 0
	_stencil.shaded = true
	_stencil.position = Vector3(0.0, 1.45, back_z + 0.08)
	add_child(_stencil)
	_add_part(_box(Vector3(0.9, 0.06, 0.04)), Vector3(0.0, 1.95, back_z + 0.08), CYAN, Transform3D.IDENTITY, Basis.IDENTITY, STRIP_GLOW)


func _add_locker() -> void:
	var stand := _stand_at(LOCKER_PLACE).transform
	_add_part(_box(Vector3(0.9, 1.7, 0.5)), Vector3(0.0, 0.93, 0.0), SHELL_WHITE, stand)
	_add_part(_box(Vector3(0.94, 0.08, 0.54)), Vector3(0.0, 1.8, 0.0), TRIM_ORANGE, stand)
	_add_part(_box(Vector3(0.92, 0.08, 0.52)), Vector3(0.0, 0.45, 0.0), TRIM_ORANGE, stand)
	_add_part(_box(Vector3(0.03, 1.5, 0.02)), Vector3(0.0, 0.95, 0.26), DARK, stand)
	for side: float in [-1.0, 1.0]:
		_add_part(_box(Vector3(0.04, 0.26, 0.05)), Vector3(side * 0.08, 1.05, 0.27), TRIM_ORANGE, stand)


## The fuel port where a food tray would be: a wall panel with a nozzle socket under its REFUEL label.
func _add_refuel_port(text: String) -> void:
	var stand := _stand_at(REFUEL_PLACE)
	_add_part(_box(Vector3(0.6, 0.7, 0.12)), Vector3(0.0, PORT_HEIGHT, 0.0), GREY, stand.transform)
	_add_part(_box(Vector3(0.5, 0.05, 0.3)), Vector3(0.0, PORT_HEIGHT - 0.28, 0.12), DARK, stand.transform)
	_add_part(_drum(0.07, 0.09, 0.16), Vector3(0.0, PORT_HEIGHT, 0.12), TRIM_ORANGE, stand.transform, Basis(Vector3.RIGHT, PI * 0.5))
	_add_part(_drum(0.045, 0.045, 0.17), Vector3(0.0, PORT_HEIGHT, 0.125), DARK, stand.transform, Basis(Vector3.RIGHT, PI * 0.5))
	var label := _label(text, 34)
	label.position = Vector3(0.0, PORT_HEIGHT + 0.25, 0.07)
	stand.add_child(label)


## The manifest plate listing the units this pod was stocked for.
func _add_manifest(text: String) -> void:
	var stand := _stand_at(MANIFEST_PLACE)
	_add_part(_box(Vector3(0.6, 0.42, 0.04)), Vector3(0.0, PLATE_HEIGHT, 0.0), DARK, stand.transform)
	var label := _label(text, 24)
	label.position = Vector3(0.0, PLATE_HEIGHT, 0.03)
	stand.add_child(label)
	_manifest_at = label.global_position if label.is_inside_tree() else to_global(stand.position + Vector3.UP * PLATE_HEIGHT)


## The empty fabricator slot (a marked floor plate) and the fabricator model shown once the kit is fitted.
func _add_fabricator_slot() -> void:
	var stand := _stand_at(FABRICATOR_PLACE)
	var slot := HullBuilder.new()
	slot.add(_box(Vector3(0.9, 0.04, 0.7)), Transform3D(Basis(), Vector3(0.0, 0.1, 0.0)), DARK)
	for side: float in [-1.0, 1.0]:
		slot.add(_box(Vector3(0.9, 0.05, 0.06)), Transform3D(Basis(), Vector3(0.0, 0.12, side * 0.35)), TRIM_ORANGE)
	_fabricator_slot = slot.node()
	stand.add_child(_fabricator_slot)
	_fabricator_model = MachineModels.build("fabricator")
	_fabricator_model.scale = Vector3.ONE * FABRICATOR_SCALE
	_fabricator_model.position.y = 0.08
	_fabricator_model.visible = false
	stand.add_child(_fabricator_model)


# `text` printed in letters of `size` (1 is 4 mm).
func _label(text: String, size: int) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size * PRINT_FINE
	label.pixel_size = 0.004 / PRINT_FINE
	label.modulate = PLATE_INK
	label.outline_size = 0
	label.shaded = true
	return label


func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


func _drum(top: float, bottom: float, height: float) -> CylinderMesh:
	var drum := CylinderMesh.new()
	drum.top_radius = top
	drum.bottom_radius = bottom
	drum.height = height
	return drum


# Adds `mesh` to the pod's own mesh at `at`, turned by `lean`, all moved by `turn` (the frame it is placed in).
func _add_part(mesh: Mesh, at: Vector3, color: Color, turn := Transform3D.IDENTITY, lean := Basis.IDENTITY, glow := 0.0) -> void:
	_hull.add(mesh, turn * Transform3D(lean, at), color, glow)
