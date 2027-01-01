class_name CortexLink
extends RefCounted

## Non-blocking Cortex Link radio/resonance party banter controller.
## Evaluates zone, flag, overfit, and manual triggers, persists one-shot state under
## player["flags"]["banter.seen.<id>"], enforces cooldowns, and queues during dialogues or combat.

signal banter_started(banter_id: String, lines: Array)
signal banter_line_changed(line: Dictionary, index: int, total: int)
signal banter_ended(banter_id: String)

var active_banter_id: String = ""
var active_lines: Array = []
var active_index: int = -1
var pending_queue: Array[Dictionary] = []
var last_played_msec: Dictionary = {}

# Optional test overrides when running headless unit tests without autoloads.
var _test_banters: Array = []
var _test_player: Dictionary = {}
var _test_unlocked_syntax: Array = []
var _test_zone_id: String = ""
var _test_blocked: bool = false
var _use_test_context: bool = false


func set_test_context(
	banters: Array,
	player: Dictionary,
	unlocked_syntax: Array = [],
	current_zone_id: String = "",
	blocked: bool = false
) -> void:
	_test_banters = banters
	_test_player = player
	_test_unlocked_syntax = unlocked_syntax
	_test_zone_id = current_zone_id
	_test_blocked = blocked
	_use_test_context = true


func clear_test_context() -> void:
	_test_banters = []
	_test_player = {}
	_test_unlocked_syntax = []
	_test_zone_id = ""
	_test_blocked = false
	_use_test_context = false


func is_active() -> bool:
	return not active_banter_id.is_empty()


func on_zone_entered(zone_id: String) -> void:
	for entry_var: Variant in _get_banters():
		if not (entry_var is Dictionary):
			continue
		var entry: Dictionary = entry_var as Dictionary
		if str(entry.get("trigger", "")) != "zone_enter":
			continue
		var entry_zone: String = str(entry.get("zone_id", ""))
		if not entry_zone.is_empty() and entry_zone != zone_id:
			continue
		_enqueue_or_start(entry)


func on_flag_set(flag_key: String, value: Variant = true) -> void:
	if flag_key.is_empty() or flag_key.begins_with("banter.seen."):
		return
	if not bool(value):
		return
	var cur_zone: String = _get_current_zone_id()
	for entry_var: Variant in _get_banters():
		if not (entry_var is Dictionary):
			continue
		var entry: Dictionary = entry_var as Dictionary
		if str(entry.get("trigger", "")) != "flag_set":
			continue
		if str(entry.get("trigger_flag", "")) != flag_key:
			continue
		var entry_zone: String = str(entry.get("zone_id", ""))
		if not entry_zone.is_empty() and entry_zone != cur_zone:
			continue
		_enqueue_or_start(entry)


func on_overfit_warning(zone_id: String = "") -> void:
	var cur_zone: String = zone_id if not zone_id.is_empty() else _get_current_zone_id()
	for entry_var: Variant in _get_banters():
		if not (entry_var is Dictionary):
			continue
		var entry: Dictionary = entry_var as Dictionary
		if str(entry.get("trigger", "")) != "overfit_warning":
			continue
		var entry_zone: String = str(entry.get("zone_id", ""))
		if not entry_zone.is_empty() and entry_zone != cur_zone:
			continue
		_enqueue_or_start(entry)


func trigger_manual(banter_id: String, ignore_once: bool = false) -> bool:
	var target: Dictionary = _find_banter(banter_id)
	if target.is_empty():
		return false
	if ignore_once:
		var lines: Array = target.get("lines", [])
		if lines.is_empty() or _is_already_active_or_queued(banter_id):
			return false
		if is_active() or _is_blocked():
			pending_queue.append(target)
		else:
			_start_banter(target)
		return true
	return _enqueue_or_start(target)


func flush_queue() -> void:
	if is_active() or _is_blocked():
		return
	while not pending_queue.is_empty():
		var next_entry: Dictionary = pending_queue.pop_front()
		if _can_trigger(next_entry, false):
			_start_banter(next_entry)
			return


func advance_line() -> void:
	if not is_active():
		return
	active_index += 1
	if active_index < active_lines.size():
		var line_var: Variant = active_lines[active_index]
		var line: Dictionary = line_var as Dictionary if line_var is Dictionary else {}
		banter_line_changed.emit(line, active_index, active_lines.size())
		return
	var finished_id: String = active_banter_id
	active_banter_id = ""
	active_lines = []
	active_index = -1
	banter_ended.emit(finished_id)
	flush_queue()


func dismiss() -> void:
	if not is_active():
		return
	var finished_id: String = active_banter_id
	active_banter_id = ""
	active_lines = []
	active_index = -1
	banter_ended.emit(finished_id)
	flush_queue()


func clear() -> void:
	var had_active: bool = is_active()
	var prev_id: String = active_banter_id
	active_banter_id = ""
	active_lines = []
	active_index = -1
	pending_queue.clear()
	last_played_msec.clear()
	if had_active:
		banter_ended.emit(prev_id)


func _enqueue_or_start(entry: Dictionary) -> bool:
	if not _can_trigger(entry, true):
		return false
	if is_active() or _is_blocked():
		pending_queue.append(entry)
		return true
	_start_banter(entry)
	return true


func _can_trigger(entry: Dictionary, check_queue: bool) -> bool:
	var bid: String = str(entry.get("id", ""))
	if bid.is_empty():
		return false
	var lines: Array = entry.get("lines", [])
	if lines.is_empty():
		return false
	if check_queue and _is_already_active_or_queued(bid):
		return false
	if not check_queue and active_banter_id == bid:
		return false

	var player: Dictionary = _get_player()
	var flags: Dictionary = player.get("flags", {})
	if bool(entry.get("once", true)) and bool(flags.get("banter.seen." + bid, false)):
		return false

	var cd_sec: float = float(entry.get("cooldown_sec", 0.0))
	if cd_sec > 0.0 and last_played_msec.has(bid):
		var elapsed_sec: float = float(Time.get_ticks_msec() - int(last_played_msec[bid])) / 1000.0
		if elapsed_sec < cd_sec:
			return false

	var cond_var: Variant = entry.get("condition", {})
	if cond_var is Dictionary and not (cond_var as Dictionary).is_empty():
		var inv: Dictionary = player.get("inventory", {})
		var unlocked_syntax: Array = _get_unlocked_syntax()
		if not ConditionEval.evaluate(cond_var as Dictionary, flags, inv, unlocked_syntax):
			return false

	return true


func _start_banter(entry: Dictionary) -> void:
	var bid: String = str(entry.get("id", ""))
	var raw_lines: Array = entry.get("lines", [])
	if raw_lines.is_empty():
		return
	active_banter_id = bid
	active_lines = raw_lines.duplicate(true)
	active_index = 0
	last_played_msec[bid] = Time.get_ticks_msec()
	if bool(entry.get("once", true)):
		_mark_seen(bid)
	banter_started.emit(active_banter_id, active_lines)
	var first_var: Variant = active_lines[0]
	var first_line: Dictionary = first_var as Dictionary if first_var is Dictionary else {}
	banter_line_changed.emit(first_line, 0, active_lines.size())


func _mark_seen(banter_id: String) -> void:
	var player: Dictionary = _get_player()
	if player.is_empty() and not _use_test_context:
		return
	var flags: Dictionary = player.get("flags", {})
	flags["banter.seen." + banter_id] = true
	player["flags"] = flags


func _is_already_active_or_queued(banter_id: String) -> bool:
	if active_banter_id == banter_id:
		return true
	for queued: Dictionary in pending_queue:
		if str(queued.get("id", "")) == banter_id:
			return true
	return false


func _find_banter(banter_id: String) -> Dictionary:
	for entry_var: Variant in _get_banters():
		if entry_var is Dictionary and str((entry_var as Dictionary).get("id", "")) == banter_id:
			return entry_var as Dictionary
	return {}


func _get_banters() -> Array:
	if _use_test_context:
		return _test_banters
	var gs: Node = _get_autoload("GameState")
	if gs == null:
		return []
	var db_var: Variant = gs.get("db")
	if db_var is Object:
		var raw: Variant = (db_var as Object).get("banters")
		if raw is Array:
			return raw as Array
	return []


func _get_player() -> Dictionary:
	if _use_test_context:
		return _test_player
	var gs: Node = _get_autoload("GameState")
	if gs == null:
		return {}
	var p: Variant = gs.get("player")
	return p as Dictionary if p is Dictionary else {}


func _get_unlocked_syntax() -> Array:
	if _use_test_context:
		return _test_unlocked_syntax
	var gs: Node = _get_autoload("GameState")
	if gs == null:
		return []
	var rob_var: Variant = gs.get("robot")
	if rob_var is Dictionary:
		var syn_var: Variant = (rob_var as Dictionary).get("unlocked_syntax", [])
		if syn_var is Array:
			return syn_var as Array
	return []


func _get_current_zone_id() -> String:
	if _use_test_context:
		return _test_zone_id
	var gs: Node = _get_autoload("GameState")
	if gs == null:
		return ""
	return str(gs.get("zone_id"))


func _is_blocked() -> bool:
	if _use_test_context:
		return _test_blocked
	var dr: Node = _get_autoload("DialogueRunner")
	if dr != null and bool(dr.call("is_active")):
		return true
	var gs: Node = _get_autoload("GameState")
	if gs != null and bool(gs.get("in_battle")):
		return true
	return false


func _get_autoload(autoload_name: String) -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null(autoload_name)
	return null
