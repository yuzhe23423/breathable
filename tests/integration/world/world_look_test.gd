extends GdUnitTestSuite
## The sky and haze `WorldLook` makes of the terraform stage, the time of day and a storm, with the game's own settings
## (tuning.json `terraform`, `light`, `day` and `storm`).

var _env: Environment
var _look: WorldLook
var _light: Dictionary


func before_test() -> void:
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/tuning.json"))
	_light = tuning["light"]
	_env = Environment.new()
	_look = WorldLook.new()
	var sun: DirectionalLight3D = auto_free(DirectionalLight3D.new())
	var water: MeshInstance3D = auto_free(MeshInstance3D.new())
	_look.setup(tuning["terraform"], _light, tuning["day"], tuning["storm"], _env, ShaderMaterial.new(), sun, ShaderMaterial.new(), water)
	_look.apply(0.0)


func test_by_day_the_haze_shines_round_the_sun() -> void:
	# Act
	_look.set_daylight(1.0, 0.0)
	# Assert
	assert_float(_env.fog_sun_scatter).is_equal_approx(float(_light["fog_sun_scatter"]), 0.0001)


func test_at_night_the_haze_does_not_shine_toward_the_sun_below_the_horizon() -> void:
	# Act
	_look.set_daylight(0.0, 0.0)
	# Assert
	assert_float(_env.fog_sun_scatter).is_equal(0.0)


func test_in_a_storm_the_haze_does_not_shine_round_the_sun() -> void:
	# Arrange
	_look.set_daylight(1.0, 0.0)
	# Act
	_look.set_storm(1.0, 4.0, 2.0)
	# Assert
	assert_float(_env.fog_sun_scatter).is_equal(0.0)
