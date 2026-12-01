class_name ChartGeometry
extends RefCounted
## Everything the parchment chart draws, worked out once from the terrain grids and
## the data files, in chart pixels. Pure data: safe to build on a worker thread.

## Grid cells per relief block (one hill at most per block).
const HILL_SPACING := 8
const TREE_SPACING := 4.2
const TUFT_SPACING := 2.0
## Water-lining off the coast: distance in grid cells and ink strength.
const WATER_LINES := [[0.9, 0.55], [1.8, 0.4], [2.9, 0.28], [4.3, 0.18]]
const LAKE_MIN_HEIGHT := 1.0
## Only rivers wider than this (metres) get double lines on the chart.
const RIVER_MIN_WIDTH := 8.0
const FOREST_MIN := 0.35
const WETLAND_MIN := 0.4
const CLIFF_MIN := 0.15
const BEACH_MIN := 0.2
const CORNER_FRAC := 0.32

var proj: ChartProjection
var grid_size: Vector2i

var coast: Array[PackedVector2Array] = []
var water_lines: Array = []          # [{lines: Array[PackedVector2Array], alpha: float}]
var lakes: Array[PackedVector2Array] = []
var lake_hatch := PackedVector2Array()  # segment pairs
var rivers: Array[PackedVector2Array] = []
var hills: Array[Dictionary] = []    # {pos, size (px), peak}
var trees := PackedVector2Array()
var tufts := PackedVector2Array()
var cliff_ticks := PackedVector2Array()  # segment pairs
var beach_dots := PackedVector2Array()
var symbols: Array[Dictionary] = []  # {kind, pos}
var features: Array[ChartFeature] = []

var rose_center := Vector2.ZERO
var rose_radius := 0.0
var cartouche := Rect2()
var scale_box := Rect2()
var scale_bar := Vector2.ZERO        # (miles, px)


## grids: {heights, water, river, forest, wetland, cliff, beach} as PackedFloat32Array
## (w * h, masks 0..1; any may be empty). modern_water: world points of reservoirs.
static func build(projection: ChartProjection, w: int, h: int, grids: Dictionary, feats: Array[ChartFeature], modern_water: PackedVector2Array) -> ChartGeometry:
	var g := ChartGeometry.new()
	g.proj = projection
	g.grid_size = Vector2i(w, h)
	g.features = feats
	var heights: PackedFloat32Array = grids.heights
	var land := PackedByteArray()
	land.resize(w * h)
	for i in land.size():
		land[i] = 1 if heights[i] > 0.0 else 0

	g.coast = g._lines(ContourTracer.segments(heights, w, h, 0.0))
	var sea_dist := DistanceField.from_mask(land, w, h)
	for wl in WATER_LINES:
		g.water_lines.append({"lines": g._lines(ContourTracer.segments(sea_dist, w, h, wl[0])), "alpha": wl[1]})

	var open := land.duplicate()  # land free for trees and tufts
	g._build_lakes(grids, heights, w, h, modern_water, open)
	g._build_rivers(grids, heights, w, h, open)
	g._build_hills(heights, w, h, open)
	g._build_shore(grids, heights, w, h)
	var forest: PackedFloat32Array = grids.get("forest", PackedFloat32Array())
	if forest.size() != w * h:
		forest = PackedFloat32Array()
		forest.resize(w * h)
	var wet: PackedFloat32Array = grids.get("wetland", PackedFloat32Array())
	if wet.size() == w * h:
		var wet_land := PackedByteArray()
		wet_land.resize(w * h)
		for i in wet.size():
			wet_land[i] = 1 if wet[i] >= WETLAND_MIN and heights[i] > -1.0 else 0
			if wet_land[i]:
				open[i] = 0
		for p in TreeScatter.scatter(wet_land, _ones(w * h), w, h, TUFT_SPACING, 11):
			g.tufts.append(g._px(p))
	for p in TreeScatter.scatter(open, _threshold(forest, FOREST_MIN), w, h, TREE_SPACING, 7):
		g.trees.append(g._px(p))
	g._build_symbols()
	g._build_frame(land, sea_dist, w, h)
	return g


func _px(grid_pos: Vector2) -> Vector2:
	return proj.grid_to_chart(grid_pos, grid_size)


func _lines(segs: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for line in ContourTracer.chain(segs):
		var px := PackedVector2Array()
		px.resize(line.size())
		for i in line.size():
			px[i] = _px(line[i])
		out.append(px)
	return out


func _build_lakes(grids: Dictionary, heights: PackedFloat32Array, w: int, h: int, modern_water: PackedVector2Array, open: PackedByteArray) -> void:
	var water_f: PackedFloat32Array = grids.get("water", PackedFloat32Array())
	if water_f.size() != w * h:
		return
	var water := PackedByteArray()
	water.resize(w * h)
	for i in water.size():
		water[i] = 1 if water_f[i] >= 0.5 else 0
	var drops := []
	for p in modern_water:
		drops.append(proj.chart_to_grid(proj.world_to_chart(p), grid_size))
	var lake := WaterFeatures.inland_lakes(water, heights, w, h, drops, LAKE_MIN_HEIGHT)
	var field := PackedFloat32Array()
	field.resize(w * h)
	for i in lake.size():
		field[i] = lake[i]
		if lake[i]:
			open[i] = 0
	lakes = _lines(ContourTracer.segments(field, w, h, 0.5))
	# Horizontal hatching inside lakes, every other row.
	for y in range(0, h, 2):
		var x := 0
		while x < w:
			if lake[y * w + x] == 0:
				x += 1
				continue
			var x0 := x
			while x < w and lake[y * w + x]:
				x += 1
			if x - x0 >= 2:
				lake_hatch.append(_px(Vector2(x0 + 0.8, y + 0.5)))
				lake_hatch.append(_px(Vector2(x - 0.8, y + 0.5)))


func _build_rivers(grids: Dictionary, heights: PackedFloat32Array, w: int, h: int, open: PackedByteArray) -> void:
	var river: PackedFloat32Array = grids.get("river", PackedFloat32Array())
	if river.size() != w * h:
		return
	var cell_m := proj.world_bounds.size.x / w
	var iso := clampf(RIVER_MIN_WIDTH / cell_m, 0.03, 0.45)
	# Widen by one cell so a thin river doesn't break into dots on the coarse grid.
	var field := _dilate(river, w, h)
	for i in field.size():
		if heights[i] <= 0.0:
			field[i] = 0.0  # rivers end at the coast
		elif field[i] > iso:
			open[i] = 0
	rivers = _lines(ContourTracer.segments(field, w, h, iso))


func _build_hills(heights: PackedFloat32Array, w: int, h: int, open: PackedByteArray) -> void:
	var peaks := []
	for f in features:
		if f.kind == &"peak":
			peaks.append(proj.chart_to_grid(proj.world_to_chart(f.world), grid_size))
	var cell_px := proj.chart_size.x / w
	for hill in HillPlacer.place(heights, w, h, HILL_SPACING, peaks):
		hills.append({"pos": _px(hill.pos), "size": hill.size * cell_px, "peak": hill.peak})
		# Keep trees off the hill's face.
		var r := ceili(hill.size * 0.6)
		var c := Vector2i(hill.pos)
		for y in range(maxi(0, c.y - r), mini(h, c.y + 1)):
			for x in range(maxi(0, c.x - r), mini(w, c.x + r + 1)):
				open[y * w + x] = 0


func _build_shore(grids: Dictionary, heights: PackedFloat32Array, w: int, h: int) -> void:
	var cliff: PackedFloat32Array = grids.get("cliff", PackedFloat32Array())
	var beach: PackedFloat32Array = grids.get("beach", PackedFloat32Array())
	var has_cliff := cliff.size() == w * h
	var has_beach := beach.size() == w * h
	if not has_cliff and not has_beach:
		return
	var cell_px := proj.chart_size.x / w
	for line in ContourTracer.chain(ContourTracer.segments(heights, w, h, 0.0)):
		for i in range(0, line.size() - 1, 1):
			var mid := (line[i] + line[i + 1]) * 0.5
			var cx := clampi(floori(mid.x), 0, w - 1)
			var cy := clampi(floori(mid.y), 0, h - 1)
			var k := cy * w + cx
			var along := (line[i + 1] - line[i]).normalized()
			var to_land := _uphill(heights, w, h, cx, cy, along)
			if has_cliff and cliff[k] >= CLIFF_MIN:
				cliff_ticks.append(_px(mid))
				cliff_ticks.append(_px(mid) + to_land * cell_px * 1.1)
			elif has_beach and beach[k] >= BEACH_MIN and i % 2 == 0:
				beach_dots.append(_px(mid) - to_land * cell_px * 0.6)


## Unit vector (chart space) across the coast segment, pointing to higher ground.
func _uphill(heights: PackedFloat32Array, w: int, h: int, x: int, y: int, along: Vector2) -> Vector2:
	var n := Vector2(-along.y, along.x)
	var gx := heights[y * w + mini(x + 1, w - 1)] - heights[y * w + maxi(x - 1, 0)]
	var gy := heights[mini(y + 1, h - 1) * w + x] - heights[maxi(y - 1, 0) * w + x]
	return n if n.dot(Vector2(gx, gy)) >= 0.0 else -n


func _build_symbols() -> void:
	for f in features:
		if f.kind in [&"waterfall", &"cave", &"crater", &"crater_lake"]:
			symbols.append({"kind": f.kind, "pos": proj.world_to_chart(f.world)})


func _build_frame(land: PackedByteArray, sea_dist: PackedFloat32Array, w: int, h: int) -> void:
	var size := proj.chart_size
	var long_side := maxf(size.x, size.y)
	var pad := long_side * 0.03
	var cart_corner := ChartLayout.emptiest_corner(land, w, h, CORNER_FRAC, [])
	var cart_size := Vector2(minf(size.x * 0.42, long_side * 0.3), long_side * 0.085)
	cartouche = ChartLayout.corner_rect(cart_corner, cart_size, size, pad)
	# The scale bar sits beside the cartouche, toward the middle of the chart.
	scale_bar = ChartScale.pick(proj.metres_per_pixel(), size.x * 0.4)
	var scale_size := Vector2(scale_bar.y + 40.0, long_side * 0.07)
	var at_top := cart_corner in [ChartLayout.TOP_LEFT, ChartLayout.TOP_RIGHT]
	var sx := cartouche.position.x if cart_corner in [ChartLayout.TOP_LEFT, ChartLayout.BOTTOM_LEFT] else cartouche.end.x - scale_size.x
	var sy := cartouche.end.y + pad * 0.3 if at_top else cartouche.position.y - pad * 0.3 - scale_size.y
	scale_box = Rect2(Vector2(sx, sy), scale_size)
	rose_radius = long_side * 0.075
	# The rose sits on open sea, clear of the frame pieces and the chart edge.
	var to_grid := Vector2(grid_size) / size
	var margin := (rose_radius + pad) * to_grid
	var avoid := [
		Rect2(Vector2.ZERO, Vector2(grid_size.x, margin.y)),
		Rect2(Vector2(0, grid_size.y - margin.y), Vector2(grid_size.x, margin.y)),
		Rect2(Vector2.ZERO, Vector2(margin.x, grid_size.y)),
		Rect2(Vector2(grid_size.x - margin.x, 0), Vector2(margin.x, grid_size.y)),
		Rect2(cartouche.grow(rose_radius).position * to_grid, cartouche.grow(rose_radius).size * to_grid),
		Rect2(scale_box.grow(rose_radius).position * to_grid, scale_box.grow(rose_radius).size * to_grid),
	]
	var cell := ChartLayout.open_sea_point(sea_dist, w, h, avoid)
	if cell.x < 0:
		cell = Vector2i(w / 2, h / 2)
	rose_center = _px(Vector2(cell) + Vector2(0.5, 0.5))


static func _dilate(f: PackedFloat32Array, w: int, h: int) -> PackedFloat32Array:
	var out := f.duplicate()
	for y in h:
		for x in w:
			var v := f[y * w + x]
			if x > 0: v = maxf(v, f[y * w + x - 1])
			if x < w - 1: v = maxf(v, f[y * w + x + 1])
			if y > 0: v = maxf(v, f[(y - 1) * w + x])
			if y < h - 1: v = maxf(v, f[(y + 1) * w + x])
			out[y * w + x] = v
	return out


static func _ones(n: int) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(n)
	a.fill(1.0)
	return a


static func _threshold(f: PackedFloat32Array, t: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(f.size())
	for i in f.size():
		out[i] = 1.0 if f[i] >= t else 0.0
	return out
