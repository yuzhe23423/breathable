extends GdUnitTestSuite
## The four preset sites' ground, built from the real tuning and the seed the game builds it with, has the shape of
## the real place (design/gdd/mars-travel.md
## Site Looks): each landform lies to one side of the landing instead of ringing it, the polar trough's equator-facing
## wall is the steep one and shows dozens of thin layers while its gentle wall's foot is no ruled line, Jezero's delta front has a walkable ravine and winds, the Valles landslide fans out, the
## Valles wall's benches wander instead of running parallel to its foot, the Olympus wall is one sharp cliff with troughs on the plateau above, Kodiak is flat-topped with a bare cliff toward the
## landing and debris behind, the delta top is carved by the wind into ridges, Jezero's boulders keep off the landing and steep ground, small craters pit the floors,
## the play edge is no perfect circle and the far backdrop reaches out past the walkable tiles.

const TUNING_PATH := "res://src/data/tuning.json"
const SITES: Array[String] = ["polar", "olympus", "valles", "jezero"]
const ROCK_SEED := 7
const PROBE_RADIUS := 250.0
const DIRECTIONS := 8
const NOT_A_RING := 10.0
const EDGE_DIRECTIONS := 16
const FAR := 380.0
const CRATERED: Array[String] = ["olympus", "valles", "jezero"]
## The floor patch searched for craters: open floor south-east of the landing, clear of every landform.
const FLOOR_FROM := Vector2(0.0, 110.0)
const FLOOR_TO := Vector2(250.0, 300.0)
const FLOOR_STEP := 2.0
const BOWL_RADIUS := 8.0
const BOWL_DEPTH := 0.4
const FRONT_REACH := 1500.0
const FRONT_STEP := 100.0
const FRONT_SCAN_FROM := -60.0
const FRONT_CLEAR_STEP := 10.0
## The Valles wall's benches: how far up it (as fractions of its height) the run from its foot is measured, every
## `BENCH_STEP` m along it out to `BENCH_REACH`, and the least spread (m) of that run along the wall.
const BENCH_LOW := 0.1
const BENCH_HIGH := 0.6
const BENCH_STEP := 20.0
const BENCH_REACH := 1500.0
const BENCH_SPREAD := 20.0
## The polar trough's equator-facing wall shows at least `POLAR_LAYERS` light-dark layer pairs from foot to top, read
## every `LAYER_STEP` m up it; its gentle pole-facing wall's foot wanders at least `GENTLE_WANDER` m north and south.
const POLAR_LAYERS := 30
const LAYER_STEP := 0.5
const GENTLE_WANDER := 40.0
## The Olympus scarp's foot, found every `SCARP_STEP` m along x across the play area, never jumps more than
## `SCARP_JUMP` m from one to the next (deep scallop cusps and gully slots would).
const SCARP_STEP := 5.0
const SCARP_JUMP := 12.0
## Across the wind on the Jezero delta top, from `YARDANG_FROM` m west of the landing for `YARDANG_RUN` m: at least
## `YARDANGS` ridges standing `YARDANG_RISE` m over the ground `YARDANG_SIDE` m to either side.
const YARDANG_FROM := 600.0
const YARDANG_RUN := 400.0
const YARDANG_SIDE := 10.0
const YARDANG_RISE := 1.0
const YARDANGS := 8
const SLIDE_ROWS_FROM := -150.0
const SLIDE_ROWS_TO := 150.0
const SLIDE_ROW_STEP := 10.0
const SLIDE_WALL := 60.0
## The Olympus wall rises faster than this per metre somewhere (a stepped wall of ledges never does).
const SHARP_CLIFF := 2.5
const CLIFF_STEP := 2.0
const PLATEAU_MARGIN := 10.0
const PLATEAU_LINES := 9
const PLATEAU_FAN := 0.05
## The butte's top, out to this fraction of its smaller radius, varies by less than `FLAT_TOP` of its height.
const BUTTE_CORE := 0.4
const FLAT_TOP := 0.08
## Ground `PAST_OUTLINE` m beyond the butte's outline: back near the floor (below `BARE_FLOOR` of its height) on the
## cliff side, still heaped with debris (above `APRON_HEAP` of its height) behind.
const PAST_OUTLINE := 15.0
const BARE_FLOOR := 0.1
const APRON_HEAP := 0.25

var _tuning: Dictionary


func before_test() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func _cfg(site: String) -> Dictionary:
	return _tuning["travel"]["presets"][site]["terrain"]


func _ground(site: String) -> SiteTerrain:
	return SiteTerrain.new(_tuning["world"], _cfg(site), Vector2.ZERO, _seed(site))


## The noise seed the game builds `site`'s ground with.
func _seed(site: String) -> int:
	return SiteWorld.terrain_seed(int(_tuning["travel"]["presets"][site]["seed"]))


## The steepest rise per metre between samples `step` m apart along the line from `a` to `b`.
func _steepest(ground: SiteTerrain, a: Vector2, b: Vector2, step: float) -> float:
	var worst := 0.0
	var count := ceili(a.distance_to(b) / step)
	for i in count:
		var p := a.lerp(b, float(i) / count)
		var q := a.lerp(b, float(i + 1) / count)
		worst = maxf(worst, absf(ground.height_at(q.x, q.y) - ground.height_at(p.x, p.y)) / p.distance_to(q))
	return worst


func test_every_site_landform_lies_to_one_side_not_in_a_ring() -> void:
	for site in SITES:
		# Arrange
		var ground := _ground(site)
		var heights: Array[float] = []

		# Act: the ground the same distance from the landing in every direction.
		for i in DIRECTIONS:
			var p := Vector2.from_angle(TAU * i / DIRECTIONS) * PROBE_RADIUS
			heights.append(ground.height_at(p.x, p.y))

		# Assert: a ring round the landing would stand at one height all the way round.
		assert_float(heights.max() - heights.min()).override_failure_message(site).is_greater(NOT_A_RING)


func test_every_site_keeps_its_landing_flat() -> void:
	for site in SITES:
		var ground := _ground(site)
		var flat := float(_cfg(site)["landing_flat"])

		for i in DIRECTIONS:
			var p := Vector2.from_angle(TAU * i / DIRECTIONS) * flat * 0.9
			assert_float(ground.height_at(p.x, p.y)).override_failure_message(site).is_equal_approx(0.0, 0.001)


func test_every_site_play_edge_is_no_perfect_circle() -> void:
	for site in SITES:
		# Arrange
		var ground := _ground(site)
		var limits: Array[float] = []

		# Act: clamp a point far outside in each direction.
		for i in EDGE_DIRECTIONS:
			limits.append(ground.clamp_to_play_area(Vector2.from_angle(TAU * i / EDGE_DIRECTIONS) * 10000.0).length())

		# Assert
		assert_float(limits.max() - limits.min()).override_failure_message(site) \
			.is_greater(float(_cfg(site)["edge_wobble"]) * 0.3)


func test_every_site_backdrop_reaches_past_the_tiles() -> void:
	for site in SITES:
		# Arrange
		var cfg := _cfg(site)
		var rings := int(cfg["backdrop_rings"])
		var per := int(cfg["backdrop_per_side"])

		# Act
		var arrays := _ground(site).backdrop_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]

		# Assert: every ring's corners once, two triangles per cell between them, and the outermost ring at the reach.
		assert_int(verts.size()).is_equal((rings + 1) * per * 4)
		assert_int(index.size()).is_equal(rings * per * 4 * 6)
		var widest := 0.0
		for v in verts:
			widest = maxf(widest, maxf(absf(v.x), absf(v.z)))
		assert_float(widest).is_equal_approx(float(cfg["backdrop_reach"]), 0.01)


func test_every_site_backdrop_faces_up_and_stays_below_the_tiles_at_their_edge() -> void:
	for site in SITES:
		# Arrange
		var ground := _ground(site)
		var per := int(_cfg(site)["backdrop_per_side"])

		# Act
		var arrays := ground.backdrop_arrays()

		# Assert
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			assert_float(normal.y).is_greater(0.0)
		for v in per * 4:
			assert_float(verts[v].y).is_less(ground.height_at(verts[v].x, verts[v].z))


func test_polar_steep_wall_rises_north_of_the_trough_floor_only() -> void:
	# Arrange
	var cfg := _cfg("polar")
	var ground := _ground("polar")
	var plain_z := -float(cfg["edge_z"]) - float(cfg["steep_run"]) - 10.0

	# Act
	var north := ground.height_at(0.0, plain_z)
	var south := ground.height_at(0.0, float(cfg["trough_floor"]) * 0.5)

	# Assert
	assert_float(north).is_greater(float(cfg["trough_depth"]) * 0.8)
	assert_float(absf(south)).is_less(float(cfg["noise"]) * 3.0)


func test_polar_equator_facing_wall_is_the_steep_one_and_still_walkable() -> void:
	# Arrange
	var cfg := _cfg("polar")
	var ground := _ground("polar")
	var foot := -float(cfg["edge_z"])
	var floor_end := float(cfg["trough_floor"])
	var step := float(_tuning["player"]["step_probe"])

	# Act
	var steep := _steepest(ground, Vector2(0.0, foot + 10.0), Vector2(0.0, foot - float(cfg["steep_run"]) - 10.0), step)
	var gentle := _steepest(ground, Vector2(0.0, floor_end), Vector2(0.0, floor_end + float(cfg["gentle_run"])), step)

	# Assert
	assert_float(steep).is_greater(gentle * 2.0)
	assert_float(steep * step).is_less(float(_tuning["player"]["step_height"]))


func test_polar_steep_wall_shows_dozens_of_thin_layers() -> void:
	# Arrange
	var cfg := _cfg("polar")
	var ground := _ground("polar")
	var pairs := 0

	# Act: walk up the wall's face colour (as a steep face) from its foot to its top, counting dark-to-light turns.
	var y := 0.0
	var dark := false
	var mid := 0.0
	while y < float(cfg["trough_depth"]):
		var c: Color = ground._face_color(Vector3(0.0, y, -float(cfg["edge_z"])), 0.0, 0.0)[0]
		mid = c.get_luminance() if y == 0.0 else lerpf(mid, c.get_luminance(), 0.05)
		if c.get_luminance() < mid - 0.01:
			dark = true
		elif c.get_luminance() > mid + 0.01 and dark:
			pairs += 1
			dark = false
		y += LAYER_STEP

	# Assert
	assert_int(pairs).is_greater_equal(POLAR_LAYERS)


func test_polar_gentle_wall_foot_wanders_along_the_trough() -> void:
	# Arrange
	var ground := _ground("polar")
	var feet: Array[float] = []

	# Act
	var x := -BENCH_REACH
	while x <= BENCH_REACH:
		feet.append(ground._gentle_foot(x))
		x += BENCH_STEP

	# Assert
	assert_float(feet.max() - feet.min()).is_greater(GENTLE_WANDER)


func test_olympus_pit_wall_stands_north_and_the_floor_runs_south() -> void:
	var ground := _ground("olympus")

	assert_float(ground.height_at(0.0, -FAR)).is_greater(100.0)
	assert_float(ground.height_at(0.0, FAR)).is_less(20.0)


func test_valles_wall_stands_north_and_the_layered_mound_rises_from_the_floor() -> void:
	# Arrange
	var cfg := _cfg("valles")
	var ground := _ground("valles")

	# Act
	var wall := ground.height_at(0.0, -FAR)
	var mound := ground.height_at(float(cfg["mound_x"]), float(cfg["mound_z"]))
	var floor_h := ground.height_at(0.0, FAR * 0.4)

	# Assert
	assert_float(wall).is_greater(50.0)
	assert_float(mound).is_greater(float(cfg["mound_height"]) * 0.8)
	assert_float(absf(floor_h)).is_less(float(cfg["noise"]) * 3.0)


func test_jezero_delta_stands_west_over_the_crater_floor() -> void:
	var cfg := _cfg("jezero")
	var ground := _ground("jezero")

	assert_float(ground.height_at(-FAR * 0.8, 60.0)).is_greater(float(cfg["front_height"]) * 0.8)
	assert_float(absf(ground.height_at(FAR * 0.4, 60.0))).is_less(float(cfg["noise"]) * 3.0)


## Whether `p` lies more than `BOWL_DEPTH` m below the ground `BOWL_RADIUS` m away in every direction.
func _in_bowl(ground: SiteTerrain, p: Vector2) -> bool:
	var floor_h := ground.height_at(p.x, p.y) + BOWL_DEPTH
	for i in DIRECTIONS:
		var q := p + Vector2.from_angle(TAU * i / DIRECTIONS) * BOWL_RADIUS
		if ground.height_at(q.x, q.y) <= floor_h:
			return false
	return true


func test_cratered_sites_have_small_craters_pitting_the_floor() -> void:
	for site in CRATERED:
		# Arrange
		var ground := _ground(site)
		var pits := 0

		# Act: a bowl sits well below all the ground a few metres round it; the floor's broad noise can't do that.
		for z in range(FLOOR_FROM.y, FLOOR_TO.y, FLOOR_STEP):
			for x in range(FLOOR_FROM.x, FLOOR_TO.x, FLOOR_STEP):
				if _in_bowl(ground, Vector2(x, z)):
					pits += 1

		# Assert
		assert_int(pits).override_failure_message(site).is_greater(0)


func test_jezero_delta_front_winds_far_more_than_its_lobes_and_wobble() -> void:
	# Arrange
	var cfg := _cfg("jezero")
	var ground := _ground("jezero")
	var half := float(cfg["front_height"]) * 0.5
	var feet: Array[float] = []

	# Act: walking west from the floor, where the ground first climbs half way up the front.
	for z in range(-FRONT_REACH, FRONT_REACH + 1.0, FRONT_STEP):
		var x := FRONT_SCAN_FROM
		while ground.height_at(x, z) < half:
			x -= FLOOR_STEP
		feet.append(x)

	# Assert
	var straight := float(cfg["lobe_depth"]) + 2.0 * float(cfg["front_wobble"])
	assert_float(feet.max() - feet.min()).is_greater(straight + 0.25 * float(cfg["bend"]))


func test_jezero_delta_front_keeps_its_bends_clear_of_the_landing_and_butte() -> void:
	# Arrange
	var cfg := _cfg("jezero")
	var ground := _ground("jezero")
	var span := float(cfg["front_min_span"])
	var nearest := -INF

	# Act: the front's foot nearest the landing anywhere within `front_min_span` m north or south of it.
	var z := -span
	while z <= span:
		nearest = maxf(nearest, ground._front_foot(z))
		z += FRONT_CLEAR_STEP

	# Assert: the butte's west edge lies east of that line too.
	assert_float(nearest).is_less_equal(-float(cfg["front_min"]))
	assert_float(float(cfg["butte_x"]) - float(cfg["butte_rx"])).is_greater(-float(cfg["front_min"]))


func test_valles_wall_benches_wander_instead_of_running_parallel_to_its_foot() -> void:
	# Arrange
	var cfg := _cfg("valles")
	var ground := _ground("valles")
	var height := float(cfg["wall_height"])
	var runs: Array[float] = []

	# Act: along the wall, how far it runs from low on it to high on it.
	var x := -BENCH_REACH
	while x <= BENCH_REACH:
		runs.append(_north_of(ground, x, BENCH_LOW * height) - _north_of(ground, x, BENCH_HIGH * height))
		x += BENCH_STEP

	# Assert
	var mean := 0.0
	for r in runs:
		mean += r / runs.size()
	var spread := 0.0
	for r in runs:
		spread += (r - mean) * (r - mean) / runs.size()
	assert_float(sqrt(spread)).is_greater(BENCH_SPREAD)


## z where the ground due north of (x, 0) first climbs to `level`.
func _north_of(ground: SiteTerrain, x: float, level: float) -> float:
	var z := 0.0
	while ground.height_at(x, z) < level:
		z -= FLOOR_STEP
	return z


func test_valles_landslide_fans_out_far_wider_than_its_alcove() -> void:
	# Arrange
	var cfg := _cfg("valles")
	var ground := _ground("valles")
	var x0 := float(cfg["slide_x"])
	var thick := float(cfg["slide_height"]) * 0.5
	var widest := 0.0

	# Act: the run of slide (thick, but below the wall) either side of its axis, row by row.
	for z in range(SLIDE_ROWS_FROM, SLIDE_ROWS_TO, SLIDE_ROW_STEP):
		var h := ground.height_at(x0, z)
		if h < thick or h > SLIDE_WALL:
			continue
		var east := x0
		while ground.height_at(east, z) >= thick and ground.height_at(east, z) <= SLIDE_WALL:
			east += FLOOR_STEP
		var west := x0
		while ground.height_at(west, z) >= thick and ground.height_at(west, z) <= SLIDE_WALL:
			west -= FLOOR_STEP
		widest = maxf(widest, east - west)

	# Assert
	assert_float(widest).is_greater(2.0 * float(cfg["slide_width"]))


## How far the lowest notch in `heights` sits below the lower of the highest ground before it and after it (0 when
## the line only climbs or only falls).
func _deepest_notch(heights: Array[float]) -> float:
	var before: Array[float] = []
	var high := -INF
	for h in heights:
		high = maxf(high, h)
		before.append(high)
	var deepest := 0.0
	high = -INF
	for i in range(heights.size() - 1, -1, -1):
		high = maxf(high, heights[i])
		deepest = maxf(deepest, minf(before[i], high) - heights[i])
	return deepest


func test_olympus_wall_is_one_sharp_cliff_with_troughs_cut_into_the_plateau_above() -> void:
	# Arrange
	var cfg := _cfg("olympus")
	var ground := _ground("olympus")
	var foot := -float(cfg["wall_z"])
	var top := foot - float(cfg["wall_width"])
	var radius := float(cfg["pit_radius"])
	var centre := Vector2(0.0, radius - float(cfg["wall_z"]))
	var plateau_from := radius + float(cfg["wall_width"]) + PLATEAU_MARGIN
	var plateau_to := plateau_from + float(cfg["rim_graben_start"]) \
		+ float(cfg["rim_graben_count"]) * float(cfg["rim_graben_spacing"]) + PLATEAU_MARGIN
	var deepest_cut := 0.0

	# Act: the wall's steepest rise due north of the landing, and the deepest notch in the plateau (ground lower than
	# somewhere on both sides of it) along lines running straight out from the pit's centre across it.
	var cliff := _steepest(ground, Vector2(0.0, foot + PLATEAU_MARGIN), Vector2(0.0, top - PLATEAU_MARGIN), CLIFF_STEP)
	for i in PLATEAU_LINES:
		var dir := Vector2.from_angle(-PI / 2.0 + (i - PLATEAU_LINES * 0.5) * PLATEAU_FAN)
		var heights: Array[float] = []
		var r := plateau_from
		while r < plateau_to:
			var p := centre + dir * r
			heights.append(ground.height_at(p.x, p.y))
			r += CLIFF_STEP
		deepest_cut = maxf(deepest_cut, _deepest_notch(heights))

	# Assert
	assert_float(cliff).is_greater(SHARP_CLIFF)
	assert_float(deepest_cut).is_greater(float(cfg["rim_graben_depth"]) * 0.6)


## The butte's outline radius in direction `dir` (its ellipse, without the noise fraying it).
func _butte_radius(cfg: Dictionary, dir: Vector2) -> float:
	return 1.0 / Vector2(dir.x / float(cfg["butte_rx"]), dir.y / float(cfg["butte_rz"])).length()


func test_olympus_scarp_curves_smoothly_without_slots() -> void:
	# Arrange
	var cfg := _cfg("olympus")
	var ground := _ground("olympus")
	var half := float(cfg["play_radius"])
	var biggest := 0.0
	var last := NAN

	# Act: where the ground due north first climbs a tenth of the wall, every few metres along it.
	var x := -half
	while x <= half:
		var foot := _north_of(ground, x, 0.1 * float(cfg["wall_height"]))
		if not is_nan(last):
			biggest = maxf(biggest, absf(foot - last))
		last = foot
		x += SCARP_STEP

	# Assert
	assert_float(biggest).is_less(SCARP_JUMP)


func test_jezero_delta_top_is_carved_by_the_wind_into_ridges() -> void:
	# Arrange
	var cfg := _cfg("jezero")
	var ground := _ground("jezero")
	var along := Vector2.from_angle(deg_to_rad(float(cfg["yardang_deg"])))
	var across := along.orthogonal()
	var start := Vector2(-YARDANG_FROM, 0.0)
	var ridges := 0
	var on_ridge := false

	# Act: walk across the wind, counting each place the ground stands up above both sides.
	var t := 0.0
	while t < YARDANG_RUN:
		var p := start + across * t
		var sides := (ground.height_at(p.x - across.x * YARDANG_SIDE, p.y - across.y * YARDANG_SIDE)
			+ ground.height_at(p.x + across.x * YARDANG_SIDE, p.y + across.y * YARDANG_SIDE)) * 0.5
		var high := ground.height_at(p.x, p.y) - sides > YARDANG_RISE
		if high and not on_ridge:
			ridges += 1
		on_ridge = high
		t += 1.0

	# Assert
	assert_int(ridges).is_greater_equal(YARDANGS)


func test_jezero_butte_has_a_flat_top_a_bare_cliff_toward_the_landing_and_debris_behind() -> void:
	# Arrange
	var cfg := _cfg("jezero")
	var ground := _ground("jezero")
	var centre := Vector2(float(cfg["butte_x"]), float(cfg["butte_z"]))
	var face := Vector2.from_angle(deg_to_rad(float(cfg["butte_face_deg"])))
	var core := minf(float(cfg["butte_rx"]), float(cfg["butte_rz"])) * BUTTE_CORE
	var top: Array[float] = []

	# Act: the top round its middle, and the ground just past the outline on the cliff side and on the side behind.
	for i in DIRECTIONS:
		var p := centre + Vector2.from_angle(TAU * i / DIRECTIONS) * core
		top.append(ground.height_at(p.x, p.y))
	var front := centre + face * (_butte_radius(cfg, face) + PAST_OUTLINE)
	var back := centre - face * (_butte_radius(cfg, -face) + PAST_OUTLINE)
	var height := float(cfg["butte_height"])

	# Assert
	assert_float(top.max() - top.min()).is_less(height * FLAT_TOP)
	assert_float(top.min()).is_greater(height * 0.9)
	assert_float(ground.height_at(front.x, front.y)).is_less(height * BARE_FLOOR)
	assert_float(ground.height_at(back.x, back.y)).is_greater(height * APRON_HEAP)


func test_jezero_boulders_lie_off_the_landing_on_gentle_ground_the_same_every_time() -> void:
	# Arrange
	var cfg := _cfg("jezero")
	var rocks: Dictionary = cfg["boulders"]
	var ground := _ground("jezero")

	# Act
	var spots := ground.boulder_spots(ROCK_SEED)
	var again := _ground("jezero").boulder_spots(ROCK_SEED)

	# Assert
	assert_int(spots.size()).is_greater(int(rocks["count"]) / 2)
	assert_bool(spots == again).is_true()
	for s in spots:
		assert_float(Vector2(s.x, s.y).length()).is_greater_equal(float(cfg["landing_flat"]) + float(rocks["clear"]))
		assert_float(s.z).is_between(float(rocks["min_size"]), float(rocks["max_size"]))
		assert_float(ground._slope_at(Vector2(s.x, s.y))).is_less_equal(float(rocks["max_slope"]))


func test_sites_without_a_boulders_block_scatter_none() -> void:
	assert_int(_ground("polar").boulder_spots(ROCK_SEED).size()).is_equal(0)


func test_jezero_ravine_climbs_the_delta_front_where_the_cliff_cannot_be_walked() -> void:
	# Arrange
	var cfg := _cfg("jezero")
	var ground := _ground("jezero")
	var foot := -float(cfg["front_x"])
	var top := foot - float(cfg["ramp_run"]) - 60.0
	var cliff_z := float(cfg["ramp_z"]) + float(cfg["ramp_width"]) * 3.0
	var step := float(_tuning["player"]["step_probe"])
	var walkable := float(_tuning["player"]["step_height"]) / step

	# Act
	var ravine := _steepest(ground, Vector2(foot + 60.0, float(cfg["ramp_z"])), Vector2(top, float(cfg["ramp_z"])), step)
	var cliff := _steepest(ground, Vector2(foot + 60.0, cliff_z), Vector2(top, cliff_z), step)

	# Assert
	assert_float(ravine).is_less(walkable)
	assert_float(cliff).is_greater(walkable)
