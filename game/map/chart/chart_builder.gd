class_name ChartBuilder
extends Node
## Builds the parchment chart in the background while the level plays, so opening
## the map never hitches:
##   1. samples terrain heights a few rows per frame (main thread, small time budget);
##   2. loads the terrain masks (threaded resource loads);
##   3. works out all geometry on a worker thread (ChartGeometry);
##   4. renders each layer once into a texture with mipmaps, then frees the viewports.
## Works for any extent: everything follows the bounds it is given.
##
## Masks: if the terrain root has `get_chart_mask(name) -> Image` it is used; otherwise
## res://terrain/masks/<terrain scene name>_<mask>.png, assumed to cover the map bounds.

signal built

enum Phase { IDLE, HEIGHTS, MASKS, GEOMETRY, RENDER, DONE }

## Height samples on the long side of the grid.
const GRID_LONG_SIDE := 512
## Chart texture size on the long side (pixels).
const CHART_LONG_SIDE := 1200
const FRAME_BUDGET_USEC := 3000
const MASK_NAMES := ["water", "river", "forest", "wetland", "cliff", "beach"]
const LAYERS := {
	"content": ChartPainter.Layer.CONTENT, "coast": ChartPainter.Layer.COAST,
	"rhumbs": ChartPainter.Layer.RHUMBS, "overlay": ChartPainter.Layer.OVERLAY,
}

var phase := Phase.IDLE
var projection: ChartProjection
var geometry: ChartGeometry
## Layer name -> Texture2D, filled when the build is done.
var textures := {}
## Heights grid (also used by the shader for land/sea washes).
var heights_texture: Texture2D

var _terrain: Node
var _w := 0
var _h := 0
var _row := 0
var _heights := PackedFloat32Array()
var _mask_paths := {}    # name -> res path being loaded
var _mask_images := {}   # name -> Image
var _task := -1
var _result: ChartGeometry
var _viewports := {}
var _render_frames := 0
var _fonts: ChartFonts


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_done() -> bool:
	return phase == Phase.DONE


func start(terrain: Node, bounds: Rect2) -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	for vp in _viewports.values():
		vp.queue_free()
	_viewports.clear()
	_terrain = terrain
	projection = ChartProjection.new(bounds, CHART_LONG_SIDE)
	var aspect := bounds.size.x / bounds.size.y
	_w = GRID_LONG_SIDE if aspect >= 1.0 else maxi(2, roundi(GRID_LONG_SIDE * aspect))
	_h = GRID_LONG_SIDE if aspect < 1.0 else maxi(2, roundi(GRID_LONG_SIDE / aspect))
	_heights.resize(_w * _h)
	_row = 0
	textures.clear()
	_request_masks()
	phase = Phase.HEIGHTS


func _process(_delta: float) -> void:
	match phase:
		Phase.HEIGHTS: _sample_heights()
		Phase.MASKS: _collect_masks()
		Phase.GEOMETRY: _poll_geometry()
		Phase.RENDER: _poll_render()


func _exit_tree() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


# --- 1. heights ---

func _sample_heights() -> void:
	var has_height := _terrain != null and _terrain.has_method("get_height")
	var t0 := Time.get_ticks_usec()
	var cell := projection.world_bounds.size / Vector2(_w, _h)
	while _row < _h and Time.get_ticks_usec() - t0 < FRAME_BUDGET_USEC:
		for x in _w:
			var p := projection.world_bounds.position + (Vector2(x, _row) + Vector2(0.5, 0.5)) * cell
			_heights[_row * _w + x] = _terrain.get_height(p.x, p.y) if has_height else 1.0
		_row += 1
	if _row >= _h:
		var img := Image.create_from_data(_w, _h, false, Image.FORMAT_RF, _heights.to_byte_array())
		heights_texture = ImageTexture.create_from_image(img)
		phase = Phase.MASKS


# --- 2. masks ---

func _request_masks() -> void:
	_mask_paths.clear()
	_mask_images.clear()
	if _terrain == null:
		return
	if _terrain.has_method("get_chart_mask"):
		for name in MASK_NAMES:
			var img: Image = _terrain.get_chart_mask(name)
			if img:
				_mask_images[name] = img
		return
	var scene := String(_terrain.scene_file_path)
	if scene == "":
		return
	var prefix := scene.get_base_dir().path_join("masks").path_join(scene.get_file().get_basename())
	for name in MASK_NAMES:
		var path := "%s_%s.png" % [prefix, name]
		if ResourceLoader.exists(path):
			ResourceLoader.load_threaded_request(path)
			_mask_paths[name] = path


## One finished mask per frame: get_image() reads back the texture.
func _collect_masks() -> void:
	for name in _mask_paths.keys():
		var status := ResourceLoader.load_threaded_get_status(_mask_paths[name])
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var tex := ResourceLoader.load_threaded_get(_mask_paths[name]) as Texture2D
			if tex:
				_mask_images[name] = tex.get_image()
		else:
			push_warning("Chart mask failed to load: %s" % _mask_paths[name])
		_mask_paths.erase(name)
		return
	_task = WorkerThreadPool.add_task(_compute_geometry, false, "Parchment chart")
	phase = Phase.GEOMETRY


# --- 3. geometry (worker thread: no scene access) ---

func _compute_geometry() -> void:
	var grids := {"heights": _heights}
	for name in _mask_images:
		grids[name] = _resample(_mask_images[name], _w, _h)
	var bounds := projection.world_bounds
	var feats := ChartData.load_features(bounds)
	_result = ChartGeometry.build(projection, _w, _h, grids, feats, ChartData.load_modern_water_points(bounds))


## Averages a mask down to the grid (0..1 per cell).
static func _resample(src: Image, w: int, h: int) -> PackedFloat32Array:
	var img := src.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_L8)
	img.resize(w, h, Image.INTERPOLATE_TRILINEAR)
	var bytes := img.get_data()
	var out := PackedFloat32Array()
	out.resize(w * h)
	for i in out.size():
		out[i] = bytes[i] / 255.0
	return out


func _poll_geometry() -> void:
	if not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	geometry = _result
	_result = null
	_mask_images.clear()
	if DisplayServer.get_name() == "headless":
		phase = Phase.DONE  # nothing to render without a GPU; geometry is still usable
		built.emit()
		return
	_start_render()


# --- 4. render once ---

func _start_render() -> void:
	_fonts = ChartFonts.new()
	for layer_name in LAYERS:
		var vp := SubViewport.new()
		vp.size = Vector2i(projection.chart_size)
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var painter := ChartPainter.new()
		painter.geometry = geometry
		painter.layer = LAYERS[layer_name]
		painter.fonts = _fonts
		painter.size = projection.chart_size
		vp.add_child(painter)
		add_child(vp)
		_viewports[layer_name] = vp
	_render_frames = 0
	phase = Phase.RENDER


func _poll_render() -> void:
	_render_frames += 1
	if _render_frames < 3:
		return
	for layer_name in _viewports:
		var vp: SubViewport = _viewports[layer_name]
		var img := vp.get_texture().get_image()
		img.generate_mipmaps()
		textures[layer_name] = ImageTexture.create_from_image(img)
		vp.queue_free()
	_viewports.clear()
	phase = Phase.DONE
	built.emit()
