extends GdUnitTestSuite
## The ground of a site that something stands on, where no loose stone may lie: the wreck, deposits, machines and base
## pieces, and only those near the area asked about.

const TUNING_PATH := "res://src/data/tuning.json"
const CLUES_PATH := "res://src/data/clues.json"
const FLAT_RADIUS := 400.0
const SITE_ID := "polar"
const WRECK_AT := Vector2(20.0, 10.0)
const DEPOSIT_AT := Vector2(-30.0, 14.0)
const MACHINE_AT := Vector2(4.0, -40.0)
const PIECE_AT := Vector2(-12.0, -21.0)
const EVERYWHERE := Rect2(-100.0, -100.0, 200.0, 200.0)

var _tuning: Dictionary


func before_test() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func _site() -> SiteWorld:
	var site: SiteWorld = auto_free(SiteWorld.new())
	site.terrain = FlatTerrain.new(_tuning["world"], FLAT_RADIUS)
	site.machines = Machines.new(_tuning["recipes"]["list"], float(_tuning["placement"]["grid"]))
	site.base = auto_free(BasePieces.new())
	return site


func _wreck(site: SiteWorld) -> Wreck:
	var shared: Dictionary = _tuning["travel"]["wrecks"]
	var cfg: Dictionary = _tuning["travel"]["presets"][SITE_ID]["wreck"]
	var texts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CLUES_PATH))
	var wreck: Wreck = auto_free(Wreck.new())
	wreck.setup(shared, cfg, texts[Wreck.clue_id_of(shared, cfg)], _tuning["items"][cfg["salvage"]]["label"], site.terrain)
	return wreck


## True when one of `claims` covers the ground `out` metres from `at` in every direction.
func _covers(claims: Array[Vector3], at: Vector2, out: float) -> bool:
	return claims.any(func(c: Vector3) -> bool: return at.distance_to(Vector2(c.x, c.y)) + out <= c.z)


func test_everything_that_stands_on_the_ground_claims_it() -> void:
	# Arrange
	var site := _site()
	var wreck := _wreck(site)
	site.add_child(wreck)
	wreck.position = Vector3(WRECK_AT.x, 0.0, WRECK_AT.y)
	var deposit: Deposit = auto_free(Deposit.new())
	# Its body joins it only in `setup`, which this deposit does not need.
	auto_free(deposit._body)
	site.add_child(deposit)
	deposit.position = Vector3(DEPOSIT_AT.x, 0.0, DEPOSIT_AT.y)
	site.machines.add("solar", MACHINE_AT.x, MACHINE_AT.y)
	site.base.list.append({"id": "floor", "x": PIECE_AT.x, "z": PIECE_AT.y})

	# Act
	var claims := site.claimed_ground(EVERYWHERE)

	# Assert
	assert_int(claims.size()).is_equal(4)
	assert_bool(_covers(claims, WRECK_AT, 2.0)).is_true()
	assert_bool(_covers(claims, DEPOSIT_AT, 1.0)).is_true()
	assert_bool(_covers(claims, MACHINE_AT, site.machines.size_of("solar") * 0.5)).is_true()
	assert_bool(_covers(claims, PIECE_AT, site.base.grid * 0.5)).is_true()


func test_only_what_is_near_the_area_is_counted() -> void:
	# Arrange
	var site := _site()
	site.machines.add("solar", MACHINE_AT.x, MACHINE_AT.y)
	var reach := site.machines.size_of("solar")

	# Act / Assert
	assert_array(site.claimed_ground(Rect2(MACHINE_AT + Vector2(reach, 0.0), Vector2.ONE))).is_empty()
	assert_array(site.claimed_ground(Rect2(MACHINE_AT, Vector2.ONE))).has_size(1)
