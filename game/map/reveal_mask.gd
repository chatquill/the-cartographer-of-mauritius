class_name RevealMask
extends RefCounted
## A grid over the world (x, z in metres) that records how much of the map is drawn.
## Each pixel is UNKNOWN (blank parchment), PENCIL (walked near) or INK (surveyed).
## States only ever go up: ink is never turned back into pencil.

const UNKNOWN := 0
const PENCIL := 1
const INK := 2

var bounds: Rect2
var pixel_size: float
var width: int
var height: int
var _data := PackedByteArray()


func _init(world_bounds: Rect2, size_m: float) -> void:
	assert(size_m > 0.0, "pixel size must be positive")
	bounds = world_bounds
	pixel_size = size_m
	width = maxi(1, ceili(bounds.size.x / pixel_size))
	height = maxi(1, ceili(bounds.size.y / pixel_size))
	_data.resize(width * height)
	_data.fill(UNKNOWN)


func pixel_count() -> int:
	return _data.size()


## Pixel index for a world point, or -1 when the point is outside the map.
func index_at(world: Vector2) -> int:
	var local := (world - bounds.position) / pixel_size
	var x := floori(local.x)
	var y := floori(local.y)
	if x < 0 or y < 0 or x >= width or y >= height:
		return -1
	return y * width + x


func pixel_center(index: int) -> Vector2:
	var x := index % width
	var y := index / width
	return bounds.position + Vector2(x + 0.5, y + 0.5) * pixel_size


func get_state(index: int) -> int:
	if index < 0 or index >= _data.size():
		return UNKNOWN
	return _data[index]


func get_state_at(world: Vector2) -> int:
	return get_state(index_at(world))


## Raises a pixel to `state`. Never lowers it.
func set_state(index: int, state: int) -> void:
	if index < 0 or index >= _data.size():
		return
	if state > _data[index]:
		_data[index] = state


## Pencils in every blank pixel whose centre lies within `radius` of `center`.
## Returns the indices that changed.
func reveal_circle_indices(center: Vector2, radius: float) -> PackedInt32Array:
	var changed := PackedInt32Array()
	var local := (center - bounds.position) / pixel_size
	var r_px := radius / pixel_size
	var x0 := maxi(0, floori(local.x - r_px))
	var x1 := mini(width - 1, ceili(local.x + r_px))
	var y0 := maxi(0, floori(local.y - r_px))
	var y1 := mini(height - 1, ceili(local.y + r_px))
	var r2 := r_px * r_px
	for y in range(y0, y1 + 1):
		var dy := (y + 0.5) - local.y
		for x in range(x0, x1 + 1):
			var dx := (x + 0.5) - local.x
			if dx * dx + dy * dy > r2:
				continue
			var i := y * width + x
			if _data[i] == UNKNOWN:
				_data[i] = PENCIL
				changed.append(i)
	return changed


## Same as reveal_circle_indices, returning only how many pixels changed.
func reveal_circle(center: Vector2, radius: float) -> int:
	return reveal_circle_indices(center, radius).size()


func count_at_least(state: int) -> int:
	var n := 0
	for v in _data:
		if v >= state:
			n += 1
	return n


func to_bytes() -> PackedByteArray:
	return _data.duplicate()


## Replaces the mask with saved bytes. Returns false (and changes nothing) if the size is wrong.
func load_bytes(bytes: PackedByteArray) -> bool:
	if bytes.size() != _data.size():
		return false
	_data = bytes.duplicate()
	return true
