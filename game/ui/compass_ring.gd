extends Control
## Small compass-rose ring that fills back up as the player heals.

var fill := 1.0


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 4.0
	draw_arc(c, r, 0.0, TAU, 48, Color(0, 0, 0, 0.35), 6.0, true)
	draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * fill, 48, UiStyle.PARCHMENT, 4.0, true)
	for i in 4:
		var a := -PI / 2.0 + i * PI / 2.0
		var tip := c + Vector2.from_angle(a) * (r - 8.0)
		var left := c + Vector2.from_angle(a + PI / 2.0) * 4.0
		var right := c + Vector2.from_angle(a - PI / 2.0) * 4.0
		draw_colored_polygon(PackedVector2Array([tip, left, c, right]), UiStyle.PARCHMENT)
