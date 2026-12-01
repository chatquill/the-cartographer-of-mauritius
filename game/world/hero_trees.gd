class_name HeroTrees
extends Node3D
## Streams the rare hero trees near the player. Their places come from a JSON file written
## by terrain/tools/bake_vegetation.gd (rule-driven, not hand-placed):
##   {"trees": [[x, y, z, yaw], ...]}

@export_file("*.json") var placements := ""
@export var spawn_distance := 700.0
@export var free_distance := 900.0
@export var per_frame := 1

var _trees: Array = []
var _live := {}  # index -> HeroTree


func _ready() -> void:
	if placements == "" or not FileAccess.file_exists(placements):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(placements))
	if data is Dictionary:
		_trees = data.get("trees", [])


func count() -> int:
	return _trees.size()


func _process(_delta: float) -> void:
	if Game.player == null or _trees.is_empty():
		return
	var p := Game.player.global_position
	var budget := per_frame
	for i in _trees.size():
		var t: Array = _trees[i]
		var d := Vector2(t[0] - p.x, t[2] - p.z).length()
		if d < spawn_distance and not _live.has(i) and budget > 0:
			var tree := HeroTree.new()
			tree.position = Vector3(t[0], t[1], t[2])
			tree.rotation.y = t[3]
			add_child(tree)
			_live[i] = tree
			budget -= 1
		elif d > free_distance and _live.has(i):
			_live[i].queue_free()
			_live.erase(i)
