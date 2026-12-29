extends Node

## End-to-end headless runtime integration test launched via --scene res://tests/integration_runner.tscn
## so all project.godot Autoloads boot in exact production order.

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	await _run()
	print("Integration Results: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s" % label)


func _run() -> void:
	await get_tree().process_frame

	var main_scene: PackedScene = load("res://main.tscn") as PackedScene
	_check(main_scene != null, "main.tscn loads")
	var main: Node = main_scene.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	# 1. Title screen alive + 3D Bengkel camera active
	var title_ui: Control = main.get("title_ui") as Control
	var world: WorldRoot = main.get("world") as WorldRoot
	_check(title_ui != null and title_ui.visible, "TitleScreen visible on boot")
	_check(world != null and world.current_zone != null and world.current_zone.zone_id == "bengkel-hinel", "Bengkel HINEL preloaded")
	_check(world.camera_rig != null and world.camera_rig.camera != null and world.camera_rig.camera.current, "HD-2D Camera3D is current")

	# 2. Start New Adventure -> auto-starts intro-bab1 dialogue
	main.call("_on_new_game")
	await get_tree().process_frame
	_check(not title_ui.visible, "TitleScreen hidden after New Game")
	_check(DialogueRunner.is_active() and DialogueRunner.active_graph_id == "intro-bab1", "intro-bab1 auto-started")

	# Advance through intro lines to choice, pick option 0, finish intro
	for _i in 8:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	DialogueRunner.choose_option(0)
	for _i in 4:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	_check(not DialogueRunner.is_active(), "intro-bab1 completes cleanly")
	_check(bool(GameState.get_flag("story.bab1.intro-seen", false)), "intro-seen flag set")
	_check(DialogueRunner.backlog.size() >= 6, "Dialogue Backlog captured intro lines")

	# 3. Zone traversal: Distrik Kuningan -> Ruang Mental
	GameState.zone_requested.emit("distrik-kuningan", "from_workshop")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "distrik-kuningan", "Loaded Distrik Kuningan")

	GameState.zone_requested.emit("ruang-mental", "from_district")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "ruang-mental", "Loaded Ruang Mental")
	var mental: ZoneRuangMental = world.current_zone as ZoneRuangMental
	_check(mental != null and not mental._shifter_bridge.visible, "Shifter bridge hidden before Syntax defeat")

	# 4. Combat + Tactical Slow-Mo + Hit-Stop restoration
	GameState.begin_battle("nf-syntax")
	await get_tree().process_frame
	var arena: ArenaController = main.get("arena") as ArenaController
	_check(arena.active and arena.enemy_id == "nf-syntax", "Syntax 3D battle started")

	TimeController.set_slow_mo(true)
	_check(is_equal_approx(Engine.time_scale, 0.1), "Tactical Slow-Mo sets Engine.time_scale = 0.1")
	GameState.train_robot_cortex("nf-syntax", true)
	_check(int((GameState.robot["cortex"] as Dictionary)["epochs_trained"]) == 8, "In-combat Cortex training advances epochs")
	TimeController.set_slow_mo(false)
	_check(is_equal_approx(Engine.time_scale, 1.0), "Exiting Slow-Mo restores Engine.time_scale = 1.0")

	# Trigger victory -> unlocks Shifter bridge & starts syntax-defeat dialogue
	arena.enemy_hp = 0
	arena.call("_handle_victory")
	await get_tree().process_frame
	_check(not arena.active, "Syntax battle ended on victory")
	_check(bool(GameState.get_flag("story.bab1.syntax-defeated", false)), "syntax-defeated flag set")
	_check(mental._shifter_bridge.visible, "Shifter bridge materialized after Syntax defeat")
	_check(DialogueRunner.active_graph_id == "syntax-defeat", "syntax-defeat dialogue auto-triggered")

	for _i in 8:
		if DialogueRunner.is_active():
			DialogueRunner.advance()

	# 5. Shifter encounter + victory -> completes Chapter 1
	GameState.begin_battle("nf-shifter")
	await get_tree().process_frame
	_check(arena.active and arena.enemy_id == "nf-shifter", "Shifter 3D battle started")
	arena.enemy_hp = 0
	arena.call("_handle_victory")
	await get_tree().process_frame
	_check(bool(GameState.get_flag("story.bab1.shifter-defeated", false)), "shifter-defeated flag set")
	_check(DialogueRunner.active_graph_id == "shifter-defeat", "shifter-defeat dialogue auto-triggered")
	for _i in 8:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	_check(bool(GameState.get_flag("story.bab1.complete", false)), "Chapter 1 complete flag set")

	# 6. Save & reload to isolated temp path
	var tmp_path: String = "user://hinel_test_save.json"
	var saved: Dictionary = SaveManager.save_to_disk(GameState.to_state_dict(), tmp_path)
	_check(not saved.is_empty(), "Save written to disk")
	var loaded: Dictionary = SaveManager.load_from_disk(tmp_path)
	_check(int(loaded.get("version", 0)) == SaveManager.SAVE_VERSION, "Reloaded v4 save valid")
	_check(str(loaded.get("game_version", "")) == "1.20", "Save preserves v1.20")
	SaveManager.clear_save(tmp_path)

	# 7. Workbench & Shop UI open/close cleanly
	var wb: CortexWorkbenchUI = main.get("workbench_ui") as CortexWorkbenchUI
	wb.open_workbench("training-sim", false)
	await get_tree().process_frame
	_check(wb.visible, "Cortex Workbench sandbox opens cleanly")
	wb.close_workbench()

	var sh: ShopMenuUI = main.get("shop_ui") as ShopMenuUI
	sh.open_shop()
	await get_tree().process_frame
	_check(sh.visible, "Marta Shop & Insight Tree opens cleanly")
	sh.close_shop()

	# 8. Gallery UI opens cleanly with animated 3D expression portraits
	var gal: GalleryScreenUI = main.get("gallery_ui") as GalleryScreenUI
	gal.open_gallery()
	await get_tree().process_frame
	_check(gal.visible, "3D Character Expression Gallery opens cleanly")
	gal.close_gallery()

	# 9. Dual-Tier PlatformGraphics preset switching (PC <-> Mobile Lite + Simulate Mobile Mode)
	var zone_we: WorldEnvironment = world.current_zone.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check(zone_we != null and zone_we.environment != null, "Zone WorldEnvironment exists")
	PlatformGraphics.set_graphics_mode("pc_ultra", false)
	await get_tree().process_frame
	_check(not PlatformGraphics.is_mobile_graphics_tier(), "PC Ultra sets non-mobile tier")
	var rs_pc: Variant = RenderingServer.global_shader_parameter_get("is_mobile_tier")
	_check(not PlatformGraphics.current_is_mobile_shader and (rs_pc == null or rs_pc == false), "PC Ultra sets is_mobile_tier = false")
	_check(zone_we.environment.volumetric_fog_enabled, "PC Ultra keeps volumetric fog enabled")
	var pc_amb: float = zone_we.environment.ambient_light_energy

	PlatformGraphics.set_graphics_mode("mobile_lite", false)
	await get_tree().process_frame
	_check(PlatformGraphics.is_mobile_graphics_tier(), "Mobile Lite sets mobile tier")
	var rs_mob: Variant = RenderingServer.global_shader_parameter_get("is_mobile_tier")
	_check(PlatformGraphics.current_is_mobile_shader and (rs_mob == null or rs_mob == true), "Mobile Lite sets is_mobile_tier = true")
	_check(not zone_we.environment.volumetric_fog_enabled, "Mobile Lite disables volumetric fog")
	_check(not zone_we.environment.ssil_enabled and not zone_we.environment.ssao_enabled, "Mobile Lite disables SSIL/SSAO")
	_check(zone_we.environment.ambient_light_energy > pc_amb, "Mobile Lite boosts ambient energy without GI")

	PlatformGraphics.set_graphics_mode("auto", false)
	PlatformGraphics.set_simulate_mobile_mode(true, false)
	await get_tree().process_frame
	_check(PlatformGraphics.is_mobile_ui_mode() and PlatformGraphics.is_mobile_graphics_tier(), "Simulate Mobile Mode switches auto tier to mobile")
	var touch_ui: TouchControlsUI = main.get("touch_ui") as TouchControlsUI
	_check(touch_ui != null and touch_ui.visible, "TouchControlsUI visible when Simulate Mobile Mode is ON during gameplay")
	wb.open_workbench("training-sim", false)
	await get_tree().process_frame
	_check(wb._lr_slider.custom_minimum_size.y >= 48.0 and wb._train_btn.custom_minimum_size.y >= 48.0, "CortexWorkbench enforces >=48px touch targets in Mobile mode")
	wb.close_workbench()
	PlatformGraphics.set_simulate_mobile_mode(false, false)
	await get_tree().process_frame
	_check(not PlatformGraphics.is_mobile_ui_mode() and not PlatformGraphics.is_mobile_graphics_tier(), "Disabling Simulate Mobile Mode restores PC tier")
	_check(not touch_ui.visible, "TouchControlsUI hidden automatically on PC mode")

	TimeController.reset_time()
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
