class_name DodoBrain
extends RefCounted
## Dodo behaviour: wander, walk up to the player (they have no fear of people), rest.
## Pure state machine on the x-z plane; the dodo node does the moving.

enum State { WANDER, APPROACH, REST }

const NOTICE_RADIUS := 8.0
const FORGET_RADIUS := 14.0
const STOP_DISTANCE := 1.8
const ARRIVE_DISTANCE := 0.6
const CURIOSITY_TIME := 12.0
const BORED_COOLDOWN := 20.0
const REST_CHANCE := 0.5
const REST_MIN := 4.0
const REST_MAX := 9.0
const WANDER_SPEED := 1.0
const APPROACH_SPEED := 1.6

var state := State.WANDER
var target := Vector2.ZERO
var zone: AllowedZone

var _rng: RandomNumberGenerator
var _timer := 0.0
var _cooldown := 0.0
var _has_target := false


func _init(allowed: AllowedZone, rng: RandomNumberGenerator) -> void:
	zone = allowed
	_rng = rng


func tick(delta: float, pos: Vector2, player: Vector2) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	var player_dist := pos.distance_to(player)
	if state == State.APPROACH:
		_timer += delta
		if _timer >= CURIOSITY_TIME or player_dist > FORGET_RADIUS:
			_cooldown = BORED_COOLDOWN
			_start_wander()
		else:
			target = zone.clamp_point(player)
		return
	if player_dist <= NOTICE_RADIUS and _cooldown <= 0.0:
		state = State.APPROACH
		_timer = 0.0
		target = zone.clamp_point(player)
		return
	if state == State.REST:
		_timer -= delta
		if _timer <= 0.0:
			_start_wander()
		return
	_wander(pos)


func _wander(pos: Vector2) -> void:
	if not _has_target or not zone.contains(target):
		_pick_target()
	elif pos.distance_to(target) <= ARRIVE_DISTANCE:
		if _rng.randf() < REST_CHANCE:
			force_state(State.REST)
		else:
			_pick_target()


func _start_wander() -> void:
	state = State.WANDER
	_pick_target()


func _pick_target() -> void:
	target = zone.random_point(_rng)
	_has_target = true


func force_state(new_state: State) -> void:
	state = new_state
	if new_state == State.REST:
		_timer = _rng.randf_range(REST_MIN, REST_MAX)
	elif new_state == State.APPROACH:
		_timer = 0.0


## Stop trying (e.g. stuck on a rock): rest, and ignore the player for a while.
func give_up() -> void:
	force_state(State.REST)
	_cooldown = BORED_COOLDOWN


func wants_to_move(pos: Vector2) -> bool:
	match state:
		State.REST:
			return false
		State.APPROACH:
			return pos.distance_to(target) > STOP_DISTANCE
		_:
			return _has_target and pos.distance_to(target) > ARRIVE_DISTANCE


func speed() -> float:
	return APPROACH_SPEED if state == State.APPROACH else WANDER_SPEED


func state_name() -> String:
	return State.keys()[state].to_lower()
