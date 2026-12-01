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
## Bilinear between the 4 surrounding vertices, matching the collision surface
## (Terrain3D's data.get_height steps between vertices, up to metres off on slopes).
func get_height(x: float, z: float) -> float:
	var s := terrain.vertex_spacing
	var gx := floorf(x / s) * s
	var gz := floorf(z / s) * s
	var h00 := _vertex_height(gx, gz)
	var h10 := _vertex_height(gx + s, gz)
	var h01 := _vertex_height(gx, gz + s)
	var h11 := _vertex_height(gx + s, gz + s)
	var tx := (x - gx) / s
	var tz := (z - gz) / s
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func _vertex_height(x: float, z: float) -> float:
	var h: float = terrain.data.get_height(Vector3(x, 0.0, z))
	return OPEN_SEA_DEPTH if is_nan(h) else h


func get_map_bounds() -> Rect2:
	return map_bounds


## World position on the ground (or the sea surface, if lower) for a real latitude/longitude.
func latlon_to_ground(lat_deg: float, lon_deg: float) -> Vector3:
	var p := GeoCoords.latlon_to_world(lat_deg, lon_deg)
	p.y = maxf(get_height(p.x, p.z), 0.0)
	return p


## Full detail follows the player. Collision is built for the whole slice once, so
## teleports and far-away creatures never wait for streamed collision.
## 12 regions of 1024x1024 heights is about 50 MB, fine for a slice.
func set_focus(node: Node3D) -> void:
	terrain.clipmap_target = node
	terrain.collision_target = node
	terrain.collision_mode = Terrain3DCollision.FULL_GAME


## Nothing to do with full collision; kept so levels can call it for streamed terrain later.
func refresh_collision() -> void:
	pass


## Base ground texture id painted at (x, z) (see tools/terrain/control.py), -1 off the map.
func ground_texture(x: float, z: float) -> int:
	var p := Vector3(x, 0.0, z)
	if not terrain.data.has_regionp(p):
		return -1
	return terrain.data.get_control_base_id(p)
