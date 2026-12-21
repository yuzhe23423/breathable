extends GdUnitTestSuite
## Where a site's own ground meets real Mars: its colour fades along a ragged edge instead of a circle (its heights keep
## the round fade, so the walk in is no steeper), the site's walkable core stays whole, and toward the core's edge the site's colours take the tone of the real ground round it, so from above
## a site reads as a patch of the planet rather than a disc of another colour.
## Values come from docs/architecture/adr-0002-spherical-world.md (decision 3, amended 2026-12-17) and the 2026-12-17
## request to match the real planet view.

const TUNING_PATH := "res://src/data/tuning.json"
const BEARINGS := 72
## Grid step (metres) for averaging the site's own colour over its core.
const CORE_STEP := 40.0
## Bearings sampled for the real ground's colour on the ring past the fade.
const RING_SAMPLES := 36
## How much the fade's weight must vary round a ring halfway through it for the edge to read as ragged.
const MIN_RAGGED_SPREAD := 0.2

var _tuning: Dictionary
var _cfg: Dictionary


func before() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	_cfg = _tuning["planet"]


func _home() -> Vector2:
	for site: Dictionary in _tuning["travel"]["sites"]:
		if site["id"] == _tuning["travel"]["home_site"]:
			return Vector2(float(site["lat"]), float(site["lon"]))
	return Vector2.ZERO


## Home's ground on the planet without the rest of the game: its terrain, frame, core and the planet ground.
func _home_ground() -> Dictionary:
	var terrain := Terrain.new(_tuning["world"])
	terrain.edge_rise = false
	var ground := PlanetGround.from_config(_cfg)
	var home := _home()
	var lift := ground.real_height(PlanetFrame.dir(home.x, home.y)) - terrain.height_at(0.0, 0.0)
	var frame := SiteFrame.on_sphere(home.x, home.y, float(_cfg["radius"]), lift)
	var core := terrain.play_radius()
	ground.add_site(frame, terrain, core, float(_cfg["blend"]), int(_cfg["home_extra_levels"]))
	return {"terrain": terrain, "ground": ground, "frame": frame, "core": core}


func _dir_at(frame: SiteFrame, distance: float, bearing: float) -> Vector3:
	return frame.to_world(Vector3(sin(bearing) * distance, 0.0, -cos(bearing) * distance)).normalized()


func _gap(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func test_a_sites_colour_fades_into_the_real_ground_along_a_ragged_edge() -> void:
	# Arrange
	var home := _home_ground()
	var ground: PlanetGround = home["ground"]
	var halfway: float = home["core"] + float(_cfg["blend"]) * 0.5
	var lowest := 1.0
	var highest := 0.0
	# Act
	for i in BEARINGS:
		var site := ground.site_at(_dir_at(home["frame"], halfway, TAU * i / BEARINGS))
		var weight := 0.0 if site.is_empty() else float(site["color_weight"])
		lowest = minf(lowest, weight)
		highest = maxf(highest, weight)
	# Assert
	assert_float(highest - lowest).is_greater(MIN_RAGGED_SPREAD)


func test_the_whole_walkable_core_stays_the_sites_own_ground_and_colour() -> void:
	# Arrange
	var home := _home_ground()
	var ground: PlanetGround = home["ground"]
	var inside: float = home["core"] - 1.0
	var least := 1.0
	# Act
	for i in BEARINGS:
		var site := ground.site_at(_dir_at(home["frame"], inside, TAU * i / BEARINGS))
		least = minf(least, minf(float(site["weight"]), float(site["color_weight"])))
	# Assert
	assert_float(least).is_equal(1.0)


func test_a_sites_heights_keep_the_round_fade() -> void:
	# Arrange
	var home := _home_ground()
	var ground: PlanetGround = home["ground"]
	var halfway: float = home["core"] + float(_cfg["blend"]) * 0.5
	var first := float(ground.site_at(_dir_at(home["frame"], halfway, 0.0))["weight"])
	var spread := 0.0
	# Act
	for i in BEARINGS:
		var weight := float(ground.site_at(_dir_at(home["frame"], halfway, TAU * i / BEARINGS))["weight"])
		spread = maxf(spread, absf(weight - first))
	# Assert
	assert_float(spread).is_less(0.001)


func test_at_the_landing_a_sites_colours_keep_their_own_tone() -> void:
	# Arrange
	var home := _home_ground()
	var ground: PlanetGround = home["ground"]
	# Act
	var tone: Color = ground.site_at(_dir_at(home["frame"], 0.0, 0.0))["tone"]
	# Assert
	assert_bool(tone.is_equal_approx(Color.WHITE)).is_true()


func test_toward_the_core_edge_a_sites_colours_take_the_real_grounds_tone() -> void:
	# Arrange
	var home := _home_ground()
	var ground: PlanetGround = home["ground"]
	var terrain: Terrain = home["terrain"]
	var core: float = home["core"]
	var own := Color(0.0, 0.0, 0.0, 0.0)
	var count := 0
	var x := -core
	while x <= core:
		var z := -core
		while z <= core:
			if Vector2(x, z).length() <= core:
				own += terrain.face_look(Vector3(x, terrain.height_at(x, z), z), 1.0, 0.0)[0]
				count += 1
			z += CORE_STEP
		x += CORE_STEP
	own /= count
	var real := Color(0.0, 0.0, 0.0, 0.0)
	for i in RING_SAMPLES:
		real += ground.color_at(_dir_at(home["frame"], core + float(_cfg["blend"]), TAU * i / RING_SAMPLES))
	real /= RING_SAMPLES
	# Act
	var tone: Color = ground.site_at(_dir_at(home["frame"], core - 1.0, 0.0))["tone"]
	# Assert
	assert_float(_gap(own * tone, real)).is_less(_gap(own, real) * (1.0 - float(_cfg["site_color_match"])) + 0.02)
