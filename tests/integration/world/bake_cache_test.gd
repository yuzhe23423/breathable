extends GdUnitTestSuite
## Keeping worked-out ground on disk: what is stored comes back for the same key only, a damaged file counts as missing,
## and a key changes with the settings it was made from.

const ID := "bake-cache-test"
const FOLDER := "user://bake-cache-test/"
const CODE: Array[String] = ["res://src/look/bake_cache.gd"]
const OTHER_CODE: Array[String] = ["res://src/look/rock_rows.gd"]


var _players_folder: String


func before_test() -> void:
	_players_folder = BakeCache.folder
	BakeCache.folder = FOLDER


func after_test() -> void:
	BakeCache.enabled = true
	BakeCache.folder = _players_folder
	for name in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + name)
	DirAccess.remove_absolute(FOLDER)


func _path() -> String:
	return FOLDER + ID + ".bin"


func test_a_stored_value_comes_back_for_its_own_key() -> void:
	# Arrange
	var value := {"verts": PackedVector3Array([Vector3(1.0, 2.0, 3.0)]), "rows": [[Vector4i(1, 2, 3, 4), PackedFloat32Array([0.5])]]}

	# Act
	BakeCache.store(ID, "key", value)

	# Assert
	assert_that(BakeCache.fetch(ID, "key")).is_equal(value)
	assert_that(BakeCache.fetch(ID, "another key")).is_null()


func test_nothing_stored_or_a_damaged_file_gives_null() -> void:
	# Act / Assert
	assert_that(BakeCache.fetch(ID, "key")).is_null()

	# Arrange
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open(_path(), FileAccess.WRITE)
	file.store_string("not a baked file")
	file.close()

	# Act / Assert
	assert_that(BakeCache.fetch(ID, "key")).is_null()


func test_a_file_cut_short_gives_null() -> void:
	# Arrange
	BakeCache.store(ID, "key", PackedFloat32Array(range(5000)))
	var whole := FileAccess.get_file_as_bytes(_path())

	# Act / Assert
	for kept: int in [whole.size() - 1, BakeCache.HEAD + 4, BakeCache.HEAD, 20, 0]:
		var file := FileAccess.open(_path(), FileAccess.WRITE)
		file.store_buffer(whole.slice(0, kept))
		file.close()
		assert_that(BakeCache.fetch(ID, "key")).is_null()


func test_nothing_is_left_beside_a_stored_file() -> void:
	# Act
	BakeCache.store(ID, "key", 1)

	# Assert
	assert_array(Array(DirAccess.get_files_at(FOLDER))).is_equal([ID + ".bin"])


func test_nothing_is_written_while_the_cache_is_off() -> void:
	# Arrange
	BakeCache.enabled = false

	# Act
	BakeCache.store(ID, "key", 1)

	# Assert
	assert_bool(FileAccess.file_exists(_path())).is_false()


func test_the_key_follows_the_settings_and_the_code() -> void:
	# Act
	var key := BakeCache.key([{"count": 3}], CODE)

	# Assert
	assert_str(BakeCache.key([{"count": 3}], CODE)).is_equal(key)
	assert_str(BakeCache.key([{"count": 4}], CODE)).is_not_equal(key)
	assert_str(BakeCache.key([{"count": 3}], OTHER_CODE)).is_not_equal(key)
