extends GdUnitTestSuite
## Performance of the spherical Mars on the dev machine (story 061): runs the scripted tour (`-- --tour`, every site,
## a walk out of home, the open planet, 9 km up and the 12 s hop at 300 m) in its own windowed game with a built home
## base and vsync off, then reads its log. The tour averages at most 16.7 ms a frame, the tiles' bookkeeping stays
## under 5 ms in every frame of the hop, no tile is swapped in nearer than 300 m while walking and quitting leaks
## nothing. It measures real rendering, so it needs a display: it is skipped on CI (the `CI` environment variable),
## where no target hardware is set.
## Values come from story 061.

const MAX_AVG_MS := 16.7
const MAX_TILES_MS := 5.0
const MIN_POP_M := 300.0
## The built home base the tour runs with: a sealed 4 × 4 room, power, oxygen and a crate.
const BASE_ARGS: Array[String] = ["--room=20,20,4,4", "--place=solar:-30:30,battery:-38:30,pole:-20:40,o2gen:-10:50,crate:0:55",
	"--battery=10"]
const TOUR_LINE := "TOUR "

var _legs := {}
var _output := ""


func before() -> void:
	if OS.has_environment("CI"):
		return
	var args: Array[String] = ["--path", ProjectSettings.globalize_path("res://"), "--windowed", "--resolution",
		"1280x720", "--disable-vsync", "res://src/world/crater.tscn", "--", "--planet", "--evidence", "--time=0.4",
		"--tour"]
	args.append_array(BASE_ARGS)
	var out: Array = []
	OS.execute(OS.get_executable_path(), args, out, true)
	_output = "\n".join(out)
	for line in _output.split("\n"):
		if not line.begins_with(TOUR_LINE):
			continue
		var parts := line.trim_prefix(TOUR_LINE).split(" ")
		var leg := {}
		for part in parts.slice(1):
			leg[part.get_slice("=", 0)] = part.get_slice("=", 1).to_float()
		_legs[parts[0]] = leg


func test_the_tour_averages_at_most_16_7_ms_a_frame(do_skip := OS.has_environment("CI"),
		skip_reason := "needs the dev machine's display") -> void:
	# Arrange
	var frames := 0.0
	var total := 0.0
	# Act
	for leg: Dictionary in _legs.values():
		frames += leg["frames"]
		total += leg["frames"] * leg["avg_ms"]
	# Assert
	assert_bool(_output.contains("TOUR_DONE")).override_failure_message("the tour did not finish").is_true()
	assert_float(total / maxf(frames, 1.0)).is_less_equal(MAX_AVG_MS)


func test_the_tiles_bookkeeping_stays_under_5_ms_in_every_frame_of_the_hop(do_skip := OS.has_environment("CI"),
		skip_reason := "needs the dev machine's display") -> void:
	# Arrange
	var hop: Dictionary = _legs.get("hop_300m", {})
	# Act
	var worst: float = hop.get("tiles_max_ms", INF)
	# Assert
	assert_float(worst).is_less(MAX_TILES_MS)


func test_no_tile_is_swapped_in_nearer_than_300_m_while_walking(do_skip := OS.has_environment("CI"),
		skip_reason := "needs the dev machine's display") -> void:
	# Arrange
	var walk: Dictionary = _legs.get("home_walk", {})
	# Act
	var nearest: float = walk.get("pop_min_m", 0.0)
	# Assert
	assert_float(nearest).is_greater_equal(MIN_POP_M)


func test_quitting_after_the_tour_leaks_nothing(do_skip := OS.has_environment("CI"),
		skip_reason := "needs the dev machine's display") -> void:
	# Arrange
	var finished := _output.contains("TOUR_DONE")
	# Act
	var leaked := _output.contains("leaked")
	# Assert
	assert_bool(finished).is_true()
	assert_bool(leaked).override_failure_message("leaks at exit").is_false()
