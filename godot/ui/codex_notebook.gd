class_name CodexNotebookUI
extends Control

## Hinel's Notebook (ML Codex): short ML lab notes unlocked as players explore and fight.

signal closed

var _list_box: VBoxContainer = null
var _title_lbl: Label = null
var _summary_lbl: Label = null
var _formula_lbl: Label = null
var _body_lbl: RichTextLabel = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()
	visible = false

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.03, 0.025, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 520)
	panel.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_IRON, SteampunkTheme.COL_BRASS, 16))
	center.add_child(panel)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	var head: HBoxContainer = HBoxContainer.new()
	root_v.add_child(head)
	var hdr: Label = Label.new()
	hdr.text = "Hinel's Notebook: ML Codex"
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hdr)

	var close_btn: Button = Button.new()
	close_btn.text = "Close [Esc / N]"
	close_btn.pressed.connect(close_notebook)
	head.add_child(close_btn)

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root_v.add_child(body)

	var left_scroll: ScrollContainer = ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(270, 0)
	body.add_child(left_scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	left_scroll.add_child(_list_box)

	var right_v: VBoxContainer = VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 10)
	body.add_child(right_v)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	right_v.add_child(_title_lbl)

	_summary_lbl = Label.new()
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	right_v.add_child(_summary_lbl)

	var fpanel: PanelContainer = PanelContainer.new()
	fpanel.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_SOOT, SteampunkTheme.COL_TEAL, 10))
	right_v.add_child(fpanel)
	_formula_lbl = Label.new()
	_formula_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_formula_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	fpanel.add_child(_formula_lbl)

	_body_lbl = RichTextLabel.new()
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("normal_font_size", 16)
	right_v.add_child(_body_lbl)


func open_notebook() -> void:
	visible = true
	_rebuild_list()


func close_notebook() -> void:
	visible = false
	closed.emit()


func _rebuild_list() -> void:
	for c: Node in _list_box.get_children():
		c.queue_free()

	var first_unlocked: Dictionary = {}
	var first_btn: Button = null
	for entry_var: Variant in GameState.db.codex:
		var entry: Dictionary = entry_var as Dictionary
		var cid: String = str(entry.get("id", ""))
		var unlocked: bool = GameState.unlocked_codex.has(cid)
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = str(entry.get("title", cid)) if unlocked else "[Locked] Explore or fight to unlock"
		btn.disabled = not unlocked
		btn.pressed.connect(func() -> void: _show_entry(entry))
		_list_box.add_child(btn)
		if unlocked and first_unlocked.is_empty():
			first_unlocked = entry
			first_btn = btn

	if not first_unlocked.is_empty():
		_show_entry(first_unlocked)
	if first_btn != null:
		first_btn.call_deferred("grab_focus")


func _show_entry(entry: Dictionary) -> void:
	_title_lbl.text = str(entry.get("title", ""))
	_summary_lbl.text = str(entry.get("summary", ""))
	_formula_lbl.text = "Formula:  %s" % str(entry.get("formula", ""))
	_body_lbl.text = str(entry.get("body", ""))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu") or event.is_action_pressed("open_notebook"):
		get_viewport().set_input_as_handled()
		close_notebook()
