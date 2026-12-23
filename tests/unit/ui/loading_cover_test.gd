extends GdUnitTestSuite
## The loading cover's end: it fades out while the title holds the game paused, and only then lets go of what it drew with.

## The longest the fade may take, in seconds.
const LONGEST := LoadingCover.FADE + 1.0


func after_test() -> void:
	get_tree().paused = false


func test_the_cover_fades_out_while_the_game_is_paused() -> void:
	# Arrange
	var seen: Array[float] = []
	var ended: Array[int] = []
	get_tree().paused = true

	# Act
	LoadingCover.fade_out(get_tree(), seen.append, func() -> void: ended.append(seen.size()))
	var until := Time.get_ticks_msec() + int(LONGEST * 1000.0)
	while ended.is_empty() and Time.get_ticks_msec() < until:
		await get_tree().process_frame

	# Assert
	assert_array(ended).is_equal([seen.size()])
	assert_float(seen[-1] if not seen.is_empty() else 1.0).is_equal(0.0)
