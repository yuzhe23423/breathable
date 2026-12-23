extends GdUnitTestSuite
## The hop's coast while the ground to land on is still being worked out: it runs on as always, slows down toward its end
## and never gets there.

const FROM := 2.0
const UNTIL := 10.0
const FRAME := 0.05
const TOLERANCE := 0.0001


func test_a_young_coast_runs_at_full_speed() -> void:
	# Act
	var step := Flight.held_step(FROM, FRAME, FROM, UNTIL)

	# Assert
	assert_float(step).is_equal_approx(FRAME, TOLERANCE)


func test_a_coast_near_its_end_slows_down_but_keeps_moving() -> void:
	# Act
	var step := Flight.held_step(UNTIL - 0.5, FRAME, FROM, UNTIL)

	# Assert
	assert_float(step).is_greater(0.0)
	assert_float(step).is_less(FRAME)


func test_a_held_coast_never_reaches_its_end() -> void:
	# Arrange
	var t := FROM

	# Act: a minute and a half, with a long hitch in it.
	for k in 1800:
		t += Flight.held_step(t, FRAME if k != 900 else 5.0, FROM, UNTIL)

	# Assert
	assert_float(t).is_less(UNTIL)
	assert_float(t).is_greater(UNTIL - 0.5)


func test_a_coast_past_its_end_stands_still() -> void:
	# Act
	var step := Flight.held_step(UNTIL + 0.1, FRAME, FROM, UNTIL)

	# Assert
	assert_float(step).is_equal(0.0)
