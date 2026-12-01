extends GutTest

func test_open_sea_at_map_edge_is_below_water() -> void:
	assert_lt(PlaceholderHeights.height(480.0, 0.0), -2.0)
	assert_lt(PlaceholderHeights.height(0.0, -480.0), -2.0)

func test_island_centre_is_dry_land() -> void:
	assert_gt(PlaceholderHeights.height(0.0, 0.0), 2.0)

func test_main_hill_is_the_high_point() -> void:
	var hill := PlaceholderHeights.MAIN_HILL
	assert_gt(PlaceholderHeights.height(hill.x, hill.y), 50.0)

func test_beach_slopes_gently_into_the_sea() -> void:
	# Along the south beach the ground drops less than 1 m every 4 m.
	var prev := PlaceholderHeights.height(0.0, 300.0)
	for z in range(304, 400, 4):
		var h := PlaceholderHeights.height(0.0, float(z))
		assert_lt(prev - h, 1.0, "slope at z=%d" % z)
		prev = h
	assert_lt(prev, 0.0)

func test_mesa_has_a_lethal_cliff() -> void:
	var top := PlaceholderHeights.height(PlaceholderHeights.MESA.x, PlaceholderHeights.MESA.y)
	var foot := PlaceholderHeights.height(PlaceholderHeights.MESA.x + PlaceholderHeights.MESA_RADIUS + 12.0, PlaceholderHeights.MESA.y)
	assert_gt(top - foot, 25.0)

func test_bounds_are_one_kilometre_square() -> void:
	assert_eq(PlaceholderHeights.BOUNDS, Rect2(-500, -500, 1000, 1000))
