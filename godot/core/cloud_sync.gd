extends Node

## Modular Cross-Progression Cloud Sync Autoload (`CloudSyncManager`).
## - Offline-first: local saves are always immediate; cloud sync runs asynchronously via HTTPRequest.
## - Supabase PostgREST adapter targeting table:
##     player_saves(user_id text primary key, save_json jsonb, updated_at_unix bigint, platform text, checksum text)
## - Reads URL / Anon Key / User ID from `user://cloud_config.json` or environment variables
##   (HINEL_SUPABASE_URL, HINEL_SUPABASE_ANON_KEY, HINEL_USER_ID) — zero hardcoded keys in repo.

signal sync_status_changed(status_text: String)
signal remote_save_available(comparison: Dictionary, remote_save: Dictionary)

const CONFIG_PATH: String = "user://cloud_config.json"

var supabase_url: String = ""
var supabase_anon_key: String = ""
var user_id: String = ""
var status_text: String = "Offline (local save + Transfer Code)"

var _http_pull: HTTPRequest = null
var _http_push: HTTPRequest = null
var _pending_pull: bool = false
var _pending_push: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_config()
	_http_pull = HTTPRequest.new()
	_http_pull.name = "CloudPullRequest"
	_http_pull.request_completed.connect(_on_pull_completed)
	add_child(_http_pull)

	_http_push = HTTPRequest.new()
	_http_push.name = "CloudPushRequest"
	_http_push.request_completed.connect(_on_push_completed)
	add_child(_http_push)

	_update_status("Cloud ready (%s)" % user_id if is_configured() else "Offline (Transfer Code ready)")


func is_configured() -> bool:
	return not supabase_url.is_empty() and not supabase_anon_key.is_empty() and not user_id.is_empty()


func configure(url: String, anon_key: String, uid: String, persist: bool = true) -> void:
	supabase_url = url.strip_edges().trim_suffix("/")
	supabase_anon_key = anon_key.strip_edges()
	user_id = uid.strip_edges()
	if persist and DisplayServer.get_name() != "headless":
		var f: FileAccess = FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({
				"supabase_url": supabase_url,
				"supabase_anon_key": supabase_anon_key,
				"user_id": user_id,
			}, "  "))
			f.close()
	_update_status("Cloud ready (%s)" % user_id if is_configured() else "Offline (Transfer Code ready)")


func check_remote_save() -> void:
	if not is_configured() or _pending_pull or DisplayServer.get_name() == "headless":
		return
	_pending_pull = true
	_update_status("Checking cloud save...")
	var endpoint: String = "%s/rest/v1/player_saves?user_id=eq.%s&select=save_json,updated_at_unix,platform,checksum&limit=1" % [
		supabase_url,
		user_id.uri_encode(),
	]
	var headers: PackedStringArray = PackedStringArray([
		"apikey: %s" % supabase_anon_key,
		"Authorization: Bearer %s" % supabase_anon_key,
		"Accept: application/json",
	])
	var err: Error = _http_pull.request(endpoint, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_pending_pull = false
		_update_status("Cloud check failed (offline)")


func push_save_async(save_data: Dictionary) -> void:
	if not is_configured() or _pending_push or DisplayServer.get_name() == "headless":
		return
	var valid: Dictionary = SaveManager.migrate_save(save_data)
	if valid.is_empty():
		return
	var meta: Dictionary = valid.get("sync_meta", {}) as Dictionary
	_pending_push = true
	_update_status("Syncing to cloud...")

	var endpoint: String = "%s/rest/v1/player_saves" % supabase_url
	var headers: PackedStringArray = PackedStringArray([
		"apikey: %s" % supabase_anon_key,
		"Authorization: Bearer %s" % supabase_anon_key,
		"Content-Type: application/json",
		"Prefer: resolution=merge-duplicates",
	])
	var body: String = JSON.stringify({
		"user_id": user_id,
		"save_json": valid,
		"updated_at_unix": int(meta.get("updated_at_unix", 0)),
		"platform": str(meta.get("last_platform", "pc")),
		"checksum": str(meta.get("checksum", "")),
	})
	var err: Error = _http_push.request(endpoint, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		_pending_push = false
		_update_status("Saved locally (cloud offline)")


func _on_pull_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_pending_pull = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		_update_status("Offline (local save active)")
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Array) or (parsed as Array).is_empty():
		_update_status("Cloud connected (no remote save yet)")
		return
	var row: Dictionary = (parsed as Array)[0] as Dictionary
	var remote_raw: Variant = row.get("save_json", null)
	var remote_save: Dictionary = SaveManager.migrate_save(remote_raw)
	if remote_save.is_empty():
		_update_status("Cloud save invalid/corrupted")
		return

	var local_save: Dictionary = SaveManager.load_from_disk()
	var cmp: Dictionary = SaveManager.compare_saves(local_save, remote_save)
	var status: String = str(cmp.get("status", "equal"))
	if status == "remote_newer" or status == "conflict":
		_update_status("Cloud save available (%s)" % str((cmp["remote"] as Dictionary).get("last_platform", "cloud")).to_upper())
		remote_save_available.emit(cmp, remote_save)
	else:
		_update_status("Cloud up to date")


func _on_push_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_pending_push = false
	if result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300:
		_update_status("Synced to cloud")
	else:
		_update_status("Saved locally (cloud sync queued)")


func _load_config() -> void:
	supabase_url = OS.get_environment("HINEL_SUPABASE_URL").strip_edges().trim_suffix("/")
	supabase_anon_key = OS.get_environment("HINEL_SUPABASE_ANON_KEY").strip_edges()
	user_id = OS.get_environment("HINEL_USER_ID").strip_edges()
	if DisplayServer.get_name() == "headless" or not FileAccess.file_exists(CONFIG_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed as Dictionary
	if supabase_url.is_empty():
		supabase_url = str(d.get("supabase_url", "")).strip_edges().trim_suffix("/")
	if supabase_anon_key.is_empty():
		supabase_anon_key = str(d.get("supabase_anon_key", "")).strip_edges()
	if user_id.is_empty():
		user_id = str(d.get("user_id", "")).strip_edges()


func _update_status(txt: String) -> void:
	status_text = txt
	sync_status_changed.emit(status_text)
