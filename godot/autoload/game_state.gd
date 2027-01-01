extends Node

## Central GameState autoload for HINEL v1.10.
## Owns player/robot progression, flags, Codex, save/load, and cross-scene signals.

const GAME_VERSION: String = SaveManager.GAME_VERSION
const DEV_PASSWORD: String = "turbo123"

signal state_changed
signal notice_emitted(text: String)
signal zone_requested(zone_id: String, spawn_tag: String)
signal battle_requested(enemy_id: String)
signal battle_ended(victory: bool, enemy_id: String)
signal syntax_cast(syntax_id: String)
signal shop_requested
signal workbench_requested(dataset_key: String)
signal codex_requested
signal skill_tree_requested
signal gallery_requested
signal title_requested
signal menu_requested

var db: ContentDB = ContentDB.new()
var cortex_link: CortexLink = CortexLink.new()
var player: Dictionary = {}
var robot: Dictionary = {}
var defeated_enemy_ids: Array = []
var zone_id: String = "bengkel_hinel"
var spawn_id: String = "default"
var discovered_zones: Array = ["bengkel_hinel"]
var player_pos: Vector3 = Vector3.ZERO
var unlocked_codex: Array = ["generalization"]
var seed_val: int = 1
var last_saved_at: int = 0
var save_uuid: String = ""

var in_battle: bool = false
var active_enemy_id: String = ""
var current_dataset_key: String = "training-sim"

# Accessibility, feel & developer access toggles
var reduce_shake: bool = false
var reduce_flash: bool = false
var mute_audio: bool = false
var dev_mode_unlocked: bool = false


func _ready() -> void:
	var errs: Array[String] = db.load_all()
	if not errs.is_empty():
		for err: String in errs:
			push_error("[HINEL ContentDB] %s" % err)
	reset_runtime_state(_fresh_seed())


func _fresh_seed() -> int:
	return int(Time.get_ticks_usec() % 2147483647) + 1


func reset_runtime_state(new_seed: int) -> void:
	seed_val = maxi(1, new_seed)
	player = CortexState.create_initial_player()
	robot = CortexState.create_initial_robot()
	defeated_enemy_ids = []
	zone_id = "bengkel_hinel"
	spawn_id = "default"
	discovered_zones = ["bengkel_hinel"]
	player_pos = Vector3(0.0, 0.0, 2.0)
	unlocked_codex = ["generalization"]
	last_saved_at = 0
	save_uuid = SaveManager.generate_uuid()
	in_battle = false
	active_enemy_id = ""
	current_dataset_key = "training-sim"
	if cortex_link != null:
		cortex_link.clear()
	state_changed.emit()


func new_game() -> void:
	reset_runtime_state(_fresh_seed())
	zone_requested.emit("bengkel_hinel", "default")


func mark_zone_discovered(raw_zone_id: String) -> void:
	var zid: String = db.resolve_zone_id(raw_zone_id)
	if not discovered_zones.has(zid):
		discovered_zones.append(zid)
		state_changed.emit()


func is_zone_discovered(raw_zone_id: String) -> bool:
	var zid: String = db.resolve_zone_id(raw_zone_id)
	return discovered_zones.has(zid)


func is_zone_unlocked(zone_dict: Dictionary) -> bool:
	if dev_mode_unlocked:
		return true
	var uflag: String = str(zone_dict.get("unlock_flag", ""))
	if uflag.is_empty():
		return true
	return bool(get_flag(uflag, false))


func unlock_dev_mode(password: String) -> bool:
	if password.strip_edges() != DEV_PASSWORD:
		emit_notice("Invalid developer password.")
		return false
	dev_mode_unlocked = true
	for z_var: Variant in db.zones:
		if z_var is Dictionary:
			var zid: String = str((z_var as Dictionary).get("id", ""))
			if not zid.is_empty() and not discovered_zones.has(zid):
				discovered_zones.append(zid)
	emit_notice("Developer Mode active: all 8 World of HINEL maps unlocked!")
	state_changed.emit()
	return true


func lock_dev_mode() -> void:
	dev_mode_unlocked = false
	emit_notice("Developer Mode locked.")
	state_changed.emit()


func is_zone_completed(zone_dict: Dictionary) -> bool:
	var cflag: String = str(zone_dict.get("completed_flag", ""))
	if cflag.is_empty():
		return false
	return bool(get_flag(cflag, false))


func to_state_dict() -> Dictionary:
	return {
		"player": player,
		"robot": robot,
		"defeated_enemy_ids": defeated_enemy_ids,
		"zone_id": zone_id,
		"current_zone_id": zone_id,
		"spawn_id": spawn_id,
		"discovered_zones": discovered_zones,
		"player_pos": [player_pos.x, player_pos.y, player_pos.z],
		"unlocked_codex": unlocked_codex,
		"seed": seed_val,
	}


func save_game(silent: bool = false) -> bool:
	var saved: Dictionary = SaveManager.save_to_disk(to_state_dict(), SaveManager.DEFAULT_SAVE_PATH, save_uuid)
	if saved.is_empty():
		if not silent:
			emit_notice("Failed to save progress.")
		return false
	var meta: Dictionary = saved.get("sync_meta", {}) as Dictionary
	save_uuid = str(meta.get("save_uuid", save_uuid))
	last_saved_at = int(saved.get("saved_at", 0))
	if CloudSyncManager != null:
		CloudSyncManager.push_save_async(saved)
	if not silent:
		emit_notice("Progress saved (v%s)." % GAME_VERSION)
	state_changed.emit()
	return true


func apply_save_dict(data: Dictionary, persist_locally: bool = false) -> bool:
	var valid: Dictionary = SaveManager.migrate_save(data)
	if valid.is_empty():
		emit_notice("Invalid or corrupted save data.")
		return false
	if persist_locally:
		SaveManager.write_raw_save_to_disk(valid)
	player = valid.get("player", CortexState.create_initial_player())
	robot = valid.get("robot", CortexState.create_initial_robot())
	defeated_enemy_ids = valid.get("defeated_enemy_ids", [])
	zone_id = db.resolve_zone_id(str(valid.get("current_zone_id", valid.get("zone_id", "bengkel_hinel"))))
	spawn_id = str(valid.get("spawn_id", "default"))
	discovered_zones = valid.get("discovered_zones", [zone_id]).duplicate(true)
	if not discovered_zones.has(zone_id):
		discovered_zones.append(zone_id)
	var pos_arr: Array = valid.get("player_pos", [0.0, 0.0, 2.0])
	if pos_arr.size() >= 3:
		player_pos = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	unlocked_codex = valid.get("unlocked_codex", ["generalization"])
	seed_val = int(valid.get("seed", 1))
	last_saved_at = int(valid.get("saved_at", 0))
	var meta: Dictionary = valid.get("sync_meta", {}) as Dictionary
	save_uuid = str(meta.get("save_uuid", SaveManager.generate_uuid()))
	in_battle = false
	active_enemy_id = ""
	if cortex_link != null:
		cortex_link.clear()
	state_changed.emit()
	emit_notice("Save loaded.")
	zone_requested.emit(zone_id, "saved")
	return true


func load_game() -> bool:
	var data: Dictionary = SaveManager.load_from_disk()
	if data.is_empty():
		emit_notice("No valid save file found.")
		return false
	return apply_save_dict(data, false)


func export_transfer_code() -> String:
	var data: Dictionary = SaveManager.to_save_data(to_state_dict(), save_uuid)
	return SaveManager.encode_transfer_code(data)


func import_transfer_code(code: String) -> bool:
	var decoded: Dictionary = SaveManager.decode_transfer_code(code)
	if decoded.is_empty():
		emit_notice("Invalid or corrupted Transfer Code.")
		return false
	return apply_save_dict(decoded, true)


func has_save() -> bool:
	return SaveManager.has_save()


func clear_save() -> void:
	SaveManager.clear_save()
	last_saved_at = 0
	emit_notice("Save file deleted.")
	state_changed.emit()


func set_flag(key: String, value: Variant) -> void:
	var flags: Dictionary = player.get("flags", {})
	flags[key] = value
	player["flags"] = flags
	state_changed.emit()
	if cortex_link != null:
		cortex_link.on_flag_set(key, value)


func notify_zone_entered(raw_zone_id: String) -> void:
	var canonical_id: String = db.resolve_zone_id(raw_zone_id)
	if cortex_link != null:
		cortex_link.on_zone_entered(canonical_id)


func on_dialogue_ended(_graph_id: String = "") -> void:
	if cortex_link != null:
		cortex_link.flush_queue()


func get_flag(key: String, default_val: Variant = false) -> Variant:
	var flags: Dictionary = player.get("flags", {})
	return flags.get(key, default_val)


func eval_condition(condition: Dictionary) -> bool:
	return ConditionEval.evaluate(
		condition,
		player.get("flags", {}),
		player.get("inventory", {}),
		robot.get("unlocked_syntax", [])
	)


func add_item(item_id: String, count: int = 1) -> void:
	var inv: Dictionary = player.get("inventory", {})
	inv[item_id] = int(inv.get(item_id, 0)) + count
	player["inventory"] = inv
	state_changed.emit()


func add_scrap(amount: int) -> void:
	player["scrap"] = int(player.get("scrap", 0)) + amount
	state_changed.emit()


func heal_robot_percent(ratio: float = 0.5) -> void:
	var frame: Dictionary = robot.get("frame", {})
	var max_hp: int = int(frame.get("max_hp", 70))
	var heal_amt: int = int(floor(float(max_hp) * ratio))
	robot["hp"] = mini(max_hp, int(robot.get("hp", max_hp)) + heal_amt)
	state_changed.emit()


func heal_robot_amount(amount: int) -> void:
	var frame: Dictionary = robot.get("frame", {})
	var max_hp: int = int(frame.get("max_hp", 70))
	robot["hp"] = mini(max_hp, int(robot.get("hp", max_hp)) + maxi(0, amount))
	state_changed.emit()


func restore_compute(amount: int) -> void:
	var frame: Dictionary = robot.get("frame", {})
	var max_c: int = int(frame.get("max_compute", 6))
	robot["compute"] = mini(max_c, int(robot.get("compute", 0)) + amount)
	state_changed.emit()


func use_item(item_id: String) -> bool:
	var inv: Dictionary = player.get("inventory", {})
	var count: int = int(inv.get(item_id, 0))
	if count <= 0 or not db.items_by_id.has(item_id):
		emit_notice("Item unavailable.")
		return false
	var item: Dictionary = db.items_by_id[item_id]
	var eff: Dictionary = item.get("effect", {})
	var kind: String = str(eff.get("kind", ""))
	var amount: int = int(eff.get("amount", 0))
	var frame: Dictionary = robot.get("frame", {})
	if kind == "heal":
		robot["hp"] = mini(int(frame.get("max_hp", 70)), int(robot.get("hp", 0)) + amount)
	elif kind == "compute":
		robot["compute"] = mini(int(frame.get("max_compute", 6)), int(robot.get("compute", 0)) + amount)
	inv[item_id] = count - 1
	player["inventory"] = inv
	emit_notice("Used %s." % str(item.get("name", item_id)))
	state_changed.emit()
	return true


func buy_item(item_id: String) -> bool:
	var res: Dictionary = ShopSystem.buy_item(player, item_id, db.items_by_id)
	player = res["player"]
	emit_notice(str(res.get("message", "")))
	state_changed.emit()
	return bool(res.get("ok", false))


func purchase_research(node_id: String) -> bool:
	var res: Dictionary = TechniqueTree.purchase(node_id, player, robot)
	player = res["player"]
	robot = res["robot"]
	emit_notice(str(res.get("message", "")))
	state_changed.emit()
	return bool(res.get("ok", false))


func unlock_skill_node(node_id: String) -> bool:
	var res: Dictionary = SkillTreeSystem.unlock_node(
		node_id, player, robot, db.skill_nodes, db.skill_nodes_by_id, dev_mode_unlocked
	)
	if not bool(res.get("ok", false)):
		emit_notice(str(res.get("message", "Locked.")))
		return false
	player = res["player"]
	robot = res["robot"]
	for cid_var: Variant in res.get("codex_unlocks", []):
		unlock_codex(str(cid_var))
	emit_notice(str(res.get("message", "")))
	state_changed.emit()
	return true


func get_unlocked_models() -> Array[String]:
	return SkillTreeSystem.get_unlocked_models(player, robot, db.skill_nodes, dev_mode_unlocked)


func get_unlocked_optimizers() -> Array[String]:
	return SkillTreeSystem.get_unlocked_optimizers(player, robot, db.skill_nodes, dev_mode_unlocked)


func get_skill_bonuses() -> Dictionary:
	return SkillTreeSystem.collect_skill_bonuses(player, robot, db.skill_nodes, dev_mode_unlocked)


func get_progress_summary() -> Dictionary:
	return SkillTreeSystem.get_progress_summary(player, robot, defeated_enemy_ids, unlocked_codex, db, dev_mode_unlocked)


func set_cortex_param(param_key: String, value: Variant) -> void:
	var cortex: Dictionary = robot.get("cortex", {})
	var cfg: Dictionary = cortex.get("config", {})
	cfg[param_key] = value
	cortex["config"] = cfg
	# Re-evaluate immediately when already trained so live boundary & metrics reflect slider changes!
	if int(cortex.get("epochs_trained", 0)) > 0:
		var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(robot.get("equipped_syntax", []), db.syntax_by_id)
		var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, current_dataset_key, seed_val, mods)
		cortex["metrics"] = eval_res["metrics"]
		cortex["status"] = eval_res["status"]
	robot["cortex"] = cortex
	state_changed.emit()


func toggle_syntax_equip(syntax_id: String) -> void:
	var unlocked: Array = robot.get("unlocked_syntax", [])
	if not unlocked.has(syntax_id):
		return
	var equipped: Array = robot.get("equipped_syntax", [])
	if equipped.has(syntax_id):
		equipped.erase(syntax_id)
	else:
		equipped.append(syntax_id)
	robot["equipped_syntax"] = equipped
	state_changed.emit()


func train_robot_cortex(dataset_key: String, spend_compute: bool = false) -> Dictionary:
	current_dataset_key = dataset_key
	if spend_compute:
		var c: int = int(robot.get("compute", 0))
		if c < CombatMath.TRAIN_COMPUTE_COST:
			emit_notice("Not enough Compute (%d needed)." % CombatMath.TRAIN_COMPUTE_COST)
			return {"ok": false}
		robot["compute"] = c - CombatMath.TRAIN_COMPUTE_COST

	var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(robot.get("equipped_syntax", []), db.syntax_by_id)
	var trained: Dictionary = CortexTrainer.train_cortex(robot.get("cortex", {}), dataset_key, seed_val, mods)
	robot["cortex"] = trained
	var m: Dictionary = trained.get("metrics", {})
	emit_notice(
		"Cortex trained (ep %d): Train %d%% · Val %d%% · %s" % [
			int(trained.get("epochs_trained", 0)),
			int(roundf(float(m.get("train_accuracy", 0.0)) * 100.0)),
			int(roundf(float(m.get("validation_accuracy", 0.0)) * 100.0)),
			str(trained.get("status", "untrained")).capitalize(),
		]
	)
	state_changed.emit()
	if str(trained.get("status", "")) == "overfit" and cortex_link != null:
		cortex_link.on_overfit_warning(zone_id)
	return {"ok": true, "cortex": trained}


func reset_robot_epochs() -> void:
	robot["cortex"] = CortexTrainer.reset_epochs(robot.get("cortex", {}))
	emit_notice("Cortex weights reset to epoch 0.")
	state_changed.emit()


func cast_active_syntax(syntax_id: String, dataset_key: String) -> Dictionary:
	current_dataset_key = dataset_key
	var res: Dictionary = SyntaxActions.apply_active_syntax(robot, syntax_id, dataset_key, seed_val, db.syntax_by_id)
	robot = res["robot"]
	emit_notice(str(res.get("message", "")))
	state_changed.emit()
	if bool(res.get("ok", false)):
		syntax_cast.emit(syntax_id)
	return res


func unlock_codex(codex_id: String) -> void:
	if not db.codex_by_id.has(codex_id):
		return
	if not unlocked_codex.has(codex_id):
		unlocked_codex.append(codex_id)
		var entry: Dictionary = db.codex_by_id[codex_id]
		emit_notice("Notebook updated: %s" % str(entry.get("title", codex_id)))
		state_changed.emit()


func begin_battle(enemy_id: String) -> void:
	if not db.enemies_by_id.has(enemy_id):
		return
	in_battle = true
	active_enemy_id = enemy_id
	current_dataset_key = enemy_id
	var cortex_var: Variant = robot.get("cortex", null)
	if cortex_var is Dictionary:
		CortexTrainer.clear_combat_modifiers(cortex_var as Dictionary)
	var frame: Dictionary = robot.get("frame", {})
	robot["compute"] = int(frame.get("max_compute", 6))
	state_changed.emit()
	battle_requested.emit(enemy_id)


func complete_battle_victory(enemy_id: String, already_granted: bool = false) -> Array[String]:
	var enemy: Dictionary = db.enemies_by_id.get(enemy_id, {})
	var newly_set_flag_key: String = ""
	var newly_set_flag_val: Variant = true
	if not already_granted:
		var rewards: Dictionary = enemy.get("rewards", {})
		var rflag: Variant = rewards.get("rewardFlag", rewards.get("reward_flag", null))
		if rflag is Dictionary:
			var rf_dict: Dictionary = rflag as Dictionary
			var fkey: String = str(rf_dict.get("key", ""))
			if not fkey.is_empty():
				newly_set_flag_key = fkey
				newly_set_flag_val = rf_dict.get("value", true)

	var res: Dictionary = RewardResolver.apply_victory_rewards(to_state_dict(), enemy, already_granted)
	var updated: Dictionary = res["state"]
	player = updated["player"]
	robot = updated["robot"]
	var cortex_var: Variant = robot.get("cortex", null)
	if cortex_var is Dictionary:
		CortexTrainer.clear_combat_modifiers(cortex_var as Dictionary)
	defeated_enemy_ids = updated["defeated_enemy_ids"]
	unlocked_codex = updated["unlocked_codex"]
	var frame: Dictionary = robot.get("frame", {})
	robot["compute"] = int(frame.get("max_compute", 6))
	in_battle = false
	active_enemy_id = ""
	# Offline-first auto-save + background cloud push after winning a battle
	if DisplayServer.get_name() != "headless":
		save_game(true)
	state_changed.emit()
	battle_ended.emit(true, enemy_id)
	var def_dlg: String = str(enemy.get("defeatDialogueId", ""))
	if not def_dlg.is_empty():
		DialogueRunner.start_dialogue(def_dlg)
	if cortex_link != null:
		if not newly_set_flag_key.is_empty():
			cortex_link.on_flag_set(newly_set_flag_key, newly_set_flag_val)
		cortex_link.flush_queue()
	var logs: Array[String] = res["logs"]
	return logs


func complete_battle_defeat(enemy_id: String) -> void:
	var cortex_var: Variant = robot.get("cortex", null)
	if cortex_var is Dictionary:
		CortexTrainer.clear_combat_modifiers(cortex_var as Dictionary)
	var frame: Dictionary = robot.get("frame", {})
	var max_hp: int = int(frame.get("max_hp", 70))
	robot["hp"] = maxi(1, int(floor(float(max_hp) * 0.5)))
	robot["compute"] = int(frame.get("max_compute", 6))
	in_battle = false
	active_enemy_id = ""
	emit_notice("HINEL-0 rebooted at 50%% HP.")
	state_changed.emit()
	battle_ended.emit(false, enemy_id)
	if cortex_link != null:
		cortex_link.flush_queue()


func get_curriculum_slot() -> Dictionary:
	return CurriculumSystem.get_current_slot(db.curriculum, int(player.get("level", 1)), player.get("flags", {}))


func emit_notice(msg: String) -> void:
	if not msg.is_empty():
		notice_emitted.emit(msg)
