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
## Chart-pixel size of the small landmark symbols (see ChartPainter._draw_symbol).
const SYMBOL_CHART_PX := 16.0
const NO_SYMBOL_PX := 6.0
## The sketched-peak mark drawn by the markers layer is about this big on screen.
const SKETCH_MARK_PX := 22.0
const SYMBOL_KINDS := [&"waterfall", &"cave", &"crater", &"crater_lake"]

var geometry: ChartGeometry
var names := MapNames.new()
var fonts: ChartFonts
## Features sketched in the journal (matched by position; see map_screen).
var sketched := {}
## Screen rects of camps, cairns and the player: names keep clear of them too.
var extra_marks: Array[Rect2] = []
## id -> {rect: Rect2 (screen px), text, font, size, feature}
var _placed := {}
var _placed_for := []  # [size, dutch, extra_marks] the placement was made for
var _knockout := _make_knockout()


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
		# Knock the hill and tree marks out from under the name, then a paper halo.
		_knockout.bg_color = Color(ChartPainter.PAPER, 0.85 * alpha)
		_knockout.shadow_color = Color(ChartPainter.PAPER, 0.7 * alpha)
		draw_style_box(_knockout, r.grow_individual(2, -1, 2, -1))
		draw_string_outline(lab.font, pos, lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.size, 5, Color(ChartPainter.PAPER, 0.9 * alpha))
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
	_placed_for = []
	queue_redraw()


static func _make_knockout() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(6)
	box.shadow_size = 4
	return box


func _ensure_placement() -> void:
	if size.x < 100.0 or size.y < 100.0:
		return  # not laid out yet
	var key := [size, names.use_dutch, extra_marks.duplicate()]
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
		items.append({"id": f.id, "anchor": anchor, "size": ts, "priority": f.priority, "mark": _mark(f)})
		info[f.id] = {"text": text, "font": font, "size": fs, "feature": f}
	var placed := LabelPlacer.place(items, Rect2(Vector2(20, 20), size - Vector2(40, 40)), _blocked())
	_placed.clear()
	for id in placed:
		var lab: Dictionary = info[id]
		lab["rect"] = placed[id]
		_placed[id] = lab


## Screen rect of a place's own symbol (its hill for a peak).
func _mark(f: ChartFeature) -> Rect2:
	var at := chart_to_screen(geometry.proj.world_to_chart(f.world))
	var k := size.x / geometry.proj.chart_size.x
	if f.kind == &"peak":
		var hill_px := SKETCH_MARK_PX
		var base := geometry.proj.world_to_chart(f.world)
		for hill in geometry.hills:
			if hill.peak and (hill.pos as Vector2).distance_to(base) < 2.0:
				hill_px = maxf(hill_px, hill.size * k)
		return ChartLayout.mark_rect(&"peak", at, hill_px)
	return ChartLayout.mark_rect(f.kind, at, SYMBOL_CHART_PX * k if f.kind in SYMBOL_KINDS else NO_SYMBOL_PX)


## Frame pieces, camps, the player and every place's own symbol stay clear of lettering.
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
		out.append(_mark(f))
	out.append_array(extra_marks)
	return out
