extends GutTest

const PATH := "user://test_save.json"

func after_each() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)

func _sample() -> SaveGame:
	var s := SaveGame.new()
	s.mask_bytes = PackedByteArray([0, 1, 2, 1, 0, 2])
	s.surveyed_cells = [&"cell_a"]
	s.journal = {"entries": {"dodo": 1}, "tools": ["journal"], "travel_points": ["camp"]}
	s.player_position = Vector3(1.5, 2.0, -3.25)
	s.player_yaw = 0.5
	return s

func test_write_then_read() -> void:
	var s := _sample()
	assert_eq(s.write(PATH), OK)
	var loaded := SaveGame.read(PATH)
	assert_not_null(loaded)
	assert_eq(loaded.mask_bytes, s.mask_bytes)
	assert_eq(loaded.surveyed_cells.size(), 1)
	assert_eq(loaded.surveyed_cells[0], &"cell_a")
	assert_eq(int(loaded.journal["entries"]["dodo"]), 1)
	assert_eq(loaded.player_position, Vector3(1.5, 2.0, -3.25))
	assert_almost_eq(loaded.player_yaw, 0.5, 0.0001)

func test_missing_file_returns_null() -> void:
	assert_null(SaveGame.read("user://does_not_exist.json"))

func test_corrupt_file_returns_null() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	assert_null(SaveGame.read(PATH))

func test_wrong_version_returns_null() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 999}))
	f.close()
	assert_null(SaveGame.read(PATH))

func test_bad_mask_data_returns_null() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": SaveGame.VERSION, "mask": "!!!", "mask_size": 10}))
	f.close()
	assert_null(SaveGame.read(PATH))

func test_large_mask_is_compressed() -> void:
	var s := _sample()
	s.mask_bytes = PackedByteArray()
	s.mask_bytes.resize(1_000_000)
	assert_eq(s.write(PATH), OK)
	var size := FileAccess.get_file_as_bytes(PATH).size()
	assert_lt(size, 50_000)
	assert_eq(SaveGame.read(PATH).mask_bytes.size(), 1_000_000)
