extends Node
## Developer tool: run the game with
##   -- --capture=<file.png> [--capture-delay=<seconds>] [--capture-sketch]
##      [--capture-first-person] [--capture-vista=x:z:yaw:pitch --capture-vista-shot=<png>] [--capture-map=<file.png>] [--capture-survey] [--capture-book=<file.png>]
## --capture-sketch aims at the nearest creature and holds the sketch action for real.
## --capture-survey walks the player to the survey point and builds the cairn before the map shot.
## Prints status lines (CAPTURE ...) so automated runs can check the level works, then quits.

const SKETCH_HOLD := 3.3

var _args := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture"):
			_args[arg.get_slice("=", 0)] = arg.get_slice("=", 1) if arg.contains("=") else "true"
	_run.call_deferred()


func _run() -> void:
	await _wait(float(_args.get("--capture-delay", "6")))
	if _args.has("--capture-first-person"):
		Game.player.first_person = true
		await _wait(0.3)
	_report()
	await _save(_args.get("--capture", ""))
	if _args.has("--capture-walk"):
		await _walk_toward_survey_point(float(_args["--capture-walk"]))
		_report()
		await _save(_args.get("--capture-walk-shot", ""))
		Game.player.first_person = false
	if _args.has("--capture-sketch"):
		if _args.has("--capture-go-to-creature"):
			await _go_near_creature()
		await _sketch_nearest_creature()
		_report()
		await _save(_args.get("--capture-sketch-shot", ""))
	if _args.has("--capture-slope-test"):
		# start x, z, uphill direction x, z (Grand Port: a ~50 degree and a ~33 degree slope)
		await _slope_walk(Vector2(18170, 13186), Vector2(1, 0), "steep ~50 deg")
		await _slope_walk(Vector2(17240, 11774), Vector2(0.45, -0.48), "moderate ~33 deg")
	if _args.has("--capture-fps-test"):
		Game.player.first_person = true
		var vp := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		for i in 8:
			await _wait(1.0)
			print("CAPTURE fps t=%d fps=%d triangles=%d draws=%d" % [i, Engine.get_frames_per_second(),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			print("CAPTURE timing process=%.1fms physics=%.1fms render_cpu=%.1fms render_gpu=%.1fms" % [
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(),
				RenderingServer.viewport_get_measured_render_time_gpu(vp)])
	if _args.has("--capture-vista"):
		# x:z:yaw_deg:pitch_deg, first person at eye level
		var v: PackedStringArray = _args["--capture-vista"].split(":")
		await _vista(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
		_report()
		await _save(_args.get("--capture-vista-shot", ""))
		Game.player.first_person = false
	var map: Node = Game.level.get_node_or_null("MapScreen") if Game.level else null
	if _args.has("--capture-survey"):
		await _build_cairn()
	if map and _args.has("--capture-map"):
		map.open()
		await _wait(0.5)
		await _save(_args["--capture-map"])
	if map and _args.has("--capture-book"):
		if not map.is_open():
			map.open()
		map._show_page(map.PAGE_SKETCHBOOK)
		await _wait(0.3)
		await _save(_args["--capture-book"])
	get_tree().quit()


## Really walks: holds move_forward (and sprint) while facing the survey point.
func _walk_toward_survey_point(seconds: float) -> void:
	var p: CharacterBody3D = Game.player
	var target: Node3D = Game.level.get_node_or_null("SurveyPoint")
	if p == null or target == null:
		return
	var start := p.global_position
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var t := 0.0
	var max_drop := 0.0
	while t < seconds:
		var to := target.global_position - p.global_position
		p.set_look_yaw(atan2(-to.x, -to.z))
		p.pivot.rotation.x = -0.15
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await _wait(0.5)
	if _args.has("--capture-walk-first-person"):
		p.first_person = true
		p.pivot.rotation.x = 0.12
		await _wait(0.3)
	print("CAPTURE walk: moved %.0f m, climbed %.1f m, health %.0f, on_floor %s" % [
		Vector2(p.global_position.x - start.x, p.global_position.z - start.z).length(),
		p.global_position.y - start.y, p.health.current, p.is_on_floor()])


func _slope_walk(start: Vector2, uphill: Vector2, label: String) -> void:
	var p: CharacterBody3D = Game.player
	var h: float = Game.level.ground_height(start.x, start.y)
	p.teleport(Vector3(start.x, h + 0.3, start.y))
	await _wait(float(_args.get("--capture-settle", "1.0")))
	var from := p.global_position
	var dir := uphill.normalized()
	if _args.has("--capture-trace"):
		var space := p.get_world_3d().direct_space_state
		for k in range(-2, 12):
			var q := start + dir * (k * 2.0)
			var ray := PhysicsRayQueryParameters3D.create(Vector3(q.x, 1000, q.y), Vector3(q.x, -100, q.y))
			ray.exclude = [p.get_rid()]
			var hit := space.intersect_ray(ray)
			print("CAPTURE ray %s hit=%s ground=%.1f" % [q, "none" if hit.is_empty() else "%.1f" % hit["position"].y, Game.level.ground_height(q.x, q.y)])
	p.set_look_yaw(atan2(-dir.x, -dir.y))
	Input.action_press("move_forward")
	for i in 12:
		await _wait(0.5)
		if _args.has("--capture-trace"):
			var g: float = Game.level.ground_height(p.global_position.x, p.global_position.z)
			print("CAPTURE trace pos=%s ground=%.1f floor=%s wall=%s" % [p.global_position.snapped(Vector3.ONE * 0.1), g, p.is_on_floor(), p.is_on_wall()])
	Input.action_release("move_forward")
	await _wait(0.3)
	var moved := Vector2(p.global_position.x - from.x, p.global_position.z - from.z).dot(dir)
	print("CAPTURE slope %s: uphill progress %.1f m, climbed %.1f m, health %.0f" % [label, moved, p.global_position.y - from.y, p.health.current])


func _vista(x: float, z: float, yaw_deg: float, pitch_deg: float) -> void:
	var p: CharacterBody3D = Game.player
	var h: float = Game.level.ground_height(x, z)
	p.teleport(Vector3(x, h + 0.3, z))
	p.first_person = true
	p.set_look_yaw(deg_to_rad(yaw_deg))
	p.pivot.rotation.x = deg_to_rad(pitch_deg)
	await _wait(5.0)  # let undergrowth chunks and LODs settle


func _go_near_creature() -> void:
	var p: CharacterBody3D = Game.player
	var creatures := get_tree().get_nodes_in_group(&"creature")
	if p == null or creatures.is_empty():
		return
	var c: Node3D = creatures[0]
	var spot := c.global_position + Vector3(6, 0, 6)
	var h: float = Game.level.ground_height(spot.x, spot.z)
	p.teleport(Vector3(spot.x, maxf(h, 0.0) + 0.5, spot.z))
	await _wait(4.0)


func _sketch_nearest_creature() -> void:
	var p: CharacterBody3D = Game.player
	var creatures := get_tree().get_nodes_in_group(&"creature")
	if p == null or creatures.is_empty():
		print("CAPTURE sketch: nothing to sketch")
		return
	creatures.sort_custom(func(a, b): return a.global_position.distance_to(p.global_position) < b.global_position.distance_to(p.global_position))
	var target: Node3D = creatures[0]
	Input.action_press("sketch")
	var t := 0.0
	while t < SKETCH_HOLD:
		_aim(p, target.global_position + Vector3(0, 0.6, 0))
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("sketch")
	print("CAPTURE sketch: dodo in journal = %s" % Game.journal.has_entry(&"dodo"))
	# Swing the over-the-shoulder camera so the creature sits beside the apprentice.
	p.set_look_yaw(p.get_look_yaw() - 0.9)
	p.pivot.rotation.x = -0.2
	await _wait(0.4)


func _aim(p: CharacterBody3D, at: Vector3) -> void:
	var eye: Vector3 = p.camera.global_position
	var to := at - eye
	p.set_look_yaw(atan2(-to.x, -to.z))
	p.pivot.rotation.x = clampf(atan2(to.y, Vector2(to.x, to.z).length()), p.PITCH_MIN, p.PITCH_MAX)


func _build_cairn() -> void:
	var cairn: Node3D = Game.level.get_node_or_null("SurveyPoint")
	if cairn == null:
		return
	var p: CharacterBody3D = Game.player
	p.teleport(cairn.global_position + Vector3(1.5, 0.5, 0))
	await _wait(0.5)
	Game.interact()
	print("CAPTURE survey: cells %s surveyed = %s, %s" % [cairn.get("cell_ids"), cairn.get("cell_ids").all(func(c): return Game.reveal.is_surveyed(c)), Game.progress_text()])
	await _wait(0.3)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _save(path: String) -> void:
	if path == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("CAPTURE saved %s: %s" % [path, error_string(err)])


func _report() -> void:
	var p: CharacterBody3D = Game.player
	if p == null:
		print("CAPTURE status: no player")
		return
	print("CAPTURE status: player=%s on_floor=%s health=%.0f map='%s' fps=%d triangles=%d draws=%d" % [
		p.global_position.snapped(Vector3.ONE * 0.1), p.is_on_floor(), p.health.current, Game.progress_text(),
		Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	for c in get_tree().get_nodes_in_group(&"creature"):
		print("CAPTURE creature %s at %s state=%s" % [c.name, c.global_position.snapped(Vector3.ONE * 0.1), c.brain.state_name()])
