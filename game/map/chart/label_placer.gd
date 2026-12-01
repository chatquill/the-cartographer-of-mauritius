class_name LabelPlacer
extends RefCounted
## Greedy label placement: most important names first, each tries a few spots around
## its anchor and takes the first that stays inside the chart and hits nothing.

const GAP := 6.0


## items: [{id, anchor: Vector2, size: Vector2, priority: int, mark: Rect2 (optional)}].
## With a mark (the place's own symbol), spots are taken around the mark, never on it.
## Returns id -> Rect2.
static func place(items: Array, area: Rect2, blocked: Array) -> Dictionary:
	var order := items.duplicate()
	order.sort_custom(func(a, b): return a.priority > b.priority if a.priority != b.priority else String(a.id) < String(b.id))
	var taken: Array[Rect2] = []
	for r in blocked:
		taken.append(r)
	var out := {}
	for item in order:
		var mark: Rect2 = item.get("mark", Rect2(item.anchor, Vector2.ZERO))
		for r in candidates_around(mark, item.size):
			if area.encloses(r) and not _hits(r, taken):
				out[item.id] = r
				taken.append(r)
				break
	return out


## Spots in order of preference: right, left, then above/below the mark.
static func candidates_around(mark: Rect2, size: Vector2) -> Array[Rect2]:
	var c := mark.get_center()
	var half := size * 0.5
	var spots: Array[Vector2] = [
		Vector2(mark.end.x + GAP, c.y - half.y),
		Vector2(mark.position.x - GAP - size.x, c.y - half.y),
		Vector2(mark.end.x + GAP * 0.5, mark.position.y - GAP - size.y),
		Vector2(mark.end.x + GAP * 0.5, mark.end.y + GAP),
		Vector2(c.x - half.x, mark.position.y - GAP - size.y),
		Vector2(c.x - half.x, mark.end.y + GAP),
		Vector2(mark.position.x - GAP * 0.5 - size.x, mark.position.y - GAP - size.y),
		Vector2(mark.position.x - GAP * 0.5 - size.x, mark.end.y + GAP),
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
