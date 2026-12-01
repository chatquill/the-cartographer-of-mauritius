class_name TerrainSlice
extends Node3D
## Root of a terrain scene (e.g. grand_port.tscn). Gives other systems what they need
## without touching Terrain3D directly. World frame: see GeoCoords.

## Height returned where there is no terrain data (open sea outside the loaded regions).
const OPEN_SEA_DEPTH := -40.0

## World XZ rectangle covered by this slice's terrain regions (x = west edge, y = north edge).
@export var map_bounds: Rect2 = Rect2()

@onready var terrain: Terrain3D = $Terrain3D


## Ground height in metres at world X/Z. Sea floor is negative; sea level is y = 0.
func get_height(x: float, z: float) -> float:
	var h: float = terrain.data.get_height(Vector3(x, 0.0, z))
	return OPEN_SEA_DEPTH if is_nan(h) else h


func get_map_bounds() -> Rect2:
	return map_bounds


## World position on the ground (or the sea surface, if lower) for a real latitude/longitude.
func latlon_to_ground(lat_deg: float, lon_deg: float) -> Vector3:
	var p := GeoCoords.latlon_to_world(lat_deg, lon_deg)
	p.y = maxf(get_height(p.x, p.z), 0.0)
	return p
