class_name TreeScatter
extends RefCounted
## Tiny tree symbols on a jittered grid over land: dense where the forest mask says
## forest, sparse elsewhere (the 1598 island was wooded almost everywhere).

const FOREST_CHANCE := 0.8
const OPEN_CHANCE := 0.15
const JITTER := 0.4


## land: 1 where a symbol may go. forest: 0..1 per cell. Returns positions in grid units.
static func scatter(land: PackedByteArray, forest: PackedFloat32Array, w: int, h: int, spacing: float, seed: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := PackedVector2Array()
	var nx := ceili(w / spacing)
	var ny := ceili(h / spacing)
	for gy in ny:
		for gx in nx:
			var p := Vector2(gx + 0.5 + rng.randf_range(-JITTER, JITTER), gy + 0.5 + rng.randf_range(-JITTER, JITTER)) * spacing
			var roll := rng.randf()
			var x := floori(p.x)
			var y := floori(p.y)
			if x < 0 or y < 0 or x >= w or y >= h:
				continue
			var i := y * w + x
			if land[i] == 0:
				continue
			if roll < (FOREST_CHANCE if forest[i] >= 0.5 else OPEN_CHANCE):
				out.append(p)
	return out
