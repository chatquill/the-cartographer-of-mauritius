class_name ChartLayout
extends RefCounted
## Where the cartouche, scale bar and compass rose go: on open sea, off the land.

enum { TOP_LEFT, TOP_RIGHT, BOTTOM_LEFT, BOTTOM_RIGHT }


## Corner whose box (frac of the width/height) holds the least land; skips `taken`.
static func emptiest_corner(land: PackedByteArray, w: int, h: int, frac: float, taken: Array) -> int:
	var bw := maxi(1, int(w * frac))
	var bh := maxi(1, int(h * frac))
	var best := -1
	var best_count := 0
	for corner in [TOP_LEFT, TOP_RIGHT, BOTTOM_LEFT, BOTTOM_RIGHT]:
		if corner in taken:
			continue
		var x0 := 0 if corner in [TOP_LEFT, BOTTOM_LEFT] else w - bw
		var y0 := 0 if corner in [TOP_LEFT, TOP_RIGHT] else h - bh
		var n := 0
		for y in range(y0, y0 + bh):
			for x in range(x0, x0 + bw):
				n += land[y * w + x]
		if best == -1 or n < best_count:
			best = corner
			best_count = n
	return best


## Grid cell farthest from land whose centre is outside every `avoid` rect (grid units).
static func open_sea_point(dist: PackedFloat32Array, w: int, h: int, avoid: Array) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := -1.0
	for y in h:
		for x in w:
			var d := dist[y * w + x]
			if d <= best_d:
				continue
			var c := Vector2(x + 0.5, y + 0.5)
			var blocked := false
			for r: Rect2 in avoid:
				if r.has_point(c):
					blocked = true
					break
			if not blocked:
				best = Vector2i(x, y)
				best_d = d
	return best


## Rect of a corner box of `size` inside a chart of `chart_size`, `pad` from the edges.
static func corner_rect(corner: int, size: Vector2, chart_size: Vector2, pad: float) -> Rect2:
	var x := pad if corner in [TOP_LEFT, BOTTOM_LEFT] else chart_size.x - pad - size.x
	var y := pad if corner in [TOP_LEFT, TOP_RIGHT] else chart_size.y - pad - size.y
	return Rect2(Vector2(x, y), size)
