class_name ApprenticeVisual
extends Node3D
## The apprentice's body: loads apprentice.glb (faces -Z) and blends its looping animations.

const MODEL := preload("res://player/model/apprentice.glb")
const BLEND_TIME := 0.2

var current: StringName = &""
var _player: AnimationPlayer


func _ready() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	_player = model.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	if _player == null:
		push_error("apprentice.glb has no AnimationPlayer")
		return
	for anim_name in _player.get_animation_list():
		_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	play_for(0.0, false)


## Called every physics frame by the player with its horizontal speed.
func play_for(ground_speed: float, sketching: bool) -> void:
	if _player == null:
		return
	var anim := ApprenticeAnimation.choose(ground_speed, sketching)
	if anim != current:
		current = anim
		_player.play(anim, BLEND_TIME)
	_player.speed_scale = ApprenticeAnimation.playback_speed(anim, ground_speed)
