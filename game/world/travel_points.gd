class_name TravelPoints
extends RefCounted
## Camps and cairns: where the player wakes after a fall, and later fast-travel targets.


## points: id -> world position. Returns the nearest unlocked point, or &"" if none.
static func nearest(from: Vector3, points: Dictionary, unlocked: Array[StringName]) -> StringName:
	var best: StringName = &""
	var best_d := INF
	for id in unlocked:
		if not points.has(id):
			continue
		var d := from.distance_squared_to(points[id])
		if d < best_d:
			best_d = d
			best = id
	return best
