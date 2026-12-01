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
var _walked := PackedInt32Array()     # pencilled pixel count per cell
var _surveyed := {}                   # id -> true


func _init(bounds: Rect2, pixel_size: float, cells: Array[SurveyCell], radius := DEFAULT_REVEAL_RADIUS) -> void:
	mask = RevealMask.new(bounds, pixel_size)
	reveal_radius = radius
	_pixel_cell.resize(mask.pixel_count())
	_pixel_cell.fill(-1)
	for cell in cells:
		if cell == null or not cell.is_valid() or _cell_index.has(cell.id):
			continue
		_add_cell(cell)


func _add_cell(cell: SurveyCell) -> void:
	var ci := _cells.size()
	_cells.append(cell)
	_cell_index[cell.id] = ci
	var pixels := PackedInt32Array()
	for i in mask.pixel_count():
		if _pixel_cell[i] == -1 and cell.contains(mask.pixel_center(i)):
			_pixel_cell[i] = ci
			pixels.append(i)
	_cell_pixels.append(pixels)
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
		if ci >= 0:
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
	_walked[ci] = _cell_pixels[ci].size()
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
	var total := _cell_pixels[ci].size()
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
			if mask.get_state(idx) >= RevealMask.PENCIL:
				n += 1
		_walked[ci] = n
	for id in surveyed:
		if _cell_index.has(id):
			_surveyed[id] = true
	return true
