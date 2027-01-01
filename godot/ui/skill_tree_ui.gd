class_name SkillTreeUI
extends Control

## Assassin's Creed / Elden Ring inspired Constellation Skill Tree & Evolution Progress Screen ([T]).
## Renders 4 glowing ML constellations radiating from HINEL-0's Prototype Core:
##   NW = Data & Metrics (Teal) · SW = Classical & Trees (Emerald)
##   NE = Optimization (Gold)   · SE = Deep & Fairness (Violet)
## Displays live Evolution Tier (Mk.I -> Mk.VI), story/boss/Codex/Pioneer/Crew counters,
## interactive clickable star nodes, and right-side inspector with Insight unlock & Codex links.

signal closed

var _selected_node_id: String = "core-prototype"
var _evo_lbl: Label = null
var _counters_lbl: Label = null
var _res_lbl: Label = null
var _canvas: Control = null
var _node_title_lbl: Label = null
var _node_meta_lbl: Label = null
var _node_body_lbl: Label = null
var _node_bonus_lbl: Label = null
var _unlock_btn: Button = null
var _close_btn: Button = null
var _node_rects: Dictionary = {} # node_id -> Vector2 center on _canvas
var _pulse: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()
	visible = false

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.025, 0.022, 0.038, 0.86)
	add_child(dim)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var frame: SteampunkPanel = SteampunkPanel.new()
	frame.content_pad = 14
	frame.outer_border_color = SteampunkTheme.COL_BRASS
	margin.add_child(frame)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	frame.add_child(root_v)

	# --- HEADER: Evolution Tier + Progress Counters + Resources ---
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root_v.add_child(head)

	var title_v: VBoxContainer = VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	head.add_child(title_v)

	_evo_lbl = Label.new()
	_evo_lbl.text = "HINEL-0 CORTEX CONSTELLATION · Mk.I Prototype"
	_evo_lbl.add_theme_font_size_override("font_size", 20)
	_evo_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	title_v.add_child(_evo_lbl)

	_counters_lbl = Label.new()
	_counters_lbl.add_theme_font_size_override("font_size", 12)
	_counters_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	title_v.add_child(_counters_lbl)

	_res_lbl = Label.new()
	_res_lbl.add_theme_font_size_override("font_size", 14)
	_res_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	head.add_child(_res_lbl)

	_close_btn = Button.new()
	_close_btn.text = "Close [T / Esc]"
	_close_btn.pressed.connect(close_tree)
	head.add_child(_close_btn)

	# --- BODY: Left Constellation Star Map + Right Inspector ---
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(body)

	_canvas = Control.new()
	_canvas.name = "SkillConstellationCanvas"
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.custom_minimum_size = Vector2(560, 420)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_constellation)
	_canvas.gui_input.connect(_on_canvas_gui_input)
	body.add_child(_canvas)

	var inspector: SteampunkPanel = SteampunkPanel.new()
	inspector.content_pad = 14
	inspector.custom_minimum_size = Vector2(315, 0)
	inspector.outer_border_color = SteampunkTheme.COL_TEAL
	body.add_child(inspector)

	var iv: VBoxContainer = VBoxContainer.new()
	iv.add_theme_constant_override("separation", 8)
	inspector.add_child(iv)

	_node_title_lbl = Label.new()
	_node_title_lbl.add_theme_font_size_override("font_size", 18)
	_node_title_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	_node_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(_node_title_lbl)

	_node_meta_lbl = Label.new()
	_node_meta_lbl.add_theme_font_size_override("font_size", 12)
	_node_meta_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	_node_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(_node_meta_lbl)

	_node_body_lbl = Label.new()
	_node_body_lbl.add_theme_font_size_override("font_size", 14)
	_node_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_node_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iv.add_child(_node_body_lbl)

	_node_bonus_lbl = Label.new()
	_node_bonus_lbl.add_theme_font_size_override("font_size", 13)
	_node_bonus_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	_node_bonus_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(_node_bonus_lbl)

	_unlock_btn = Button.new()
	_unlock_btn.text = "Unlock Star"
	_unlock_btn.custom_minimum_size = Vector2(0, 44)
	_unlock_btn.pressed.connect(_on_unlock_pressed)
	iv.add_child(_unlock_btn)

	if GameState:
		GameState.state_changed.connect(func() -> void:
			if visible:
				refresh()
		)


func open_tree() -> void:
	visible = true
	refresh()
	_close_btn.grab_focus()


func close_tree() -> void:
	visible = false
	closed.emit()


func select_node(node_id: String) -> void:
	if GameState != null and GameState.db.skill_nodes_by_id.has(node_id):
		_selected_node_id = node_id
		refresh()


func refresh() -> void:
	if not GameState:
		return
	var prog: Dictionary = GameState.get_progress_summary()
	var evo: Dictionary = prog["evolution"] as Dictionary
	_evo_lbl.text = "HINEL-0 CORTEX CONSTELLATION · %s %s" % [str(evo["code"]), str(evo["title"])]
	_evo_lbl.add_theme_color_override("font_color", evo["color"] as Color)

	var fin_tag: String = " · FINALE CLEAR" if bool(prog["finale_done"]) else ""
	_counters_lbl.text = (
		"Chapters %d/%d · Bosses %d/%d · Codex %d/%d · Pioneers %d/%d · Crew %d/%d · Stars %d/%d%s"
		% [
			int(prog["chapters_done"]), int(prog["chapters_total"]),
			int(prog["bosses_defeated"]), int(prog["bosses_total"]),
			int(prog["codex_unlocked"]), int(prog["codex_total"]),
			int(prog["notes_found"]), int(prog["notes_total"]),
			int(prog["crew_count"]), int(prog["crew_total"]),
			int(prog["nodes_unlocked"]), int(prog["nodes_total"]),
			fin_tag,
		]
	)
	_res_lbl.text = "Insight: %d  |  Scrap: %d" % [int(GameState.player.get("insight", 0)), int(GameState.player.get("scrap", 0))]

	_refresh_inspector()
	if _canvas != null:
		_canvas.queue_redraw()


func _refresh_inspector() -> void:
	var node: Dictionary = GameState.db.skill_nodes_by_id.get(_selected_node_id, {}) as Dictionary
	if node.is_empty():
		return
	var unlocked: Array[String] = SkillTreeSystem.get_effective_unlocked_nodes(
		GameState.player, GameState.robot, GameState.db.skill_nodes, GameState.dev_mode_unlocked
	)
	var is_open: bool = unlocked.has(_selected_node_id)
	var branch_id: String = str(node.get("branch", "core"))
	var bmeta: Dictionary = SkillTreeSystem.BRANCH_META.get(branch_id, {"label": branch_id, "color": SteampunkTheme.COL_BRASS}) as Dictionary

	_node_title_lbl.text = str(node.get("name", _selected_node_id))
	_node_title_lbl.add_theme_color_override("font_color", bmeta["color"] as Color)

	var mode: String = str(node.get("unlock_mode", "insight"))
	var status_str: String = "UNLOCKED" if is_open else ("STORY MILESTONE" if mode == "story" else "INSIGHT STAR")
	_node_meta_lbl.text = "%s · %s · %s" % [str(bmeta["label"]), str(node.get("chapter", "")), status_str]
	_node_body_lbl.text = str(node.get("summary", ""))

	var lines: Array[String] = []
	var umodel: String = str(node.get("unlocks_model", ""))
	if not umodel.is_empty():
		lines.append("Unlocks Model: %s" % CortexTrainer.get_model_label(umodel))
	var eff: Dictionary = node.get("effect", {}) as Dictionary
	var vb: float = float(eff.get("validation_bonus", 0.0))
	var pb: int = int(eff.get("power_bonus", 0))
	if vb > 0.0 or pb > 0:
		lines.append("Passive: +%d%% Validation · +%d Power" % [int(roundf(vb * 100.0)), pb])
	var codex_arr: Array = node.get("codex_unlocks", []) as Array
	if not codex_arr.is_empty():
		lines.append("Notebook Cards: %s" % ", ".join(PackedStringArray(codex_arr)))
	_node_bonus_lbl.text = "\n".join(lines)

	var chk: Dictionary = SkillTreeSystem.can_unlock_node(
		_selected_node_id, GameState.player, GameState.robot, GameState.db.skill_nodes, GameState.db.skill_nodes_by_id, GameState.dev_mode_unlocked
	)
	if is_open:
		_unlock_btn.disabled = true
		_unlock_btn.text = "Awakened"
	elif bool(chk.get("ok", false)):
		_unlock_btn.disabled = false
		var ci: int = int(node.get("cost_insight", 0))
		var cs: int = int(node.get("cost_scrap", 0))
		_unlock_btn.text = "Awaken Star (%d Insight%s)" % [ci, (", %d Scrap" % cs) if cs > 0 else ""]
	else:
		_unlock_btn.disabled = true
		_unlock_btn.text = str(chk.get("reason", "Locked"))


func _on_unlock_pressed() -> void:
	if GameState.unlock_skill_node(_selected_node_id):
		refresh()


func _draw_constellation() -> void:
	if not GameState or _canvas == null:
		return
	var sz: Vector2 = _canvas.size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	# Deep obsidian night-sky backing + subtle quadrant constellation glows
	_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.032, 0.028, 0.048, 1.0), true)
	var quads: Array = [
		[Vector2(0.22, 0.25), Color(0.14, 0.48, 0.44, 0.10), "DATA & METRICS"],
		[Vector2(0.22, 0.78), Color(0.16, 0.48, 0.28, 0.10), "CLASSICAL & TREES"],
		[Vector2(0.78, 0.22), Color(0.54, 0.36, 0.16, 0.10), "OPTIMIZATION"],
		[Vector2(0.78, 0.78), Color(0.42, 0.16, 0.56, 0.10), "DEEP & FAIRNESS"],
	]
	var font: Font = SteampunkTheme.get_pixel_font()
	for q: Array in quads:
		var qpos: Vector2 = Vector2((q[0] as Vector2).x * sz.x, (q[0] as Vector2).y * sz.y)
		_canvas.draw_circle(qpos, minf(sz.x, sz.y) * 0.26, q[1] as Color)
		_canvas.draw_string(font, qpos + Vector2(-68.0, -minf(sz.x, sz.y) * 0.20), str(q[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.80, 0.70, 0.50))

	# Subtle deterministic starfield speckles
	for si: int in 48:
		var sx: float = Rng.random_at(9021, si * 2) * sz.x
		var sy: float = Rng.random_at(9021, si * 2 + 1) * sz.y
		_canvas.draw_circle(Vector2(sx, sy), 1.2, Color(0.95, 0.90, 0.82, 0.22))

	var unlocked: Array[String] = SkillTreeSystem.get_effective_unlocked_nodes(
		GameState.player, GameState.robot, GameState.db.skill_nodes, GameState.dev_mode_unlocked
	)

	_node_rects.clear()
	for n_var: Variant in GameState.db.skill_nodes:
		var n: Dictionary = n_var as Dictionary
		var pos_arr: Array = n.get("pos", [0.5, 0.5]) as Array
		var cx: float = lerpf(42.0, sz.x - 42.0, float(pos_arr[0]))
		var cy: float = lerpf(36.0, sz.y - 36.0, float(pos_arr[1]))
		_node_rects[str(n["id"])] = Vector2(cx, cy)

	# 1. Draw constellation links first
	for n_var: Variant in GameState.db.skill_nodes:
		var n: Dictionary = n_var as Dictionary
		var nid: String = str(n["id"])
		var p_to: Vector2 = _node_rects.get(nid, Vector2.ZERO) as Vector2
		var bcol: Color = (SkillTreeSystem.BRANCH_META.get(str(n.get("branch", "core")), {"color": SteampunkTheme.COL_BRASS}) as Dictionary)["color"] as Color
		for par_var: Variant in n.get("parents", []):
			var pid: String = str(par_var)
			if not _node_rects.has(pid):
				continue
			var p_from: Vector2 = _node_rects[pid] as Vector2
			var both_open: bool = unlocked.has(nid) and unlocked.has(pid)
			var parent_open: bool = unlocked.has(pid)
			var line_col: Color = bcol if both_open else (Color(0.88, 0.72, 0.32, 0.52) if parent_open else Color(0.35, 0.33, 0.40, 0.35))
			_canvas.draw_line(p_from, p_to, line_col, 3.0 if both_open else 1.8, true)

	# 2. Draw star nodes + concise labels
	for n_var: Variant in GameState.db.skill_nodes:
		var n: Dictionary = n_var as Dictionary
		var nid: String = str(n["id"])
		var pt: Vector2 = _node_rects[nid] as Vector2
		var bcol: Color = (SkillTreeSystem.BRANCH_META.get(str(n.get("branch", "core")), {"color": SteampunkTheme.COL_BRASS}) as Dictionary)["color"] as Color
		var is_open: bool = unlocked.has(nid)
		var is_major: bool = int(n.get("evolution_tier", 0)) > 0 or not str(n.get("unlocks_model", "")).is_empty()
		var can_buy: bool = bool(SkillTreeSystem.can_unlock_node(
			nid, GameState.player, GameState.robot, GameState.db.skill_nodes, GameState.db.skill_nodes_by_id, GameState.dev_mode_unlocked
		).get("ok", false))
		var rad: float = 16.0 if is_major else 11.5

		if nid == _selected_node_id:
			_canvas.draw_arc(pt, rad + 6.0, 0.0, TAU, 24, Color(1.0, 0.96, 0.78), 2.5)
		if can_buy:
			var pulse_r: float = rad + 3.0 + sin(_pulse * 4.2) * 2.5
			_canvas.draw_arc(pt, pulse_r, 0.0, TAU, 20, SteampunkTheme.COL_BRASS, 2.0)

		var fill: Color = bcol if is_open else (Color(0.24, 0.21, 0.16, 0.95) if can_buy else Color(0.11, 0.10, 0.15, 0.95))
		var rim: Color = Color(1.0, 0.95, 0.84) if is_open else (SteampunkTheme.COL_BRASS if can_buy else Color(0.42, 0.40, 0.48))
		_canvas.draw_circle(pt, rad, fill)
		_canvas.draw_arc(pt, rad, 0.0, TAU, 20, rim, 2.2)

		var short_lbl: String = str(n.get("name", nid))
		if short_lbl.length() > 18:
			short_lbl = short_lbl.substr(0, 17) + "."
		var lcol: Color = Color(0.98, 0.95, 0.88) if (is_open or nid == _selected_node_id) else Color(0.68, 0.66, 0.72)
		_canvas.draw_string(font, pt + Vector2(-46.0, rad + 14.0), short_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lcol)

	_canvas.draw_rect(Rect2(Vector2.ZERO, sz), SteampunkTheme.COL_BRASS_DIM, false, 2.0)


func _on_canvas_gui_input(event: InputEvent) -> void:
	var click_pos: Vector2 = Vector2(-1.0, -1.0)
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		click_pos = (event as InputEventMouseButton).position
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		click_pos = (event as InputEventScreenTouch).position
	if click_pos.x < 0.0:
		return

	var hit_rad: float = 28.0 if (PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()) else 22.0
	var best_id: String = ""
	var best_d: float = hit_rad
	for nid_var: Variant in _node_rects.keys():
		var nid: String = str(nid_var)
		var d: float = click_pos.distance_to(_node_rects[nid] as Vector2)
		if d < best_d:
			best_d = d
			best_id = nid
	if not best_id.is_empty():
		select_node(best_id)


func _process(delta: float) -> void:
	if visible:
		_pulse += delta
		if _canvas != null:
			_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu") or event.is_action_pressed("open_skill_tree"):
		get_viewport().set_input_as_handled()
		close_tree()
