class_name ChartScale
extends RefCounted
## Scale bar in Dutch miles, as on charts of the 1590s.
## A Dutch (German geographic) mile is 1/15 of a degree of the equator:
## 40 075 017 m / 360 / 15 = 7421 m. Source: https://en.wikipedia.org/wiki/German_mile

const DUTCH_MILE_M := 7421.0
const STEPS := [0.25, 0.5, 1.0, 2.0, 3.0, 4.0, 5.0, 10.0]


## Returns Vector2(miles, length in pixels): the longest round bar that fits max_px.
static func pick(metres_per_px: float, max_px: float) -> Vector2:
	var best := Vector2(STEPS[0], STEPS[0] * DUTCH_MILE_M / metres_per_px)
	for miles: float in STEPS:
		var px := miles * DUTCH_MILE_M / metres_per_px
		if px <= max_px:
			best = Vector2(miles, px)
	return best
