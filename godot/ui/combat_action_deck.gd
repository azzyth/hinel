class_name CombatActionDeckUI
extends Control

## 8-bit Steampunk ML Combat Action Deck & Active Skill Wheel HUD.
## Shown during live 3D encounters at bottom-right (clear of HINEL-0 bottom-left plate):
## - Top strip: 3-Hit Combo Counter + Next Combo Finisher + Threshold Shift [R] + Momentum + Cadence FPS badge
## - Bottom row: 4 Active ML Skill Cards [1]-[4] with Compute costs & cooldowns + Page Cycle [Q] button.

signal skill_slot_clicked(slot_index: int)
signal skill_cycle_clicked
signal threshold_shift_clicked

var _deck_panel: SteampunkPanel = null
var _combo_lbl: Label = null
var _momentum_lbl: Label = null
var _cadence_lbl: Label = null
var _threshold_btn: Button = null
var _cycle_btn: Button = null
var _slot_btns: Array[Button] = []
var _slot_sub_lbls: Array[Label] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = SteampunkTheme.build_theme()
	visible = false

	_deck_panel = SteampunkPanel.new()
	_deck_panel.bg_color = Color(0.075, 0.058, 0.048, 0.92)
	_deck_panel.outer_border_color = SteampunkTheme.COL_BRASS
	_deck_panel.inner_border_color = Color(0.247, 0.78, 0.64, 0.40)
	_deck_panel.corner_radius = 4
	_deck_panel.content_pad = 10
	_deck_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_deck_panel.offset_left = -738.0
	_deck_panel.offset_right = -24.0
	_deck_panel.offset_top = -148.0
	_deck_panel.offset_bottom = -20.0
	add_child(_deck_panel)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 7)
	_deck_panel.add_child(root_v)

	# Top telemetry strip: Combo | Momentum | Cadence | Threshold Shift [R] | Page [Q]
	var top_h: HBoxContainer = HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	root_v.add_child(top_h)

	_combo_lbl = Label.new()
	_combo_lbl.text = "COMBO x0  |  NEXT: PROTOTYPE STRIKE"
	_combo_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combo_lbl.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_combo_lbl.add_theme_font_size_override("font_size", 9)
	_combo_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS_BRIGHT)
	top_h.add_child(_combo_lbl)

	_momentum_lbl = Label.new()
	_momentum_lbl.text = "MOM 0/3"
	_momentum_lbl.add_theme_font_override("font", SteampunkTheme.get_mono_font())
	_momentum_lbl.add_theme_font_size_override("font_size", 18)
	_momentum_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_AMBER)
	top_h.add_child(_momentum_lbl)

	_cadence_lbl = Label.new()
	_cadence_lbl.text = "12FPS 2s"
	_cadence_lbl.add_theme_font_override("font", SteampunkTheme.get_mono_font())
	_cadence_lbl.add_theme_font_size_override("font_size", 18)
	_cadence_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	top_h.add_child(_cadence_lbl)

	_threshold_btn = Button.new()
	_threshold_btn.text = "[R] F1"
	_threshold_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_threshold_btn.add_theme_font_size_override("font_size", 8)
	_threshold_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.08, 0.16, 0.15, 0.96), SteampunkTheme.COL_TEAL, 2, 8, 5))
	_threshold_btn.pressed.connect(func() -> void: threshold_shift_clicked.emit())
	top_h.add_child(_threshold_btn)

	_cycle_btn = Button.new()
	_cycle_btn.text = "[Q] 1/1"
	_cycle_btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
	_cycle_btn.add_theme_font_size_override("font_size", 8)
	_cycle_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.14, 0.11, 0.08, 0.96), SteampunkTheme.COL_BRASS, 2, 8, 5))
	_cycle_btn.pressed.connect(func() -> void: skill_cycle_clicked.emit())
	top_h.add_child(_cycle_btn)

	# Bottom row: 4 Active ML Skill Cards [1]-[4]
	var slot_h: HBoxContainer = HBoxContainer.new()
	slot_h.add_theme_constant_override("separation", 8)
	slot_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(slot_h)

	for i in 4:
		var slot_idx: int = i
		var card_v: VBoxContainer = VBoxContainer.new()
		card_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_v.add_theme_constant_override("separation", 2)
		slot_h.add_child(card_v)

		var btn: Button = Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 44.0)
		btn.add_theme_font_override("font", SteampunkTheme.get_display_font())
		btn.add_theme_font_size_override("font_size", 9)
		btn.pressed.connect(func() -> void: skill_slot_clicked.emit(slot_idx))
		card_v.add_child(btn)
		_slot_btns.append(btn)

		var sub: Label = Label.new()
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 11)
		sub.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
		card_v.add_child(sub)
		_slot_sub_lbls.append(sub)

	if PlatformGraphics != null:
		PlatformGraphics.mobile_mode_changed.connect(func(_m: bool) -> void:
			if visible and PlatformGraphics.is_mobile_ui_mode():
				visible = false
		)


func update_deck(state: Dictionary) -> void:
	var is_active: bool = bool(state.get("active", false))
	var mobile_ui: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
	visible = is_active and not mobile_ui
	if not is_active or mobile_ui:
		return

	var combo_c: int = int(state.get("combo_count", 0))
	var next_name: String = str(state.get("next_combo_name", "Prototype Strike")).to_upper()
	var f1_od: bool = bool(state.get("f1_overdrive", false))
	var od_tag: String = "  *F1 OVERDRIVE*" if f1_od else ""
	_combo_lbl.text = "COMBO x%d  |  [J] %s%s" % [combo_c, next_name, od_tag]
	_combo_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL_BRIGHT if f1_od else SteampunkTheme.COL_BRASS_BRIGHT)

	var mom: int = int(state.get("momentum_stacks", 0))
	_momentum_lbl.text = "MOM %d/3" % mom
	_momentum_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS_BRIGHT if mom >= 2 else SteampunkTheme.COL_PARCHMENT_DIM)

	var cfps: float = float(state.get("cadence_fps", 12.0))
	var cad_tag: String = "24FPS 1s" if cfps >= 20.0 else ("12FPS 2s" if cfps >= 11.0 else ("8FPS 3s" if cfps >= 7.5 else "6FPS 4s"))
	_cadence_lbl.text = cad_tag
	_cadence_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL_BRIGHT if cfps >= 20.0 else SteampunkTheme.COL_PARCHMENT_DIM)

	var tmode: String = str(state.get("threshold_mode", "balanced"))
	var tmeta: Dictionary = MlCombatSkills.THRESHOLD_META.get(tmode, MlCombatSkills.THRESHOLD_META["balanced"]) as Dictionary
	var tcol: Color = tmeta.get("color", SteampunkTheme.COL_TEAL) as Color
	_threshold_btn.text = "[R] %s" % str(tmeta.get("short", "F1"))
	_threshold_btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(Color(0.07, 0.12, 0.12, 0.96), tcol, 2, 8, 5))
	_threshold_btn.add_theme_color_override("font_color", tcol)

	var pg: int = int(state.get("page", 0))
	var tpg: int = int(state.get("total_pages", 1))
	_cycle_btn.text = "[Q] %d/%d" % [pg + 1, tpg]
	_cycle_btn.visible = tpg > 1

	var slots: Array = state.get("slots", []) as Array
	var cds: Dictionary = state.get("cooldowns", {}) as Dictionary
	var cmp: int = int(state.get("compute", 0))

	for i in 4:
		var btn: Button = _slot_btns[i]
		var sub: Label = _slot_sub_lbls[i]
		if i >= slots.size():
			btn.visible = false
			sub.visible = false
			continue
		btn.visible = true
		sub.visible = true
		var sdef: Dictionary = slots[i] as Dictionary
		var sid: String = str(sdef.get("id", ""))
		var short_n: String = str(sdef.get("short", sid))
		var cost: int = int(sdef.get("cost", 1))
		var glyph: String = str(sdef.get("glyph", "ML"))
		var col: Color = sdef.get("color", SteampunkTheme.COL_TEAL) as Color
		var cd_left: float = float(cds.get(sid, 0.0))
		var ready: bool = cd_left <= 0.0 and cmp >= cost

		btn.text = "[%d] %s" % [i + 1, short_n]
		btn.tooltip_text = "%s (%d CMP)\n%s" % [str(sdef.get("name", short_n)), cost, str(sdef.get("desc", ""))]
		btn.disabled = not ready
		var border_col: Color = col if ready else SteampunkTheme.COL_BRASS_DIM
		var bg_col: Color = Color(col.r * 0.16, col.g * 0.16, col.b * 0.16, 0.96) if ready else Color(0.07, 0.06, 0.055, 0.85)
		btn.add_theme_stylebox_override("normal", SteampunkTheme.make_button_style(bg_col, border_col, 2, 8, 6))
		btn.add_theme_stylebox_override("hover", SteampunkTheme.make_button_style(Color(col.r * 0.28, col.g * 0.28, col.b * 0.28, 1.0), SteampunkTheme.COL_BRASS_BRIGHT, 2, 8, 6))
		btn.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT if ready else Color(0.55, 0.50, 0.45))

		if cd_left > 0.0:
			sub.text = "CD %.1fs  |  %s" % [cd_left, glyph]
			sub.add_theme_color_override("font_color", SteampunkTheme.COL_RUST)
		elif cmp < cost:
			sub.text = "NEED %d CMP  |  %s" % [cost, glyph]
			sub.add_theme_color_override("font_color", SteampunkTheme.COL_AMBER)
		else:
			sub.text = "%d CMP  |  %s" % [cost, glyph]
			sub.add_theme_color_override("font_color", col)
