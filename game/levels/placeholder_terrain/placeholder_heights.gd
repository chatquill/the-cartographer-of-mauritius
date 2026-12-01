class_name PlaceholderHeights
extends RefCounted
## Height function for the stand-in test island (not real Mauritius): a 1 km square map
## with a wobbly coastline, a gentle south beach, a main hill and a cliff-sided mesa.
## Sea level is y = 0. -Z is north.

const BOUNDS := Rect2(-500, -500, 1000, 1000)
const COAST_RADIUS := 390.0
const LAND_HEIGHT := 6.0
const SEA_DEPTH := 12.0
const MAIN_HILL := Vector2(80, -120)
const MAIN_HILL_HEIGHT := 70.0
const MAIN_HILL_SPREAD := 90.0
const SECOND_HILL := Vector2(-150, -220)
const SECOND_HILL_HEIGHT := 35.0
const SECOND_HILL_SPREAD := 60.0
const MESA := Vector2(-180, 80)
const MESA_RADIUS := 40.0
const MESA_HEIGHT := 32.0
const MESA_CLIFF_WIDTH := 6.0
const RAMP_HALF_WIDTH := 6.0
const RAMP_LENGTH := 80.0


static func height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var shore := _coast_radius(p.angle()) - p.length()  # metres inland (negative = sea)
	var base: float
	if shore >= 0.0:
		base = LAND_HEIGHT * tanh(shore / 60.0)
	else:
		base = -SEA_DEPTH * tanh(-shore / 120.0)
	var land := smoothstep(0.0, 120.0, shore)
	var hills := _bump(p, MAIN_HILL, MAIN_HILL_HEIGHT, MAIN_HILL_SPREAD) \
		+ _bump(p, SECOND_HILL, SECOND_HILL_HEIGHT, SECOND_HILL_SPREAD) \
		+ 3.0 * sin(x / 37.0) * cos(z / 53.0)
	return base + land * (hills + _mesa(p))


static func _coast_radius(angle: float) -> float:
	return COAST_RADIUS + 25.0 * sin(3.0 * angle) + 15.0 * sin(5.0 * angle + 1.0)


static func _bump(p: Vector2, centre: Vector2, h: float, spread: float) -> float:
	return h * exp(-p.distance_squared_to(centre) / (2.0 * spread * spread))


## Flat-topped rock with steep cliffs and one walkable ramp down its south side.
static func _mesa(p: Vector2) -> float:
	var d := p.distance_to(MESA)
	var top := MESA_HEIGHT * (1.0 - smoothstep(MESA_RADIUS, MESA_RADIUS + MESA_CLIFF_WIDTH, d))
	var along := p.y - (MESA.y + MESA_RADIUS)
	var ramp := 0.0
	if absf(p.x - MESA.x) < RAMP_HALF_WIDTH and along > -MESA_RADIUS and along < RAMP_LENGTH:
		ramp = MESA_HEIGHT * clampf(1.0 - along / RAMP_LENGTH, 0.0, 1.0)
	return maxf(top, ramp)
