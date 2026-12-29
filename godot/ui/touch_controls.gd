class_name TouchControlsUI
extends CanvasLayer

## Adaptive Mobile / Touch Controls overlay (`res://ui/touch_controls.tscn`).
## - Automatically hidden on PC; shown on mobile devices or when PlatformGraphics.simulate_mobile_mode is ON.
## - Left bottom: Steampunk Virtual Thumbstick driving move_up/down/left/right analog input actions.
## - Right bottom: Ergonomic thumb cluster (Attack, Dash, Shield hold, Tactical Slow-Mo [0.1x] toggle,
##   and contextual Interact button shown only when Hinel is inside an InteractableProp Area3D).

var _root: Control = null
var _stick_zone: Control = null
var _stick_base: Control = null
var _stick_knob: Control = null
var _interact_btn: Button = null
var _attack_btn: Button = null
var _dash_btn: Button = null
var _shield_btn: Button = null
var _slowmo_btn: Button = null

var _gameplay_active: bool = false
var _active_prop: InteractableProp = null
var _stick_touch_idx: int = -1
var _stick_mouse_down: bool = false
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_vec: Vector2 = Vector2.ZERO
const STICK_MAX_RADIUS: float = 54.0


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


func _refresh_visibility() -> void:
	var mobile_on: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_ui_mode()
	var should_show: bool = mobile_on and _gameplay_active
	visible = should_show
	if not should_show:
		_release_stick()
		Input.action_release("shield")


func _refresh_combat_buttons() -> void:
	var in_battle: bool = GameState != null and GameState.in_battle
	if _attack_btn != null:
		_attack_btn.visible = in_battle
	if _shield_btn != null:
		_shield_btn.visible = in_battle
	if _slowmo_btn != null:
		_slowmo_btn.visible = in_battle
	if _interact_btn != null:
		_interact_btn.visible = (not in_battle) and (_active_prop != null and is_instance_valid(_active_prop))


func _on_slow_mo_changed(active: bool) -> void:
	if _slowmo_btn == null:
		return
	_slowmo_btn.text = "0.1x\nON" if active else "0.1x\nML"
	var border: Color = SteampunkTheme.COL_TEAL if active else SteampunkTheme.COL_BRASS
	var bg: Color = Color(0.08, 0.24, 0.22, 0.92) if active else Color(0.086, 0.067, 0.055, 0.88)
	_slowmo_btn.add_theme_stylebox_override("normal", _make_round_btn_style(bg, border, 32))


func _build_thumbstick() -> void:
	_stick_zone = Control.new()
	_stick_zone.name = "VirtualStickZone"
	_stick_zone.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_stick_zone.offset_left = 28.0
	_stick_zone.offset_right = 216.0
	_stick_zone.offset_top = -216.0
	_stick_zone.offset_bottom = -28.0
	_stick_zone.mouse_filter = Control.MOUSE_FILTER_STOP
	_stick_zone.gui_input.connect(_on_stick_gui_input)
	_root.add_child(_stick_zone)

	_stick_base = Panel.new()
	_stick_base.custom_minimum_size = Vector2(136.0, 136.0)
	_stick_base.size = Vector2(136.0, 136.0)
	_stick_base.position = Vector2(26.0, 26.0)
	_stick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_base.add_theme_stylebox_override("panel", _make_round_btn_style(Color(0.086, 0.067, 0.055, 0.68), SteampunkTheme.COL_BRASS, 68))
	_stick_zone.add_child(_stick_base)

	_stick_knob = Panel.new()
	_stick_knob.custom_minimum_size = Vector2(56.0, 56.0)
	_stick_knob.size = Vector2(56.0, 56.0)
	_stick_knob.position = Vector2(66.0, 66.0)
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_knob.add_theme_stylebox_override("panel", _make_round_btn_style(Color(0.247, 0.749, 0.624, 0.88), SteampunkTheme.COL_BRASS, 28))
	_stick_zone.add_child(_stick_knob)

	_stick_origin = _stick_base.position + _stick_base.size * 0.5


func _build_action_cluster() -> void:
	var cluster: Control = Control.new()
	cluster.name = "RightThumbCluster"
	cluster.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.offset_left = -280.0
	cluster.offset_right = -24.0
	cluster.offset_top = -250.0
	cluster.offset_bottom = -24.0
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(cluster)

	# Contextual Interact pill (appears only inside prop Area3D)
	_interact_btn = _create_touch_button("E · Interact", Vector2(180.0, 58.0), SteampunkTheme.COL_TEAL, 20)
	_interact_btn.position = Vector2(64.0, 20.0)
	_interact_btn.visible = false
	_interact_btn.pressed.connect(func() -> void:
		if _active_prop != null and is_instance_valid(_active_prop):
			_active_prop.activate()
	)
	cluster.add_child(_interact_btn)

	# Tactical Slow-Mo [0.1x] Toggle button (tap to toggle, no hold required)
	_slowmo_btn = _create_touch_button("0.1x\nML", Vector2(68.0, 68.0), SteampunkTheme.COL_TEAL, 34)
	_slowmo_btn.position = Vector2(168.0, 12.0)
	_slowmo_btn.pressed.connect(func() -> void:
		var ev: InputEventAction = InputEventAction.new()
		ev.action = "slow_mo"
		ev.pressed = true
		Input.parse_input_event(ev)
	)
	cluster.add_child(_slowmo_btn)

	# Dash button (always handy in exploration & combat)
	_dash_btn = _create_touch_button("Dash", Vector2(64.0, 64.0), SteampunkTheme.COL_BRASS, 32)
	_dash_btn.position = Vector2(76.0, 148.0)
	_dash_btn.button_down.connect(func() -> void: Input.action_press("dash"))
	_dash_btn.button_up.connect(func() -> void: Input.action_release("dash"))
	cluster.add_child(_dash_btn)

	# Shield button (hold in combat)
	_shield_btn = _create_touch_button("Shield", Vector2(64.0, 64.0), SteampunkTheme.COL_BRASS, 32)
	_shield_btn.position = Vector2(84.0, 72.0)
	_shield_btn.button_down.connect(func() -> void: Input.action_press("shield"))
	_shield_btn.button_up.connect(func() -> void: Input.action_release("shield"))
	cluster.add_child(_shield_btn)

	# Primary Attack button (largest thumb target)
	_attack_btn = _create_touch_button("Strike", Vector2(82.0, 82.0), Color(0.86, 0.34, 0.28), 41)
	_attack_btn.position = Vector2(158.0, 124.0)
	_attack_btn.button_down.connect(func() -> void: Input.action_press("attack"))
	_attack_btn.button_up.connect(func() -> void: Input.action_release("attack"))
	cluster.add_child(_attack_btn)


func _create_touch_button(lbl: String, min_sz: Vector2, border: Color, radius: int) -> Button:
	var btn: Button = Button.new()
	btn.text = lbl
	btn.custom_minimum_size = min_sz
	btn.size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_stylebox_override("normal", _make_round_btn_style(Color(0.086, 0.067, 0.055, 0.86), border, radius))
	btn.add_theme_stylebox_override("hover", _make_round_btn_style(Color(0.16, 0.12, 0.09, 0.92), border.lightened(0.18), radius))
	btn.add_theme_stylebox_override("pressed", _make_round_btn_style(Color(0.24, 0.19, 0.13, 0.96), SteampunkTheme.COL_TEAL, radius))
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
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	sb.shadow_offset = Vector2(0.0, 2.0)
	return sb


func _on_stick_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _stick_touch_idx == -1:
			_stick_touch_idx = st.index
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
				_update_stick_pos(mb.position)
			else:
				_stick_mouse_down = false
				_release_stick()
	elif event is InputEventMouseMotion and _stick_mouse_down:
		_update_stick_pos((event as InputEventMouseMotion).position)


func _update_stick_pos(local_pos: Vector2) -> void:
	var delta: Vector2 = local_pos - _stick_origin
	var clamped: Vector2 = delta.limit_length(STICK_MAX_RADIUS)
	_stick_vec = clamped / STICK_MAX_RADIUS
	if _stick_knob != null:
		_stick_knob.position = _stick_origin + clamped - _stick_knob.size * 0.5
	_apply_stick_actions(_stick_vec)


func _release_stick() -> void:
	_stick_touch_idx = -1
	_stick_mouse_down = false
	_stick_vec = Vector2.ZERO
	if _stick_knob != null:
		_stick_knob.position = _stick_origin - _stick_knob.size * 0.5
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
	if _stick_zone == null:
		return
	var inset: Vector4 = _compute_safe_insets()
	_stick_zone.offset_left = 24.0 + inset.x
	_stick_zone.offset_right = 212.0 + inset.x
	_stick_zone.offset_bottom = -24.0 - inset.w
	_stick_zone.offset_top = -212.0 - inset.w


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
