extends CanvasLayer
## In-world screen: kept almost empty. Shows handwritten pop-ups, the sketch hold,
## interaction prompts, the hurt vignette with a compass-rose ring, and the ink fade.

const TOAST_TIME := 3.5
const FADE_TIME := 1.2

var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_queue: Array[String] = []
var _toast_busy := false
var _prompt: Label
var _sketch_box: VBoxContainer
var _sketch_label: Label
var _sketch_fill: ColorRect
var _vignette: ColorRect
var _ring: Control
var _fade: ColorRect


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.hud = self
	_build()
	Game.toast_requested.connect(_on_toast)
	Game.prompt_changed.connect(_on_prompt)
	Game.sketch_state_changed.connect(_on_sketch_state)


func _on_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = text != ""


func _process(_delta: float) -> void:
	var f := 1.0
	if Game.player and is_instance_valid(Game.player):
		f = Game.player.health.fraction()
	var hurt := 1.0 - f
	(_vignette.material as ShaderMaterial).set_shader_parameter("strength", hurt)
	_ring.visible = f < 1.0
	_ring.set("fill", f)
	_ring.queue_redraw()


## Fades the screen to an ink blot (to_ink = true) or back.
func ink_fade(to_ink: bool) -> void:
	_fade.visible = true
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0 if to_ink else 0.0, FADE_TIME)
	await tween.finished
	_fade.visible = to_ink


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = load("res://ui/hurt_vignette.gdshader")
	_vignette.material = vm
	root.add_child(_vignette)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.55)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position -= Vector2(2, 2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dot)

	_prompt = UiStyle.ink_label("", 30)
	_prompt.add_theme_color_override("font_color", Color.WHITE)
	_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position.y -= 150
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.visible = false
	root.add_child(_prompt)

	_build_sketch_box(root)
	_build_toast(root)

	_ring = load("res://ui/compass_ring.gd").new()
	_ring.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_ring.custom_minimum_size = Vector2(64, 64)
	_ring.size = Vector2(64, 64)
	_ring.position += Vector2(-32, -90)
	_ring.visible = false
	root.add_child(_ring)

	_fade = ColorRect.new()
	_fade.color = Color(0.12, 0.08, 0.04)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_fade.visible = false
	root.add_child(_fade)


func _build_sketch_box(root: Control) -> void:
	_sketch_box = VBoxContainer.new()
	_sketch_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_sketch_box.position += Vector2(-160, 70)
	_sketch_box.custom_minimum_size = Vector2(320, 0)
	_sketch_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sketch_box.visible = false
	root.add_child(_sketch_box)
	_sketch_label = UiStyle.ink_label("", 26)
	_sketch_label.add_theme_color_override("font_color", Color.WHITE)
	_sketch_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_sketch_label.add_theme_constant_override("outline_size", 6)
	_sketch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sketch_box.add_child(_sketch_label)
	var track := ColorRect.new()
	track.color = Color(0, 0, 0, 0.35)
	track.custom_minimum_size = Vector2(320, 6)
	_sketch_box.add_child(track)
	_sketch_fill = ColorRect.new()
	_sketch_fill.color = UiStyle.PARCHMENT
	_sketch_fill.size = Vector2(0, 6)
	track.add_child(_sketch_fill)


func _build_toast(root: Control) -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", UiStyle.parchment_box())
	_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast_panel.position.x -= 60
	_toast_panel.modulate.a = 0.0
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_panel)
	_toast_label = UiStyle.ink_label("", 34)
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.custom_minimum_size = Vector2(420, 0)
	_toast_panel.add_child(_toast_label)


func _on_sketch_state(entry: SketchEntry, progress: float, holding: bool) -> void:
	if entry == null:
		_sketch_box.visible = false
		return
	_sketch_box.visible = true
	var key := "SKETCHING" if holding and progress > 0.0 else "SKETCH_HINT"
	_sketch_label.text = tr(key).format({"name": entry.display_name()})
	_sketch_fill.size.x = 320.0 * progress
	_sketch_fill.get_parent().visible = holding and progress > 0.0


func _on_toast(text: String) -> void:
	_toast_queue.append(text)
	if not _toast_busy:
		_show_next_toast()


func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_busy = false
		return
	_toast_busy = true
	_toast_label.text = _toast_queue.pop_front()
	_toast_panel.reset_size()
	_toast_panel.position.y = get_viewport().get_visible_rect().size.y * 0.35
	var tween := create_tween()
	tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.4)
	tween.tween_interval(TOAST_TIME)
	tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.6)
	tween.finished.connect(_show_next_toast)
