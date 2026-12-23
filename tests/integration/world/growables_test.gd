extends GdUnitTestSuite
## The greening's scenery on home's ground: plants keep off the drop pod and the deposits, frost thins and pools fill with
## the percent, and a plant hides under a machine and comes back when it goes.

const TUNING_PATH := "res://src/data/tuning.json"
const SEED := 11
const PLANTS: Array[String] = ["grass", "shrub"]

var _tuning: Dictionary
var _terrain: Terrain
var _terraform: Terraform
var _machines: Machines
var _ground: ShaderMaterial


func before() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	_terrain = Terrain.new(_tuning["world"])


func before_test() -> void:
	BakeCache.enabled = false


func after_test() -> void:
	BakeCache.enabled = true


func _growing() -> Growables:
	_terraform = auto_free(Terraform.new())
	_machines = Machines.new(_tuning["recipes"]["list"], float(_tuning["placement"]["grid"]))
	_ground = ShaderMaterial.new()
	_ground.shader = load("res://src/terraform/ground.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var growables: Growables = auto_free(Growables.new())
	add_child(growables)
	growables.setup(_tuning["scenery"], _tuning["world"], _tuning["deposits"], _terrain, rng, _terraform, _machines, _ground)
	return growables


func _kind(growables: Growables, id: String) -> Growables.Kind:
	return growables._kinds[(_tuning["scenery"]["kinds"] as Dictionary).keys().find(id)]


func test_plants_keep_off_the_pod_and_the_deposits() -> void:
	# Act
	var growables := _growing()

	# Assert
	for id in PLANTS:
		for plant in _kind(growables, id).base:
			var at := Vector2(plant.origin.x, plant.origin.z)
			assert_float(at.length()).is_greater_equal(float(_tuning["scenery"]["clear_habitat"]))
			for entry: Dictionary in _tuning["deposits"]["fixed"]:
				assert_float(at.distance_to(Vector2(entry["x"], entry["z"]))).is_greater_equal(float(_tuning["scenery"]["clear_deposit"]))


func test_frost_thins_out_as_the_percent_climbs() -> void:
	# Arrange
	_growing()
	var frost: Dictionary = _tuning["scenery"]["painted"]["frost"]
	var middle := (float(frost["from"]) + float(frost["to"])) * 0.5

	# Act / Assert
	assert_float(_ground.get_shader_parameter(&"frost_lying")).is_equal_approx(1.0, 0.001)
	_terraform.look_applied.emit(middle)
	assert_float(_ground.get_shader_parameter(&"frost_lying")).is_equal_approx(0.5, 0.001)
	_terraform.look_applied.emit(float(frost["to"]))
	assert_float(_ground.get_shader_parameter(&"frost_lying")).is_equal_approx(0.0, 0.001)


func test_pools_fill_as_the_percent_climbs() -> void:
	# Arrange
	_growing()
	var pools: Dictionary = _tuning["scenery"]["painted"]["pools"]
	var middle := (float(pools["from"]) + float(pools["to"])) * 0.5

	# Act / Assert
	assert_float(_ground.get_shader_parameter(&"pools")).is_equal_approx(0.0, 0.001)
	_terraform.look_applied.emit(middle)
	assert_float(_ground.get_shader_parameter(&"pools")).is_equal_approx(0.5, 0.001)
	_terraform.look_applied.emit(100.0)
	assert_float(_ground.get_shader_parameter(&"pools")).is_equal_approx(1.0, 0.001)


func test_a_plant_hides_under_a_machine_and_comes_back() -> void:
	# Arrange
	var plants := _kind(_growing(), "grass")
	var at := plants.base[0].origin

	# Act / Assert
	_machines.add("crate", at.x, at.z, 0)
	assert_int(plants.hidden[0]).is_equal(1)
	assert_float(plants.custom_of(0).a).is_equal(0.0)
	_machines.remove(_machines.list[0])
	assert_int(plants.hidden[0]).is_equal(0)
	assert_float(plants.custom_of(0).a).is_equal(1.0)


func test_a_patch_of_plants_is_drawn_until_its_nearest_plant_has_shrunk_away() -> void:
	# Act
	var growables := _growing()

	# Assert
	for id in PLANTS:
		var kind := _kind(growables, id)
		var seen: float = Growables.SEEN[kind.shape]
		for i in kind.base.size():
			for node: MultiMeshInstance3D in kind.nodes:
				if node.multimesh != kind.patches[kind.patch_of[i]] or node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					continue
				# The engine measures from the middle of what the node draws.
				var middle := node.global_transform * node.multimesh.get_aabb().get_center()
				var nearer := Vector2(middle.x, middle.z).distance_to(Vector2(kind.base[i].origin.x, kind.base[i].origin.z))
				assert_float(node.visibility_range_end).is_greater_equal(seen + nearer - 1.0)
