class_name RewardResolver
extends RefCounted

## Grants one-time battle rewards (XP, scrap, insight, item, technique, syntax, reward_flag, codex).


static func apply_victory_rewards(state: Dictionary, enemy: Dictionary, already_granted: bool) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	if already_granted:
		return {"state": next, "logs": []}

	var logs: Array[String] = []
	var rewards: Dictionary = enemy.get("rewards", {})
	var enemy_id: String = str(enemy.get("id", ""))
	var enemy_name: String = str(enemy.get("name", enemy_id))

	var player: Dictionary = next.get("player", {})
	var xp_gain: int = int(rewards.get("xp", 0))
	var scrap_gain: int = int(rewards.get("scrap", 0))
	var insight_gain: int = int(rewards.get("insight", 0))

	var leveled: Dictionary = LevelingSystem.grant_xp(player, xp_gain, next.get("robot", {}))
	player = leveled["player"]
	var robot: Dictionary = leveled["robot"]

	player["scrap"] = int(player.get("scrap", 0)) + scrap_gain
	player["insight"] = int(player.get("insight", 0)) + insight_gain

	var inv: Dictionary = player.get("inventory", {})
	var item_id: String = str(rewards.get("itemId", rewards.get("item_id", "")))
	if not item_id.is_empty():
		inv[item_id] = int(inv.get(item_id, 0)) + 1
		player["inventory"] = inv

	var tech_id: String = str(rewards.get("techniqueId", rewards.get("technique_id", "")))
	if not tech_id.is_empty():
		var techs: Array = robot.get("unlocked_techniques", [])
		if not techs.has(tech_id):
			techs.append(tech_id)
		robot["unlocked_techniques"] = techs
		logs.append("Hidden technique unlocked: %s" % tech_id)

	var syntax_id: String = str(rewards.get("syntaxId", rewards.get("syntax_id", "")))
	if not syntax_id.is_empty():
		var u_syn: Array = robot.get("unlocked_syntax", [])
		var e_syn: Array = robot.get("equipped_syntax", [])
		if not u_syn.has(syntax_id):
			u_syn.append(syntax_id)
		if not e_syn.has(syntax_id):
			e_syn.append(syntax_id)
		robot["unlocked_syntax"] = u_syn
		robot["equipped_syntax"] = e_syn
		logs.append("Hidden syntax unlocked: %s" % syntax_id)

	var rflag: Variant = rewards.get("rewardFlag", rewards.get("reward_flag", null))
	if rflag is Dictionary:
		var rf_dict: Dictionary = rflag as Dictionary
		var fkey: String = str(rf_dict.get("key", ""))
		if not fkey.is_empty():
			var flags: Dictionary = player.get("flags", {})
			flags[fkey] = rf_dict.get("value", true)
			player["flags"] = flags
			logs.append("Story record updated: %s" % fkey)

	var raw_codex: Variant = rewards.get("codexUnlocks", rewards.get("codex_unlocks", []))
	var codex_unlocks: Array = raw_codex as Array if raw_codex is Array else []
	var unlocked_codex: Array = next.get("unlocked_codex", [])
	for cid_var: Variant in codex_unlocks:
		var cid: String = str(cid_var)
		if not cid.is_empty() and not unlocked_codex.has(cid):
			unlocked_codex.append(cid)
	next["unlocked_codex"] = unlocked_codex

	var defeated: Array = next.get("defeated_enemy_ids", [])
	if not enemy_id.is_empty() and not defeated.has(enemy_id):
		defeated.append(enemy_id)
	next["defeated_enemy_ids"] = defeated

	next["player"] = player
	next["robot"] = robot
	logs.push_front("%s shattered! +%d XP, +%d Scrap, +%d Insight." % [enemy_name, xp_gain, scrap_gain, insight_gain])
	return {"state": next, "logs": logs}
