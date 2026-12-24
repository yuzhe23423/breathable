extends GdUnitTestSuite
## Waking up in an outpost shelter that stands on a slope: its deck is levelled over the highest ground under it, so the new
## unit has to start on the deck, not on the lower ground below, and stay there.
##
## Covers: design/game-brief.md (Features item 4: the shelter).

const TUNING_PATH := "res://src/data/tuning.json"
const CRATER_SCENE := "res://src/world/crater.tscn"
## The spots looked at: rings this far apart (metres) round the pod, from the first to the last, and the ways out from it.
const RING_FIRST := 24.0
const RING_LAST := 90.0
const RING_STEP := 3.0
const WAYS := 24
const PHYSICS_FRAMES := 20

var _tuning: Dictionary


func before() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))


func _crater() -> Node3D:
	Title.next_load = Title.Load.PLAY
	var crater: Node3D = (load(CRATER_SCENE) as PackedScene).instantiate()
	add_child(crater)
	return crater


func _free(crater: Node3D) -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	crater.queue_free()
	await get_tree().process_frame


## The first spot whose shelter would have its deck more than a step above the ground in its middle, or Vector2.INF.
func _slope(shelter: String, terrain: Terrain) -> Vector2:
	var step := float(_tuning["player"]["step_height"])
	var out := RING_FIRST
	while out <= RING_LAST:
		for way in WAYS:
			var at := Vector2.from_angle(TAU * way / WAYS) * out
			if BakedMachines.footing(shelter, at, terrain).x + Shelter.DECK_TOP - terrain.height_at(at.x, at.y) > step:
				return at
		out += RING_STEP
	return Vector2.INF


func test_waking_in_a_shelter_on_a_slope_starts_on_its_deck_and_stays_there() -> void:
	# Arrange
	var crater := _crater()
	await get_tree().process_frame
	var player: Player = crater.get_node("Player")
	var shelter := String(_tuning["shelter"]["recipe"])
	var terrain := Terrain.new(_tuning["world"])
	var at := _slope(shelter, terrain)
	assert_bool(at.is_finite()).is_true()
	var entry := player.machines.add(shelter, at.x, at.y)
	var deck := float(entry["y"]) + Shelter.DECK_TOP

	# Act
	player.wake(at)
	var woke_at := player.position.y
	for frame in PHYSICS_FRAMES:
		await get_tree().physics_frame

	# Assert
	assert_float(woke_at).is_equal_approx(deck, 0.001)
	assert_float(player.position.y).is_equal_approx(deck, 0.001)
	assert_float(player.site_feet().distance_to(at)).is_less(0.01)
	await _free(crater)
