class_name ShopMenuUI
extends Control

## Marta's Brass Stall (Scrap Shop) + Insight Technique & Syntax Research Tree.

signal closed

var _scrap_lbl: Label = null
var _shop_box: VBoxContainer = null
var _research_box: VBoxContainer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SteampunkTheme.build_theme()
	visible = false

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.03, 0.025, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 480)
	panel.add_theme_stylebox_override("panel", SteampunkTheme.make_panel_style(SteampunkTheme.COL_IRON, SteampunkTheme.COL_BRASS, 16))
	center.add_child(panel)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	var head: HBoxContainer = HBoxContainer.new()
	root_v.add_child(head)
	var title: Label = Label.new()
	title.text = "Marta's Brass Stall: Shop & Insight Research"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	_scrap_lbl = Label.new()
	_scrap_lbl.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	head.add_child(_scrap_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.pressed.connect(close_shop)
	head.add_child(close_btn)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root_v.add_child(cols)

	var left_v: VBoxContainer = VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	cols.add_child(left_v)

	var sh_hdr: Label = Label.new()
	sh_hdr.text = "Field Supplies (Scrap)"
	sh_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_BRASS)
	left_v.add_child(sh_hdr)

	_shop_box = VBoxContainer.new()
	_shop_box.add_theme_constant_override("separation", 8)
	left_v.add_child(_shop_box)

	var right_v: VBoxContainer = VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	cols.add_child(right_v)

	var rs_hdr: Label = Label.new()
	rs_hdr.text = "Insight Research Tree"
	rs_hdr.add_theme_color_override("font_color", SteampunkTheme.COL_TEAL)
	right_v.add_child(rs_hdr)

	_research_box = VBoxContainer.new()
	_research_box.add_theme_constant_override("separation", 8)
	right_v.add_child(_research_box)


func open_shop() -> void:
	visible = true
	refresh()


func close_shop() -> void:
	visible = false
	closed.emit()


func refresh() -> void:
	if not GameState:
		return
	_scrap_lbl.text = "Scrap: %d  ·  Insight: %d" % [int(GameState.player.get("scrap", 0)), int(GameState.player.get("insight", 0))]

	for c: Node in _shop_box.get_children():
		c.queue_free()
	var first_btn: Button = null
	for entry: Dictionary in ShopSystem.SHOP_STOCK:
		var iid: String = str(entry["item_id"])
		var price: int = int(entry["price"])
		var idef: Dictionary = GameState.db.items_by_id.get(iid, {})
		var owned: int = int((GameState.player.get("inventory", {}) as Dictionary).get(iid, 0))
		var row: PanelContainer = PanelContainer.new()
		_shop_box.add_child(row)
		var v: VBoxContainer = VBoxContainer.new()
		row.add_child(v)
		var lbl: Label = Label.new()
		lbl.text = "%s (Owned: %d)" % [str(idef.get("name", iid)), owned]
		v.add_child(lbl)
		var desc: Label = Label.new()
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 13)
		desc.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
		desc.text = str(idef.get("description", ""))
		v.add_child(desc)
		var btn: Button = Button.new()
		btn.text = "Buy for %d Scrap" % price
		btn.disabled = int(GameState.player.get("scrap", 0)) < price
		btn.pressed.connect(func() -> void:
			GameState.buy_item(iid)
			refresh()
		)
		v.add_child(btn)
		if first_btn == null and not btn.disabled:
			first_btn = btn

	for c: Node in _research_box.get_children():
		c.queue_free()
	for node: Dictionary in TechniqueTree.RESEARCH_NODES:
		var nid: String = str(node["id"])
		var check: Dictionary = TechniqueTree.can_purchase(nid, GameState.player, GameState.robot)
		var row: PanelContainer = PanelContainer.new()
		_research_box.add_child(row)
		var v: VBoxContainer = VBoxContainer.new()
		row.add_child(v)
		var lbl: Label = Label.new()
		lbl.text = str(node["label"])
		v.add_child(lbl)
		var desc: Label = Label.new()
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 13)
		desc.add_theme_color_override("font_color", SteampunkTheme.COL_PARCHMENT_DIM)
		desc.text = str(node["description"])
		v.add_child(desc)
		var btn: Button = Button.new()
		var ok: bool = bool(check.get("ok", false))
		btn.text = "Unlock (%d Insight)" % int(node["cost_insight"]) if ok else str(check.get("reason", "Locked"))
		btn.disabled = not ok
		btn.pressed.connect(func() -> void:
			GameState.purchase_research(nid)
			refresh()
		)
		v.add_child(btn)
		if first_btn == null and ok:
			first_btn = btn

	if first_btn != null:
		first_btn.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close_shop()
