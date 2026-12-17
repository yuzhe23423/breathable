class_name Wreck
extends Node3D
## The crashed pod of an earlier unit at a travel site: a scorched shell leaning half-buried in the ground with
## "UNIT nn" painted on its side and a log plate under it. E reads the plate first (a clue, caught once), then strips
## one salvage item from the body, once; after that the prompt says it has been stripped and E reads the log again.
## Its read and salvaged state lives on this node, so it lasts while its SiteWorld is detached. Built from code in the
## home drop pod's colours; no random numbers, so it looks the same on every visit.
##
## Implements: design/gdd/mars-travel.md (rule 4, Clues and ending).
##
## Usage:
##   var wreck := Wreck.new()
##   site.add_child(wreck)
##   wreck.setup(tuning["travel"]["wrecks"], preset["wreck"], clue_texts[Wreck.clue_id_of(...)], "Seal", site.terrain)
##   wreck.plate_read.connect(clues.catch)
##   hud.show_message(wreck.use(backpack))

## Emitted the first time the log plate is read, with the clue id (`travel.wrecks.clue_format` % unit).
signal plate_read(clue_id: String)

## Keys of the shared `travel.wrecks` tuning block.
const CFG_KEYS: Array[String] = ["min_distance", "max_distance", "interact_range", "radius", "height", "tilt_deg",
	"sink", "scorch_radius", "read_seconds", "clue_format", "stencil_format", "plate_format", "read_prompt_format",
	"salvage_prompt_format", "stripped_prompt_format", "salvage_format", "full_format"]
## Keys of each site's `travel.presets.<id>.wreck` block.
const SITE_KEYS: Array[String] = ["unit", "x", "z", "yaw", "salvage", "count"]
const SEGMENTS := 20
const BANDS: Array[float] = [0.45, 0.85]
## Scorch streaks on the shell as [angle_deg, height share, width, length].
const STREAKS: Array[Array] = [[-40.0, 0.62, 0.5, 1.3], [25.0, 0.3, 0.7, 0.9], [150.0, 0.55, 0.9, 1.6],
	[210.0, 0.75, 0.6, 1.1], [95.0, 0.4, 0.8, 1.4]]
## Debris pieces on the ground as [x, z, size, yaw_deg, colour].
const DEBRIS: Array[Array] = [[2.6, 1.4, 0.5, 30.0, DropPod.SHELL_WHITE], [-2.2, 2.4, 0.35, 70.0, DropPod.TRIM_ORANGE],
	[3.4, -1.6, 0.4, 10.0, DropPod.GREY], [-3.1, -0.8, 0.6, 50.0, DropPod.SHELL_WHITE]]
const PLATE_SIZE := Vector3(0.9, 0.5, 0.05)
const PLATE_HEIGHT := 1.0
## Sideways offset of the log plate from the shell's stencil face, so it stands beside the stencil, not over it.
const PLATE_SIDE := 1.6
## Font size of the "UNIT nn" stencil: small enough that the flat label stays within the curved shell's front face.
const STENCIL_FONT := 80
## Rings of the terrain-following scorch disc, and its lift over the ground (against z-fighting).
const SCORCH_RINGS := 4
const SCORCH_LIFT := 0.04

## The earlier unit's number.
var unit: int = 0
## Clue id this wreck's plate counts as.
var clue_id: String = ""
## Item type stripped from the body, and how many.
var salvage_item: String = ""
var salvage_count: int = 0
## True once the plate has been read.
var is_read := false
## True once the salvage has been taken.
var salvaged := false
## Seconds the log line stays on the visor.
var read_seconds: float = 0.0

var _cfg: Dictionary
var _log_text: String
var _item_label: String
var _radius: float
var _range: float


## The clue id of a wreck block `site_cfg` under the shared `travel.wrecks` block `cfg`.
static func clue_id_of(cfg: Dictionary, site_cfg: Dictionary) -> String:
	return str(cfg["clue_format"]) % int(site_cfg["unit"])


## Places and builds the wreck from the shared block `cfg` and this site's block `site_cfg` on `terrain`, with
## `log_text` (its clues.json line) and `item_label` (the salvage item's label).
func setup(cfg: Dictionary, site_cfg: Dictionary, log_text: String, item_label: String, terrain: Terrain) -> void:
	_cfg = cfg
	_log_text = log_text
	_item_label = item_label.to_upper()
	_radius = float(cfg["radius"])
	_range = float(cfg["interact_range"])
	read_seconds = float(cfg["read_seconds"])
	unit = int(site_cfg["unit"])
	clue_id = clue_id_of(cfg, site_cfg)
	salvage_item = site_cfg["salvage"]
	salvage_count = int(site_cfg["count"])
	var x := float(site_cfg["x"])
	var z := float(site_cfg["z"])
	position = Vector3(x, terrain.height_at(x, z), z)
	rotation.y = deg_to_rad(float(site_cfg["yaw"]))
	_build(terrain)


## Ground point (x, z) of the wreck.
func ground_point() -> Vector2:
	return SiteFrame.feet_of(self)


## True when `at` (feet, in the site's space) is within `interact_range` of the wreck.
func in_reach(at: Vector3) -> bool:
	return Vector2(at.x, at.z).distance_to(ground_point()) <= _range


## The HUD prompt for the wreck in its current state.
func prompt() -> String:
	if not is_read:
		return str(_cfg["read_prompt_format"]) % unit
	if not salvaged:
		return str(_cfg["salvage_prompt_format"]) % [salvage_count, _item_label]
	return str(_cfg["stripped_prompt_format"]) % unit


## What E does now: reads the plate while unread, then salvages into `pack`, then reads the plate again. Returns
## the visor message.
func use(pack: Backpack) -> String:
	if is_read and not salvaged:
		return salvage(pack)
	return read()


## Reads the log plate: the first time marks it read and emits `plate_read`. Returns the log line.
func read() -> String:
	if not is_read:
		is_read = true
		plate_read.emit(clue_id)
	return _log_text


## Moves the salvage into `pack`, once. Refused (nothing moved, still available) when it does not all fit. Returns the
## visor message: salvaged, backpack full, or the stripped prompt when already taken.
func salvage(pack: Backpack) -> String:
	if salvaged:
		return str(_cfg["stripped_prompt_format"]) % unit
	if pack.free_for(salvage_item) < salvage_count:
		return str(_cfg["full_format"]) % [salvage_count, _item_label]
	pack.add(salvage_item, salvage_count)
	salvaged = true
	return str(_cfg["salvage_format"]) % [salvage_count, _item_label, unit]


## `to` pushed out of the wreck's footprint for a body of `body_radius`.
func resolve(to: Vector2, body_radius: float) -> Vector2:
	var offset := to - ground_point()
	var reach := _radius + body_radius
	if offset.length() < reach and offset.length() > 0.0001:
		return ground_point() + offset.normalized() * reach
	return to


func _build(terrain: Terrain) -> void:
	var height := float(_cfg["height"])
	_add_part(_scorch_mesh(terrain), Vector3.ZERO, DropPod.SCORCH, self)
	for piece: Array in DEBRIS:
		var size := float(piece[2])
		var holder := Node3D.new()
		holder.rotation.y = deg_to_rad(piece[3])
		holder.position = Vector3(piece[0], _ground_y(terrain, piece[0], piece[1]), piece[1])
		add_child(holder)
		_add_part(FlatMesh.flatten(_box(Vector3(size, size * 0.25, size * 0.7))), Vector3(0.0, size * 0.08, 0.0),
			piece[4], holder)
	var body := Node3D.new()
	body.position.y = -float(_cfg["sink"])
	body.rotation.z = deg_to_rad(float(_cfg["tilt_deg"]))
	add_child(body)
	var shell := CylinderMesh.new()
	shell.top_radius = _radius
	shell.bottom_radius = _radius
	shell.height = height
	shell.radial_segments = SEGMENTS
	shell.rings = 1
	_add_part(FlatMesh.flatten(shell), Vector3(0.0, height * 0.5, 0.0), DropPod.SHELL_WHITE, body)
	for band in BANDS:
		var ring := CylinderMesh.new()
		ring.top_radius = _radius + 0.04
		ring.bottom_radius = ring.top_radius
		ring.height = 0.18
		ring.radial_segments = SEGMENTS
		ring.rings = 1
		_add_part(FlatMesh.flatten(ring), Vector3(0.0, band * height, 0.0), DropPod.TRIM_ORANGE, body)
	var roof := CylinderMesh.new()
	roof.top_radius = _radius * 0.35
	roof.bottom_radius = _radius + 0.06
	roof.height = _radius * 0.45
	roof.radial_segments = SEGMENTS
	roof.rings = 1
	_add_part(FlatMesh.flatten(roof), Vector3(0.0, height + roof.height * 0.5, 0.0), DropPod.SCORCH, body)
	for streak: Array in STREAKS:
		var holder := Node3D.new()
		holder.rotation.y = deg_to_rad(streak[0])
		body.add_child(holder)
		_add_part(FlatMesh.flatten(_box(Vector3(streak[2], streak[3], 0.06))),
			Vector3(0.0, float(streak[1]) * height, _radius + 0.05), DropPod.SCORCH, holder)
	var leg := Node3D.new()
	leg.rotation.y = PI * 0.75
	body.add_child(leg)
	var strut := MeshInstance3D.new()
	strut.mesh = FlatMesh.flatten(_box(Vector3(0.14, 1.2, 0.14)))
	strut.position = Vector3(0.0, height * 0.6, _radius + 0.4)
	strut.rotation.x = deg_to_rad(-60.0)
	strut.material_override = _material(DropPod.GREY)
	leg.add_child(strut)
	var stencil := _label(str(_cfg["stencil_format"]) % unit, STENCIL_FONT, DropPod.STENCIL_INK)
	stencil.position = Vector3(0.0, height * 0.66, _radius + 0.09)
	body.add_child(stencil)
	var plate := Node3D.new()
	plate.position = Vector3(PLATE_SIDE, _ground_y(terrain, PLATE_SIDE, _radius + 0.6), _radius + 0.6)
	plate.rotation.x = deg_to_rad(-12.0)
	add_child(plate)
	_add_part(FlatMesh.flatten(_box(Vector3(0.08, PLATE_HEIGHT, 0.08))), Vector3(0.0, PLATE_HEIGHT * 0.5, -0.06),
		DropPod.GREY, plate)
	_add_part(FlatMesh.flatten(_box(PLATE_SIZE)), Vector3(0.0, PLATE_HEIGHT, 0.0), DropPod.DARK, plate)
	var text := _label(str(_cfg["plate_format"]) % unit, 30, DropPod.PLATE_INK)
	text.position = Vector3(0.0, PLATE_HEIGHT, PLATE_SIZE.z * 0.5 + 0.01)
	plate.add_child(text)


## Ground height at local point (x, z) relative to the wreck's origin.
func _ground_y(terrain: Terrain, x: float, z: float) -> float:
	var at := transform * Vector3(x, 0.0, z)
	return terrain.height_at(at.x, at.z) - position.y


## A flat scorch disc of `scorch_radius` draped over the terrain: rings of vertices each set on the ground.
func _scorch_mesh(terrain: Terrain) -> ArrayMesh:
	var outer := float(_cfg["scorch_radius"])
	var point := func(ring: int, seg: int) -> Vector3:
		var r := outer * ring / SCORCH_RINGS
		var a := TAU * seg / SEGMENTS
		var x := r * cos(a)
		var z := r * sin(a)
		return Vector3(x, _ground_y(terrain, x, z) + SCORCH_LIFT, z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for ring in SCORCH_RINGS:
		for seg in SEGMENTS:
			var a0: Vector3 = point.call(ring, seg)
			var a1: Vector3 = point.call(ring, seg + 1)
			var b0: Vector3 = point.call(ring + 1, seg)
			var b1: Vector3 = point.call(ring + 1, seg + 1)
			for v in [a0, b0, b1] if ring == 0 else [a0, b0, b1, a0, b1, a1]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _label(text: String, size: int, ink: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.004
	label.modulate = ink
	label.outline_size = 0
	return label


func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat


func _add_part(mesh: Mesh, at: Vector3, color: Color, parent: Node3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = _material(color)
	parent.add_child(node)
