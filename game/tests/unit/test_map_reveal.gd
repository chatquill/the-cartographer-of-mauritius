extends GutTest

var reveal: MapReveal

func _cell(id: StringName, region: StringName, x0: float) -> SurveyCell:
	var c := SurveyCell.new()
	c.id = id
	c.region_id = region
	c.polygon = PackedVector2Array([Vector2(x0, 0), Vector2(x0 + 100, 0), Vector2(x0 + 100, 100), Vector2(x0, 100)])
	return c

func _cells() -> Array[SurveyCell]:
	return [_cell(&"cell_a", &"region_1", 0), _cell(&"cell_b", &"region_2", 100)]

func before_each() -> void:
	reveal = MapReveal.new(Rect2(0, 0, 200, 100), 5.0, _cells(), 30.0)

func test_starts_unsurveyed() -> void:
	assert_false(reveal.is_surveyed(&"cell_a"))
	assert_eq(reveal.walked_fraction(&"cell_a"), 0.0)
	assert_eq(reveal.regions_left(), 2)

func test_walking_reveals_pencil_and_raises_walked_fraction() -> void:
	reveal.update_player_position(Vector2(50, 50))
	assert_eq(reveal.mask.get_state_at(Vector2(50, 50)), RevealMask.PENCIL)
	var f := reveal.walked_fraction(&"cell_a")
	assert_gt(f, 0.1)
	assert_lt(f, 0.7)
	assert_eq(reveal.walked_fraction(&"cell_b"), 0.0)

func test_survey_point_inks_whole_cell() -> void:
	watch_signals(reveal)
	reveal.survey_cell(&"cell_a")
	assert_true(reveal.is_surveyed(&"cell_a"))
	assert_eq(reveal.mask.get_state_at(Vector2(95, 95)), RevealMask.INK)
	assert_eq(reveal.mask.get_state_at(Vector2(150, 50)), RevealMask.UNKNOWN)
	assert_signal_emitted_with_parameters(reveal, "cell_surveyed", [&"cell_a"])

func test_surveying_twice_emits_once() -> void:
	watch_signals(reveal)
	reveal.survey_cell(&"cell_a")
	reveal.survey_cell(&"cell_a")
	assert_signal_emit_count(reveal, "cell_surveyed", 1)

func test_unknown_cell_id_is_ignored() -> void:
	reveal.survey_cell(&"nope")
	assert_false(reveal.is_surveyed(&"nope"))
	assert_eq(reveal.walked_fraction(&"nope"), 0.0)

func test_walking_seventy_percent_surveys_cell() -> void:
	for x in range(10, 100, 20):
		for y in range(10, 100, 20):
			reveal.update_player_position(Vector2(x, y))
	assert_true(reveal.is_surveyed(&"cell_a"))
	assert_eq(reveal.mask.get_state_at(Vector2(50, 50)), RevealMask.INK)

func test_regions_left_and_percent() -> void:
	assert_eq(reveal.progress_percent(0, 0), 0)
	reveal.survey_cell(&"cell_a")
	assert_eq(reveal.regions_left(), 1)
	assert_eq(reveal.progress_percent(0, 0), 50)
	# 1 of 2 cells + 1 of 2 landmarks = 2 of 4
	assert_eq(reveal.progress_percent(1, 2), 50)
	reveal.survey_cell(&"cell_b")
	assert_eq(reveal.progress_percent(2, 2), 100)
	assert_eq(reveal.regions_left(), 0)

func test_percent_with_nothing_to_do_is_complete() -> void:
	var none: Array[SurveyCell] = []
	var empty := MapReveal.new(Rect2(0, 0, 10, 10), 5.0, none, 30.0)
	assert_eq(empty.progress_percent(0, 0), 100)

func test_invalid_cells_are_skipped() -> void:
	var bad := SurveyCell.new()
	bad.id = &"bad"
	var cells: Array[SurveyCell] = [bad]
	var r := MapReveal.new(Rect2(0, 0, 10, 10), 5.0, cells, 30.0)
	assert_eq(r.cell_count(), 0)

func test_state_round_trip() -> void:
	reveal.update_player_position(Vector2(150, 50))
	reveal.survey_cell(&"cell_a")
	var other := MapReveal.new(Rect2(0, 0, 200, 100), 5.0, _cells(), 30.0)
	assert_true(other.load_state(reveal.mask.to_bytes(), reveal.surveyed_ids()))
	assert_true(other.is_surveyed(&"cell_a"))
	assert_almost_eq(other.walked_fraction(&"cell_b"), reveal.walked_fraction(&"cell_b"), 0.0001)

func test_load_state_rejects_bad_mask() -> void:
	var none: Array[StringName] = []
	assert_false(reveal.load_state(PackedByteArray([0]), none))


func test_walk_survey_counts_only_walkable_pixels() -> void:
	# Right half of cell_a is "sea": only the left half has to be walked.
	var land := func(p: Vector2) -> bool: return p.x < 50.0
	var r := MapReveal.new(Rect2(0, 0, 200, 100), 5.0, _cells(), 30.0, land)
	for x in range(10, 50, 20):
		for y in range(10, 100, 20):
			r.update_player_position(Vector2(x, y))
	assert_true(r.is_surveyed(&"cell_a"))
	# Ink still covers the whole cell, sea included.
	assert_eq(r.mask.get_state_at(Vector2(95, 50)), RevealMask.INK)


func test_cell_with_no_walkable_pixels_needs_a_survey_point() -> void:
	var never := func(_p: Vector2) -> bool: return false
	var r := MapReveal.new(Rect2(0, 0, 200, 100), 5.0, _cells(), 30.0, never)
	r.update_player_position(Vector2(50, 50))
	assert_false(r.is_surveyed(&"cell_a"))
	assert_eq(r.walked_fraction(&"cell_a"), 0.0)
