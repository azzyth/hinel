class_name CortexWorkbenchUI
extends Control

## Interactive Steampunk CRT ML Workbench & Tactical Slow-Mo Cortex Deck (8-bit UI).
## Lets the player inspect live decision boundaries/clusters, adjust LR & Regularization,
## switch models/optimizers, train epochs, analyze targets, and cast active syntax.

signal closed
signal analyze_requested

var combat_mode: bool = false
var dataset_key: String = "training-sim"
var view_mode: String = "supervised" # "supervised" | "clusters"

# Core UI refs (kept compatible with integration tests)
var _frame: SteampunkPanel = null
var _scroll: ScrollContainer = null
var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _status_led: CortexStatusLed = null
var _status_pill: PanelContainer = null
var _status_lbl: Label = null
var _compute_pips: _ComputePipsBar = null
var _compute_lbl: Label = null

var _scope_hdr_lbl: Label = null
var _mem_lbl: Label = null
var _plot: ScatterPlotView = null
var _legend_lbl: Label = null
var _model_btn: Button = null
var _opt_btn: Button = null
var _mode_btn: Button = null
var _fit_card: PanelContainer = null
var _fit_badge_lbl: Label = null
var _fit_hint_lbl: Label = null

var _kpi_train_val: Label = null
var _kpi_val_val: Label = null
var _kpi_test_val: Label = null
var _kpi_gap_val: Label = null
var _kpi_gap_card: PanelContainer = null
var _gap_bar: _GenGapBar = null
var _sec_epochs_val: Label = null
var _sec_loss_val: Label = null
var _sec_auc_val: Label = null
var _sec_prf_lbl: Label = null

var _lr_slider: HSlider = null
var _lr_val_lbl: Label = null
var _reg_slider: HSlider = null
var _reg_val_lbl: Label = null
var _train_btn: Button = null
var _reset_btn: Button = null
var _analyze_btn: Button = null
var _syntax_box: HFlowContainer = null
var _item_box: HFlowContainer = null
var _close_btn: Button = null
var _syncing_sliders: bool = false


class _ComputePipsBar extends Control:
	var current: int = 6
	var maximum: int = 6

	func _ready() -> void:
		custom_minimum_size = Vector2(96.0, 20.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(cur: int, max_v: int) -> void:
		current = clampi(cur, 0, maxi(1, max_v))
		maximum = maxi(1, max_v)
		queue_redraw()

	func _draw() -> void:
		var count: int = mini(10, maximum)
		var gap: float = 4.0
		var pip_w: float = floorf((size.x - gap * float(count - 1)) / float(count))
		var pip_h: float = size.y - 4.0
		for i in count:
			var x: float = float(i) * (pip_w + gap)
			var r: Rect2 = Rect2(x, 2.0, pip_w, pip_h)
			# Brass tube socket
			draw_rect(r, Color(0.05, 0.04, 0.035, 1.0), true)
			var lit: bool = i < current
			var fill: Color = SteampunkTheme.COL_TEAL if lit else Color(0.16, 0.14, 0.13, 0.75)
			draw_rect(r.grow(-2.0), fill, true)
			if lit:
				draw_rect(Rect2(x + 2.0, 4.0, maxf(1.0, pip_w - 4.0), 3.0), SteampunkTheme.COL_TEAL_BRIGHT, true)
			draw_rect(r, SteampunkTheme.COL_BRASS if lit else SteampunkTheme.COL_BRASS_DIM, false, 1.5)


class _GenGapBar extends Control:
	var train_acc: float = 0.0
	var val_acc: float = 0.0
	var status: String = "untrained"

	func _ready() -> void:
		custom_minimum_size = Vector2(0.0, 26.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_metrics(t_acc: float, v_acc: float, st: String) -> void:
		train_acc = clampf(t_acc, 0.0, 1.0)
		val_acc = clampf(v_acc, 0.0, 1.0)
		status = st
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		if w <= 10.0:
			return
		var bg: Color = Color(0.04, 0.033, 0.030, 0.96)
		var bar_h: float = 8.0

		# Train bar (top)
		var rt_bg: Rect2 = Rect2(0.0, 2.0, w, bar_h)
		draw_rect(rt_bg, bg, true)
		if train_acc > 0.0:
			draw_rect(Rect2(1.0, 3.0, (w - 2.0) * train_acc, bar_h - 2.0), SteampunkTheme.COL_TEAL, true)
		draw_rect(rt_bg, SteampunkTheme.COL_BRASS_DIM, false, 1.0)

		# Val bar (bottom)
		var rv_bg: Rect2 = Rect2(0.0, 14.0, w, bar_h)
		draw_rect(rv_bg, bg, true)
		var val_col: Color = SteampunkTheme.COL_RUST if status == "overfit" else SteampunkTheme.COL_BRASS
		if val_acc > 0.0:
			draw_rect(Rect2(1.0, 15.0, (w - 2.0) * val_acc, bar_h - 2.0), val_col, true)
		draw_rect(rv_bg, SteampunkTheme.COL_BRASS_DIM, false, 1.0)

		# Highlight gap overhang zone if train > val
		if train_acc - val_acc >= 0.04:
			var gx: float = w * val_acc
			var gw: float = maxf(2.0, w * (train_acc - val_acc))
			var gcol: Color = Color(0.95, 0.28, 0.26, 0.42) if status == "overfit" else Color(0.98, 0.72, 0.22, 0.28)
			draw_rect(Rect2(gx, 14.0, gw, bar_h), gcol, true)

		# 70% generalization target tick
		var tx: float = w * 0.70
		draw_line(Vector2(tx, 0.0), Vector2(tx, 24.0), Color(0.95, 0.90, 0.78, 0.42), 1.5)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()
	visible = false

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.035, 0.04, 0.76)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# Forged riveted steampunk console deck (responsive + scrollable for small/mobile viewports)
	_frame = SteampunkPanel.new()
	_frame.bg_color = Color(0.082, 0.064, 0.052, 0.96)
	_frame.outer_border_color = SteampunkTheme.COL_BRASS
	_frame.inner_border_color = Color(0.247, 0.78, 0.64, 0.42)
	_frame.corner_radius = 4
	_frame.content_pad = 16
	_frame.custom_minimum_size = Vector2(1080, 628)
	center.add_child(_frame)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_frame.add_child(_scroll)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 10)
	_scroll.add_child(root_v)

	# === HEADER BAR ===
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root_v.add_child(head)

	_status_led = CortexStatusLed.new()
	_status_led.custom_minimum_size = Vector2(26.0, 26.0)
	_status_led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_status_led)

	var title_v: VBoxContainer = VBoxContainer.new()
	title_v.add_theme_constant_override("separation", 1)
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_v)

	_title_lbl = Label.new()
	_title_lbl.text = "WORKBENCH // SANDBOX"
	_title_lbl.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_title_lbl.add_theme_font_size_override("font_size", 14)
	_title_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS_BRIGHT)
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	title_v.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.text = "HINEL-0 NEURAL DIAGNOSTIC DECK"
	_subtitle_lbl.add_theme_font_size_override("font_size", 12)
	_subtitle_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	title_v.add_child(_subtitle_lbl)

	# Status Pill Badge
	_status_pill = PanelContainer.new()
	_status_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_pill.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(Color(0.06, 0.08, 0.08, 0.95), SteampunkTheme.COL_TEAL, Color(0, 0, 0, 0), 10, 4))
	head.add_child(_status_pill)

	_status_lbl = Label.new()
	_status_lbl.text = "UNTRAINED"
	_status_lbl.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_status_lbl.add_theme_font_size_override("font_size", 10)
	_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	_status_pill.add_child(_status_lbl)

	# Compute Pips Box
	var cmp_box: PanelContainer = PanelContainer.new()
	cmp_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cmp_box.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(SteampunkTheme.COL_RECESSED, SteampunkTheme.COL_BRASS_DIM, Color(0, 0, 0, 0), 8, 4))
	head.add_child(cmp_box)

	var cmp_h: HBoxContainer = HBoxContainer.new()
	cmp_h.add_theme_constant_override("separation", 6)
	cmp_box.add_child(cmp_h)

	var cmp_t: Label = Label.new()
	cmp_t.text = "CMP"
	cmp_t.add_theme_font_override("font", SteampunkTheme.get_display_font())
	cmp_t.add_theme_font_size_override("font_size", 8)
	cmp_t.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	cmp_h.add_child(cmp_t)

	_compute_pips = _ComputePipsBar.new()
	cmp_h.add_child(_compute_pips)

	_compute_lbl = Label.new()
	_compute_lbl.text = "6/6"
	_compute_lbl.add_theme_font_override("font", SteampunkTheme.get_mono_font())
	_compute_lbl.add_theme_font_size_override("font_size", 20)
	_compute_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL_BRIGHT)
	cmp_h.add_child(_compute_lbl)

	_close_btn = Button.new()
	_close_btn.text = "X ESC"
	_close_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_close_btn.add_theme_font_size_override("font_size", 10)
	_close_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.18, 0.09, 0.09, 0.96), SteampunkTheme.COL_RUST, 2, 10, 8))
	_close_btn.pressed.connect(_on_close_pressed)
	head.add_child(_close_btn)

	# Thin brass divider line
	var div_top: ColorRect = ColorRect.new()
	div_top.custom_minimum_size = Vector2(0.0, 2.0)
	div_top.color = Color(0.84, 0.67, 0.18, 0.36)
	root_v.add_child(div_top)

	# === BODY SPLIT: LEFT (CRT Oscilloscope) | RIGHT (Neural Telemetry Deck) ===
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(body)

	# --- LEFT COLUMN ---
	var left_v: VBoxContainer = VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	body.add_child(left_v)

	# Recessed CRT Monitor Bezel
	var crt_frame: PanelContainer = PanelContainer.new()
	crt_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	crt_frame.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(Color(0.055, 0.048, 0.042, 0.98), SteampunkTheme.COL_BRASS_DIM, 8))
	left_v.add_child(crt_frame)

	var crt_v: VBoxContainer = VBoxContainer.new()
	crt_v.add_theme_constant_override("separation", 6)
	crt_frame.add_child(crt_v)

	var scope_bar: HBoxContainer = HBoxContainer.new()
	crt_v.add_child(scope_bar)

	_scope_hdr_lbl = Label.new()
	_scope_hdr_lbl.text = "* SCOPE // BOUNDARY"
	_scope_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scope_hdr_lbl.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_scope_hdr_lbl.add_theme_font_size_override("font_size", 9)
	_scope_hdr_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	scope_bar.add_child(_scope_hdr_lbl)

	_mem_lbl = Label.new()
	_mem_lbl.text = "MEM 0%"
	_mem_lbl.add_theme_font_override("font", SteampunkTheme.get_mono_font())
	_mem_lbl.add_theme_font_size_override("font_size", 18)
	_mem_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS_BRIGHT)
	scope_bar.add_child(_mem_lbl)

	_plot = ScatterPlotView.new()
	_plot.custom_minimum_size = Vector2(440, 320)
	_plot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	crt_v.add_child(_plot)

	_legend_lbl = Label.new()
	_legend_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend_lbl.add_theme_font_size_override("font_size", 12)
	_legend_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	left_v.add_child(_legend_lbl)

	# Switch row (Model / Opt / View)
	var switch_row: HBoxContainer = HBoxContainer.new()
	switch_row.add_theme_constant_override("separation", 8)
	left_v.add_child(switch_row)

	_model_btn = Button.new()
	_model_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_model_btn.add_theme_font_size_override("font_size", 14)
	_model_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.14, 0.11, 0.08, 0.98), SteampunkTheme.COL_BRASS, 2, 10, 7))
	_model_btn.pressed.connect(_on_toggle_model)
	switch_row.add_child(_model_btn)

	_opt_btn = Button.new()
	_opt_btn.add_theme_font_size_override("font_size", 14)
	_opt_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.08, 0.14, 0.13, 0.98), SteampunkTheme.COL_TEAL, 2, 10, 7))
	_opt_btn.pressed.connect(_on_toggle_optimizer)
	switch_row.add_child(_opt_btn)

	_mode_btn = Button.new()
	_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_btn.add_theme_font_size_override("font_size", 14)
	_mode_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.13, 0.09, 0.16, 0.98), SteampunkTheme.COL_VIOLET, 2, 10, 7))
	_mode_btn.pressed.connect(_on_toggle_view_mode)
	switch_row.add_child(_mode_btn)

	# Dataset & Model Fit Diagnostic Card
	_fit_card = PanelContainer.new()
	_fit_card.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(SteampunkTheme.COL_RECESSED, SteampunkTheme.COL_TEAL, SteampunkTheme.COL_TEAL, 10, 7))
	left_v.add_child(_fit_card)

	var fit_v: VBoxContainer = VBoxContainer.new()
	fit_v.add_theme_constant_override("separation", 2)
	_fit_card.add_child(fit_v)

	_fit_badge_lbl = Label.new()
	_fit_badge_lbl.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_fit_badge_lbl.add_theme_font_size_override("font_size", 9)
	_fit_badge_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	fit_v.add_child(_fit_badge_lbl)

	_fit_hint_lbl = Label.new()
	_fit_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fit_hint_lbl.add_theme_font_size_override("font_size", 12)
	_fit_hint_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	fit_v.add_child(_fit_hint_lbl)

	# --- RIGHT COLUMN (Neural Telemetry & Controls) ---
	var right_v: VBoxContainer = VBoxContainer.new()
	right_v.custom_minimum_size = Vector2(490, 0)
	right_v.add_theme_constant_override("separation", 9)
	body.add_child(right_v)

	# KPI Cards Row: TRAIN | VAL | TEST | GAP
	var kpi_row: HBoxContainer = HBoxContainer.new()
	kpi_row.add_theme_constant_override("separation", 8)
	right_v.add_child(kpi_row)

	var t_pair: Array = _make_kpi_card("TRAIN", SteampunkTheme.COL_TEAL)
	kpi_row.add_child(t_pair[0] as PanelContainer)
	_kpi_train_val = t_pair[1] as Label

	var v_pair: Array = _make_kpi_card("VAL", SteampunkTheme.COL_BRASS_BRIGHT)
	kpi_row.add_child(v_pair[0] as PanelContainer)
	_kpi_val_val = v_pair[1] as Label

	var te_pair: Array = _make_kpi_card("TEST", SteampunkTheme.COL_TEAL_BRIGHT)
	kpi_row.add_child(te_pair[0] as PanelContainer)
	_kpi_test_val = te_pair[1] as Label

	var g_pair: Array = _make_kpi_card("GAP", SteampunkTheme.COL_BRASS)
	_kpi_gap_card = g_pair[0] as PanelContainer
	kpi_row.add_child(_kpi_gap_card)
	_kpi_gap_val = g_pair[1] as Label

	# Visual Train vs Val Generalization Bar
	var bar_card: PanelContainer = PanelContainer.new()
	bar_card.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(SteampunkTheme.COL_RECESSED, SteampunkTheme.COL_BRASS_DIM, Color(0, 0, 0, 0), 10, 6))
	right_v.add_child(bar_card)

	var bar_v: VBoxContainer = VBoxContainer.new()
	bar_v.add_theme_constant_override("separation", 4)
	bar_card.add_child(bar_v)

	var bar_hdr: HBoxContainer = HBoxContainer.new()
	bar_v.add_child(bar_hdr)
	var bh_l: Label = Label.new()
	bh_l.text = "GENERALIZATION BAR  (TOP: TRAIN  |  BOT: VAL)"
	bh_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh_l.add_theme_font_size_override("font_size", 11)
	bh_l.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	bar_hdr.add_child(bh_l)
	var bh_r: Label = Label.new()
	bh_r.text = "70% MARK"
	bh_r.add_theme_font_size_override("font_size", 11)
	bh_r.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	bar_hdr.add_child(bh_r)

	_gap_bar = _GenGapBar.new()
	bar_v.add_child(_gap_bar)

	# Secondary Telemetry Strip: EPOCHS | LOG-LOSS | ROC-AUC | P/R/F1
	var sec_row: HBoxContainer = HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 8)
	right_v.add_child(sec_row)

	var ep_pair: Array = _make_mini_stat("EPOCHS")
	sec_row.add_child(ep_pair[0] as PanelContainer)
	_sec_epochs_val = ep_pair[1] as Label

	var ll_pair: Array = _make_mini_stat("LOG-LOSS")
	sec_row.add_child(ll_pair[0] as PanelContainer)
	_sec_loss_val = ll_pair[1] as Label

	var au_pair: Array = _make_mini_stat("ROC-AUC")
	sec_row.add_child(au_pair[0] as PanelContainer)
	_sec_auc_val = au_pair[1] as Label

	var prf_pair: Array = _make_mini_stat("P / R / F1")
	(prf_pair[0] as PanelContainer).size_flags_stretch_ratio = 1.45
	sec_row.add_child(prf_pair[0] as PanelContainer)
	_sec_prf_lbl = prf_pair[1] as Label

	# Hyperparameter Brass Tuning Panel
	var tune_card: PanelContainer = PanelContainer.new()
	tune_card.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(Color(0.068, 0.055, 0.045, 0.96), SteampunkTheme.COL_BRASS_DIM, Color(0, 0, 0, 0), 12, 9))
	right_v.add_child(tune_card)

	var tune_v: VBoxContainer = VBoxContainer.new()
	tune_v.add_theme_constant_override("separation", 6)
	tune_card.add_child(tune_v)

	var tune_hdr: Label = Label.new()
	tune_hdr.text = ">> HYPERPARAMETERS"
	tune_hdr.add_theme_font_override("font", SteampunkTheme.get_display_font())
	tune_hdr.add_theme_font_size_override("font_size", 9)
	tune_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	tune_v.add_child(tune_hdr)

	# LR Slider
	var lr_head: HBoxContainer = HBoxContainer.new()
	tune_v.add_child(lr_head)
	var lr_t: Label = Label.new()
	lr_t.text = "LEARNING RATE"
	lr_t.add_theme_font_override("font", SteampunkTheme.get_pixel_bold_font())
	lr_t.add_theme_font_size_override("font_size", 14)
	lr_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lr_head.add_child(lr_t)
	_lr_val_lbl = Label.new()
	_lr_val_lbl.add_theme_font_override("font", SteampunkTheme.get_mono_font())
	_lr_val_lbl.add_theme_font_size_override("font_size", 21)
	_lr_val_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL_BRIGHT)
	lr_head.add_child(_lr_val_lbl)

	_lr_slider = HSlider.new()
	_lr_slider.min_value = 0.2
	_lr_slider.max_value = 2.4
	_lr_slider.step = 0.1
	_lr_slider.value_changed.connect(_on_lr_changed)
	tune_v.add_child(_lr_slider)

	# Regularization Slider
	var reg_head: HBoxContainer = HBoxContainer.new()
	tune_v.add_child(reg_head)
	var reg_t: Label = Label.new()
	reg_t.text = "REGULARIZATION (L2)"
	reg_t.add_theme_font_override("font", SteampunkTheme.get_pixel_bold_font())
	reg_t.add_theme_font_size_override("font_size", 14)
	reg_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reg_head.add_child(reg_t)
	_reg_val_lbl = Label.new()
	_reg_val_lbl.add_theme_font_override("font", SteampunkTheme.get_mono_font())
	_reg_val_lbl.add_theme_font_size_override("font_size", 21)
	_reg_val_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS_BRIGHT)
	reg_head.add_child(_reg_val_lbl)

	_reg_slider = HSlider.new()
	_reg_slider.min_value = 0.0
	_reg_slider.max_value = 0.85
	_reg_slider.step = 0.05
	_reg_slider.value_changed.connect(_on_reg_changed)
	tune_v.add_child(_reg_slider)

	# Primary Action Row
	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	right_v.add_child(act_row)

	_train_btn = Button.new()
	_train_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_train_btn.custom_minimum_size = Vector2(0.0, 42.0)
	_train_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_train_btn.add_theme_font_size_override("font_size", 10)
	_train_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.09, 0.25, 0.22, 0.98), SteampunkTheme.COL_TEAL_BRIGHT, 2, 12, 8))
	_train_btn.add_theme_stylebox_override("hover", SteampunkTheme.make_button_style(Color(0.14, 0.36, 0.31, 1.0), SteampunkTheme.COL_BRASS_BRIGHT, 2, 12, 8))
	_train_btn.add_theme_stylebox_override("focus", SteampunkTheme.make_button_style(Color(0.12, 0.31, 0.27, 1.0), SteampunkTheme.COL_BRASS_BRIGHT, 2, 12, 8))
	_train_btn.add_theme_stylebox_override("pressed", SteampunkTheme.make_button_style(Color(0.06, 0.18, 0.16, 1.0), SteampunkTheme.COL_TEAL_BRIGHT, 2, 12, 8))
	_train_btn.add_theme_color_override("font_color", Color(0.95, 1.0, 0.97))
	_train_btn.add_theme_color_override("font_focus_color", SteampunkTheme.COL_BRASS_BRIGHT)
	_train_btn.pressed.connect(_on_train_pressed)
	act_row.add_child(_train_btn)

	_reset_btn = Button.new()
	_reset_btn.text = "RESET"
	_reset_btn.custom_minimum_size = Vector2(96.0, 42.0)
	_reset_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_reset_btn.add_theme_font_size_override("font_size", 10)
	_reset_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.18, 0.09, 0.09, 0.96), SteampunkTheme.COL_RUST, 2, 10, 8))
	_reset_btn.add_theme_stylebox_override("hover", SteampunkTheme.make_button_style(Color(0.28, 0.12, 0.12, 1.0), Color(1.0, 0.45, 0.42), 2, 10, 8))
	_reset_btn.add_theme_stylebox_override("focus", SteampunkTheme.make_button_style(Color(0.24, 0.11, 0.11, 1.0), SteampunkTheme.COL_BRASS_BRIGHT, 2, 10, 8))
	_reset_btn.pressed.connect(func() -> void:
		GameState.reset_robot_epochs()
		refresh()
	)
	act_row.add_child(_reset_btn)

	_analyze_btn = Button.new()
	_analyze_btn.text = "ANALYZE TARGET (1 CMP)"
	_analyze_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_analyze_btn.add_theme_font_size_override("font_size", 9)
	_analyze_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.16, 0.13, 0.07, 0.98), SteampunkTheme.COL_BRASS_BRIGHT, 2, 10, 8))
	_analyze_btn.pressed.connect(func() -> void: analyze_requested.emit())
	right_v.add_child(_analyze_btn)

	# Active Syntax Deck
	var syn_card: PanelContainer = PanelContainer.new()
	syn_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	syn_card.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(SteampunkTheme.COL_RECESSED, SteampunkTheme.COL_BRASS_DIM, Color(0, 0, 0, 0), 10, 7))
	right_v.add_child(syn_card)

	var syn_v: VBoxContainer = VBoxContainer.new()
	syn_v.add_theme_constant_override("separation", 5)
	syn_card.add_child(syn_v)

	var syn_hdr: Label = Label.new()
	syn_hdr.text = ">> ACTIVE SYNTAX  (1 CMP)"
	syn_hdr.add_theme_font_override("font", SteampunkTheme.get_display_font())
	syn_hdr.add_theme_font_size_override("font_size", 9)
	syn_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	syn_v.add_child(syn_hdr)

	_syntax_box = HFlowContainer.new()
	_syntax_box.add_theme_constant_override("h_separation", 6)
	_syntax_box.add_theme_constant_override("v_separation", 6)
	syn_v.add_child(_syntax_box)

	# Field Supplies Deck
	var item_card: PanelContainer = PanelContainer.new()
	item_card.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(SteampunkTheme.COL_RECESSED, SteampunkTheme.COL_BRASS_DIM, Color(0, 0, 0, 0), 10, 7))
	right_v.add_child(item_card)

	var item_v: VBoxContainer = VBoxContainer.new()
	item_v.add_theme_constant_override("separation", 5)
	item_card.add_child(item_v)

	var item_hdr: Label = Label.new()
	item_hdr.text = ">> FIELD SUPPLIES"
	item_hdr.add_theme_font_override("font", SteampunkTheme.get_display_font())
	item_hdr.add_theme_font_size_override("font_size", 9)
	item_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	item_v.add_child(item_hdr)

	_item_box = HFlowContainer.new()
	_item_box.add_theme_constant_override("h_separation", 6)
	_item_box.add_theme_constant_override("v_separation", 6)
	item_v.add_child(_item_box)

	if GameState:
		GameState.state_changed.connect(func() -> void:
			if visible:
				refresh()
		)
	if PlatformGraphics:
		PlatformGraphics.mobile_mode_changed.connect(func(_m: bool) -> void:
			_apply_touch_sizing()
			_fit_to_viewport()
		)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_fit_to_viewport)
	_apply_touch_sizing()
	_fit_to_viewport()


func _make_kpi_card(title: String, accent: Color) -> Array:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(SteampunkTheme.COL_RECESSED, accent, accent, 8, 6))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)

	var t: Label = Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", SteampunkTheme.get_display_font())
	t.add_theme_font_size_override("font_size", 8)
	t.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	v.add_child(t)

	var val: Label = Label.new()
	val.text = "0%"
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_override("font", SteampunkTheme.get_mono_font())
	val.add_theme_font_size_override("font_size", 34)
	val.add_theme_color_override("font_color", accent)
	v.add_child(val)
	return [card, val]


func _make_mini_stat(title: String) -> Array:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(Color(0.055, 0.045, 0.038, 0.96), SteampunkTheme.COL_BRASS_DIM, Color(0, 0, 0, 0), 6, 4))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	card.add_child(v)

	var t: Label = Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 10)
	t.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	v.add_child(t)

	var val: Label = Label.new()
	val.text = "0"
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_override("font", SteampunkTheme.get_mono_font())
	val.add_theme_font_size_override("font_size", 20)
	val.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT)
	v.add_child(val)
	return [card, val]


func open_workbench(p_dataset_key: String, p_combat_mode: bool) -> void:
	dataset_key = p_dataset_key
	combat_mode = p_combat_mode
	var enemy_def: Dictionary = GameState.db.enemies_by_id.get(dataset_key, {})
	view_mode = "clusters" if str(enemy_def.get("datasetKind", "binary")) == "clusters" else "supervised"
	visible = true
	_fit_to_viewport()
	refresh()
	_train_btn.grab_focus()


func _fit_to_viewport() -> void:
	if _frame == null or get_viewport() == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 10.0 or vp.y <= 10.0:
		return
	var pad_x: float = 24.0
	var pad_y: float = 24.0
	if DisplayServer.get_name() != "headless":
		var win_sz: Vector2 = Vector2(DisplayServer.window_get_size())
		if win_sz.x > 0.0 and win_sz.y > 0.0:
			var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
			var sx: float = vp.x / win_sz.x
			var sy: float = vp.y / win_sz.y
			pad_x = maxf(pad_x, (win_sz.x - safe.size.x) * sx + 16.0)
			pad_y = maxf(pad_y, (win_sz.y - safe.size.y) * sy + 16.0)
	_frame.custom_minimum_size = Vector2(
		minf(1080.0, maxf(320.0, vp.x - pad_x)),
		minf(628.0, maxf(260.0, vp.y - pad_y))
	)


func close_workbench() -> void:
	visible = false
	closed.emit()


func refresh() -> void:
	if not GameState:
		return
	var robot: Dictionary = GameState.robot
	var cortex: Dictionary = robot.get("cortex", {})
	var cfg: Dictionary = cortex.get("config", {})
	var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(robot.get("equipped_syntax", []), GameState.db.syntax_by_id)
	var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, GameState.seed_val, mods)

	var model_type: String = str(cfg.get("model_type", "prototype"))
	var opt_mode: String = str(cfg.get("optimizer_mode", "sgd"))
	var unlocked_models: Array[String] = GameState.get_unlocked_models()
	var unlocked_opts: Array[String] = GameState.get_unlocked_optimizers()
	var rec: Dictionary = CortexTrainer.get_recommended_model(dataset_key)
	var rec_models: Array = rec.get("recommended", []) as Array

	var status_raw: String = str(cortex.get("status", "untrained")).to_lower()
	var status_str: String = status_raw.to_upper()
	var status_col: Color = SteampunkTheme.COL_TEAL
	match status_raw:
		"overfit":
			status_col = SteampunkTheme.COL_RUST
		"underfit":
			status_col = Color(0.38, 0.68, 0.96)
		"balanced":
			status_col = SteampunkTheme.COL_TEAL_BRIGHT
		_:
			status_col = Color(0.68, 0.70, 0.72)

	_title_lbl.text = "SLOW-MO CORTEX // 0.1X" if combat_mode else "WORKBENCH // SANDBOX"
	_subtitle_lbl.text = "HINEL-0 NEURAL DIAGNOSTIC DECK  |  TARGET: %s" % dataset_key.to_upper()
	_status_led.set_status(status_raw)
	_status_lbl.text = status_str
	_status_lbl.add_theme_color_override("font_color", status_col)
	_status_pill.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(Color(0.05, 0.045, 0.04, 0.96), status_col, Color(0, 0, 0, 0), 10, 5))

	var cur_cmp: int = int(robot.get("compute", 0))
	var max_cmp: int = int((robot.get("frame", {}) as Dictionary).get("max_compute", 6))
	_compute_pips.set_values(cur_cmp, max_cmp)
	_compute_lbl.text = "%d/%d" % [cur_cmp, max_cmp]

	_scope_hdr_lbl.text = "* SCOPE // K-MEANS" if view_mode == "clusters" else "* SCOPE // BOUNDARY"
	_mem_lbl.text = "MEM %d%%" % int(roundf(float(eval_res["memorization"]) * 100.0))

	_model_btn.text = "MODEL (%d): %s" % [unlocked_models.size(), CortexTrainer.get_model_label(model_type)]
	_opt_btn.text = "OPT: %s" % CortexTrainer.get_optimizer_label(opt_mode)
	_opt_btn.visible = (model_type == "logistic" or model_type == "mini_mlp") and unlocked_opts.size() > 1
	_mode_btn.text = "VIEW: %s" % ("K-MEANS" if view_mode == "clusters" else "BOUNDARY")

	var fit_ok: bool = rec_models.has(model_type)
	var fit_col: Color = SteampunkTheme.COL_TEAL if fit_ok else SteampunkTheme.COL_BRASS
	_fit_card.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(SteampunkTheme.COL_RECESSED, fit_col, fit_col, 10, 7))
	_fit_badge_lbl.text = "%s  |  %s" % [str(rec.get("pattern_label", "Linear")).to_upper(), "GOOD MODEL FIT" if fit_ok else "TRY HIGHER MODEL"]
	_fit_badge_lbl.add_theme_color_override("font_color", fit_col)
	_fit_hint_lbl.text = str(rec.get("hint", ""))

	_train_btn.text = "TRAIN +8 EP (%d CMP)" % CombatMath.TRAIN_COMPUTE_COST if combat_mode else "TRAIN +8 EPOCHS (FREE)"
	_analyze_btn.visible = combat_mode

	_syncing_sliders = true
	_lr_slider.value = float(cfg.get("learning_rate", 1.4))
	_reg_slider.value = float(cfg.get("regularization", 0.1))
	_syncing_sliders = false
	_lr_val_lbl.text = "%.2f  (%+.2f)" % [_lr_slider.value, float(mods["learning_rate_bonus"])]
	_reg_val_lbl.text = "%.2f  (%+.2f)" % [_reg_slider.value, float(mods["regularization_bonus"])]

	var m: Dictionary = cortex.get("metrics", {})
	var ep: int = int(cortex.get("epochs_trained", 0))
	if view_mode == "clusters":
		var cds: Dictionary = CortexDataset.generate_clusters(GameState.seed_val, dataset_key, 90, 3)
		var km: KMeansClusterer = KMeansClusterer.new()
		var km_res: Dictionary = km.fit(cds["samples"], 3, maxi(2, mini(20, ep + 4)), GameState.seed_val)
		_plot.update_clusters(cds, km_res)
		_legend_lbl.text = "Unsupervised K-Means (k=3)  |  Crosshairs = centroids  |  Inertia: %.2f" % float(km_res["inertia"])
	else:
		_plot.update_supervised(eval_res["dataset"], eval_res["classifier"], float(eval_res["memorization"]))
		_legend_lbl.text = "Dot = Train (Red ring = Noise)  |  Diamond = Val  |  Triangle = Sealed Test"

	var t_acc: float = float(m.get("train_accuracy", 0.0))
	var v_acc: float = float(m.get("validation_accuracy", 0.0))
	var te_acc: float = float(m.get("test_accuracy", v_acc))
	var gap: float = float(m.get("generalization_gap", 0.0))
	var gap_pct: int = int(roundf(gap * 100.0))

	_kpi_train_val.text = "%d%%" % int(roundf(t_acc * 100.0))
	_kpi_val_val.text = "%d%%" % int(roundf(v_acc * 100.0))
	_kpi_test_val.text = "%d%%" % int(roundf(te_acc * 100.0))
	_kpi_gap_val.text = "%d%%" % gap_pct

	var gap_col: Color = SteampunkTheme.COL_TEAL if gap_pct < 5 else (SteampunkTheme.COL_AMBER if gap_pct < 10 else SteampunkTheme.COL_RUST)
	_kpi_gap_val.add_theme_color_override("font_color", gap_col)
	_kpi_gap_card.add_theme_stylebox_override("panel", SteampunkTheme.make_card_style(SteampunkTheme.COL_RECESSED, gap_col, gap_col, 8, 6))
	_gap_bar.set_metrics(t_acc, v_acc, status_raw)

	var es_tag: String = "!" if bool(cortex.get("early_stopped", false)) else ""
	_sec_epochs_val.text = "%d%s" % [ep, es_tag]
	_sec_loss_val.text = "%.2f" % float(m.get("log_loss", 0.69))
	_sec_auc_val.text = "%.2f" % float(m.get("roc_auc", 0.50))
	_sec_prf_lbl.text = "%d/%d/%d" % [
		int(roundf(float(m.get("precision", 0.0)) * 100.0)),
		int(roundf(float(m.get("recall", 0.0)) * 100.0)),
		int(roundf(float(m.get("f1", 0.0)) * 100.0)),
	]

	# Rebuild active syntax chips
	for c: Node in _syntax_box.get_children():
		c.queue_free()
	var unlocked_syn: Array = robot.get("unlocked_syntax", [])
	if unlocked_syn.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "No syntax unlocked. Defeat bosses or research with Insight."
		empty_l.add_theme_font_size_override("font_size", 12)
		empty_l.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
		_syntax_box.add_child(empty_l)
	else:
		for sid_var: Variant in unlocked_syn:
			var sid: String = str(sid_var)
			var sdef: Dictionary = GameState.db.syntax_by_id.get(sid, {})
			var btn: Button = Button.new()
			btn.text = str(sdef.get("name", sid))
			btn.tooltip_text = str(sdef.get("description", ""))
			btn.add_theme_font_size_override("font_size", 13)
			btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.08, 0.14, 0.14, 0.96), SteampunkTheme.COL_TEAL, 2, 10, 6))
			if PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode():
				btn.custom_minimum_size = Vector2(48.0, 48.0)
			btn.pressed.connect(func() -> void:
				GameState.cast_active_syntax(sid, dataset_key)
				refresh()
			)
			_syntax_box.add_child(btn)

	# Rebuild item buttons
	for c: Node in _item_box.get_children():
		c.queue_free()
	var inv: Dictionary = GameState.player.get("inventory", {})
	var any_item: bool = false
	for iid_var: Variant in inv.keys():
		var iid: String = str(iid_var)
		var cnt: int = int(inv[iid])
		if cnt <= 0:
			continue
		any_item = true
		var idef: Dictionary = GameState.db.items_by_id.get(iid, {})
		var ibtn: Button = Button.new()
		ibtn.text = "%s x%d" % [str(idef.get("name", iid)), cnt]
		ibtn.add_theme_font_size_override("font_size", 13)
		ibtn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.16, 0.12, 0.08, 0.96), SteampunkTheme.COL_BRASS, 2, 10, 6))
		if PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode():
			ibtn.custom_minimum_size = Vector2(48.0, 48.0)
		ibtn.pressed.connect(func() -> void:
			GameState.use_item(iid)
			refresh()
		)
		_item_box.add_child(ibtn)
	if not any_item:
		var none_l: Label = Label.new()
		none_l.text = "No supplies in pack."
		none_l.add_theme_font_size_override("font_size", 12)
		none_l.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
		_item_box.add_child(none_l)

	_apply_touch_sizing()


func _apply_touch_sizing() -> void:
	var mobile: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
	var min_h: float = 48.0 if mobile else 0.0
	for ctrl: Control in [_lr_slider, _reg_slider, _reset_btn, _analyze_btn, _model_btn, _opt_btn, _mode_btn, _close_btn]:
		if ctrl != null:
			ctrl.custom_minimum_size.y = min_h
	if _train_btn != null:
		_train_btn.custom_minimum_size.y = 48.0 if mobile else 42.0
	if _reset_btn != null:
		_reset_btn.custom_minimum_size.y = 48.0 if mobile else 42.0


func _on_lr_changed(val: float) -> void:
	if _syncing_sliders:
		return
	GameState.set_cortex_param("learning_rate", val)
	refresh()


func _on_reg_changed(val: float) -> void:
	if _syncing_sliders:
		return
	GameState.set_cortex_param("regularization", val)
	refresh()


func _on_toggle_model() -> void:
	var cfg: Dictionary = GameState.robot.get("cortex", {}).get("config", {})
	var cur: String = str(cfg.get("model_type", "prototype"))
	var unlocked: Array[String] = GameState.get_unlocked_models()
	var idx: int = unlocked.find(cur)
	var next_m: String = unlocked[(idx + 1) % maxi(1, unlocked.size())] if not unlocked.is_empty() else "prototype"
	GameState.set_cortex_param("model_type", next_m)
	refresh()


func _on_toggle_optimizer() -> void:
	var cfg: Dictionary = GameState.robot.get("cortex", {}).get("config", {})
	var cur: String = str(cfg.get("optimizer_mode", "sgd"))
	var unlocked: Array[String] = GameState.get_unlocked_optimizers()
	var idx: int = unlocked.find(cur)
	var next_o: String = unlocked[(idx + 1) % maxi(1, unlocked.size())] if not unlocked.is_empty() else "sgd"
	GameState.set_cortex_param("optimizer_mode", next_o)
	refresh()


func _on_toggle_view_mode() -> void:
	view_mode = "clusters" if view_mode == "supervised" else "supervised"
	refresh()


func _on_train_pressed() -> void:
	GameState.train_robot_cortex(dataset_key, combat_mode)
	refresh()


func _on_close_pressed() -> void:
	close_workbench()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu") or (combat_mode and event.is_action_pressed("slow_mo")):
		get_viewport().set_input_as_handled()
		close_workbench()
