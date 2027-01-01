class_name GalleryScreenUI
extends Control

## Interactive Character & Expression Gallery showcasing the 20 modelled characters
## and four Negative Frontals with their animated portrait sheets, 6 selectable expressions, and Idle/Talking preview.

signal closed

const CHARACTER_ORDER: Array[String] = [
	"mc",
	"automaton",
	"bob-the-slayer",
	"shopkeeper-marta",
	"citizen-burnout",
	"npc-nora-tides",
	"npc-tala-bough",
	"npc-kaelen-warden",
	"npc-pip",
	"npc-dorran",
	"npc-lumi",
	"npc-quill",
	"npc-sera",
	"npc-isolde",
	"npc-benny",
	"npc-mira",
	"npc-grum",
	"npc-zephy",
	"npc-rosa",
	"npc-astra",
	"negafront-syntax",
	"negafront-shifter",
	"negafront-sludge-mire",
	"negafront-leakage-illusionist",
]

var _char_list: VBoxContainer = null
var _portrait: AnimatedPortraitUI = null
var _name_lbl: Label = null
var _role_lbl: Label = null
var _bio_lbl: Label = null
var _expr_row: HBoxContainer = null
var _talk_toggle: CheckButton = null
var _close_btn: Button = null

var _selected_id: String = "mc"
var _selected_expr: String = "neutral"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()
	visible = false

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.04, 0.035, 0.96)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 16)
	margin.add_child(root_v)

	var head: HBoxContainer = HBoxContainer.new()
	root_v.add_child(head)
	var title: Label = Label.new()
	title.text = "Character gallery"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.pressed.connect(close_gallery)
	head.add_child(_close_btn)

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	root_v.add_child(body)

	# Left roster column
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(260, 0)
	left_panel.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_SOOT, SteampunkTheme.COL_BRASS_DIM, 12))
	body.add_child(left_panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_child(scroll)

	_char_list = VBoxContainer.new()
	_char_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_char_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_char_list)

	# Right showcase card
	var detail_panel: PanelContainer = PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_IRON, SteampunkTheme.COL_BRASS, 20))
	body.add_child(detail_panel)

	var detail_v: VBoxContainer = VBoxContainer.new()
	detail_v.add_theme_constant_override("separation", 14)
	detail_panel.add_child(detail_v)

	var top_info: HBoxContainer = HBoxContainer.new()
	top_info.add_theme_constant_override("separation", 24)
	detail_v.add_child(top_info)

	var pframe: PanelContainer = PanelContainer.new()
	pframe.custom_minimum_size = Vector2(256, 256)
	pframe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pframe.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_SOOT, SteampunkTheme.COL_BRASS, 6))
	top_info.add_child(pframe)

	_portrait = AnimatedPortraitUI.new()
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pframe.add_child(_portrait)

	var meta_v: VBoxContainer = VBoxContainer.new()
	meta_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_v.add_theme_constant_override("separation", 8)
	top_info.add_child(meta_v)

	_name_lbl = Label.new()
	_name_lbl.add_theme_font_size_override("font_size", 28)
	_name_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	meta_v.add_child(_name_lbl)

	_role_lbl = Label.new()
	_role_lbl.add_theme_font_size_override("font_size", 13)
	_role_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	meta_v.add_child(_role_lbl)

	_bio_lbl = Label.new()
	_bio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bio_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bio_lbl.add_theme_font_size_override("font_size", 15)
	_bio_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT)
	meta_v.add_child(_bio_lbl)

	# Expression selector controls
	var expr_hdr: Label = Label.new()
	expr_hdr.text = "Portrait expressions"
	expr_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	detail_v.add_child(expr_hdr)

	_expr_row = HBoxContainer.new()
	_expr_row.add_theme_constant_override("separation", 8)
	detail_v.add_child(_expr_row)

	for expr: String in AnimatedPortraitUI.EXPRESSIONS:
		var ebtn: Button = Button.new()
		ebtn.text = expr.capitalize()
		ebtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ex_name: String = expr
		ebtn.pressed.connect(func() -> void:
			_selected_expr = ex_name
			_portrait.set_expression(_selected_expr)
		)
		_expr_row.add_child(ebtn)

	_talk_toggle = CheckButton.new()
	_talk_toggle.text = "Preview talking animation"
	_talk_toggle.toggled.connect(func(on: bool) -> void:
		_portrait.set_talking(on)
	)
	detail_v.add_child(_talk_toggle)


func open_gallery() -> void:
	visible = true
	_rebuild_roster()
	_select_character(_selected_id)
	_close_btn.call_deferred("grab_focus")


func close_gallery() -> void:
	visible = false
	closed.emit()


func _rebuild_roster() -> void:
	for c: Node in _char_list.get_children():
		c.queue_free()
	for cid: String in CHARACTER_ORDER:
		var cdef: Dictionary = GameState.db.characters_by_id.get(cid, {})
		if cdef.is_empty():
			continue
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = str(cdef.get("name", cid))
		var char_id: String = cid
		btn.pressed.connect(func() -> void: _select_character(char_id))
		_char_list.add_child(btn)


func _select_character(cid: String) -> void:
	_selected_id = cid
	var cdef: Dictionary = GameState.db.characters_by_id.get(cid, {})
	_name_lbl.text = str(cdef.get("name", cid))
	var role_raw: String = str(cdef.get("role", "npc"))
	var role_text: String = str(cdef.get("title", "Negative Frontal" if role_raw == "boss" else "Resident"))
	_role_lbl.text = role_text
	_bio_lbl.text = str(cdef.get("bio", ""))
	_portrait.set_character(cid, _selected_expr, _talk_toggle.button_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close_gallery()
