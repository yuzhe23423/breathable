extends GdUnitTestSuite
## Story 049: each travel site's earlier-unit wreck has a log plate that counts once in the clue system and one
## salvage item that is given once, refused (and kept) when the backpack is full.

const TUNING_PATH := "res://src/data/tuning.json"
const CLUES_PATH := "res://src/data/clues.json"
const SITE_ID := "polar"
const FLAT_RADIUS := 400.0
const FILLER := "rock"
const SITES: Array[String] = ["polar", "valles", "jezero", "olympus"]
const UNITS := {"polar": 3, "valles": 5, "jezero": 9, "olympus": 11}
## How far the ground under a wreck's footprint may rise and fall, and how far above the landing zone it may sit.
const MAX_GROUND_SPREAD := 1.5
const MAX_RISE := 12.0

var _tuning: Dictionary
var _texts: Dictionary


func before_test() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	_texts = JSON.parse_string(FileAccess.get_file_as_string(CLUES_PATH))


func _wreck(id: String = SITE_ID) -> Wreck:
	var shared: Dictionary = _tuning["travel"]["wrecks"]
	var cfg: Dictionary = _tuning["travel"]["presets"][id]["wreck"]
	var wreck: Wreck = auto_free(Wreck.new())
	wreck.setup(shared, cfg, _texts[Wreck.clue_id_of(shared, cfg)], _tuning["items"][cfg["salvage"]]["label"],
		FlatTerrain.new(_tuning["world"], FLAT_RADIUS))
	return wreck


func _clues(wreck: Wreck) -> Clues:
	var clues: Clues = auto_free(Clues.new())
	clues.add_ids([wreck.clue_id] as Array[String])
	wreck.plate_read.connect(clues.catch)
	return clues


func _backpack() -> Backpack:
	return Backpack.new(int(_tuning["backpack"]["slots"]), _tuning["backpack"]["stack_limits"])


func test_reading_plate_twice_counts_clue_once() -> void:
	var wreck := _wreck()
	var clues := _clues(wreck)
	var before := clues.caught_count()

	var first := wreck.use(_backpack())
	var second := wreck.read()

	assert_str(first).is_equal(_texts[wreck.clue_id])
	assert_str(second).is_equal(first)
	assert_bool(clues.caught.has(wreck.clue_id)).is_true()
	assert_int(clues.caught_count()).is_equal(before + 1)
	assert_int(clues.total()).is_equal(Clues.IDS.size() + 1)


func test_salvage_gives_item_once() -> void:
	var wreck := _wreck()
	var pack := _backpack()
	wreck.use(pack)

	wreck.use(pack)
	wreck.use(pack)
	wreck.salvage(pack)

	assert_bool(wreck.salvaged).is_true()
	assert_int(pack.count(wreck.salvage_item)).is_equal(wreck.salvage_count)
	assert_str(wreck.prompt()).contains("STRIPPED")


func test_full_backpack_refuses_salvage_and_keeps_it() -> void:
	var wreck := _wreck()
	var pack := _backpack()
	pack.add(FILLER, pack.slot_count() * pack.limit_of(FILLER))
	wreck.read()

	var message := wreck.use(pack)

	assert_bool(wreck.salvaged).is_false()
	assert_int(pack.count(wreck.salvage_item)).is_equal(0)
	assert_str(message).contains("FULL")
	pack.remove(FILLER, pack.limit_of(FILLER))
	wreck.use(pack)
	assert_bool(wreck.salvaged).is_true()
	assert_int(pack.count(wreck.salvage_item)).is_equal(wreck.salvage_count)


func test_every_site_has_wreck_with_known_clue() -> void:
	var presets: Dictionary = _tuning["travel"]["presets"]
	var shared: Dictionary = _tuning["travel"]["wrecks"]

	for id: String in SITES:
		var wreck := _wreck(id)
		assert_bool(presets.has(id)).is_true()
		assert_int(wreck.unit).is_equal(UNITS[id])
		assert_bool(_texts.has(wreck.clue_id)).is_true()
		assert_str(str(_texts[wreck.clue_id])).contains("PLACEHOLDER")
		assert_bool(_tuning["items"].has(wreck.salvage_item)).is_true()
		var landing := Vector2(presets[id]["landing"]["x"], presets[id]["landing"]["z"])
		var distance := landing.distance_to(wreck.ground_point())
		assert_float(distance).is_between(float(shared["min_distance"]), float(shared["max_distance"]))
	for id: String in presets:
		assert_bool(SITES.has(id)).is_true()


func test_every_site_wreck_sits_on_gentle_reachable_ground() -> void:
	var presets: Dictionary = _tuning["travel"]["presets"]
	var shared: Dictionary = _tuning["travel"]["wrecks"]

	for id: String in SITES:
		var preset: Dictionary = presets[id]
		var landing := Vector2(preset["landing"]["x"], preset["landing"]["z"])
		var rng := RandomNumberGenerator.new()
		rng.seed = int(preset["seed"])
		var terrain := SiteTerrain.new(_tuning["world"], preset["terrain"], landing, rng.randi())
		var at := Vector2(preset["wreck"]["x"], preset["wreck"]["z"])
		var low := INF
		var high := -INF
		for i in 8:
			var p := at + Vector2.from_angle(TAU * i / 8.0) * float(shared["scorch_radius"])
			var h := terrain.height_at(p.x, p.y)
			low = minf(low, h)
			high = maxf(high, h)
		assert_float(high - low).override_failure_message("%s ground spread %.2f" % [id, high - low]) \
			.is_less_equal(MAX_GROUND_SPREAD)
		assert_float(terrain.height_at(at.x, at.y) - terrain.height_at(landing.x, landing.y)) \
			.override_failure_message("%s wreck rise" % id).is_less_equal(MAX_RISE)
