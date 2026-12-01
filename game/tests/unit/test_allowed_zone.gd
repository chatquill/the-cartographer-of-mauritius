extends GutTest

var zone: AllowedZone

func before_each() -> void:
	zone = AllowedZone.new(PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 20), Vector2(0, 20)]))

func test_contains() -> void:
	assert_true(zone.contains(Vector2(5, 5)))
	assert_false(zone.contains(Vector2(25, 5)))

func test_clamp_inside_is_unchanged() -> void:
	assert_eq(zone.clamp_point(Vector2(5, 5)), Vector2(5, 5))

func test_clamp_outside_lands_inside() -> void:
	var p := zone.clamp_point(Vector2(50, 10))
	assert_true(zone.contains(p))
	assert_almost_eq(p.x, 20.0, 1.0)

func test_random_points_are_inside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 50:
		assert_true(zone.contains(zone.random_point(rng)))

func test_centroid() -> void:
	assert_eq(zone.centroid(), Vector2(10, 10))
