class_name ApprenticeAnimation
extends RefCounted
## Which looping animation the apprentice plays, and how fast, from what the player is doing.
## The loops come from tools/character/build_apprentice.py (apprentice.glb).

const IDLE := &"idle"
const WALK := &"walk"
const RUN := &"run"
const SKETCH := &"sketch"
## Below this ground speed (m/s) the apprentice stands still.
const MOVE_THRESHOLD := 0.3
## Halfway between walking and jogging: above it the run loop plays.
const RUN_THRESHOLD := (MovementRules.WALK_SPEED + MovementRules.JOG_SPEED) * 0.5
## Ground speeds the walk and run loops were authored for, so feet do not slide.
const WALK_AUTHORED_SPEED := MovementRules.WALK_SPEED
const RUN_AUTHORED_SPEED := MovementRules.JOG_SPEED
const MIN_PLAYBACK := 0.5
const MAX_PLAYBACK := 1.7


static func choose(ground_speed: float, sketching: bool) -> StringName:
	if sketching:
		return SKETCH
	if ground_speed < MOVE_THRESHOLD:
		return IDLE
	if ground_speed < RUN_THRESHOLD:
		return WALK
	return RUN


static func playback_speed(anim: StringName, ground_speed: float) -> float:
	match anim:
		WALK:
			return clampf(ground_speed / WALK_AUTHORED_SPEED, MIN_PLAYBACK, MAX_PLAYBACK)
		RUN:
			return clampf(ground_speed / RUN_AUTHORED_SPEED, MIN_PLAYBACK, MAX_PLAYBACK)
	return 1.0
