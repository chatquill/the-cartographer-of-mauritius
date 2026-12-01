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
	Game.begin_level(MapReveal.new(_bounds(), map_pixel_size, survey_cells, reveal_radius))
	for node in get_tree().get_nodes_in_group(SNAP_GROUP):
		snap_to_ground(node)
	var spawn := player.global_position
	player.set_start_position(spawn)
	var save := Game.load_game()
	if save:
		player.global_position = save.player_position
		player.set_look_yaw(save.player_yaw)
		var ground := ground_height(save.player_position.x, save.player_position.z)
		if not is_nan(ground) and player.global_position.y < ground - 0.5:
			player.global_position.y = ground + 0.2
	Game.update_player_reveal(player.global_position)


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


func snap_to_ground(node: Node3D) -> void:
	var h := ground_height(node.global_position.x, node.global_position.z)
	if not is_nan(h):
		node.global_position.y = h + 0.05
