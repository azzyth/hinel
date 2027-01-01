class_name TitleScreenUI
extends Control

## Steampunk 3D Title Screen for HINEL v1.20 using animated 3D-baked Hinel portrait.

signal start_new_game
signal continue_game
signal open_gallery_requested
signal open_sync_requested

const TITLE_EXPRESSIONS: Array[String] = ["neutral", "smile", "determined"]

var _new_btn: Button = null
var _load_btn: Button = null
var _portrait: AnimatedPortraitUI = null
var _expr_timer: float = 0.0
var _expr_idx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.055, 0.044, 0.039, 0.58)
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var plate: PanelContainer = PanelContainer.new()
	plate.custom_minimum_size = Vector2(760, 380)
	plate.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_IRON, SteampunkTheme.COL_BRASS, 24))
	center.add_child(plate)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 28)
	plate.add_child(hbox)

	var pframe: PanelContainer = PanelContainer.new()
	pframe.custom_minimum_size = Vector2(232, 232)
	pframe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pframe.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_SOOT, SteampunkTheme.COL_BRASS, 6))
	hbox.add_child(pframe)

	_portrait = AnimatedPortraitUI.new()
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pframe.add_child(_portrait)
	_portrait.set_character("mc", "smile", false)

	var right_v: VBoxContainer = VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 10)
	hbox.add_child(right_v)

	var eyebrow: Label = Label.new()
	eyebrow.text = "Chapter 1: Beep Bop  |  v%s" % SaveManager.GAME_VERSION
	eyebrow.add_theme_font_override("font", SteampunkTheme.get_pixel_bold_font())
	eyebrow.add_theme_font_size_override("font_size", 14)
	eyebrow.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	right_v.add_child(eyebrow)

	var title: Label = Label.new()
	title.text = "HINEL"
	title.add_theme_font_override("font", SteampunkTheme.get_display_font())
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS_BRIGHT)
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.02, 0.95))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	right_v.add_child(title)

	var sub: Label = Label.new()
	sub.text = "Highly Integrated Neural Explicit Life"
	sub.add_theme_font_size_override("font_size", 16)
	right_v.add_child(sub)

	var desc: Label = Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	desc.text = "Teach a brass automaton to learn from noisy data, then carry what you trained into a city haunted by burnout."
	right_v.add_child(desc)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	right_v.add_child(btn_row)

	_new_btn = Button.new()
	_new_btn.text = "New Game"
	_new_btn.pressed.connect(func() -> void: start_new_game.emit())
	btn_row.add_child(_new_btn)

	_load_btn = Button.new()
	_load_btn.text = "Continue"
	_load_btn.pressed.connect(func() -> void: continue_game.emit())
	btn_row.add_child(_load_btn)

	var gal_btn: Button = Button.new()
	gal_btn.text = "Characters"
	gal_btn.pressed.connect(func() -> void: open_gallery_requested.emit())
	btn_row.add_child(gal_btn)

	var sync_btn: Button = Button.new()
	sync_btn.text = "Cross-Save"
	sync_btn.pressed.connect(func() -> void: open_sync_requested.emit())
	btn_row.add_child(sync_btn)

	var quit_btn: Button = Button.new()
	quit_btn.text = "Quit"
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	btn_row.add_child(quit_btn)

	refresh()


func refresh() -> void:
	if _load_btn:
		_load_btn.disabled = not GameState.has_save() if GameState else true
	if visible and _new_btn:
		_new_btn.call_deferred("grab_focus")


func _process(delta: float) -> void:
	if not visible or _portrait == null:
		return
	_expr_timer += delta
	if _expr_timer >= 4.2:
		_expr_timer = 0.0
		_expr_idx = (_expr_idx + 1) % TITLE_EXPRESSIONS.size()
		_portrait.set_expression(TITLE_EXPRESSIONS[_expr_idx])
