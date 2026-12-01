class_name Sketchable
extends Node3D
## Marks something the player can sketch. Place it where the player should aim
## (a creature's body, a landmark's summit).

const GROUP := &"sketchable"

@export var entry: SketchEntry
## How close the player must be to sketch it.
@export var max_distance := 30.0


func _ready() -> void:
	add_to_group(GROUP)
	if entry:
		Game.register_entry(entry)


func entry_id() -> StringName:
	return entry.id if entry else &""


func as_candidate() -> Dictionary:
	return {"id": entry_id(), "position": global_position, "max_distance": max_distance, "node": self}
