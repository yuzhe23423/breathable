extends GdUnitTestSuite
## The planet's ground and biomes: real Mars elevation scaled to the 5 km planet, and the art document's five biomes.
## Values come from design/gdd/walkable-planet.md (rule 2, Formulas: height), src/data/mola_4ppd.md and story 052.

const TUNING_PATH := "res://src/data/tuning.json"
const HEIGHT_TOLERANCE := 0.5
## Cell centres of the elevation grid (4 per degree), so bilinear sampling returns the stored value exactly.
const OLYMPUS_SUMMIT_CELL := Vector2(18.625, 226.125)
const HELLAS_CELL := Vector2(-42.375, 70.625)
const OLYMPUS_SUMMIT_M := 20013.0
const HELLAS_M := -6155.0

var _cfg: Dictionary


func before_test() -> void:
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	_cfg = tuning["planet"].duplicate()
	_cfg["detail_amplitude"] = 0.0
	_cfg["detail_fine_amplitude"] = 0.0


func _scaled(metres: float) -> float:
	return metres * float(_cfg["radius"]) / float(_cfg["mars_radius_m"]) * float(_cfg["relief"])


func test_olympus_mons_summit_stands_at_its_scaled_height() -> void:
	# Arrange
	var ground := PlanetGround.from_config(_cfg)
	# Act
	var h := ground.height(PlanetFrame.dir(OLYMPUS_SUMMIT_CELL.x, OLYMPUS_SUMMIT_CELL.y))
	# Assert
	assert_float(h).is_equal_approx(_scaled(OLYMPUS_SUMMIT_M), HEIGHT_TOLERANCE)
	assert_float(h).is_equal_approx(147.6, HEIGHT_TOLERANCE)


func test_hellas_sinks_to_its_scaled_depth() -> void:
	# Arrange
	var ground := PlanetGround.from_config(_cfg)
	# Act
	var h := ground.height(PlanetFrame.dir(HELLAS_CELL.x, HELLAS_CELL.y))
	# Assert
	assert_float(h).is_equal_approx(-45.4, HEIGHT_TOLERANCE)


func test_height_between_cells_is_bilinear() -> void:
	# Arrange: a 4 x 2 grid (90 degrees per cell) with known corners
	var grid := PackedFloat32Array([0.0, 100.0, 200.0, 300.0, 400.0, 500.0, 600.0, 700.0])
	var ground := PlanetGround.new(grid, 4, 2, {"radius": 3389500.0, "mars_radius_m": 3389500.0, "relief": 1.0})
	# Act: halfway between the cell centres at 45N 45E, 45N 135E, 45S 45E, 45S 135E
	var h := ground.height(PlanetFrame.dir(0.0, 90.0))
	# Assert
	assert_float(h).is_equal_approx((0.0 + 100.0 + 400.0 + 500.0) / 4.0, 0.01)


func test_detail_noise_stays_within_its_amplitudes() -> void:
	# Arrange
	var cfg := _cfg.duplicate()
	cfg["detail_amplitude"] = 1.6
	cfg["detail_fine_amplitude"] = 0.5
	var plain := PlanetGround.from_config(_cfg)
	var rough := PlanetGround.from_config(cfg)
	var worst := 0.0
	# Act
	for i in 200:
		var d := PlanetFrame.dir(float(i % 20) * 4.0 - 40.0, float(i) * 1.7)
		worst = maxf(worst, absf(rough.height(d) - plain.height(d)))
	# Assert
	assert_float(worst).is_greater(0.05)
	assert_float(worst).is_less_equal(2.1)


func test_each_biome_is_found_where_the_art_document_puts_it() -> void:
	# Arrange
	var ground := PlanetGround.from_config(_cfg)
	var expect := {
		"volcanic_highlands": Vector2(18.65, 226.2),
		"canyon_systems": Vector2(-7.0, 290.0),
		"polar_ice": Vector2(86.0, 0.0),
		"impact_crater_fields": Vector2(-42.4, 70.5),
		"dust_plains": Vector2(47.0, 176.0),
	}
	# Act / Assert
	for biome: String in expect:
		var at: Vector2 = expect[biome]
		assert_str(String(ground.biome_at(PlanetFrame.dir(at.x, at.y)))).is_equal(biome)


func test_planet_is_off_by_default() -> void:
	# Arrange / Act
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	# Assert
	assert_bool(bool(tuning["planet"]["enabled"])).is_false()
