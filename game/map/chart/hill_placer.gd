class_name HillPlacer
extends RefCounted
## Relief the 1590s way: small side-view hills, not contours. One candidate per block
## of the height grid (its highest sample), thinned so hills don't crowd, sized by height.
## Named peaks always get a hill at their exact spot and clear generic hills around it.

const MIN_HEIGHT := 60.0
const MIN_RELIEF := 25.0
## Hills closer than this (in blocks) are thinned out.
const MIN_GAP := 0.9
const PEAK_CLEAR := 1.3
## Height that gets the biggest hill (the island's highest peak is 828 m).
const TALLEST := 830.0


## Returns [{pos: Vector2 (grid units), height: float, size: float (grid units), peak: bool}],
## sorted north to south so nearer hills overlap the ones behind.
static func place(grid: PackedFloat32Array, w: int, h: int, spacing: int, peaks: Array) -> Array[Dictionary]:
	var cands: Array[Dictionary] = []
	for p: Vector2 in peaks:
		var hx := clampi(floori(p.x), 0, w - 1)
		var hy := clampi(floori(p.y), 0, h - 1)
		cands.append(_hill(p, maxf(grid[hy * w + hx], MIN_HEIGHT), spacing, true))
	for by in range(0, h, spacing):
		for bx in range(0, w, spacing):
			var best := -INF
			var low := INF
			var at := Vector2i.ZERO
			for y in range(by, mini(by + spacing, h)):
				for x in range(bx, mini(bx + spacing, w)):
					var v := grid[y * w + x]
					low = minf(low, v)
					if v > best:
						best = v
						at = Vector2i(x, y)
			if best >= MIN_HEIGHT and best - low >= MIN_RELIEF:
				cands.append(_hill(Vector2(at) + Vector2(0.5, 0.5), best, spacing, false))
	# Peaks first, then the tallest hills claim their space.
	cands.sort_custom(func(a, b): return a.peak if a.peak != b.peak else a.height > b.height)
	var kept: Array[Dictionary] = []
	for c in cands:
		var ok := true
		for k in kept:
			var gap := spacing * (PEAK_CLEAR if k.peak and not c.peak else MIN_GAP)
			if (c.pos as Vector2).distance_to(k.pos) <= gap:
				ok = false
				break
		if ok:
			kept.append(c)
	kept.sort_custom(func(a, b): return a.pos.y < b.pos.y if a.pos.y != b.pos.y else a.pos.x < b.pos.x)
	return kept


static func _hill(pos: Vector2, height: float, spacing: int, peak: bool) -> Dictionary:
	var t := clampf(sqrt(height / TALLEST), 0.0, 1.2)
	return {"pos": pos, "height": height, "size": spacing * (0.45 + 0.75 * t), "peak": peak}
