class_name HudOverlayUI
extends Control

## Steampunk Riveted HUD for HINEL v1.20 (`res://ui/hud.tscn`):
## - Translucent dark-iron (#16110E @ 0.88) double-border brass panels with corner rivets & soft shadow
## - Safe-area top bar margins (24px horizontal, 18px top)
## - Bottom-left HINEL-0 status plate with smooth tweened HP/Compute bars & glowing Cortex Status LED
## - Screen-space clamped Floating Prompt Pill projected via Camera3D.unproject_position()

signal notebook_clicked
signal world_map_clicked
signal skill_tree_clicked
signal backlog_clicked
signal gallery_clicked
signal sync_clicked
signal title_clicked

var _zone_lbl: Label = null
var _chapter_lbl: Label = null
var _stats_lbl: Label = null
var _map_btn: Button = null
var _tree_btn: Button = null
var _nb_btn: Button = null
var _bl_btn: Button = null
var _menu_btn: Button = null
var _top_margin: MarginContainer = null
var _hp_bar: ProgressBar = null
var _hp_lbl: Label = null
var _comp_bar: ProgressBar = null
var _comp_lbl: Label = null
var _cortex_led: CortexStatusLed = null
var _cortex_lbl: Label = null
var _evo_prog_lbl: Label = null
var _bl_panel: SteampunkPanel = null

var _floating_prompt: SteampunkPanel = null
var _floating_key_lbl: Label = null
var _floating_text_lbl: Label = null
var _combat_hint_panel: SteampunkPanel = null
var _combat_hint_lbl: Label = null

var _notice_panel: SteampunkPanel = null
var _notice_lbl: Label = null
var _boss_panel: SteampunkPanel = null
var _boss_name_lbl: Label = null
var _boss_bar: ProgressBar = null
var _boss_phase_lbl: Label = null
var _slowmo_tint: ColorRect = null
var _pause_panel: SteampunkPanel = null
var _gfx_option: OptionButton = null
var _sim_mobile_cb: CheckBox = null
var _gfx_status_lbl: Label = null

var _notice_timer: float = 0.0
var _active_prop: InteractableProp = null
var _camera_ref: Camera3D = null

var _bars_initialized: bool = false
var _hp_tween: Tween = null
var _comp_tween: Tween = null
var _pill_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = SteampunkTheme.build_theme()

	# Subtle teal vignette when Tactical Slow-Mo is active
	_slowmo_tint = ColorRect.new()
	_slowmo_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slowmo_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slowmo_tint.color = Color(0.12, 0.42, 0.40, 0.14)
	_slowmo_tint.visible = false
	add_child(_slowmo_tint)

	# Top bar with generous safe-area margins (dynamically expanded for mobile notch cutouts)
	_top_margin = MarginContainer.new()
	_top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.add_theme_constant_override("margin_left", 24)
	_top_margin.add_theme_constant_override("margin_right", 24)
	_top_margin.add_theme_constant_override("margin_top", 18)
	add_child(_top_margin)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.add_child(top_row)

	var left_chip: SteampunkPanel = SteampunkPanel.new()
	left_chip.content_pad = 10
	left_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_chip.custom_minimum_size = Vector2(260, 0)
	top_row.add_child(left_chip)
	var lv: VBoxContainer = VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	left_chip.add_child(lv)
	_zone_lbl = Label.new()
	_zone_lbl.text = "Bengkel HINEL"
	_zone_lbl.add_theme_font_size_override("font_size", 17)
	_zone_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	lv.add_child(_zone_lbl)
	_chapter_lbl = Label.new()
	_chapter_lbl.add_theme_font_size_override("font_size", 11)
	_chapter_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	_chapter_lbl.clip_text = true
	_chapter_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lv.add_child(_chapter_lbl)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(10, 0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)

	var right_chip: SteampunkPanel = SteampunkPanel.new()
	right_chip.content_pad = 10
	top_row.add_child(right_chip)
	var rh: HBoxContainer = HBoxContainer.new()
	rh.add_theme_constant_override("separation", 6)
	right_chip.add_child(rh)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 13)
	rh.add_child(_stats_lbl)

	_map_btn = Button.new()
	_map_btn.text = "Map [M]"
	_map_btn.pressed.connect(func() -> void: world_map_clicked.emit())
	rh.add_child(_map_btn)

	_tree_btn = Button.new()
	_tree_btn.text = "Tree [T]"
	_tree_btn.pressed.connect(func() -> void: skill_tree_clicked.emit())
	rh.add_child(_tree_btn)

	_nb_btn = Button.new()
	_nb_btn.text = "Notebook [N]"
	_nb_btn.pressed.connect(func() -> void: notebook_clicked.emit())
	rh.add_child(_nb_btn)

	_bl_btn = Button.new()
	_bl_btn.text = "Log [H]"
	_bl_btn.pressed.connect(func() -> void: backlog_clicked.emit())
	rh.add_child(_bl_btn)

	_menu_btn = Button.new()
	_menu_btn.text = "Menu [Esc]"
	_menu_btn.pressed.connect(toggle_pause_menu)
	rh.add_child(_menu_btn)

	# Boss bar (top-center during combat)
	_boss_panel = SteampunkPanel.new()
	_boss_panel.visible = false
	_boss_panel.outer_border_color = SteampunkTheme.COL_VIOLET
	_boss_panel.content_pad = 12
	_boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.offset_top = 92.0
	_boss_panel.offset_left = -248.0
	_boss_panel.offset_right = 248.0
	add_child(_boss_panel)
	var bv: VBoxContainer = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	_boss_panel.add_child(bv)
	var bh: HBoxContainer = HBoxContainer.new()
	bv.add_child(bh)
	_boss_name_lbl = Label.new()
	_boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_lbl.add_theme_color_override("font_color", Color(0.92, 0.65, 1.0))
	bh.add_child(_boss_name_lbl)
	_boss_phase_lbl = Label.new()
	_boss_phase_lbl.add_theme_font_size_override("font_size", 12)
	bh.add_child(_boss_phase_lbl)
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.custom_minimum_size = Vector2(440, 14)
	_boss_bar.add_theme_stylebox_override("fill", SteampunkTheme.make_panel_style(SteampunkTheme.COL_VIOLET, SteampunkTheme.COL_VIOLET, 0))
	bv.add_child(_boss_bar)

	# Bottom-left HINEL-0 Frame & Cortex LED Status Plate
	_bl_panel = SteampunkPanel.new()
	_bl_panel.content_pad = 14
	_bl_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bl_panel.offset_left = 24.0
	_bl_panel.offset_right = 356.0
	_bl_panel.offset_top = -172.0
	_bl_panel.offset_bottom = -22.0
	add_child(_bl_panel)
	var hv: VBoxContainer = VBoxContainer.new()
	hv.add_theme_constant_override("separation", 5)
	_bl_panel.add_child(hv)

	_hp_lbl = Label.new()
	_hp_lbl.add_theme_font_size_override("font_size", 13)
	hv.add_child(_hp_lbl)
	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(0, 11)
	var hp_fill: StyleBoxFlat = StyleBoxFlat.new()
	hp_fill.bg_color = SteampunkTheme.COL_RUST
	hp_fill.corner_radius_top_left = 3
	hp_fill.corner_radius_top_right = 3
	hp_fill.corner_radius_bottom_left = 3
	hp_fill.corner_radius_bottom_right = 3
	_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	hv.add_child(_hp_bar)

	_comp_lbl = Label.new()
	_comp_lbl.add_theme_font_size_override("font_size", 13)
	hv.add_child(_comp_lbl)
	_comp_bar = ProgressBar.new()
	_comp_bar.show_percentage = false
	_comp_bar.custom_minimum_size = Vector2(0, 11)
	hv.add_child(_comp_bar)

	# Cortex Status row with glowing LED bezel indicator
	var cortex_row: HBoxContainer = HBoxContainer.new()
	cortex_row.add_theme_constant_override("separation", 8)
	cortex_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	hv.add_child(cortex_row)

	_cortex_led = CortexStatusLed.new()
	_cortex_led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cortex_row.add_child(_cortex_led)

	_cortex_lbl = Label.new()
	_cortex_lbl.add_theme_font_size_override("font_size", 12)
	_cortex_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	_cortex_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cortex_row.add_child(_cortex_lbl)

	_evo_prog_lbl = Label.new()
	_evo_prog_lbl.add_theme_font_size_override("font_size", 11)
	_evo_prog_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	hv.add_child(_evo_prog_lbl)

	# Screen-Space Clamped Diegetic Floating Prompt Pill ([E] ML Workbench / etc.)
	_floating_prompt = SteampunkPanel.new()
	_floating_prompt.visible = false
	_floating_prompt.content_pad = 9
	_floating_prompt.corner_radius = 12
	_floating_prompt.show_rivets = false
	_floating_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_floating_prompt)

	var pill_h: HBoxContainer = HBoxContainer.new()
	pill_h.add_theme_constant_override("separation", 8)
	pill_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_prompt.add_child(pill_h)

	var key_badge: PanelContainer = PanelContainer.new()
	key_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key_sb: StyleBoxFlat = StyleBoxFlat.new()
	key_sb.bg_color = SteampunkTheme.COL_BRASS
	key_sb.corner_radius_top_left = 4
	key_sb.corner_radius_top_right = 4
	key_sb.corner_radius_bottom_left = 4
	key_sb.corner_radius_bottom_right = 4
	key_sb.content_margin_left = 7.0
	key_sb.content_margin_right = 7.0
	key_sb.content_margin_top = 1.0
	key_sb.content_margin_bottom = 1.0
	key_badge.add_theme_stylebox_override("panel", key_sb)
	pill_h.add_child(key_badge)

	_floating_key_lbl = Label.new()
	_floating_key_lbl.text = "E"
	_floating_key_lbl.add_theme_font_size_override("font_size", 13)
	_floating_key_lbl.add_theme_color_override("font_color", Color(0.08, 0.06, 0.05, 1.0))
	key_badge.add_child(_floating_key_lbl)

	_floating_text_lbl = Label.new()
	_floating_text_lbl.text = "Interact"
	_floating_text_lbl.add_theme_font_size_override("font_size", 14)
	_floating_text_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT)
	pill_h.add_child(_floating_text_lbl)

	# Bottom-center combat controls strip (shown ONLY during active combat)
	_combat_hint_panel = SteampunkPanel.new()
	_combat_hint_panel.visible = false
	_combat_hint_panel.content_pad = 10
	_combat_hint_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_combat_hint_panel.offset_left = -290.0
	_combat_hint_panel.offset_right = 290.0
	_combat_hint_panel.offset_top = -62.0
	_combat_hint_panel.offset_bottom = -22.0
	_combat_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_combat_hint_panel)
	_combat_hint_lbl = Label.new()
	_combat_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combat_hint_lbl.text = "WASD Move · Space Dash · LMB/J Strike · K Shield · Tab/RMB Slow-Mo ML"
	_combat_hint_panel.add_child(_combat_hint_lbl)

	# Toast notice bar
	_notice_panel = SteampunkPanel.new()
	_notice_panel.visible = false
	_notice_panel.outer_border_color = SteampunkTheme.COL_TEAL
	_notice_panel.content_pad = 10
	_notice_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_notice_panel.offset_left = -270.0
	_notice_panel.offset_right = 270.0
	_notice_panel.offset_top = 158.0
	_notice_panel.offset_bottom = 200.0
	_notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_notice_panel)
	_notice_lbl = Label.new()
	_notice_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_panel.add_child(_notice_lbl)

	_build_pause_menu()

	if GameState:
		GameState.state_changed.connect(refresh)
		GameState.notice_emitted.connect(show_notice)
	if TimeController:
		TimeController.slow_mo_changed.connect(func(a: bool) -> void: _slowmo_tint.visible = a)
	if DialogueRunner:
		DialogueRunner.dialogue_started.connect(func(_gid: String) -> void:
			_bl_panel.visible = false
			_floating_prompt.visible = false
		)
		DialogueRunner.dialogue_ended.connect(func(_gid: String) -> void:
			_bl_panel.visible = true
			_sync_floating_prompt_visibility()
		)
	if PlatformGraphics:
		PlatformGraphics.graphics_tier_changed.connect(func(_t: int, _lbl: String) -> void: _sync_graphics_controls())
		PlatformGraphics.mobile_mode_changed.connect(func(_m: bool) -> void:
			_sync_graphics_controls()
			_apply_safe_area_and_mobile_layout()
		)
	get_viewport().size_changed.connect(_apply_safe_area_and_mobile_layout)
	refresh()
	_sync_graphics_controls()
	_apply_safe_area_and_mobile_layout()


func _build_pause_menu() -> void:
	_pause_panel = SteampunkPanel.new()
	_pause_panel.visible = false
	_pause_panel.content_pad = 18
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause_panel.offset_left = -215.0
	_pause_panel.offset_right = 215.0
	_pause_panel.offset_top = -255.0
	_pause_panel.offset_bottom = 255.0
	add_child(_pause_panel)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_pause_panel.add_child(v)

	var hdr: Label = Label.new()
	hdr.text = "HINEL v%s Menu" % SaveManager.GAME_VERSION
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	v.add_child(hdr)

	var resume_b: Button = Button.new()
	resume_b.text = "Resume"
	resume_b.pressed.connect(func() -> void: _pause_panel.visible = false)
	v.add_child(resume_b)

	var save_b: Button = Button.new()
	save_b.text = "Save Game"
	save_b.pressed.connect(func() -> void: GameState.save_game())
	v.add_child(save_b)

	var load_b: Button = Button.new()
	load_b.text = "Load Save"
	load_b.pressed.connect(func() -> void:
		_pause_panel.visible = false
		GameState.load_game()
	)
	v.add_child(load_b)

	var gal_b: Button = Button.new()
	gal_b.text = "Characters"
	gal_b.pressed.connect(func() -> void:
		_pause_panel.visible = false
		gallery_clicked.emit()
	)
	v.add_child(gal_b)

	var sync_b: Button = Button.new()
	sync_b.text = "Cross-Save / Transfer Code"
	sync_b.pressed.connect(func() -> void:
		_pause_panel.visible = false
		sync_clicked.emit()
	)
	v.add_child(sync_b)

	# Cross-Platform Graphics Tier & Mobile Simulation Settings
	var gfx_sep: HSeparator = HSeparator.new()
	v.add_child(gfx_sep)

	var gfx_row: HBoxContainer = HBoxContainer.new()
	gfx_row.add_theme_constant_override("separation", 8)
	v.add_child(gfx_row)

	var gfx_lbl: Label = Label.new()
	gfx_lbl.text = "Graphics Tier"
	gfx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gfx_row.add_child(gfx_lbl)

	_gfx_option = OptionButton.new()
	_gfx_option.custom_minimum_size = Vector2(175.0, 0.0)
	for i: int in PlatformGraphics.MODE_KEYS.size():
		var mkey: String = PlatformGraphics.MODE_KEYS[i]
		_gfx_option.add_item(str(PlatformGraphics.MODE_LABELS.get(mkey, mkey)), i)
	_gfx_option.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < PlatformGraphics.MODE_KEYS.size():
			PlatformGraphics.set_graphics_mode(PlatformGraphics.MODE_KEYS[idx])
	)
	gfx_row.add_child(_gfx_option)

	_sim_mobile_cb = CheckBox.new()
	_sim_mobile_cb.text = "Simulate Mobile Mode (Test)"
	_sim_mobile_cb.toggled.connect(func(on: bool) -> void:
		if PlatformGraphics:
			PlatformGraphics.set_simulate_mobile_mode(on)
	)
	v.add_child(_sim_mobile_cb)

	_gfx_status_lbl = Label.new()
	_gfx_status_lbl.add_theme_font_size_override("font_size", 12)
	_gfx_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	v.add_child(_gfx_status_lbl)

	var opt_sep: HSeparator = HSeparator.new()
	v.add_child(opt_sep)

	var shake_cb: CheckBox = CheckBox.new()
	shake_cb.text = "Reduce Screen Shake"
	shake_cb.toggled.connect(func(on: bool) -> void: GameState.reduce_shake = on)
	v.add_child(shake_cb)

	var mute_cb: CheckBox = CheckBox.new()
	mute_cb.text = "Mute Sound Effects"
	mute_cb.toggled.connect(func(on: bool) -> void: GameState.mute_audio = on)
	v.add_child(mute_cb)

	var title_b: Button = Button.new()
	title_b.text = "Return to Title"
	title_b.pressed.connect(func() -> void:
		_pause_panel.visible = false
		title_clicked.emit()
	)
	v.add_child(title_b)


func _sync_graphics_controls() -> void:
	if PlatformGraphics == null or _gfx_option == null:
		return
	var idx: int = PlatformGraphics.MODE_KEYS.find(PlatformGraphics.selected_mode)
	if idx >= 0 and _gfx_option.selected != idx:
		_gfx_option.select(idx)
	if _sim_mobile_cb != null and _sim_mobile_cb.button_pressed != PlatformGraphics.simulate_mobile_mode:
		_sim_mobile_cb.set_pressed_no_signal(PlatformGraphics.simulate_mobile_mode)
	if _gfx_status_lbl != null:
		_gfx_status_lbl.text = "Active: %s · Scale %.2fx · Mobile UI: %s" % [
			PlatformGraphics.get_active_tier_label(),
			PlatformGraphics.get_resolution_scale(),
			"ON" if PlatformGraphics.is_mobile_ui_mode() else "OFF",
		]


func _apply_safe_area_and_mobile_layout() -> void:
	var inset: Vector4 = TouchControlsUI._compute_safe_insets()
	var ui_sz: Vector2 = get_viewport_rect().size
	var win_sz: Vector2 = Vector2(DisplayServer.window_get_size()) if DisplayServer.get_name() != "headless" else ui_sz
	var scale_x: float = (ui_sz.x / win_sz.x) if (win_sz.x > 0.0 and ui_sz.x > 0.0) else 1.0
	var scale_y: float = (ui_sz.y / win_sz.y) if (win_sz.y > 0.0 and ui_sz.y > 0.0) else 1.0
	var s_left: int = ceili(inset.x * scale_x)
	var s_top: int = ceili(inset.y * scale_y)
	var s_right: int = ceili(inset.z * scale_x)
	var s_bottom: int = ceili(inset.w * scale_y)

	if _top_margin != null:
		_top_margin.add_theme_constant_override("margin_left", 24 + s_left)
		_top_margin.add_theme_constant_override("margin_right", 24 + s_right)
		_top_margin.add_theme_constant_override("margin_top", 18 + s_top)

	if _bl_panel != null:
		var mobile_ui: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
		var btn_min_h: float = 46.0 if mobile_ui else 0.0
		if _map_btn != null:
			_map_btn.text = "Map" if mobile_ui else "Map [M]"
			_map_btn.custom_minimum_size = Vector2(56.0 if mobile_ui else 0.0, btn_min_h)
		if _tree_btn != null:
			_tree_btn.text = "Tree" if mobile_ui else "Tree [T]"
			_tree_btn.custom_minimum_size = Vector2(58.0 if mobile_ui else 0.0, btn_min_h)
		if _nb_btn != null:
			_nb_btn.text = "Notes" if mobile_ui else "Notebook [N]"
			_nb_btn.custom_minimum_size = Vector2(64.0 if mobile_ui else 0.0, btn_min_h)
		if _bl_btn != null:
			_bl_btn.text = "Log" if mobile_ui else "Log [H]"
			_bl_btn.custom_minimum_size = Vector2(52.0 if mobile_ui else 0.0, btn_min_h)
		if _menu_btn != null:
			_menu_btn.text = "Menu" if mobile_ui else "Menu [Esc]"
			_menu_btn.custom_minimum_size = Vector2(62.0 if mobile_ui else 0.0, btn_min_h)
		if mobile_ui:
			# Shift HINEL-0 status plate cleanly under top-left banner so bottom-left thumbstick has full room
			_bl_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			_bl_panel.offset_left = 24.0 + float(s_left)
			_bl_panel.offset_right = 356.0 + float(s_left)
			_bl_panel.offset_top = 102.0 + float(s_top)
			_bl_panel.offset_bottom = 252.0 + float(s_top)
		else:
			_bl_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
			_bl_panel.offset_left = 24.0 + float(s_left)
			_bl_panel.offset_right = 356.0 + float(s_left)
			_bl_panel.offset_top = -172.0 - float(s_bottom)
			_bl_panel.offset_bottom = -22.0 - float(s_bottom)


func set_camera(cam: Camera3D) -> void:
	_camera_ref = cam


func set_active_prop(prop: InteractableProp) -> void:
	_active_prop = prop
	if _active_prop != null and is_instance_valid(_active_prop):
		_floating_text_lbl.text = _active_prop.label
		_floating_prompt.outer_border_color = _active_prop.get_accent_color()
		_floating_prompt.apply_style()
		_floating_prompt.reset_size()
		_sync_floating_prompt_visibility()
		if _floating_prompt.visible:
			_position_floating_prompt()
			if _pill_tween != null and _pill_tween.is_valid():
				_pill_tween.kill()
			_floating_prompt.scale = Vector2(0.92, 0.92)
			_floating_prompt.modulate.a = 0.0
			_pill_tween = create_tween()
			_pill_tween.set_ignore_time_scale(true)
			_pill_tween.parallel().tween_property(_floating_prompt, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_pill_tween.parallel().tween_property(_floating_prompt, "modulate:a", 1.0, 0.12)
	else:
		_floating_prompt.visible = false


func _sync_floating_prompt_visibility() -> void:
	var can_show: bool = (
		_active_prop != null
		and is_instance_valid(_active_prop)
		and not GameState.in_battle
		and not DialogueRunner.is_active()
	)
	_floating_prompt.visible = can_show


func _position_floating_prompt() -> void:
	if _active_prop == null or not is_instance_valid(_active_prop):
		_floating_prompt.visible = false
		return
	var cam: Camera3D = _camera_ref
	if cam == null or not is_instance_valid(cam):
		cam = get_viewport().get_camera_3d()
	if cam == null:
		return

	var world_pos: Vector3 = _active_prop.get_prompt_world_position()
	if cam.is_position_behind(world_pos):
		_floating_prompt.visible = false
		return

	var screen_pt: Vector2 = cam.unproject_position(world_pos)
	var vp_size: Vector2 = get_viewport_rect().size
	var pill_sz: Vector2 = _floating_prompt.get_combined_minimum_size()
	if _floating_prompt.size.x > pill_sz.x:
		pill_sz.x = _floating_prompt.size.x
	if _floating_prompt.size.y > pill_sz.y:
		pill_sz.y = _floating_prompt.size.y

	# Center horizontally above anchor, clamp strictly within safe playfield margins
	var target_x: float = screen_pt.x - pill_sz.x * 0.5
	var target_y: float = screen_pt.y - pill_sz.y - 12.0

	var safe_left: float = 24.0
	var safe_right: float = maxf(safe_left, vp_size.x - pill_sz.x - 24.0)
	var safe_top: float = 104.0 # clears top Steampunk HUD bar cleanly
	var safe_bottom: float = maxf(safe_top, vp_size.y - pill_sz.y - 160.0) # clears bottom-left HINEL-0 plate

	_floating_prompt.position = Vector2(
		clampf(target_x, safe_left, safe_right),
		clampf(target_y, safe_top, safe_bottom)
	)
	_floating_prompt.pivot_offset = pill_sz * 0.5


func toggle_pause_menu() -> void:
	_pause_panel.visible = not _pause_panel.visible


func is_pause_open() -> bool:
	return _pause_panel.visible


func set_zone_banner(title: String, _subtitle: String) -> void:
	if _zone_lbl:
		_zone_lbl.text = title
	refresh()


func set_prompt(_text: String) -> void:
	_combat_hint_panel.visible = GameState.in_battle
	_sync_floating_prompt_visibility()


func set_boss_hud(visible_flag: bool, enemy_name: String = "", hp: int = 0, max_hp: int = 1, phase_name: String = "") -> void:
	_boss_panel.visible = visible_flag
	if visible_flag:
		_boss_name_lbl.text = "%s (%d/%d)" % [enemy_name, hp, max_hp]
		_boss_phase_lbl.text = phase_name
		_boss_bar.max_value = maxf(1.0, float(max_hp))
		_boss_bar.value = float(hp)


func show_notice(msg: String) -> void:
	_notice_lbl.text = msg
	_notice_panel.visible = true
	_notice_timer = 3.8


func _tween_bar(bar: ProgressBar, target_val: float, is_hp: bool) -> void:
	if not _bars_initialized or not is_inside_tree():
		bar.value = target_val
		return
	if is_equal_approx(bar.value, target_val):
		return
	if is_hp:
		if _hp_tween != null and _hp_tween.is_valid():
			_hp_tween.kill()
		_hp_tween = create_tween()
		_hp_tween.set_ignore_time_scale(true)
		_hp_tween.tween_property(bar, "value", target_val, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		if _comp_tween != null and _comp_tween.is_valid():
			_comp_tween.kill()
		_comp_tween = create_tween()
		_comp_tween.set_ignore_time_scale(true)
		_comp_tween.tween_property(bar, "value", target_val, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func refresh() -> void:
	if not GameState or _stats_lbl == null:
		return
	var p: Dictionary = GameState.player
	var r: Dictionary = GameState.robot
	var f: Dictionary = r.get("frame", {})
	var c: Dictionary = r.get("cortex", {})
	var m: Dictionary = c.get("metrics", {})
	var slot: Dictionary = GameState.get_curriculum_slot()

	var z_slot: Dictionary = {}
	var cur_zone: String = str(GameState.db.get_zone(GameState.zone_id).get("parent_zone", GameState.zone_id))
	for cur_var: Variant in GameState.db.curriculum:
		if cur_var is Dictionary and str((cur_var as Dictionary).get("zoneId", "")) == cur_zone:
			z_slot = cur_var as Dictionary
			break
	if z_slot.is_empty():
		z_slot = slot
	var slot_txt: String = str(z_slot.get("slot", ""))
	var topic_txt: String = str(z_slot.get("topic", ""))
	if topic_txt.length() > 48:
		topic_txt = topic_txt.substr(0, 45) + "..."
	_chapter_lbl.text = "%s · %s (v%s)" % [slot_txt, topic_txt, SaveManager.GAME_VERSION]
	_stats_lbl.text = "LV %d  ·  XP %d/%d  ·  Scrap %d  ·  Insight %d" % [
		int(p.get("level", 1)),
		int(p.get("xp", 0)),
		LevelingSystem.xp_for_next_level(int(p.get("level", 1))),
		int(p.get("scrap", 0)),
		int(p.get("insight", 0)),
	]

	var max_hp: int = int(f.get("max_hp", 70))
	var hp: int = int(r.get("hp", max_hp))
	_hp_bar.max_value = float(max_hp)
	_tween_bar(_hp_bar, float(hp), true)
	_hp_lbl.text = "%s HP: %d/%d" % [str(r.get("name", "HINEL-0")), hp, max_hp]

	var max_c: int = int(f.get("max_compute", 6))
	var comp: int = int(r.get("compute", max_c))
	_comp_bar.max_value = float(max_c)
	_tween_bar(_comp_bar, float(comp), false)
	_comp_lbl.text = "Compute: %d/%d" % [comp, max_c]
	_bars_initialized = true

	var status_str: String = str(c.get("status", "untrained")).to_lower()
	if _cortex_led != null:
		_cortex_led.set_status(status_str)

	var status_col: Color = SteampunkTheme.COL_PARCHMENT_DIM
	match status_str:
		"balanced":
			status_col = SteampunkTheme.COL_TEAL
		"overfit":
			status_col = Color(0.95, 0.34, 0.42)
		"underfit":
			status_col = Color(0.42, 0.70, 0.92)
	_cortex_lbl.add_theme_color_override("font_color", status_col)
	_cortex_lbl.text = "Cortex: %s · Train %d%% · Val %d%%" % [
		status_str.capitalize(),
		int(roundf(float(m.get("train_accuracy", 0.0)) * 100.0)),
		int(roundf(float(m.get("validation_accuracy", 0.0)) * 100.0)),
	]

	var prog: Dictionary = GameState.get_progress_summary()
	var evo: Dictionary = prog["evolution"] as Dictionary
	var avail: int = int(prog["available_insight_nodes"])
	if _evo_prog_lbl != null:
		_evo_prog_lbl.add_theme_color_override("font_color", evo["color"] as Color)
		var ready_tag: String = "  ·  +%d Ready!" % avail if avail > 0 else ""
		_evo_prog_lbl.text = "%s %s  ·  Stars %d/%d  ·  Ch %d/%d%s" % [
			str(evo["code"]),
			str(evo["title"]),
			int(prog["nodes_unlocked"]),
			int(prog["nodes_total"]),
			int(prog["chapters_done"]),
			int(prog["chapters_total"]),
			ready_tag,
		]
	if _tree_btn != null:
		var mobile_ui: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
		var base_t: String = "Tree" if mobile_ui else "Tree [T]"
		_tree_btn.text = ("%s *" % base_t) if avail > 0 else base_t

	_combat_hint_panel.visible = GameState.in_battle
	_sync_floating_prompt_visibility()


func _process(delta: float) -> void:
	if _notice_timer > 0.0:
		_notice_timer -= delta
		if _notice_timer <= 0.0:
			_notice_panel.visible = false

	if _floating_prompt.visible:
		_position_floating_prompt()
