extends CanvasLayer
## Journal / map screen (M, Tab or Back). Pauses the game. Two pages: the map and
## the sketchbook. Reads Game.reveal; never changes it.
## The map is a parchment chart in the 1590s Dutch style, built from the real terrain
## and data/*.json in the background (ChartBuilder) and only composited when opened.

const PAGE_MAP := 0
const PAGE_SKETCHBOOK := 1
## Longest side of the map on screen, in pixels.
const MAP_SIZE := 840.0
## A sketched landmark this close (metres) to a chart place is that place.
const SKETCH_MATCH_M := 400.0
const MAP_STRINGS := "res://map/i18n/map_strings.en.translation"

static var _strings_added := false

var _root: Control
var _title: Label
var _tabs: HFlowContainer
var _map_panel: PanelContainer
var _map_image: TextureRect
var _map_stack: Control
var _markers: Control
var _book_panel: PanelContainer
var _page: Control
var _page_index := PAGE_MAP
var _bounds := Rect2(0, 0, 1, 1)
var _labels: ChartLabels
var _names_button: Button
var _builder: ChartBuilder
var _mask_tex: ImageTexture


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_strings()
	_builder = ChartBuilder.new()
	add_child(_builder)
	_builder.built.connect(_on_chart_built)
	_build()
	_root.visible = false
	_start_chart.call_deferred()


static func _add_strings() -> void:
	if _strings_added or not ResourceLoader.exists(MAP_STRINGS):
		return
	TranslationServer.add_translation(load(MAP_STRINGS))
	_strings_added = true


## Starts building the chart as soon as the level's map exists, long before it is opened.
func _start_chart() -> void:
	if Game.reveal == null:
		return
	_bounds = Game.reveal.mask.bounds
	var terrain: Node = Game.level.get_terrain() if Game.level and Game.level.has_method("get_terrain") else null
	_builder.start(terrain, _bounds)


func _on_chart_built() -> void:
	var mat := _map_image.material as ShaderMaterial
	mat.set_shader_parameter("heights", _builder.heights_texture)
	mat.set_shader_parameter("has_heights", _builder.heights_texture != null)
	for layer_name in _builder.textures:
		mat.set_shader_parameter(layer_name, _builder.textures[layer_name])
	mat.set_shader_parameter("has_layers", _builder.textures.size() == ChartBuilder.LAYERS.size())
	_labels.geometry = _builder.geometry
	_labels.invalidate()
	if is_open():
		_refresh()


## True once the chart layers are cached (opening the map then only uploads the mask).
func is_chart_ready() -> bool:
	return _builder.is_done()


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
	if _bounds != mask.bounds:
		_start_chart()
	# Only the reveal mask is new on each open; the chart layers are cached textures.
	var img := Image.create_from_data(mask.width, mask.height, false, Image.FORMAT_R8, mask.to_bytes())
	if _mask_tex and _mask_tex.get_size() == Vector2(img.get_size()):
		_mask_tex.update(img)
	else:
		_mask_tex = ImageTexture.create_from_image(img)
	var mat := _map_image.material as ShaderMaterial
	mat.set_shader_parameter("mask", _mask_tex)
	_markers.set("bounds", _bounds)
	_title.text = Game.progress_text()
	_fit_map()
	_match_sketches()
	_markers.queue_redraw()
	_labels.queue_redraw()
	_page.queue_redraw()
	_update_names_button()
	_show_page(_page_index)


## Sketched landmarks (journal ids) are matched to chart places by position, so the
## chart labels them in full ink and the markers don't write a second name.
func _match_sketches() -> void:
	var chart_ids := {}
	var labelled := {}
	for node in get_tree().get_nodes_in_group(Sketchable.GROUP):
		var s := node as Sketchable
		if s == null or s.entry == null or s.entry.kind != Journal.Kind.LANDMARK:
			continue
		var f := _labels.feature_near(Vector2(s.global_position.x, s.global_position.z), SKETCH_MATCH_M)
		if f == null:
			continue
		labelled[s.entry.id] = true
		if Game.journal.has_entry(s.entry.id):
			chart_ids[f.id] = true
	_labels.sketched = chart_ids
	_markers.set("chart_ids", labelled)
	var marks := _marker_rects()
	# Sketches the chart has no place for are named by the markers layer: keep clear of them.
	for node in get_tree().get_nodes_in_group(Sketchable.GROUP):
		var s := node as Sketchable
		if s and s.entry and s.entry.kind == Journal.Kind.LANDMARK and not labelled.has(s.entry.id) and Game.journal.has_entry(s.entry.id):
			var p: Vector2 = _markers.world_to_map(Vector2(s.global_position.x, s.global_position.z))
			marks.append(Rect2(p - Vector2(14, 12), Vector2(28, 20)))
			marks.append(_markers.label_rect(p, s.entry.display_name()))
	_labels.extra_marks = marks


## Keeps the map's real proportions (the slice is taller than wide) and fits it under
## the header in any window size.
func _fit_map() -> void:
	var view := _root.get_viewport_rect().size
	var header := _title.get_combined_minimum_size().y + _tabs.get_combined_minimum_size().y
	var avail := Vector2(view.x - 60.0, view.y - header - 110.0)
	var size := ChartLayout.fit_map(_bounds.size.x / _bounds.size.y, avail, MAP_SIZE)
	_map_stack.custom_minimum_size = size
	_map_stack.size = size


## Screen rects of camps, cairns and the player on the map, for label placement.
func _marker_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id in Game.journal.travel_points:
		if Game.travel_positions.has(id):
			var p: Vector3 = Game.travel_positions[id]
			out.append(Rect2(_markers.world_to_map(Vector2(p.x, p.z)) - Vector2(16, 14), Vector2(32, 24)))
	if Game.player and is_instance_valid(Game.player):
		var pp := Game.player.global_position
		out.append(Rect2(_markers.world_to_map(Vector2(pp.x, pp.z)) - Vector2(16, 16), Vector2(32, 32)))
	return out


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
	column.offset_left = 20
	column.offset_right = -20
	column.offset_bottom = -20
	_root.add_child(column)

	_title = UiStyle.ink_label("", 40)
	_title.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)

	# A flow container wraps the tabs and hints onto more lines in narrow windows.
	var tabs := HFlowContainer.new()
	tabs.alignment = FlowContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("h_separation", 30)
	_tabs = tabs
	column.add_child(tabs)
	tabs.add_child(_tab_button("TAB_MAP", PAGE_MAP))
	tabs.add_child(_tab_button("TAB_SKETCHBOOK", PAGE_SKETCHBOOK))
	var hint := UiStyle.ink_label(tr("MAP_HINT"), 22)
	hint.add_theme_color_override("font_color", UiStyle.PARCHMENT_DARK)
	tabs.add_child(hint)
	_names_button = _tab_button("", PAGE_MAP)
	_names_button.add_theme_font_size_override("font_size", 22)
	_names_button.pressed.connect(_toggle_dutch_names)
	tabs.add_child(_names_button)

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
	mat.shader = load("res://map/parchment.gdshader")
	mat.set_shader_parameter("paper_noise", _paper_noise())
	mat.set_shader_parameter("content_strength", Vector3(ChartInk.CONTENT[0], ChartInk.CONTENT[1], ChartInk.CONTENT[2]))
	mat.set_shader_parameter("coast_strength", Vector3(ChartInk.COAST[0], ChartInk.COAST[1], ChartInk.COAST[2]))
	_map_image.material = mat
	stack.add_child(_map_image)
	_labels = ChartLabels.new()
	_labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.names.load_setting()
	_labels.resized.connect(_labels.queue_redraw)
	stack.add_child(_labels)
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


func _toggle_dutch_names() -> void:
	_labels.names.use_dutch = not _labels.names.use_dutch
	_labels.names.save_setting()
	_labels.invalidate()
	_update_names_button()


func _update_names_button() -> void:
	_names_button.text = tr("MAP_DUTCH_NAMES_ON" if _labels.names.use_dutch else "MAP_DUTCH_NAMES_OFF")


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
