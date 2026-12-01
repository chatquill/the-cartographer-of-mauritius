extends Node
## Player-side sketching: finds what is in view, runs the 3-second hold, records the sketch.

@export var camera: Camera3D
@export var player: CharacterBody3D

var tracker := SketchTracker.new()
var target_entry: SketchEntry


func _physics_process(delta: float) -> void:
	if camera == null or Game.is_control_locked():
		target_entry = null
		tracker.update(delta, &"", false)
		Game.sketch_state_changed.emit(null, 0.0, false)
		return
	var target_node := _find_target()
	target_entry = target_node.entry if target_node else null
	var holding := Input.is_action_pressed("sketch")
	var id: StringName = target_entry.id if target_entry else &""
	var done := tracker.update(delta, id, holding)
	Game.sketch_state_changed.emit(target_entry, tracker.progress(), holding)
	if done != &"":
		Game.record_sketch(done)


func is_sketching() -> bool:
	return Input.is_action_pressed("sketch") and target_entry != null


func _find_target() -> Sketchable:
	var candidates := []
	for node in get_tree().get_nodes_in_group(Sketchable.GROUP):
		if node is Sketchable and node.is_visible_in_tree() and node.entry:
			candidates.append(node.as_candidate())
	var cam_pos := camera.global_position
	var forward := -camera.global_basis.z
	var id := SketchTargeting.pick(cam_pos, forward, candidates)
	if id == &"":
		return null
	# Several nodes can share an id (many dodos): take the best-centred one in sight.
	var best: Sketchable = null
	var best_angle := INF
	for c in candidates:
		if c["id"] != id:
			continue
		var angle := forward.angle_to(c["position"] - cam_pos)
		if angle < best_angle and _in_sight(cam_pos, c["node"]):
			best_angle = angle
			best = c["node"]
	return best


func _in_sight(from: Vector3, node: Sketchable) -> bool:
	var to := node.global_position
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if player:
		query.exclude = [player.get_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider: Node = hit["collider"]
	if collider and (collider.is_ancestor_of(node) or collider == node.get_parent()):
		return true
	# Big landmarks: hitting the rock right next to the aim point still counts.
	var tolerance := maxf(2.0, from.distance_to(to) * 0.15)
	return hit["position"].distance_to(to) <= tolerance
