extends Control
## One sketchbook page per creature. Blank with a question mark until sketched.

var entry: SketchEntry


func _draw() -> void:
	if entry == null:
		return
	var font := UiStyle.handwriting()
	var sketched := Game.journal.has_entry(entry.id)
	var w := size.x
	if not sketched:
		draw_string(font, Vector2(0, size.y * 0.45), "?", HORIZONTAL_ALIGNMENT_CENTER, w, 160, UiStyle.FADED_INK)
		draw_string(font, Vector2(0, size.y * 0.6), tr("NOT_YET_SKETCHED"), HORIZONTAL_ALIGNMENT_CENTER, w, 30, UiStyle.FADED_INK)
		return
	draw_string(font, Vector2(40, 70), entry.display_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, 52, UiStyle.INK)
	if entry.latin_name != "":
		draw_string(font, Vector2(44, 112), entry.latin_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UiStyle.FADED_INK)
	if entry.status_key != "":
		draw_string(font, Vector2(w - 260, 70), tr(entry.status_key), HORIZONTAL_ALIGNMENT_LEFT, 220, 24, UiStyle.FADED_INK)
	if entry.id == &"dodo":
		_draw_dodo(Vector2(w * 0.5, size.y * 0.42), 1.6)
	if entry.text_key != "":
		draw_multiline_string(font, Vector2(40, size.y * 0.72), tr(entry.text_key), HORIZONTAL_ALIGNMENT_LEFT, w - 80, 26, -1, UiStyle.INK)


## A quick ink sketch of a dodo, side view, facing left.
func _draw_dodo(c: Vector2, s: float) -> void:
	var ink := UiStyle.INK
	var body := _ellipse(c, Vector2(70, 55) * s, 32)
	draw_polyline(body, ink, 2.5, true)
	var head := c + Vector2(-78, -62) * s
	draw_polyline(_ellipse(head, Vector2(24, 22) * s, 20), ink, 2.5, true)
	draw_line(c + Vector2(-55, -38) * s, head + Vector2(8, 18) * s, ink, 2.5)
	draw_line(c + Vector2(-38, -50) * s, head + Vector2(18, 8) * s, ink, 2.5)
	var beak := PackedVector2Array([head + Vector2(-18, -6) * s, head + Vector2(-62, 2) * s,
		head + Vector2(-66, 14) * s, head + Vector2(-56, 12) * s, head + Vector2(-16, 10) * s])
	draw_polyline(beak, ink, 2.5, true)
	draw_circle(head + Vector2(-4, -4) * s, 3.0 * s, ink)
	for i in 4:
		var t := c + Vector2(55 + i * 6, -30 + i * 10) * s
		draw_line(t, t + Vector2(26, -14 + i * 6) * s, ink, 2.0)
	for x in [-18.0, 18.0]:
		var top := c + Vector2(x, 50) * s
		var foot := top + Vector2(0, 42) * s
		draw_line(top, foot, ink, 3.0)
		draw_line(foot, foot + Vector2(-14, 4) * s, ink, 2.0)
		draw_line(foot, foot + Vector2(10, 4) * s, ink, 2.0)
	for i in 6:
		var a := c + Vector2(-30 + i * 12, -10 + (i % 2) * 8) * s
		draw_line(a, a + Vector2(10, 8) * s, Color(ink, 0.5), 1.0)


func _ellipse(c: Vector2, r: Vector2, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts
