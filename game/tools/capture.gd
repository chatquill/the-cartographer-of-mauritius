extends Node
## Developer tool: run the game with
##   -- --capture=<file.png> [--capture-delay=<seconds>] [--capture-sketch]
##      [--capture-first-person] [--capture-map=<file.png>] [--capture-survey] [--capture-book=<file.png>]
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
	if _args.has("--capture-sketch"):
		await _sketch_nearest_creature()
	if _args.has("--capture-first-person"):
		Game.player.first_person = true
		await _wait(0.3)
	_report()
	await _save(_args.get("--capture", ""))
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
	print("CAPTURE survey: north hills surveyed = %s, %s" % [Game.reveal.is_surveyed(&"test_north_hills"), Game.progress_text()])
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
	print("CAPTURE status: player=%s on_floor=%s health=%.0f map='%s'" % [
		p.global_position.snapped(Vector3.ONE * 0.1), p.is_on_floor(), p.health.current, Game.progress_text()])
	for c in get_tree().get_nodes_in_group(&"creature"):
		print("CAPTURE creature %s at %s state=%s" % [c.name, c.global_position.snapped(Vector3.ONE * 0.1), c.brain.state_name()])
