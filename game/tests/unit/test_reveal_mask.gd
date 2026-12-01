extends GutTest

var mask: RevealMask

func before_each() -> void:
	# 100 m x 50 m world starting at (-50, -25), 10 m pixels -> 10 x 5 grid.
	mask = RevealMask.new(Rect2(-50, -25, 100, 50), 10.0)

func test_grid_size_follows_bounds_and_cell_size() -> void:
	assert_eq(mask.width, 10)
	assert_eq(mask.height, 5)

func test_starts_blank() -> void:
	assert_eq(mask.count_at_least(RevealMask.PENCIL), 0)
	assert_eq(mask.get_state_at(Vector2.ZERO), RevealMask.UNKNOWN)

func test_reveal_circle_marks_pencil_and_counts_new_pixels() -> void:
	var added := mask.reveal_circle(Vector2(0, 0), 12.0)
	assert_gt(added, 0)
	assert_eq(mask.get_state_at(Vector2(0, 0)), RevealMask.PENCIL)
	assert_eq(mask.get_state_at(Vector2(-45, -20)), RevealMask.UNKNOWN)

func test_reveal_same_area_twice_adds_nothing() -> void:
	mask.reveal_circle(Vector2(0, 0), 12.0)
	assert_eq(mask.reveal_circle(Vector2(0, 0), 12.0), 0)

func test_reveal_outside_bounds_is_safe() -> void:
	assert_eq(mask.reveal_circle(Vector2(1000, 1000), 20.0), 0)
	assert_eq(mask.get_state_at(Vector2(1000, 1000)), RevealMask.UNKNOWN)

func test_index_outside_bounds_is_minus_one() -> void:
	assert_eq(mask.index_at(Vector2(-60, 0)), -1)

func test_ink_overrides_pencil_and_pencil_never_downgrades_ink() -> void:
	var idx := mask.index_at(Vector2(5, 5))
	mask.set_state(idx, RevealMask.INK)
	mask.reveal_circle(Vector2(5, 5), 30.0)
	assert_eq(mask.get_state_at(Vector2(5, 5)), RevealMask.INK)

func test_pixel_center_and_index_round_trip() -> void:
	var idx := mask.index_at(Vector2(-44, -19))
	assert_eq(idx, 0)
	assert_eq(mask.pixel_center(idx), Vector2(-45, -20))

func test_bytes_round_trip() -> void:
	mask.reveal_circle(Vector2(10, 0), 15.0)
	var copy := RevealMask.new(Rect2(-50, -25, 100, 50), 10.0)
	assert_true(copy.load_bytes(mask.to_bytes()))
	assert_eq(copy.to_bytes(), mask.to_bytes())

func test_load_bytes_rejects_wrong_size() -> void:
	assert_false(mask.load_bytes(PackedByteArray([1, 2, 3])))

func test_reveal_indices_lists_changed_pixels() -> void:
	var idx := mask.reveal_circle_indices(Vector2(0, 0), 6.0)
	assert_eq(idx.size(), mask.count_at_least(RevealMask.PENCIL))
	for i in idx:
		assert_eq(mask.get_state(i), RevealMask.PENCIL)
	assert_eq(mask.pixel_count(), 50)
	assert_eq(mask.get_state(-5), RevealMask.UNKNOWN)
