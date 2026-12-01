class_name PlayerHealth
extends RefCounted
## Health rules from the GDD Health table. Pure logic, no nodes.

signal depleted
signal changed(current: float)

const MAX_HEALTH := 100.0
const HEAL_DELAY := 8.0          # seconds without damage before healing starts
const HEAL_RATE := MAX_HEALTH / 20.0  # full again in about 20 s
const MAX_BREATH := 30.0         # seconds of air underwater
const DROWN_RATE := 10.0         # health per second once out of air

const SAFE_FALL := 5.0
const HARD_FALL := 20.0
const LETHAL_FALL := 25.0
const DAMAGE_JUST_OVER_SAFE := 10.0
const DAMAGE_AT_HARD_FALL := 60.0

var current := MAX_HEALTH
var breath := MAX_BREATH
var _since_damage := 0.0


## Damage for a fall of `height` metres: none under 5 m, growing to 20 m, lethal from 25 m.
static func fall_damage(height: float) -> float:
	if height < SAFE_FALL:
		return 0.0
	if height >= LETHAL_FALL:
		return MAX_HEALTH
	if height <= HARD_FALL:
		var t := (height - SAFE_FALL) / (HARD_FALL - SAFE_FALL)
		return lerpf(DAMAGE_JUST_OVER_SAFE, DAMAGE_AT_HARD_FALL, t)
	var t2 := (height - HARD_FALL) / (LETHAL_FALL - HARD_FALL)
	return lerpf(DAMAGE_AT_HARD_FALL, MAX_HEALTH, t2)


func apply_damage(amount: float) -> void:
	if amount <= 0.0 or current <= 0.0:
		return
	current = maxf(0.0, current - amount)
	_since_damage = 0.0
	changed.emit(current)
	if current == 0.0:
		depleted.emit()


func tick(delta: float, underwater: bool) -> void:
	if underwater:
		var used := minf(breath, delta)
		breath -= used
		if delta - used > 0.0:
			apply_damage(DROWN_RATE * (delta - used))
	else:
		breath = MAX_BREATH
	_heal(delta)


func _heal(delta: float) -> void:
	if current <= 0.0 or current >= MAX_HEALTH:
		return
	var before := _since_damage
	_since_damage += delta
	var healing_time := _since_damage - maxf(HEAL_DELAY, before)
	if healing_time <= 0.0:
		return
	current = minf(MAX_HEALTH, current + HEAL_RATE * healing_time)
	changed.emit(current)


func restore_full() -> void:
	current = MAX_HEALTH
	breath = MAX_BREATH
	_since_damage = 0.0
	changed.emit(current)


func is_hurt() -> bool:
	return current < MAX_HEALTH


func is_depleted() -> bool:
	return current <= 0.0


func fraction() -> float:
	return current / MAX_HEALTH
