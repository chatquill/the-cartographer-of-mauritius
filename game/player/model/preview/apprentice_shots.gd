extends Node
## Developer tool: photographs the apprentice in the Grand Port level, then quits.
##   godot --path game res://player/model/preview/apprentice_shots.tscn -- --fresh --shots=<folder>
## Writes apprentice-front.png, -back.png, -walking.png, -sketching.png into the folder.

const LEVEL := "res://levels/grand_port.tscn"
const SETTLE := 8.0

var _out := ""
var _cam: Camera3D
var _player: CharacterBody3D


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_out = arg.get_slice("=", 1)
	add_child(load(LEVEL).instantiate())
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.far = 3000.0
	add_child(_cam)
	_run.call_deferred()


func _run() -> void:
	_player = Game.player
	await _wait(2.0)
	var camp: Node3D = Game.level.get_node_or_null("Camp")
	if camp:
		var spot := camp.global_position + Vector3(4.0, 0.0, 6.0)
		_player.teleport(Vector3(spot.x, Game.level.ground_height(spot.x, spot.z) + 0.3, spot.z))
	await _wait(SETTLE)
	var hud: CanvasLayer = Game.hud
	if hud:
		hud.visible = false
	var sun := _towards_sun()
	# Walk across the light so the side view is lit from behind the camera.
	_player.set_look_yaw(_yaw_of(sun.rotated(Vector3.UP, deg_to_rad(-80.0))))
	Input.action_press("move_forward")
	Input.action_press("walk")
	await _wait(2.5)
	await _shot("walking", 3.0, sun, 1.2)
	Input.action_release("move_forward")
	Input.action_release("walk")
	await _wait(1.0)
	_player.set_physics_process(false)
	_player.apprentice.play_for(0.0, false)
	_player.model.rotation.y = _yaw_of(sun.rotated(Vector3.UP, deg_to_rad(-20.0)))
	await _wait(1.5)
	await _shot("front", 3.4, sun, 1.1)
	_player.model.rotation.y = _yaw_of(-sun.rotated(Vector3.UP, deg_to_rad(20.0)))
	await _wait(0.3)
	await _shot("back", 3.4, sun, 1.1)
	_player.model.rotation.y = _yaw_of(sun.rotated(Vector3.UP, deg_to_rad(-40.0)))
	_player.apprentice.play_for(0.0, true)
	await _wait(1.2)
	await _shot("sketching", 2.4, sun, 1.5)
	get_tree().quit()


## Horizontal direction from the apprentice towards the sun.
func _towards_sun() -> Vector3:
	var lights := Game.level.find_children("*", "DirectionalLight3D", true, false)
	if lights.is_empty():
		return Vector3.BACK
	var d: Vector3 = lights[0].global_basis.z
	return Vector3(d.x, 0.0, d.z).normalized()


func _yaw_of(facing: Vector3) -> float:
	return atan2(-facing.x, -facing.z)


## Camera `dist` metres from the apprentice along `dir`, looking at about chest height.
func _shot(label: String, dist: float, dir: Vector3, height: float) -> void:
	_cam.current = true
	for i in 3:
		var focus := _player.global_position + Vector3.UP * 0.95
		_cam.global_position = focus + dir * dist + Vector3.UP * (height - 0.95)
		_cam.look_at(focus, Vector3.UP)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := _out.path_join("apprentice-%s.png" % label)
	var err := get_viewport().get_texture().get_image().save_png(path)
	print("SHOT %s: %s anim=%s" % [path, error_string(err), _player.apprentice.current])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
