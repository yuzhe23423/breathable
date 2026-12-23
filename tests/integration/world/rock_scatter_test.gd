extends GdUnitTestSuite
## Home's strewn rocks and what the disk keeps of them: the same rocks come back on the next run, and blocks fallen from the
## cliffs are tinted afresh when the ground's tone is set anew.

const TUNING_PATH := "res://src/data/tuning.json"
const FOLDER := "user://rock-scatter-test/"
const SEED := 7
## Places on the crater floor (x, z, way out from the cliff) that serve as feet of cliffs.
const FEET: Array[Vector3] = [Vector3(30.0, 20.0, 0.0), Vector3(-25.0, 30.0, 1.5), Vector3(20.0, -35.0, 3.0)]

var _tuning: Dictionary
var _terrain: Terrain
var _players_folder: String


func before() -> void:
	_tuning = JSON.parse_string(FileAccess.get_file_as_string(TUNING_PATH))
	_terrain = Terrain.new(_tuning["world"])
	_terrain.feet = PackedVector3Array(FEET)


func before_test() -> void:
	_players_folder = BakeCache.folder
	BakeCache.folder = FOLDER


func after_test() -> void:
	Surfaces.set_ground_tone(_tuning["light"])
	BakeCache.folder = _players_folder
	for name in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + name)
	DirAccess.remove_absolute(FOLDER)


## The numbers of every rock, once strewn or read back.
func _rows() -> Array[PackedFloat32Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var rocks: RockScatter = auto_free(RockScatter.new())
	add_child(rocks)
	rocks.setup(_tuning["world"]["rocks"], _tuning["world"], _tuning["deposits"], PackedVector2Array(), PackedVector2Array(), _terrain, rng)
	var out: Array[PackedFloat32Array] = []
	for part: MultiMeshInstance3D in rocks.get_children():
		out.append(part.multimesh.buffer)
	return out


func test_the_same_rocks_come_back_from_the_disk() -> void:
	# Arrange
	Surfaces.set_ground_tone(_tuning["light"])
	var strewn := _rows()

	# Act
	var kept := _rows()

	# Assert
	assert_int(strewn.size()).is_greater(0)
	assert_bool(kept == strewn).is_true()


func test_fallen_blocks_are_tinted_afresh_for_another_ground_tone() -> void:
	# Arrange
	Surfaces.set_ground_tone(_tuning["light"])
	var before := _rows()
	var darker: Dictionary = (_tuning["light"] as Dictionary).duplicate()
	darker["ground_value"] = float(darker["ground_value"]) * 0.5

	# Act
	Surfaces.set_ground_tone(darker)
	var after := _rows()

	# Assert
	assert_bool(after == before).is_false()
