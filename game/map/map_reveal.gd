class_name MapReveal
extends RefCounted
## Pure map-reveal logic: pencil around the player, survey cells that turn to ink.
## Knows nothing about rendering; the map screen reads `mask`.

signal cell_surveyed(cell_id: StringName)

## Share of a cell that must be pencilled in before walking alone surveys it.
const WALK_SURVEY_FRACTION := 0.7
const DEFAULT_REVEAL_RADIUS := 150.0

var mask: RevealMask
var reveal_radius: float

var _cells: Array[SurveyCell] = []
var _cell_index := {}                 # id -> index into _cells
var _cell_pixels: Array[PackedInt32Array] = []
var _pixel_cell := PackedInt32Array() # pixel -> cell index, -1 for none
var _walkable := PackedByteArray()    # pixel -> 1 if it counts toward walking a cell
var _walkable_total := PackedInt32Array()  # walkable pixel count per cell
var _walked := PackedInt32Array()     # pencilled walkable pixel count per cell
var _surveyed := {}                   # id -> true


## is_walkable(world_xz) -> bool decides which pixels count toward "walked 70%"
## (e.g. land only, so sea inside a cell is not required). Default: every pixel.
func _init(bounds: Rect2, pixel_size: float, cells: Array[SurveyCell], radius := DEFAULT_REVEAL_RADIUS, is_walkable := Callable()) -> void:
	mask = RevealMask.new(bounds, pixel_size)
	reveal_radius = radius
	_pixel_cell.resize(mask.pixel_count())
	_pixel_cell.fill(-1)
	_walkable.resize(mask.pixel_count())
	_walkable.fill(0)
	for cell in cells:
		if cell == null or not cell.is_valid() or _cell_index.has(cell.id):
			continue
		_add_cell(cell, is_walkable)


func _add_cell(cell: SurveyCell, is_walkable: Callable) -> void:
	var ci := _cells.size()
	_cells.append(cell)
	_cell_index[cell.id] = ci
	var pixels := PackedInt32Array()
	var walkable := 0
	# Only scan the polygon's bounding box: big maps have millions of pixels.
	var box := Rect2(cell.polygon[0], Vector2.ZERO)
	for p in cell.polygon:
		box = box.expand(p)
	var x0 := clampi(floori((box.position.x - mask.bounds.position.x) / mask.pixel_size), 0, mask.width - 1)
	var x1 := clampi(floori((box.end.x - mask.bounds.position.x) / mask.pixel_size), 0, mask.width - 1)
	var y0 := clampi(floori((box.position.y - mask.bounds.position.y) / mask.pixel_size), 0, mask.height - 1)
	var y1 := clampi(floori((box.end.y - mask.bounds.position.y) / mask.pixel_size), 0, mask.height - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var i := y * mask.width + x
			var centre := mask.pixel_center(i)
			if _pixel_cell[i] != -1 or not cell.contains(centre):
				continue
			_pixel_cell[i] = ci
			pixels.append(i)
			if not is_walkable.is_valid() or is_walkable.call(centre):
				_walkable[i] = 1
				walkable += 1
	_cell_pixels.append(pixels)
	_walkable_total.append(walkable)
	_walked.append(0)


func cell_count() -> int:
	return _cells.size()


func cells() -> Array[SurveyCell]:
	return _cells.duplicate()


## Call as the player moves. Pencils the area around them and surveys
## any cell that has now been walked enough.
func update_player_position(world: Vector2) -> void:
	var touched := {}
	for idx in mask.reveal_circle_indices(world, reveal_radius):
		var ci := _pixel_cell[idx]
		if ci >= 0 and _walkable[idx] == 1:
			_walked[ci] += 1
			touched[ci] = true
	for ci in touched:
		if walked_fraction(_cells[ci].id) >= WALK_SURVEY_FRACTION:
			survey_cell(_cells[ci].id)


## Turns a whole cell to ink (from a survey point, or after walking it).
func survey_cell(cell_id: StringName) -> void:
	if not _cell_index.has(cell_id) or _surveyed.has(cell_id):
		return
	var ci: int = _cell_index[cell_id]
	for idx in _cell_pixels[ci]:
		mask.set_state(idx, RevealMask.INK)
	_walked[ci] = _walkable_total[ci]
	_surveyed[cell_id] = true
	cell_surveyed.emit(cell_id)


func is_surveyed(cell_id: StringName) -> bool:
	return _surveyed.has(cell_id)


func surveyed_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in _surveyed:
		out.append(id)
	return out


func walked_fraction(cell_id: StringName) -> float:
	if not _cell_index.has(cell_id):
		return 0.0
	var ci: int = _cell_index[cell_id]
	var total := _walkable_total[ci]
	if total == 0:
		return 0.0
	return float(_walked[ci]) / total


## Macro-regions that still have at least one unsurveyed cell.
func regions_left() -> int:
	var open := {}
	for cell in _cells:
		if not _surveyed.has(cell.id):
			open[cell.region_id] = true
	return open.size()


## Whole-map progress: surveyed cells plus sketched main landmarks.
func progress_percent(landmarks_found: int, landmarks_total: int) -> int:
	var total := _cells.size() + landmarks_total
	if total == 0:
		return 100
	var done := _surveyed.size() + clampi(landmarks_found, 0, landmarks_total)
	return floori(100.0 * done / total)


## Restores a saved mask and surveyed list. Returns false if the mask doesn't fit this map.
func load_state(mask_bytes: PackedByteArray, surveyed: Array[StringName]) -> bool:
	if not mask.load_bytes(mask_bytes):
		return false
	_surveyed.clear()
	for ci in _cells.size():
		var n := 0
		for idx in _cell_pixels[ci]:
			if _walkable[idx] == 1 and mask.get_state(idx) >= RevealMask.PENCIL:
				n += 1
		_walked[ci] = n
	for id in surveyed:
		if _cell_index.has(id):
			_surveyed[id] = true
	return true
