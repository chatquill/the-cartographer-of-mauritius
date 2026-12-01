extends GutTest

func _square_cell(id: StringName, region: StringName) -> SurveyCell:
	var c := SurveyCell.new()
	c.id = id
	c.region_id = region
	c.polygon = PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 40), Vector2(0, 40)])
	return c

func test_contains_point() -> void:
	var c := _square_cell(&"a", &"r1")
	assert_true(c.contains(Vector2(10, 10)))
	assert_false(c.contains(Vector2(50, 10)))

func test_invalid_without_three_points() -> void:
	var c := SurveyCell.new()
	c.polygon = PackedVector2Array([Vector2.ZERO, Vector2.ONE])
	assert_false(c.is_valid())
	assert_true(_square_cell(&"a", &"r").is_valid())
