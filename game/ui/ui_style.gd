class_name UiStyle
extends RefCounted
## Shared look for the journal-style UI. Windows-only game, so the handwriting
## font comes from fonts that ship with Windows (no downloads, no licences).

const INK := Color(0.23, 0.15, 0.08)
const FADED_INK := Color(0.23, 0.15, 0.08, 0.6)
const PARCHMENT := Color(0.93, 0.87, 0.72)
const PARCHMENT_DARK := Color(0.82, 0.73, 0.55)
const SEPIA := Color(0.3, 0.2, 0.1)

static var _handwriting: SystemFont


static func handwriting() -> Font:
	if _handwriting == null:
		_handwriting = SystemFont.new()
		_handwriting.font_names = PackedStringArray(["Segoe Script", "Segoe Print", "Ink Free", "Comic Sans MS"])
	return _handwriting


static func parchment_box(border := 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PARCHMENT
	box.border_color = PARCHMENT_DARK
	box.set_border_width_all(border)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(14)
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 6
	return box


static func ink_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", handwriting())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", INK)
	return label
