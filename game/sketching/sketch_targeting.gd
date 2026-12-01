class_name SketchTargeting
extends RefCounted
## Picks what the player is looking at: the candidate closest to the centre of view,
## within its own sketch distance. Line of sight is checked by the caller.

const MAX_VIEW_ANGLE := deg_to_rad(20.0)


## candidates: Array of {"id": StringName, "position": Vector3, "max_distance": float}
static func pick(camera_pos: Vector3, camera_forward: Vector3, candidates: Array) -> StringName:
	var best: StringName = &""
	var best_angle := MAX_VIEW_ANGLE
	for c in candidates:
		var to: Vector3 = c["position"] - camera_pos
		var dist := to.length()
		if dist < 0.01 or dist > float(c["max_distance"]):
			continue
		var angle := camera_forward.angle_to(to)
		if angle <= best_angle:
			best_angle = angle
			best = c["id"]
	return best
