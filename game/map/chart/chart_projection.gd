class_name ChartProjection
extends RefCounted
## Maps world x/z (metres, -Z north) onto the parchment chart (pixels, y down).
## The chart covers exactly the map bounds, so chart UV == reveal-mask UV.

var world_bounds: Rect2
var chart_size: Vector2


func _init(bounds: Rect2, long_side: int) -> void:
	world_bounds = bounds
	var aspect := bounds.size.x / bounds.size.y
	if aspect >= 1.0:
		chart_size = Vector2(long_side, roundf(long_side / aspect))
	else:
		chart_size = Vector2(roundf(long_side * aspect), long_side)


func world_to_chart(world: Vector2) -> Vector2:
	return (world - world_bounds.position) / world_bounds.size * chart_size


func chart_to_world(chart: Vector2) -> Vector2:
	return world_bounds.position + chart / chart_size * world_bounds.size


func metres_per_pixel() -> float:
	return world_bounds.size.x / chart_size.x


## Grid units (sample i has its centre at i + 0.5) to chart pixels.
func grid_to_chart(grid: Vector2, grid_size: Vector2i) -> Vector2:
	return grid / Vector2(grid_size) * chart_size


func chart_to_grid(chart: Vector2, grid_size: Vector2i) -> Vector2:
	return chart / chart_size * Vector2(grid_size)
