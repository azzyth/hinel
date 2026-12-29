class_name SteampunkTheme
extends RefCounted

## Builds the shared HINEL steampunk dark-fantasy Godot 4 UI Theme.

const COL_SOOT: Color = Color(0.086, 0.067, 0.055, 0.88)        # #16110E @ 0.88
const COL_IRON: Color = Color(0.118, 0.094, 0.076, 0.94)
const COL_IRON_HI: Color = Color(0.20, 0.16, 0.12, 0.98)
const COL_BRASS: Color = Color(0.788, 0.635, 0.153, 1.0)        # #C9A227
const COL_BRASS_DIM: Color = Color(0.290, 0.231, 0.180, 1.0)    # #4A3B2E
const COL_PARCHMENT: Color = Color(0.925, 0.878, 0.773, 1.0)
const COL_PARCHMENT_DIM: Color = Color(0.74, 0.69, 0.58, 1.0)
const COL_TEAL: Color = Color(0.247, 0.749, 0.624, 1.0)         # #3FBF9F
const COL_VIOLET: Color = Color(0.55, 0.24, 0.76, 1.0)
const COL_RUST: Color = Color(0.76, 0.25, 0.22, 1.0)


static func build_theme() -> Theme:
	var th: Theme = Theme.new()
	th.default_font_size = 15

	var panel_sb: StyleBoxFlat = _box(COL_IRON, COL_BRASS, 2, 6, 12, true)
	th.set_stylebox("panel", "PanelContainer", panel_sb)
	th.set_stylebox("panel", "Panel", panel_sb)

	var btn_normal: StyleBoxFlat = _box(Color(0.15, 0.12, 0.095, 0.96), Color(0.54, 0.43, 0.18, 1.0), 1, 5, 8, false)
	var btn_hover: StyleBoxFlat = _box(Color(0.24, 0.19, 0.13, 1.0), COL_BRASS, 2, 5, 8, false)
	var btn_pressed: StyleBoxFlat = _box(Color(0.11, 0.09, 0.075, 1.0), COL_TEAL, 2, 5, 8, false)
	var btn_disabled: StyleBoxFlat = _box(Color(0.10, 0.085, 0.075, 0.65), Color(0.28, 0.24, 0.18, 0.5), 1, 5, 8, false)

	th.set_stylebox("normal", "Button", btn_normal)
	th.set_stylebox("hover", "Button", btn_hover)
	th.set_stylebox("focus", "Button", btn_hover)
	th.set_stylebox("pressed", "Button", btn_pressed)
	th.set_stylebox("disabled", "Button", btn_disabled)

	th.set_color("font_color", "Button", COL_PARCHMENT)
	th.set_color("font_hover_color", "Button", Color(1.0, 0.94, 0.78))
	th.set_color("font_focus_color", "Button", Color(1.0, 0.94, 0.78))
	th.set_color("font_pressed_color", "Button", COL_TEAL)
	th.set_color("font_disabled_color", "Button", Color(0.5, 0.46, 0.4))

	th.set_color("font_color", "Label", COL_PARCHMENT)
	th.set_color("default_color", "RichTextLabel", COL_PARCHMENT)

	var bar_bg: StyleBoxFlat = _box(Color(0.055, 0.043, 0.036, 0.96), COL_BRASS_DIM, 1, 4, 2, false)
	var bar_fill: StyleBoxFlat = _box(COL_TEAL, COL_TEAL, 0, 3, 2, false)
	th.set_stylebox("background", "ProgressBar", bar_bg)
	th.set_stylebox("fill", "ProgressBar", bar_fill)
	return th


static func make_panel_style(bg: Color = COL_SOOT, border: Color = COL_BRASS, pad: int = 12) -> StyleBoxFlat:
	return _box(bg, border, 2, 6, pad, true)


static func _box(bg: Color, border: Color, border_w: int, radius: int, pad: int, with_shadow: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.border_blend = true
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = float(pad)
	sb.content_margin_right = float(pad)
	sb.content_margin_top = float(pad)
	sb.content_margin_bottom = float(pad)
	if with_shadow:
		sb.shadow_size = 8
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.56)
		sb.shadow_offset = Vector2(0.0, 3.0)
	return sb
