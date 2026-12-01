extends GutTest

func test_nearest_unlocked() -> void:
	var points := {&"camp": Vector3(0, 0, 0), &"cairn": Vector3(100, 0, 0), &"far": Vector3(10, 0, 0)}
	var unlocked: Array[StringName] = [&"camp", &"cairn"]
	assert_eq(TravelPoints.nearest(Vector3(80, 0, 0), points, unlocked), &"cairn")

func test_ignores_locked() -> void:
	var points := {&"camp": Vector3(0, 0, 0), &"far": Vector3(10, 0, 0)}
	var unlocked: Array[StringName] = [&"camp"]
	assert_eq(TravelPoints.nearest(Vector3(10, 0, 0), points, unlocked), &"camp")

func test_unlocked_but_missing_point_is_skipped() -> void:
	var unlocked: Array[StringName] = [&"ghost", &"camp"]
	assert_eq(TravelPoints.nearest(Vector3.ZERO, {&"camp": Vector3(5, 0, 0)}, unlocked), &"camp")

func test_none_unlocked() -> void:
	var unlocked: Array[StringName] = []
	assert_eq(TravelPoints.nearest(Vector3.ZERO, {&"camp": Vector3.ZERO}, unlocked), &"")
