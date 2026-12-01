extends Control
## Draws on top of the parchment: compass rose, camps, cairns, sketched landmarks,
## surveyed cell outlines and the player.

var bounds := Rect2(0, 0, 1, 1)


func world_to_map(world: Vector2) -> Vector2:
	return (world - bounds.position) / bounds.size * size


func _draw() -> void:
	_draw_compass_rose(Vector2(size.x - 70, 70), 46.0)
	if Game.reveal == null:
		return
	for cell in Game.reveal.cells():
		if Game.reveal.is_surveyed(cell.id):
			_draw_dotted_polygon(cell.polygon)
	for id in Game.journal.travel_points:
		if Game.travel_positions.has(id):
			var p: Vector3 = Game.travel_positions[id]
			_draw_camp(world_to_map(Vector2(p.x, p.z)))
	for node in get_tree().get_nodes_in_group(Sketchable.GROUP):
		var s := node as Sketchable
		if s and s.entry and s.entry.kind == Journal.Kind.LANDMARK and Game.journal.has_entry(s.entry.id):
			_draw_peak(world_to_map(Vector2(s.global_position.x, s.global_position.z)), s.entry.display_name())
	if Game.player and is_instance_valid(Game.player):
		var pp := Game.player.global_position
		_draw_player(world_to_map(Vector2(pp.x, pp.z)), Game.player.get_look_yaw())


func _draw_dotted_polygon(poly: PackedVector2Array) -> void:
	for i in poly.size():
		var a := world_to_map(poly[i])
		var b := world_to_map(poly[(i + 1) % poly.size()])
		draw_dashed_line(a, b, Color(UiStyle.INK, 0.5), 2.0, 6.0)


func _draw_camp(p: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -12), p + Vector2(10, 6), p + Vector2(-10, 6)]), UiStyle.INK)
	draw_line(p + Vector2(-14, 7), p + Vector2(14, 7), UiStyle.INK, 2.0)


func _draw_peak(p: Vector2, label: String) -> void:
	var pts := PackedVector2Array([p + Vector2(-12, 6), p + Vector2(0, -10), p + Vector2(12, 6)])
	draw_polyline(pts, UiStyle.INK, 2.0, true)
	draw_line(p + Vector2(0, -10), p + Vector2(5, 6), UiStyle.INK, 1.0)
	draw_string(UiStyle.handwriting(), p + Vector2(16, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiStyle.INK)


func _draw_player(p: Vector2, yaw: float) -> void:
	# yaw 0 faces -Z (north, up on the map).
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([p + fwd * 14.0, p - fwd * 8.0 + side * 8.0, p - fwd * 3.0, p - fwd * 8.0 - side * 8.0])
	draw_colored_polygon(pts, Color(0.6, 0.12, 0.08))


func _draw_compass_rose(c: Vector2, r: float) -> void:
	draw_arc(c, r * 0.7, 0.0, TAU, 40, UiStyle.INK, 1.5, true)
	for i in 8:
		var a := -PI / 2.0 + i * PI / 4.0
		var len := r if i % 2 == 0 else r * 0.6
		var tip := c + Vector2.from_angle(a) * len
		var l := c + Vector2.from_angle(a + PI / 2.0) * 5.0
		var rr := c + Vector2.from_angle(a - PI / 2.0) * 5.0
		draw_colored_polygon(PackedVector2Array([tip, l, c]), UiStyle.INK)
		draw_polyline(PackedVector2Array([tip, rr, c]), UiStyle.INK, 1.0)
	draw_string(UiStyle.handwriting(), c + Vector2(-7, -r - 6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiStyle.INK)
