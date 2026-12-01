extends Control
## Draws on top of the parchment: camps, cairns, sketched landmarks, surveyed cell
## outlines and the player. (The compass rose and place names are part of the chart.)

var bounds := Rect2(0, 0, 1, 1)
## Journal ids the chart already labels from data/*.json; these get no second label.
var chart_ids := {}

var _font: Font = load("res://map/fonts/IMFeENrm28P.ttf")


func world_to_map(world: Vector2) -> Vector2:
	return (world - bounds.position) / bounds.size * size


func _draw() -> void:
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
			var label := "" if chart_ids.has(s.entry.id) else s.entry.display_name()
			_draw_peak(world_to_map(Vector2(s.global_position.x, s.global_position.z)), label)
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
	if label != "":
		draw_string_outline(_font, p + Vector2(16, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(UiStyle.PARCHMENT, 0.75))
		draw_string(_font, p + Vector2(16, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiStyle.INK)


## Where _draw_peak writes a label next to a sketch mark at p.
func label_rect(p: Vector2, label: String) -> Rect2:
	var ts := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	return Rect2(p + Vector2(14, 6 - ts.y * 0.8), ts + Vector2(4, 4))


func _draw_player(p: Vector2, yaw: float) -> void:
	# yaw 0 faces -Z (north, up on the map).
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([p + fwd * 14.0, p - fwd * 8.0 + side * 8.0, p - fwd * 3.0, p - fwd * 8.0 - side * 8.0])
	draw_colored_polygon(pts, Color(0.6, 0.12, 0.08))
