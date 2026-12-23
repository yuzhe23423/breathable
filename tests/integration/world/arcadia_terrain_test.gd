extends GdUnitTestSuite
## Home (Arcadia Planitia) ground from the real tuning: the crater rim is an oval like Arcadia's old degraded craters,
## not a circle round the pod, and the ground carries shallow scalloped pits, but none on the pad, in the ice basin or
## on the mesa; like the real ones each pit is lopsided, steep on its south edge and gentle on its north, and they
## crowd the plains, their floors knobbly with hummocks, yet every one can be walked out of; large raised polygon cells parted by troughs cover the ground; the pod's building ground carries
## neither. Values come from design/gdd/mars-travel.md (rule 1, Site looks).

const TUNING_PATH := "res://src/data/tuning.json"
const DIRECTIONS := 72
const SAMPLE_STEP := 4.0
const SAMPLE_HALF := 300.0
const EDGE_STEP := 1.0
const EDGE_PROBE := 0.5
const EDGE_MIN := 0.02
const LOPSIDED := 1.4
## Scalloped ground: at least this share of the plains round the pod (`PLAINS_FROM`..`SAMPLE_HALF` m out) lies in a
## pit at least `PIT_DEEP` m deep.
const CROWDED := 0.15
const PIT_DEEP := 0.3
const PLAINS_FROM := 70.0
## A trough: ground standing under `TROUGH_LOW` of the cells' height; a cell top: over `CELL_TOP` of it.
const TROUGH_LOW := 0.2
const CELL_TOP := 0.9
const CELL_STEP := 1.0
## The cells are tens of metres across: trough crossings along a line come this far apart on average.
const CELL_MIN := 25.0
const CELL_MAX := 120.0
## Walking out of a pit: from points at least `PIT_FLOOR` of the pit depth down, `PIT_GRID` m apart, the player
## tries `WAYS` directions in 1 m steps, up to `WALK_OUT` m.
const PIT_FLOOR := 0.7
const PIT_GRID := 8.0
const WAYS := 16
const WALK_OUT := 80
## Hummocky pit floors: points deeper than `KNOB_FLOOR` of the pit depth standing `KNOB_RISE` m above all four
## neighbours `KNOB_STEP` m away; at least `KNOBS` of them across the plains.
const KNOB_FLOOR := 0.75
const KNOB_RISE := 0.1
const KNOB_STEP := 2.0
const KNOBS := 40
## The mesa: its deposits lie within `MESA_TOP` m of its middle; nobody climbs a wall steeper than `CLIMB` metres per
## metre, and its ramp is walked in steps of `RAMP_STEP` m.
const MESA_TOP := 9.0
const MESA_FLAT := 2.5
const CLIMB := 1.7
const RAMP_CLIMB := 0.8
const RAMP_STEP := 0.5
## How far (metres) the mesh may be off when it says how low a spot lies.
const LOW_ERROR := 0.01

var _tuning: Dictionary


func before_test() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func _world() -> Dictionary:
	return _tuning["world"]


## How far the rim crest stands from the pod in direction `angle`: the first point outward past the rim's start
## that `inside_rim` no longer holds.
func _crest(ground: Terrain, angle: float) -> float:
	var r := float(_world()["rim_start"]) * 0.5
	while ground.inside_rim(Vector2.from_angle(angle) * r):
		r += 0.5
	return r


func test_rim_is_an_oval_not_a_circle() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var rim := float(_world()["rim_end"])
	var along := deg_to_rad(float(_world()["rim_shape"]["axis_deg"]))

	# Act: the crest along the oval's long axis and across it, averaged over both ends.
	var long := (_crest(ground, along) + _crest(ground, along + PI)) * 0.5
	var short := (_crest(ground, along + PI / 2.0) + _crest(ground, along - PI / 2.0)) * 0.5

	# Assert: the long axis reaches further by most of twice the elongation.
	assert_float(long - short).is_greater(rim * float(_world()["rim_shape"]["elongation"]))


func test_scalloped_pits_sink_some_ground_but_not_the_pad_basin_or_mesa() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var basin: Dictionary = _world()["basin"]
	var mesa: Dictionary = _world()["mesa"]
	var pitted := 0

	# Act
	var x := -SAMPLE_HALF
	while x <= SAMPLE_HALF:
		var z := -SAMPLE_HALF
		while z <= SAMPLE_HALF:
			if ground._scallop_at(x, z) > 0.1:
				pitted += 1
			z += SAMPLE_STEP
		x += SAMPLE_STEP

	# Assert
	assert_int(pitted).is_greater(0)
	assert_float(ground._scallop_at(float(basin["x"]), float(basin["z"]))).is_equal(0.0)
	assert_float(ground._scallop_at(float(mesa["x"]), float(mesa["z"]))).is_equal(0.0)
	assert_float(ground.height_at(0.0, 0.0)).is_equal_approx(0.0, 0.001)


func test_scalloped_pits_drop_steeply_on_their_south_edge_and_slope_in_gently_from_the_north() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var south := Vector2.ZERO
	var north := Vector2.ZERO

	# Act: on every pit edge, how fast the pit deepens per metre walking north into it (its south edge) or walking
	# south into it (its north edge), summed with a count so each side's average can be taken.
	var x := -SAMPLE_HALF
	while x <= SAMPLE_HALF:
		var z := -SAMPLE_HALF
		while z <= SAMPLE_HALF:
			var rise := (ground._scallop_at(x, z - EDGE_PROBE) - ground._scallop_at(x, z + EDGE_PROBE)) / (2.0 * EDGE_PROBE)
			if rise > EDGE_MIN:
				south += Vector2(rise, 1.0)
			elif rise < -EDGE_MIN:
				north += Vector2(-rise, 1.0)
			z += EDGE_STEP
		x += SAMPLE_STEP

	# Assert: a pit's edges average steeper on the south than the north (a symmetric pit averages the same).
	assert_float(south.x / south.y).is_greater(LOPSIDED * north.x / north.y)


func test_scalloped_pits_crowd_the_plains_but_leave_the_pods_building_ground_bare() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var clear := float(_world()["scallops"]["clear_radius"])
	var plains := 0
	var pitted := 0
	var near_pod := 0.0

	# Act
	var x := -SAMPLE_HALF
	while x <= SAMPLE_HALF:
		var z := -SAMPLE_HALF
		while z <= SAMPLE_HALF:
			var r := Vector2(x, z).length()
			if r >= PLAINS_FROM and r <= SAMPLE_HALF:
				plains += 1
				if ground._scallop_at(x, z) > PIT_DEEP:
					pitted += 1
			elif r < clear:
				near_pod = maxf(near_pod, ground._scallop_at(x, z) + ground._polygon_relief(x, z))
			z += SAMPLE_STEP
		x += SAMPLE_STEP

	# Assert
	assert_float(float(pitted) / plains).is_greater(CROWDED)
	assert_float(near_pod).is_equal(0.0)


func test_large_raised_polygon_cells_are_parted_by_troughs_tens_of_metres_apart() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var height := float(_world()["polygons"]["cell_height"])
	var crossings := 0
	var tops := 0
	var samples := 0

	# Act: walk east-west lines across the plains north and south of the pod, counting each time the ground drops
	# into a trough from a cell top.
	for z: float in [-SAMPLE_HALF * 0.6, SAMPLE_HALF * 0.6]:
		var on_top := false
		var x := -SAMPLE_HALF
		while x <= SAMPLE_HALF:
			var relief := ground._polygon_relief(x, z)
			samples += 1
			if relief > CELL_TOP * height:
				tops += 1
				on_top = true
			elif relief < TROUGH_LOW * height and on_top:
				crossings += 1
				on_top = false
			x += CELL_STEP

	# Assert: most ground is raised cell top, and the troughs come tens of metres apart.
	var spacing := samples * CELL_STEP / maxi(crossings, 1)
	assert_float(float(tops) / samples).is_greater(0.5)
	assert_float(spacing).is_between(CELL_MIN, CELL_MAX)


func test_every_scalloped_pit_can_be_walked_out_of() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var player: Dictionary = _tuning["player"]
	var climb := float(player["step_height"]) / float(player["step_probe"])
	var deep := PIT_FLOOR * float(_world()["scallops"]["depth"])
	var trapped: Array[Vector2] = []

	# Act: from each point deep in a pit, look for a direction whose every 1 m step rises no more than the player
	# can climb, until the pit is left behind.
	var x := -SAMPLE_HALF
	while x <= SAMPLE_HALF:
		var z := -SAMPLE_HALF
		while z <= SAMPLE_HALF:
			if ground._scallop_at(x, z) > deep and not _walks_out(ground, Vector2(x, z), climb):
				trapped.append(Vector2(x, z))
			z += PIT_GRID
		x += PIT_GRID

	# Assert
	assert_array(trapped).is_empty()


## True when some direction from `from` climbs out of its pit in 1 m steps none of which rises more than `climb`.
func _walks_out(ground: Terrain, from: Vector2, climb: float) -> bool:
	for k in WAYS:
		var dir := Vector2.from_angle(TAU * k / WAYS)
		var at := from
		var ok := true
		for step in WALK_OUT:
			var next := at + dir
			if ground.height_at(next.x, next.y) - ground.height_at(at.x, at.y) > climb:
				ok = false
				break
			at = next
			if ground._scallop_at(at.x, at.y) < PIT_DEEP * 0.1:
				break
		if ok:
			return true
	return false


func test_scalloped_pit_floors_are_hummocky() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var floor := KNOB_FLOOR * float(_world()["scallops"]["depth"])
	var knobs := 0

	# Act: a knob is a floor point the pit sinks less at than at each of its four neighbours.
	var x := -SAMPLE_HALF
	while x <= SAMPLE_HALF:
		var z := -SAMPLE_HALF
		while z <= SAMPLE_HALF:
			var sink := ground._scallop_at(x, z)
			if sink > floor:
				var around: Array[float] = [ground._scallop_at(x + KNOB_STEP, z), ground._scallop_at(x - KNOB_STEP, z),
					ground._scallop_at(x, z + KNOB_STEP), ground._scallop_at(x, z - KNOB_STEP)]
				if around.min() - sink > KNOB_RISE:
					knobs += 1
			z += CELL_STEP
		x += SAMPLE_STEP

	# Assert
	assert_int(knobs).is_greater_equal(KNOBS)


func test_the_mesas_ramp_leads_to_its_flat_top() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var mesa: Dictionary = _world()["mesa"]
	var at := Vector2(mesa["x"], mesa["z"])

	# Act / Assert: no step on the way up.
	var out := float(mesa["radius"]) + float(mesa["ramp_length"])
	var from := ground.height_at(at.x, at.y + out)
	while out > 0.0:
		out -= RAMP_STEP
		var to := ground.height_at(at.x, at.y + out)
		assert_float(absf(to - from) / RAMP_STEP).is_less(RAMP_CLIMB)
		from = to
	for way in WAYS:
		var p := at + Vector2.from_angle(TAU * way / WAYS) * MESA_TOP
		assert_float(ground.height_at(p.x, p.y)).is_between(from - MESA_FLAT, from + MESA_FLAT)


func test_the_mesas_wall_cannot_be_climbed_beside_the_ramp() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var mesa: Dictionary = _world()["mesa"]
	var at := Vector2(mesa["x"], mesa["z"])
	var reach := float(mesa["radius"]) + float(mesa["ragged"]) + float(mesa["rubble_reach"])

	# Act / Assert: the north half, away from the ramp.
	for way in WAYS + 1:
		var out := Vector2.from_angle(-PI * way / WAYS)
		var steepest := 0.0
		var r := MESA_TOP
		while r < reach:
			var p := at + out * r
			var q := at + out * (r + RAMP_STEP)
			steepest = maxf(steepest, (ground.height_at(p.x, p.y) - ground.height_at(q.x, q.y)) / RAMP_STEP)
			r += RAMP_STEP
		assert_float(steepest).is_greater(CLIMB)


func test_a_spot_under_all_its_sides_is_low_but_the_foot_of_a_wall_is_not() -> void:
	assert_float(Terrain.lowness(0.0, 0.6, 0.6, 0.6, 0.6)).is_equal_approx(0.6 / Terrain.LOW_SPAN, 0.001)
	assert_float(Terrain.lowness(0.0, 9.0, 9.0, 0.0, 0.0)).is_equal_approx(Terrain.LOW_SIDE * 0.5 / Terrain.LOW_SPAN, 0.001)
	assert_float(Terrain.lowness(1.0, 0.0, 0.0, 0.0, 0.0)).is_equal(0.0)


func test_the_ground_mesh_says_how_low_each_spot_lies() -> void:
	# Arrange
	var ground := Terrain.new(_world())
	var pieces := ground.mesh_pieces()
	var piece: Dictionary = {}
	for one in pieces:
		if (one["rect"] as Rect2).has_point(Vector2(30.0, 30.0)):
			piece = one
	ground._mark_fine_tiles()
	var made := Terrain.GroundPiece.new()

	# Act
	ground._build_piece(piece, made)

	# Assert
	var verts: PackedVector3Array = made.ground[Mesh.ARRAY_VERTEX]
	var extras: PackedByteArray = made.ground[Mesh.ARRAY_CUSTOM3]
	var inside := (piece["rect"] as Rect2).grow(-0.01)
	var reach := roundf(float(_world()["surface"]["relief_reach"]) / float(piece["cell"])) * float(piece["cell"])
	var lowest := 0.0
	for k in range(0, verts.size(), 7):
		var p := verts[k]
		if not inside.has_point(Vector2(p.x, p.z)):
			continue
		var low := Terrain.lowness(p.y, ground.height_at(p.x - reach, p.z - reach), ground.height_at(p.x + reach, p.z - reach),
			ground.height_at(p.x - reach, p.z + reach), ground.height_at(p.x + reach, p.z + reach))
		assert_float(extras[k * 4 + 2] / 255.0).is_equal_approx(low, LOW_ERROR)
		lowest = maxf(lowest, low)
	assert_float(lowest).is_greater(0.2)
