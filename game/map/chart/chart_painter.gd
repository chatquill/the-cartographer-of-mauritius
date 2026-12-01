class_name ChartPainter
extends Control
## Draws one layer of the parchment chart from a ChartGeometry, in chart pixels.
## Rendered once into a texture (see ChartBuilder); never redrawn while playing.

enum Layer { CONTENT, COAST, RHUMBS, OVERLAY }

const INK := Color(0.2, 0.13, 0.07)
const PAPER := Color(0.93, 0.87, 0.72)
const RHUMB_BLACK := Color(0.2, 0.13, 0.07, 0.3)
const RHUMB_GREEN := Color(0.25, 0.42, 0.22, 0.3)
const RHUMB_RED := Color(0.62, 0.2, 0.12, 0.3)
const BORDER := 16.0

var geometry: ChartGeometry
var layer := Layer.CONTENT
var fonts: ChartFonts


func _draw() -> void:
	if geometry == null:
		return
	match layer:
		Layer.CONTENT: _draw_content()
		Layer.COAST: _draw_lines(geometry.coast, INK, 2.0)
		Layer.RHUMBS: _draw_rhumbs()
		Layer.OVERLAY: _draw_overlay()


# --- land and water ---

func _draw_content() -> void:
	var g := geometry
	for wl in g.water_lines:
		_draw_lines(wl.lines, Color(INK, wl.alpha), 1.0)
	for i in range(0, g.beach_dots.size()):
		draw_circle(g.beach_dots[i], 0.9, Color(INK, 0.7))
	if g.cliff_ticks.size() > 0:
		draw_multiline(g.cliff_ticks, INK, 1.0, true)
	if g.lake_hatch.size() > 0:
		draw_multiline(g.lake_hatch, Color(INK, 0.55), 0.8, true)
	_draw_lines(g.lakes, INK, 1.4)
	_draw_lines(g.rivers, INK, 1.0)
	for p in g.tufts:
		_draw_tuft(p)
	for p in g.trees:
		_draw_tree(p)
	for hill in g.hills:
		_draw_hill(hill.pos, hill.size, hill.peak)
	for s in g.symbols:
		_draw_symbol(s.kind, s.pos)


func _draw_lines(lines: Array, color: Color, width: float) -> void:
	for line: PackedVector2Array in lines:
		if line.size() >= 2:
			draw_polyline(line, color, width, true)


## A side-view hill, lit from the west: paper fill hides the hills behind it,
## hatching shades the east flank.
func _draw_hill(base: Vector2, size: float, peak: bool) -> void:
	var half := size * 0.6
	var height := size * (0.95 if peak else 0.62)
	var power := 1.0 if peak else 1.6
	var pts := PackedVector2Array()
	for k in 13:
		var x := -1.0 + k / 6.0
		pts.append(base + Vector2(x * half, -height * pow(1.0 - x * x, power)))
	draw_colored_polygon(pts, PAPER)
	draw_polyline(pts, INK, 1.3 if peak else 1.1, true)
	for k in 4:
		var x := 0.15 + k * 0.2
		var top := base + Vector2(x * half, -height * pow(1.0 - x * x, power))
		draw_line(top + Vector2(-0.5, 1.0), Vector2(top.x - half * 0.12, base.y - 0.5), Color(INK, 0.75), 0.8, true)


func _draw_tree(p: Vector2) -> void:
	draw_line(p + Vector2(0, 1.0), p + Vector2(0, 4.0), INK, 1.0, true)
	var crown := p + Vector2(0, -1.6)
	draw_circle(crown, 3.2, PAPER)
	draw_arc(crown, 3.2, 0.0, TAU, 12, INK, 1.0, true)
	# Shade on the east side, like the hills.
	draw_arc(crown, 1.9, -PI * 0.4, PI * 0.4, 6, Color(INK, 0.8), 1.0, true)


func _draw_tuft(p: Vector2) -> void:
	for d in [Vector2(-2.2, -3.0), Vector2(0, -4.0), Vector2(2.2, -3.0)]:
		draw_line(p, p + d, Color(INK, 0.85), 0.8, true)
	draw_line(p + Vector2(-3, 0.3), p + Vector2(3, 0.3), Color(INK, 0.6), 0.7, true)


func _draw_symbol(kind: StringName, p: Vector2) -> void:
	match kind:
		&"waterfall":
			for dx in [-2.5, 0.0, 2.5]:
				var pts := PackedVector2Array()
				for k in 6:
					pts.append(p + Vector2(dx + sin(k * 1.6) * 0.9, -6.0 + k * 2.4))
				draw_polyline(pts, INK, 0.9, true)
		&"cave":
			draw_arc(p, 4.5, PI, TAU, 10, INK, 1.4, true)
			draw_circle(p + Vector2(0, -1.0), 2.2, INK)
			draw_line(p + Vector2(-6, 0), p + Vector2(6, 0), INK, 1.0, true)
		&"crater", &"crater_lake":
			draw_arc(p, 5.5, 0.0, TAU, 18, INK, 1.3, true)
			for k in 12:
				var a := k * TAU / 12.0
				draw_line(p + Vector2.from_angle(a) * 5.5, p + Vector2.from_angle(a) * 8.0, Color(INK, 0.8), 0.8, true)
			if kind == &"crater_lake":
				for dy in [-2.5, 0.0, 2.5]:
					var dx := sqrt(maxf(0.0, 20.0 - dy * dy))
					draw_line(p + Vector2(-dx, dy), p + Vector2(dx, dy), Color(INK, 0.6), 0.8, true)


# --- rhumb lines ---

func _draw_rhumbs() -> void:
	var g := geometry
	var reach := g.proj.chart_size.length()
	_rhumb_star(g.rose_center, reach, 32)
	# A ring of secondary centres, as on charts of the period.
	var ring := maxf(g.proj.chart_size.x, g.proj.chart_size.y) * 0.42
	for k in 16:
		var c := g.rose_center + Vector2.from_angle(-PI / 2.0 + k * TAU / 16.0) * ring
		_rhumb_star(c, reach, 16)


func _rhumb_star(c: Vector2, reach: float, count: int) -> void:
	for k in count:
		var wind := k * (32 / count)
		var color := RHUMB_BLACK if wind % 4 == 0 else (RHUMB_GREEN if wind % 2 == 0 else RHUMB_RED)
		var dir := Vector2.from_angle(-PI / 2.0 + wind * TAU / 32.0)
		draw_line(c, c + dir * reach, color, 0.8, true)


# --- frame: border, rose, scale, cartouche ---

func _draw_overlay() -> void:
	_draw_border()
	_draw_rose(geometry.rose_center, geometry.rose_radius)
	_draw_scale()
	_draw_cartouche()


func _draw_border() -> void:
	var size := geometry.proj.chart_size
	var outer := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	var inner := outer.grow(-BORDER)
	draw_rect(outer, INK, false, 2.5)
	draw_rect(inner, INK, false, 1.0)
	var proj := geometry.proj
	# Latitude bands on the sides, longitude on top and bottom: alternate minutes filled.
	var lat_top := _lat_at(proj, size.y * 0.0)
	var lat_bot := _lat_at(proj, size.y)
	var lon_l := _lon_at(proj, 0.0)
	var lon_r := _lon_at(proj, size.x)
	_ticks(lat_top, lat_bot, outer.position.y, outer.end.y, true, outer, inner)
	_ticks(lon_l, lon_r, outer.position.x, outer.end.x, false, outer, inner)


## One band per whole arc-minute between v0 and v1 (degrees), every other one filled,
## with a degree label every few minutes. Vertical = latitude on the side edges.
func _ticks(v0: float, v1: float, p0: float, p1: float, vertical: bool, outer: Rect2, inner: Rect2) -> void:
	var lo := minf(v0, v1) * 60.0
	var hi := maxf(v0, v1) * 60.0
	var label_step := 1
	for s in [1, 2, 5, 10, 15, 30, 60]:
		label_step = s
		if (hi - lo) / s <= 8.0:
			break
	var m := floori(lo)
	while m <= ceili(hi):
		var a := clampf(remap(m / 60.0, v0, v1, p0, p1), minf(p0, p1), maxf(p0, p1))
		var b := clampf(remap((m + 1) / 60.0, v0, v1, p0, p1), minf(p0, p1), maxf(p0, p1))
		_band(minf(a, b), maxf(a, b), posmod(m, 2) == 0, vertical, outer, inner)
		if posmod(m, label_step) == 0 and fonts:
			var text := _dms(m)
			var font := fonts.italic
			var fs := 20
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var inner_edge := BORDER + 6.0
			if vertical and a > inner_edge + 20.0 and a < geometry.proj.chart_size.y - inner_edge - 20.0:
				draw_string(font, Vector2(inner_edge, a - 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
			elif not vertical and a > inner_edge + w and a < geometry.proj.chart_size.x - inner_edge - w:
				draw_string(font, Vector2(a + 3.0, inner_edge + fs), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
		m += 1


func _band(a: float, b: float, filled: bool, vertical: bool, outer: Rect2, inner: Rect2) -> void:
	if vertical:
		for x in [outer.position.x, inner.end.x]:
			if filled:
				draw_rect(Rect2(x, a, BORDER, b - a), Color(INK, 0.85))
			draw_line(Vector2(x, a), Vector2(x + BORDER, a), INK, 0.8)
	else:
		for y in [outer.position.y, inner.end.y]:
			if filled:
				draw_rect(Rect2(a, y, b - a, BORDER), Color(INK, 0.85))
			draw_line(Vector2(a, y), Vector2(a, y + BORDER), INK, 0.8)


static func _dms(minutes: int) -> String:
	var a := absi(minutes)
	return "%d°%02d′" % [a / 60, a % 60]


static func _lat_at(proj: ChartProjection, y: float) -> float:
	var w := proj.chart_to_world(Vector2(proj.chart_size.x * 0.5, y))
	return GeoCoords.world_to_latlon(Vector3(w.x, 0, w.y))[0]


static func _lon_at(proj: ChartProjection, x: float) -> float:
	var w := proj.chart_to_world(Vector2(x, proj.chart_size.y * 0.5))
	return GeoCoords.world_to_latlon(Vector3(w.x, 0, w.y))[1]


func _draw_rose(c: Vector2, r: float) -> void:
	draw_circle(c, r * 0.36, PAPER)
	draw_arc(c, r * 1.02, 0.0, TAU, 64, INK, 1.4, true)
	draw_arc(c, r * 0.94, 0.0, TAU, 64, INK, 0.8, true)
	for k in 32:
		var a := -PI / 2.0 + k * TAU / 32.0
		draw_line(c + Vector2.from_angle(a) * r * 0.94, c + Vector2.from_angle(a) * r * 1.02, INK, 0.8, true)
	# Quarter winds, half winds, then the eight main winds on top.
	for pass_i in 3:
		for k in 32:
			var level := 2 if k % 4 == 0 else (1 if k % 2 == 0 else 0)
			if level != pass_i:
				continue
			var len: float = r * [0.55, 0.72, 0.92][level]
			var wide: float = r * [0.045, 0.07, 0.1][level]
			var a := -PI / 2.0 + k * TAU / 32.0
			var tip := c + Vector2.from_angle(a) * len
			var side := Vector2.from_angle(a + PI / 2.0) * wide
			var mid := c + Vector2.from_angle(a) * r * 0.16
			var dark: Color = [RHUMB_RED, RHUMB_GREEN, INK][level]
			draw_colored_polygon(PackedVector2Array([tip, mid + side, c]), Color(dark, 1.0))
			draw_colored_polygon(PackedVector2Array([tip, mid - side, c]), PAPER)
			draw_polyline(PackedVector2Array([c, mid + side, tip, mid - side, c]), INK, 0.9, true)
	draw_circle(c, r * 0.06, INK)
	_draw_fleur(c + Vector2(0, -r * 1.02), r * 0.22)
	# A cross marks east, toward the Holy Land, as on many charts of the time.
	var e := c + Vector2(r * 1.1, 0)
	draw_line(e + Vector2(0, -r * 0.08), e + Vector2(0, r * 0.08), INK, 1.6, true)
	draw_line(e + Vector2(-r * 0.05, 0), e + Vector2(r * 0.05, 0), INK, 1.6, true)


func _draw_fleur(base: Vector2, s: float) -> void:
	var mid := PackedVector2Array([base, base + Vector2(-s * 0.22, -s * 0.55), base + Vector2(0, -s * 1.1), base + Vector2(s * 0.22, -s * 0.55)])
	draw_colored_polygon(mid, INK)
	for side in [-1.0, 1.0]:
		var petal := PackedVector2Array()
		for k in 8:
			var t := k / 7.0
			petal.append(base + Vector2(side * s * (0.12 + 0.5 * sin(t * PI * 0.9)), -s * (0.15 + 0.6 * t) + s * 0.25 * t * t))
		draw_polyline(petal, INK, 1.4, true)
	draw_line(base + Vector2(-s * 0.35, -s * 0.12), base + Vector2(s * 0.35, -s * 0.12), INK, 1.4, true)


func _draw_scale() -> void:
	var box := geometry.scale_box
	var miles: float = geometry.scale_bar.x
	var length: float = geometry.scale_bar.y
	var x0 := box.position.x + 20.0
	var y := box.position.y + box.size.y * 0.62
	var parts := 4
	var seg := length / parts
	for k in parts:
		var r := Rect2(x0 + k * seg, y, seg, 9.0)
		if k % 2 == 0:
			draw_rect(r, INK)
		draw_rect(r, INK, false, 1.0)
	# Dividers standing on the first part.
	var hinge := Vector2(x0 + seg * 0.5, y - box.size.y * 0.42)
	draw_line(hinge, Vector2(x0, y), INK, 1.2, true)
	draw_line(hinge, Vector2(x0 + seg, y), INK, 1.2, true)
	draw_circle(hinge, 2.2, INK)
	if fonts:
		var fs := 24
		draw_string(fonts.italic, Vector2(x0 + seg * 1.3, y - 6.0), tr("MAP_SCALE_UNITS"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
		draw_string(fonts.roman, Vector2(x0 - 4.0, y + 9.0 + fs), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
		draw_string(fonts.roman, Vector2(x0 + length - 6.0, y + 9.0 + fs), _miles_text(miles), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)


static func _miles_text(miles: float) -> String:
	if is_equal_approx(miles, 0.25):
		return "¼"
	if is_equal_approx(miles, 0.5):
		return "½"
	return str(int(miles))


func _draw_cartouche() -> void:
	var r := geometry.cartouche
	var roll := r.size.y * 0.32
	var band := Rect2(r.position + Vector2(roll, 0), r.size - Vector2(roll * 2.0, 0))
	draw_rect(band, PAPER)
	draw_rect(band, INK, false, 1.6)
	draw_rect(band.grow(-5.0), INK, false, 0.8)
	# Rolled ends of the scroll.
	for side in [-1.0, 1.0]:
		var c := Vector2(band.position.x if side < 0 else band.end.x, band.get_center().y)
		draw_circle(c, roll, PAPER)
		var pts := PackedVector2Array()
		for k in 40:
			var t := k / 39.0
			pts.append(c + Vector2.from_angle(side * (t * TAU * 1.6) - PI / 2.0) * roll * (1.0 - t * 0.7))
		draw_polyline(pts, INK, 1.2, true)
		draw_line(c + Vector2(0, -roll), Vector2(c.x, band.position.y), INK, 1.2)
		draw_line(c + Vector2(0, roll), Vector2(c.x, band.end.y), INK, 1.2)
	if fonts == null:
		return
	var title := tr("MAP_CARTOUCHE_TITLE")
	var fs := int(band.size.y * 0.42)
	var w := fonts.small_caps.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while w > band.size.x - 24.0 and fs > 10:
		fs -= 1
		w = fonts.small_caps.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(fonts.small_caps, Vector2(band.get_center().x - w * 0.5, band.position.y + band.size.y * 0.52), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
	var year := tr("MAP_CARTOUCHE_YEAR")
	var ys := int(fs * 0.6)
	var yw := fonts.italic.get_string_size(year, HORIZONTAL_ALIGNMENT_LEFT, -1, ys).x
	draw_string(fonts.italic, Vector2(band.get_center().x - yw * 0.5, band.position.y + band.size.y * 0.86), year, HORIZONTAL_ALIGNMENT_LEFT, -1, ys, INK)
