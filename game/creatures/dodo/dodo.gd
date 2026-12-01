extends CharacterBody3D
## A placeholder dodo driven by DodoBrain. Stays inside its allowed zone.

const TURN_SPEED := 5.0
const STUCK_TIME := 2.0
const FAR_AWAY := Vector2(1e6, 1e6)

## Allowed zone in world x/z metres. Leave empty to use a 20 m square around the start point.
@export var zone_points: PackedVector2Array
@export var random_seed := 0

var brain: DodoBrain
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _stuck := 0.0
var _anim_time := 0.0

@onready var model: Node3D = $Model


func _ready() -> void:
	if zone_points.size() < 3:
		var c := Vector2(global_position.x, global_position.z)
		zone_points = PackedVector2Array([c + Vector2(-10, -10), c + Vector2(10, -10), c + Vector2(10, 10), c + Vector2(-10, 10)])
	var rng := RandomNumberGenerator.new()
	if random_seed != 0:
		rng.seed = random_seed
	else:
		rng.randomize()
	brain = DodoBrain.new(AllowedZone.new(zone_points), rng)
	DodoModel.build(model)


func _physics_process(delta: float) -> void:
	var pos := Vector2(global_position.x, global_position.z)
	var player_pos := FAR_AWAY
	if Game.player and is_instance_valid(Game.player):
		player_pos = Vector2(Game.player.global_position.x, Game.player.global_position.z)
	brain.tick(delta, pos, player_pos)
	var move := Vector2.ZERO
	if brain.wants_to_move(pos):
		move = (brain.target - pos).normalized() * brain.speed()
		if brain.zone.contains(pos) and not brain.zone.contains(pos + move * delta):
			move = Vector2.ZERO
	velocity.x = move.x
	velocity.z = move.y
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	move_and_slide()
	_check_stuck(delta, move, pos)
	_face(delta, move, pos, player_pos)
	_animate(delta, move.length() > 0.01)


func _check_stuck(delta: float, move: Vector2, before: Vector2) -> void:
	var moved := Vector2(global_position.x, global_position.z).distance_to(before)
	if move.length() > 0.01 and moved < move.length() * delta * 0.2:
		_stuck += delta
		if _stuck > STUCK_TIME:
			_stuck = 0.0
			brain.force_state(DodoBrain.State.REST)
	else:
		_stuck = 0.0


func _face(delta: float, move: Vector2, pos: Vector2, player_pos: Vector2) -> void:
	var look := move
	if look.length() < 0.01 and brain.state == DodoBrain.State.APPROACH:
		look = player_pos - pos
	if look.length() < 0.01:
		return
	var yaw := atan2(-look.x, -look.y)
	model.rotation.y = lerp_angle(model.rotation.y, yaw, clampf(TURN_SPEED * delta, 0.0, 1.0))


## Waddle while walking, sink down while resting.
func _animate(delta: float, walking: bool) -> void:
	_anim_time += delta * (9.0 if walking else 1.5)
	var resting := brain.state == DodoBrain.State.REST
	var target_y := -0.18 if resting else 0.0
	model.position.y = lerpf(model.position.y, target_y + (absf(sin(_anim_time)) * 0.05 if walking else 0.0), 0.2)
	model.rotation.z = sin(_anim_time) * (0.12 if walking else 0.0)
