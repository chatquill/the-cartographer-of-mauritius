class_name GeoAnchor
extends Node
## Put under a Node3D to place it at a real latitude/longitude (WGS84 degrees).
## Height is left alone; the level snaps the parent to the ground afterwards.
## Keep the source of the coordinates in `source_url`.

@export var latitude := 0.0
@export var longitude := 0.0
@export var source_url := ""
@export var verified := false


func _enter_tree() -> void:
	var parent := get_parent() as Node3D
	if parent == null:
		return
	var w := GeoCoords.latlon_to_world(latitude, longitude)
	parent.global_position = Vector3(w.x, parent.global_position.y, w.z)
