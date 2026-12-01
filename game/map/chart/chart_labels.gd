class_name ChartLabels
extends Control
## Place names on the chart, drawn live on top of the cached layers so they can follow
## the reveal state and the Dutch-names setting. Positions are worked out once per
## display size / name setting (LabelPlacer) and reused.

const WATER_KINDS := [&"bay", &"lagoon_bay", &"lagoon", &"islet", &"seabed_illusion"]
const SIZE_MAJOR := 19
const SIZE_NORMAL := 16
const SIZE_SMALL := 14
const MAJOR_PEAK_M := 550.0

var geometry: ChartGeometry
var names := MapNames.new()
var fonts: ChartFonts
## Features sketched in the journal (matched by position; see map_screen).
var sketched := {}
## id -> {rect: Rect2 (screen px), text, font, size, feature}
var _placed := {}
var _placed_for := Vector3(-1, -1, -1)  # (width, height, dutch)


func _draw() -> void:
	if geometry == null or Game.reveal == null:
		return
	_ensure_placement()
	var mask := Game.reveal.mask
	for id in _placed:
		var lab: Dictionary = _placed[id]
		var f: ChartFeature = lab.feature
		var state := mask.get_state_at(f.world)
		var is_sketched := sketched.has(f.id) or Game.journal.has_entry(f.id)
		if not ChartInk.label_visible(state, is_sketched):
			continue
		var r: Rect2 = lab.rect
		var alpha := ChartInk.label_alpha(state, is_sketched)
		var pos := Vector2(r.position.x, r.end.y - r.size.y * 0.22)
		# A thin paper halo keeps names legible over hills and trees.
		draw_string_outline(lab.font, pos, lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.size, 4, Color(ChartPainter.PAPER, 0.75 * alpha))
		var color := Color(ChartPainter.INK, alpha)
		draw_string(lab.font, pos, lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.size, color)


func chart_to_screen(p: Vector2) -> Vector2:
	return p / geometry.proj.chart_size * size


## The chart feature within `radius` metres of a world point, or null.
func feature_near(world: Vector2, radius: float) -> ChartFeature:
	if geometry == null:
		return null
	var best: ChartFeature = null
	var best_d := radius
	for f in geometry.features:
		var d := f.world.distance_to(world)
		if d <= best_d:
			best = f
			best_d = d
	return best


func invalidate() -> void:
	_placed_for = Vector3(-1, -1, -1)
	queue_redraw()


func _ensure_placement() -> void:
	var key := Vector3(size.x, size.y, 1.0 if names.use_dutch else 0.0)
	if key == _placed_for:
		return
	_placed_for = key
	if fonts == null:
		fonts = ChartFonts.new()
	var items := []
	var info := {}
	for f in geometry.features:
		var font: Font = fonts.italic if f.kind in WATER_KINDS else fonts.roman
		var fs := SIZE_SMALL if f.kind == &"islet" else (SIZE_MAJOR if f.height_m >= MAJOR_PEAK_M else SIZE_NORMAL)
		var text := names.display_name(f)
		var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var anchor := chart_to_screen(geometry.proj.world_to_chart(f.world))
		if f.kind == &"peak":
			anchor.y -= 5.0
		items.append({"id": f.id, "anchor": anchor, "size": ts, "priority": f.priority})
		info[f.id] = {"text": text, "font": font, "size": fs, "feature": f}
	var placed := LabelPlacer.place(items, Rect2(Vector2(20, 20), size - Vector2(40, 40)), _blocked())
	_placed.clear()
	for id in placed:
		var lab: Dictionary = info[id]
		lab["rect"] = placed[id]
		_placed[id] = lab


## Frame pieces and every place's own symbol stay clear of lettering.
func _blocked() -> Array:
	var out := []
	var g := geometry
	var border := ChartPainter.BORDER * size.x / g.proj.chart_size.x + 4.0
	out.append(Rect2(Vector2.ZERO, Vector2(size.x, border)))
	out.append(Rect2(Vector2(0, size.y - border), Vector2(size.x, border)))
	out.append(Rect2(Vector2.ZERO, Vector2(border, size.y)))
	out.append(Rect2(Vector2(size.x - border, 0), Vector2(border, size.y)))
	for r: Rect2 in [g.cartouche, g.scale_box]:
		out.append(Rect2(chart_to_screen(r.position), chart_to_screen(r.end) - chart_to_screen(r.position)))
	var rc := chart_to_screen(g.rose_center)
	var rr := (chart_to_screen(Vector2(g.rose_radius, 0)) - chart_to_screen(Vector2.ZERO)).x * 1.1
	out.append(Rect2(rc - Vector2(rr, rr), Vector2(rr, rr) * 2.0))
	for f in g.features:
		var p := chart_to_screen(g.proj.world_to_chart(f.world))
		out.append(Rect2(p - Vector2(4, 8), Vector2(8, 10)))
	return out
