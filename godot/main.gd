extends Node

## Main scene coordinator for HINEL v1.10 (Godot 4.8 HD-2D 3D RPG).
## Connects WorldRoot, ArenaController, and all UI overlays cleanly.

var world: WorldRoot = null
var arena: ArenaController = null

var ui_layer: CanvasLayer = null
var touch_ui: TouchControlsUI = null
var title_ui: TitleScreenUI = null
var hud_ui: HudOverlayUI = null
var combat_fx_ui: CombatScreenFxUI = null
var combat_deck_ui: CombatActionDeckUI = null
var banter_ui: BanterOverlayUI = null
var dialogue_ui: DialogueBoxUI = null
var workbench_ui: CortexWorkbenchUI = null
var codex_ui: CodexNotebookUI = null
var skill_tree_ui: SkillTreeUI = null
var world_map_ui: WorldMapUI = null
var shop_ui: ShopMenuUI = null
var gallery_ui: GalleryScreenUI = null
var sync_ui: SyncTransferModalUI = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	world = WorldRoot.new()
	world.name = "WorldRoot"
	add_child(world)

	arena = ArenaController.new()
	arena.name = "ArenaController"
	add_child(arena)
	world.arena = arena

	ui_layer = CanvasLayer.new()
	ui_layer.name = "UILayer"
	add_child(ui_layer)

	combat_fx_ui = CombatScreenFxUI.new()
	combat_fx_ui.name = "CombatScreenFxUI"
	ui_layer.add_child(combat_fx_ui)
	arena.set_screen_fx(combat_fx_ui)

	var hud_scene: PackedScene = load("res://ui/hud.tscn") as PackedScene
	hud_ui = hud_scene.instantiate() as HudOverlayUI if hud_scene != null else HudOverlayUI.new()
	hud_ui.visible = false
	ui_layer.add_child(hud_ui)

	combat_deck_ui = CombatActionDeckUI.new()
	combat_deck_ui.name = "CombatActionDeckUI"
	ui_layer.add_child(combat_deck_ui)
	combat_deck_ui.skill_slot_clicked.connect(arena.cast_skill_slot)
	combat_deck_ui.skill_cycle_clicked.connect(arena.cycle_skill_page)
	combat_deck_ui.threshold_shift_clicked.connect(arena.cycle_threshold_mode)

	banter_ui = BanterOverlayUI.new()
	banter_ui.set_blocked_callback(_is_banter_blocked)
	ui_layer.add_child(banter_ui)

	dialogue_ui = DialogueBoxUI.new()
	ui_layer.add_child(dialogue_ui)

	workbench_ui = CortexWorkbenchUI.new()
	ui_layer.add_child(workbench_ui)

	codex_ui = CodexNotebookUI.new()
	ui_layer.add_child(codex_ui)

	skill_tree_ui = SkillTreeUI.new()
	ui_layer.add_child(skill_tree_ui)

	world_map_ui = WorldMapUI.new()
	ui_layer.add_child(world_map_ui)

	shop_ui = ShopMenuUI.new()
	ui_layer.add_child(shop_ui)

	gallery_ui = GalleryScreenUI.new()
	ui_layer.add_child(gallery_ui)

	title_ui = TitleScreenUI.new()
	ui_layer.add_child(title_ui)

	sync_ui = SyncTransferModalUI.new()
	ui_layer.add_child(sync_ui)

	var touch_scene: PackedScene = load("res://ui/touch_controls.tscn") as PackedScene
	touch_ui = touch_scene.instantiate() as TouchControlsUI if touch_scene != null else TouchControlsUI.new()
	add_child(touch_ui)

	# Wire world & combat signals
	world.zone_loaded.connect(hud_ui.set_zone_banner)
	world.prompt_updated.connect(hud_ui.set_prompt)
	world.active_prop_changed.connect(func(prop: InteractableProp) -> void:
		hud_ui.set_active_prop(prop)
		if touch_ui != null:
			touch_ui.set_active_prop(prop)
	)
	if world.camera_rig != null and world.camera_rig.camera != null:
		hud_ui.set_camera(world.camera_rig.camera)
	arena.boss_hud_updated.connect(hud_ui.set_boss_hud)
	arena.combat_deck_updated.connect(combat_deck_ui.update_deck)
	if touch_ui != null:
		arena.combat_deck_updated.connect(touch_ui.update_combat_deck)
		touch_ui.skill_slot_clicked.connect(arena.cast_skill_slot)
		touch_ui.skill_cycle_clicked.connect(arena.cycle_skill_page)
		touch_ui.threshold_shift_clicked.connect(arena.cycle_threshold_mode)
	arena.slow_mo_workbench_requested.connect(_on_combat_slow_mo_workbench)

	# Wire Title Screen
	title_ui.start_new_game.connect(_on_new_game)
	title_ui.continue_game.connect(_on_continue_game)
	title_ui.open_gallery_requested.connect(func() -> void: gallery_ui.open_gallery())
	title_ui.open_sync_requested.connect(func() -> void: sync_ui.open_modal())

	# Wire HUD & Modal overlays
	hud_ui.world_map_clicked.connect(func() -> void: _toggle_world_map())
	hud_ui.skill_tree_clicked.connect(func() -> void: _toggle_skill_tree())
	hud_ui.notebook_clicked.connect(func() -> void: _open_codex())
	hud_ui.backlog_clicked.connect(func() -> void: dialogue_ui.toggle_backlog())
	hud_ui.gallery_clicked.connect(func() -> void: gallery_ui.open_gallery())
	hud_ui.sync_clicked.connect(func() -> void:
		sync_ui.open_modal()
		_refresh_input_lock()
	)
	hud_ui.title_clicked.connect(_return_to_title)

	sync_ui.closed.connect(func() -> void:
		title_ui.refresh()
		_refresh_input_lock()
	)
	sync_ui.save_imported.connect(func() -> void:
		title_ui.visible = false
		hud_ui.visible = true
		_refresh_input_lock()
	)

	workbench_ui.closed.connect(_on_workbench_closed)
	workbench_ui.analyze_requested.connect(arena.perform_analyze)
	codex_ui.closed.connect(_refresh_input_lock)
	skill_tree_ui.closed.connect(_refresh_input_lock)
	world_map_ui.closed.connect(_refresh_input_lock)
	shop_ui.closed.connect(_refresh_input_lock)
	gallery_ui.closed.connect(func() -> void:
		title_ui.refresh()
		_refresh_input_lock()
	)

	GameState.workbench_requested.connect(_on_sandbox_workbench)
	GameState.shop_requested.connect(_open_shop)
	GameState.codex_requested.connect(_open_codex)
	GameState.skill_tree_requested.connect(_toggle_skill_tree)
	GameState.battle_requested.connect(func(_eid: String) -> void:
		hud_ui.set_prompt("")
		_refresh_input_lock()
	)
	GameState.battle_ended.connect(func(_v: bool, _eid: String) -> void:
		hud_ui.set_prompt("")
		_refresh_input_lock()
	)
	DialogueRunner.dialogue_started.connect(func(_gid: String) -> void: _refresh_input_lock())
	DialogueRunner.dialogue_ended.connect(func(_gid: String) -> void: _refresh_input_lock())

	# Preload Bengkel HINEL behind the translucent steampunk Title Screen so 3D diorama is alive immediately!
	world.load_zone("bengkel_hinel", "default")
	world.set_world_input_locked(true)
	if CloudSyncManager != null and CloudSyncManager.is_configured():
		CloudSyncManager.check_remote_save()


func _on_new_game() -> void:
	title_ui.visible = false
	hud_ui.visible = true
	GameState.new_game()
	DialogueRunner.start_dialogue("intro-bab1")
	_refresh_input_lock()


func _on_continue_game() -> void:
	if GameState.load_game():
		title_ui.visible = false
		hud_ui.visible = true
		_refresh_input_lock()


func _return_to_title() -> void:
	TimeController.reset_time()
	workbench_ui.visible = false
	codex_ui.visible = false
	skill_tree_ui.visible = false
	world_map_ui.visible = false
	shop_ui.visible = false
	gallery_ui.visible = false
	sync_ui.visible = false
	hud_ui.visible = false
	title_ui.visible = true
	title_ui.refresh()
	_refresh_input_lock()


func _on_sandbox_workbench(dataset_key: String) -> void:
	workbench_ui.open_workbench(dataset_key, false)
	_refresh_input_lock()


func _on_combat_slow_mo_workbench(enemy_id: String, open_flag: bool) -> void:
	if open_flag:
		workbench_ui.open_workbench(enemy_id, true)
	else:
		workbench_ui.visible = false
	_refresh_input_lock()


func _on_workbench_closed() -> void:
	if GameState.in_battle and TimeController.slow_mo_active:
		TimeController.set_slow_mo(false)
	_refresh_input_lock()


func _open_codex() -> void:
	if title_ui.visible:
		return
	codex_ui.open_notebook()
	_refresh_input_lock()


func _toggle_world_map() -> void:
	if title_ui.visible or GameState.in_battle:
		return
	world_map_ui.toggle_map()
	_refresh_input_lock()


func _toggle_skill_tree() -> void:
	if title_ui.visible:
		return
	if skill_tree_ui.visible:
		skill_tree_ui.close_tree()
	else:
		skill_tree_ui.open_tree()
	_refresh_input_lock()


func _open_shop() -> void:
	shop_ui.open_shop()
	_refresh_input_lock()


func _is_banter_blocked() -> bool:
	return (
		title_ui.visible
		or DialogueRunner.is_active()
		or dialogue_ui.is_backlog_open()
		or GameState.in_battle
		or workbench_ui.visible
		or codex_ui.visible
		or skill_tree_ui.visible
		or world_map_ui.visible
		or shop_ui.visible
		or gallery_ui.visible
		or sync_ui.visible
		or hud_ui.is_pause_open()
	)


func _refresh_input_lock() -> void:
	var blocked: bool = (
		title_ui.visible
		or DialogueRunner.is_active()
		or dialogue_ui.is_backlog_open()
		or workbench_ui.visible
		or codex_ui.visible
		or skill_tree_ui.visible
		or world_map_ui.visible
		or shop_ui.visible
		or gallery_ui.visible
		or sync_ui.visible
		or hud_ui.is_pause_open()
	)
	world.set_world_input_locked(blocked)
	if touch_ui != null:
		touch_ui.set_gameplay_active(not blocked)
	if banter_ui != null:
		banter_ui.sync_visibility()


func _unhandled_input(event: InputEvent) -> void:
	if title_ui.visible:
		return
	if event.is_action_pressed("open_world_map") and not workbench_ui.visible and not shop_ui.visible and not codex_ui.visible and not skill_tree_ui.visible and not DialogueRunner.is_active():
		get_viewport().set_input_as_handled()
		_toggle_world_map()
		return
	if event.is_action_pressed("open_skill_tree") and not workbench_ui.visible and not shop_ui.visible and not codex_ui.visible and not world_map_ui.visible and not DialogueRunner.is_active():
		get_viewport().set_input_as_handled()
		_toggle_skill_tree()
		return
	if event.is_action_pressed("open_notebook") and not workbench_ui.visible and not shop_ui.visible and not world_map_ui.visible and not skill_tree_ui.visible:
		get_viewport().set_input_as_handled()
		if codex_ui.visible:
			codex_ui.close_notebook()
		else:
			_open_codex()
		return
	if event.is_action_pressed("open_backlog"):
		get_viewport().set_input_as_handled()
		dialogue_ui.toggle_backlog()
		_refresh_input_lock()
		return
	if event.is_action_pressed("pause_menu"):
		if world_map_ui.visible:
			get_viewport().set_input_as_handled()
			world_map_ui.close_map()
			return
		if not DialogueRunner.is_active() and not workbench_ui.visible and not codex_ui.visible and not skill_tree_ui.visible and not shop_ui.visible and not gallery_ui.visible and not sync_ui.visible and not dialogue_ui.is_backlog_open():
			get_viewport().set_input_as_handled()
			hud_ui.toggle_pause_menu()
			_refresh_input_lock()
