extends GutTest
## Projection, contour tracing and distance field for the parchment chart.


# --- ChartProjection ---

func test_projection_maps_corners_of_any_extent() -> void:
	# A tall slice and a wide island must both land on the chart edges.
	for bounds in [Rect2(12288, 8192, 12288, 16384), Rect2(-30000, -25000, 65000, 47000)]:
		var proj := ChartProjection.new(bounds, 1600)
		assert_almost_eq(proj.world_to_chart(bounds.position), Vector2.ZERO, Vector2(0.01, 0.01))
		assert_almost_eq(proj.world_to_chart(bounds.end), proj.chart_size, Vector2(0.01, 0.01))


func test_projection_keeps_aspect_and_long_side() -> void:
	var tall := ChartProjection.new(Rect2(0, 0, 1000, 2000), 1600)
	assert_eq(tall.chart_size, Vector2(800, 1600))
	var wide := ChartProjection.new(Rect2(0, 0, 3000, 1500), 1600)
	assert_eq(wide.chart_size, Vector2(1600, 800))
	assert_almost_eq(wide.metres_per_pixel(), 3000.0 / 1600.0, 0.001)


func test_projection_round_trips() -> void:
	var proj := ChartProjection.new(Rect2(-500, 300, 4000, 3000), 1200)
	var w := Vector2(1234, 2345)
	assert_almost_eq(proj.chart_to_world(proj.world_to_chart(w)), w, Vector2(0.01, 0.01))


func test_projection_north_is_up() -> void:
	# World -Z is north; the chart's y grows downward, so a more northern point has smaller y.
	var proj := ChartProjection.new(Rect2(0, 0, 1000, 1000), 500)
	assert_lt(proj.world_to_chart(Vector2(500, 100)).y, proj.world_to_chart(Vector2(500, 900)).y)


func test_projection_grid_to_chart_uses_sample_centres() -> void:
	var proj := ChartProjection.new(Rect2(0, 0, 1000, 1000), 500)
	# A 10 x 10 grid: grid unit 0.5 is the first sample's centre, 10 the far edge.
	assert_eq(proj.grid_to_chart(Vector2(10, 10), Vector2i(10, 10)), Vector2(500, 500))
	assert_eq(proj.grid_to_chart(Vector2(5, 0), Vector2i(10, 10)), Vector2(250, 0))


# --- ContourTracer ---

func _bump_grid() -> PackedFloat32Array:
	# 3 x 3 with only the centre above the iso level.
	return PackedFloat32Array([-1, -1, -1, -1, 1, -1, -1, -1, -1])


func test_contour_around_single_high_sample_is_one_closed_loop() -> void:
	var segs := ContourTracer.segments(_bump_grid(), 3, 3, 0.0)
	assert_eq(segs.size(), 8, "4 segments, 2 points each")
	var lines := ContourTracer.chain(segs)
	assert_eq(lines.size(), 1)
	var line: PackedVector2Array = lines[0]
	assert_eq(line.size(), 5, "closed loop repeats its first point")
	assert_almost_eq(line[0], line[line.size() - 1], Vector2(0.001, 0.001))


func test_contour_crosses_halfway_between_samples() -> void:
	var segs := ContourTracer.segments(_bump_grid(), 3, 3, 0.0)
	# The crossing between centre (1.5, 1.5) and its left neighbour (0.5, 1.5) is at x = 1.0.
	var found := false
	for p in segs:
		if is_equal_approx(p.x, 1.0) and is_equal_approx(p.y, 1.5):
			found = true
	assert_true(found)


func test_flat_grid_has_no_contour() -> void:
	var flat := PackedFloat32Array()
	flat.resize(16)
	flat.fill(5.0)
	assert_eq(ContourTracer.segments(flat, 4, 4, 0.0).size(), 0)


func test_open_contour_chains_into_one_polyline() -> void:
	# Left column high: a straight shore running top to bottom.
	var g := PackedFloat32Array([1, -1, -1, 1, -1, -1, 1, -1, -1, 1, -1, -1])
	var lines := ContourTracer.chain(ContourTracer.segments(g, 3, 4, 0.0))
	assert_eq(lines.size(), 1)
	assert_eq((lines[0] as PackedVector2Array).size(), 4)


# --- DistanceField ---

func test_distance_is_zero_on_mask_and_grows_away() -> void:
	var mask := PackedByteArray([1, 0, 0, 0, 0])
	var d := DistanceField.from_mask(mask, 5, 1)
	assert_eq(d[0], 0.0)
	for i in range(1, 5):
		assert_almost_eq(d[i], float(i), 0.05)


func test_distance_diagonal_is_about_root_two() -> void:
	var mask := PackedByteArray([1, 0, 0, 0])
	var d := DistanceField.from_mask(mask, 2, 2)
	assert_almost_eq(d[3], sqrt(2.0), 0.1)


func test_distance_with_empty_mask_is_large() -> void:
	var d := DistanceField.from_mask(PackedByteArray([0, 0, 0, 0]), 2, 2)
	assert_gt(d[0], 100.0)
