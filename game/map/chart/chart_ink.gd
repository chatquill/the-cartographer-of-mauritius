class_name ChartInk
extends RefCounted
## How strongly each reveal state shows on the chart. The shader gets these numbers
## as uniforms, so the rules live (and are tested) here.

## Line work of the land: hidden, light pencil, full ink.
const CONTENT := [0.0, 0.8, 1.0]
## The coastline: a faint guess, pencil, ink.
const COAST := [0.32, 0.85, 1.0]
const LABEL := [0.0, 0.75, 1.0]


static func content_strength(state: int) -> float:
	return CONTENT[clampi(state, 0, 2)]


static func coast_strength(state: int) -> float:
	return COAST[clampi(state, 0, 2)]


static func label_visible(state: int, sketched: bool) -> bool:
	return sketched or state >= RevealMask.PENCIL


static func label_alpha(state: int, sketched: bool) -> float:
	return 1.0 if sketched else LABEL[clampi(state, 0, 2)]
