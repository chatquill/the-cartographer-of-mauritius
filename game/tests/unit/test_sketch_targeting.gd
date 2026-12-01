extends GutTest

func _c(id: StringName, pos: Vector3, max_dist: float) -> Dictionary:
	return {"id": id, "position": pos, "max_distance": max_dist}

func test_picks_candidate_in_front() -> void:
	var picked := SketchTargeting.pick(Vector3.ZERO, Vector3.FORWARD, [
		_c(&"behind", Vector3(0, 0, 10), 50.0),
		_c(&"front", Vector3(0, 0, -10), 50.0),
	])
	assert_eq(picked, &"front")

func test_ignores_too_far() -> void:
	var picked := SketchTargeting.pick(Vector3.ZERO, Vector3.FORWARD, [_c(&"far", Vector3(0, 0, -100), 50.0)])
	assert_eq(picked, &"")

func test_ignores_outside_view_cone() -> void:
	var picked := SketchTargeting.pick(Vector3.ZERO, Vector3.FORWARD, [_c(&"side", Vector3(10, 0, -2), 50.0)])
	assert_eq(picked, &"")

func test_prefers_most_centred() -> void:
	var picked := SketchTargeting.pick(Vector3.ZERO, Vector3.FORWARD, [
		_c(&"off", Vector3(3, 0, -10), 50.0),
		_c(&"centre", Vector3(0.5, 0, -20), 50.0),
	])
	assert_eq(picked, &"centre")

func test_candidate_at_camera_is_ignored() -> void:
	assert_eq(SketchTargeting.pick(Vector3.ZERO, Vector3.FORWARD, [_c(&"here", Vector3.ZERO, 50.0)]), &"")

func test_empty_list() -> void:
	assert_eq(SketchTargeting.pick(Vector3.ZERO, Vector3.FORWARD, []), &"")
