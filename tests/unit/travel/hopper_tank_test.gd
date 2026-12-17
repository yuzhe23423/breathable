extends GdUnitTestSuite
## Hopper fuel tank: it takes methalox only, as much as fits up to its size, and never gives any back.
## Values come from design/gdd/mars-travel.md rule 7 (`travel.tank` 40).

const TANK_MAX := 40
const FUEL := "methalox"
const OTHER := "iron"
const STACK := 10


func _cfg() -> Dictionary:
	return {"fuel_item": FUEL, "tank": TANK_MAX}


func test_fill_empty_tank_takes_whole_offer() -> void:
	# Arrange
	var tank := 0

	# Act
	var taken := Hopper.fill(tank, TANK_MAX, STACK)

	# Assert
	assert_int(taken).is_equal(STACK)


func test_fill_near_full_tank_takes_only_the_room_left() -> void:
	# Arrange: 35 of 40 in the tank, a stack of 10 offered.
	var tank := TANK_MAX - 5

	# Act
	var taken := Hopper.fill(tank, TANK_MAX, STACK)

	# Assert
	assert_int(taken).is_equal(5)


func test_fill_full_tank_takes_nothing() -> void:
	# Arrange
	var tank := TANK_MAX

	# Act
	var taken := Hopper.fill(tank, TANK_MAX, STACK)

	# Assert
	assert_int(taken).is_equal(0)


func test_fill_nothing_offered_takes_nothing() -> void:
	# Arrange
	var tank := 0

	# Act
	var taken := Hopper.fill(tank, TANK_MAX, 0)

	# Assert
	assert_int(taken).is_equal(0)


func test_tank_takes_methalox_only() -> void:
	# Arrange
	var cfg := _cfg()

	# Act
	var takes_fuel := Hopper.tank_takes(FUEL, cfg)
	var takes_other := Hopper.tank_takes(OTHER, cfg)

	# Assert
	assert_bool(takes_fuel).is_true()
	assert_bool(takes_other).is_false()


func test_pour_repeatedly_stops_at_tank_size() -> void:
	# Arrange: a hopper entry with no tank yet, five stacks of 10 poured one after another.
	var hopper := {"id": "hopper", "x": 0.0, "z": 0.0}
	var total := 0

	# Act
	for i in 5:
		total += Hopper.pour(hopper, STACK, _cfg())

	# Assert
	assert_int(total).is_equal(TANK_MAX)
	assert_int(Hopper.tank_of(hopper)).is_equal(TANK_MAX)
