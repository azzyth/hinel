class_name SaveManager
extends RefCounted

## Versioned JSON persistence with strict migration chain (v1 -> v2 -> v3).
## Game display version follows owner scheme: 0.10 baseline -> 1.10 major -> 1.20 minor.

const SAVE_VERSION: int = 3
const GAME_VERSION: String = "1.20"
const DEFAULT_SAVE_PATH: String = "user://hinel_save.json"


static func to_save_data(state: Dictionary) -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"game_version": GAME_VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"player": state.get("player", {}).duplicate(true),
		"robot": state.get("robot", {}).duplicate(true),
		"defeated_enemy_ids": state.get("defeated_enemy_ids", []).duplicate(true),
		"zone_id": str(state.get("zone_id", "bengkel-hinel")),
		"player_pos": state.get("player_pos", [0.0, 0.0, 0.0]).duplicate(true),
		"unlocked_codex": state.get("unlocked_codex", []).duplicate(true),
		"seed": int(state.get("seed", 1)),
	}


static func migrate_save(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}

	var data: Dictionary = (raw as Dictionary).duplicate(true)
	if not data.has("version"):
		return {}
	var ver_var: Variant = data["version"]
	if typeof(ver_var) != TYPE_INT and typeof(ver_var) != TYPE_FLOAT:
		return {}

	var ver: int = int(ver_var)
	var guard: int = 0
	while ver < SAVE_VERSION:
		if guard > 10:
			return {}
		match ver:
			1:
				var p1: Dictionary = data.get("player", {})
				if not p1.has("insight"):
					p1["insight"] = 0
				data["player"] = p1
				ver = 2
				data["version"] = 2
			2:
				# Legacy web v2 -> Godot 3D v3
				var room_id: String = str(data.get("roomId", data.get("zone_id", "bengkel-hinel")))
				var zone_map: Dictionary = {
					"workshop-hub": "bengkel-hinel",
					"city-district": "distrik-kuningan",
					"mind-dungeon": "ruang-mental",
				}
				data["zone_id"] = str(zone_map.get(room_id, room_id))
				data["game_version"] = GAME_VERSION
				if not data.has("player_pos"):
					data["player_pos"] = [0.0, 0.0, 0.0]
				if not data.has("unlocked_codex"):
					data["unlocked_codex"] = ["generalization"]
				if data.has("defeatedEnemyIds") and not data.has("defeated_enemy_ids"):
					data["defeated_enemy_ids"] = data["defeatedEnemyIds"]
				if data.has("savedAt") and not data.has("saved_at"):
					data["saved_at"] = int(data["savedAt"])
				var r2: Dictionary = data.get("robot", {})
				if r2.has("equippedSyntax") and not r2.has("equipped_syntax"):
					r2["equipped_syntax"] = r2["equippedSyntax"]
				if not r2.has("unlocked_syntax"):
					r2["unlocked_syntax"] = r2.get("equipped_syntax", []).duplicate(true)
				if r2.has("unlockedTechniques") and not r2.has("unlocked_techniques"):
					r2["unlocked_techniques"] = r2["unlockedTechniques"]
				data["robot"] = r2
				ver = 3
				data["version"] = 3
			_:
				return {}
		guard += 1

	if ver != SAVE_VERSION:
		return {}
	if not validate_save_shape(data):
		return {}
	return data


static func validate_save_shape(data: Dictionary) -> bool:
	if int(data.get("version", -1)) != SAVE_VERSION:
		return false
	if typeof(data.get("player", null)) != TYPE_DICTIONARY:
		return false
	if typeof(data.get("robot", null)) != TYPE_DICTIONARY:
		return false
	if str(data.get("zone_id", "")).is_empty():
		return false
	return true


static func save_to_disk(state: Dictionary, path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	var data: Dictionary = to_save_data(state)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {}
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	return data


static func load_from_disk(path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	return migrate_save(parsed)


static func has_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


static func clear_save(path: String = DEFAULT_SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
