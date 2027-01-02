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
	_check(wm.visible and wm._pin_buttons.size() == 12, "World Map shows 12 region & route pins")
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

	# 5b. Zone 4 Pelabuhan Data load, atmosphere, Chapter 2 5-Beat Arc & Leakage Valves puzzle
	GameState.zone_requested.emit("pelabuhan_data", "from_district")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "pelabuhan_data", "Loaded Pelabuhan Data")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "coastal_teal_mist", "Pelabuhan Data applies coastal_teal_mist atmosphere")
	_check(is_equal_approx(BiomeAtmosphereManager.current_wetness, 0.70), "Pelabuhan Data sets biome_wetness 0.70")
	var harbor: ZonePelabuhanData = world.current_zone as ZonePelabuhanData
	var banter_ui: BanterOverlayUI = main.get("banter_ui") as BanterOverlayUI
	_check(banter_ui != null, "BanterOverlayUI mounted in main")
	_check(harbor != null and is_equal_approx(harbor.get_leakage_level(), 1.0), "Harbor starts at 100% data leakage")

	# Fast Travel Crate pre-check (before syntax-fit-train-only is learned -> unseal option locked)
	var crate_graph: Dictionary = GameState.db.dialogues_by_id.get("distrik-authority-crate", {}) as Dictionary
	var crate_opts: Array = ((crate_graph.get("nodes", {}) as Dictionary).get("c1", {}) as Dictionary).get("options", []) as Array
	_check(not GameState.eval_condition((crate_opts[0] as Dictionary).get("condition", {})), "Authority crate unseal locked before fit_train_only()")
	_check(DialogueRunner.start_dialogue("distrik-authority-crate"), "distrik-authority-crate dialogue starts")
	DialogueRunner.advance()
	DialogueRunner.choose_option(1)
	DialogueRunner.advance()
	_check(not DialogueRunner.is_active(), "Locked Authority crate inspect finishes cleanly")
	_check(not bool(GameState.get_flag("story.distrik.authority-crate-opened", false)), "Authority crate remains sealed without fit_train_only()")

	# Beat 1: Arrival trigger -> pelabuhan-arrival -> story.bab2.arrival-seen
	_check(harbor.try_trigger_arrival(), "Beat 1: harbor.try_trigger_arrival() starts pelabuhan-arrival")
	_check(DialogueRunner.is_active() and DialogueRunner.active_graph_id == "pelabuhan-arrival", "pelabuhan-arrival active")
	for _i in 6:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	_check(not DialogueRunner.is_active(), "pelabuhan-arrival completes cleanly")
	_check(bool(GameState.get_flag("story.bab2.arrival-seen", false)), "story.bab2.arrival-seen set")
	_check(GameState.unlocked_codex.has("data-cleaning"), "pelabuhan-arrival unlocks data-cleaning Codex")

	# Beat 2: Nora 3D model + choice branches + Cortex Link BanterOverlayUI
	_check(harbor._nora_npc != null and harbor._nora_npc.rig_slot != null and harbor._nora_npc.rig_slot.active_rig is RigModel and (harbor._nora_npc.rig_slot.active_rig as RigModel).character_id == "npc-nora-tides", "Nora 3D model mounted in Pelabuhan Data")
	GameState.notify_zone_entered("pelabuhan_data")
	await get_tree().process_frame
	_check(banter_ui.is_banter_visible() and GameState.cortex_link.active_banter_id == "banter-pelabuhan-mist", "BanterOverlayUI displays banter-pelabuhan-mist")
	var has_cortex_backlog: bool = false
	for b_entry: Variant in DialogueRunner.backlog:
		if str((b_entry as Dictionary).get("speaker", "")).begins_with("[Cortex Link]"):
			has_cortex_backlog = true
			break
	_check(has_cortex_backlog, "BanterOverlayUI logs Cortex Link lines to DialogueRunner.backlog")

	# Starting pelabuhan-nora-intro hides BanterOverlayUI during dialogue; test both choice branches
	_check(DialogueRunner.start_dialogue("pelabuhan-nora-intro"), "Beat 2: pelabuhan-nora-intro starts")
	await get_tree().process_frame
	_check(not banter_ui.is_banter_visible(), "BanterOverlayUI hides while DialogueRunner is active")
	for _i in 3:
		DialogueRunner.advance()
	DialogueRunner.choose_option(1)
	for _i in 3:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	_check(bool(GameState.get_flag("story.bab2.hinel-hubris", false)), "pelabuhan-nora-intro sets story.bab2.hinel-hubris on choice 1")
	_check(bool(GameState.get_flag("story.bab2.nora-met", false)), "pelabuhan-nora-intro sets story.bab2.nora-met")
	await get_tree().process_frame
	GameState.cortex_link.dismiss()

	_check(DialogueRunner.start_dialogue("pelabuhan-nora-intro"), "pelabuhan-nora-intro trust branch check")
	for _i in 3:
		DialogueRunner.advance()
	DialogueRunner.choose_option(0)
	for _i in 3:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	_check(bool(GameState.get_flag("story.bab2.nora-trust", false)), "pelabuhan-nora-intro sets story.bab2.nora-trust on choice 0")

	# Beat 3: nf-sludge-mire 2-phase encounter + rewards + queued banter-pelabuhan-sludge-after
	_check(DialogueRunner.start_dialogue("pelabuhan-sludge-intro"), "Beat 3: pelabuhan-sludge-intro starts")
	for _i in 5:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	await get_tree().process_frame
	_check(arena.active and arena.enemy_id == "nf-sludge-mire", "nf-sludge-mire battle started")
	arena.call("_on_telegraph_detonated", arena._arena_center, false, true)
	_check(arena._active_shards.size() == 1 and arena._active_shards[0].is_veiled, "Phase 1 nf-sludge-mire spawns veiled DataShard")
	arena.perform_analyze()
	_check(not arena._active_shards[0].is_veiled, "perform_analyze() unveils veiled DataShard")
	arena.enemy_hp = int(arena.enemy_max_hp / 2)
	arena._attack_cd_timer = 0.0
	arena.call("_on_player_attack")
	_check(arena.enemy_phase_index == 1 and arena.get_outlier_disruption_timer() > 0.0, "Phase 2 Outlier Slam sets outlier_disruption_timer > 0")
	arena.call("_on_telegraph_detonated", arena._arena_center, false, true)
	var corr_shard: DataShard = arena._active_shards[arena._active_shards.size() - 1]
	_check(corr_shard.is_corrupted, "Phase 2 nf-sludge-mire spawns corrupted DataShard")
	corr_shard._on_body_entered(world.player)
	_check(is_equal_approx(arena.get_outlier_disruption_timer(), 0.0), "Collecting corrupted DataShard clears outlier disruption timer")
	arena.enemy_hp = 0
	arena.call("_handle_victory")
	await get_tree().process_frame
	_check(bool(GameState.get_flag("story.bab2.sludge-defeated", false)), "nf-sludge-mire sets story.bab2.sludge-defeated")
	_check((GameState.robot["unlocked_syntax"] as Array).has("syntax-impute-guard"), "nf-sludge-mire grants syntax-impute-guard")
	_check(DialogueRunner.active_graph_id == "pelabuhan-sludge-defeat", "pelabuhan-sludge-defeat auto-triggered")
	_check(not banter_ui.is_banter_visible() and GameState.cortex_link.pending_queue.size() >= 1, "banter-pelabuhan-sludge-after queues behind pelabuhan-sludge-defeat")
	for _i in 6:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	await get_tree().process_frame
	_check(banter_ui.is_banter_visible() and GameState.cortex_link.active_banter_id == "banter-pelabuhan-sludge-after", "banter-pelabuhan-sludge-after flushes onto BanterOverlayUI after defeat dialogue")
	GameState.cortex_link.dismiss()

	# Beat 4: Pioneer Note #1 (Vision Archive, no Fei-Fei Li)
	var note_insight_before: int = int(GameState.player.get("insight", 0))
	var backlog_start: int = DialogueRunner.backlog.size()
	_check(DialogueRunner.start_dialogue("pelabuhan-pioneer-note-1"), "Beat 4: pelabuhan-pioneer-note-1 starts")
	for _i in 6:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	var note_text: String = ""
	for bi: int in range(backlog_start, DialogueRunner.backlog.size()):
		note_text += " " + str((DialogueRunner.backlog[bi] as Dictionary).get("text", ""))
	_check(note_text.contains("Vision Archive") and not note_text.to_lower().contains("fei-fei"), "Pioneer Note #1 shows Vision Archive without naming Fei-Fei Li")
	_check(bool(GameState.get_flag("story.pioneer.note1-seen", false)), "Pioneer Note #1 sets story.pioneer.note1-seen")
	_check(int(GameState.player.get("insight", 0)) == note_insight_before + 1, "Pioneer Note #1 grants +1 Insight")

	# 3 Leakage Valves puzzle + pier-audit-dais gating check
	harbor.call("_on_valve_activated", "puzzle.pelabuhan.valve_a", "Valve A", "sealed A")
	harbor.call("_on_valve_activated", "puzzle.pelabuhan.valve_b", "Valve B", "sealed B")
	harbor.call("_on_valve_activated", "puzzle.pelabuhan.valve_c", "Valve C", "sealed C")
	await get_tree().process_frame
	_check(is_equal_approx(harbor.get_leakage_level(), 0.0), "Sealing 3 Leakage Valves clears ocean leakage to 0.0")
	_check(bool(GameState.get_flag("puzzle.pelabuhan.leakage_fixed", false)), "Leakage Valves puzzle sets leakage_fixed flag")
	_check(GameState.unlocked_codex.has("data-leakage"), "Leakage Valves puzzle unlocks data-leakage Codex")

	var dais_prop: InteractableProp = null
	for sp: InteractableProp in harbor._story_props:
		if sp.prop_id == "pier-audit-dais":
			dais_prop = sp
			break
	_check(dais_prop != null and not GameState.eval_condition(dais_prop.condition), "pier-audit-dais stays gated before story.bab2.leakage-defeated")

	# Beat 5: nf-leakage-illusionist 2-phase encounter + Backflow Surge + Nora join + Teal Filter Ring
	GameState.set_flag("puzzle.pelabuhan.leakage_fixed", false)
	_check(DialogueRunner.start_dialogue("pelabuhan-leakage-intro"), "Beat 5: pelabuhan-leakage-intro starts")
	for _i in 5:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	await get_tree().process_frame
	_check(arena.active and arena.enemy_id == "nf-leakage-illusionist", "nf-leakage-illusionist battle started")
	_check(not arena.is_mirage_exposed(), "Phase 1 Mirage Ledger initially unexposed")
	arena.perform_analyze()
	_check(arena.is_mirage_exposed(), "perform_analyze() exposes Mirage Ledger")
	arena.enemy_hp = int(arena.enemy_max_hp / 2)
	arena._attack_cd_timer = 0.0
	arena.call("_on_player_attack")
	_check(arena.enemy_phase_index == 1 and not arena.is_backflow_suppressed(), "Phase 2 Backflow Surge active")
	arena.call("_on_telegraph_detonated", arena._arena_center, false, true)
	var pulled_shard: DataShard = arena._active_shards[arena._active_shards.size() - 1]
	_check(pulled_shard.pull_speed > 0.0, "Backflow Surge pulls DataShard toward boss")
	var split_res: Dictionary = GameState.cast_active_syntax("syntax-split-bersih", "nf-leakage-illusionist")
	_check(bool(split_res.get("ok", false)) and arena.is_backflow_suppressed() and is_equal_approx(pulled_shard.pull_speed, 0.0), "split_bersih() suppresses Backflow Surge pull")
	arena.enemy_hp = 0
	arena.call("_handle_victory")
	await get_tree().process_frame
	_check(bool(GameState.get_flag("story.bab2.leakage-defeated", false)), "nf-leakage-illusionist sets story.bab2.leakage-defeated")
	_check((GameState.robot["unlocked_syntax"] as Array).has("syntax-fit-train-only"), "nf-leakage-illusionist grants syntax-fit-train-only")
	_check((GameState.robot["unlocked_techniques"] as Array).has("tech-clean-manifest"), "nf-leakage-illusionist grants tech-clean-manifest")
	_check(GameState.unlocked_codex.has("precision-recall-f1"), "nf-leakage-illusionist unlocks precision-recall-f1 Codex")
	_check(DialogueRunner.active_graph_id == "pelabuhan-leakage-defeat", "pelabuhan-leakage-defeat auto-triggered")
	for _i in 8:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	await get_tree().process_frame
	_check(bool(GameState.get_flag("story.bab2.nora-joined", false)), "pelabuhan-leakage-defeat sets story.bab2.nora-joined")
	_check(bool(GameState.get_flag("story.bab2.complete", false)), "pelabuhan-leakage-defeat sets story.bab2.complete")
	_check(world.companion != null and world.companion._rig != null and world.companion._rig.is_part_visible("FilterRing"), "HINEL-0 chest Teal Filter Ring visible after Chapter 2 boss")
	GameState.cortex_link.dismiss()
	GameState.set_flag("puzzle.pelabuhan.leakage_fixed", true)
	_check(dais_prop != null and GameState.eval_condition(dais_prop.condition), "pier-audit-dais unlocks after story.bab2.leakage-defeated")

	# Verify tech-clean-manifest shard heal (+2 HP), resonance bonus, and Chapter 2 active syntaxes in combat
	GameState.begin_battle("scrap-hound")
	await get_tree().process_frame
	var imp_cast: Dictionary = GameState.cast_active_syntax("syntax-impute-guard", "scrap-hound")
	var fit_cast: Dictionary = GameState.cast_active_syntax("syntax-fit-train-only", "scrap-hound")
	_check(bool(imp_cast.get("ok", false)) and bool(fit_cast.get("ok", false)), "Chapter 2 active syntaxes cast cleanly in battle")
	GameState.robot["hp"] = 50
	arena.call("_on_telegraph_detonated", arena._arena_center, false, true)
	var clean_shard: DataShard = arena._active_shards[arena._active_shards.size() - 1]
	clean_shard._on_body_entered(world.player)
	_check(int(GameState.robot.get("hp", 0)) == 52, "tech-clean-manifest heals +2 HP on DataShard pickup")
	_check(arena.get_shard_resonance_bonus() >= 0.08, "tech-clean-manifest adds +8% shard resonance bonus")
	arena.enemy_hp = 0
	arena.call("_handle_victory")
	await get_tree().process_frame

	# World Map [M] is read-only navigation for normal players (travel via sub-maps); Dev Mode ("turbo123") allows instant jump!
	wm.open_map()
	await get_tree().process_frame
	wm._selected_zone_id = "distrik_kuningan"
	wm.refresh()
	wm.call("_on_fast_travel_pressed")
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "pelabuhan_data", "World Map [M] disables instant teleport for normal players")
	GameState.unlock_dev_mode("turbo123")
	wm.refresh()
	wm.call("_on_fast_travel_pressed")
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.lock_dev_mode()
	_check(world.current_zone.zone_id == "distrik_kuningan", "Dev Mode jump returns to Distrik Kuningan")
	_check(world.current_zone.get_node_or_null("AuthorityArchiveCrate") != null, "AuthorityArchiveCrate mounted in Distrik Kuningan")
	_check(bool(GameState.get_flag("banter.seen.banter-nora-crate-hint", false)), "Nora crate hint banter triggers on revisiting Distrik Kuningan")
	GameState.cortex_link.dismiss()
	var crate_scrap_before: int = int(GameState.player.get("scrap", 0))
	var crate_insight_before: int = int(GameState.player.get("insight", 0))
	var crate_cell_before: int = int((GameState.player.get("inventory", {}) as Dictionary).get("item-compute-cell", 0))
	_check(GameState.eval_condition((crate_opts[0] as Dictionary).get("condition", {})), "Authority crate unseal unlocked with fit_train_only()")
	_check(DialogueRunner.start_dialogue("distrik-authority-crate"), "distrik-authority-crate unseal dialogue starts")
	DialogueRunner.advance()
	DialogueRunner.choose_option(0)
	for _i in 6:
		if DialogueRunner.is_active():
			DialogueRunner.advance()
	_check(bool(GameState.get_flag("story.distrik.authority-crate-opened", false)), "Authority crate sets story.distrik.authority-crate-opened")
	_check(int(GameState.player.get("scrap", 0)) == crate_scrap_before + 65, "Authority crate grants +65 Scrap")
	_check(int(GameState.player.get("insight", 0)) == crate_insight_before + 2, "Authority crate grants +2 Insight")
	_check(int((GameState.player.get("inventory", {}) as Dictionary).get("item-compute-cell", 0)) == crate_cell_before + 1, "Authority crate grants item-compute-cell")

	# 5b. Transitional Sub-Map Jalur Kabut Akar load & Salt-to-Canopy atmosphere
	GameState.set_flag("story.bab2.complete", true)
	GameState.zone_requested.emit("jalur_kabut_akar", "from_pelabuhan")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "jalur_kabut_akar", "Loaded Jalur Kabut Akar transitional sub-map")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "salt_to_canopy", "Jalur Kabut Akar applies salt_to_canopy atmosphere")

	# 5c. Zone 5 Hutan Keputusan load, emerald wind atmosphere, Tala NPC & Binary Split puzzle
	GameState.zone_requested.emit("hutan_keputusan", "from_pelabuhan")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "hutan_keputusan", "Loaded Hutan Keputusan")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "emerald_wind_forest", "Hutan Keputusan applies emerald_wind_forest atmosphere")
	_check(BiomeAtmosphereManager.active_profile.wind_strength >= 1.1, "Hutan Keputusan sets strong forest wind")
	var forest: ZoneHutanKeputusan = world.current_zone as ZoneHutanKeputusan
	_check(forest != null and forest.get_node_or_null("NpcTalaBough") != null, "Tala of the Moss Gear NPC mounted in Hutan Keputusan")
	_check(forest != null and forest.get_calibrated_split_count() == 0, "Forest starts with 0 calibrated Decision Nodes")
	forest.call("_on_split_node_activated", "puzzle.hutan.split_root", "Root Split", "ok1")
	forest.call("_on_split_node_activated", "puzzle.hutan.split_branch", "Branch Split", "ok2")
	forest.call("_on_split_node_activated", "puzzle.hutan.prune_lock", "Pruning Lock", "ok3")
	await get_tree().process_frame
	_check(forest.get_calibrated_split_count() == 3, "All 3 Decision Nodes calibrated")
	_check(bool(GameState.get_flag("puzzle.hutan.tree_pruned", false)), "Binary Split puzzle sets tree_pruned flag")
	_check(GameState.unlocked_codex.has("decision-trees"), "Binary Split puzzle unlocks decision-trees Codex")

	# 5d-pre. 3-Tier Ascent Sub-Map Jalur Lereng Angin load
	GameState.set_flag("story.bab3.complete", true)
	GameState.zone_requested.emit("jalur_lereng_angin", "from_hutan")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "jalur_lereng_angin", "Loaded 3-tier Jalur Lereng Angin sub-map")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "emerald_to_alpine", "Jalur Lereng Angin applies emerald_to_alpine atmosphere")
	# Real Jolt physics ramp walkability check: Tier 1 (y=0.0) -> Ramp12 -> Tier 2 (y=0.45) -> Ramp23 -> Tier 3 (y=0.90)
	var lereng_player: PlayerHinel = world.player
	lereng_player.global_position = Vector3(-6.8, 0.05, 0.2)
	lereng_player.velocity = Vector3.ZERO
	lereng_player.input_locked = false
	Input.action_press("move_right")
	for _phys_i: int in 180:
		await get_tree().physics_frame
	Input.action_release("move_right")
	_check(lereng_player.global_position.x > 6.2, "Player walks cleanly across Ramp12 & Ramp23 onto Tier 3 (x=%.2f)" % lereng_player.global_position.x)
	_check(lereng_player.global_position.y >= 0.82, "Player elevates smoothly onto Tier 3 snow ridge (y=%.2f)" % lereng_player.global_position.y)

	# 5d. Zone 6 Puncak Gradien load, alpine sunset atmosphere & Gradient Calibration puzzle
	GameState.zone_requested.emit("puncak_gradien", "from_hutan")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "puncak_gradien", "Loaded Puncak Gradien")
	_check(world.current_zone.get_node_or_null("NpcKaelenWarden") != null, "Warden Kaelen mounted in Puncak Gradien")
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

	# 5e-pre. 3-Tier Descent Sub-Map Jalur Abu Besi load
	GameState.set_flag("story.bab4.complete", true)
	GameState.zone_requested.emit("jalur_abu_besi", "from_puncak")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "jalur_abu_besi", "Loaded 3-tier Jalur Abu Besi sub-map")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "alpine_to_forge", "Jalur Abu Besi applies alpine_to_forge atmosphere")

	# 5e. Zone 7 Benteng Besi load, forge atmosphere, 5 Wanted ML posters & strict Reverse Backprop puzzle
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

	# 5e. 3-tier transitional sub-map Jalur Celah Frontal (Quiet Camp Approach)
	GameState.set_flag("story.bab5.complete", true)
	GameState.zone_requested.emit("jalur_celah_frontal", "from_puncak")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "jalur_celah_frontal", "Loaded 3-tier Jalur Celah Frontal")
	_check(world.current_zone.find_child("QuietCampLantern", true, false) != null, "Jalur Celah Frontal builds Quiet Camp Lantern landmark")

	# 5f. Zone 8 Pusat Frontal (Finale): custom Cosmic Singularity Sky Shader & Grand Synthesis Resonators
	GameState.zone_requested.emit("pusat_frontal", "from_benteng")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world.current_zone.zone_id == "pusat_frontal", "Loaded Pusat Frontal (Finale)")
	_check(BiomeAtmosphereManager.active_profile.preset_name == "cosmic_singularity", "Pusat Frontal applies cosmic_singularity atmosphere")
	var pf_we: WorldEnvironment = world.current_zone.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check(pf_we != null and pf_we.environment.sky.sky_material is ShaderMaterial, "Pusat Frontal mounts custom animated cosmic_vortex_sky ShaderMaterial")
	_check(pf_we != null and (pf_we.environment.sky.sky_material as ShaderMaterial).shader.resource_path.ends_with("cosmic_vortex_sky.gdshader"), "Painted look keeps the cosmic vortex sky")
	var pusat: ZonePusatFrontal = world.current_zone as ZonePusatFrontal
	_check(pusat != null and pusat.get_awakened_resonator_count() == 0, "Pusat Frontal starts with 0 awakened Synthesis Resonators")
	pusat.call("_on_resonator_activated", "puzzle.pusat.synth_data", "Mem I", "ok1")
	pusat.call("_on_resonator_activated", "puzzle.pusat.synth_model", "Mem II", "ok2")
	pusat.call("_on_resonator_activated", "puzzle.pusat.synth_ethics", "Mem III", "ok3")
	await get_tree().process_frame
	_check(pusat.get_awakened_resonator_count() == 3, "All 3 Grand Synthesis Resonators awakened")
	_check(bool(GameState.get_flag("puzzle.pusat.synthesis_ready", false)), "Grand Synthesis sets synthesis_ready flag")
	_check(GameState.unlocked_codex.has("grand-synthesis"), "Grand Synthesis unlocks grand-synthesis Codex")
	_check(pusat.find_child("McNegafrontEffigy", true, false) != null, "Pusat Frontal spawns The Great Frontal boss effigy")

	# 6. Save & reload to isolated temp path
	var tmp_path: String = "user://hinel_test_save.json"
	var saved: Dictionary = SaveManager.save_to_disk(GameState.to_state_dict(), tmp_path)
	_check(not saved.is_empty(), "Save written to disk")
	var loaded: Dictionary = SaveManager.load_from_disk(tmp_path)
	_check(int(loaded.get("version", 0)) == SaveManager.SAVE_VERSION, "Reloaded v4 save valid")
	_check(str(loaded.get("game_version", "")) == "1.40", "Save preserves v1.40")
	SaveManager.clear_save(tmp_path)

	# 7. Workbench, Skill Tree [T] & Shop UI open/close cleanly
	var wb: CortexWorkbenchUI = main.get("workbench_ui") as CortexWorkbenchUI
	wb.open_workbench("nf-briar-judge", false)
	await get_tree().process_frame
	_check(wb.visible, "Cortex Workbench sandbox opens cleanly")
	wb.close_workbench()

	var st_ui: SkillTreeUI = main.get("skill_tree_ui") as SkillTreeUI
	st_ui.open_tree()
	await get_tree().process_frame
	_check(st_ui != null and st_ui.visible, "Constellation Skill Tree [T] opens cleanly")
	st_ui.select_node("data-split-3way")
	GameState.player["insight"] = 3
	_check(GameState.unlock_skill_node("data-split-3way"), "Unlocking Skill Tree star updates state & Codex")
	_check(GameState.unlocked_codex.has("train-val-test-split"), "Skill Tree star unlocks linked Codex card")
	st_ui.close_tree()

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
	_check(touch_ui._skill_btns.size() == 4, "TouchControlsUI provides 4 circular ML Skill Orbs for Android combat")
	wb.open_workbench("training-sim", false)
	await get_tree().process_frame
	_check(wb._lr_slider.custom_minimum_size.y >= 48.0 and wb._train_btn.custom_minimum_size.y >= 48.0, "CortexWorkbench enforces >=48px touch targets in Mobile mode")
	wb.close_workbench()
	PlatformGraphics.set_simulate_mobile_mode(false, false)
	await get_tree().process_frame
	_check(not PlatformGraphics.is_mobile_ui_mode() and not PlatformGraphics.is_mobile_graphics_tier(), "Disabling Simulate Mobile Mode restores PC tier")
	_check(not touch_ui.visible, "TouchControlsUI hidden automatically on PC mode")

	# Sub-maps: walk through every gate and back again
	for z_var: Variant in GameState.db.zones:
		var sub_z: Dictionary = z_var as Dictionary
		var parent_id: String = str(sub_z.get("parent_zone", ""))
		if parent_id.is_empty():
			continue
		var sub_id: String = str(sub_z.get("id", ""))
		GameState.zone_requested.emit(parent_id, "default")
		await get_tree().process_frame
		await get_tree().process_frame
		var gate: InteractableProp = _find_portal(world.current_zone, sub_id)
		_check(gate != null, "%s has a gate to %s" % [parent_id, sub_id])
		GameState.zone_requested.emit(sub_id, "default")
		for i: int in 20:
			await get_tree().physics_frame
		_check(world.current_zone.zone_id == sub_id, "Loaded sub-map %s" % sub_id)
		_check(world.player.global_position.y > -0.2, "%s spawn stands on solid ground" % sub_id)
		var resident: Dictionary = (sub_z.get("sub", {}) as Dictionary).get("npc", {})
		if not resident.is_empty():
			var rid: String = str(resident.get("id", ""))
			var npc: NpcBillboard = world.current_zone.get_node_or_null("Resident") as NpcBillboard
			var rig: RigModel = (npc.rig_slot.active_rig as RigModel) if npc != null else null
			_check(rig != null and rig.character_id == rid and rig.skeleton != null, "%s lives in %s" % [rid, sub_id])
			_check(DialogueRunner.start_dialogue(str(resident.get("dialogue", ""))), "%s can be talked to" % rid)
			for i: int in 12:
				if DialogueRunner.is_active():
					DialogueRunner.advance()
			_check(not DialogueRunner.is_active(), "%s conversation finishes" % rid)
		var back: InteractableProp = _find_portal(world.current_zone, parent_id)
		_check(back != null and back.spawn_tag == "from_" + sub_id, "%s has a way back" % sub_id)
		GameState.zone_requested.emit(parent_id, "from_" + sub_id)
		for i: int in 20:
			await get_tree().physics_frame
		_check(world.current_zone.zone_id == parent_id and world.current_zone.spawn_points.has("from_" + sub_id), "Returned from %s" % sub_id)
		_check(world.player.global_position.y > -0.2, "Return spawn from %s stands on solid ground" % sub_id)

	# Regression checks: camera interpolation mode, map barriers, fall recovery & responsive workbench
	_check(
		world.camera_rig.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF
		and world.camera_rig.camera.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF,
		"Hd2dCameraRig disables physics interpolation to avoid out-of-physics Camera3D warnings"
	)
	_check(wb._scroll != null and wb._frame != null, "CortexWorkbenchUI mounts responsive ScrollContainer inside frame")

	# Ruang Mental east barrier check (while bridge locked, walking east must NOT drop into void)
	GameState.set_flag("story.bab1.syntax-defeated", false)
	GameState.zone_requested.emit("ruang_mental", "default")
	await get_tree().process_frame
	await get_tree().process_frame
	world.set_world_input_locked(false)
	world.player.global_position = Vector3(8.2, 0.05, 1.5)
	Input.action_press("move_right")
	for _i in 35:
		await get_tree().physics_frame
	Input.action_release("move_right")
	_check(world.player.global_position.x < 9.3 and world.player.global_position.y > -0.25, "Ruang Mental EastGuard prevents falling into void")

	# Pusat Frontal MemoryCauseway north barrier check (narrower causeway must block walking north into void)
	GameState.zone_requested.emit("pusat_frontal", "default")
	await get_tree().process_frame
	await get_tree().process_frame
	world.player.global_position = Vector3(-10.5, 0.05, -3.2)
	Input.action_press("move_up")
	for _i in 35:
		await get_tree().physics_frame
	Input.action_release("move_up")
	_check(world.player.global_position.z > -4.5 and world.player.global_position.y > -0.25, "Pusat Frontal CausewayGuardN prevents falling into void")

	# Player fall-recovery safety net
	var saved_safe: Vector3 = world.player.global_position
	world.player.set_safe_spawn_pos(saved_safe)
	world.player.global_position = Vector3(saved_safe.x, -5.0, saved_safe.z)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(world.player.global_position.y > -0.2, "PlayerHinel fall-recovery safety net restores Hinel above floor")

	TimeController.reset_time()
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _find_portal(zone: Node, target_id: String) -> InteractableProp:
	for child: Node in zone.get_children():
		if child is InteractableProp and (child as InteractableProp).action_kind == "zone" and (child as InteractableProp).target_id == target_id:
			return child as InteractableProp
	return null
