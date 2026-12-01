class_name AllowedZone
extends RefCounted
## The area a wandering animal may use (world x, z in metres).

const INSET := 0.5
const RANDOM_TRIES := 32

var polygon: PackedVector2Array
var _centroid: Vector2
var _box: Rect2


func _init(points: PackedVector2Array) -> void:
	assert(points.size() >= 3, "a zone needs at least three points")
	polygon = points
	var sum := Vector2.ZERO
	_box = Rect2(points[0], Vector2.ZERO)
	for p in points:
		sum += p
		_box = _box.expand(p)
	_centroid = sum / points.size()


func contains(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, polygon)


func centroid() -> Vector2:
	return _centroid


## Returns p if it is inside, otherwise the nearest edge point nudged inward.
func clamp_point(p: Vector2) -> Vector2:
	if contains(p):
		return p
	var best := _centroid
	var best_d := INF
	for i in polygon.size():
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = q
	var nudged := best + (_centroid - best).normalized() * INSET
	return nudged if contains(nudged) else _centroid


func random_point(rng: RandomNumberGenerator) -> Vector2:
	for i in RANDOM_TRIES:
		var p := Vector2(
			rng.randf_range(_box.position.x, _box.end.x),
			rng.randf_range(_box.position.y, _box.end.y))
		if contains(p):
			return p
	return _centroid
