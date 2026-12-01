class_name ContourTracer
extends RefCounted
## Marching squares: iso lines through a grid of samples, in grid units
## (sample (x, y) sits at (x + 0.5, y + 0.5)). Used for coast, water-lining, lakes and rivers.


## Returns line segments as point pairs.
static func segments(grid: PackedFloat32Array, w: int, h: int, iso: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for y in h - 1:
		for x in w - 1:
			var a := grid[y * w + x]            # top-left
			var b := grid[y * w + x + 1]        # top-right
			var c := grid[(y + 1) * w + x + 1]  # bottom-right
			var d := grid[(y + 1) * w + x]      # bottom-left
			var code := (8 if a > iso else 0) | (4 if b > iso else 0) | (2 if c > iso else 0) | (1 if d > iso else 0)
			if code == 0 or code == 15:
				continue
			var ox := x + 0.5
			var oy := y + 0.5
			var top := Vector2(ox + _t(a, b, iso), oy)
			var right := Vector2(ox + 1.0, oy + _t(b, c, iso))
			var bottom := Vector2(ox + _t(d, c, iso), oy + 1.0)
			var left := Vector2(ox, oy + _t(a, d, iso))
			match code:
				1, 14: out.append_array([left, bottom])
				2, 13: out.append_array([bottom, right])
				3, 12: out.append_array([left, right])
				4, 11: out.append_array([top, right])
				6, 9: out.append_array([top, bottom])
				7, 8: out.append_array([left, top])
				5:
					out.append_array([left, top, bottom, right])
				10:
					out.append_array([left, bottom, top, right])
	return out


static func _t(v0: float, v1: float, iso: float) -> float:
	var d := v1 - v0
	return 0.5 if is_zero_approx(d) else clampf((iso - v0) / d, 0.0, 1.0)


## Joins segments that share end points into polylines (closed loops repeat their first point).
static func chain(segs: PackedVector2Array) -> Array[PackedVector2Array]:
	var ends := {}  # key -> Array of segment indices
	var n := segs.size() / 2
	for i in n:
		for k in 2:
			var key := _key(segs[i * 2 + k])
			if not ends.has(key):
				ends[key] = []
			ends[key].append(i)
	var used := PackedByteArray()
	used.resize(n)
	var lines: Array[PackedVector2Array] = []
	for i in n:
		if used[i]:
			continue
		used[i] = 1
		var line := PackedVector2Array([segs[i * 2], segs[i * 2 + 1]])
		_grow(line, segs, ends, used, false)
		_grow(line, segs, ends, used, true)
		lines.append(line)
	return lines


static func _grow(line: PackedVector2Array, segs: PackedVector2Array, ends: Dictionary, used: PackedByteArray, at_front: bool) -> void:
	while true:
		var tip := line[0] if at_front else line[line.size() - 1]
		var next := -1
		for s in ends.get(_key(tip), []):
			if not used[s]:
				next = s
				break
		if next == -1:
			return
		used[next] = 1
		var p0 := segs[next * 2]
		var p1 := segs[next * 2 + 1]
		var other := p1 if _key(p0) == _key(tip) else p0
		if at_front:
			line.insert(0, other)
		else:
			line.append(other)


static func _key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x * 1000.0), roundi(p.y * 1000.0))
