extends GdUnitTestSuite
## The share of the window the 3D picture is drawn at: a small window is drawn whole, a large one with the pixels allowed
## and no more, a huge one never below the least share. A graphics card that falls behind gets fewer pixels until it keeps
## up, and all of them back once it has time to spare.

const PIXELS := 1000000.0
const LEAST := 0.5
const SMALL := Vector2i(1000, 700)
const LARGE := Vector2i(1600, 1000)
const HUGE := Vector2i(6000, 4000)
const ALLOWED := 14.0
const LEAST_SHARE := 0.6
## A picture that costs this much whatever its size, and this much more with every pixel, in milliseconds.
const FIXED := 8.0
const PIXEL_COST := 10.0


func test_a_small_window_is_drawn_at_its_own_size() -> void:
	assert_float(RenderSize.scale_for(SMALL, PIXELS, LEAST)).is_equal(1.0)


func test_a_large_window_is_drawn_with_the_pixels_allowed() -> void:
	# Act
	var share := RenderSize.scale_for(LARGE, PIXELS, LEAST)

	# Assert
	assert_float(share).is_less(1.0)
	assert_float(LARGE.x * share * LARGE.y * share).is_equal_approx(PIXELS, 1.0)


func test_a_huge_window_keeps_the_least_share() -> void:
	assert_float(RenderSize.scale_for(HUGE, PIXELS, LEAST)).is_equal(LEAST)


func test_a_minimised_window_does_not_break_the_scale() -> void:
	assert_float(RenderSize.scale_for(Vector2i.ZERO, PIXELS, LEAST)).is_equal(1.0)


func test_too_slow_a_picture_loses_pixels_until_it_is_in_time_and_then_stays() -> void:
	# Arrange
	var share := 1.0
	var steps := 0

	# Act
	while FIXED + PIXEL_COST * share > ALLOWED and steps < 20:
		share = RenderSize.next_share(share, FIXED + PIXEL_COST * share, ALLOWED, LEAST_SHARE)
		steps += 1

	# Assert
	assert_int(steps).is_less(10)
	assert_float(share).is_greater_equal(LEAST_SHARE).is_less(1.0)
	assert_float(RenderSize.next_share(share, FIXED + PIXEL_COST * share, ALLOWED, LEAST_SHARE)).is_equal(share)


func test_a_hopelessly_slow_picture_keeps_the_least_share() -> void:
	assert_float(RenderSize.next_share(LEAST_SHARE, ALLOWED * 9.0, ALLOWED, LEAST_SHARE)).is_equal(LEAST_SHARE)


func test_a_picture_with_time_to_spare_gets_its_pixels_back() -> void:
	# Arrange
	var share := LEAST_SHARE

	# Act
	for k in 10:
		share = RenderSize.next_share(share, ALLOWED * 0.5, ALLOWED, LEAST_SHARE)

	# Assert
	assert_float(share).is_equal(1.0)


func test_a_graphics_card_that_cannot_be_timed_changes_nothing() -> void:
	assert_float(RenderSize.next_share(0.8, 0.0, ALLOWED, LEAST_SHARE)).is_equal(0.8)
