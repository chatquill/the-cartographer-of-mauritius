extends CharacterBody3D
## The apprentice: walk / jog / sprint, over-the-shoulder camera with a first-person
## toggle, simple surface swimming, fall damage and waking at camp.

const MOUSE_SENSITIVITY := 0.0025
const STICK_LOOK_SPEED := 2.6
const PITCH_MIN := deg_to_rad(-75.0)
const PITCH_MAX := deg_to_rad(60.0)
const GROUND_ACCEL := 12.0
const AIR_ACCEL := 3.0
const TURN_SPEED := 10.0
const EYE_HEIGHT := 1.62
const SHOULDER_HEIGHT := 1.55
const SHOULDER_OFFSET := 0.55
const ARM_LENGTH := 3.2
## Feet deeper than this below the water surface means swimming.
const SWIM_DEPTH := 1.15
## Below this the player has fallen out of the world: treat it like a lethal fall.
const KILL_DEPTH := 100.0
## After a teleport, hold still up to this long until there is ground under the feet.
const SETTLE_TIME := 2.0
const WAKE_NOTES := ["WAKE_NOTE_1", "WAKE_NOTE_2", "WAKE_NOTE_3"]

@export var first_person := false

var health := PlayerHealth.new()
var fall_tracker := FallTracker.new()
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _reveal_timer := 0.0
var _swimming := false
var _waking := false
var _start_position := Vector3.ZERO
var _safe_position := Vector3.ZERO
var _settle := 0.0

@onready var pivot: Node3D = $CameraPivot
@onready var arm: SpringArm3D = $CameraPivot/SpringArm
@onready var camera: Camera3D = $CameraPivot/SpringArm/Camera
@onready var model: Node3D = $Model
@onready var apprentice: ApprenticeVisual = $Model/Apprentice
@onready var sketcher: Node = $SketchController


func _ready() -> void:
	Game.player = self
	floor_max_angle = MovementRules.MAX_SLOPE
	floor_snap_length = 0.6
	floor_constant_speed = true
	arm.add_excluded_object(get_rid())
	health.depleted.connect(_on_health_depleted)
	_start_position = global_position
	_safe_position = global_position
	_apply_camera_mode()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func get_look_yaw() -> float:
	return pivot.rotation.y


func set_look_yaw(yaw: float) -> void:
	pivot.rotation.y = yaw
	model.rotation.y = yaw


func set_start_position(pos: Vector3) -> void:
	_start_position = pos
	_safe_position = pos


## Last place the player stood on the ground (saved instead of a mid-air position).
func get_safe_position() -> Vector3:
	return _safe_position


func teleport(pos: Vector3) -> void:
	global_position = pos
	_safe_position = pos
	velocity = Vector3.ZERO
	fall_tracker.reset()
	_settle = SETTLE_TIME
	if Game.level and Game.level.has_method("on_player_teleported"):
		Game.level.on_player_teleported()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(Vector2(event.relative) * MOUSE_SENSITIVITY)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Game.is_control_locked():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("toggle_camera"):
		first_person = not first_person
	elif event.is_action_pressed("interact"):
		Game.interact()


func _look(delta: Vector2) -> void:
	pivot.rotation.y -= delta.x
	pivot.rotation.x = clampf(pivot.rotation.x - delta.y, PITCH_MIN, PITCH_MAX)


func _process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick != Vector2.ZERO and not Game.is_control_locked():
		_look(stick * STICK_LOOK_SPEED * delta)
	_apply_camera_mode()


## Sketching always uses the first-person view.
func _apply_camera_mode() -> void:
	var fp: bool = first_person or (sketcher != null and sketcher.is_sketching())
	arm.spring_length = 0.0 if fp else ARM_LENGTH
	arm.position = Vector3.ZERO if fp else Vector3(SHOULDER_OFFSET, 0, 0)
	pivot.position.y = EYE_HEIGHT if fp else SHOULDER_HEIGHT
	var shadow_mode := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if fp else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = shadow_mode


func _physics_process(delta: float) -> void:
	if _settle > 0.0 and not _ground_below():
		_settle -= delta
		velocity = Vector3.ZERO
		return
	_settle = 0.0
	var locked := Game.is_control_locked() or _waking
	var input := Vector2.ZERO if locked else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := Basis(Vector3.UP, pivot.rotation.y) * Vector3(input.x, 0, input.y)
	var speed := MovementRules.target_speed(input.length(), not locked and Input.is_action_pressed("sprint"), not locked and Input.is_action_pressed("walk"))
	_swimming = global_position.y < Game.water_level - SWIM_DEPTH
	if _swimming:
		speed = minf(speed, MovementRules.SWIM_SPEED * (1.5 if Input.is_action_pressed("sprint") else 1.0))
	var accel := GROUND_ACCEL if is_on_floor() or _swimming else AIR_ACCEL
	var horizontal := Vector2(velocity.x, velocity.z).lerp(Vector2(dir.x, dir.z) * speed, clampf(accel * delta, 0.0, 1.0))
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	_vertical_motion(delta, locked)
	move_and_slide()
	_turn_model(delta, dir)
	apprentice.play_for(Vector2(velocity.x, velocity.z).length(), sketcher.is_sketching())
	_check_fall()
	if is_on_floor() and not _swimming:
		_safe_position = global_position
	if global_position.y < Game.water_level - KILL_DEPTH:
		_on_health_depleted()
	elif _swimming and not _waking and Game.level and Game.level.has_method("is_open_sea") 			and Game.level.is_open_sea(global_position.x, global_position.z):
		_wash_ashore()
	health.tick(delta, false)
	_reveal_timer -= delta
	if _reveal_timer <= 0.0:
		_reveal_timer = Game.REVEAL_INTERVAL
		Game.update_player_reveal(global_position)


func _vertical_motion(delta: float, locked: bool) -> void:
	if _swimming:
		var float_y := Game.water_level - SWIM_DEPTH
		velocity.y = clampf((float_y - global_position.y) * 3.0, -2.0, 2.0)
	elif not is_on_floor():
		velocity.y -= gravity * delta
	elif not locked and Input.is_action_just_pressed("jump"):
		velocity.y = MovementRules.JUMP_VELOCITY


func _turn_model(delta: float, dir: Vector3) -> void:
	var target_yaw := model.rotation.y
	if first_person:
		target_yaw = pivot.rotation.y
	elif dir.length() > 0.1:
		target_yaw = atan2(-dir.x, -dir.z)
	model.rotation.y = lerp_angle(model.rotation.y, target_yaw, clampf(TURN_SPEED * delta, 0.0, 1.0))


func _check_fall() -> void:
	var drop := fall_tracker.update(is_on_floor(), global_position.y, _swimming)
	if drop > 0.0:
		health.apply_damage(PlayerHealth.fall_damage(drop))


## At 0 health: fade to ink, wake at the nearest unlocked camp or cairn, lose nothing.
func _on_health_depleted() -> void:
	if _waking:
		return
	await _fade_and_move(Game.respawn_position(global_position, _start_position))
	Game.toast(tr(WAKE_NOTES[randi() % WAKE_NOTES.size()]))


## Swimming out past the reef: a wave carries the apprentice back to the last dry ground.
func _wash_ashore() -> void:
	await _fade_and_move(_safe_position + Vector3.UP * 0.3)
	Game.toast(tr("WASHED_ASHORE"))


func _fade_and_move(target: Vector3) -> void:
	_waking = true
	Game.lock_control()
	if Game.hud:
		await Game.hud.ink_fade(true)
	teleport(target)
	health.restore_full()
	Game.update_player_reveal(global_position)
	if Game.hud:
		await Game.hud.ink_fade(false)
	_waking = false
	Game.unlock_control()


func _ground_below() -> bool:
	var from := global_position + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.0)
	query.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
