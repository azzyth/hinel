class_name CortexWorkbenchUI
extends Control

## Interactive ML Workbench & Tactical Slow-Mo Cortex Deck.
## Lets the player inspect live decision boundaries/clusters, adjust LR & Regularization,
## switch models (Prototype vs Logistic), train epochs, analyze targets, and cast active syntax.

signal closed
signal analyze_requested

var combat_mode: bool = false
var dataset_key: String = "training-sim"
var view_mode: String = "supervised" # "supervised" | "clusters"

var _title_lbl: Label = null
var _status_lbl: Label = null
var _plot: ScatterPlotView = null
var _legend_lbl: Label = null
var _metrics_lbl: Label = null
var _lr_slider: HSlider = null
var _lr_val_lbl: Label = null
var _reg_slider: HSlider = null
var _reg_val_lbl: Label = null
var _model_btn: Button = null
var _opt_btn: Button = null
var _mode_btn: Button = null
var _fit_badge_lbl: Label = null
var _train_btn: Button = null
var _reset_btn: Button = null
var _analyze_btn: Button = null
var _syntax_box: VBoxContainer = null
var _item_box: HBoxContainer = null
var _close_btn: Button = null
var _syncing_sliders: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()
	visible = false

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.07, 0.68)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var frame: PanelContainer = PanelContainer.new()
	frame.custom_minimum_size = Vector2(900, 560)
	frame.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_IRON, SteampunkTheme.COL_TEAL, 16))
	center.add_child(frame)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	frame.add_child(root_v)

	# Header
	var head: HBoxContainer = HBoxContainer.new()
	root_v.add_child(head)
	_title_lbl = Label.new()
	_title_lbl.text = "HINEL-0 CORTEX WORKBENCH"
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title_lbl)

	_status_lbl = Label.new()
	_status_lbl.text = "STATUS: UNTRAINED"
	_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	head.add_child(_status_lbl)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc / Tab]"
	_close_btn.pressed.connect(_on_close_pressed)
	head.add_child(_close_btn)

	# Body split: Left = Live Visualizer, Right = Controls & Active Syntax
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(body)

	var left_v: VBoxContainer = VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	body.add_child(left_v)

	_plot = ScatterPlotView.new()
	_plot.custom_minimum_size = Vector2(400, 340)
	_plot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_child(_plot)

	_legend_lbl = Label.new()
	_legend_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend_lbl.add_theme_font_size_override("font_size", 12)
	_legend_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	left_v.add_child(_legend_lbl)

	var switch_row: HBoxContainer = HBoxContainer.new()
	switch_row.add_theme_constant_override("separation", 8)
	left_v.add_child(switch_row)

	_model_btn = Button.new()
	_model_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_model_btn.pressed.connect(_on_toggle_model)
	switch_row.add_child(_model_btn)

	_opt_btn = Button.new()
	_opt_btn.pressed.connect(_on_toggle_optimizer)
	switch_row.add_child(_opt_btn)

	_mode_btn = Button.new()
	_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_btn.pressed.connect(_on_toggle_view_mode)
	switch_row.add_child(_mode_btn)

	_fit_badge_lbl = Label.new()
	_fit_badge_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fit_badge_lbl.add_theme_font_size_override("font_size", 12)
	_fit_badge_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	left_v.add_child(_fit_badge_lbl)

	# Right panel
	var right_v: VBoxContainer = VBoxContainer.new()
	right_v.custom_minimum_size = Vector2(430, 0)
	right_v.add_theme_constant_override("separation", 8)
	body.add_child(right_v)

	_metrics_lbl = Label.new()
	_metrics_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_v.add_child(_metrics_lbl)

	# LR Slider
	var lr_head: HBoxContainer = HBoxContainer.new()
	right_v.add_child(lr_head)
	var lr_t: Label = Label.new()
	lr_t.text = "Learning Rate"
	lr_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lr_head.add_child(lr_t)
	_lr_val_lbl = Label.new()
	lr_head.add_child(_lr_val_lbl)

	_lr_slider = HSlider.new()
	_lr_slider.min_value = 0.2
	_lr_slider.max_value = 2.4
	_lr_slider.step = 0.1
	_lr_slider.value_changed.connect(_on_lr_changed)
	right_v.add_child(_lr_slider)

	# Regularization Slider
	var reg_head: HBoxContainer = HBoxContainer.new()
	right_v.add_child(reg_head)
	var reg_t: Label = Label.new()
	reg_t.text = "Regularization"
	reg_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reg_head.add_child(reg_t)
	_reg_val_lbl = Label.new()
	reg_head.add_child(_reg_val_lbl)

	_reg_slider = HSlider.new()
	_reg_slider.min_value = 0.0
	_reg_slider.max_value = 0.85
	_reg_slider.step = 0.05
	_reg_slider.value_changed.connect(_on_reg_changed)
	right_v.add_child(_reg_slider)

	# Primary ML actions
	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	right_v.add_child(act_row)

	_train_btn = Button.new()
	_train_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_train_btn.pressed.connect(_on_train_pressed)
	act_row.add_child(_train_btn)

	_reset_btn = Button.new()
	_reset_btn.text = "Reset Weights"
	_reset_btn.pressed.connect(func() -> void:
		GameState.reset_robot_epochs()
		refresh()
	)
	act_row.add_child(_reset_btn)

	_analyze_btn = Button.new()
	_analyze_btn.text = "Analyze Target (1 Compute)"
	_analyze_btn.pressed.connect(func() -> void: analyze_requested.emit())
	right_v.add_child(_analyze_btn)

	# Active Syntax section
	var syn_hdr: Label = Label.new()
	syn_hdr.text = "Active syntax (1 Compute each)"
	syn_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	right_v.add_child(syn_hdr)

	_syntax_box = VBoxContainer.new()
	_syntax_box.add_theme_constant_override("separation", 4)
	right_v.add_child(_syntax_box)

	# Quick Items
	var item_hdr: Label = Label.new()
	item_hdr.text = "Field Supplies"
	item_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	right_v.add_child(item_hdr)

	_item_box = HBoxContainer.new()
	_item_box.add_theme_constant_override("separation", 8)
	right_v.add_child(_item_box)

	if GameState:
		GameState.state_changed.connect(func() -> void:
			if visible:
				refresh()
		)
	if PlatformGraphics:
		PlatformGraphics.mobile_mode_changed.connect(func(_m: bool) -> void: _apply_touch_sizing())
	_apply_touch_sizing()


func open_workbench(p_dataset_key: String, p_combat_mode: bool) -> void:
	dataset_key = p_dataset_key
	combat_mode = p_combat_mode
	var enemy_def: Dictionary = GameState.db.enemies_by_id.get(dataset_key, {})
	view_mode = "clusters" if str(enemy_def.get("datasetKind", "binary")) == "clusters" else "supervised"
	visible = true
	refresh()
	_train_btn.grab_focus()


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

	_title_lbl.text = "Tactical Slow-Mo Cortex (0.1x)" if combat_mode else "Workshop ML Workbench (Sandbox)"
	var status_str: String = str(cortex.get("status", "untrained")).to_upper()
	_status_lbl.text = "STATUS: %s · COMPUTE %d/%d" % [status_str, int(robot.get("compute", 0)), int((robot.get("frame", {}) as Dictionary).get("max_compute", 6))]
	_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_RUST if status_str == "OVERFIT" else SteampunkTheme.COL_TEAL)

	_model_btn.text = "Model (%d): %s" % [unlocked_models.size(), CortexTrainer.get_model_label(model_type)]
	_opt_btn.text = "Opt: %s" % CortexTrainer.get_optimizer_label(opt_mode)
	_opt_btn.visible = (model_type == "logistic" or model_type == "mini_mlp") and unlocked_opts.size() > 1
	_mode_btn.text = "View: %s" % ("K-Means Clustering" if view_mode == "clusters" else "Supervised Boundary")
	var fit_ok: bool = rec_models.has(model_type)
	_fit_badge_lbl.text = "Dataset: %s · %s (%s)" % [
		str(rec.get("pattern_label", "Linear")),
		"GOOD MODEL FIT" if fit_ok else "TRY HIGHER MODEL",
		str(rec.get("hint", "")),
	]
	_fit_badge_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL if fit_ok else SteampunkTheme.COL_BRASS)
	_train_btn.text = "Train +8 Epochs (%d Compute)" % CombatMath.TRAIN_COMPUTE_COST if combat_mode else "Train +8 Epochs (Free)"
	_analyze_btn.visible = combat_mode

	_syncing_sliders = true
	_lr_slider.value = float(cfg.get("learning_rate", 1.4))
	_reg_slider.value = float(cfg.get("regularization", 0.1))
	_syncing_sliders = false
	_lr_val_lbl.text = "%.2f (syntax %+.2f)" % [_lr_slider.value, float(mods["learning_rate_bonus"])]
	_reg_val_lbl.text = "%.2f (syntax %+.2f)" % [_reg_slider.value, float(mods["regularization_bonus"])]

	var m: Dictionary = cortex.get("metrics", {})
	var ep: int = int(cortex.get("epochs_trained", 0))
	if view_mode == "clusters":
		var cds: Dictionary = CortexDataset.generate_clusters(GameState.seed_val, dataset_key, 90, 3)
		var km: KMeansClusterer = KMeansClusterer.new()
		var km_res: Dictionary = km.fit(cds["samples"], 3, maxi(2, mini(20, ep + 4)), GameState.seed_val)
		_plot.update_clusters(cds, km_res)
		_legend_lbl.text = "Unsupervised K-Means (k=3) · Crosshairs = cluster centroids · Inertia = %.2f" % float(km_res["inertia"])
	else:
		_plot.update_supervised(eval_res["dataset"], eval_res["classifier"], float(eval_res["memorization"]))
		_legend_lbl.text = "Circles = Train (red ring = noisy) · Diamonds = Validation · Triangles = Sealed Test"

	_metrics_lbl.text = (
		"Epochs: %d %s\nTrain: %d%%  |  Val: %d%%  |  Test: %d%%  |  Gap: %d%%\nLog-Loss: %.2f  |  ROC-AUC: %.2f  |  P:%d%% R:%d%% F1:%d%%"
		% [
			ep,
			"(EARLY STOPPED)" if bool(cortex.get("early_stopped", false)) else "",
			int(roundf(float(m.get("train_accuracy", 0.0)) * 100.0)),
			int(roundf(float(m.get("validation_accuracy", 0.0)) * 100.0)),
			int(roundf(float(m.get("test_accuracy", float(m.get("validation_accuracy", 0.0)))) * 100.0)),
			int(roundf(float(m.get("generalization_gap", 0.0)) * 100.0)),
			float(m.get("log_loss", 0.69)),
			float(m.get("roc_auc", 0.50)),
			int(roundf(float(m.get("precision", 0.0)) * 100.0)),
			int(roundf(float(m.get("recall", 0.0)) * 100.0)),
			int(roundf(float(m.get("f1", 0.0)) * 100.0)),
		]
	)

	# Rebuild active syntax list
	for c: Node in _syntax_box.get_children():
		c.queue_free()
	var unlocked_syn: Array = robot.get("unlocked_syntax", [])
	if unlocked_syn.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "None unlocked yet. Beat Syntax or Shifter, or research them with Insight."
		empty_l.add_theme_font_size_override("font_size", 13)
		empty_l.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
		_syntax_box.add_child(empty_l)
	else:
		for sid_var: Variant in unlocked_syn:
			var sid: String = str(sid_var)
			var sdef: Dictionary = GameState.db.syntax_by_id.get(sid, {})
			var btn: Button = Button.new()
			btn.text = "Cast %s" % str(sdef.get("name", sid))
			btn.tooltip_text = str(sdef.get("description", ""))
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
	for iid_var: Variant in inv.keys():
		var iid: String = str(iid_var)
		var cnt: int = int(inv[iid])
		if cnt <= 0:
			continue
		var idef: Dictionary = GameState.db.items_by_id.get(iid, {})
		var ibtn: Button = Button.new()
		ibtn.text = "%s x%d" % [str(idef.get("name", iid)), cnt]
		if PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode():
			ibtn.custom_minimum_size = Vector2(48.0, 48.0)
		ibtn.pressed.connect(func() -> void:
			GameState.use_item(iid)
			refresh()
		)
		_item_box.add_child(ibtn)
	_apply_touch_sizing()


func _apply_touch_sizing() -> void:
	var mobile: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
	var min_h: float = 48.0 if mobile else 0.0
	for ctrl: Control in [_lr_slider, _reg_slider, _train_btn, _reset_btn, _analyze_btn, _model_btn, _opt_btn, _mode_btn, _close_btn]:
		if ctrl != null:
			ctrl.custom_minimum_size.y = min_h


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
