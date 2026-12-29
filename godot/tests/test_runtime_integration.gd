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
	_check(world != null and world.current_zone != null and world.current_zone.zone_id == "bengkel_hinel", "Bengkel HINEL preloaded")
	_check(BiomeAtmosphereManager.active_profile != null and BiomeAtmosphereManager.active_profile.preset_name == "warm_atelier", "Bengkel applies warm_atelier atmosphere")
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
	_check(world.current_zone.zone_id == "distrik_kuningan", "Loaded Distrik Kuningan")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "neon_brass_city", "Distrik applies neon_brass_city atmosphere")
	_check(is_equal_approx(BiomeAtmosphereManager.current_wetness, 0.85), "Distrik sets biome_wetness 0.85")
	_check(GameState.spawn_id == "from_workshop" and GameState.is_zone_discovered("distrik_kuningan"), "Zone load records spawn_id + discovery")

	# World Map 3D Diorama overlay & Developer Password ("turbo123") unlock test
	var wm: WorldMapUI = main.get("world_map_ui") as WorldMapUI
	wm.open_map()
	await get_tree().process_frame
	_check(wm.visible and wm._pin_buttons.size() == 8, "World Map shows 8 region pins")
	_check(wm._diorama != null and wm._map_viewport != null, "World Map renders live 3D SubViewport Diorama")
	var pusat_zone: Dictionary = GameState.db.get_zone("pusat_frontal")
	_check(not GameState.is_zone_unlocked(pusat_zone), "Pusat Frontal is locked before Chapter 5 without Dev Mode")
	_check(not GameState.unlock_dev_mode("wrongpass"), "Wrong developer password rejected")
	_check(GameState.unlock_dev_mode("turbo123"), "Developer password turbo123 unlocks Dev Mode")
	_check(GameState.is_zone_unlocked(pusat_zone), "Dev Mode makes locked Pusat Frontal immediately accessible")
	GameState.lock_dev_mode()
	_check(not GameState.is_zone_unlocked(pusat_zone), "Locking Dev Mode restores normal progression gates")
	wm.close_map()

	GameState.zone_requested.emit("ruang-mental", "from_district")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "ruang_mental", "Loaded Ruang Mental")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "violet_chalk_void", "Ruang Mental applies violet_chalk_void atmosphere")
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

	# 5b. Zone 4 Pelabuhan Data load, atmosphere & Leakage Valves puzzle
	GameState.zone_requested.emit("pelabuhan_data", "from_district")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "pelabuhan_data", "Loaded Pelabuhan Data")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "coastal_teal_mist", "Pelabuhan Data applies coastal_teal_mist atmosphere")
	_check(is_equal_approx(BiomeAtmosphereManager.current_wetness, 0.70), "Pelabuhan Data sets biome_wetness 0.70")
	var harbor: ZonePelabuhanData = world.current_zone as ZonePelabuhanData
	_check(harbor != null and is_equal_approx(harbor.get_leakage_level(), 1.0), "Harbor starts at 100% data leakage")
	harbor.call("_on_valve_activated", "puzzle.pelabuhan.valve_a", "Valve A", "sealed A")
	harbor.call("_on_valve_activated", "puzzle.pelabuhan.valve_b", "Valve B", "sealed B")
	harbor.call("_on_valve_activated", "puzzle.pelabuhan.valve_c", "Valve C", "sealed C")
	await get_tree().process_frame
	_check(is_equal_approx(harbor.get_leakage_level(), 0.0), "Sealing 3 Leakage Valves clears ocean leakage to 0.0")
	_check(bool(GameState.get_flag("puzzle.pelabuhan.leakage_fixed", false)), "Leakage Valves puzzle sets leakage_fixed flag")
	_check(GameState.unlocked_codex.has("data-leakage"), "Leakage Valves puzzle unlocks data-leakage Codex")

	# 5c. Zone 5 Hutan Keputusan load, emerald wind atmosphere & Binary Split puzzle
	GameState.set_flag("story.bab2.complete", true)
	GameState.zone_requested.emit("hutan_keputusan", "from_pelabuhan")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "hutan_keputusan", "Loaded Hutan Keputusan")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "emerald_wind_forest", "Hutan Keputusan applies emerald_wind_forest atmosphere")
	_check(BiomeAtmosphereManager.active_profile.wind_strength >= 1.1, "Hutan Keputusan sets strong forest wind")
	var forest: ZoneHutanKeputusan = world.current_zone as ZoneHutanKeputusan
	_check(forest != null and forest.get_calibrated_split_count() == 0, "Forest starts with 0 calibrated Decision Nodes")
	forest.call("_on_split_node_activated", "puzzle.hutan.split_root", "Root Split", "ok1")
	forest.call("_on_split_node_activated", "puzzle.hutan.split_branch", "Branch Split", "ok2")
	forest.call("_on_split_node_activated", "puzzle.hutan.prune_lock", "Pruning Lock", "ok3")
	await get_tree().process_frame
	_check(forest.get_calibrated_split_count() == 3, "All 3 Decision Nodes calibrated")
	_check(bool(GameState.get_flag("puzzle.hutan.tree_pruned", false)), "Binary Split puzzle sets tree_pruned flag")
	_check(GameState.unlocked_codex.has("decision-trees"), "Binary Split puzzle unlocks decision-trees Codex")

	# 5d. Zone 6 Puncak Gradien load, alpine sunset atmosphere & Gradient Calibration puzzle
	GameState.set_flag("story.bab3.complete", true)
	GameState.zone_requested.emit("puncak_gradien", "from_hutan")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "puncak_gradien", "Loaded Puncak Gradien")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "alpine_sunset_shear", "Puncak Gradien applies alpine_sunset_shear atmosphere")
	_check(BiomeAtmosphereManager.active_profile.wind_strength >= 1.45, "Puncak Gradien applies strongest alpine wind shear")
	var peak: ZonePuncakGradien = world.current_zone as ZonePuncakGradien
	_check(peak != null and peak.get_tuned_pylon_count() == 0, "Peak starts with 0 tuned Gradient Pylons")
	peak.call("_on_pylon_activated", "puzzle.puncak.lr_tuned", "LR Damper", "ok1")
	peak.call("_on_pylon_activated", "puzzle.puncak.momentum_engaged", "Momentum", "ok2")
	peak.call("_on_pylon_activated", "puzzle.puncak.ridge_regularized", "L2 Ridge", "ok3")
	await get_tree().process_frame
	_check(peak.get_tuned_pylon_count() == 3, "All 3 Gradient Calibration Pylons tuned")
	_check(bool(GameState.get_flag("puzzle.puncak.global_min_found", false)), "Gradient puzzle sets global_min_found flag")
	_check(GameState.unlocked_codex.has("momentum-minima"), "Gradient puzzle unlocks momentum-minima Codex")

	# 5e. Zone 7 Benteng Besi load, forge atmosphere, 5 Wanted ML posters & strict Reverse Backprop puzzle
	GameState.set_flag("story.bab4.complete", true)
	GameState.zone_requested.emit("benteng_besi", "from_puncak")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "benteng_besi", "Loaded Benteng Besi")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "forge_ash_industrial", "Benteng Besi applies forge_ash_industrial atmosphere")
	var forge: ZoneBentengBesi = world.current_zone as ZoneBentengBesi
	_check(forge != null and forge.get_node_or_null("AuthorityWantedWall") != null, "Authority Wanted Wall with 5 ML Pioneers present")
	# Out-of-order Layer 1 attempt must be rejected (Backprop goes 3 -> 2 -> 1!)
	forge.call("_on_layer_node_activated", "puzzle.benteng.layer_1", "puzzle.benteng.layer_2", "Layer 1", "l1")
	_check(forge.get_active_layer_count() == 0, "Backprop rejects activating Layer 1 before Layer 3 & 2")
	# Strict reverse order: 3 -> 2 -> 1 succeeds!
	forge.call("_on_layer_node_activated", "puzzle.benteng.layer_3", "", "Layer 3", "l3")
	forge.call("_on_layer_node_activated", "puzzle.benteng.layer_2", "puzzle.benteng.layer_3", "Layer 2", "l2")
	forge.call("_on_layer_node_activated", "puzzle.benteng.layer_1", "puzzle.benteng.layer_2", "Layer 1", "l1")
	await get_tree().process_frame
	_check(forge.get_active_layer_count() == 3, "Reverse Backprop (3 -> 2 -> 1) activates all 3 layers")
	_check(bool(GameState.get_flag("puzzle.benteng.backprop_complete", false)), "Backprop puzzle sets backprop_complete flag")
	_check(GameState.unlocked_codex.has("backpropagation"), "Backprop puzzle unlocks backpropagation Codex")

	# 5f. Zone 8 Pusat Frontal (Finale): custom Cosmic Singularity Sky Shader & Grand Synthesis Resonators
	GameState.set_flag("story.bab5.complete", true)
	GameState.zone_requested.emit("pusat_frontal", "from_benteng")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "pusat_frontal", "Loaded Pusat Frontal (Finale)")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "cosmic_singularity", "Pusat Frontal applies cosmic_singularity atmosphere")
	var pf_we: WorldEnvironment = world.current_zone.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check(pf_we != null and pf_we.environment.sky.sky_material is ShaderMaterial, "Pusat Frontal mounts custom animated cosmic_vortex_sky ShaderMaterial")
	var pusat: ZonePusatFrontal = world.current_zone as ZonePusatFrontal
	_check(pusat != null and pusat.get_awakened_resonator_count() == 0, "Pusat Frontal starts with 0 awakened Synthesis Resonators")
	pusat.call("_on_resonator_activated", "puzzle.pusat.synth_data", "Mem I", "ok1")
	pusat.call("_on_resonator_activated", "puzzle.pusat.synth_model", "Mem II", "ok2")
	pusat.call("_on_resonator_activated", "puzzle.pusat.synth_ethics", "Mem III", "ok3")
	await get_tree().process_frame
	_check(pusat.get_awakened_resonator_count() == 3, "All 3 Grand Synthesis Resonators awakened")
	_check(bool(GameState.get_flag("puzzle.pusat.synthesis_ready", false)), "Grand Synthesis sets synthesis_ready flag")
	_check(GameState.unlocked_codex.has("grand-synthesis"), "Grand Synthesis unlocks grand-synthesis Codex")

	# 6. Save & reload to isolated temp path
	var tmp_path: String = "user://hinel_test_save.json"
	var saved: Dictionary = SaveManager.save_to_disk(GameState.to_state_dict(), tmp_path)
	_check(not saved.is_empty(), "Save written to disk")
	var loaded: Dictionary = SaveManager.load_from_disk(tmp_path)
	_check(int(loaded.get("version", 0)) == SaveManager.SAVE_VERSION, "Reloaded v4 save valid")
	_check(str(loaded.get("game_version", "")) == "1.31", "Save preserves v1.31")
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
