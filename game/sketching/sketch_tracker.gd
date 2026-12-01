class_name SketchTracker
extends RefCounted
## Hold the sketch button on the same target for 3 seconds to sketch it.

const HOLD_TIME := 3.0

var _target: StringName = &""
var _elapsed := 0.0
var _done := false


## Returns the target id on the frame the sketch completes, otherwise &"".
func update(delta: float, target: StringName, holding: bool) -> StringName:
	if not holding or target == &"":
		_reset()
		return &""
	if target != _target:
		_reset()
		_target = target
	if _done:
		return &""
	_elapsed += delta
	if _elapsed >= HOLD_TIME:
		_done = true
		return target
	return &""


func progress() -> float:
	if _done:
		return 0.0
	return clampf(_elapsed / HOLD_TIME, 0.0, 1.0)


func current_target() -> StringName:
	return _target


func _reset() -> void:
	_target = &""
	_elapsed = 0.0
	_done = false
