extends CanvasLayer
## Journal / map screen (M, Tab or Back). Pauses the game. Two pages: the map and
## the sketchbook. Reads Game.reveal; never changes it.

const PAGE_MAP := 0
const PAGE_SKETCHBOOK := 1
## Height texture size cap for the map (samples per side).
const MAX_HEIGHT_SAMPLES := 512
## Longest side of the map on screen, in pixels.
const MAP_SIZE := 860.0
## Contour spacing: 10 m on small maps, 25 m on big ones.
const BIG_MAP := 3000.0

var _root: Control
var _title: Label
var _map_panel: PanelContainer
var _map_image: TextureRect
var _map_stack: Control
var _markers: Control
var _book_panel: PanelContainer
var _page: Control
var _page_index := PAGE_MAP
var _heights_tex: Texture2D
var _bounds := Rect2(0, 0, 1, 1)


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false
	_warm_heights.call_deferred()


func _warm_heights() -> void:
	if Game.reveal:
		_bounds = Game.reveal.mask.bounds
		_heights_tex = _build_heights(Game.reveal.mask)


func is_open() -> bool:
	return _root.visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		if is_open():
			close()
		elif not Game.is_control_locked():
			open()
		get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed("tool_wheel"):
		_show_page(1 - _page_index)
		get_viewport().set_input_as_handled()


func open() -> void:
	if Game.reveal == null:
		return
	Game.lock_control()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()
	_root.visible = true


func close() -> void:
	_root.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.unlock_control()


func _refresh() -> void:
	var mask := Game.reveal.mask
	if _bounds != mask.bounds or _heights_tex == null:
		_bounds = mask.bounds
		_heights_tex = _build_heights(mask)
	var img := Image.create_from_data(mask.width, mask.height, false, Image.FORMAT_R8, mask.to_bytes())
	var mat := _map_image.material as ShaderMaterial
	mat.set_shader_parameter("mask", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("heights", _heights_tex)
	mat.set_shader_parameter("has_heights", _heights_tex != null)
	_markers.set("bounds", _bounds)
	# Keep the map's real proportions (the Grand Port slice is taller than wide).
	var aspect := _bounds.size.x / _bounds.size.y
	_map_stack.custom_minimum_size = Vector2(MAP_SIZE * minf(aspect, 1.0), MAP_SIZE * minf(1.0 / aspect, 1.0))
	mat.set_shader_parameter("contour_step", 25.0 if maxf(_bounds.size.x, _bounds.size.y) > BIG_MAP else 10.0)
	_markers.queue_redraw()
	_page.queue_redraw()
	_title.text = Game.progress_text()
	_show_page(_page_index)


## Samples the level terrain once (if it offers get_height) so the map can draw coast and contours.
func _build_heights(mask: RevealMask) -> Texture2D:
	var terrain: Node3D = Game.level.get_terrain() if Game.level and Game.level.has_method("get_terrain") else null
	if terrain == null or not terrain.has_method("get_height"):
		return null
	# The shader samples by UV, so a coarser grid is fine and keeps big maps fast.
	var step := maxi(1, ceili(maxf(mask.width, mask.height) / float(MAX_HEIGHT_SAMPLES)))
	var w_px := ceili(mask.width / float(step))
	var h_px := ceili(mask.height / float(step))
	var cell := mask.bounds.size / Vector2(w_px, h_px)
	var img := Image.create(w_px, h_px, false, Image.FORMAT_RF)
	for y in h_px:
		for x in w_px:
			var w := mask.bounds.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * cell
			img.set_pixel(x, y, Color(terrain.get_height(w.x, w.y), 0, 0))
	return ImageTexture.create_from_image(img)


func _show_page(index: int) -> void:
	_page_index = index
	_map_panel.visible = index == PAGE_MAP
	_book_panel.visible = index == PAGE_SKETCHBOOK


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var table := ColorRect.new()
	table.color = Color(0.22, 0.14, 0.08)
	table.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(table)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 10)
	column.offset_top = 20
	column.offset_bottom = -20
	_root.add_child(column)

	_title = UiStyle.ink_label("", 40)
	_title.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 30)
	column.add_child(tabs)
	tabs.add_child(_tab_button("TAB_MAP", PAGE_MAP))
	tabs.add_child(_tab_button("TAB_SKETCHBOOK", PAGE_SKETCHBOOK))
	var hint := UiStyle.ink_label(tr("MAP_HINT"), 22)
	hint.add_theme_color_override("font_color", UiStyle.PARCHMENT_DARK)
	tabs.add_child(hint)

	var centre := CenterContainer.new()
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(centre)
	_build_map_page(centre)
	_build_book_page(centre)


func _tab_button(key: String, index: int) -> Button:
	var b := Button.new()
	b.text = tr(key)
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UiStyle.handwriting())
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	b.pressed.connect(_show_page.bind(index))
	return b


func _build_map_page(parent: Control) -> void:
	_map_panel = PanelContainer.new()
	_map_panel.add_theme_stylebox_override("panel", UiStyle.parchment_box(3))
	parent.add_child(_map_panel)
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(MAP_SIZE, MAP_SIZE)
	_map_panel.add_child(stack)
	_map_stack = stack
	_map_image = TextureRect.new()
	_map_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_image.stretch_mode = TextureRect.STRETCH_SCALE
	# A white placeholder texture gives the shader something to draw over.
	var white := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	_map_image.texture = ImageTexture.create_from_image(white)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://map/map_view.gdshader")
	mat.set_shader_parameter("paper_noise", _paper_noise())
	_map_image.material = mat
	stack.add_child(_map_image)
	_markers = load("res://map/map_markers.gd").new()
	_markers.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.add_child(_markers)


func _build_book_page(parent: Control) -> void:
	_book_panel = PanelContainer.new()
	_book_panel.add_theme_stylebox_override("panel", UiStyle.parchment_box(3))
	parent.add_child(_book_panel)
	_page = load("res://map/sketchbook_page.gd").new()
	_page.custom_minimum_size = Vector2(760, 860)
	_book_panel.add_child(_page)
	_page.set("entry", null)
	Game.map_changed.connect(_pick_book_entry)
	_pick_book_entry.call_deferred()


## The slice has one creature page; show the first creature entry the level registered.
func _pick_book_entry() -> void:
	for entry: SketchEntry in Game.entries.values():
		if entry.kind == Journal.Kind.CREATURE:
			_page.set("entry", entry)
			_page.queue_redraw()
			return


func _paper_noise() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = noise
	return tex
