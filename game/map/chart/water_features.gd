class_name WaterFeatures
extends RefCounted
## Inland lakes from the water mask: water above sea level, minus any lake that holds
## a modern reservoir (data/landmarks.json, natural_in_1598 = false).

## How close (grid cells) a reservoir point must be to a lake to remove it.
const DROP_RADIUS := 2.0


static func inland_lakes(water: PackedByteArray, heights: PackedFloat32Array, w: int, h: int, drop_points: Array, min_height: float) -> PackedByteArray:
	var lake := PackedByteArray()
	lake.resize(w * h)
	for i in lake.size():
		lake[i] = 1 if water[i] != 0 and heights[i] > min_height else 0
	var seen := PackedByteArray()
	seen.resize(w * h)
	for start in lake.size():
		if lake[start] == 0 or seen[start]:
			continue
		var comp := PackedInt32Array([start])
		seen[start] = 1
		var k := 0
		while k < comp.size():
			var i := comp[k]
			k += 1
			var x := i % w
			var y := i / w
			for n in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w if y > 0 else -1, i + w if y < h - 1 else -1]:
				if n >= 0 and lake[n] and not seen[n]:
					seen[n] = 1
					comp.append(n)
		if _touches(comp, w, drop_points):
			for i in comp:
				lake[i] = 0
	return lake


static func _touches(comp: PackedInt32Array, w: int, points: Array) -> bool:
	for p: Vector2 in points:
		for i in comp:
			if Vector2(i % w + 0.5, i / w + 0.5).distance_to(p) <= DROP_RADIUS:
				return true
	return false
