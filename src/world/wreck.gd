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
## The shell is this many wall panels round; these were torn off, and these hang bent outward by so many degrees.
const PANELS := 16
const PANEL_THICKNESS := 0.06
const PANELS_LOST: Array[int] = [3, 4, 11]
const PANELS_BENT: Dictionary[int, float] = {2: 24.0, 5: 14.0, 10: 32.0}
const BANDS: Array[float] = [0.45, 0.85]
## Roof plates round the cone; these are gone.
const ROOF_LOST: Array[int] = [2, 3, 9]
## Soot on the shell as [angle_deg, height share, width, length].
const STREAKS: Array[Array] = [[-40.0, 0.72, 1.3, 2.0], [25.0, 0.25, 1.1, 1.3], [150.0, 0.6, 1.9, 2.4],
	[210.0, 0.75, 1.4, 1.9], [95.0, 0.55, 1.7, 2.3]]
const STREAK_STEPS := 8
## Debris pieces on the ground as [x, z, size, yaw_deg, colour].
const DEBRIS: Array[Array] = [[2.6, 1.4, 0.5, 30.0, DropPod.SHELL_WHITE], [-2.2, 2.4, 0.35, 70.0, DropPod.TRIM_ORANGE],
	[3.4, -1.6, 0.4, 10.0, DropPod.GREY], [-3.1, -0.8, 0.6, 50.0, DropPod.SHELL_WHITE]]
const PLATE_SIZE := Vector3(0.9, 0.5, 0.05)
const PLATE_HEIGHT := 1.0
## Sideways offset of the log plate from the shell's stencil face, so it stands beside the stencil, not over it.
const PLATE_SIDE := 1.6
## Font size of the "UNIT nn" stencil: small enough that the flat label stays within the curved shell's front face.
const STENCIL_FONT := 80
## Rings and spokes of the terrain-following soot, how far it reaches in scorch radii as it thins, and its lift over the
## ground (against z-fighting).
const SCORCH_RINGS := 8
const SCORCH_SPOKES := 36
const SCORCH_REACH := 1.25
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
	var reach := float(_cfg["scorch_radius"]) * SCORCH_REACH
	_add_soot(_scorch_mesh(terrain, reach), Surfaces.film(DropPod.SCORCH, reach, 0.72, 0.65, 0.95, 0.7), self)
	var loose := HullBuilder.new()
	for piece: Array in DEBRIS:
		var size := float(piece[2])
		var lie := Transform3D(Basis(Vector3.UP, deg_to_rad(piece[3])),
			Vector3(piece[0], _ground_y(terrain, piece[0], piece[1]), piece[1]))
		_add_sheet(loose, lie, size, piece[4])
	add_child(loose.node())
	var body := Node3D.new()
	body.position.y = -float(_cfg["sink"])
	body.rotation.z = deg_to_rad(float(_cfg["tilt_deg"]))
	add_child(body)
	var hull := HullBuilder.new()
	_add_shell(hull, height)
	_add_roof(hull, height)
	hull.add(_box(Vector3(0.14, 1.2, 0.14)), Transform3D(Basis(Vector3.UP, PI * 0.75), Vector3.ZERO)
		* Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-60.0)), Vector3(0.0, height * 0.6, _radius + 0.4)), DropPod.GREY)
	body.add_child(hull.node())
	var smoke := Surfaces.film(DropPod.SCORCH, 1.0, 0.92, 0.75, 0.95)
	smoke.set_shader_parameter(&"wrapped", true)
	_add_soot(_streak_mesh(height), smoke, body)
	var stencil := _label(str(_cfg["stencil_format"]) % unit, STENCIL_FONT, DropPod.STENCIL_INK)
	stencil.position = Vector3(0.0, height * 0.66, _radius + 0.09)
	body.add_child(stencil)
	var plate := Node3D.new()
	plate.position = Vector3(PLATE_SIDE, _ground_y(terrain, PLATE_SIDE, _radius + 0.6), _radius + 0.6)
	plate.rotation.x = deg_to_rad(-12.0)
	add_child(plate)
	var sign_hull := HullBuilder.new()
	sign_hull.add(_box(Vector3(0.08, PLATE_HEIGHT, 0.08)), Transform3D(Basis(), Vector3(0.0, PLATE_HEIGHT * 0.5, -0.06)), DropPod.GREY)
	sign_hull.add(_box(PLATE_SIZE), Transform3D(Basis(), Vector3(0.0, PLATE_HEIGHT, 0.0)), DropPod.DARK)
	plate.add_child(sign_hull.node())
	var text := _label(str(_cfg["plate_format"]) % unit, 30, DropPod.PLATE_INK)
	text.position = Vector3(0.0, PLATE_HEIGHT, PLATE_SIZE.z * 0.5 + 0.01)
	plate.add_child(text)


# The wall: panels between ribs, some gone so the burnt inside shows, some hanging bent, with the orange bands broken where
# the panels are.
func _add_shell(hull: HullBuilder, height: float) -> void:
	var width := 2.0 * _radius * sin(PI / PANELS) + 0.015
	var core := CylinderMesh.new()
	core.top_radius = _radius - 0.22
	core.bottom_radius = core.top_radius
	core.height = height
	hull.add(core, Transform3D(Basis(), Vector3.UP * height * 0.5), DropPod.SCORCH)
	for k in 5:
		var hoop := TorusMesh.new()
		hoop.inner_radius = _radius - 0.12
		hoop.outer_radius = _radius - 0.04
		hull.add(hoop, Transform3D(Basis(), Vector3.UP * height * (0.04 + 0.23 * k)), DropPod.GREY)
	for i in PANELS:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / PANELS), Vector3.ZERO)
		var rib := Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / PANELS), Vector3.ZERO)
		hull.add(_box(Vector3(0.05, height, 0.09)), rib * Transform3D(Basis(), Vector3(0.0, height * 0.5, _radius - 0.08)), DropPod.GREY)
		if i in PANELS_LOST:
			continue
		# A bent panel swings out on its lower edge.
		var bent := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(PANELS_BENT.get(i, 0.0))), Vector3(0.0, 0.0, _radius))
		hull.add(_box(Vector3(width, height, PANEL_THICKNESS)), turn * bent * Transform3D(Basis(), Vector3.UP * height * 0.5),
			DropPod.SHELL_WHITE)
		for band in BANDS:
			hull.add(_box(Vector3(width, 0.18, PANEL_THICKNESS + 0.03)), turn * bent * Transform3D(Basis(), Vector3.UP * band * height),
				DropPod.TRIM_ORANGE)


# The cone: charred plates over a dark core.
func _add_roof(hull: HullBuilder, height: float) -> void:
	var tall := _radius * 0.45
	var low := _radius + 0.06
	var high := _radius * 0.35
	var core := CylinderMesh.new()
	core.top_radius = high - 0.06
	core.bottom_radius = low - 0.12
	core.height = tall
	hull.add(core, Transform3D(Basis(), Vector3.UP * (height + tall * 0.5 - 0.05)), DropPod.SCORCH)
	var run := Vector2(low - high, tall).length()
	var slope := atan2(tall, low - high)
	for i in PANELS:
		if i in ROOF_LOST:
			continue
		var turn := Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / PANELS), Vector3.ZERO)
		# Each plate steps in toward the top, as three overlapping sheets.
		for part in 3:
			var share := (part + 0.5) / 3.0
			var wide := 2.0 * lerpf(low, high, share - 0.5 / 3.0) * sin(PI / PANELS)
			hull.add(_box(Vector3(wide, 0.035, run / 3.0 + 0.01)), turn * Transform3D(Basis(Vector3.RIGHT, slope),
				Vector3(0.0, height + tall * share, lerpf(low, high, share))), DropPod.GREY if i % 3 == 0 else DropPod.SHELL_WHITE)
	var collar := CylinderMesh.new()
	collar.top_radius = high * 0.9
	collar.bottom_radius = high
	collar.height = 0.12
	hull.add(collar, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.UP * (height + tall + 0.02)), DropPod.TRIM_ORANGE)


# A crumpled sheet of the shell, `size` metres long: a flat part with a bent-up lip and a rib along its back.
func _add_sheet(hull: HullBuilder, lie: Transform3D, size: float, color: Color) -> void:
	hull.add(_box(Vector3(size, 0.03, size * 0.7)), lie * Transform3D(Basis(Vector3.BACK, 0.16), Vector3(0.0, size * 0.09, 0.0)), color)
	hull.add(_box(Vector3(size * 0.45, 0.03, size * 0.66)), lie * Transform3D(Basis(Vector3.BACK, 0.85),
		Vector3(size * 0.62, size * 0.32, 0.0)), color)
	hull.add(_box(Vector3(size * 0.9, 0.05, 0.05)), lie * Transform3D(Basis(Vector3.BACK, 0.16), Vector3(0.0, size * 0.09 + 0.03, size * 0.2)),
		DropPod.GREY)


func _add_soot(mesh: Mesh, material: Material, parent: Node3D) -> void:
	var soot := MeshInstance3D.new()
	soot.mesh = mesh
	soot.material_override = material
	soot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(soot)


## Ground height at local point (x, z) relative to the wreck's origin.
func _ground_y(terrain: Terrain, x: float, z: float) -> float:
	var at := transform * Vector3(x, 0.0, z)
	return terrain.height_at(at.x, at.z) - position.y


# A disc `reach` metres across from its middle, draped over the terrain: rings of vertices each set on the ground.
func _scorch_mesh(terrain: Terrain, reach: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in SCORCH_RINGS + 1:
		for spoke in SCORCH_SPOKES + 1:
			var out := reach * ring / SCORCH_RINGS
			var a := TAU * spoke / SCORCH_SPOKES
			var x := out * cos(a)
			var z := out * sin(a)
			tool.set_color(Color.WHITE)
			tool.add_vertex(Vector3(x, _ground_y(terrain, x, z) + SCORCH_LIFT, z))
	_weave(tool, 0, SCORCH_RINGS, SCORCH_SPOKES + 1)
	tool.generate_normals()
	return tool.commit()


# Soot licking up the shell: a patch bent round it for each streak, each with its own stretch of noise.
func _streak_mesh(height: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := _radius + PANEL_THICKNESS * 0.5 + 0.03
	for k in STREAKS.size():
		var streak := STREAKS[k]
		for row in STREAK_STEPS + 1:
			for column in STREAK_STEPS + 1:
				var u := 2.0 * column / STREAK_STEPS - 1.0
				var v := 2.0 * row / STREAK_STEPS - 1.0
				var a := deg_to_rad(streak[0]) + u * float(streak[2]) * 0.5 / out
				tool.set_color(Color.WHITE)
				tool.set_uv(Vector2(u, v))
				tool.set_uv2(Vector2(u * float(streak[2]) * 0.5 + k * 3.7, v * float(streak[3]) * 0.5))
				tool.set_normal(Vector3(sin(a), 0.0, cos(a)))
				tool.add_vertex(Vector3(sin(a) * out, clampf(float(streak[1]) * height + v * float(streak[3]) * 0.5, 0.0, height), cos(a) * out))
		_weave(tool, k * (STREAK_STEPS + 1) * (STREAK_STEPS + 1), STREAK_STEPS, STREAK_STEPS + 1)
	return tool.commit()


# Joins `rows` strips between rows of `across` vertices each, starting at vertex `first`.
func _weave(tool: SurfaceTool, first: int, rows: int, across: int) -> void:
	for row in rows:
		for column in across - 1:
			var a := first + row * across + column
			for corner: int in [a, a + across, a + 1, a + 1, a + across, a + across + 1]:
				tool.add_index(corner)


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
