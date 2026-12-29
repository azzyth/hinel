class_name SyncTransferModalUI
extends Control

## Cross-Progression Modal:
## - Zero-Backend Portable Transfer Code (Copy / Paste gzip+Base64 `HINEL4:...` codes)
## - Cloud Sync status & manual check (Supabase PostgREST via CloudSyncManager)
## - Side-by-side Cloud Conflict / Newer Remote Save Resolution panel

signal closed
signal save_imported

var _status_lbl: Label = null
var _code_input: LineEdit = null
var _feedback_lbl: Label = null
var _conflict_box: VBoxContainer = null
var _conflict_title: Label = null
var _local_info_lbl: Label = null
var _remote_info_lbl: Label = null
var _close_btn: Button = null

var _pending_remote_save: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()
	visible = false

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.03, 0.025, 0.78)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: SteampunkPanel = SteampunkPanel.new()
	panel.custom_minimum_size = Vector2(680.0, 440.0)
	panel.content_pad = 20
	center.add_child(panel)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var head: HBoxContainer = HBoxContainer.new()
	v.add_child(head)
	var title: Label = Label.new()
	title.text = "Cross-Save & Transfer Code"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.pressed.connect(close_modal)
	head.add_child(_close_btn)

	# Cloud Sync status row
	var cloud_row: HBoxContainer = HBoxContainer.new()
	cloud_row.add_theme_constant_override("separation", 10)
	v.add_child(cloud_row)

	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	cloud_row.add_child(_status_lbl)

	var sync_btn: Button = Button.new()
	sync_btn.text = "Check Cloud"
	sync_btn.pressed.connect(func() -> void:
		if CloudSyncManager != null:
			if CloudSyncManager.is_configured():
				CloudSyncManager.check_remote_save()
			else:
				_set_feedback("Cloud not configured yet. Add user://cloud_config.json or use Transfer Code below.", SteampunkTheme.COL_PARCHMENT_DIM)
	)
	cloud_row.add_child(sync_btn)

	# Conflict / Remote Newer Save resolution panel (hidden unless a remote save needs user choice)
	_conflict_box = VBoxContainer.new()
	_conflict_box.visible = false
	_conflict_box.add_theme_constant_override("separation", 8)
	v.add_child(_conflict_box)

	_conflict_title = Label.new()
	_conflict_title.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	_conflict_box.add_child(_conflict_title)

	var cmp_row: HBoxContainer = HBoxContainer.new()
	cmp_row.add_theme_constant_override("separation", 12)
	_conflict_box.add_child(cmp_row)

	var loc_card: SteampunkPanel = SteampunkPanel.new()
	loc_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loc_card.show_rivets = false
	cmp_row.add_child(loc_card)
	_local_info_lbl = Label.new()
	_local_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loc_card.add_child(_local_info_lbl)

	var rem_card: SteampunkPanel = SteampunkPanel.new()
	rem_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rem_card.outer_border_color = SteampunkTheme.COL_TEAL
	rem_card.show_rivets = false
	cmp_row.add_child(rem_card)
	_remote_info_lbl = Label.new()
	_remote_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rem_card.add_child(_remote_info_lbl)

	var cmp_btns: HBoxContainer = HBoxContainer.new()
	cmp_btns.add_theme_constant_override("separation", 10)
	_conflict_box.add_child(cmp_btns)

	var use_cloud_btn: Button = Button.new()
	use_cloud_btn.text = "Use Cloud Save"
	use_cloud_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	use_cloud_btn.pressed.connect(_on_accept_cloud)
	cmp_btns.add_child(use_cloud_btn)

	var keep_local_btn: Button = Button.new()
	keep_local_btn.text = "Keep Local Save"
	keep_local_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keep_local_btn.pressed.connect(_on_keep_local)
	cmp_btns.add_child(keep_local_btn)

	v.add_child(HSeparator.new())

	# Portable Offline Transfer Code section (PC <-> Mobile zero-backend!)
	var tc_hdr: Label = Label.new()
	tc_hdr.text = "Portable Transfer Code (Offline PC <-> Mobile)"
	tc_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	v.add_child(tc_hdr)

	var tc_desc: Label = Label.new()
	tc_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tc_desc.add_theme_font_size_override("font_size", 13)
	tc_desc.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	tc_desc.text = "Copy a compressed save code on one device and paste it on another to continue immediately without a server."
	v.add_child(tc_desc)

	_code_input = LineEdit.new()
	_code_input.placeholder_text = "HINEL4:... (paste transfer code here)"
	v.add_child(_code_input)

	var tc_row: HBoxContainer = HBoxContainer.new()
	tc_row.add_theme_constant_override("separation", 10)
	v.add_child(tc_row)

	var copy_btn: Button = Button.new()
	copy_btn.text = "Copy Transfer Code"
	copy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy_btn.pressed.connect(_on_copy_code)
	tc_row.add_child(copy_btn)

	var paste_btn: Button = Button.new()
	paste_btn.text = "Paste & Import Code"
	paste_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paste_btn.pressed.connect(_on_paste_import)
	tc_row.add_child(paste_btn)

	_feedback_lbl = Label.new()
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_size_override("font_size", 13)
	v.add_child(_feedback_lbl)

	if CloudSyncManager != null:
		CloudSyncManager.sync_status_changed.connect(func(txt: String) -> void: _status_lbl.text = "Cloud: %s" % txt)
		CloudSyncManager.remote_save_available.connect(open_conflict_resolution)
		_status_lbl.text = "Cloud: %s" % CloudSyncManager.status_text


func open_modal() -> void:
	visible = true
	_conflict_box.visible = false
	_pending_remote_save = {}
	_set_feedback("", SteampunkTheme.COL_PARCHMENT_DIM)
	if CloudSyncManager != null:
		_status_lbl.text = "Cloud: %s" % CloudSyncManager.status_text
	_close_btn.call_deferred("grab_focus")


func open_conflict_resolution(comparison: Dictionary, remote_save: Dictionary) -> void:
	visible = true
	_pending_remote_save = remote_save
	_conflict_box.visible = true
	var is_conflict: bool = str(comparison.get("status", "")) == "conflict"
	var rem: Dictionary = comparison.get("remote", {}) as Dictionary
	var loc: Dictionary = comparison.get("local", {}) as Dictionary
	var rem_plat: String = str(rem.get("last_platform", "cloud")).to_upper()
	_conflict_title.text = "Save Conflict Detected — Choose Which Progress to Keep" if is_conflict else "Continue from %s Cloud Save?" % rem_plat

	_local_info_lbl.text = _format_summary("Local Save", loc)
	_remote_info_lbl.text = _format_summary("Cloud Save (%s)" % rem_plat, rem)
	_close_btn.call_deferred("grab_focus")


func close_modal() -> void:
	visible = false
	closed.emit()


func _format_summary(header: String, s: Dictionary) -> String:
	if s.is_empty():
		return "%s\nNo local save found." % header
	var ts: int = int(s.get("updated_at_unix", 0))
	var dt: String = Time.get_datetime_string_from_unix_time(ts, true) if ts > 0 else "Unknown"
	return "%s\nZone: %s\nLevel %d · Scrap %d\nPlatform: %s\nUpdated: %s UTC" % [
		header,
		str(s.get("zone_id", "-")),
		int(s.get("level", 1)),
		int(s.get("scrap", 0)),
		str(s.get("last_platform", "pc")).to_upper(),
		dt,
	]


func _on_copy_code() -> void:
	var code: String = GameState.export_transfer_code()
	if code.is_empty():
		_set_feedback("Could not generate Transfer Code.", SteampunkTheme.COL_RUST)
		return
	_code_input.text = code
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(code)
	_set_feedback("Transfer Code copied to clipboard (%d chars)." % code.length(), SteampunkTheme.COL_TEAL)


func _on_paste_import() -> void:
	var raw: String = _code_input.text.strip_edges()
	if raw.is_empty() and DisplayServer.get_name() != "headless":
		raw = DisplayServer.clipboard_get().strip_edges()
		_code_input.text = raw
	if raw.is_empty():
		_set_feedback("Paste a HINEL4:... Transfer Code first.", SteampunkTheme.COL_RUST)
		return
	if GameState.import_transfer_code(raw):
		_set_feedback("Transfer Code imported and loaded.", SteampunkTheme.COL_TEAL)
		save_imported.emit()
		close_modal()
	else:
		_set_feedback("Invalid or tampered Transfer Code (checksum failed).", SteampunkTheme.COL_RUST)


func _on_accept_cloud() -> void:
	if _pending_remote_save.is_empty():
		return
	if GameState.apply_save_dict(_pending_remote_save, true):
		_conflict_box.visible = false
		_pending_remote_save = {}
		save_imported.emit()
		close_modal()


func _on_keep_local() -> void:
	_conflict_box.visible = false
	_pending_remote_save = {}
	GameState.save_game(true)
	_set_feedback("Kept local save and pushed update to cloud.", SteampunkTheme.COL_TEAL)


func _set_feedback(msg: String, col: Color) -> void:
	if _feedback_lbl != null:
		_feedback_lbl.text = msg
		_feedback_lbl.add_theme_color_override("font_color", col)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close_modal()
