class_name BanterOverlayUI
extends Control

## Non-blocking Cortex Link radio strip shown at the top of the screen during exploration.
## Auto-advances every 4.0s, pauses countdown & hides when blocked by dialogue/combat/modals,
## and records each displayed banter line into DialogueRunner.backlog.

const AUTO_ADVANCE_SEC: float = 4.0

var _strip: SteampunkPanel = null
var _portrait: AnimatedPortraitUI = null
var _badge_lbl: Label = null
var _speaker_lbl: Label = null
var _progress_lbl: Label = null
var _text_lbl: Label = null
var _next_btn: Button = null
var _dismiss_btn: Button = null

var _is_blocked_callback: Callable = Callable()
var _has_active_banter: bool = false
var _line_timer: float = AUTO_ADVANCE_SEC
var _pending_backlog_push: bool = false
var _current_speaker_name: String = ""
var _current_line_text: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = SteampunkTheme.build_theme()

	_strip = SteampunkPanel.new()
	_strip.name = "CortexLinkStrip"
	_strip.visible = false
	_strip.outer_border_color = SteampunkTheme.COL_TEAL
	_strip.content_pad = 10
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_strip.offset_left = -280.0
	_strip.offset_right = 280.0
	_strip.offset_top = 84.0
	_strip.offset_bottom = 164.0
	add_child(_strip)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(hbox)

	var pframe: PanelContainer = PanelContainer.new()
	pframe.custom_minimum_size = Vector2(54.0, 54.0)
	pframe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pframe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pframe.add_theme_stylebox_override(
		"panel",
		SteampunkTheme.make_panel_style(SteampunkTheme.COL_IRON, SteampunkTheme.COL_TEAL, 3)
	)
	hbox.add_child(pframe)

	_portrait = AnimatedPortraitUI.new()
	_portrait.custom_minimum_size = Vector2(48.0, 48.0)
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pframe.add_child(_portrait)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 3)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(text_col)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 8)
	hdr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(hdr_row)

	_badge_lbl = Label.new()
	_badge_lbl.text = "CORTEX LINK"
	_badge_lbl.add_theme_font_size_override("font_size", 11)
	_badge_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	hdr_row.add_child(_badge_lbl)

	_speaker_lbl = Label.new()
	_speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speaker_lbl.add_theme_font_size_override("font_size", 14)
	_speaker_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	hdr_row.add_child(_speaker_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.add_theme_font_size_override("font_size", 11)
	_progress_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	hdr_row.add_child(_progress_lbl)

	_text_lbl = Label.new()
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lbl.add_theme_font_size_override("font_size", 13)
	_text_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT)
	text_col.add_child(_text_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_row.add_theme_constant_override("separation", 4)
	btn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(btn_row)

	_next_btn = Button.new()
	_next_btn.text = "Next >"
	_next_btn.focus_mode = Control.FOCUS_NONE
	_next_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_next_btn.pressed.connect(_on_next_pressed)
	btn_row.add_child(_next_btn)

	_dismiss_btn = Button.new()
	_dismiss_btn.text = "X"
	_dismiss_btn.focus_mode = Control.FOCUS_NONE
	_dismiss_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_dismiss_btn.pressed.connect(_on_dismiss_pressed)
	btn_row.add_child(_dismiss_btn)

	if GameState != null and GameState.cortex_link != null:
		GameState.cortex_link.banter_started.connect(_on_banter_started)
		GameState.cortex_link.banter_line_changed.connect(_on_banter_line_changed)
		GameState.cortex_link.banter_ended.connect(_on_banter_ended)
	if PlatformGraphics != null:
		PlatformGraphics.mobile_mode_changed.connect(func(_m: bool) -> void: _apply_mobile_sizing())
	_apply_mobile_sizing()


func set_blocked_callback(cb: Callable) -> void:
	_is_blocked_callback = cb
	sync_visibility()


func is_banter_visible() -> bool:
	return _strip != null and _strip.visible


func get_line_timer() -> float:
	return _line_timer


func sync_visibility() -> void:
	if _strip == null:
		return
	if not _has_active_banter or _is_blocked():
		_strip.visible = false
		if _portrait != null:
			_portrait.set_talking(false)
		return
	_strip.visible = true
	if _portrait != null:
		_portrait.set_talking(not _current_line_text.is_empty())
	_flush_pending_backlog()


func _apply_mobile_sizing() -> void:
	var mobile: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
	if _next_btn != null:
		_next_btn.custom_minimum_size = Vector2(72.0, 44.0) if mobile else Vector2(62.0, 28.0)
	if _dismiss_btn != null:
		_dismiss_btn.custom_minimum_size = Vector2(44.0, 44.0) if mobile else Vector2(30.0, 28.0)


func _is_blocked() -> bool:
	if DialogueRunner != null and DialogueRunner.is_active():
		return true
	if GameState != null and GameState.in_battle:
		return true
	if _is_blocked_callback.is_valid() and bool(_is_blocked_callback.call()):
		return true
	return false


func _on_banter_started(_banter_id: String, _lines: Array) -> void:
	_has_active_banter = true


func _on_banter_line_changed(line: Dictionary, index: int, total: int) -> void:
	_has_active_banter = true
	_line_timer = AUTO_ADVANCE_SEC
	_pending_backlog_push = true

	var sp_id: String = str(line.get("speaker", ""))
	var expr: String = str(line.get("expression", "neutral"))
	var text: String = str(line.get("text", ""))
	var sp_name: String = sp_id
	if GameState != null and GameState.db != null:
		var cdef: Dictionary = GameState.db.characters_by_id.get(sp_id, {})
		sp_name = str(cdef.get("name", sp_id))

	_current_speaker_name = sp_name
	_current_line_text = text

	if _speaker_lbl != null:
		_speaker_lbl.text = sp_name
	if _progress_lbl != null:
		_progress_lbl.text = "%d/%d" % [index + 1, maxi(1, total)]
	if _text_lbl != null:
		_text_lbl.text = text
	if _next_btn != null:
		_next_btn.text = "Done" if (index + 1 >= total) else "Next >"
	if _portrait != null:
		_portrait.set_character(sp_id, expr, not text.is_empty())

	sync_visibility()


func _on_banter_ended(_banter_id: String) -> void:
	_has_active_banter = false
	_pending_backlog_push = false
	_line_timer = AUTO_ADVANCE_SEC
	_current_speaker_name = ""
	_current_line_text = ""
	if _strip != null:
		_strip.visible = false
	if _portrait != null:
		_portrait.set_talking(false)


func _flush_pending_backlog() -> void:
	if not _pending_backlog_push:
		return
	_pending_backlog_push = false
	if DialogueRunner == null or _current_line_text.is_empty():
		return
	DialogueRunner.backlog.append({
		"speaker": "[Cortex Link] " + _current_speaker_name,
		"text": _current_line_text,
	})
	if DialogueRunner.backlog.size() > DialogueRunner.MAX_BACKLOG_ENTRIES:
		DialogueRunner.backlog.pop_front()


func _on_next_pressed() -> void:
	if GameState != null and GameState.cortex_link != null:
		GameState.cortex_link.advance_line()


func _on_dismiss_pressed() -> void:
	if GameState != null and GameState.cortex_link != null:
		GameState.cortex_link.dismiss()


func _process(delta: float) -> void:
	if not _has_active_banter:
		if _strip != null and _strip.visible:
			_strip.visible = false
		return

	if _is_blocked():
		if _strip != null and _strip.visible:
			_strip.visible = false
		if _portrait != null:
			_portrait.set_talking(false)
		return

	if _strip != null and not _strip.visible:
		_strip.visible = true
		if _portrait != null:
			_portrait.set_talking(not _current_line_text.is_empty())
	_flush_pending_backlog()

	_line_timer -= delta
	if _line_timer <= 0.0:
		if GameState != null and GameState.cortex_link != null:
			GameState.cortex_link.advance_line()
