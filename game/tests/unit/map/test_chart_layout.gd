extends GutTest
## Label placement, reveal-to-ink rules, scale bar, and frame layout.


# --- LabelPlacer ---

func _item(id: String, anchor: Vector2, priority := 0, size := Vector2(60, 16)) -> Dictionary:
	return {"id": StringName(id), "anchor": anchor, "size": size, "priority": priority}


func _assert_no_overlaps(placed: Dictionary) -> void:
	var rects: Array = placed.values()
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			assert_false((rects[i] as Rect2).intersects(rects[j]), "labels %d and %d overlap" % [i, j])


func test_labels_never_overlap() -> void:
	var items := []
	for i in 12:
		items.append(_item("l%d" % i, Vector2(100 + (i % 4) * 20, 100 + (i / 4) * 12), i))
	var placed := LabelPlacer.place(items, Rect2(0, 0, 400, 400), [])
	assert_gt(placed.size(), 2)
	_assert_no_overlaps(placed)


func test_labels_stay_inside_area_and_off_blocked_rects() -> void:
	var blocked := [Rect2(110, 80, 100, 60)]
	var items := [_item("edge", Vector2(395, 200)), _item("near_block", Vector2(100, 100))]
	var placed := LabelPlacer.place(items, Rect2(0, 0, 400, 400), blocked)
	assert_eq(placed.size(), 2)
	for r: Rect2 in placed.values():
		assert_true(Rect2(0, 0, 400, 400).encloses(r))
		assert_false(r.intersects(blocked[0]))


func test_label_prefers_the_right_of_its_anchor() -> void:
	var placed := LabelPlacer.place([_item("a", Vector2(100, 100))], Rect2(0, 0, 400, 400), [])
	var r: Rect2 = placed[&"a"]
	assert_gt(r.position.x, 100.0)
	assert_almost_eq(r.get_center().y, 100.0, 1.0)


func test_higher_priority_label_gets_its_first_choice() -> void:
	var low := _item("low", Vector2(100, 100), 1)
	var high := _item("high", Vector2(100, 100), 9)
	var placed := LabelPlacer.place([low, high], Rect2(0, 0, 400, 400), [])
	var only_high := LabelPlacer.place([high], Rect2(0, 0, 400, 400), [])
	assert_eq(placed[&"high"], only_high[&"high"])


func test_label_with_no_room_is_dropped() -> void:
	var placed := LabelPlacer.place([_item("a", Vector2(10, 10), 0, Vector2(300, 20))], Rect2(0, 0, 50, 50), [])
	assert_false(placed.has(&"a"))


func test_placement_is_deterministic() -> void:
	var items := []
	for i in 8:
		items.append(_item("l%d" % i, Vector2(50 + i * 7, 60), 0))
	assert_eq(LabelPlacer.place(items, Rect2(0, 0, 300, 300), []), LabelPlacer.place(items, Rect2(0, 0, 300, 300), []))


# --- ChartInk ---

func test_unknown_land_is_blank_but_coast_is_faint() -> void:
	assert_eq(ChartInk.content_strength(RevealMask.UNKNOWN), 0.0)
	assert_gt(ChartInk.coast_strength(RevealMask.UNKNOWN), 0.0)
	assert_lt(ChartInk.coast_strength(RevealMask.UNKNOWN), 0.4)


func test_ink_is_stronger_than_pencil() -> void:
	assert_gt(ChartInk.content_strength(RevealMask.PENCIL), 0.0)
	assert_gt(ChartInk.content_strength(RevealMask.INK), ChartInk.content_strength(RevealMask.PENCIL))
	assert_eq(ChartInk.content_strength(RevealMask.INK), 1.0)


func test_label_shows_once_its_place_is_explored_or_sketched() -> void:
	assert_false(ChartInk.label_visible(RevealMask.UNKNOWN, false))
	assert_true(ChartInk.label_visible(RevealMask.PENCIL, false))
	assert_true(ChartInk.label_visible(RevealMask.UNKNOWN, true), "sketched from afar still goes on the map")


func test_label_ink_follows_survey_state() -> void:
	assert_gt(ChartInk.label_alpha(RevealMask.INK, false), ChartInk.label_alpha(RevealMask.PENCIL, false))
	assert_eq(ChartInk.label_alpha(RevealMask.PENCIL, true), 1.0, "sketched landmarks are in full ink")


# --- ChartScale ---

func test_scale_bar_fits_and_uses_round_miles() -> void:
	# Whole island: ~40 m per pixel, at most 300 px.
	var bar := ChartScale.pick(40.0, 300.0)
	assert_lte(bar.y, 300.0)
	assert_has(ChartScale.STEPS, bar.x)
	assert_almost_eq(bar.y, bar.x * ChartScale.DUTCH_MILE_M / 40.0, 0.01)


func test_scale_bar_picks_largest_that_fits() -> void:
	var bar := ChartScale.pick(10.0, 400.0)  # 1 mile = 742 px: too long; 1/2 mile = 371 px
	assert_eq(bar.x, 0.5)


func test_scale_bar_falls_back_to_smallest_step() -> void:
	var bar := ChartScale.pick(1000.0, 1.0)
	assert_eq(bar.x, ChartScale.STEPS[0])


# --- ChartLayout ---

func test_corner_with_least_land_is_picked() -> void:
	# 4 x 4: land everywhere except the bottom-left 2 x 2.
	var land := PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1])
	assert_eq(ChartLayout.emptiest_corner(land, 4, 4, 0.5, []), ChartLayout.BOTTOM_LEFT)


func test_taken_corner_is_skipped() -> void:
	var land := PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1])
	assert_ne(ChartLayout.emptiest_corner(land, 4, 4, 0.5, [ChartLayout.BOTTOM_LEFT]), ChartLayout.BOTTOM_LEFT)


func test_rose_goes_to_open_sea_away_from_taken_rects() -> void:
	# 10 x 1 strip, land at x = 0: farthest sea is x = 9.
	var dist := DistanceField.from_mask(PackedByteArray([1, 0, 0, 0, 0, 0, 0, 0, 0, 0]), 10, 1)
	assert_eq(ChartLayout.open_sea_point(dist, 10, 1, []), Vector2i(9, 0))
	assert_eq(ChartLayout.open_sea_point(dist, 10, 1, [Rect2(7, 0, 3, 1)]), Vector2i(6, 0))


# --- Marks labels must keep clear of ---

func test_peak_mark_covers_the_whole_hill() -> void:
	var mark := ChartLayout.mark_rect(&"peak", Vector2(100, 100), 20.0)
	assert_true(mark.encloses(Rect2(88, 81, 24, 19)), "hill is 1.2 x size wide, 0.95 x size tall above its base")


func test_point_mark_is_centred_on_its_place() -> void:
	var mark := ChartLayout.mark_rect(&"waterfall", Vector2(50, 50), 12.0)
	assert_true(mark.has_point(Vector2(50, 50)))
	assert_almost_eq(mark.get_center(), Vector2(50, 50), Vector2(0.5, 0.5))


func test_label_steps_off_its_own_peak_mark() -> void:
	var mark := ChartLayout.mark_rect(&"peak", Vector2(100, 100), 24.0)
	var item := _item("lion", Vector2(100, 90))
	item["mark"] = mark
	var placed := LabelPlacer.place([item], Rect2(0, 0, 400, 400), [mark])
	assert_true(placed.has(&"lion"))
	assert_false((placed[&"lion"] as Rect2).intersects(mark))


# --- Map size on screen ---

func test_map_fits_a_narrow_window() -> void:
	var s := ChartLayout.fit_map(0.75, Vector2(500, 900), 840.0)
	assert_lte(s.x, 500.0)
	assert_lte(s.y, 900.0)
	assert_almost_eq(s.x / s.y, 0.75, 0.01)


func test_map_never_grows_past_its_maximum() -> void:
	var s := ChartLayout.fit_map(1.5, Vector2(4000, 3000), 840.0)
	assert_eq(s, Vector2(840, 560))
