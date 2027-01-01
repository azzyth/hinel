class_name SteampunkTheme
extends RefCounted

## Builds the shared HINEL steampunk dark-fantasy Godot 4 UI Theme with 8-bit pixel fonts:
## - Body/UI: Pixelify Sans (variable weight, Press Start 2P fallback for arrows/symbols)
## - Display: Press Start 2P (iconic 8-bit arcade header font)
## - CRT Mono: VT323 (retro oscilloscope/terminal numeric readouts)

const COL_SOOT: Color = Color(0.068, 0.053, 0.044, 0.92)        # Deep soot plate
const COL_IRON: Color = Color(0.102, 0.080, 0.064, 0.96)
const COL_IRON_HI: Color = Color(0.185, 0.145, 0.110, 0.98)
const COL_RECESSED: Color = Color(0.048, 0.039, 0.034, 0.96)
const COL_BRASS: Color = Color(0.84, 0.67, 0.18, 1.0)           # #D6AB2E
const COL_BRASS_BRIGHT: Color = Color(1.0, 0.85, 0.36, 1.0)     # #FFD95C
const COL_BRASS_DIM: Color = Color(0.32, 0.25, 0.18, 1.0)
const COL_PARCHMENT: Color = Color(0.95, 0.90, 0.80, 1.0)
const COL_PARCHMENT_DIM: Color = Color(0.75, 0.70, 0.59, 1.0)
const COL_TEAL: Color = Color(0.247, 0.78, 0.64, 1.0)           # #3FC7A3
const COL_TEAL_BRIGHT: Color = Color(0.45, 0.96, 0.82, 1.0)
const COL_TEAL_DIM: Color = Color(0.11, 0.34, 0.30, 1.0)
const COL_VIOLET: Color = Color(0.62, 0.30, 0.86, 1.0)
const COL_RUST: Color = Color(0.88, 0.28, 0.26, 1.0)
const COL_AMBER: Color = Color(0.98, 0.68, 0.22, 1.0)

const FONT_BODY_PATH: String = "res://assets/fonts/PixelifySans.ttf"
const FONT_DISPLAY_PATH: String = "res://assets/fonts/PressStart2P-Regular.ttf"
const FONT_MONO_PATH: String = "res://assets/fonts/VT323-Regular.ttf"

static var _cached_body_font: Font = null
static var _cached_bold_font: Font = null
static var _cached_display_font: Font = null
static var _cached_mono_font: Font = null
static var _cached_grabber_tex: Texture2D = null
static var _cached_grabber_hi_tex: Texture2D = null


static func get_pixel_font() -> Font:
	if _cached_body_font != null:
		return _cached_body_font
	var base: FontFile = load(FONT_BODY_PATH) as FontFile
	var disp: FontFile = load(FONT_DISPLAY_PATH) as FontFile
	if base == null:
		return ThemeDB.fallback_font
	var fv: FontVariation = FontVariation.new()
	fv.base_font = base
	if disp != null:
		fv.fallbacks = [disp]
	_cached_body_font = fv
	return _cached_body_font


static func get_pixel_bold_font() -> Font:
	if _cached_bold_font != null:
		return _cached_bold_font
	var base: FontFile = load(FONT_BODY_PATH) as FontFile
	var disp: FontFile = load(FONT_DISPLAY_PATH) as FontFile
	if base == null:
		return ThemeDB.fallback_font
	var fv: FontVariation = FontVariation.new()
	fv.base_font = base
	var ts: TextServer = TextServerManager.get_primary_interface()
	if ts != null:
		fv.variation_opentype = {ts.name_to_tag("wght"): 700}
	if disp != null:
		fv.fallbacks = [disp]
	_cached_bold_font = fv
	return _cached_bold_font


static func get_display_font() -> Font:
	if _cached_display_font != null:
		return _cached_display_font
	var disp: FontFile = load(FONT_DISPLAY_PATH) as FontFile
	var base: FontFile = load(FONT_BODY_PATH) as FontFile
	if disp == null:
		return get_pixel_font()
	var fv: FontVariation = FontVariation.new()
	fv.base_font = disp
	if base != null:
		fv.fallbacks = [base]
	_cached_display_font = fv
	return _cached_display_font


static func get_mono_font() -> Font:
	if _cached_mono_font != null:
		return _cached_mono_font
	var mono: FontFile = load(FONT_MONO_PATH) as FontFile
	var disp: FontFile = load(FONT_DISPLAY_PATH) as FontFile
	if mono == null:
		return get_pixel_font()
	var fv: FontVariation = FontVariation.new()
	fv.base_font = mono
	if disp != null:
		fv.fallbacks = [disp]
	_cached_mono_font = fv
	return _cached_mono_font


static func get_slider_grabber_tex(highlighted: bool = false) -> Texture2D:
	if highlighted and _cached_grabber_hi_tex != null:
		return _cached_grabber_hi_tex
	if not highlighted and _cached_grabber_tex != null:
		return _cached_grabber_tex
	var w: int = 16
	var h: int = 22
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var border: Color = COL_BRASS_BRIGHT if highlighted else COL_BRASS
	var body: Color = Color(0.24, 0.18, 0.12, 1.0) if highlighted else Color(0.16, 0.12, 0.08, 1.0)
	var core: Color = COL_TEAL_BRIGHT if highlighted else COL_TEAL
	var shadow: Color = Color(0.03, 0.02, 0.02, 0.95)
	for y in h:
		for x in w:
			var is_corner: bool = (x == 0 or x == w - 1) and (y == 0 or y == h - 1)
			if is_corner:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif x == 0 or x == w - 1 or y == 0 or y == h - 1:
				img.set_pixel(x, y, shadow)
			elif x == 1 or x == w - 2 or y == 1 or y == h - 2:
				img.set_pixel(x, y, border)
			elif x >= 5 and x <= w - 6 and y >= 5 and y <= h - 6:
				img.set_pixel(x, y, core if (x == 6 or y >= 7 and y <= h - 8) else border)
			else:
				img.set_pixel(x, y, body)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	if highlighted:
		_cached_grabber_hi_tex = tex
	else:
		_cached_grabber_tex = tex
	return tex


static func build_theme() -> Theme:
	var th: Theme = Theme.new()
	th.default_font = get_pixel_font()
	th.default_font_size = 16

	var panel_sb: StyleBoxFlat = _box(COL_IRON, COL_BRASS, 2, 2, 12, true)
	th.set_stylebox("panel", "PanelContainer", panel_sb)
	th.set_stylebox("panel", "Panel", panel_sb)

	var btn_normal: StyleBoxFlat = _box(Color(0.14, 0.11, 0.085, 0.96), Color(0.58, 0.45, 0.18, 1.0), 2, 2, 8, false)
	var btn_hover: StyleBoxFlat = _box(Color(0.24, 0.18, 0.12, 1.0), COL_BRASS_BRIGHT, 2, 2, 8, false)
	var btn_pressed: StyleBoxFlat = _box(Color(0.08, 0.13, 0.12, 1.0), COL_TEAL_BRIGHT, 2, 2, 8, false)
	var btn_disabled: StyleBoxFlat = _box(Color(0.09, 0.078, 0.07, 0.65), Color(0.28, 0.24, 0.18, 0.5), 2, 2, 8, false)

	th.set_stylebox("normal", "Button", btn_normal)
	th.set_stylebox("hover", "Button", btn_hover)
	th.set_stylebox("focus", "Button", btn_hover)
	th.set_stylebox("pressed", "Button", btn_pressed)
	th.set_stylebox("disabled", "Button", btn_disabled)

	th.set_color("font_color", "Button", COL_PARCHMENT)
	th.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.78))
	th.set_color("font_focus_color", "Button", Color(1.0, 0.95, 0.78))
	th.set_color("font_pressed_color", "Button", COL_TEAL_BRIGHT)
	th.set_color("font_disabled_color", "Button", Color(0.5, 0.46, 0.4))

	th.set_color("font_color", "Label", COL_PARCHMENT)
	th.set_color("default_color", "RichTextLabel", COL_PARCHMENT)
	th.set_font("bold_font", "RichTextLabel", get_pixel_bold_font())

	var bar_bg: StyleBoxFlat = _box(Color(0.045, 0.036, 0.030, 0.98), COL_BRASS_DIM, 2, 2, 2, false)
	var bar_fill: StyleBoxFlat = _box(COL_TEAL, COL_TEAL_BRIGHT, 0, 1, 2, false)
	th.set_stylebox("background", "ProgressBar", bar_bg)
	th.set_stylebox("fill", "ProgressBar", bar_fill)

	# Crisp pixel HSlider styling
	var sl_bg: StyleBoxFlat = _box(Color(0.04, 0.035, 0.032, 0.98), COL_BRASS_DIM, 2, 1, 0, false)
	sl_bg.content_margin_top = 5.0
	sl_bg.content_margin_bottom = 5.0
	var sl_fill: StyleBoxFlat = _box(COL_TEAL_DIM, COL_TEAL, 1, 1, 0, false)
	sl_fill.content_margin_top = 5.0
	sl_fill.content_margin_bottom = 5.0
	var sl_fill_hi: StyleBoxFlat = _box(COL_TEAL, COL_TEAL_BRIGHT, 1, 1, 0, false)
	sl_fill_hi.content_margin_top = 5.0
	sl_fill_hi.content_margin_bottom = 5.0
	th.set_stylebox("slider", "HSlider", sl_bg)
	th.set_stylebox("grabber_area", "HSlider", sl_fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", sl_fill_hi)
	th.set_icon("grabber", "HSlider", get_slider_grabber_tex(false))
	th.set_icon("grabber_highlight", "HSlider", get_slider_grabber_tex(true))

	# LineEdit & Tooltip
	var le_bg: StyleBoxFlat = _box(COL_RECESSED, COL_BRASS_DIM, 2, 2, 6, false)
	var le_focus: StyleBoxFlat = _box(COL_RECESSED, COL_TEAL, 2, 2, 6, false)
	th.set_stylebox("normal", "LineEdit", le_bg)
	th.set_stylebox("focus", "LineEdit", le_focus)
	th.set_stylebox("panel", "TooltipPanel", _box(Color(0.05, 0.04, 0.035, 0.96), COL_BRASS, 2, 2, 8, true))
	th.set_color("font_color", "TooltipLabel", COL_PARCHMENT)
	return th


static func make_panel_style(bg: Color = COL_SOOT, border: Color = COL_BRASS, pad: int = 12) -> StyleBoxFlat:
	return _box(bg, border, 2, 2, pad, true)


static func make_button_style(bg: Color, border: Color, border_w: int = 2, pad_x: int = 10, pad_y: int = 6) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _box(bg, border, border_w, 2, 0, false)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb


static func make_card_style(bg: Color, border: Color, top_accent: Color = Color(0, 0, 0, 0), pad_x: int = 10, pad_y: int = 7) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 3 if top_accent.a > 0.0 else 2
	sb.border_width_bottom = 2
	sb.border_blend = false
	sb.corner_radius_top_left = 2
	sb.corner_radius_top_right = 2
	sb.corner_radius_bottom_left = 2
	sb.corner_radius_bottom_right = 2
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb


static func _box(bg: Color, border: Color, border_w: int, radius: int, pad: int, with_shadow: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.border_blend = false
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = float(pad)
	sb.content_margin_right = float(pad)
	sb.content_margin_top = float(pad)
	sb.content_margin_bottom = float(pad)
	if with_shadow:
		sb.shadow_size = 6
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
		sb.shadow_offset = Vector2(0.0, 3.0)
	return sb
