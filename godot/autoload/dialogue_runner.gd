extends Node

## Runs data-driven dialogue graphs with 100-step action loop protection and VN backlog history.

signal dialogue_started(graph_id: String)
signal node_changed(node: Dictionary)
signal dialogue_ended(graph_id: String)

const MAX_ACTION_STEPS: int = 100
const MAX_BACKLOG_ENTRIES: int = 120

var active_graph_id: String = ""
var active_node_id: String = ""
var backlog: Array[Dictionary] = []


func is_active() -> bool:
	return not active_graph_id.is_empty()


func start_dialogue(graph_id: String) -> bool:
	if not GameState.db.dialogues_by_id.has(graph_id):
		return false
	var graph: Dictionary = GameState.db.dialogues_by_id[graph_id]
	active_graph_id = graph_id
	dialogue_started.emit(graph_id)
	_resolve_node(graph, str(graph.get("start", "")))
	return true


func advance() -> void:
	if not is_active():
		return
	var graph: Dictionary = GameState.db.dialogues_by_id.get(active_graph_id, {})
	var nodes: Dictionary = graph.get("nodes", {})
	var node: Dictionary = nodes.get(active_node_id, {})
	var ntype: String = str(node.get("type", ""))
	if ntype == "line":
		var nxt: String = str(node.get("next", ""))
		if nxt.is_empty():
			_end_dialogue()
		else:
			_resolve_node(graph, nxt)
	elif ntype == "end":
		_end_dialogue()


func choose_option(index: int) -> void:
	if not is_active():
		return
	var graph: Dictionary = GameState.db.dialogues_by_id.get(active_graph_id, {})
	var nodes: Dictionary = graph.get("nodes", {})
	var node: Dictionary = nodes.get(active_node_id, {})
	if str(node.get("type", "")) != "choice":
		return
	var opts: Array = node.get("options", [])
	if index < 0 or index >= opts.size():
		return
	var opt: Dictionary = opts[index]
	var cond: Dictionary = opt.get("condition", {})
	if not cond.is_empty() and not GameState.eval_condition(cond):
		return
	var sf: Variant = opt.get("setFlag", null)
	if sf is Dictionary:
		var sf_d: Dictionary = sf as Dictionary
		GameState.set_flag(str(sf_d.get("key", "")), sf_d.get("value", true))
	_push_backlog("Hinel Danka (Choice)", str(opt.get("label", "")))
	_resolve_node(graph, str(opt.get("next", "")))


func _resolve_node(graph: Dictionary, start_node_id: String) -> void:
	var nodes: Dictionary = graph.get("nodes", {})
	var cur_id: String = start_node_id

	for _guard in MAX_ACTION_STEPS:
		if not nodes.has(cur_id):
			_end_dialogue()
			return
		var node: Dictionary = nodes[cur_id]
		var ntype: String = str(node.get("type", ""))

		if ntype == "line":
			active_node_id = cur_id
			var speaker_id: String = str(node.get("speaker", ""))
			var char_def: Dictionary = GameState.db.characters_by_id.get(speaker_id, {})
			var speaker_name: String = str(char_def.get("name", speaker_id))
			_push_backlog(speaker_name, str(node.get("text", "")))
			node_changed.emit(node)
			return

		if ntype == "choice":
			active_node_id = cur_id
			node_changed.emit(node)
			return

		if ntype == "end":
			_end_dialogue()
			return

		if ntype == "action":
			var act: Dictionary = node.get("action", {})
			var stop_dialogue: bool = _apply_action(act)
			if stop_dialogue:
				_end_dialogue()
				return
			var nxt: String = str(node.get("next", ""))
			if nxt.is_empty():
				_end_dialogue()
				return
			cur_id = nxt
		else:
			_end_dialogue()
			return

	_end_dialogue()


func _apply_action(act: Dictionary) -> bool:
	var kind: String = str(act.get("kind", ""))
	match kind:
		"set-flag":
			GameState.set_flag(str(act.get("key", "")), act.get("value", true))
		"add-item":
			GameState.add_item(str(act.get("itemId", "")), int(act.get("count", 1)))
			GameState.emit_notice("Received %s." % str(GameState.db.items_by_id.get(str(act.get("itemId", "")), {}).get("name", "item")))
		"add-scrap":
			var amt: int = int(act.get("amount", 0))
			GameState.add_scrap(amt)
			GameState.emit_notice("Received +%d Scrap." % amt)
		"add-insight":
			var insight_amt: int = int(act.get("amount", 0))
			GameState.player["insight"] = int(GameState.player.get("insight", 0)) + insight_amt
			GameState.emit_notice("Received +%d Insight." % insight_amt)
			GameState.state_changed.emit()
		"heal-robot":
			GameState.heal_robot_percent(0.5)
			GameState.emit_notice("HINEL-0 chassis restored by 50%% HP.")
		"unlock-codex":
			GameState.unlock_codex(str(act.get("codexId", "")))
		"open-shop":
			GameState.shop_requested.emit()
			return true
		"start-battle":
			GameState.begin_battle(str(act.get("enemyId", "")))
			return true
	return false


func _push_backlog(speaker: String, text: String) -> void:
	backlog.append({"speaker": speaker, "text": text})
	if backlog.size() > MAX_BACKLOG_ENTRIES:
		backlog.pop_front()


func _end_dialogue() -> void:
	var finished_id: String = active_graph_id
	active_graph_id = ""
	active_node_id = ""
	if not finished_id.is_empty():
		dialogue_ended.emit(finished_id)
		GameState.on_dialogue_ended(finished_id)
