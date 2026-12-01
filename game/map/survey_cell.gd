class_name SurveyCell
extends Resource
## One survey cell: a polygon on the map (world x, z in metres) that belongs to a macro-region.

@export var id: StringName
@export var region_id: StringName
## Translation key for the cell's name on the map.
@export var name_key: String
@export var polygon: PackedVector2Array


func is_valid() -> bool:
	return polygon.size() >= 3


func contains(point: Vector2) -> bool:
	return is_valid() and Geometry2D.is_point_in_polygon(point, polygon)
