extends SceneTree

## Comprehensive headless unit & integration test suite for HINEL v1.10 core, Cortex ML,
## combat rules, progression, save migrations, and content validation.
## Run: godot --headless --path godot --script res://tests/run_tests.gd

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	var tests: Array[String] = [
		"test_rng_determinism",
		"test_condition_eval",
		"test_save_migrations",
		"test_save_v4_transfer_and_conflict",
		"test_dataset_determinism_and_noise",
		"test_prototype_classifier_memorization",
		"test_logistic_classifier_determinism",
		"test_kmeans_clusterer",
		"test_cortex_trainer_and_syntax_modifiers",
		"test_combat_math_seen_vs_unseen",
		"test_active_syntax_actions",
		"test_rewards_once_and_flags",
		"test_shop_and_insight_tree",
		"test_content_validation",
		"test_world_zones_and_atmosphere",
		"test_curriculum_alignment_and_slots",
		"test_pioneer_note_and_chapter2_expressions",
		"test_chapter2_syntax_and_combat_math",
		"test_chapter2_rewards",
		"test_cortex_link_controller",
		"test_chapter3_and_transition_route",
		"test_phase3_bab4_bab5_and_submaps",
		"test_phase4_finale_and_mc_negafront",
		"test_ml_evolution_classifiers_and_skill_tree",
		"test_ml_combat_skills_and_24fps_cadence",
	]

	for t: String in tests:
		var ok: Variant = call(t)
		if ok != true:
			failed += 1
			push_error("FAIL %s: aborted early (runtime error?)" % t)

	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected true" % label)


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])


func test_rng_determinism() -> bool:
	var a: float = Rng.random_at(12345, 7)
	var b: float = Rng.random_at(12345, 7)
	var c: float = Rng.random_at(12345, 8)
	assert_eq(a, b, "rng same seed+cursor identical")
	assert_true(a >= 0.0 and a < 1.0, "rng in [0, 1)")
	assert_true(a != c, "rng advances across cursor")
	assert_eq(Rng.hash_string("nf-syntax"), Rng.hash_string("nf-syntax"), "hash_string stable")
	return true


func test_condition_eval() -> bool:
	var flags: Dictionary = {"seen": true, "level": 3, "chapter": "two"}
	var inv: Dictionary = {"item-repair-kit": 2}
	assert_true(ConditionEval.evaluate({"kind": "flag", "key": "seen"}, flags, inv), "flag truthy")
	assert_true(ConditionEval.evaluate({"kind": "flag", "key": "chapter", "equals": "two"}, flags, inv), "flag equals")
	assert_true(ConditionEval.evaluate({"kind": "gte", "key": "level", "value": 3}, flags, inv), "gte pass")
	assert_true(not ConditionEval.evaluate({"kind": "gte", "key": "level", "value": 4}, flags, inv), "gte fail")
	assert_true(ConditionEval.evaluate({"kind": "hasItem", "itemId": "item-repair-kit", "count": 2}, flags, inv), "hasItem pass")
	assert_true(
		ConditionEval.evaluate(
			{
				"kind": "all",
				"conditions": [
					{"kind": "flag", "key": "seen"},
					{"kind": "not", "condition": {"kind": "flag", "key": "missing"}},
				],
			},
			flags,
			inv
		),
		"nested all+not"
	)

	var empty_syn: Array = []
	var has_fit_syn: Array = ["syntax-fit-train-only"]
	assert_true(not ConditionEval.evaluate({"kind": "hasSyntax", "syntaxId": "syntax-fit-train-only"}, flags, inv, empty_syn), "hasSyntax false before unlock")
	assert_true(ConditionEval.evaluate({"kind": "hasSyntax", "syntaxId": "syntax-fit-train-only"}, flags, inv, has_fit_syn), "hasSyntax true after unlock")
	assert_true(not ConditionEval.evaluate({"kind": "has_syntax", "syntax_id": "syntax-fit-train-only"}, flags, inv, empty_syn), "has_syntax snake_case false before unlock")
	assert_true(ConditionEval.evaluate({"kind": "has_syntax", "syntax_id": "syntax-fit-train-only"}, flags, inv, has_fit_syn), "has_syntax snake_case true after unlock")
	assert_true(
		ConditionEval.evaluate(
			{
				"kind": "all",
				"conditions": [
					{"kind": "hasSyntax", "syntaxId": "syntax-fit-train-only"},
					{"kind": "not", "condition": {"kind": "flag", "key": "story.distrik.authority-crate-opened"}},
				],
			},
			flags,
			inv,
			has_fit_syn
		),
		"hasSyntax recursive inside all+not"
	)
	return true


func test_save_migrations() -> bool:
	var v1: Dictionary = {
		"version": 1,
		"savedAt": 100,
		"player": {"scrap": 5, "xp": 0, "level": 1, "inventory": {}, "flags": {}},
		"robot": CortexState.create_initial_robot(),
		"defeatedEnemyIds": ["scrap-hound"],
		"roomId": "city-district",
		"seed": 42,
	}
	var migrated: Dictionary = SaveManager.migrate_save(v1)
	assert_eq(int(migrated.get("version", 0)), SaveManager.SAVE_VERSION, "v1 migrated to v4")
	assert_eq(str(migrated.get("game_version", "")), "1.40", "game version stamped 1.40")
	assert_eq(int((migrated.get("player", {}) as Dictionary).get("insight", -1)), 0, "v1->v2 adds insight")
	assert_eq(str(migrated.get("zone_id", "")), "distrik_kuningan", "v2->v3 maps city-district to distrik_kuningan")
	assert_true(SaveManager.verify_checksum(migrated), "v3->v4 attaches valid SHA-256 checksum")
	assert_true(SaveManager.migrate_save({"version": 99}).is_empty(), "rejects future save version")
	assert_true(SaveManager.migrate_save(null).is_empty(), "rejects null save")
	return true


func test_save_v4_transfer_and_conflict() -> bool:
	# 1. Explicit v3 -> v4 migration preserves fields & adds sync_meta
	var v3: Dictionary = {
		"version": 3,
		"game_version": "1.10",
		"saved_at": 1700000100,
		"player": {"scrap": 45, "xp": 90, "level": 2, "insight": 2, "inventory": {"item-repair-kit": 1}, "flags": {"story.bab1.intro-seen": true}},
		"robot": CortexState.create_initial_robot(),
		"defeated_enemy_ids": ["scrap-hound"],
		"zone_id": "ruang-mental",
		"player_pos": [1.5, 0.0, -2.0],
		"unlocked_codex": ["generalization", "overfitting"],
		"seed": 77,
	}
	var m4: Dictionary = SaveManager.migrate_save(v3)
	assert_eq(int(m4.get("version", 0)), 4, "v3 migrates cleanly to v4")
	assert_eq(str(m4.get("zone_id", "")), "ruang_mental", "v3->v4 normalizes legacy zone_id")
	assert_eq(str(m4.get("spawn_id", "")), "default", "v3->v4 adds spawn_id")
	assert_true((m4.get("discovered_zones", []) as Array).has("ruang_mental"), "v3->v4 seeds discovered_zones")
	assert_eq(int((m4["player"] as Dictionary).get("scrap", 0)), 45, "v3->v4 preserves scrap")
	var meta: Dictionary = m4.get("sync_meta", {}) as Dictionary
	assert_true(not str(meta.get("save_uuid", "")).is_empty(), "v4 generates save_uuid")
	assert_eq(int(meta.get("updated_at_unix", 0)), 1700000100, "v4 preserves v3 saved_at timestamp")
	assert_true(SaveManager.verify_checksum(m4), "v4 checksum verifies cleanly")

	# 2. Tamper detection rejects altered state
	var tampered: Dictionary = m4.duplicate(true)
	(tampered["player"] as Dictionary)["scrap"] = 9999
	assert_true(not SaveManager.verify_checksum(tampered), "checksum catches tampered scrap value")
	assert_true(SaveManager.migrate_save(tampered).is_empty(), "migrate_save rejects tampered v4 save")

	# 3. Portable Transfer Code (gzip + Base64) round-trip
	var code: String = SaveManager.encode_transfer_code(m4)
	assert_true(code.begins_with(SaveManager.TRANSFER_PREFIX), "transfer code starts with HINEL4:")
	var decoded: Dictionary = SaveManager.decode_transfer_code(code)
	assert_true(not decoded.is_empty(), "transfer code decodes cleanly")
	assert_eq(int((decoded["player"] as Dictionary).get("scrap", 0)), 45, "transfer code preserves scrap")
	assert_eq(str((decoded["sync_meta"] as Dictionary).get("save_uuid", "")), str(meta.get("save_uuid", "")), "transfer code preserves save_uuid")
	assert_true(SaveManager.decode_transfer_code("HINEL4:not-valid-base64!!!").is_empty(), "rejects malformed transfer code")
	assert_true(SaveManager.decode_transfer_code("BADPREFIX:abc").is_empty(), "rejects wrong prefix")

	# 4. Timestamp & conflict resolution (PC <-> Mobile)
	var base_state: Dictionary = {
		"player": CortexState.create_initial_player(),
		"robot": CortexState.create_initial_robot(),
		"defeated_enemy_ids": [],
		"zone_id": "bengkel-hinel",
		"player_pos": [0.0, 0.0, 2.0],
		"unlocked_codex": ["generalization"],
		"seed": 11,
	}
	var save_pc: Dictionary = SaveManager.to_save_data(base_state, "slot-shared-uuid", "pc")
	(save_pc["sync_meta"] as Dictionary)["updated_at_unix"] = 1000
	assert_eq(str(SaveManager.compare_saves(save_pc, save_pc.duplicate(true))["status"]), "equal", "identical checksums compare equal")

	var newer_state: Dictionary = base_state.duplicate(true)
	(newer_state["player"] as Dictionary)["scrap"] = 80
	var save_mobile: Dictionary = SaveManager.to_save_data(newer_state, "slot-shared-uuid", "mobile")
	(save_mobile["sync_meta"] as Dictionary)["updated_at_unix"] = 2000
	assert_eq(str(SaveManager.compare_saves(save_pc, save_mobile)["status"]), "remote_newer", "newer remote timestamp resolves remote_newer")
	assert_eq(str(SaveManager.compare_saves(save_mobile, save_pc)["status"]), "local_newer", "newer local timestamp resolves local_newer")

	var divergent_mobile: Dictionary = SaveManager.to_save_data(newer_state, "slot-other-uuid", "mobile")
	(divergent_mobile["sync_meta"] as Dictionary)["updated_at_unix"] = 2000
	assert_eq(str(SaveManager.compare_saves(save_pc, divergent_mobile)["status"]), "conflict", "different save_uuid resolves conflict")
	assert_eq(str(SaveManager.compare_saves({}, save_mobile)["status"]), "remote_newer", "empty local resolves remote_newer")
	return true


func test_dataset_determinism_and_noise() -> bool:
	var ds1: Dictionary = CortexDataset.generate_binary(7, "nf-syntax", 100)
	var ds2: Dictionary = CortexDataset.generate_binary(7, "nf-syntax", 100)
	assert_eq((ds1["train"] as Array).size(), 70, "70% train split")
	assert_eq((ds1["validation"] as Array).size(), 30, "30% val split")
	assert_eq((ds1["train"][0] as Dictionary)["features"], (ds2["train"][0] as Dictionary)["features"], "dataset deterministic")

	var noisy_count: int = 0
	for s_var: Variant in ds1["train"]:
		if bool((s_var as Dictionary).get("noisy", false)):
			noisy_count += 1
	assert_true(noisy_count > 0, "train split includes label noise")
	return true


func test_prototype_classifier_memorization() -> bool:
	var ds: Dictionary = CortexDataset.generate_binary(42, "nf-shifter")
	var clf: PrototypeClassifier = PrototypeClassifier.new()
	clf.fit(ds["train"])
	var gen_m: Dictionary = CortexMetrics.compute(ds, clf, 0.0)
	var mem_m: Dictionary = CortexMetrics.compute(ds, clf, 1.0)
	assert_true(float(mem_m["train_accuracy"]) >= float(gen_m["train_accuracy"]), "memorization raises train accuracy")
	assert_true(float(mem_m["generalization_gap"]) > float(gen_m["generalization_gap"]), "memorization widens generalization gap")
	return true


func test_logistic_classifier_determinism() -> bool:
	var ds: Dictionary = CortexDataset.generate_binary(42, "nf-syntax")
	var clf_a: LogisticClassifier = LogisticClassifier.new()
	var clf_b: LogisticClassifier = LogisticClassifier.new()
	clf_a.fit(ds["train"], 24, 1.0, 0.1)
	clf_b.fit(ds["train"], 24, 1.0, 0.1)
	assert_eq(clf_a.weights, clf_b.weights, "logistic weights deterministic")
	var m: Dictionary = CortexMetrics.compute(ds, clf_a, 0.0)
	assert_true(float(m["validation_accuracy"]) >= 0.7, "logistic generalizes well on clean val set")
	return true


func test_kmeans_clusterer() -> bool:
	var ds: Dictionary = CortexDataset.generate_clusters(19, "nf-shifter", 90, 3)
	var km1: KMeansClusterer = KMeansClusterer.new()
	var km2: KMeansClusterer = KMeansClusterer.new()
	var r1: Dictionary = km1.fit(ds["samples"], 3, 12, 19)
	var r2: Dictionary = km2.fit(ds["samples"], 3, 12, 19)
	assert_eq((r1["centroids"] as Array).size(), 3, "kmeans produces 3 centroids")
	assert_eq(float(r1["inertia"]), float(r2["inertia"]), "kmeans deterministic inertia")
	assert_true(float(r1["inertia"]) > 0.0, "kmeans finite positive inertia")
	return true


func test_cortex_trainer_and_syntax_modifiers() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	var base_cortex: Dictionary = CortexState.create_initial_cortex()
	var t_plain: Dictionary = CortexTrainer.train_cortex(base_cortex, "nf-syntax", 42, {})
	var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(["syntax-split-bersih"], db.syntax_by_id)
	assert_true(float(mods["regularization_bonus"]) > 0.0, "split_bersih adds regularization bonus")

	var t_reg: Dictionary = base_cortex.duplicate(true)
	var t_unreg: Dictionary = base_cortex.duplicate(true)
	for _i in 4:
		t_reg = CortexTrainer.train_cortex(t_reg, "nf-syntax", 42, mods)
		t_unreg = CortexTrainer.train_cortex(t_unreg, "nf-syntax", 42, {})
	assert_true(
		float((t_reg["metrics"] as Dictionary)["generalization_gap"]) <= float((t_unreg["metrics"] as Dictionary)["generalization_gap"]),
		"regularized syntax curbs generalization gap"
	)
	return true


func test_combat_math_seen_vs_unseen() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	var robot: Dictionary = CortexState.create_initial_robot()
	robot["cortex"]["status"] = "overfit"
	robot["cortex"]["metrics"]["train_accuracy"] = 0.96
	robot["cortex"]["metrics"]["validation_accuracy"] = 0.45
	var enemy: Dictionary = db.enemies_by_id["nf-syntax"]
	var dmg_seen: Dictionary = CombatMath.compute_player_damage(robot, enemy, true, db.techniques_by_id)
	var dmg_unseen: Dictionary = CombatMath.compute_player_damage(robot, enemy, false, db.techniques_by_id)
	assert_true(int(dmg_seen["damage"]) > int(dmg_unseen["damage"]), "overfit deals less damage on unseen variants")
	return true


func test_active_syntax_actions() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	var robot: Dictionary = CortexState.create_initial_robot()
	robot["unlocked_syntax"] = ["syntax-early-stop", "syntax-split-bersih", "syntax-keys-of-regression"]
	robot["equipped_syntax"] = ["syntax-early-stop"]
	robot["cortex"]["epochs_trained"] = 40
	var res: Dictionary = SyntaxActions.apply_active_syntax(robot, "syntax-early-stop", "nf-syntax", 42, db.syntax_by_id)
	assert_true(bool(res["ok"]), "early_stop executes cleanly")
	var next_robot: Dictionary = res["robot"]
	assert_true(bool((next_robot["cortex"] as Dictionary)["early_stopped"]), "early_stop sets checkpoint flag")
	assert_eq(int(next_robot["compute"]), 5, "active syntax costs 1 compute")
	return true


func test_rewards_once_and_flags() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	var state: Dictionary = {
		"player": CortexState.create_initial_player(),
		"robot": CortexState.create_initial_robot(),
		"defeated_enemy_ids": [],
		"unlocked_codex": ["generalization"],
	}
	var enemy: Dictionary = db.enemies_by_id["nf-syntax"]
	var first: Dictionary = RewardResolver.apply_victory_rewards(state, enemy, false)
	var s1: Dictionary = first["state"]
	assert_true(bool((s1["player"]["flags"] as Dictionary).get("story.bab1.syntax-defeated", false)), "sets rewardFlag")
	assert_true((s1["robot"]["unlocked_techniques"] as Array).has("tech-analisis"), "grants technique")
	assert_true((s1["robot"]["equipped_syntax"] as Array).has("syntax-split-bersih"), "grants syntax")

	var second: Dictionary = RewardResolver.apply_victory_rewards(s1, enemy, true)
	var s2: Dictionary = second["state"]
	assert_eq(int(s2["player"]["scrap"]), int(s1["player"]["scrap"]), "rewards granted only once")
	return true


func test_shop_and_insight_tree() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	var player: Dictionary = CortexState.create_initial_player()
	var robot: Dictionary = CortexState.create_initial_robot()
	var buy_res: Dictionary = ShopSystem.buy_item(player, "item-compute-cell", db.items_by_id)
	assert_true(bool(buy_res["ok"]), "can buy compute cell in shop")
	player = buy_res["player"]
	assert_eq(int((player["inventory"] as Dictionary).get("item-compute-cell", 0)), 1, "compute cell enters inventory")

	var tech_res: Dictionary = TechniqueTree.purchase("research-kalibrasi", player, robot)
	assert_true(bool(tech_res["ok"]), "can spend insight on tech-kalibrasi")
	robot = tech_res["robot"]
	assert_true((robot["unlocked_techniques"] as Array).has("tech-kalibrasi"), "tech-kalibrasi unlocked")
	return true


func test_content_validation() -> bool:
	var errs: Array[String] = ContentValidator.validate_all()
	for e: String in errs:
		push_error("ContentValidator: %s" % e)
	assert_eq(errs.size(), 0, "all English Chapter 1 content valid")
	# Every character points to an animated portrait sheet (zero 8-bit portrait photos)
	var db: ContentDB = ContentDB.new()
	db.load_all()
	for c_var: Variant in db.characters:
		var c: Dictionary = c_var as Dictionary
		var p: String = str(c.get("portrait", ""))
		assert_true(p.begins_with("res://assets/portraits_3d/"), "character '%s' uses 3D-baked portrait sheet" % str(c.get("id", "")))
		assert_true(FileAccess.file_exists(p), "3D portrait sheet exists for '%s'" % str(c.get("id", "")))
	# The 20 modelled characters (Hinel included) ship a skinned low-poly model and its portrait sheet
	var manifest: Dictionary = RigModel.manifest()
	assert_eq(manifest.size(), 20, "20 character models including Hinel")
	for cid: String in manifest:
		var entry: Dictionary = manifest[cid]
		assert_true(RigModel.has_model(cid), "'%s' model is imported" % cid)
		assert_true(int(entry.get("tris", 0)) > 2000 and int(entry.get("tris", 0)) <= 12000, "'%s' stays inside the low-poly budget" % cid)
		assert_eq(int(entry.get("open_solid_edges", -1)), 0, "'%s' solid parts are watertight" % cid)
		for slot: String in ["albedo", "normal", "orm", "mask"]:
			assert_true(ResourceLoader.exists("res://assets/characters3d/%s_%s.png" % [cid, slot]), "'%s' has its %s map" % [cid, slot])
		assert_true(db.characters_by_id.has(cid), "'%s' has a character entry" % cid)
		var face: Texture2D = load(str((db.characters_by_id.get(cid, {}) as Dictionary).get("portrait", ""))) as Texture2D
		assert_true(face != null and face.get_width() == 1536 and face.get_height() == 1536, "'%s' portrait sheet is 6x6" % cid)
	return true


func test_world_zones_and_atmosphere() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	assert_eq(db.zones.size(), 28, "zones.json defines 8 main regions + 4 transitional routes + 16 sub-maps")
	assert_eq(db.resolve_zone_id("distrik-kuningan"), "distrik_kuningan", "legacy hyphen zone id resolves")
	assert_eq(db.resolve_zone_id("unknown-place"), "bengkel_hinel", "unknown zone falls back to hub")
	var implemented: int = 0
	for z_var: Variant in db.zones:
		var z: Dictionary = z_var as Dictionary
		var prof: Resource = load(str(z.get("atmosphere_profile_path", "")))
		assert_true(prof is BiomeAtmosphereProfile, "atmosphere profile loads for '%s'" % str(z.get("id", "")))
		if prof is BiomeAtmosphereProfile:
			assert_eq((prof as BiomeAtmosphereProfile).zone_id, str(z.get("parent_zone", z.get("id", ""))), "profile zone_id matches '%s'" % str(z.get("id", "")))
		if bool(z.get("implemented", false)):
			implemented += 1
	assert_eq(implemented, 28, "All 28/28 zones implemented")
	var sub_counts: Dictionary = {}
	for z_var: Variant in db.zones:
		var z: Dictionary = z_var as Dictionary
		var parent: String = str(z.get("parent_zone", ""))
		if parent.is_empty():
			continue
		sub_counts[parent] = int(sub_counts.get(parent, 0)) + 1
		assert_true(PainterlyScenery.THEMES.has(str(z.get("scenery", ""))), "sub-map '%s' has a scenery theme" % str(z.get("id", "")))
		assert_true(db.dialogues_by_id.has(str((z.get("sub", {}) as Dictionary).get("lore_id", ""))), "sub-map '%s' has its lore dialogue" % str(z.get("id", "")))
	assert_eq(sub_counts.size(), 8, "every main region has sub-maps")
	for parent: String in sub_counts:
		assert_eq(int(sub_counts[parent]), 2, "'%s' has two sub-maps" % parent)
	assert_eq(ForgeProps.WANTED_PIONEERS.size(), 5, "Benteng Besi features 5 Wanted ML pioneers")
	assert_true(not FileAccess.file_exists("res://assets/ui/world_map_hinel.jpg"), "No AI-illustrated world map image present")
	assert_eq(WorldMapDiorama3D.REGION_POSITIONS.size(), 12, "3D World Map Diorama defines all 12 region & route anchors")
	var forest: BiomeAtmosphereProfile = load("res://world/atmosphere/profiles/hutan_keputusan.tres") as BiomeAtmosphereProfile
	var peak: BiomeAtmosphereProfile = load("res://world/atmosphere/profiles/puncak_gradien.tres") as BiomeAtmosphereProfile
	assert_true(peak.wind_strength > forest.wind_strength, "Puncak Gradien has the strongest wind")

	# Save persists current_zone_id + spawn_id + discovered_zones and round-trips through disk
	var st: Dictionary = {
		"player": CortexState.create_initial_player(),
		"robot": CortexState.create_initial_robot(),
		"defeated_enemy_ids": [],
		"zone_id": "distrik-kuningan",
		"spawn_id": "from_mental",
		"discovered_zones": ["bengkel_hinel", "distrik-kuningan"],
		"player_pos": [1.0, 0.0, 2.0],
		"unlocked_codex": ["generalization"],
		"seed": 5,
	}
	var tmp: String = "user://hinel_zone_test.json"
	SaveManager.save_to_disk(st, tmp)
	var back: Dictionary = SaveManager.load_from_disk(tmp)
	assert_eq(str(back.get("current_zone_id", "")), "distrik_kuningan", "save persists normalized current_zone_id")
	assert_eq(str(back.get("spawn_id", "")), "from_mental", "save persists spawn_id")
	assert_eq((back.get("discovered_zones", []) as Array).size(), 2, "save dedupes discovered_zones")
	SaveManager.clear_save(tmp)

	# Legacy-layout v4 saves (pre-world-map checksum) still load and get upgraded
	var legacy: Dictionary = st.duplicate(true)
	legacy.erase("spawn_id")
	legacy.erase("discovered_zones")
	legacy["version"] = 4
	legacy["sync_meta"] = {"save_uuid": "legacy-uuid", "updated_at_unix": 10, "last_platform": "pc", "checksum": SaveManager.compute_legacy_checksum(legacy)}
	var up: Dictionary = SaveManager.migrate_save(legacy)
	assert_true(not up.is_empty(), "legacy v4 save accepted")
	assert_eq(str(up.get("zone_id", "")), "distrik_kuningan", "legacy v4 zone id normalized")
	assert_true(SaveManager.verify_checksum(up), "legacy v4 save re-checksummed")
	return true


func test_curriculum_alignment_and_slots() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	assert_eq(db.curriculum.size(), 12, "curriculum aligns all 8 regions + 4 transitional sub-maps")
	var expected_zones: Array[String] = [
		"bengkel_hinel",
		"distrik_kuningan",
		"ruang_mental",
		"pelabuhan_data",
		"jalur_kabut_akar",
		"hutan_keputusan",
		"jalur_lereng_angin",
		"puncak_gradien",
		"jalur_abu_besi",
		"benteng_besi",
		"jalur_celah_frontal",
		"pusat_frontal",
	]
	for idx: int in expected_zones.size():
		var slot: Dictionary = db.curriculum[idx] as Dictionary
		assert_eq(str(slot.get("zoneId", "")), expected_zones[idx], "curriculum[%d] zoneId matches %s" % [idx, expected_zones[idx]])

	var ch2_slot: Dictionary = db.curriculum[3] as Dictionary
	var ch2_topic: String = str(ch2_slot.get("topic", "")).to_lower()
	assert_true(ch2_topic.contains("data cleaning"), "Chapter 2 topic covers Data Cleaning")
	assert_true(ch2_topic.contains("missing values"), "Chapter 2 topic covers Missing Values/NaN")
	assert_true(ch2_topic.contains("outliers"), "Chapter 2 topic covers Outliers")
	assert_true(ch2_topic.contains("feature scaling"), "Chapter 2 topic covers Feature Scaling")
	assert_true(ch2_topic.contains("data leakage"), "Chapter 2 topic covers Data Leakage")
	assert_true(ch2_topic.contains("precision/recall/f1"), "Chapter 2 topic covers Precision/Recall/F1")

	var s_intro: Dictionary = CurriculumSystem.get_current_slot(db.curriculum, 1, {"story.bab1.intro-seen": true})
	assert_eq(str(s_intro.get("zoneId", "")), "ruang_mental", "intro-seen resolves Chapter 1 slot (ruang_mental)")
	assert_eq(str(s_intro.get("slot", "")), "Chapter 1: Beep Bop", "intro-seen preserves Chapter 1 slot label")

	var s_bab1: Dictionary = CurriculumSystem.get_current_slot(db.curriculum, 1, {"story.bab1.intro-seen": true, "story.bab1.complete": true})
	assert_eq(str(s_bab1.get("zoneId", "")), "pelabuhan_data", "bab1.complete advances to pelabuhan_data")

	var s_bab2: Dictionary = CurriculumSystem.get_current_slot(db.curriculum, 1, {"story.bab1.complete": true, "story.bab2.complete": true})
	assert_eq(str(s_bab2.get("zoneId", "")), "hutan_keputusan", "bab2.complete advances to hutan_keputusan")

	var s_bab3: Dictionary = CurriculumSystem.get_current_slot(db.curriculum, 1, {"story.bab2.complete": true, "story.bab3.complete": true})
	assert_eq(str(s_bab3.get("zoneId", "")), "puncak_gradien", "bab3.complete advances to puncak_gradien")

	var s_bab4: Dictionary = CurriculumSystem.get_current_slot(db.curriculum, 1, {"story.bab3.complete": true, "story.bab4.complete": true})
	assert_eq(str(s_bab4.get("zoneId", "")), "benteng_besi", "bab4.complete advances to benteng_besi")

	var s_bab5: Dictionary = CurriculumSystem.get_current_slot(db.curriculum, 1, {"story.bab4.complete": true, "story.bab5.complete": true})
	assert_eq(str(s_bab5.get("zoneId", "")), "pusat_frontal", "bab5.complete advances to pusat_frontal")
	return true


func test_pioneer_note_and_chapter2_expressions() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	assert_true(db.dialogues_by_id.has("pelabuhan-pioneer-note-1"), "pelabuhan-pioneer-note-1 graph exists")
	var note_graph: Dictionary = db.dialogues_by_id["pelabuhan-pioneer-note-1"] as Dictionary
	var note_nodes: Dictionary = note_graph.get("nodes", {}) as Dictionary
	var combined_note: String = ""
	for nid_var: Variant in note_nodes.keys():
		var node: Dictionary = note_nodes[nid_var] as Dictionary
		if str(node.get("type", "")) == "line":
			combined_note += " " + str(node.get("text", ""))
	assert_true(combined_note.contains("Vision Archive"), "Pioneer Note #1 contains Vision Archive stamp")
	assert_true(not combined_note.to_lower().contains("fei-fei"), "Pioneer Note #1 does not name Fei-Fei Li")

	var ch2_graphs: Array[String] = [
		"pelabuhan-arrival",
		"pelabuhan-nora-intro",
		"pelabuhan-nora-followup",
		"pelabuhan-sludge-intro",
		"pelabuhan-sludge-defeat",
		"pelabuhan-pioneer-note-1",
		"pelabuhan-leakage-intro",
		"pelabuhan-leakage-defeat",
		"distrik-authority-crate",
	]
	for gid: String in ch2_graphs:
		assert_true(db.dialogues_by_id.has(gid), "Chapter 2 dialogue '%s' exists" % gid)
		var g: Dictionary = db.dialogues_by_id[gid] as Dictionary
		var nodes: Dictionary = g.get("nodes", {}) as Dictionary
		for nid_var: Variant in nodes.keys():
			var node: Dictionary = nodes[nid_var] as Dictionary
			var ntype: String = str(node.get("type", ""))
			if ntype == "line":
				var expr: String = str(node.get("expression", ""))
				assert_true(ContentValidator.VALID_EXPRESSIONS.has(expr), "Dialogue %s/%s valid expression '%s'" % [gid, str(nid_var), expr])
				assert_true(not str(node.get("text", "")).to_lower().contains("fei-fei"), "Dialogue %s/%s withholds Fei-Fei Li" % [gid, str(nid_var)])
			elif ntype == "choice" and node.has("expression"):
				var cexpr: String = str(node.get("expression", ""))
				assert_true(ContentValidator.VALID_EXPRESSIONS.has(cexpr), "Dialogue %s/%s valid choice expression '%s'" % [gid, str(nid_var), cexpr])

	assert_true(db.banters.size() >= 7, "banter.json defines at least 7 Cortex Link banters")
	for b_var: Variant in db.banters:
		var b: Dictionary = b_var as Dictionary
		var bid: String = str(b.get("id", ""))
		for l_var: Variant in b.get("lines", []):
			var line: Dictionary = l_var as Dictionary
			var lexpr: String = str(line.get("expression", ""))
			assert_true(ContentValidator.VALID_EXPRESSIONS.has(lexpr), "Banter '%s' valid expression '%s'" % [bid, lexpr])
	return true


func test_chapter2_syntax_and_combat_math() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	var robot: Dictionary = CortexState.create_initial_robot()
	robot["unlocked_syntax"] = ["syntax-impute-guard", "syntax-fit-train-only"]
	robot["equipped_syntax"] = ["syntax-impute-guard", "syntax-fit-train-only"]
	robot["cortex"]["outlier_disruption"] = true
	robot["cortex"]["mirage_penalty"] = true
	var start_reg: float = float((robot["cortex"]["config"] as Dictionary).get("regularization", 0.1))

	var res_imp: Dictionary = SyntaxActions.apply_active_syntax(robot, "syntax-impute-guard", "nf-sludge-mire", 42, db.syntax_by_id)
	assert_true(bool(res_imp["ok"]), "impute_guard() executes cleanly")
	var r_imp: Dictionary = res_imp["robot"] as Dictionary
	var c_imp: Dictionary = r_imp["cortex"] as Dictionary
	assert_true(bool(c_imp.get("impute_shield", false)), "impute_guard() sets impute_shield")
	assert_true(not bool(c_imp.get("outlier_disruption", true)), "impute_guard() clears outlier_disruption")
	assert_true(is_equal_approx(float((c_imp["config"] as Dictionary).get("regularization", 0.0)), start_reg + 0.10), "impute_guard() adds +0.10 regularization")
	assert_eq(int(r_imp["compute"]), 5, "impute_guard() costs 1 Compute")

	var res_fit: Dictionary = SyntaxActions.apply_active_syntax(r_imp, "syntax-fit-train-only", "nf-leakage-illusionist", 42, db.syntax_by_id)
	assert_true(bool(res_fit["ok"]), "fit_train_only() executes cleanly")
	var r_fit: Dictionary = res_fit["robot"] as Dictionary
	var c_fit: Dictionary = r_fit["cortex"] as Dictionary
	assert_true(bool(c_fit.get("leakage_guarded", false)), "fit_train_only() sets leakage_guarded")
	assert_true(not bool(c_fit.get("mirage_penalty", true)), "fit_train_only() clears mirage_penalty")
	assert_true(is_equal_approx(float((c_fit["config"] as Dictionary).get("regularization", 0.0)), start_reg + 0.20), "fit_train_only() adds +0.10 regularization")
	assert_eq(int(r_fit["compute"]), 4, "fit_train_only() costs 1 Compute")

	CortexTrainer.clear_combat_modifiers(c_fit)
	assert_true(not c_fit.has("impute_shield") and not c_fit.has("outlier_disruption") and not c_fit.has("leakage_guarded") and not c_fit.has("mirage_penalty"), "clear_combat_modifiers strips transient combat keys")

	# CombatMath Chapter 2 helpers & accuracy_penalty clamping
	var c_robot: Dictionary = CortexState.create_initial_robot()
	c_robot["cortex"]["status"] = "balanced"
	c_robot["cortex"]["metrics"]["train_accuracy"] = 0.80
	c_robot["cortex"]["metrics"]["validation_accuracy"] = 0.80
	var enemy: Dictionary = db.enemies_by_id["nf-sludge-mire"] as Dictionary
	var dmg_clean: Dictionary = CombatMath.compute_player_damage(c_robot, enemy, false, db.techniques_by_id, 1.0, 0.0)
	var dmg_pen: Dictionary = CombatMath.compute_player_damage(c_robot, enemy, false, db.techniques_by_id, 1.0, 0.22)
	var dmg_clamped: Dictionary = CombatMath.compute_player_damage(c_robot, enemy, false, db.techniques_by_id, 1.0, 2.50)
	assert_true(is_equal_approx(float(dmg_clean["accuracy"]), 0.80), "unpenalized accuracy is 0.80")
	assert_true(is_equal_approx(float(dmg_pen["accuracy"]), 0.58), "accuracy_penalty 0.22 lowers accuracy to 0.58")
	assert_true(int(dmg_pen["damage"]) < int(dmg_clean["damage"]), "accuracy_penalty reduces player damage")
	assert_true(is_equal_approx(float(dmg_clamped["accuracy"]), 0.05), "excessive accuracy_penalty clamps to 0.05 floor")

	assert_true(is_equal_approx(CombatMath.data_shard_multiplier([], db.techniques_by_id), 1.0), "data_shard_multiplier is 1.0 without technique")
	assert_true(is_equal_approx(CombatMath.data_shard_multiplier(["tech-clean-manifest"], db.techniques_by_id), 1.08), "data_shard_multiplier is 1.08 with tech-clean-manifest")
	assert_true(not CombatMath.has_false_score_immunity([], db.techniques_by_id), "false_score_immunity false without technique")
	assert_true(CombatMath.has_false_score_immunity(["tech-clean-manifest"], db.techniques_by_id), "false_score_immunity true with tech-clean-manifest")
	return true


func test_chapter2_rewards() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	var state: Dictionary = {
		"player": CortexState.create_initial_player(),
		"robot": CortexState.create_initial_robot(),
		"defeated_enemy_ids": [],
		"unlocked_codex": ["generalization"],
	}

	var sludge_enemy: Dictionary = db.enemies_by_id["nf-sludge-mire"] as Dictionary
	var res1: Dictionary = RewardResolver.apply_victory_rewards(state, sludge_enemy, false)
	var s1: Dictionary = res1["state"] as Dictionary
	assert_true(bool((s1["player"]["flags"] as Dictionary).get("story.bab2.sludge-defeated", false)), "nf-sludge-mire sets story.bab2.sludge-defeated")
	assert_true((s1["robot"]["unlocked_syntax"] as Array).has("syntax-impute-guard"), "nf-sludge-mire unlocks syntax-impute-guard")
	assert_true((s1["unlocked_codex"] as Array).has("data-cleaning"), "nf-sludge-mire unlocks data-cleaning codex")
	assert_eq(int((s1["player"]["inventory"] as Dictionary).get("item-compute-cell", 0)), 1, "nf-sludge-mire grants item-compute-cell")

	var leakage_enemy: Dictionary = db.enemies_by_id["nf-leakage-illusionist"] as Dictionary
	var res2: Dictionary = RewardResolver.apply_victory_rewards(s1, leakage_enemy, false)
	var s2: Dictionary = res2["state"] as Dictionary
	assert_true(bool((s2["player"]["flags"] as Dictionary).get("story.bab2.leakage-defeated", false)), "nf-leakage-illusionist sets story.bab2.leakage-defeated")
	assert_true((s2["robot"]["unlocked_syntax"] as Array).has("syntax-fit-train-only"), "nf-leakage-illusionist unlocks syntax-fit-train-only")
	assert_true((s2["robot"]["unlocked_techniques"] as Array).has("tech-clean-manifest"), "nf-leakage-illusionist unlocks tech-clean-manifest")
	assert_true((s2["unlocked_codex"] as Array).has("data-leakage"), "nf-leakage-illusionist unlocks data-leakage codex")
	assert_true((s2["unlocked_codex"] as Array).has("precision-recall-f1"), "nf-leakage-illusionist unlocks precision-recall-f1 codex")
	return true


func test_cortex_link_controller() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	var link: CortexLink = CortexLink.new()
	var player_state: Dictionary = CortexState.create_initial_player()
	(player_state["flags"] as Dictionary)["story.bab2.arrival-seen"] = true

	var started_ids: Array[String] = []
	var ended_ids: Array[String] = []
	link.banter_started.connect(func(bid: String, _lines: Array) -> void: started_ids.append(bid))
	link.banter_ended.connect(func(bid: String) -> void: ended_ids.append(bid))

	# 1. zone_enter triggers banter-pelabuhan-mist and sets one-shot flag
	link.set_test_context(db.banters, player_state, [], "pelabuhan_data", false)
	link.on_zone_entered("pelabuhan_data")
	assert_true(link.is_active(), "zone_enter starts matching banter")
	assert_eq(link.active_banter_id, "banter-pelabuhan-mist", "pelabuhan_data triggers banter-pelabuhan-mist")
	assert_true(bool((player_state["flags"] as Dictionary).get("banter.seen.banter-pelabuhan-mist", false)), "one-shot banter persists banter.seen.<id>")
	for _i: int in 4:
		link.advance_line()
	assert_true(not link.is_active(), "banter completes after advancing all lines")
	assert_true(ended_ids.has("banter-pelabuhan-mist"), "banter_ended emitted")

	# Re-entering does not re-trigger one-shot banter
	link.on_zone_entered("pelabuhan_data")
	assert_true(not link.is_active(), "one-shot banter does not repeat after seen")

	# 2. Nora crew banter gated on story.bab2.nora-joined
	link.set_test_context(db.banters, player_state, [], "distrik_kuningan", false)
	link.on_zone_entered("distrik_kuningan")
	assert_true(not link.is_active(), "banter-nora-crate-hint gated off before story.bab2.nora-joined")

	(player_state["flags"] as Dictionary)["story.bab2.nora-joined"] = true
	link.on_zone_entered("distrik_kuningan")
	assert_eq(link.active_banter_id, "banter-nora-crate-hint", "banter-nora-crate-hint fires after story.bab2.nora-joined")
	link.dismiss()

	# 3. Queueing while blocked (DialogueRunner.is_active() / GameState.in_battle) and flushing after
	link.set_test_context(db.banters, player_state, [], "pelabuhan_data", true)
	(player_state["flags"] as Dictionary)["story.bab2.sludge-defeated"] = true
	link.on_flag_set("story.bab2.sludge-defeated", true)
	assert_true(not link.is_active(), "flag_set banter does not interrupt while blocked")
	assert_eq(link.pending_queue.size(), 1, "blocked banter queued cleanly")

	link.set_test_context(db.banters, player_state, [], "pelabuhan_data", false)
	link.flush_queue()
	assert_true(link.is_active() and link.active_banter_id == "banter-pelabuhan-sludge-after", "queued flag_set banter flushes when unblocked")
	link.dismiss()

	# 4. overfit_warning trigger fires banter-overfit-check
	link.on_overfit_warning("pelabuhan_data")
	assert_true(link.is_active() and link.active_banter_id == "banter-overfit-check", "overfit_warning triggers banter-overfit-check")
	link.clear()
	assert_true(not link.is_active() and link.pending_queue.is_empty(), "clear() resets active & queued banter")
	link.clear_test_context()
	return true


func test_chapter3_and_transition_route() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()

	# 1. Transitional sub-map jalur_kabut_akar connects pelabuhan_data <-> hutan_keputusan
	var pel: Dictionary = db.get_zone("pelabuhan_data")
	var route: Dictionary = db.get_zone("jalur_kabut_akar")
	var hut: Dictionary = db.get_zone("hutan_keputusan")
	assert_true(not route.is_empty(), "jalur_kabut_akar exists in zones.json")
	var pel_east: String = ""
	for p_var: Variant in pel.get("portals", []):
		if str((p_var as Dictionary).get("id", "")) == "to-hutan":
			pel_east = str((p_var as Dictionary).get("target_zone", ""))
	assert_eq(pel_east, "jalur_kabut_akar", "pelabuhan_data east portal routes through jalur_kabut_akar")
	var hut_west: String = ""
	for p_var: Variant in hut.get("portals", []):
		if str((p_var as Dictionary).get("id", "")) == "back-pelabuhan":
			hut_west = str((p_var as Dictionary).get("target_zone", ""))
	assert_eq(hut_west, "jalur_kabut_akar", "hutan_keputusan west portal routes through jalur_kabut_akar")

	# 2. Pioneer Note #2 uses [CONVOLUTION FORGE] and withholds Yann LeCun's name
	var note2: Dictionary = db.dialogues_by_id.get("hutan-pioneer-note-2", {}) as Dictionary
	assert_true(not note2.is_empty(), "hutan-pioneer-note-2 dialogue exists")
	var note2_blob: String = JSON.stringify(note2).to_lower()
	assert_true(note2_blob.contains("convolution forge"), "Pioneer Note #2 has Convolution Forge stamp")
	assert_true(not note2_blob.contains("lecun"), "Pioneer Note #2 withholds Yann LeCun until Chapter 5")

	# 3. Valid expression tags across all Chapter 3 + route + Bob memory dialogues
	var valid_exprs: Array[String] = ["neutral", "smile", "sad", "worried", "determined", "surprised"]
	var ch3_dlgs: Array[String] = [
		"jalur-border-marker",
		"hutan-tala-intro",
		"hutan-hubris-mistake",
		"hutan-briar-intro",
		"hutan-briar-defeat",
		"hutan-pioneer-note-2",
		"hutan-splintered-intro",
		"hutan-splintered-defeat",
		"mental-bob-memory",
	]
	for did: String in ch3_dlgs:
		assert_true(db.dialogues_by_id.has(did), "dialogue '%s' exists" % did)
		var nodes: Dictionary = (db.dialogues_by_id[did] as Dictionary).get("nodes", {}) as Dictionary
		for nid_var: Variant in nodes.keys():
			var node: Dictionary = nodes[nid_var] as Dictionary
			var expr: String = str(node.get("expression", ""))
			if not expr.is_empty():
				assert_true(valid_exprs.has(expr), "dialogue '%s'.'%s' uses valid expression '%s'" % [did, str(nid_var), expr])

	# 4. Syntax actions prune_depth() & ensemble_vote(3)
	var robot: Dictionary = CortexState.create_initial_robot()
	robot["compute"] = 10
	robot["unlocked_syntax"] = ["syntax-prune-depth", "syntax-ensemble-vote"]
	robot["equipped_syntax"] = ["syntax-prune-depth", "syntax-ensemble-vote"]
	var cortex: Dictionary = robot["cortex"] as Dictionary
	cortex["branch_overflow"] = true
	cortex["variance_conflict"] = true
	var p_res: Dictionary = SyntaxActions.apply_active_syntax(robot, "syntax-prune-depth", "binary", 42, db.syntax_by_id)
	assert_true(bool(p_res["ok"]), "prune_depth() executes cleanly")
	var r2: Dictionary = p_res["robot"] as Dictionary
	assert_true(bool((r2["cortex"] as Dictionary).get("depth_pruned", false)), "prune_depth() sets depth_pruned")
	assert_true(not bool((r2["cortex"] as Dictionary).get("branch_overflow", true)), "prune_depth() clears branch_overflow")
	var e_res: Dictionary = SyntaxActions.apply_active_syntax(r2, "syntax-ensemble-vote", "clusters", 42, db.syntax_by_id)
	assert_true(bool(e_res["ok"]), "ensemble_vote(3) executes cleanly")
	var r3: Dictionary = e_res["robot"] as Dictionary
	assert_true(bool((r3["cortex"] as Dictionary).get("ensemble_active", false)), "ensemble_vote(3) sets ensemble_active")
	assert_true(not bool((r3["cortex"] as Dictionary).get("variance_conflict", true)), "ensemble_vote(3) clears variance_conflict")

	# 5. Rewards for Briar-Judge & Splintered-Self + Memory Altar Codex
	var state: Dictionary = {
		"player": CortexState.create_initial_player(),
		"robot": CortexState.create_initial_robot(),
		"defeated_enemy_ids": [],
		"unlocked_codex": [],
	}
	var briar_def: Dictionary = db.enemies_by_id.get("nf-briar-judge", {}) as Dictionary
	var b_rew: Dictionary = RewardResolver.apply_victory_rewards(state, briar_def, false)
	state = b_rew["state"] as Dictionary
	assert_true(((state["robot"] as Dictionary)["unlocked_syntax"] as Array).has("syntax-prune-depth"), "Briar-Judge unlocks syntax-prune-depth")
	assert_true(bool(((state["player"] as Dictionary)["flags"] as Dictionary).get("story.bab3.briar-defeated", false)), "Briar-Judge sets defeated flag")

	var sp_def: Dictionary = db.enemies_by_id.get("nf-splintered-self", {}) as Dictionary
	var s_rew: Dictionary = RewardResolver.apply_victory_rewards(state, sp_def, false)
	state = s_rew["state"] as Dictionary
	assert_true(((state["robot"] as Dictionary)["unlocked_syntax"] as Array).has("syntax-ensemble-vote"), "Splintered-Self unlocks syntax-ensemble-vote")
	assert_true(((state["robot"] as Dictionary)["unlocked_techniques"] as Array).has("tech-f1-balance"), "Splintered-Self unlocks tech-f1-balance")
	assert_true(bool(((state["player"] as Dictionary)["flags"] as Dictionary).get("story.bab3.splintered-defeated", false)), "Splintered-Self sets defeated flag")
	assert_true(db.codex_by_id.has("decision-ensemble-memory"), "Bob Memory Altar Codex entry exists")

	# 6. CortexLink banter triggers for jalur_kabut_akar, Marta truth, and Tala welcome
	var link: CortexLink = CortexLink.new()
	var pstate: Dictionary = CortexState.create_initial_player()
	link.set_test_context(db.banters, pstate, [], "jalur_kabut_akar", false)
	link.on_zone_entered("jalur_kabut_akar")
	assert_eq(link.active_banter_id, "banter-jalur-transition", "jalur_kabut_akar zone_enter triggers Nora/Bob transition banter")
	link.dismiss()
	(pstate["flags"] as Dictionary)["story.bab3.briar-defeated"] = true
	link.on_flag_set("story.bab3.briar-defeated", true)
	assert_eq(link.active_banter_id, "banter-hutan-marta-truth", "Briar defeat triggers Marta's confession banter")
	link.dismiss()
	(pstate["flags"] as Dictionary)["story.bab3.tala-joined"] = true
	link.on_flag_set("story.bab3.tala-joined", true)
	assert_eq(link.active_banter_id, "banter-tala-crew-welcome", "Tala join triggers crew welcome banter")
	link.clear_test_context()
	return true


func test_phase3_bab4_bab5_and_submaps() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()

	# 1. Both 3-tier transitional sub-maps exist & link major chapters
	var hut: Dictionary = db.get_zone("hutan_keputusan")
	var pun: Dictionary = db.get_zone("puncak_gradien")
	var ben: Dictionary = db.get_zone("benteng_besi")
	var p_to_lereng: String = ""
	for p_var: Variant in hut.get("portals", []):
		if str((p_var as Dictionary).get("id", "")) == "to-puncak":
			p_to_lereng = str((p_var as Dictionary).get("target_zone", ""))
	assert_eq(p_to_lereng, "jalur_lereng_angin", "Hutan Keputusan east bridge routes through 3-tier jalur_lereng_angin")
	var p_to_abu: String = ""
	for p_var: Variant in pun.get("portals", []):
		if str((p_var as Dictionary).get("id", "")) == "to-benteng":
			p_to_abu = str((p_var as Dictionary).get("target_zone", ""))
	assert_eq(p_to_abu, "jalur_abu_besi", "Puncak Gradien descent routes through 3-tier jalur_abu_besi")
	assert_true((ben.get("npcs", []) as Array).has("npc-kaelen-warden"), "Warden Kaelen present in Benteng Besi")

	# 2. Pioneer Notes #3/#4/#5 withhold real scientist names until WANTED wall reveal
	var notes: Array = [
		["puncak-pioneer-note-3", "descent ledger", "andrew ng"],
		["benteng-pioneer-note-4", "backprop chronicle", "hinton"],
		["benteng-pioneer-note-5", "attentive conscience", "bengio"],
	]
	for n_arr: Array in notes:
		var nd: Dictionary = db.dialogues_by_id.get(str(n_arr[0]), {}) as Dictionary
		assert_true(not nd.is_empty(), "%s exists" % str(n_arr[0]))
		var blob: String = JSON.stringify(nd).to_lower()
		assert_true(blob.contains(str(n_arr[1])), "%s carries stamp %s" % [str(n_arr[0]), str(n_arr[1])])
		assert_true(not blob.contains(str(n_arr[2])), "%s withholds scientist name until WANTED wall" % str(n_arr[0]))

	# 3. WANTED wall reveals all 5 ML Pioneers with classes & stamps
	var wall_blob: String = JSON.stringify(db.dialogues_by_id.get("benteng-wanted-wall", {})).to_lower()
	for cls: String in ["archivist of sight", "forgemaster of layers", "surveyor of slopes", "whisperer of backflow", "seer of context & justice"]:
		assert_true(wall_blob.contains(cls), "WANTED wall names class '%s'" % cls)
	assert_true(db.codex_by_id.has("pioneers-ledger") and db.codex_by_id.has("kaelen-redemption"), "Phase 3 codex entries exist")

	# 4. All 4 Phase 3 syntaxes execute cleanly
	var robot: Dictionary = CortexState.create_initial_robot()
	robot["compute"] = 20
	robot["unlocked_syntax"] = ["syntax-momentum-step", "syntax-l2-anchor", "syntax-subgroup-audit", "syntax-backprop-chain"]
	robot["equipped_syntax"] = ["syntax-momentum-step", "syntax-l2-anchor", "syntax-subgroup-audit", "syntax-backprop-chain"]
	for sid: String in ["syntax-momentum-step", "syntax-l2-anchor", "syntax-subgroup-audit", "syntax-backprop-chain"]:
		var res: Dictionary = SyntaxActions.apply_active_syntax(robot, sid, "binary", 7, db.syntax_by_id)
		assert_true(bool(res["ok"]), "Syntax %s executes cleanly" % sid)
		robot = res["robot"] as Dictionary

	# 5. Rewards for Vanishing-Gradient Wraith & Furnace Warden
	var st: Dictionary = {"player": CortexState.create_initial_player(), "robot": CortexState.create_initial_robot(), "defeated_enemy_ids": [], "unlocked_codex": []}
	st = (RewardResolver.apply_victory_rewards(st, db.enemies_by_id.get("nf-vanishing-wraith", {}), false))["state"] as Dictionary
	assert_true(((st["robot"] as Dictionary)["unlocked_techniques"] as Array).has("tech-steady-descent"), "Wraith unlocks tech-steady-descent")
	st = (RewardResolver.apply_victory_rewards(st, db.enemies_by_id.get("nf-furnace-warden", {}), false))["state"] as Dictionary
	assert_true(((st["robot"] as Dictionary)["unlocked_techniques"] as Array).has("tech-fairness-lens"), "Furnace Warden unlocks tech-fairness-lens")
	assert_true(((st["unlocked_codex"] as Array)).has("pioneers-ledger"), "Furnace Warden unlocks pioneers-ledger Codex")
	return true


func test_phase4_finale_and_mc_negafront() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()

	# 1. Both Puncak Gradien & Benteng Besi route through 3-tier jalur_celah_frontal
	for zid: String in ["puncak_gradien", "benteng_besi"]:
		var z: Dictionary = db.get_zone(zid)
		var target: String = ""
		for p_var: Variant in z.get("portals", []):
			if str((p_var as Dictionary).get("id", "")) == "to-pusat":
				target = str((p_var as Dictionary).get("target_zone", ""))
		assert_eq(target, "jalur_celah_frontal", "%s routes to Pusat Frontal through 3-tier jalur_celah_frontal" % zid)

	# 2. mc-negafront exists with 4 phases (1.0, 0.75, 0.50, 0.25) and grace rewards
	var boss: Dictionary = db.enemies_by_id.get("mc-negafront", {}) as Dictionary
	assert_true(not boss.is_empty(), "mc-negafront finale boss defined")
	var phases: Array = boss.get("phases", []) as Array
	assert_eq(phases.size(), 4, "mc-negafront has 4 phases")
	assert_eq(float((phases[3] as Dictionary).get("atHpPercent", 0.0)), 0.25, "mc-negafront Phase IV starts at 25% HP")

	# 3. Phase 4 dialogues, banters, and Codex entries exist & carry all 7 Core Crew voices
	for did: String in [
		"jalur-celah-camp",
		"jalur-celah-marker",
		"pusat-resonator-data",
		"pusat-resonator-model",
		"pusat-resonator-ethics",
		"pusat-negafront-intro",
		"pusat-negafront-defeat",
		"pusat-epilogue-return",
	]:
		assert_true(db.dialogues_by_id.has(did), "Dialogue %s exists" % did)
	var camp_blob: String = JSON.stringify(db.dialogues_by_id.get("jalur-celah-camp", {}))
	for spk: String in ["mc", "automaton", "bob-the-slayer", "shopkeeper-marta", "npc-nora-tides", "npc-tala-bough", "npc-kaelen-warden"]:
		assert_true(camp_blob.contains('"' + spk + '"'), "Quiet camp includes Core Crew member %s" % spk)
	var defeat_blob: String = JSON.stringify(db.dialogues_by_id.get("pusat-negafront-defeat", {}))
	assert_true(defeat_blob.contains("open-workshop") and defeat_blob.contains("quiet-watch"), "Finale defeat branches into 2 endings")
	assert_true(db.codex_by_id.has("acceptance-over-burnout") and db.codex_by_id.has("the-seven-voices"), "Phase 4 Codex entries exist")

	# 4. generalize_grace() syntax clears combat penalties and heals HP
	var robot: Dictionary = CortexState.create_initial_robot()
	robot["compute"] = 10
	robot["hp"] = 30
	robot["unlocked_syntax"] = ["syntax-generalize-grace"]
	robot["equipped_syntax"] = ["syntax-generalize-grace"]
	(robot["cortex"] as Dictionary)["variance_conflict"] = true
	(robot["cortex"] as Dictionary)["vanishing_shield"] = true
	var gres: Dictionary = SyntaxActions.apply_active_syntax(robot, "syntax-generalize-grace", "clusters", 13, db.syntax_by_id)
	assert_true(bool(gres["ok"]), "generalize_grace() executes cleanly")
	var grobot: Dictionary = gres["robot"] as Dictionary
	assert_true(int(grobot["hp"]) > 30, "generalize_grace() heals HP softly")
	assert_true(not bool((grobot["cortex"] as Dictionary).get("vanishing_shield", true)), "generalize_grace() clears vanishing_shield")

	# 5. Rewards resolve cleanly for mc-negafront
	var st: Dictionary = {"player": CortexState.create_initial_player(), "robot": CortexState.create_initial_robot(), "defeated_enemy_ids": [], "unlocked_codex": []}
	st = (RewardResolver.apply_victory_rewards(st, boss, false))["state"] as Dictionary
	assert_true(((st["robot"] as Dictionary)["unlocked_techniques"] as Array).has("tech-open-question"), "mc-negafront unlocks tech-open-question")
	assert_true(((st["robot"] as Dictionary)["unlocked_syntax"] as Array).has("syntax-generalize-grace"), "mc-negafront unlocks syntax-generalize-grace")
	return true


func test_ml_evolution_classifiers_and_skill_tree() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()

	# 1. All 13 new Basic -> Advanced Codex entries + 23 skill_tree nodes loaded
	assert_eq(db.skill_nodes.size(), 23, "skill_tree.json defines 23 constellation stars")
	for cid: String in [
		"train-val-test-split", "loss-functions", "categorical-encoding", "class-imbalance",
		"roc-auc-threshold", "kfold-cv", "gradient-boosting", "hyperparameter-tuning",
		"pca-dim-reduction", "adam-optimizer", "activations-relu", "dropout-normalization",
		"attention-intro",
	]:
		assert_true(db.codex_by_id.has(cid), "Basic-to-Advanced Codex %s exists" % cid)

	# 2. 5 distinct chapter dataset patterns + 3-way Train/Val/Test split
	var xor_ds: Dictionary = CortexDataset.generate_for_key(42, "nf-briar-judge", 80)
	assert_eq(str(xor_ds.get("pattern", "")), "xor_canopy", "Chapter 3 boss uses xor_canopy dataset")
	assert_eq((xor_ds["test"] as Array).size(), 20, "3-way dataset includes 20 sealed Test samples")
	var forge_ds: Dictionary = CortexDataset.generate_for_key(42, "nf-furnace-warden", 80)
	assert_eq(str(forge_ds.get("pattern", "")), "skewed_forge", "Chapter 5 boss uses skewed_forge concentric dataset")
	assert_eq(CortexDataset.pattern_for_key("nf-sludge-mire"), "noisy_harbor", "Chapter 2 uses noisy_harbor")
	assert_eq(CortexDataset.pattern_for_key("nf-overshoot-stag"), "curved_basin", "Chapter 4 uses curved_basin")

	# 3. DecisionTree & RandomForest solve non-linear XOR Canopy cleanly + deterministic
	var dt: DecisionTreeClassifier = DecisionTreeClassifier.new()
	dt.fit(xor_ds["train"], 24, 1.0, 0.25)
	var dt_m: Dictionary = CortexMetrics.compute(xor_ds, dt, 0.0)
	assert_true(float(dt_m["validation_accuracy"]) >= 0.72, "DecisionTree solves XOR Canopy val >= 72%")
	assert_true(float(dt_m["roc_auc"]) >= 0.70 and float(dt_m["roc_auc"]) <= 1.0, "DecisionTree ROC-AUC valid")
	assert_true(float(dt_m["log_loss"]) > 0.0 and float(dt_m["log_loss"]) < 2.0, "Log-Loss finite")

	var rf: RandomForestClassifier = RandomForestClassifier.new()
	rf.fit(xor_ds["train"], 24, 1.0, 0.25)
	var rf_m: Dictionary = CortexMetrics.compute(xor_ds, rf, 0.0)
	assert_true(float(rf_m["validation_accuracy"]) >= 0.72, "RandomForest solves XOR Canopy val >= 72%")
	assert_true(float(rf_m["test_accuracy"]) >= 0.65, "RandomForest generalizes to sealed Test holdout")

	# 4. MiniMlpClassifier solves radial Skewed Forge ring with Adam optimizer
	var mlp: MiniMlpClassifier = MiniMlpClassifier.new()
	mlp.optimizer_mode = "adam"
	mlp.fit(forge_ds["train"], 24, 1.2, 0.15)
	var mlp_m: Dictionary = CortexMetrics.compute(forge_ds, mlp, 0.0)
	assert_true(float(mlp_m["validation_accuracy"]) >= 0.72, "MiniMlp (Adam) solves concentric Skewed Forge >= 72%")

	# 5. SkillTreeSystem hybrid unlocks (Story Gates -> Mk.I..Mk.VI + Insight stars + Save v4 compatibility)
	var p: Dictionary = CortexState.create_initial_player()
	var r: Dictionary = CortexState.create_initial_robot()
	p["insight"] = 5
	p["scrap"] = 60
	assert_eq(str(SkillTreeSystem.get_evolution_tier(p, r, db.skill_nodes)["code"]), "Mk.I", "Starts at Mk.I Prototype")
	var u1: Dictionary = SkillTreeSystem.unlock_node("data-split-3way", p, r, db.skill_nodes, db.skill_nodes_by_id)
	assert_true(bool(u1["ok"]), "Insight unlocks child star data-split-3way")
	p = u1["player"] as Dictionary
	r = u1["robot"] as Dictionary
	assert_true((u1["codex_unlocks"] as Array).has("train-val-test-split"), "Unlocking data-split-3way grants train-val-test-split Codex")

	# Story boss milestones unlock models & Evolution Tiers automatically
	(p["flags"] as Dictionary)["story.bab1.syntax-defeated"] = true
	(p["flags"] as Dictionary)["story.bab3.briar-defeated"] = true
	(p["flags"] as Dictionary)["story.bab3.splintered-defeated"] = true
	(p["flags"] as Dictionary)["story.bab4.wraith-defeated"] = true
	(p["flags"] as Dictionary)["story.bab5.phantom-defeated"] = true
	(p["flags"] as Dictionary)["story.bab5.warden-defeated"] = true
	var models: Array[String] = SkillTreeSystem.get_unlocked_models(p, r, db.skill_nodes)
	assert_true(models.has("decision_tree") and models.has("random_forest") and models.has("mini_mlp"), "Boss story milestones unlock Tree, Forest & Mini MLP models")
	assert_eq(str(SkillTreeSystem.get_evolution_tier(p, r, db.skill_nodes)["code"]), "Mk.VI", "Full progression reaches Mk.VI Audited Core")
	var opts: Array[String] = SkillTreeSystem.get_unlocked_optimizers(p, r, db.skill_nodes)
	assert_true(opts.has("momentum"), "Wraith milestone unlocks Momentum optimizer")

	# Legacy Save v4 without unlocked_skills still loads cleanly
	var old_r: Dictionary = r.duplicate(true)
	old_r.erase("unlocked_skills")
	var eff_old: Array[String] = SkillTreeSystem.get_effective_unlocked_nodes(p, old_r, db.skill_nodes)
	assert_true(eff_old.has("core-prototype"), "Legacy save without unlocked_skills safely resolves starter & story stars")
	return true


func test_ml_combat_skills_and_24fps_cadence() -> bool:
	var r: Dictionary = CortexState.create_initial_robot()
	var starter: Array[Dictionary] = MlCombatSkills.get_unlocked_skills(r, false)
	assert_eq(starter.size(), 4, "Starter robot unlocks 4 core ML combat skills on Page 1")
	var all_dev: Array[Dictionary] = MlCombatSkills.get_unlocked_skills(r, true)
	assert_eq(all_dev.size(), 12, "Dev mode exposes all 12 ML combat skills across 3 pages")
	var p2: Dictionary = MlCombatSkills.get_hotbar_page(r, 1, true)
	assert_eq(int(p2["total_pages"]), 3, "12 skills paginate into 3 hotbar pages")
	assert_eq((p2["slots"] as Array).size(), 4, "Page 2 holds 4 skills")

	# Threshold Shift cycling & combo multiplier scaling
	assert_eq(MlCombatSkills.next_threshold_mode("balanced"), "precision", "Threshold shifts balanced -> precision")
	assert_eq(MlCombatSkills.next_threshold_mode("precision"), "recall", "Threshold shifts precision -> recall")
	assert_eq(MlCombatSkills.next_threshold_mode("recall"), "balanced", "Threshold shifts recall -> balanced")
	var m_base: float = MlCombatSkills.compute_combo_multiplier(0, "balanced", false, 1.2, false)
	var m_fin: float = MlCombatSkills.compute_combo_multiplier(2, "precision", true, 1.4, true)
	assert_true(m_fin > m_base * 2.0, "Combo finisher + Precision + F1 Overdrive + Weakpoint scales strongly")

	# 24 FPS mixed-cadence animation rig checks
	var rig: CharacterVisual3D = CharacterVisual3D.new()
	assert_eq(rig.get_effective_cadence_fps(), CharacterVisual3D.CADENCE_TWOS, "Default rig cadence is 12 FPS (on twos)")
	rig.set_shield_brace(true)
	assert_eq(rig.get_effective_cadence_fps(), CharacterVisual3D.CADENCE_THREES, "Shield brace holds on threes (8 FPS)")
	rig.set_shield_brace(false)
	rig.play_combat_action("heavy_hold", 0.4, 0.5)
	assert_eq(rig.get_effective_cadence_fps(), CharacterVisual3D.CADENCE_FOURS, "Heavy hold drops to on fours (6 FPS)")
	rig.play_combat_action("parry_counter", 0.35, 0.25)
	assert_eq(rig.get_effective_cadence_fps(), CharacterVisual3D.CADENCE_ONES, "Parry counter snaps to on ones (24 FPS)")
	rig.free()
	return true

