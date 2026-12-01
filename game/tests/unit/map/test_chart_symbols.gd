extends GutTest
## Where hills, trees, marsh tufts and lakes go on the chart.


func _grid(w: int, h: int, value: float) -> PackedFloat32Array:
	var g := PackedFloat32Array()
	g.resize(w * h)
	g.fill(value)
	return g


# --- HillPlacer ---

func test_low_land_gets_no_hills() -> void:
	assert_eq(HillPlacer.place(_grid(20, 20, 20.0), 20, 20, 4, []).size(), 0)


func test_one_bump_gives_one_hill_on_its_top() -> void:
	var g := _grid(20, 20, 5.0)
	g[10 * 20 + 7] = 400.0
	var hills := HillPlacer.place(g, 20, 20, 4, [])
	assert_eq(hills.size(), 1)
	assert_eq(hills[0].pos, Vector2(7.5, 10.5))


func test_taller_hill_is_drawn_bigger() -> void:
	var g := _grid(40, 10, 5.0)
	g[5 * 40 + 5] = 150.0
	g[5 * 40 + 30] = 700.0
	var hills := HillPlacer.place(g, 40, 10, 4, [])
	assert_eq(hills.size(), 2)
	var small: Dictionary = hills[0] if hills[0].height < hills[1].height else hills[1]
	var big: Dictionary = hills[1] if small == hills[0] else hills[0]
	assert_gt(big.size, small.size)


func test_hills_keep_their_distance_and_draw_back_to_front() -> void:
	var g := _grid(30, 30, 0.0)
	for i in g.size():
		g[i] = 200.0 + (i % 7) * 30.0 + (i / 30) * 3.0
	var hills := HillPlacer.place(g, 30, 30, 4, [])
	assert_gt(hills.size(), 3)
	for i in hills.size():
		for j in range(i + 1, hills.size()):
			assert_gt((hills[i].pos as Vector2).distance_to(hills[j].pos), 4.0 * HillPlacer.MIN_GAP - 0.01)
		if i > 0:
			assert_gte(hills[i].pos.y, hills[i - 1].pos.y, "sorted north to south for overlap")


func test_named_peak_replaces_nearby_generic_hills() -> void:
	var g := _grid(20, 20, 5.0)
	g[10 * 20 + 10] = 500.0
	var hills := HillPlacer.place(g, 20, 20, 4, [Vector2(11.0, 10.0)])
	assert_eq(hills.size(), 1)
	assert_true(hills[0].peak)
	assert_eq(hills[0].pos, Vector2(11.0, 10.0))


# --- TreeScatter ---

func test_trees_only_on_land() -> void:
	var land := PackedByteArray()
	land.resize(40 * 40)
	for i in land.size():
		land[i] = 1 if (i % 40) < 20 else 0
	var forest := _grid(40, 40, 1.0)
	var trees := TreeScatter.scatter(land, forest, 40, 40, 3.0, 7)
	assert_gt(trees.size(), 10)
	for t in trees:
		assert_lt(t.x, 20.0)


func test_trees_denser_in_forest_and_deterministic() -> void:
	var land := PackedByteArray()
	land.resize(60 * 30)
	land.fill(1)
	var forest := _grid(60, 30, 0.0)
	for i in forest.size():
		forest[i] = 1.0 if (i % 60) < 30 else 0.0
	var trees := TreeScatter.scatter(land, forest, 60, 30, 3.0, 7)
	var west := 0
	for t in trees:
		if t.x < 30.0:
			west += 1
	assert_gt(west, (trees.size() - west) * 2)
	assert_eq(trees, TreeScatter.scatter(land, forest, 60, 30, 3.0, 7))


# --- WaterFeatures ---

func test_inland_lake_kept_and_sea_excluded() -> void:
	# 6 x 3: sea on the left (h < 0, water), a lake on high ground at x = 4.
	var w := 6
	var water := PackedByteArray([1, 0, 0, 0, 1, 0, 1, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0])
	var heights := PackedFloat32Array([-5, 3, 50, 50, 50, 50, -5, 3, 50, 50, 50, 50, -5, 3, 50, 50, 50, 50])
	var lakes := WaterFeatures.inland_lakes(water, heights, w, 3, [], 1.0)
	assert_eq(lakes[0], 0, "sea is not a lake")
	assert_eq(lakes[4], 1)
	assert_eq(lakes[10], 1)


func test_lake_touching_a_reservoir_point_is_removed() -> void:
	var water := PackedByteArray([1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 1])
	var heights := _grid(5, 3, 100.0)
	var lakes := WaterFeatures.inland_lakes(water, heights, 5, 3, [Vector2(1.5, 0.5)], 1.0)
	assert_eq(lakes[0], 0)
	assert_eq(lakes[1], 0)
	assert_eq(lakes[5], 0)
	assert_eq(lakes[14], 1, "a different lake stays")
