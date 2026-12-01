class_name Level
extends Node3D
## Shared level setup: swappable terrain, map reveal, ground snapping, save loading.
##
## To use a different terrain (e.g. res://terrain/grand_port.tscn), set `terrain_scene`.
## See placeholder_terrain.gd for what a terrain scene should offer.

const SNAP_GROUP := &"snap_to_ground"
const FALLBACK_BOUNDS := Rect2(-500, -500, 1000, 1000)
const RAY_TOP := 3000.0

@export var terrain_scene: PackedScene
## Size of one reveal-mask pixel in metres.
@export var map_pixel_size := 4.0
@export var reveal_radius := MapReveal.DEFAULT_REVEAL_RADIUS
@export var water_level := 0.0
@export var survey_cells: Array[SurveyCell] = []
## Overrides the terrain's own map bounds when set (non-zero size).
@export var map_bounds := Rect2()
## Swimming over water deeper than this (or off the map) washes the player back ashore.
@export var open_sea_depth := 6.0
## Direction the player first looks (degrees; 0 = north, 90 = west).
@export var start_look_yaw_deg := 0.0
## Map pixels at or below this height (sea) don't count toward walking a survey cell.
const LAND_HEIGHT := 0.0

var _terrain: Node3D

@onready var player: CharacterBody3D = $Player
@onready var terrain_slot: Node3D = $TerrainSlot


func _enter_tree() -> void:
	Game.reset_for_level(self)
	Game.water_level = water_level


func _ready() -> void:
	if terrain_scene:
		_terrain = terrain_scene.instantiate()
		terrain_slot.add_child(_terrain)
		if _terrain.has_method("set_focus"):
			_terrain.set_focus(player)
	Game.begin_level(MapReveal.new(_bounds(), map_pixel_size, survey_cells, reveal_radius, _is_land))
	for node in get_tree().get_nodes_in_group(SNAP_GROUP):
		snap_to_ground(node)
	var spawn := player.global_position
	player.set_start_position(spawn)
	player.set_look_yaw(deg_to_rad(start_look_yaw_deg))
	var save := Game.load_game()
	if save:
		var pos := save.player_position
		var ground := ground_height(pos.x, pos.z)
		if not is_nan(ground) and pos.y < ground - 0.5:
			pos.y = ground + 0.2
		player.teleport(pos)
		player.set_look_yaw(save.player_yaw)
	Game.update_player_reveal(player.global_position)


## Called by the player after a teleport so streamed collision catches up at once.
func on_player_teleported() -> void:
	if _terrain and _terrain.has_method("refresh_collision"):
		_terrain.refresh_collision()
	var props := get_node_or_null("PropColliders")
	if props and props.has_method("build_around"):
		props.build_around(player.global_position)


func get_terrain() -> Node3D:
	return _terrain


func _bounds() -> Rect2:
	if map_bounds.has_area():
		return map_bounds
	if _terrain and _terrain.has_method("get_map_bounds"):
		return _terrain.get_map_bounds()
	return FALLBACK_BOUNDS


## Ground height at (x, z): from the terrain if it can tell us, otherwise a ray. NAN if unknown.
func ground_height(x: float, z: float) -> float:
	if _terrain and _terrain.has_method("get_height"):
		return _terrain.get_height(x, z)
	var query := PhysicsRayQueryParameters3D.create(Vector3(x, RAY_TOP, z), Vector3(x, -RAY_TOP, z))
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit["position"].y if not hit.is_empty() else NAN


## Painted ground texture id at (x, z), or -1 when the terrain has no painted ground.
func ground_texture(x: float, z: float) -> int:
	if _terrain and _terrain.has_method("ground_texture"):
		return _terrain.ground_texture(x, z)
	return -1


func _is_land(p: Vector2) -> bool:
	var h := ground_height(p.x, p.y)
	return is_nan(h) or h > LAND_HEIGHT


## True where the player may not swim: deep water or past the map edge.
func is_open_sea(x: float, z: float) -> bool:
	var b := _bounds().grow(-50.0)
	if not b.has_point(Vector2(x, z)):
		return true
	var h := ground_height(x, z)
	return not is_nan(h) and h < -open_sea_depth


func snap_to_ground(node: Node3D) -> void:
	var h := ground_height(node.global_position.x, node.global_position.z)
	if not is_nan(h):
		node.global_position.y = maxf(h, water_level) + float(node.get_meta(&"ground_offset", 0.05))
