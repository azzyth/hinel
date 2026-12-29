class_name WorldMapUI
extends Control

## Illustrated World Map & Fast Travel Overlay ([M]) for HINEL.
## Renders the 8 data-driven regions from zones.json on top of the World of HINEL cartography map,
## displays Locked / Discovered / Completed / Current badges, biome mood tags, and Fast Travel controls.

signal closed

const MAP_TEXTURE_PATH: String = "res://assets/ui/world_map_hinel.jpg"

var _map_canvas: Control = null
var _pin_buttons: Dictionary = {}
var _selected_zone_id: String = "bengkel_hinel"

var _sel_name_lbl: Label = null
var _sel_chapter_lbl: Label = null
var _sel_badge_lbl: Label = null
var _sel_status_lbl: Label = null
var _sel_topic_lbl: Label = null
var _sel_routes_lbl: Label = null
var _travel_btn: Button = null
var _close_btn: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()
	visible = false

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.04, 0.03, 0.025, 0.82)
	add_child(backdrop)

	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 32)
	outer_margin.add_theme_constant_override("margin_right", 32)
	outer_margin.add_theme_constant_override("margin_top", 26)
	outer_margin.add_theme_constant_override("margin_bottom", 26)
	add_child(outer_margin)

	var frame: SteampunkPanel = SteampunkPanel.new()
	frame.content_pad = 16
	outer_margin.add_child(frame)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	frame.add_child(root_v)

	# Header bar
	var hdr_row: HBoxContainer = HBoxContainer.new()
	root_v.add_child(hdr_row)

	var title_v: VBoxContainer = VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	hdr_row.add_child(title_v)

	var title_lbl: Label = Label.new()
	title_lbl.text = "WORLD OF HINEL — CARTOGRAPHY & STEAM RAILWAY"
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	title_v.add_child(title_lbl)

	var legend_lbl: Label = Label.new()
	legend_lbl.text = "Gold Ring: Here   ·   Teal Check: Completed   ·   Brass Pin: Unlocked   ·   Iron Lock: Locked"
	legend_lbl.add_theme_font_size_override("font_size", 12)
	legend_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	title_v.add_child(legend_lbl)

	_close_btn = Button.new()
	_close_btn.text = "Close [M / Esc]"
	_close_btn.custom_minimum_size = Vector2(130, 40)
	_close_btn.pressed.connect(close_map)
	hdr_row.add_child(_close_btn)

	# Main split: Illustrated Map (left) + Region Inspector (right)
	var body_row: HBoxContainer = HBoxContainer.new()
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 16)
	root_v.add_child(body_row)

	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_stretch_ratio = 2.4
	map_frame.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(Color(0.08, 0.06, 0.05, 1.0), SteampunkTheme.COL_BRASS, 2))
	body_row.add_child(map_frame)

	var aspect: AspectRatioContainer = AspectRatioContainer.new()
	aspect.ratio = 16.0 / 9.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aspect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(aspect)

	_map_canvas = Control.new()
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	aspect.add_child(_map_canvas)

	var map_tex_rect: TextureRect = TextureRect.new()
	map_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	if ResourceLoader.exists(MAP_TEXTURE_PATH):
		map_tex_rect.texture = load(MAP_TEXTURE_PATH) as Texture2D
	_map_canvas.add_child(map_tex_rect)

	# Region Inspector Side Panel
	var side_panel: SteampunkPanel = SteampunkPanel.new()
	side_panel.content_pad = 14
	side_panel.custom_minimum_size = Vector2(300, 0)
	side_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_child(side_panel)

	var sv: VBoxContainer = VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	side_panel.add_child(sv)

	_sel_name_lbl = Label.new()
	_sel_name_lbl.add_theme_font_size_override("font_size", 21)
	_sel_name_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	_sel_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_sel_name_lbl)

	_sel_chapter_lbl = Label.new()
	_sel_chapter_lbl.add_theme_font_size_override("font_size", 13)
	_sel_chapter_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	sv.add_child(_sel_chapter_lbl)

	_sel_badge_lbl = Label.new()
	_sel_badge_lbl.add_theme_font_size_override("font_size", 14)
	sv.add_child(_sel_badge_lbl)

	_sel_status_lbl = Label.new()
	_sel_status_lbl.add_theme_font_size_override("font_size", 13)
	_sel_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_sel_status_lbl)

	sv.add_child(HSeparator.new())

	var topic_hdr: Label = Label.new()
	topic_hdr.text = "MACHINE LEARNING FOCUS"
	topic_hdr.add_theme_font_size_override("font_size", 12)
	topic_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	sv.add_child(topic_hdr)

	_sel_topic_lbl = Label.new()
	_sel_topic_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sel_topic_lbl.add_theme_font_size_override("font_size", 14)
	sv.add_child(_sel_topic_lbl)

	var route_hdr: Label = Label.new()
	route_hdr.text = "CONNECTED ROUTES"
	route_hdr.add_theme_font_size_override("font_size", 12)
	route_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	sv.add_child(route_hdr)

	_sel_routes_lbl = Label.new()
	_sel_routes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sel_routes_lbl.add_theme_font_size_override("font_size", 13)
	_sel_routes_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	_sel_routes_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.add_child(_sel_routes_lbl)

	_travel_btn = Button.new()
	_travel_btn.text = "Fast Travel"
	_travel_btn.custom_minimum_size = Vector2(0, 48)
	_travel_btn.pressed.connect(_on_fast_travel_pressed)
	sv.add_child(_travel_btn)

	_build_region_pins()
	if GameState:
		GameState.state_changed.connect(func() -> void:
			if visible:
				refresh()
		)


func _build_region_pins() -> void:
	if not GameState or _map_canvas == null:
		return
	for z_var: Variant in GameState.db.zones:
		if not (z_var is Dictionary):
			continue
		var z: Dictionary = z_var as Dictionary
		var zid: String = str(z.get("id", ""))
		var pos_arr: Array = z.get("map_pos", [0.5, 0.5])
		var nx: float = float(pos_arr[0]) if pos_arr.size() >= 2 else 0.5
		var ny: float = float(pos_arr[1]) if pos_arr.size() >= 2 else 0.5

		var btn: Button = Button.new()
		btn.anchor_left = nx
		btn.anchor_right = nx
		btn.anchor_top = ny
		btn.anchor_bottom = ny
		btn.offset_left = -64.0
		btn.offset_right = 64.0
		btn.offset_top = -18.0
		btn.offset_bottom = 18.0
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(func() -> void:
			_selected_zone_id = zid
			_refresh_inspector()
			_refresh_pin_styles()
		)
		_map_canvas.add_child(btn)
		_pin_buttons[zid] = btn


func open_map() -> void:
	if GameState:
		_selected_zone_id = GameState.zone_id
	visible = true
	refresh()
	if _close_btn != null:
		_close_btn.grab_focus()


func close_map() -> void:
	visible = false
	closed.emit()


func toggle_map() -> void:
	if visible:
		close_map()
	else:
		open_map()


func refresh() -> void:
	_refresh_pin_styles()
	_refresh_inspector()


func _refresh_pin_styles() -> void:
	if not GameState:
		return
	var mobile_ui: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
	for z_var: Variant in GameState.db.zones:
		var z: Dictionary = z_var as Dictionary
		var zid: String = str(z.get("id", ""))
		var btn: Button = _pin_buttons.get(zid, null) as Button
		if btn == null:
			continue
		var is_cur: bool = (zid == GameState.zone_id)
		var unlocked: bool = GameState.is_zone_unlocked(z)
		var completed: bool = GameState.is_zone_completed(z)
		var badge_col: Color = Color.from_string(str(z.get("badge_color", "#C9A227")), SteampunkTheme.COL_BRASS)

		var prefix: String = "[LOCK] "
		if is_cur:
			prefix = "[HERE] "
		elif completed:
			prefix = "[OK] "
		elif unlocked:
			prefix = ""
		btn.text = prefix + str(z.get("name", zid))

		var border_col: Color = Color(0.32, 0.28, 0.26)
		var bg_col: Color = Color(0.10, 0.08, 0.07, 0.90)
		if is_cur:
			border_col = Color(1.0, 0.86, 0.30)
			bg_col = Color(0.22, 0.16, 0.07, 0.95)
		elif unlocked:
			border_col = badge_col if zid == _selected_zone_id else SteampunkTheme.COL_BRASS
			bg_col = Color(0.13, 0.11, 0.10, 0.92)
		if zid == _selected_zone_id:
			border_col = Color(1.0, 0.96, 0.80)

		var bw: int = 3 if (zid == _selected_zone_id or is_cur) else 2
		var sb: StyleBoxFlat = SteampunkTheme.make_panel_style(bg_col, border_col, bw)
		sb.corner_radius_top_left = 10
		sb.corner_radius_top_right = 10
		sb.corner_radius_bottom_left = 10
		sb.corner_radius_bottom_right = 10
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)
		if mobile_ui:
			btn.offset_top = -24.0
			btn.offset_bottom = 24.0
		else:
			btn.offset_top = -18.0
			btn.offset_bottom = 18.0


func _refresh_inspector() -> void:
	if not GameState:
		return
	var z: Dictionary = GameState.db.get_zone(_selected_zone_id)
	if z.is_empty():
		return
	var zid: String = str(z.get("id", ""))
	var is_cur: bool = (zid == GameState.zone_id)
	var unlocked: bool = GameState.is_zone_unlocked(z)
	var discovered: bool = GameState.is_zone_discovered(zid)
	var completed: bool = GameState.is_zone_completed(z)
	var implemented: bool = bool(z.get("implemented", false))
	var badge_col: Color = Color.from_string(str(z.get("badge_color", "#3FBF9F")), SteampunkTheme.COL_TEAL)

	_sel_name_lbl.text = str(z.get("name", zid))
	_sel_chapter_lbl.text = "%s · %s" % [str(z.get("chapter", "")), str(z.get("subtitle", ""))]
	_sel_badge_lbl.text = "Biome: %s" % str(z.get("biome_badge", ""))
	_sel_badge_lbl.add_theme_color_override("font_color", badge_col)
	_sel_topic_lbl.text = str(z.get("ml_topic", ""))

	if is_cur:
		_sel_status_lbl.text = "Status: Current Location"
		_sel_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	elif completed:
		_sel_status_lbl.text = "Status: Completed · Fast Travel Ready"
		_sel_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	elif unlocked:
		_sel_status_lbl.text = "Status: %s" % ("Discovered · Fast Travel Ready" if discovered else "Unlocked · Ready to Explore")
		_sel_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT)
	else:
		_sel_status_lbl.text = "Status: Locked (Requires: %s)" % str(z.get("unlock_flag", ""))
		_sel_status_lbl.add_theme_color_override("font_color", Color(0.88, 0.42, 0.42))

	var route_lines: PackedStringArray = PackedStringArray()
	for p_var: Variant in z.get("portals", []):
		var p: Dictionary = p_var as Dictionary
		var tz_id: String = str(p.get("target_zone", ""))
		var tz: Dictionary = GameState.db.get_zone(tz_id)
		var tz_name: String = str(tz.get("name", tz_id))
		var pflag: String = str(p.get("unlock_flag", ""))
		var p_lock: String = "" if (pflag.is_empty() or bool(GameState.get_flag(pflag, false))) else " [Locked]"
		route_lines.append("-> %s%s" % [tz_name, p_lock])
	_sel_routes_lbl.text = "\n".join(route_lines)

	if is_cur:
		_travel_btn.disabled = true
		_travel_btn.text = "Already Here"
	elif not unlocked:
		_travel_btn.disabled = true
		_travel_btn.text = "Region Locked"
	elif not implemented:
		_travel_btn.disabled = true
		_travel_btn.text = "Coming in %s" % str(z.get("chapter", "Next Update"))
	elif GameState.in_battle:
		_travel_btn.disabled = true
		_travel_btn.text = "Disabled in Combat"
	else:
		_travel_btn.disabled = false
		_travel_btn.text = "Fast Travel to %s" % str(z.get("name", zid))


func _on_fast_travel_pressed() -> void:
	if not GameState or GameState.in_battle:
		return
	var z: Dictionary = GameState.db.get_zone(_selected_zone_id)
	if z.is_empty():
		return
	if not GameState.is_zone_unlocked(z) or not bool(z.get("implemented", false)):
		return
	var def_spawn: String = str(z.get("default_spawn", "default"))
	close_map()
	GameState.zone_requested.emit(str(z.get("id", "bengkel_hinel")), def_spawn)
