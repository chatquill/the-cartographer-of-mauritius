class_name MovementRules
extends RefCounted
## Movement numbers and the walk / jog / sprint choice. No stamina.

const WALK_SPEED := 1.8
const JOG_SPEED := 4.2
const SPRINT_SPEED := 7.0
const SWIM_SPEED := 1.6
const JUMP_VELOCITY := 4.6
const MAX_SLOPE := deg_to_rad(45.0)
## Below this stick tilt the apprentice walks instead of jogging.
const WALK_STICK_THRESHOLD := 0.5
const DEAD_INPUT := 0.05


static func target_speed(input_strength: float, sprint: bool, walk: bool) -> float:
	if input_strength <= DEAD_INPUT:
		return 0.0
	if sprint:
		return SPRINT_SPEED
	if walk or input_strength < WALK_STICK_THRESHOLD:
		return WALK_SPEED
	return JOG_SPEED
