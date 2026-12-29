class_name SaveManager
extends RefCounted

## Versioned JSON persistence with strict migration chain (v1 -> v2 -> v3 -> v4).
## v4 adds Albion-style cross-progression metadata (`sync_meta`: save_uuid, updated_at_unix,
## last_platform, SHA-256 checksum), timestamp conflict comparison, and gzip+Base64 Transfer Codes.

const SAVE_VERSION: int = 4
const GAME_VERSION: String = "1.31"
const DEFAULT_SAVE_PATH: String = "user://hinel_save.json"
const TRANSFER_PREFIX: String = "HINEL4:"


static func generate_uuid() -> String:
	var raw: String = "%d-%d-%d" % [
		Time.get_ticks_usec(),
		int(Time.get_unix_time_from_system()),
		randi(),
	]
	var h: String = raw.sha256_text()
	return "%s-%s-%s-%s-%s" % [
		h.substr(0, 8),
		h.substr(8, 4),
		h.substr(12, 4),
		h.substr(16, 4),
		h.substr(20, 12),
	]


static func detect_platform_label() -> String:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var pg: Node = tree.root.get_node_or_null("PlatformGraphics")
		if pg != null and pg.has_method("get_platform_tag"):
			return str(pg.call("get_platform_tag"))
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return "mobile"
	return "pc"


static func normalize_zone_id(raw_id: String) -> String:
	var key: String = raw_id.strip_edges()
	var legacy_map: Dictionary = {
		"workshop-hub": "bengkel_hinel",
		"city-district": "distrik_kuningan",
		"mind-dungeon": "ruang_mental",
		"bengkel-hinel": "bengkel_hinel",
		"distrik-kuningan": "distrik_kuningan",
		"ruang-mental": "ruang_mental",
		"pelabuhan-data": "pelabuhan_data",
		"hutan-keputusan": "hutan_keputusan",
		"puncak-gradien": "puncak_gradien",
		"benteng-besi": "benteng_besi",
		"pusat-frontal": "pusat_frontal",
	}
	if legacy_map.has(key):
		return str(legacy_map[key])
	if key.is_empty():
		return "bengkel_hinel"
	return key.replace("-", "_")


static func compute_state_checksum(data: Dictionary) -> String:
	var zid: String = normalize_zone_id(str(data.get("current_zone_id", data.get("zone_id", "bengkel_hinel"))))
	var core: Dictionary = {
		"player": data.get("player", {}),
		"robot": data.get("robot", {}),
		"defeated_enemy_ids": data.get("defeated_enemy_ids", []),
		"zone_id": zid,
		"current_zone_id": zid,
		"spawn_id": str(data.get("spawn_id", "default")),
		"discovered_zones": data.get("discovered_zones", [zid]),
		"player_pos": data.get("player_pos", [0.0, 0.0, 0.0]),
		"unlocked_codex": data.get("unlocked_codex", []),
		"seed": int(data.get("seed", 1)),
	}
	var normalized: Variant = JSON.parse_string(JSON.stringify(core, "", true))
	var canonical: String = JSON.stringify(normalized, "", true)
	return canonical.sha256_text()


static func compute_legacy_checksum(data: Dictionary) -> String:
	## Pre-v1.30 v4 checksum layout (kept so existing saves still load and get upgraded).
	var core: Dictionary = {
		"player": data.get("player", {}),
		"robot": data.get("robot", {}),
		"defeated_enemy_ids": data.get("defeated_enemy_ids", []),
		"zone_id": str(data.get("zone_id", "bengkel-hinel")),
		"player_pos": data.get("player_pos", [0.0, 0.0, 0.0]),
		"unlocked_codex": data.get("unlocked_codex", []),
		"seed": int(data.get("seed", 1)),
	}
	var normalized: Variant = JSON.parse_string(JSON.stringify(core, "", true))
	return JSON.stringify(normalized, "", true).sha256_text()


static func verify_checksum(data: Dictionary) -> bool:
	if typeof(data.get("sync_meta", null)) != TYPE_DICTIONARY:
		return false
	var meta: Dictionary = data["sync_meta"] as Dictionary
	var expected: String = str(meta.get("checksum", ""))
	if expected.is_empty():
		return false
	return expected == compute_state_checksum(data)


static func to_save_data(state: Dictionary, existing_uuid: String = "", platform_override: String = "") -> Dictionary:
	var now_unix: int = int(Time.get_unix_time_from_system())
	var uuid: String = existing_uuid
	if uuid.is_empty():
		var sm: Variant = state.get("sync_meta", null)
		if sm is Dictionary:
			uuid = str((sm as Dictionary).get("save_uuid", ""))
	if uuid.is_empty():
		uuid = generate_uuid()

	var plat: String = platform_override if not platform_override.is_empty() else detect_platform_label()
	var zid: String = normalize_zone_id(str(state.get("current_zone_id", state.get("zone_id", "bengkel_hinel"))))
	var disc_raw: Array = state.get("discovered_zones", [zid])
	var disc: Array = []
	for dz_var: Variant in disc_raw:
		var n_dz: String = normalize_zone_id(str(dz_var))
		if not disc.has(n_dz):
			disc.append(n_dz)
	if not disc.has(zid):
		disc.append(zid)
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"game_version": GAME_VERSION,
		"saved_at": now_unix,
		"player": state.get("player", {}).duplicate(true),
		"robot": state.get("robot", {}).duplicate(true),
		"defeated_enemy_ids": state.get("defeated_enemy_ids", []).duplicate(true),
		"zone_id": zid,
		"current_zone_id": zid,
		"spawn_id": str(state.get("spawn_id", "default")),
		"discovered_zones": disc,
		"player_pos": state.get("player_pos", [0.0, 0.0, 0.0]).duplicate(true),
		"unlocked_codex": state.get("unlocked_codex", []).duplicate(true),
		"seed": int(state.get("seed", 1)),
	}
	data["sync_meta"] = {
		"save_uuid": uuid,
		"updated_at_unix": now_unix,
		"last_platform": plat,
		"checksum": compute_state_checksum(data),
	}
	return data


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
				var room_id: String = str(data.get("roomId", data.get("zone_id", "bengkel_hinel")))
				data["zone_id"] = normalize_zone_id(room_id)
				data["current_zone_id"] = data["zone_id"]
				data["game_version"] = GAME_VERSION
				if not data.has("player_pos"):
					data["player_pos"] = [0.0, 0.0, 0.0]
				if not data.has("spawn_id"):
					data["spawn_id"] = "default"
				if not data.has("discovered_zones"):
					data["discovered_zones"] = [data["zone_id"]]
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
			3:
				# v3 -> v4: normalize zone_id, attach spawn_id/discovered_zones + sync_meta + SHA-256 checksum
				var ts: int = int(data.get("saved_at", int(Time.get_unix_time_from_system())))
				var zid3: String = normalize_zone_id(str(data.get("current_zone_id", data.get("zone_id", "bengkel_hinel"))))
				data["zone_id"] = zid3
				data["current_zone_id"] = zid3
				if not data.has("spawn_id"):
					data["spawn_id"] = "default"
				if not data.has("discovered_zones"):
					data["discovered_zones"] = [zid3]
				data["game_version"] = GAME_VERSION
				data["sync_meta"] = {
					"save_uuid": generate_uuid(),
					"updated_at_unix": ts,
					"last_platform": detect_platform_label(),
					"checksum": compute_state_checksum(data),
				}
				ver = 4
				data["version"] = 4
			_:
				return {}
		guard += 1

	if ver != SAVE_VERSION:
		return {}
	if not validate_save_shape(data):
		return {}
	if not verify_checksum(data):
		# Upgrade legacy-layout v4 saves (hyphen zone ids, no spawn/discovery fields) in place
		var meta_l: Dictionary = data["sync_meta"] as Dictionary
		if str(meta_l.get("checksum", "")) != compute_legacy_checksum(data):
			return {}
		var zid4: String = normalize_zone_id(str(data.get("zone_id", "bengkel_hinel")))
		data["zone_id"] = zid4
		data["current_zone_id"] = zid4
		if not data.has("spawn_id"):
			data["spawn_id"] = "default"
		if not data.has("discovered_zones"):
			data["discovered_zones"] = [zid4]
		meta_l["checksum"] = compute_state_checksum(data)
		data["sync_meta"] = meta_l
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
	if typeof(data.get("sync_meta", null)) != TYPE_DICTIONARY:
		return false
	var meta: Dictionary = data["sync_meta"] as Dictionary
	if str(meta.get("save_uuid", "")).is_empty():
		return false
	if str(meta.get("checksum", "")).is_empty():
		return false
	return true


static func summarize_save(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	var p: Dictionary = data.get("player", {}) as Dictionary
	var m: Dictionary = data.get("sync_meta", {}) as Dictionary
	return {
		"zone_id": normalize_zone_id(str(data.get("current_zone_id", data.get("zone_id", "bengkel_hinel")))),
		"spawn_id": str(data.get("spawn_id", "default")),
		"level": int(p.get("level", 1)),
		"scrap": int(p.get("scrap", 0)),
		"updated_at_unix": int(m.get("updated_at_unix", int(data.get("saved_at", 0)))),
		"last_platform": str(m.get("last_platform", "pc")),
		"save_uuid": str(m.get("save_uuid", "")),
		"checksum": str(m.get("checksum", "")),
	}


static func compare_saves(local_save: Dictionary, remote_save: Dictionary) -> Dictionary:
	var loc_sum: Dictionary = summarize_save(local_save)
	var rem_sum: Dictionary = summarize_save(remote_save)
	if rem_sum.is_empty():
		return {"status": "local_only", "local": loc_sum, "remote": rem_sum}
	if loc_sum.is_empty():
		return {"status": "remote_newer", "local": loc_sum, "remote": rem_sum}
	if str(loc_sum["checksum"]) == str(rem_sum["checksum"]):
		return {"status": "equal", "local": loc_sum, "remote": rem_sum}

	var loc_ts: int = int(loc_sum["updated_at_unix"])
	var rem_ts: int = int(rem_sum["updated_at_unix"])
	var same_slot: bool = str(loc_sum["save_uuid"]) == str(rem_sum["save_uuid"])

	if not same_slot:
		return {"status": "conflict", "local": loc_sum, "remote": rem_sum}
	if rem_ts > loc_ts:
		return {"status": "remote_newer", "local": loc_sum, "remote": rem_sum}
	if loc_ts > rem_ts:
		return {"status": "local_newer", "local": loc_sum, "remote": rem_sum}
	return {"status": "conflict", "local": loc_sum, "remote": rem_sum}


static func encode_transfer_code(save_data: Dictionary) -> String:
	var valid: Dictionary = migrate_save(save_data)
	if valid.is_empty():
		return ""
	var raw_bytes: PackedByteArray = JSON.stringify(valid).to_utf8_buffer()
	var compressed: PackedByteArray = raw_bytes.compress(FileAccess.COMPRESSION_GZIP)
	if compressed.is_empty():
		return ""
	return TRANSFER_PREFIX + Marshalls.raw_to_base64(compressed)


static func decode_transfer_code(code: String) -> Dictionary:
	var trimmed: String = code.strip_edges()
	if not trimmed.begins_with(TRANSFER_PREFIX):
		return {}
	var b64: String = trimmed.substr(TRANSFER_PREFIX.length()).strip_edges()
	if b64.is_empty():
		return {}
	var compressed: PackedByteArray = Marshalls.base64_to_raw(b64)
	if compressed.is_empty():
		return {}
	var raw_bytes: PackedByteArray = compressed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	if raw_bytes.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw_bytes.get_string_from_utf8())
	return migrate_save(parsed)


static func save_to_disk(state: Dictionary, path: String = DEFAULT_SAVE_PATH, existing_uuid: String = "") -> Dictionary:
	var data: Dictionary = to_save_data(state, existing_uuid)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {}
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	return data


static func write_raw_save_to_disk(save_data: Dictionary, path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	var valid: Dictionary = migrate_save(save_data)
	if valid.is_empty():
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {}
	file.store_string(JSON.stringify(valid, "  "))
	file.close()
	return valid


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
