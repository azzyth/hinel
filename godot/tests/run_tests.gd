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
	assert_eq(str(migrated.get("game_version", "")), "1.31", "game version stamped 1.31")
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
	# Verify all 7 characters point to baked 3D animated portrait sheets (zero 8-bit portrait photos)
	var db: ContentDB = ContentDB.new()
	db.load_all()
	for c_var: Variant in db.characters:
		var c: Dictionary = c_var as Dictionary
		var p: String = str(c.get("portrait", ""))
		assert_true(p.begins_with("res://assets/portraits_3d/"), "character '%s' uses 3D-baked portrait sheet" % str(c.get("id", "")))
		assert_true(FileAccess.file_exists(p), "3D portrait sheet exists for '%s'" % str(c.get("id", "")))
	return true


func test_world_zones_and_atmosphere() -> bool:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	assert_eq(db.zones.size(), 8, "zones.json defines 8 world regions")
	assert_eq(db.resolve_zone_id("distrik-kuningan"), "distrik_kuningan", "legacy hyphen zone id resolves")
	assert_eq(db.resolve_zone_id("unknown-place"), "bengkel_hinel", "unknown zone falls back to hub")
	var implemented: int = 0
	for z_var: Variant in db.zones:
		var z: Dictionary = z_var as Dictionary
		var prof: Resource = load(str(z.get("atmosphere_profile_path", "")))
		assert_true(prof is BiomeAtmosphereProfile, "atmosphere profile loads for '%s'" % str(z.get("id", "")))
		if prof is BiomeAtmosphereProfile:
			assert_eq((prof as BiomeAtmosphereProfile).zone_id, str(z.get("id", "")), "profile zone_id matches '%s'" % str(z.get("id", "")))
		if bool(z.get("implemented", false)):
			implemented += 1
	assert_eq(implemented, 8, "Step 6 ships all 8/8 World of HINEL zones implemented")
	assert_eq(ForgeProps.WANTED_PIONEERS.size(), 5, "Benteng Besi features 5 Wanted ML pioneers")
	assert_true(not FileAccess.file_exists("res://assets/ui/world_map_hinel.jpg"), "No AI-illustrated world map image present")
	assert_eq(WorldMapDiorama3D.REGION_POSITIONS.size(), 8, "3D World Map Diorama defines all 8 region anchors")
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
