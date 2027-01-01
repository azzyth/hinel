class_name SkillTreeSystem
extends RefCounted

## Constellation Skill Tree & HINEL-0 Evolution Progression System.
## Hybrid unlock model:
## - Core story milestones unlock automatically when their chapter boss flag is earned.
## - Specialization/mastery nodes unlock with Insight (+ optional Scrap) once a parent is unlocked.
## - Legacy TechniqueTree nodes (tech-kalibrasi, syntax-early-stop, tech-cross-val) sync seamlessly.

const EVOLUTION_TIERS: Array[Dictionary] = [
	{"tier": 1, "code": "Mk.I", "title": "Prototype", "color": Color(0.84, 0.72, 0.36)},
	{"tier": 2, "code": "Mk.II", "title": "Linear Core", "color": Color(0.32, 0.88, 0.78)},
	{"tier": 3, "code": "Mk.III", "title": "Clean Filter", "color": Color(0.247, 0.94, 0.82)},
	{"tier": 4, "code": "Mk.IV", "title": "Canopy Ensemble", "color": Color(0.36, 0.94, 0.56)},
	{"tier": 5, "code": "Mk.V", "title": "Momentum Gyro", "color": Color(0.98, 0.76, 0.42)},
	{"tier": 6, "code": "Mk.VI", "title": "Audited Core", "color": Color(0.92, 0.44, 1.0)},
]

const BRANCH_META: Dictionary = {
	"core": {"label": "Core Frame", "color": Color(0.95, 0.82, 0.40)},
	"data": {"label": "Data & Metrics", "color": Color(0.247, 0.88, 0.78)},
	"trees": {"label": "Classical & Trees", "color": Color(0.34, 0.90, 0.56)},
	"optimization": {"label": "Optimization", "color": Color(0.98, 0.72, 0.44)},
	"deep": {"label": "Deep & Fairness", "color": Color(0.86, 0.42, 1.0)},
}


static func get_effective_unlocked_nodes(
	player: Dictionary,
	robot: Dictionary,
	skill_nodes: Array,
	dev_mode: bool = false
) -> Array[String]:
	var out: Array[String] = []
	var explicit_list: Array = robot.get("unlocked_skills", []) as Array
	var flags: Dictionary = player.get("flags", {}) as Dictionary
	var unlocked_techs: Array = robot.get("unlocked_techniques", []) as Array
	var unlocked_syn: Array = robot.get("unlocked_syntax", []) as Array

	for n_var: Variant in skill_nodes:
		if not (n_var is Dictionary):
			continue
		var n: Dictionary = n_var as Dictionary
		var nid: String = str(n.get("id", ""))
		if nid.is_empty():
			continue
		var mode: String = str(n.get("unlock_mode", "insight"))
		var sflag: String = str(n.get("story_flag", ""))
		var stech: String = str(n.get("sync_technique", ""))
		var ssyn: String = str(n.get("sync_syntax", ""))
		var is_open: bool = false
		if dev_mode or mode == "starter" or explicit_list.has(nid):
			is_open = true
		elif mode == "story" and not sflag.is_empty() and bool(flags.get(sflag, false)):
			is_open = true
		elif not stech.is_empty() and unlocked_techs.has(stech):
			is_open = true
		elif not ssyn.is_empty() and unlocked_syn.has(ssyn):
			is_open = true
		if is_open and not out.has(nid):
			out.append(nid)
	return out


static func can_unlock_node(
	node_id: String,
	player: Dictionary,
	robot: Dictionary,
	skill_nodes: Array,
	skill_nodes_by_id: Dictionary,
	dev_mode: bool = false
) -> Dictionary:
	if not skill_nodes_by_id.has(node_id):
		return {"ok": false, "reason": "Unknown skill node."}
	var unlocked: Array[String] = get_effective_unlocked_nodes(player, robot, skill_nodes, dev_mode)
	if unlocked.has(node_id):
		return {"ok": false, "reason": "Already unlocked."}

	var node: Dictionary = skill_nodes_by_id[node_id] as Dictionary
	var mode: String = str(node.get("unlock_mode", "insight"))
	if mode == "story":
		var flag_key: String = str(node.get("story_flag", ""))
		return {"ok": false, "reason": "Story milestone: clear %s to awaken." % str(node.get("chapter", flag_key))}

	var parents: Array = node.get("parents", []) as Array
	if not parents.is_empty():
		var any_parent: bool = false
		for p_var: Variant in parents:
			if unlocked.has(str(p_var)):
				any_parent = true
				break
		if not any_parent:
			return {"ok": false, "reason": "Unlock a connected parent star first."}

	var cost_ins: int = int(node.get("cost_insight", 0))
	var cost_scr: int = int(node.get("cost_scrap", 0))
	if int(player.get("insight", 0)) < cost_ins:
		return {"ok": false, "reason": "Need %d Insight." % cost_ins}
	if int(player.get("scrap", 0)) < cost_scr:
		return {"ok": false, "reason": "Need %d Scrap." % cost_scr}

	return {"ok": true, "node": node}


static func unlock_node(
	node_id: String,
	player: Dictionary,
	robot: Dictionary,
	skill_nodes: Array,
	skill_nodes_by_id: Dictionary,
	dev_mode: bool = false
) -> Dictionary:
	var chk: Dictionary = can_unlock_node(node_id, player, robot, skill_nodes, skill_nodes_by_id, dev_mode)
	if not bool(chk.get("ok", false)):
		return {"ok": false, "player": player, "robot": robot, "codex_unlocks": [], "message": str(chk.get("reason", "Locked."))}

	var node: Dictionary = chk["node"] as Dictionary
	var next_player: Dictionary = player.duplicate(true)
	var next_robot: Dictionary = robot.duplicate(true)

	next_player["insight"] = int(next_player.get("insight", 0)) - int(node.get("cost_insight", 0))
	next_player["scrap"] = int(next_player.get("scrap", 0)) - int(node.get("cost_scrap", 0))

	var u_skills: Array = (next_robot.get("unlocked_skills", ["core-prototype"]) as Array).duplicate(true)
	if not u_skills.has(node_id):
		u_skills.append(node_id)
	next_robot["unlocked_skills"] = u_skills

	# Sync legacy TechniqueTree IDs if mapped so Marta's shop & combat math stay unified
	var stech: String = str(node.get("sync_technique", ""))
	if not stech.is_empty():
		var techs: Array = (next_robot.get("unlocked_techniques", []) as Array).duplicate(true)
		if not techs.has(stech):
			techs.append(stech)
		next_robot["unlocked_techniques"] = techs

	var ssyn: String = str(node.get("sync_syntax", ""))
	if not ssyn.is_empty():
		var usyn: Array = (next_robot.get("unlocked_syntax", []) as Array).duplicate(true)
		var esyn: Array = (next_robot.get("equipped_syntax", []) as Array).duplicate(true)
		if not usyn.has(ssyn):
			usyn.append(ssyn)
		if not esyn.has(ssyn):
			esyn.append(ssyn)
		next_robot["unlocked_syntax"] = usyn
		next_robot["equipped_syntax"] = esyn

	var codex_list: Array[String] = []
	for cid_var: Variant in node.get("codex_unlocks", []):
		var cid: String = str(cid_var)
		if not cid.is_empty():
			codex_list.append(cid)

	return {
		"ok": true,
		"player": next_player,
		"robot": next_robot,
		"codex_unlocks": codex_list,
		"message": "Awakened skill star: %s!" % str(node.get("name", node_id)),
	}


static func get_unlocked_models(player: Dictionary, robot: Dictionary, skill_nodes: Array, dev_mode: bool = false) -> Array[String]:
	if dev_mode:
		return ["prototype", "logistic", "decision_tree", "random_forest", "mini_mlp"]
	var unlocked: Array[String] = get_effective_unlocked_nodes(player, robot, skill_nodes, false)
	var models: Array[String] = ["prototype"]
	# Keep Logistic available from the workshop sandbox too once unlocked OR if player already selected it
	if not models.has("logistic"):
		models.append("logistic")
	for n_var: Variant in skill_nodes:
		if not (n_var is Dictionary):
			continue
		var n: Dictionary = n_var as Dictionary
		var m: String = str(n.get("unlocks_model", ""))
		if not m.is_empty() and unlocked.has(str(n.get("id", ""))) and not models.has(m):
			models.append(m)
	return models


static func get_unlocked_optimizers(player: Dictionary, robot: Dictionary, skill_nodes: Array, dev_mode: bool = false) -> Array[String]:
	if dev_mode:
		return ["sgd", "momentum", "adam"]
	var unlocked: Array[String] = get_effective_unlocked_nodes(player, robot, skill_nodes, false)
	var opts: Array[String] = ["sgd"]
	if unlocked.has("opt-momentum-gyro"):
		opts.append("momentum")
	if unlocked.has("opt-adam"):
		opts.append("adam")
	return opts


static func get_evolution_tier(player: Dictionary, robot: Dictionary, skill_nodes: Array, dev_mode: bool = false) -> Dictionary:
	var unlocked: Array[String] = get_effective_unlocked_nodes(player, robot, skill_nodes, dev_mode)
	var max_tier: int = 1
	for n_var: Variant in skill_nodes:
		if not (n_var is Dictionary):
			continue
		var n: Dictionary = n_var as Dictionary
		if unlocked.has(str(n.get("id", ""))):
			max_tier = maxi(max_tier, int(n.get("evolution_tier", 0)))
	return EVOLUTION_TIERS[clampi(max_tier - 1, 0, EVOLUTION_TIERS.size() - 1)]


static func collect_skill_bonuses(player: Dictionary, robot: Dictionary, skill_nodes: Array, dev_mode: bool = false) -> Dictionary:
	var unlocked: Array[String] = get_effective_unlocked_nodes(player, robot, skill_nodes, dev_mode)
	var val_bonus: float = 0.0
	var pow_bonus: int = 0
	for n_var: Variant in skill_nodes:
		if not (n_var is Dictionary):
			continue
		var n: Dictionary = n_var as Dictionary
		if not unlocked.has(str(n.get("id", ""))):
			continue
		# Avoid double-counting bonuses already counted by synced techniques in CombatMath!
		if not str(n.get("sync_technique", "")).is_empty():
			continue
		var eff: Dictionary = n.get("effect", {}) as Dictionary
		val_bonus += float(eff.get("validation_bonus", 0.0))
		pow_bonus += int(eff.get("power_bonus", 0))
	return {
		"validation_bonus": minf(0.18, val_bonus),
		"power_bonus": pow_bonus,
	}


static func get_progress_summary(
	player: Dictionary,
	robot: Dictionary,
	defeated_enemy_ids: Array,
	unlocked_codex: Array,
	db: ContentDB,
	dev_mode: bool = false
) -> Dictionary:
	var flags: Dictionary = player.get("flags", {}) as Dictionary
	var chapters_done: int = 0
	for cflag: String in ["story.bab1.complete", "story.bab2.complete", "story.bab3.complete", "story.bab4.complete", "story.bab5.complete"]:
		if bool(flags.get(cflag, false)):
			chapters_done += 1

	var notes_found: int = 0
	for nflag: String in ["story.bab2.note1-found", "story.bab3.note2-found", "story.bab4.note3-found", "story.bab5.note4-found", "story.bab5.note5-found"]:
		if bool(flags.get(nflag, false)):
			notes_found += 1

	var crew_count: int = 2 # Hinel + HINEL-0
	if bool(flags.get("story.bab1.bob-met", false)):
		crew_count += 1
	if bool(flags.get("story.bab1.marta-met", false)) or bool(flags.get("story.bab1.complete", false)):
		crew_count += 1
	if bool(flags.get("story.bab2.nora-joined", false)):
		crew_count += 1
	if bool(flags.get("story.bab3.tala-joined", false)):
		crew_count += 1
	if bool(flags.get("story.bab5.kaelen-joined", false)):
		crew_count += 1

	var total_bosses: int = 0
	var defeated_bosses: int = 0
	for e_var: Variant in db.enemies:
		if not (e_var is Dictionary):
			continue
		var e: Dictionary = e_var as Dictionary
		if str(e.get("kind", "")) == "negafront":
			total_bosses += 1
			if defeated_enemy_ids.has(str(e.get("id", ""))):
				defeated_bosses += 1

	var unlocked_nodes: Array[String] = get_effective_unlocked_nodes(player, robot, db.skill_nodes, dev_mode)
	var available_insight: int = 0
	for n_var: Variant in db.skill_nodes:
		if not (n_var is Dictionary):
			continue
		var nid: String = str((n_var as Dictionary).get("id", ""))
		if bool(can_unlock_node(nid, player, robot, db.skill_nodes, db.skill_nodes_by_id, dev_mode).get("ok", false)):
			available_insight += 1

	return {
		"evolution": get_evolution_tier(player, robot, db.skill_nodes, dev_mode),
		"chapters_done": chapters_done,
		"chapters_total": 5,
		"finale_done": bool(flags.get("story.finale.complete", false)),
		"bosses_defeated": defeated_bosses,
		"bosses_total": maxi(1, total_bosses),
		"codex_unlocked": unlocked_codex.size(),
		"codex_total": maxi(1, db.codex.size()),
		"notes_found": notes_found,
		"notes_total": 5,
		"crew_count": mini(7, crew_count),
		"crew_total": 7,
		"nodes_unlocked": unlocked_nodes.size(),
		"nodes_total": maxi(1, db.skill_nodes.size()),
		"available_insight_nodes": available_insight,
	}
