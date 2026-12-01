class_name LabelPlacer
extends RefCounted
## Greedy label placement: most important names first, each tries a few spots around
## its anchor and takes the first that stays inside the chart and hits nothing.

const GAP := 6.0


## items: [{id, anchor: Vector2, size: Vector2, priority: int}]. Returns id -> Rect2.
static func place(items: Array, area: Rect2, blocked: Array) -> Dictionary:
	var order := items.duplicate()
	order.sort_custom(func(a, b): return a.priority > b.priority if a.priority != b.priority else String(a.id) < String(b.id))
	var taken: Array[Rect2] = []
	for r in blocked:
		taken.append(r)
	var out := {}
	for item in order:
		for r in candidates(item.anchor, item.size):
			if area.encloses(r) and not _hits(r, taken):
				out[item.id] = r
				taken.append(r)
				break
	return out


## Spots in order of preference: right, left, then above/below.
static func candidates(anchor: Vector2, size: Vector2) -> Array[Rect2]:
	var half := size * 0.5
	var spots: Array[Vector2] = [
		Vector2(anchor.x + GAP, anchor.y - half.y),
		Vector2(anchor.x - GAP - size.x, anchor.y - half.y),
		Vector2(anchor.x + GAP * 0.5, anchor.y - GAP - size.y),
		Vector2(anchor.x + GAP * 0.5, anchor.y + GAP),
		Vector2(anchor.x - half.x, anchor.y - GAP - size.y),
		Vector2(anchor.x - half.x, anchor.y + GAP),
		Vector2(anchor.x - GAP * 0.5 - size.x, anchor.y - GAP - size.y),
		Vector2(anchor.x - GAP * 0.5 - size.x, anchor.y + GAP),
	]
	var out: Array[Rect2] = []
	for p in spots:
		out.append(Rect2(p, size))
	return out


static func _hits(r: Rect2, taken: Array[Rect2]) -> bool:
	for t in taken:
		if r.intersects(t):
			return true
	return false
