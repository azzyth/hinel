class_name TouchControlsUI
extends CanvasLayer

## Full Android / Mobile Action-RPG Touch HUD (`res://ui/touch_controls.tscn`):
## - Automatically hidden on PC; shown on Android/mobile or when PlatformGraphics.simulate_mobile_mode is ON.
## - Bottom-left: Dynamic floating 8-bit Steampunk Compass Virtual Joystick (multi-touch index tracked).
## - Bottom-right (Exploration): Dash + contextual Interact pill (only inside prop Area3D).
## - Bottom-right (Combat): Ergonomic radial thumb arc with:
##     * Primary STRIKE (92x92, live 3-hit combo step)
##     * DASH (68x68, live Momentum M1-M3 indicator)
##     * PARRY/SHIELD (68x68, tap = Early Stop Parry, hold = Shield Brace)
##     * 0.1x ML Slow-Mo toggle (64x64)
##     * 4 Circular ML Skill Orbs S1-S4 (66x66 each, live color, CMP cost & cooldown)
##     * Page Cycle [PG 1/3] & Threshold Shift [F1/PREC/REC] quick pills
## - Bottom-center: Compact Combo / Cadence / F1 Overdrive badge.

signal skill_slot_clicked(slot_index: int)
signal skill_cycle_clicked
signal threshold_shift_clicked

const STICK_MAX_RADIUS: float = 56.0
const STICK_DEFAULT_ORIGIN: Vector2 = Vector2(114.0, 148.0)

var _root: Control = null
var _stick_zone: Control = null
var _stick_canvas: _SteampunkStickCanvas = null
var _right_cluster: Control = null
var _mobile_combo_panel: SteampunkPanel = null
var _mobile_combo_lbl: Label = null

var _interact_btn: Button = null
var _attack_btn: Button = null
var _dash_btn: Button = null
var _shield_btn: Button = null
var _slowmo_btn: Button = null
var _cycle_btn: Button = null
var _threshold_btn: Button = null
var _skill_btns: Array[Button] = []

var _gameplay_active: bool = false
var _active_prop: InteractableProp = null
var _last_deck_state: Dictionary = {}
var _stick_touch_idx: int = -1
var _stick_mouse_down: bool = false
var _stick_origin: Vector2 = STICK_DEFAULT_ORIGIN
var _stick_vec: Vector2 = Vector2.ZERO


class _SteampunkStickCanvas extends Control:
	var origin: Vector2 = Vector2(114.0, 148.0)
	var vec: Vector2 = Vector2.ZERO
	var max_radius: float = 56.0
	var active_touch: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var outer_r: float = max_radius + 18.0
		var col_bg: Color = Color(0.068, 0.053, 0.044, 0.72 if active_touch else 0.56)
		var col_rim: Color = SteampunkTheme.COL_TEAL_BRIGHT if active_touch else SteampunkTheme.COL_BRASS
		var col_inner: Color = Color(0.32, 0.25, 0.18, 0.80)

		# Outer dark iron compass housing
		draw_circle(origin, outer_r, col_bg)
		draw_arc(origin, outer_r, 0.0, TAU, 32, col_rim, 3.0)
		draw_arc(origin, outer_r - 7.0, 0.0, TAU, 28, col_inner, 1.5)

		# 4 Cardinal brass ticks (N/S/E/W) & center crosshairs
		for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
			var d: Vector2 = Vector2(cos(ang), sin(ang))
			draw_line(origin + d * (outer_r - 14.0), origin + d * (outer_r - 3.0), SteampunkTheme.COL_BRASS_BRIGHT, 2.2)
		draw_line(origin + Vector2(-12.0, 0.0), origin + Vector2(12.0, 0.0), Color(0.247, 0.78, 0.64, 0.28), 1.2)
		draw_line(origin + Vector2(0.0, -12.0), origin + Vector2(0.0, 12.0), Color(0.247, 0.78, 0.64, 0.28), 1.2)

		# 4 Forged rivets at diagonals
		for ang in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
			var rp: Vector2 = origin + Vector2(cos(ang), sin(ang)) * (outer_r - 5.0)
			draw_circle(rp, 2.6, SteampunkTheme.COL_BRASS)

		# Directional glowing teal arc when tilted
		var mag: float = vec.length()
		if mag > 0.12:
			var ang: float = atan2(vec.y, vec.x)
			draw_arc(origin, outer_r - 2.0, ang - 0.55, ang + 0.55, 16, SteampunkTheme.COL_TEAL_BRIGHT, 4.5)
			draw_line(origin, origin + vec * max_radius, Color(0.247, 0.78, 0.64, 0.45), 3.0)

		# Thumb knob
		var knob_pos: Vector2 = origin + vec * max_radius
		var knob_r: float = 28.0
		draw_circle(knob_pos + Vector2(0.0, 2.5), knob_r, Color(0.0, 0.0, 0.0, 0.45))
		draw_circle(knob_pos, knob_r, Color(0.11, 0.30, 0.27, 0.94) if active_touch else Color(0.14, 0.24, 0.22, 0.88))
		draw_arc(knob_pos, knob_r, 0.0, TAU, 24, SteampunkTheme.COL_BRASS_BRIGHT if active_touch else SteampunkTheme.COL_BRASS, 2.8)
		draw_circle(knob_pos, 10.0, SteampunkTheme.COL_TEAL_BRIGHT if active_touch else SteampunkTheme.COL_TEAL)
		draw_circle(knob_pos + Vector2(-3.0, -3.0), 3.2, Color(1.0, 1.0, 1.0, 0.55))


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.name = "TouchRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = SteampunkTheme.build_theme()
	add_child(_root)

	_build_thumbstick()
	_build_action_cluster()
	_build_mobile_combo_pill()

	if PlatformGraphics:
		PlatformGraphics.mobile_mode_changed.connect(func(_m: bool) -> void: _refresh_visibility())
	if GameState:
		GameState.state_changed.connect(_refresh_combat_buttons)
	if TimeController:
		TimeController.slow_mo_changed.connect(_on_slow_mo_changed)
	get_viewport().size_changed.connect(_apply_safe_area_margins)

	_apply_safe_area_margins()
	_refresh_combat_buttons()
	_refresh_visibility()


func set_gameplay_active(active: bool) -> void:
	_gameplay_active = active
	_refresh_visibility()


func set_active_prop(prop: InteractableProp) -> void:
	_active_prop = prop
	if _interact_btn == null:
		return
	if _active_prop != null and is_instance_valid(_active_prop):
		_interact_btn.text = "E · %s" % _active_prop.label
	_refresh_combat_buttons()


func update_combat_deck(state: Dictionary) -> void:
	_last_deck_state = state.duplicate(true)
	_refresh_combat_buttons()


func _refresh_visibility() -> void:
	var mobile_on: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
	var should_show: bool = mobile_on and _gameplay_active
	visible = should_show
	if not should_show:
		_release_stick()
		Input.action_release("shield")
		Input.action_release("attack")
		Input.action_release("dash")
	else:
		_refresh_combat_buttons()


func _refresh_combat_buttons() -> void:
	var in_battle: bool = (GameState != null and GameState.in_battle) or bool(_last_deck_state.get("active", false))

	if _attack_btn != null:
		_attack_btn.visible = in_battle
	if _shield_btn != null:
		_shield_btn.visible = in_battle
	if _slowmo_btn != null:
		_slowmo_btn.visible = in_battle
	if _cycle_btn != null:
		_cycle_btn.visible = in_battle
	if _threshold_btn != null:
		_threshold_btn.visible = in_battle
	if _mobile_combo_panel != null:
		_mobile_combo_panel.visible = in_battle
	if _interact_btn != null:
		_interact_btn.visible = (not in_battle) and (_active_prop != null and is_instance_valid(_active_prop))

	if not in_battle:
		for sb: Button in _skill_btns:
			sb.visible = false
		if _dash_btn != null:
			_dash_btn.text = "DASH"
		return

	# Sync live 3-hit combo step, Momentum, Cadence, Threshold Shift & 4 Skill Orbs
	var combo_step: int = int(_last_deck_state.get("combo_step", 0))
	var combo_count: int = int(_last_deck_state.get("combo_count", 0))
	var f1_od: bool = bool(_last_deck_state.get("f1_overdrive", false))
	var mom: int = int(_last_deck_state.get("momentum_stacks", 0))
	var cfps: float = float(_last_deck_state.get("cadence_fps", 12.0))
	var cad_tag: String = "24FPS 1s" if cfps >= 20.0 else ("12FPS 2s" if cfps >= 11.0 else ("8FPS 3s" if cfps >= 7.5 else "6FPS 4s"))

	if _attack_btn != null:
		var step_tag: String = "BOLT\n[3/3]" if combo_step == 2 else ("SPLIT\n[2/3]" if combo_step == 1 else "STRIKE\n[1/3]")
		_attack_btn.text = step_tag
		var atk_border: Color = SteampunkTheme.COL_TEAL_BRIGHT if f1_od else (SteampunkTheme.COL_BRASS_BRIGHT if combo_step == 2 else Color(0.92, 0.36, 0.30))
		_attack_btn.add_theme_stylebox_override("normal", _make_round_btn_style(Color(0.20, 0.08, 0.08, 0.92), atk_border, 46))

	if _dash_btn != null:
		_dash_btn.text = "DASH\nM%d/3" % mom if mom > 0 else "DASH"

	if _mobile_combo_lbl != null:
		var od_txt: String = " · F1 OVERDRIVE" if f1_od else ""
		_mobile_combo_lbl.text = "COMBO x%d · %s%s" % [combo_count, cad_tag, od_txt]
		_mobile_combo_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL_BRIGHT if f1_od else SteampunkTheme.COL_BRASS_BRIGHT)

	# Threshold Shift button
	if _threshold_btn != null:
		var tmode: String = str(_last_deck_state.get("threshold_mode", "balanced"))
		var tmeta: Dictionary = MlCombatSkills.THRESHOLD_META.get(tmode, MlCombatSkills.THRESHOLD_META["balanced"]) as Dictionary
		var tcol: Color = tmeta.get("color", SteampunkTheme.COL_TEAL) as Color
		_threshold_btn.text = str(tmeta.get("short", "F1"))
		_threshold_btn.add_theme_stylebox_override("normal", _make_round_btn_style(Color(0.07, 0.13, 0.13, 0.92), tcol, 16))
		_threshold_btn.add_theme_color_override("font_color", tcol)

	# Page Cycle button
	if _cycle_btn != null:
		var pg: int = int(_last_deck_state.get("page", 0))
		var tpg: int = int(_last_deck_state.get("total_pages", 1))
		_cycle_btn.text = "PG\n%d/%d" % [pg + 1, tpg]
		_cycle_btn.visible = tpg > 1

	# 4 Circular ML Skill Orbs
	var slots: Array = _last_deck_state.get("slots", []) as Array
	if slots.is_empty() and GameState != null:
		var pd: Dictionary = MlCombatSkills.get_hotbar_page(GameState.robot, 0, GameState.dev_mode_unlocked)
		slots = pd.get("slots", []) as Array
	var cds: Dictionary = _last_deck_state.get("cooldowns", {}) as Dictionary
	var cmp: int = int(_last_deck_state.get("compute", int(GameState.robot.get("compute", 0)) if GameState != null else 0))

	const MOBILE_SKILL_LABELS: Dictionary = {
		"train_val_partition": "SPLIT",
		"feature_forge": "FORGE",
		"kmeans_pulse": "K-MNS",
		"early_stop_stance": "STOP*",
		"impute_guard": "IMPUTE",
		"fit_train_only": "FIT()",
		"gini_split": "GINI",
		"ensemble_vote": "VOTEx3",
		"momentum_step": "MOM",
		"l2_anchor": "L2",
		"backprop_chain": "BKPRP",
		"generalize_grace": "GRACE",
	}

	for i in _skill_btns.size():
		var btn: Button = _skill_btns[i]
		if i >= slots.size():
			btn.visible = false
			continue
		btn.visible = true
		var sdef: Dictionary = slots[i] as Dictionary
		var sid: String = str(sdef.get("id", ""))
		var short_n: String = str(MOBILE_SKILL_LABELS.get(sid, str(sdef.get("short", sid)).substr(0, 6)))
		var cost: int = int(sdef.get("cost", 1))
		var col: Color = sdef.get("color", SteampunkTheme.COL_TEAL) as Color
		var cd_left: float = float(cds.get(sid, 0.0))
		var ready: bool = cd_left <= 0.0 and cmp >= cost

		btn.disabled = not ready
		if cd_left > 0.0:
			btn.text = "%s\n%.1fs" % [short_n, cd_left]
		else:
			btn.text = "%s\n%d CMP" % [short_n, cost]
		var border_col: Color = col if ready else SteampunkTheme.COL_BRASS_DIM
		var bg_col: Color = Color(col.r * 0.18, col.g * 0.18, col.b * 0.18, 0.92) if ready else Color(0.07, 0.06, 0.055, 0.80)
		btn.add_theme_stylebox_override("normal", _make_round_btn_style(bg_col, border_col, 34))
		btn.add_theme_stylebox_override("disabled", _make_round_btn_style(Color(0.06, 0.05, 0.048, 0.72), SteampunkTheme.COL_BRASS_DIM, 34))
		btn.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT if ready else Color(0.55, 0.50, 0.45))


func _on_slow_mo_changed(active: bool) -> void:
	if _slowmo_btn == null:
		return
	_slowmo_btn.text = "0.1x\nON" if active else "0.1x\nML"
	var border: Color = SteampunkTheme.COL_TEAL_BRIGHT if active else SteampunkTheme.COL_BRASS
	var bg: Color = Color(0.08, 0.28, 0.25, 0.94) if active else Color(0.086, 0.067, 0.055, 0.88)
	_slowmo_btn.add_theme_stylebox_override("normal", _make_round_btn_style(bg, border, 32))


func _build_thumbstick() -> void:
	_stick_zone = Control.new()
	_stick_zone.name = "VirtualStickZone"
	_stick_zone.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_stick_zone.offset_left = 16.0
	_stick_zone.offset_right = 310.0
	_stick_zone.offset_top = -270.0
	_stick_zone.offset_bottom = -16.0
	_stick_zone.mouse_filter = Control.MOUSE_FILTER_STOP
	_stick_zone.gui_input.connect(_on_stick_gui_input)
	_root.add_child(_stick_zone)

	_stick_canvas = _SteampunkStickCanvas.new()
	_stick_canvas.origin = STICK_DEFAULT_ORIGIN
	_stick_canvas.max_radius = STICK_MAX_RADIUS
	_stick_zone.add_child(_stick_canvas)
	_stick_origin = STICK_DEFAULT_ORIGIN


func _build_mobile_combo_pill() -> void:
	_mobile_combo_panel = SteampunkPanel.new()
	_mobile_combo_panel.name = "MobileComboPill"
	_mobile_combo_panel.visible = false
	_mobile_combo_panel.content_pad = 7
	_mobile_combo_panel.show_rivets = false
	_mobile_combo_panel.corner_radius = 4
	_mobile_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mobile_combo_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_mobile_combo_panel.offset_left = -160.0
	_mobile_combo_panel.offset_right = 160.0
	_mobile_combo_panel.offset_top = -54.0
	_mobile_combo_panel.offset_bottom = -18.0
	_root.add_child(_mobile_combo_panel)

	_mobile_combo_lbl = Label.new()
	_mobile_combo_lbl.text = "COMBO x0 · 12FPS 2s"
	_mobile_combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mobile_combo_lbl.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_mobile_combo_lbl.add_theme_font_size_override("font_size", 9)
	_mobile_combo_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS_BRIGHT)
	_mobile_combo_panel.add_child(_mobile_combo_lbl)


func _build_action_cluster() -> void:
	_right_cluster = Control.new()
	_right_cluster.name = "RightThumbCluster"
	_right_cluster.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_right_cluster.offset_left = -430.0
	_right_cluster.offset_right = -18.0
	_right_cluster.offset_top = -345.0
	_right_cluster.offset_bottom = -18.0
	_right_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_right_cluster)

	# Contextual Interact pill (Exploration only)
	_interact_btn = _create_touch_button("E · Interact", Vector2(204.0, 62.0), SteampunkTheme.COL_TEAL_BRIGHT, 16, 13)
	_interact_btn.position = Vector2(190.0, 140.0)
	_interact_btn.visible = false
	_interact_btn.pressed.connect(func() -> void:
		if _active_prop != null and is_instance_valid(_active_prop):
			_active_prop.activate()
	)
	_right_cluster.add_child(_interact_btn)

	# === INNER CORE ARC (right thumb home) ===
	# Primary STRIKE (largest 92x92 bottom-right anchor)
	_attack_btn = _create_touch_button("STRIKE\n[1/3]", Vector2(92.0, 92.0), Color(0.92, 0.36, 0.30), 46, 9)
	_attack_btn.position = Vector2(304.0, 218.0)
	_attack_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_attack_btn.button_down.connect(func() -> void:
		var ev: InputEventAction = InputEventAction.new()
		ev.action = "attack"
		ev.pressed = true
		Input.parse_input_event(ev)
	)
	_attack_btn.button_up.connect(func() -> void:
		var ev: InputEventAction = InputEventAction.new()
		ev.action = "attack"
		ev.pressed = false
		Input.parse_input_event(ev)
	)
	_right_cluster.add_child(_attack_btn)

	# DASH (bottom-left of Strike, always visible in exploration & combat)
	_dash_btn = _create_touch_button("DASH", Vector2(70.0, 70.0), SteampunkTheme.COL_BRASS_BRIGHT, 35, 9)
	_dash_btn.position = Vector2(218.0, 240.0)
	_dash_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_dash_btn.button_down.connect(func() -> void: Input.action_press("dash"))
	_dash_btn.button_up.connect(func() -> void: Input.action_release("dash"))
	_right_cluster.add_child(_dash_btn)

	# PARRY / SHIELD (upper-left of Strike: tap = Early Stop Parry, hold = Shield)
	_shield_btn = _create_touch_button("PARRY\nSHIELD", Vector2(70.0, 70.0), SteampunkTheme.COL_TEAL_BRIGHT, 35, 8)
	_shield_btn.position = Vector2(226.0, 152.0)
	_shield_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_shield_btn.button_down.connect(func() -> void: Input.action_press("shield"))
	_shield_btn.button_up.connect(func() -> void: Input.action_release("shield"))
	_right_cluster.add_child(_shield_btn)

	# Tactical Slow-Mo [0.1x ML] Toggle (directly above Strike)
	_slowmo_btn = _create_touch_button("0.1x\nML", Vector2(66.0, 66.0), SteampunkTheme.COL_TEAL, 33, 9)
	_slowmo_btn.position = Vector2(318.0, 128.0)
	_slowmo_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_slowmo_btn.pressed.connect(func() -> void:
		var ev: InputEventAction = InputEventAction.new()
		ev.action = "slow_mo"
		ev.pressed = true
		Input.parse_input_event(ev)
	)
	_right_cluster.add_child(_slowmo_btn)

	# === OUTER ML SKILL ARC (4 Circular 68x68 ML Skill Orbs + Page + Threshold) ===
	var skill_positions: Array[Vector2] = [
		Vector2(132.0, 240.0), # S1 (bottom outer)
		Vector2(138.0, 158.0), # S2 (mid-lower outer)
		Vector2(174.0, 80.0),  # S3 (upper-left outer)
		Vector2(254.0, 48.0),  # S4 (top outer)
	]
	_skill_btns.clear()
	for i in 4:
		var slot_idx: int = i
		var sbtn: Button = _create_touch_button("S%d" % (i + 1), Vector2(68.0, 68.0), SteampunkTheme.COL_TEAL, 34, 8)
		sbtn.position = skill_positions[i]
		sbtn.add_theme_font_override("font", SteampunkTheme.get_display_font())
		sbtn.visible = false
		sbtn.pressed.connect(func() -> void: skill_slot_clicked.emit(slot_idx))
		_right_cluster.add_child(sbtn)
		_skill_btns.append(sbtn)

	# Threshold Shift [F1 / PREC / RECALL] pill (top-right)
	_threshold_btn = _create_touch_button("F1", Vector2(66.0, 50.0), SteampunkTheme.COL_TEAL, 16, 9)
	_threshold_btn.position = Vector2(334.0, 62.0)
	_threshold_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_threshold_btn.visible = false
	_threshold_btn.pressed.connect(func() -> void: threshold_shift_clicked.emit())
	_right_cluster.add_child(_threshold_btn)

	# Skill Page Cycle [PG 1/3] orb (left of S1/S2)
	_cycle_btn = _create_touch_button("PG\n1/3", Vector2(58.0, 58.0), SteampunkTheme.COL_BRASS, 29, 8)
	_cycle_btn.position = Vector2(62.0, 204.0)
	_cycle_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_cycle_btn.visible = false
	_cycle_btn.pressed.connect(func() -> void: skill_cycle_clicked.emit())
	_right_cluster.add_child(_cycle_btn)


func _create_touch_button(lbl: String, min_sz: Vector2, border: Color, radius: int, font_sz: int = 12) -> Button:
	var btn: Button = Button.new()
	btn.text = lbl
	btn.custom_minimum_size = min_sz
	btn.size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_stylebox_override("normal", _make_round_btn_style(Color(0.086, 0.067, 0.055, 0.88), border, radius))
	btn.add_theme_stylebox_override("hover", _make_round_btn_style(Color(0.16, 0.12, 0.09, 0.94), border.lightened(0.18), radius))
	btn.add_theme_stylebox_override("pressed", _make_round_btn_style(Color(0.14, 0.28, 0.25, 0.98), SteampunkTheme.COL_TEAL_BRIGHT, radius))
	return btn


static func _make_round_btn_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.shadow_size = 6
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_offset = Vector2(0.0, 2.0)
	return sb


func _on_stick_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _stick_touch_idx == -1:
			_stick_touch_idx = st.index
			_anchor_stick(st.position)
			_update_stick_pos(st.position)
		elif not st.pressed and st.index == _stick_touch_idx:
			_release_stick()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _stick_touch_idx:
			_update_stick_pos(sd.position)
	elif event is InputEventMouseButton and PlatformGraphics != null and PlatformGraphics.simulate_mobile_mode:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_stick_mouse_down = true
				_anchor_stick(mb.position)
				_update_stick_pos(mb.position)
			else:
				_stick_mouse_down = false
				_release_stick()
	elif event is InputEventMouseMotion and _stick_mouse_down:
		_update_stick_pos((event as InputEventMouseMotion).position)


func _anchor_stick(local_pos: Vector2) -> void:
	# Floating dynamic anchor clamped cleanly inside the stick zone so thumb never clips edges
	var pad: float = STICK_MAX_RADIUS + 20.0
	var sz: Vector2 = _stick_zone.size if _stick_zone != null else Vector2(294.0, 254.0)
	_stick_origin = Vector2(
		clampf(local_pos.x, pad, maxf(pad, sz.x - pad)),
		clampf(local_pos.y, pad, maxf(pad, sz.y - pad))
	)
	if _stick_canvas != null:
		_stick_canvas.origin = _stick_origin
		_stick_canvas.active_touch = true
		_stick_canvas.queue_redraw()


func _update_stick_pos(local_pos: Vector2) -> void:
	var delta: Vector2 = local_pos - _stick_origin
	var clamped: Vector2 = delta.limit_length(STICK_MAX_RADIUS)
	_stick_vec = clamped / STICK_MAX_RADIUS
	if _stick_canvas != null:
		_stick_canvas.vec = _stick_vec
		_stick_canvas.active_touch = true
		_stick_canvas.queue_redraw()
	_apply_stick_actions(_stick_vec)


func _release_stick() -> void:
	_stick_touch_idx = -1
	_stick_mouse_down = false
	_stick_vec = Vector2.ZERO
	_stick_origin = STICK_DEFAULT_ORIGIN
	if _stick_canvas != null:
		_stick_canvas.origin = STICK_DEFAULT_ORIGIN
		_stick_canvas.vec = Vector2.ZERO
		_stick_canvas.active_touch = false
		_stick_canvas.queue_redraw()
	_apply_stick_actions(Vector2.ZERO)


func _apply_stick_actions(v: Vector2) -> void:
	var deadzone: float = 0.14
	if v.x < -deadzone:
		Input.action_press("move_left", clampf(-v.x, 0.0, 1.0))
	else:
		Input.action_release("move_left")
	if v.x > deadzone:
		Input.action_press("move_right", clampf(v.x, 0.0, 1.0))
	else:
		Input.action_release("move_right")
	if v.y < -deadzone:
		Input.action_press("move_up", clampf(-v.y, 0.0, 1.0))
	else:
		Input.action_release("move_up")
	if v.y > deadzone:
		Input.action_press("move_down", clampf(v.y, 0.0, 1.0))
	else:
		Input.action_release("move_down")


func _apply_safe_area_margins() -> void:
	var inset: Vector4 = _compute_safe_insets()
	if _stick_zone != null:
		_stick_zone.offset_left = 16.0 + inset.x
		_stick_zone.offset_right = 310.0 + inset.x
		_stick_zone.offset_bottom = -16.0 - inset.w
		_stick_zone.offset_top = -270.0 - inset.w
	if _right_cluster != null:
		_right_cluster.offset_right = -16.0 - inset.z
		_right_cluster.offset_left = -428.0 - inset.z
		_right_cluster.offset_bottom = -16.0 - inset.w
		_right_cluster.offset_top = -343.0 - inset.w
	if _mobile_combo_panel != null:
		_mobile_combo_panel.offset_bottom = -16.0 - inset.w
		_mobile_combo_panel.offset_top = -52.0 - inset.w


static func _compute_safe_insets() -> Vector4:
	if DisplayServer.get_name() == "headless":
		return Vector4.ZERO
	var win_size: Vector2 = Vector2(DisplayServer.window_get_size())
	if win_size.x <= 0.0 or win_size.y <= 0.0:
		return Vector4.ZERO
	var win_rect: Rect2 = Rect2(Vector2(DisplayServer.window_get_position()), win_size)
	var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	var inner: Rect2 = safe.intersection(win_rect)
	if not inner.has_area():
		return Vector4.ZERO
	var left: float = maxf(0.0, inner.position.x - win_rect.position.x)
	var top: float = maxf(0.0, inner.position.y - win_rect.position.y)
	var right: float = maxf(0.0, win_rect.end.x - inner.end.x)
	var bottom: float = maxf(0.0, win_rect.end.y - inner.end.y)
	return Vector4(left, top, right, bottom)
