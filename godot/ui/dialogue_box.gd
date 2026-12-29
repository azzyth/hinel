class_name DialogueBoxUI
extends Control

## Dialogue box with animated 3D-baked expression portraits:
## - 256px sprite-sheet portrait per speaker (6 expressions x idle/blink/talking)
## - Non-jumping typewriter reveal via visible_characters (VC_CHARS_AFTER_SHAPING)
## - Conditional choice buttons with keyboard focus
## - Scrollable Dialogue Backlog modal ([H] or Backlog button)

var _panel: PanelContainer = null
var _portrait: AnimatedPortraitUI = null
var _speaker_lbl: Label = null
var _text_lbl: RichTextLabel = null
var _hint_lbl: Label = null
var _log_btn: Button = null
var _choices_box: VBoxContainer = null
var _backlog_modal: PanelContainer = null
var _backlog_list: VBoxContainer = null

var _current_node: Dictionary = {}
var _full_text: String = ""
var _shown_chars: float = 0.0
const CHARS_PER_SEC: float = 68.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = SteampunkTheme.build_theme()

	# Bottom VN bar
	var anchor: MarginContainer = MarginContainer.new()
	anchor.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	anchor.offset_top = -238.0
	anchor.add_theme_constant_override("margin_left", 64)
	anchor.add_theme_constant_override("margin_right", 64)
	anchor.add_theme_constant_override("margin_bottom", 22)
	add_child(anchor)

	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_SOOT, SteampunkTheme.COL_BRASS, 16))
	anchor.add_child(_panel)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	_panel.add_child(hbox)

	# Animated 3D-baked portrait frame
	var pframe: PanelContainer = PanelContainer.new()
	pframe.custom_minimum_size = Vector2(156, 156)
	pframe.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_IRON, SteampunkTheme.COL_BRASS_DIM, 4))
	hbox.add_child(pframe)

	_portrait = AnimatedPortraitUI.new()
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pframe.add_child(_portrait)

	# Text + choices
	var right_v: VBoxContainer = VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	hbox.add_child(right_v)

	var top_row: HBoxContainer = HBoxContainer.new()
	right_v.add_child(top_row)
	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 18)
	_speaker_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	_speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_speaker_lbl)

	_log_btn = Button.new()
	_log_btn.text = "Backlog [H]"
	_log_btn.pressed.connect(toggle_backlog)
	top_row.add_child(_log_btn)

	_text_lbl = RichTextLabel.new()
	_text_lbl.fit_content = true
	_text_lbl.scroll_active = false
	_text_lbl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text_lbl.custom_minimum_size = Vector2(0, 74)
	_text_lbl.add_theme_font_size_override("normal_font_size", 17)
	right_v.add_child(_text_lbl)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 6)
	right_v.add_child(_choices_box)

	_hint_lbl = Label.new()
	_hint_lbl.text = "Enter, Space, or click to continue"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	right_v.add_child(_hint_lbl)

	_build_backlog_modal()

	DialogueRunner.node_changed.connect(_on_node_changed)
	DialogueRunner.dialogue_ended.connect(_on_dialogue_ended)
	if PlatformGraphics:
		PlatformGraphics.mobile_mode_changed.connect(func(_m: bool) -> void: _apply_touch_sizing())
	_apply_touch_sizing()


func _apply_touch_sizing() -> void:
	var mobile: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
	if _log_btn != null:
		_log_btn.custom_minimum_size = Vector2(124.0, 48.0) if mobile else Vector2.ZERO
	if _text_lbl != null:
		_text_lbl.add_theme_font_size_override("normal_font_size", 19 if mobile else 17)
	if _hint_lbl != null:
		_hint_lbl.text = "Tap anywhere to continue" if mobile else "Enter, Space, or click to continue"
	if _choices_box != null:
		for c: Node in _choices_box.get_children():
			if c is Button:
				(c as Button).custom_minimum_size.y = 50.0 if mobile else 0.0


func _build_backlog_modal() -> void:
	_backlog_modal = PanelContainer.new()
	_backlog_modal.visible = false
	_backlog_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_backlog_modal.custom_minimum_size = Vector2(720, 480)
	_backlog_modal.offset_left = -360.0
	_backlog_modal.offset_right = 360.0
	_backlog_modal.offset_top = -240.0
	_backlog_modal.offset_bottom = 240.0
	_backlog_modal.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_SOOT, SteampunkTheme.COL_BRASS, 16))
	add_child(_backlog_modal)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_backlog_modal.add_child(v)

	var h: HBoxContainer = HBoxContainer.new()
	v.add_child(h)
	var title: Label = Label.new()
	title.text = "Conversation log"
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(title)
	var close_b: Button = Button.new()
	close_b.text = "Close [Esc]"
	close_b.pressed.connect(func() -> void: _backlog_modal.visible = false)
	h.add_child(close_b)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	_backlog_list = VBoxContainer.new()
	_backlog_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_backlog_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_backlog_list)


func toggle_backlog() -> void:
	_backlog_modal.visible = not _backlog_modal.visible
	if _backlog_modal.visible:
		for c: Node in _backlog_list.get_children():
			c.queue_free()
		if DialogueRunner.backlog.is_empty():
			var empty: Label = Label.new()
			empty.text = "Nothing recorded yet."
			_backlog_list.add_child(empty)
		else:
			for entry: Dictionary in DialogueRunner.backlog:
				var row: Label = Label.new()
				row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				row.text = "[%s] %s" % [str(entry.get("speaker", "")), str(entry.get("text", ""))]
				_backlog_list.add_child(row)


func is_backlog_open() -> bool:
	return _backlog_modal.visible


func _on_node_changed(node: Dictionary) -> void:
	_current_node = node
	_panel.visible = true
	for c: Node in _choices_box.get_children():
		c.queue_free()

	var ntype: String = str(node.get("type", ""))
	if ntype == "line":
		var sp_id: String = str(node.get("speaker", ""))
		var expr: String = str(node.get("expression", "neutral"))
		var cdef: Dictionary = GameState.db.characters_by_id.get(sp_id, {})
		_speaker_lbl.text = str(cdef.get("name", sp_id))
		_full_text = str(node.get("text", ""))
		_shown_chars = 0.0
		_text_lbl.text = _full_text
		_text_lbl.visible_characters = 0
		_portrait.set_character(sp_id, expr, not _full_text.is_empty())
		_hint_lbl.visible = true
		if AudioManager:
			AudioManager.play_sfx("dialogue_blip", -14.0)
	elif ntype == "choice":
		var expr_c: String = str(node.get("expression", "neutral"))
		_speaker_lbl.text = "Hinel Danka"
		_portrait.set_character("mc", expr_c, false)
		_full_text = str(node.get("prompt", ""))
		_shown_chars = float(_full_text.length())
		_text_lbl.text = _full_text
		_text_lbl.visible_characters = -1
		_hint_lbl.visible = false
		var opts: Array = node.get("options", [])
		var first_btn: Button = null
		for i in opts.size():
			var opt: Dictionary = opts[i]
			var cond: Dictionary = opt.get("condition", {})
			var avail: bool = cond.is_empty() or GameState.eval_condition(cond)
			var btn: Button = Button.new()
			btn.text = str(opt.get("label", ""))
			btn.disabled = not avail
			if PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode():
				btn.custom_minimum_size = Vector2(48.0, 50.0)
			var idx: int = i
			btn.pressed.connect(func() -> void: DialogueRunner.choose_option(idx))
			_choices_box.add_child(btn)
			if avail and first_btn == null:
				first_btn = btn
		if first_btn != null:
			first_btn.call_deferred("grab_focus")


func _on_dialogue_ended(_graph_id: String) -> void:
	_panel.visible = false
	_current_node = {}
	if _portrait != null:
		_portrait.set_talking(false)


func _process(delta: float) -> void:
	if _panel.visible and str(_current_node.get("type", "")) == "line":
		var total_len: int = _full_text.length()
		if _shown_chars < float(total_len):
			_shown_chars = minf(float(total_len), _shown_chars + CHARS_PER_SEC * delta)
			_text_lbl.visible_characters = int(_shown_chars)
			if _shown_chars >= float(total_len):
				_text_lbl.visible_characters = -1
				_portrait.set_talking(false)


func _unhandled_input(event: InputEvent) -> void:
	if _backlog_modal.visible and event.is_action_pressed("pause_menu"):
		_backlog_modal.visible = false
		get_viewport().set_input_as_handled()
		return

	if not _panel.visible or _backlog_modal.visible:
		return

	if str(_current_node.get("type", "")) == "line":
		var accept: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or event.is_action_pressed("dash")
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			accept = true
		if accept:
			get_viewport().set_input_as_handled()
			if _shown_chars < float(_full_text.length()):
				_shown_chars = float(_full_text.length())
				_text_lbl.visible_characters = -1
				_portrait.set_talking(false)
			else:
				DialogueRunner.advance()
