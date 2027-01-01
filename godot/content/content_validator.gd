class_name ContentValidator
extends SceneTree

## Headless content schema + cross-reference + dialogue graph reachability validator.
## Run standalone: godot --headless --path godot --script res://content/content_validator.gd

const VALID_EXPRESSIONS: Array[String] = ["neutral", "smile", "sad", "worried", "determined", "surprised"]
const VALID_BANTER_TRIGGERS: Array[String] = ["zone_enter", "flag_set", "overfit_warning", "manual"]


func _initialize() -> void:
	var errors: Array[String] = validate_all()
	if errors.is_empty():
		print("Content valid: all schemas, cross-references, and dialogue graphs passed.")
		quit(0)
	else:
		push_error("Content validation failed (%d issues):" % errors.size())
		for err: String in errors:
			push_error(" - %s" % err)
		quit(1)


static func validate_all() -> Array[String]:
	var db: ContentDB = ContentDB.new()
	var errors: Array[String] = db.load_all()

	_check_duplicate_ids(db.characters, "character", errors)
	_check_duplicate_ids(db.dialogues, "dialogue", errors)
	_check_duplicate_ids(db.enemies, "enemy", errors)
	_check_duplicate_ids(db.techniques, "technique", errors)
	_check_duplicate_ids(db.syntax_fragments, "syntax", errors)
	_check_duplicate_ids(db.items, "item", errors)
	_check_duplicate_ids(db.codex, "codex", errors)
	_check_duplicate_ids(db.zones, "zone", errors)
	_check_duplicate_ids(db.banters, "banter", errors)
	_check_duplicate_ids(db.skill_nodes, "skill_node", errors)

	# Validate characters & art asset paths if non-empty
	for c_var: Variant in db.characters:
		var c: Dictionary = c_var as Dictionary
		var cid: String = str(c.get("id", ""))
		if str(c.get("name", "")).is_empty():
			errors.append("character '%s': missing name" % cid)
		var role: String = str(c.get("role", ""))
		if not ["mc", "automaton", "npc", "boss"].has(role):
			errors.append("character '%s': invalid role '%s'" % [cid, role])
		for art_key: String in ["portrait", "sprite", "sheet"]:
			var apath: String = str(c.get(art_key, ""))
			if not apath.is_empty() and not FileAccess.file_exists(apath):
				errors.append("character '%s': missing asset '%s'" % [cid, apath])

	# Validate dialogue graphs (speakers, targets, items, battles, codex, reachability, orphans)
	for g_var: Variant in db.dialogues:
		var graph: Dictionary = g_var as Dictionary
		var gid: String = str(graph.get("id", ""))
		var start_id: String = str(graph.get("start", ""))
		var nodes: Dictionary = graph.get("nodes", {})
		if not nodes.has(start_id):
			errors.append("dialogue '%s': start node '%s' not found" % [gid, start_id])
			continue

		for nid_var: Variant in nodes.keys():
			var nid: String = str(nid_var)
			var node: Dictionary = nodes[nid]
			var ntype: String = str(node.get("type", ""))
			match ntype:
				"line":
					var speaker: String = str(node.get("speaker", ""))
					if not db.characters_by_id.has(speaker):
						errors.append("dialogue '%s/%s': unknown speaker '%s'" % [gid, nid, speaker])
					var expr: String = str(node.get("expression", "neutral")).to_lower()
					if not VALID_EXPRESSIONS.has(expr):
						errors.append("dialogue '%s/%s': unknown expression '%s'" % [gid, nid, expr])
					_check_target(nodes, str(node.get("next", "")), gid, errors)
				"choice":
					if node.has("expression"):
						var cexpr: String = str(node.get("expression", "neutral")).to_lower()
						if not VALID_EXPRESSIONS.has(cexpr):
							errors.append("dialogue '%s/%s': unknown choice expression '%s'" % [gid, nid, cexpr])
					var opts: Array = node.get("options", [])
					if opts.is_empty():
						errors.append("dialogue '%s/%s': choice has no options" % [gid, nid])
					for opt_var: Variant in opts:
						var opt: Dictionary = opt_var as Dictionary
						_check_target(nodes, str(opt.get("next", "")), gid, errors)
				"action":
					_check_target(nodes, str(node.get("next", "")), gid, errors)
					var act: Dictionary = node.get("action", {})
					var akind: String = str(act.get("kind", ""))
					if akind == "add-item":
						var iid: String = str(act.get("itemId", ""))
						if not db.items_by_id.has(iid):
							errors.append("dialogue '%s/%s': unknown item '%s'" % [gid, nid, iid])
					elif akind == "start-battle":
						var eid: String = str(act.get("enemyId", ""))
						if not db.enemies_by_id.has(eid):
							errors.append("dialogue '%s/%s': unknown enemy '%s'" % [gid, nid, eid])
					elif akind == "unlock-codex":
						var codex_id: String = str(act.get("codexId", ""))
						if not db.codex_by_id.has(codex_id):
							errors.append("dialogue '%s/%s': unknown codex '%s'" % [gid, nid, codex_id])
				"end":
					pass
				_:
					errors.append("dialogue '%s/%s': unknown node type '%s'" % [gid, nid, ntype])

		_check_reachability(gid, start_id, nodes, errors)

	# Validate enemies (first phase at 100% HP, valid rewards & defeat dialogue)
	for e_var: Variant in db.enemies:
		var enemy: Dictionary = e_var as Dictionary
		var eid: String = str(enemy.get("id", ""))
		var phases: Array = enemy.get("phases", [])
		if phases.is_empty():
			errors.append("enemy '%s': must define at least one phase" % eid)
		else:
			var first_phase: Dictionary = phases[0]
			if not is_equal_approx(float(first_phase.get("atHpPercent", 0.0)), 1.0):
				errors.append("enemy '%s': first phase must start at 100%% HP (atHpPercent = 1.0)" % eid)
		var rewards: Dictionary = enemy.get("rewards", {})
		var tid: String = str(rewards.get("techniqueId", ""))
		if not tid.is_empty() and not db.techniques_by_id.has(tid):
			errors.append("enemy '%s': unknown reward technique '%s'" % [eid, tid])
		var sid: String = str(rewards.get("syntaxId", ""))
		if not sid.is_empty() and not db.syntax_by_id.has(sid):
			errors.append("enemy '%s': unknown reward syntax '%s'" % [eid, sid])
		var iid: String = str(rewards.get("itemId", ""))
		if not iid.is_empty() and not db.items_by_id.has(iid):
			errors.append("enemy '%s': unknown reward item '%s'" % [eid, iid])
		var def_dlg: String = str(enemy.get("defeatDialogueId", ""))
		if not def_dlg.is_empty() and not db.dialogues_by_id.has(def_dlg):
			errors.append("enemy '%s': unknown defeat dialogue '%s'" % [eid, def_dlg])
		for cid_var: Variant in rewards.get("codexUnlocks", []):
			var cid: String = str(cid_var)
			if not db.codex_by_id.has(cid):
				errors.append("enemy '%s': unknown reward codex '%s'" % [eid, cid])

	# Validate 8-zone World Map graph, atmosphere profiles, portals, spawn tags & unlock flags
	if db.zones.is_empty():
		errors.append("zones.json: must define world zones")
	for z_var: Variant in db.zones:
		var z: Dictionary = z_var as Dictionary
		var zid: String = str(z.get("id", ""))
		if str(z.get("name", "")).is_empty():
			errors.append("zone '%s': missing name" % zid)
		var atmo_path: String = str(z.get("atmosphere_profile_path", ""))
		if atmo_path.is_empty() or not FileAccess.file_exists(atmo_path):
			errors.append("zone '%s': missing atmosphere_profile_path '%s'" % [zid, atmo_path])
		var scene_path: String = str(z.get("scene_path", ""))
		if scene_path.is_empty():
			errors.append("zone '%s': missing scene_path" % zid)
		elif bool(z.get("implemented", false)) and not FileAccess.file_exists(scene_path):
			errors.append("zone '%s': implemented scene_path missing '%s'" % [zid, scene_path])
		var uflag: String = str(z.get("unlock_flag", ""))
		if not uflag.is_empty() and not _is_valid_flag_name(uflag):
			errors.append("zone '%s': invalid unlock_flag format '%s'" % [zid, uflag])
		var cflag: String = str(z.get("completed_flag", ""))
		if not cflag.is_empty() and not _is_valid_flag_name(cflag):
			errors.append("zone '%s': invalid completed_flag format '%s'" % [zid, cflag])
		var spawns: Array = z.get("spawns", [])
		var def_spawn: String = str(z.get("default_spawn", "default"))
		if not spawns.has(def_spawn):
			errors.append("zone '%s': default_spawn '%s' not listed in spawns" % [zid, def_spawn])
		for npc_var: Variant in z.get("npcs", []):
			var npc_id: String = str(npc_var)
			if not db.characters_by_id.has(npc_id):
				errors.append("zone '%s': unknown npc '%s'" % [zid, npc_id])
		for en_var: Variant in z.get("enemies", []):
			var en_id: String = str(en_var)
			if not db.enemies_by_id.has(en_id):
				errors.append("zone '%s': unknown enemy '%s'" % [zid, en_id])
		for p_var: Variant in z.get("portals", []):
			var p: Dictionary = p_var as Dictionary
			var pid: String = str(p.get("id", ""))
			var tzone: String = str(p.get("target_zone", ""))
			var tspawn: String = str(p.get("target_spawn", ""))
			if not db.zones_by_id.has(tzone):
				errors.append("zone '%s' portal '%s': broken target_zone '%s'" % [zid, pid, tzone])
			else:
				var tz: Dictionary = db.zones_by_id[tzone] as Dictionary
				var tz_spawns: Array = tz.get("spawns", [])
				if tspawn.is_empty() or not tz_spawns.has(tspawn):
					errors.append("zone '%s' portal '%s': unknown target_spawn '%s' in '%s'" % [zid, pid, tspawn, tzone])
			var pflag: String = str(p.get("unlock_flag", ""))
			if not pflag.is_empty() and not _is_valid_flag_name(pflag):
				errors.append("zone '%s' portal '%s': invalid unlock_flag '%s'" % [zid, pid, pflag])

	# Validate curriculum.json aligns with every zone in zones.json
	var curriculum_zones: Dictionary = {}
	for cur_idx: int in db.curriculum.size():
		var cur_var: Variant = db.curriculum[cur_idx]
		if not (cur_var is Dictionary):
			errors.append("curriculum[%d]: entry must be a Dictionary" % cur_idx)
			continue
		var cur: Dictionary = cur_var as Dictionary
		var czid: String = str(cur.get("zoneId", ""))
		if czid.is_empty():
			errors.append("curriculum[%d]: missing zoneId" % cur_idx)
		elif not db.zones_by_id.has(czid):
			errors.append("curriculum[%d]: unknown zoneId '%s'" % [cur_idx, czid])
		else:
			curriculum_zones[czid] = true
	for zid_var: Variant in db.zones_by_id.keys():
		var zid_str: String = str(zid_var)
		var parent: String = str((db.zones_by_id[zid_var] as Dictionary).get("parent_zone", ""))
		if not parent.is_empty() and not db.zones_by_id.has(parent):
			errors.append("zone '%s': unknown parent_zone '%s'" % [zid_str, parent])
		if not curriculum_zones.has(zid_str) and parent.is_empty():
			errors.append("curriculum.json: missing coverage for zone '%s'" % zid_str)

	# Validate banter.json entries (IDs, triggers, zones, lines, speakers, expressions)
	for b_var: Variant in db.banters:
		if not (b_var is Dictionary):
			errors.append("banter.json: entry must be a Dictionary")
			continue
		var b: Dictionary = b_var as Dictionary
		var bid: String = str(b.get("id", ""))
		var trig: String = str(b.get("trigger", ""))
		if not VALID_BANTER_TRIGGERS.has(trig):
			errors.append("banter '%s': invalid trigger '%s'" % [bid, trig])
		var tflag: String = str(b.get("trigger_flag", ""))
		if trig == "flag_set" and (tflag.is_empty() or not _is_valid_flag_name(tflag)):
			errors.append("banter '%s': flag_set trigger requires valid trigger_flag '%s'" % [bid, tflag])
		var bzone: String = str(b.get("zone_id", ""))
		if not bzone.is_empty() and not db.zones_by_id.has(bzone):
			errors.append("banter '%s': unknown zone_id '%s'" % [bid, bzone])
		var lines: Array = b.get("lines", [])
		if lines.is_empty():
			errors.append("banter '%s': lines must not be empty" % bid)
		for l_idx: int in lines.size():
			var l_var: Variant = lines[l_idx]
			if not (l_var is Dictionary):
				errors.append("banter '%s' line %d: must be a Dictionary" % [bid, l_idx])
				continue
			var line: Dictionary = l_var as Dictionary
			var spk: String = str(line.get("speaker", ""))
			if not db.characters_by_id.has(spk):
				errors.append("banter '%s' line %d: unknown speaker '%s'" % [bid, l_idx, spk])
			var expr: String = str(line.get("expression", "")).to_lower()
			if not VALID_EXPRESSIONS.has(expr):
				errors.append("banter '%s' line %d: invalid expression '%s'" % [bid, l_idx, expr])
			if str(line.get("text", "")).strip_edges().is_empty():
				errors.append("banter '%s' line %d: text must not be empty" % [bid, l_idx])

	# Validate skill_tree.json constellation graph
	var valid_branches: Array[String] = ["core", "data", "trees", "optimization", "deep"]
	for sn_var: Variant in db.skill_nodes:
		if not (sn_var is Dictionary):
			errors.append("skill_tree.json: entry must be a Dictionary")
			continue
		var sn: Dictionary = sn_var as Dictionary
		var snid: String = str(sn.get("id", ""))
		if not valid_branches.has(str(sn.get("branch", ""))):
			errors.append("skill_node '%s': invalid branch '%s'" % [snid, str(sn.get("branch", ""))])
		for par_var: Variant in sn.get("parents", []):
			var pid: String = str(par_var)
			if not db.skill_nodes_by_id.has(pid):
				errors.append("skill_node '%s': unknown parent '%s'" % [snid, pid])
		var st_flag: String = str(sn.get("story_flag", ""))
		if not st_flag.is_empty() and not _is_valid_flag_name(st_flag):
			errors.append("skill_node '%s': invalid story_flag '%s'" % [snid, st_flag])
		for cid_var: Variant in sn.get("codex_unlocks", []):
			var cid: String = str(cid_var)
			if not db.codex_by_id.has(cid):
				errors.append("skill_node '%s': unknown codex '%s'" % [snid, cid])
		var st_tech: String = str(sn.get("sync_technique", ""))
		if not st_tech.is_empty() and not db.techniques_by_id.has(st_tech):
			errors.append("skill_node '%s': unknown sync_technique '%s'" % [snid, st_tech])
		var st_syn: String = str(sn.get("sync_syntax", ""))
		if not st_syn.is_empty() and not db.syntax_by_id.has(st_syn):
			errors.append("skill_node '%s': unknown sync_syntax '%s'" % [snid, st_syn])

	return errors


static func _is_valid_flag_name(flag_name: String) -> bool:
	if flag_name.is_empty() or flag_name.contains(" "):
		return false
	return flag_name.contains(".")


static func _check_duplicate_ids(entries: Array, label: String, errors: Array[String]) -> void:
	var seen: Dictionary = {}
	for entry_var: Variant in entries:
		if not (entry_var is Dictionary):
			continue
		var id_val: String = str((entry_var as Dictionary).get("id", ""))
		if id_val.is_empty():
			errors.append("%s: entry missing id" % label)
			continue
		if seen.has(id_val):
			errors.append("%s: duplicate id '%s'" % [label, id_val])
		seen[id_val] = true


static func _check_target(nodes: Dictionary, target: String, gid: String, errors: Array[String]) -> void:
	if not target.is_empty() and not nodes.has(target):
		errors.append("dialogue '%s': target node '%s' not found" % [gid, target])


static func _check_reachability(gid: String, start_id: String, nodes: Dictionary, errors: Array[String]) -> void:
	var visited: Dictionary = {}
	var queue: Array[String] = [start_id]
	var has_end: bool = false

	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if visited.has(cur):
			continue
		visited[cur] = true
		if not nodes.has(cur):
			continue
		var node: Dictionary = nodes[cur]
		var ntype: String = str(node.get("type", ""))
		if ntype == "end":
			has_end = true
			continue
		if ntype == "line" or ntype == "action":
			var nxt: String = str(node.get("next", ""))
			if not nxt.is_empty():
				queue.append(nxt)
		elif ntype == "choice":
			for opt_var: Variant in node.get("options", []):
				var opt: Dictionary = opt_var as Dictionary
				var nxt: String = str(opt.get("next", ""))
				if not nxt.is_empty():
					queue.append(nxt)

	if not has_end:
		errors.append("dialogue '%s': no reachable end node" % gid)
	for nid_var: Variant in nodes.keys():
		var nid: String = str(nid_var)
		if not visited.has(nid):
			errors.append("dialogue '%s': orphan unreachable node '%s'" % [gid, nid])
