class_name WorldMapUI
extends Control

## Live 3D Miniature Diorama World Map & Fast Travel Overlay ([M]) for HINEL.
## Renders a real-time 3D miniature continent assembled from HINEL's own 3D procedural props & shaders
## inside an isolated SubViewport (zero AI artwork!), projects interactive region pins onto the 3D
## landmarks, and includes Developer Password access ("turbo123") to unlock all 8 maps for testing.

signal closed

var _map_viewport: SubViewport = null
var _map_vp_container: SubViewportContainer = null
var _diorama: WorldMapDiorama3D = null
var _pin_overlay: Control = null
var _pin_buttons: Dictionary = {}
var _selected_zone_id: String = "bengkel_hinel"

var _sel_name_lbl: Label = null
var _sel_chapter_lbl: Label = null
var _sel_badge_lbl: Label = null
var _sel_status_lbl: Label = null
var _sel_topic_lbl: Label = null
var _sel_routes_lbl: Label = null
var _travel_btn: Button = null
var _sub_grid: GridContainer = null
var _sub_grid_key: String = ""
var _close_btn: Button = null

var _dev_row: HBoxContainer = null
var _dev_input: LineEdit = null
var _dev_btn: Button = null
var _dev_status_lbl: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()
	visible = false

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.04, 0.03, 0.025, 0.84)
	add_child(backdrop)

	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 28)
	outer_margin.add_theme_constant_override("margin_right", 28)
	outer_margin.add_theme_constant_override("margin_top", 22)
	outer_margin.add_theme_constant_override("margin_bottom", 22)
	add_child(outer_margin)

	var frame: SteampunkPanel = SteampunkPanel.new()
	frame.content_pad = 14
	outer_margin.add_child(frame)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	frame.add_child(root_v)

	# Header bar
	var hdr_row: HBoxContainer = HBoxContainer.new()
	root_v.add_child(hdr_row)

	var title_v: VBoxContainer = VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	hdr_row.add_child(title_v)

	var title_lbl: Label = Label.new()
	title_lbl.text = "WORLD OF HINEL — LIVE 3D MINIATURE MAP"
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	title_v.add_child(title_lbl)

	var legend_lbl: Label = Label.new()
	legend_lbl.text = "Navigation Map · Gold: Here · Teal: Completed · Walk Sub-Maps Between Regions"
	legend_lbl.add_theme_font_size_override("font_size", 12)
	legend_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	title_v.add_child(legend_lbl)

	_close_btn = Button.new()
	_close_btn.text = "Close [M / Esc]"
	_close_btn.custom_minimum_size = Vector2(130, 44)
	_close_btn.pressed.connect(close_map)
	hdr_row.add_child(_close_btn)

	# Main split: Live 3D Miniature Diorama (left) + Region Inspector & Dev Unlock (right)
	var body_row: HBoxContainer = HBoxContainer.new()
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 14)
	root_v.add_child(body_row)

	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_stretch_ratio = 2.35
	map_frame.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(Color(0.05, 0.07, 0.10, 1.0), SteampunkTheme.COL_BRASS, 2))
	body_row.add_child(map_frame)

	var map_stack: Control = Control.new()
	map_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_stack.clip_contents = true
	map_frame.add_child(map_stack)

	_map_vp_container = SubViewportContainer.new()
	_map_vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_vp_container.stretch = true
	_map_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_stack.add_child(_map_vp_container)

	_map_viewport = SubViewport.new()
	_map_viewport.name = "WorldMap3DViewport"
	_map_viewport.own_world_3d = true
	_map_viewport.transparent_bg = false
	_map_viewport.size = Vector2i(860, 520)
	_map_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_map_vp_container.add_child(_map_viewport)

	_diorama = WorldMapDiorama3D.new()
	_diorama.name = "WorldMapDiorama3D"
	_map_viewport.add_child(_diorama)

	_pin_overlay = Control.new()
	_pin_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pin_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	map_stack.add_child(_pin_overlay)

	# Region Inspector Side Panel
	var side_panel: SteampunkPanel = SteampunkPanel.new()
	side_panel.content_pad = 14
	side_panel.custom_minimum_size = Vector2(315, 0)
	side_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_child(side_panel)

	var sv: VBoxContainer = VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	side_panel.add_child(sv)

	_sel_name_lbl = Label.new()
	_sel_name_lbl.add_theme_font_size_override("font_size", 20)
	_sel_name_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	_sel_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_sel_name_lbl)

	_sel_chapter_lbl = Label.new()
	_sel_chapter_lbl.add_theme_font_size_override("font_size", 12)
	_sel_chapter_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	sv.add_child(_sel_chapter_lbl)

	_sel_badge_lbl = Label.new()
	_sel_badge_lbl.add_theme_font_size_override("font_size", 13)
	sv.add_child(_sel_badge_lbl)

	_sel_status_lbl = Label.new()
	_sel_status_lbl.add_theme_font_size_override("font_size", 12)
	_sel_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_sel_status_lbl)

	sv.add_child(HSeparator.new())

	var topic_hdr: Label = Label.new()
	topic_hdr.text = "MACHINE LEARNING FOCUS"
	topic_hdr.add_theme_font_size_override("font_size", 11)
	topic_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	sv.add_child(topic_hdr)

	_sel_topic_lbl = Label.new()
	_sel_topic_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sel_topic_lbl.add_theme_font_size_override("font_size", 13)
	sv.add_child(_sel_topic_lbl)

	var route_hdr: Label = Label.new()
	route_hdr.text = "CONNECTED ROUTES"
	route_hdr.add_theme_font_size_override("font_size", 11)
	route_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	sv.add_child(route_hdr)

	_sel_routes_lbl = Label.new()
	_sel_routes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sel_routes_lbl.add_theme_font_size_override("font_size", 12)
	_sel_routes_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	_sel_routes_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.add_child(_sel_routes_lbl)

	_sub_grid = GridContainer.new()
	_sub_grid.name = "SubMapGrid"
	_sub_grid.columns = 2
	sv.add_child(_sub_grid)

	_travel_btn = Button.new()
	_travel_btn.text = "Fast Travel"
	_travel_btn.custom_minimum_size = Vector2(0, 48)
	_travel_btn.pressed.connect(_on_fast_travel_pressed)
	sv.add_child(_travel_btn)

	# === DEVELOPER ACCESS SECTION (Password: turbo123 -> unlocks all 8 maps!) ===
	sv.add_child(HSeparator.new())

	var dev_hdr: Label = Label.new()
	dev_hdr.text = "DEVELOPER ACCESS"
	dev_hdr.add_theme_font_size_override("font_size", 11)
	dev_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	sv.add_child(dev_hdr)

	_dev_row = HBoxContainer.new()
	_dev_row.add_theme_constant_override("separation", 6)
	sv.add_child(_dev_row)

	_dev_input = LineEdit.new()
	_dev_input.placeholder_text = "Dev password..."
	_dev_input.secret = true
	_dev_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dev_input.custom_minimum_size = Vector2(0, 42)
	_dev_input.text_submitted.connect(func(txt: String) -> void: _attempt_dev_unlock(txt))
	_dev_row.add_child(_dev_input)

	_dev_btn = Button.new()
	_dev_btn.text = "Unlock"
	_dev_btn.custom_minimum_size = Vector2(82, 42)
	_dev_btn.pressed.connect(_on_dev_button_pressed)
	_dev_row.add_child(_dev_btn)

	_dev_status_lbl = Label.new()
	_dev_status_lbl.add_theme_font_size_override("font_size", 11)
	_dev_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
	_dev_status_lbl.text = "Enter developer password to access all 8 maps."
	_dev_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_dev_status_lbl)

	_build_region_pins()
	if GameState:
		GameState.state_changed.connect(func() -> void:
			if visible:
				refresh()
		)


func _build_region_pins() -> void:
	if not GameState or _pin_overlay == null:
		return
	for z_var: Variant in GameState.db.zones:
		if not (z_var is Dictionary):
			continue
		var z: Dictionary = z_var as Dictionary
		var zid: String = str(z.get("id", ""))
		if not str(z.get("parent_zone", "")).is_empty():
			continue # sub-maps are listed in the inspector of their parent region

		var btn: Button = Button.new()
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(func() -> void:
			_selected_zone_id = zid
			refresh()
		)
		_pin_overlay.add_child(btn)
		_pin_buttons[zid] = btn


func open_map() -> void:
	if GameState:
		_selected_zone_id = GameState.zone_id
	visible = true
	if _map_viewport != null:
		var is_mob: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_graphics_tier()
		_map_viewport.msaa_3d = Viewport.MSAA_DISABLED if is_mob else Viewport.MSAA_2X
		_map_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	refresh()
	if _close_btn != null:
		_close_btn.grab_focus()


func close_map() -> void:
	visible = false
	if _map_viewport != null:
		_map_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	closed.emit()


func toggle_map() -> void:
	if visible:
		close_map()
	else:
		open_map()


func refresh() -> void:
	if _diorama != null and GameState:
		_diorama.set_markers(GameState.zone_id, _selected_zone_id)
	_refresh_pin_styles()
	_position_pins_on_3d_diorama()
	_refresh_inspector()
	_refresh_dev_controls()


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
		var is_cur: bool = (zid == _region_of(GameState.zone_id))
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
		var bg_col: Color = Color(0.08, 0.07, 0.07, 0.88)
		if is_cur:
			border_col = Color(1.0, 0.86, 0.30)
			bg_col = Color(0.22, 0.16, 0.07, 0.94)
		elif unlocked:
			border_col = badge_col if zid == _selected_zone_id else SteampunkTheme.COL_BRASS
			bg_col = Color(0.11, 0.10, 0.11, 0.90)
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
		btn.custom_minimum_size = Vector2(124.0, 44.0 if mobile_ui else 32.0)


func _position_pins_on_3d_diorama() -> void:
	if not GameState or _pin_overlay == null:
		return
	var overlay_sz: Vector2 = _pin_overlay.size
	if overlay_sz.x < 10.0 or overlay_sz.y < 10.0:
		overlay_sz = Vector2(860.0, 520.0)
	var vp_sz: Vector2 = Vector2(_map_viewport.size) if (_map_viewport != null and _map_viewport.size.x > 0) else overlay_sz
	var cam: Camera3D = _diorama.map_camera if _diorama != null else null

	for z_var: Variant in GameState.db.zones:
		var z: Dictionary = z_var as Dictionary
		var zid: String = str(z.get("id", ""))
		var btn: Button = _pin_buttons.get(zid, null) as Button
		if btn == null:
			continue

		var pt: Vector2 = Vector2(overlay_sz.x * 0.5, overlay_sz.y * 0.5)
		if cam != null and vp_sz.x > 1.0 and vp_sz.y > 1.0:
			var world_pt: Vector3 = _diorama.get_region_world_pos(zid)
			var raw_pt: Vector2 = cam.unproject_position(world_pt)
			pt = Vector2(raw_pt.x * (overlay_sz.x / vp_sz.x), raw_pt.y * (overlay_sz.y / vp_sz.y))
		else:
			var pos_arr: Array = z.get("map_pos", [0.5, 0.5])
			if pos_arr.size() >= 2:
				pt = Vector2(float(pos_arr[0]) * overlay_sz.x, float(pos_arr[1]) * overlay_sz.y)

		var bsz: Vector2 = btn.get_combined_minimum_size()
		btn.size = bsz
		btn.position = Vector2(
			clampf(pt.x - bsz.x * 0.5, 8.0, maxf(8.0, overlay_sz.x - bsz.x - 8.0)),
			clampf(pt.y - bsz.y * 0.5, 8.0, maxf(8.0, overlay_sz.y - bsz.y - 8.0))
		)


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
	elif GameState.dev_mode_unlocked:
		_sel_status_lbl.text = "Status: Developer Unlocked · Fast Travel Ready"
		_sel_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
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
		if str(tz.get("parent_zone", "")) == zid:
			continue
		var tz_name: String = str(tz.get("name", tz_id))
		var pflag: String = str(p.get("unlock_flag", ""))
		var p_open: bool = GameState.dev_mode_unlocked or pflag.is_empty() or bool(GameState.get_flag(pflag, false))
		var p_lock: String = "" if p_open else " [Locked]"
		route_lines.append("-> %s%s" % [tz_name, p_lock])
	_sel_routes_lbl.text = "\n".join(route_lines)
	_refresh_sub_maps(_region_of(zid))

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
	elif not GameState.dev_mode_unlocked:
		_travel_btn.disabled = true
		_travel_btn.text = "Travel via Roads & Sub-Maps"
	else:
		_travel_btn.disabled = false
		_travel_btn.text = "[DEV] Jump to %s" % str(z.get("name", zid))


func _region_of(zone_id: String) -> String:
	return str(GameState.db.get_zone(zone_id).get("parent_zone", zone_id))


## One small button per sub-map of the inspected region. Rebuilt only when the region changes.
func _refresh_sub_maps(region_id: String) -> void:
	if _sub_grid == null:
		return
	var key: String = "%s|%s|%s" % [region_id, _selected_zone_id, GameState.zone_id]
	if key == _sub_grid_key:
		return
	_sub_grid_key = key
	for old: Node in _sub_grid.get_children():
		_sub_grid.remove_child(old)
		old.queue_free()
	for z_var: Variant in GameState.db.zones:
		var z: Dictionary = z_var as Dictionary
		if str(z.get("parent_zone", "")) != region_id:
			continue
		var zid: String = str(z.get("id", ""))
		var btn: Button = Button.new()
		btn.add_theme_font_size_override("font_size", 11)
		btn.text = ("[HERE] " if zid == GameState.zone_id else "") + str(z.get("name", zid))
		btn.toggle_mode = true
		btn.button_pressed = zid == _selected_zone_id
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 32.0)
		btn.clip_text = true
		btn.pressed.connect(func() -> void:
			_selected_zone_id = zid
			refresh.call_deferred()
		)
		_sub_grid.add_child(btn)


func _refresh_dev_controls() -> void:
	if not GameState or _dev_btn == null:
		return
	var mobile_ui: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
	var h: float = 48.0 if mobile_ui else 40.0
	_dev_input.custom_minimum_size = Vector2(0, h)
	_dev_btn.custom_minimum_size = Vector2(88, h)

	if GameState.dev_mode_unlocked:
		_dev_input.visible = false
		_dev_btn.text = "Lock Dev"
		_dev_status_lbl.text = "DEV MODE ACTIVE: All maps & instant jump unlocked."
		_dev_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	else:
		_dev_input.visible = true
		_dev_btn.text = "Unlock"
		_dev_status_lbl.text = "Travel on foot via sub-maps. Dev password unlocks instant jump."
		_dev_status_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)


func _on_dev_button_pressed() -> void:
	if not GameState:
		return
	if GameState.dev_mode_unlocked:
		GameState.lock_dev_mode()
		refresh()
	else:
		_attempt_dev_unlock(_dev_input.text)


func _attempt_dev_unlock(pwd: String) -> void:
	if not GameState:
		return
	if GameState.unlock_dev_mode(pwd):
		_dev_input.text = ""
		refresh()
	else:
		_dev_status_lbl.text = "Wrong password. Try again."
		_dev_status_lbl.add_theme_color_override("font_color", Color(0.94, 0.38, 0.42))


func _on_fast_travel_pressed() -> void:
	if not GameState or GameState.in_battle or not GameState.dev_mode_unlocked:
		return
	var z: Dictionary = GameState.db.get_zone(_selected_zone_id)
	if z.is_empty():
		return
	if not GameState.is_zone_unlocked(z) or not bool(z.get("implemented", false)):
		return
	var def_spawn: String = str(z.get("default_spawn", "default"))
	close_map()
	GameState.zone_requested.emit(str(z.get("id", "bengkel_hinel")), def_spawn)


func _process(_delta: float) -> void:
	if visible:
		_position_pins_on_3d_diorama()
