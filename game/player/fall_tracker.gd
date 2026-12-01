class_name FallTracker
extends RefCounted
## Measures how far the player dropped, from the highest point of a fall to where they land.
## Landing in water is always safe.

var _airborne := false
var _peak := -INF
var _last_ground_y := -INF


## Returns the drop in metres on the frame the player lands, otherwise 0.
func update(on_floor: bool, y: float, in_water: bool) -> float:
	if in_water:
		reset()
		return 0.0
	if not on_floor:
		if not _airborne:
			_airborne = true
			_peak = maxf(_last_ground_y, y)
		else:
			_peak = maxf(_peak, y)
		return 0.0
	_last_ground_y = y
	if not _airborne:
		return 0.0
	var drop := maxf(0.0, _peak - y)
	_airborne = false
	_peak = -INF
	return drop


func reset() -> void:
	_airborne = false
	_peak = -INF
	_last_ground_y = -INF
