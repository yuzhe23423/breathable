extends GdUnitTestSuite
## The hopper's moving parts and the hop's poses (HopperRig): when the door, burn, legs, shocks, lamp and beacon move
## through a hop, and what each pose does to the model.

const TOTAL := 12.0
const LAUNCH := 2.0
const LANDING := 2.0
const MOTION := {"door_seconds": 0.6, "ignite_seconds": 0.3, "fold_seconds": 1.5, "coast_burn_share": 0.12,
	"touchdown_seconds": 0.7, "lamp_flight": 0.35, "beacon_period": 1.2, "beacon_on_share": 0.3, "flame_flicker": 0.08}


func _pose(t: float) -> Dictionary:
	return HopperRig.flight_pose(t, TOTAL, LAUNCH, LANDING, MOTION)


# Height of each foot pad's top centre in the model, in leg order.
func _feet_y(rig: HopperRig) -> Array[float]:
	var out: Array[float] = []
	var frame := rig.get_node("Frame") as Node3D
	for leg: Node in frame.get_children():
		if leg.has_meta("foot"):
			var shock := leg.get_node("Shock") as Node3D
			var at := frame.transform * (leg as Node3D).transform * shock.transform * (leg.get_meta("foot") as Vector3)
			out.append(at.y)
	return out


func test_outside_the_hop_pose_is_rest() -> void:
	# Act / Assert
	assert_dict(_pose(-0.1)).is_equal(HopperRig.REST)
	assert_dict(_pose(TOTAL)).is_equal(HopperRig.REST)


func test_door_shuts_at_start_and_opens_at_end() -> void:
	# Act
	var shut := _pose(MOTION["door_seconds"])
	var opening := _pose(TOTAL - 0.01)

	# Assert
	assert_float(_pose(0.0)["door"]).is_equal(0.0)
	assert_float(shut["door"]).is_equal(1.0)
	assert_float(opening["door"]).is_less(0.1)


func test_engine_lights_only_once_door_is_shut_and_burns_through_launch() -> void:
	# Act / Assert
	assert_float(_pose(MOTION["door_seconds"] * 0.5)["burn"]).is_equal(0.0)
	assert_float(_pose(LAUNCH - 0.01)["burn"]).is_equal(1.0)


func test_engine_is_off_mid_coast_and_on_at_its_ends() -> void:
	# Arrange
	var coast_from := LAUNCH
	var coast_to := TOTAL - LANDING

	# Act / Assert
	assert_float(_pose(coast_from)["burn"]).is_equal(1.0)
	assert_float(_pose((coast_from + coast_to) * 0.5)["burn"]).is_equal(0.0)
	assert_float(_pose(coast_to - 0.01)["burn"]).is_greater(0.9)


func test_engine_burns_through_landing_until_touchdown() -> void:
	# Arrange
	var touchdown := TOTAL - float(MOTION["touchdown_seconds"])

	# Act / Assert
	assert_float(_pose(TOTAL - LANDING + 0.1)["burn"]).is_equal(1.0)
	assert_float(_pose(touchdown + MOTION["ignite_seconds"])["burn"]).is_equal(0.0)


func test_legs_fold_in_coast_and_are_down_for_burns() -> void:
	# Act / Assert
	assert_float(_pose(LAUNCH - 0.01)["legs"]).is_equal(0.0)
	assert_float(_pose(TOTAL * 0.5)["legs"]).is_equal(1.0)
	assert_float(_pose(TOTAL - LANDING)["legs"]).is_equal(0.0)


func test_shocks_take_weight_only_after_touchdown() -> void:
	# Arrange
	var touchdown := TOTAL - float(MOTION["touchdown_seconds"])

	# Act / Assert
	assert_float(_pose(touchdown - 0.01)["compress"]).is_equal(0.0)
	assert_float(_pose((touchdown + TOTAL) * 0.5)["compress"]).is_greater(0.9)


func test_lamp_dims_and_beacon_blinks_only_while_door_is_shut() -> void:
	# Arrange: a moment in the coast at the start of a blink (lit), and the start of the first blink, before the door
	# has shut.
	var lit: float = MOTION["beacon_period"] * 3.0 + 0.05

	# Act
	var flying := _pose(lit)

	# Assert
	assert_float(flying["lamp"]).is_equal(MOTION["lamp_flight"])
	assert_float(flying["beacon"]).is_equal(1.0)
	assert_float(_pose(0.05)["beacon"]).is_equal(0.0)


func test_folded_legs_lift_feet_above_cabin_floor() -> void:
	# Arrange
	var rig := auto_free(HopperModel.build()) as HopperRig

	# Act
	rig.apply({"legs": 1.0})

	# Assert
	for y in _feet_y(rig):
		assert_float(y).is_greater(MachineModels.HOPPER_CABIN_FLOOR)


func test_compressed_shocks_sink_body_and_keep_feet_on_ground() -> void:
	# Arrange
	var rig := auto_free(HopperModel.build()) as HopperRig
	var rest := _feet_y(rig)

	# Act
	rig.apply({"compress": 1.0})

	# Assert
	assert_float((rig.get_node("Frame") as Node3D).position.y).is_equal_approx(-HopperModel.SHOCK_TRAVEL, 0.0001)
	var pressed := _feet_y(rig)
	assert_int(pressed.size()).is_equal(4)
	for i in pressed.size():
		assert_float(pressed[i]).is_equal_approx(rest[i], 0.001)


func test_door_swings_shut_into_doorway() -> void:
	# Arrange
	var rig := auto_free(HopperModel.build()) as HopperRig
	var door := rig.get_node("Frame/Door") as Node3D

	# Act / Assert
	assert_float(door.rotation.y).is_equal_approx(deg_to_rad(HopperModel.DOOR_OPEN_DEG), 0.0001)
	rig.apply({"door": 1.0})
	assert_float(door.rotation.y).is_equal_approx(0.0, 0.0001)


func test_flying_copy_raises_no_dust_when_burning() -> void:
	# Arrange
	var ground := HopperModel.build() as HopperRig
	var copy := HopperModel.build({"ground": false}) as HopperRig
	add_child(ground)
	add_child(copy)
	auto_free(ground)
	auto_free(copy)

	# Act
	ground.apply({"burn": 1.0})
	copy.apply({"burn": 1.0})

	# Assert
	assert_bool((ground.get_node("Dust") as CPUParticles3D).emitting).is_true()
	assert_bool((copy.get_node("Dust") as CPUParticles3D).emitting).is_false()
	assert_bool(ground.is_in_group(HopperRig.GROUP)).is_true()
