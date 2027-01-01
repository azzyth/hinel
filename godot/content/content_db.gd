class_name ContentDB
extends RefCounted

## Loads and indexes all data-driven JSON content from res://content/data/.
## Engine code never embeds narrative copy—all text and definitions originate here.

const DATA_ROOT: String = "res://content/data/"

var characters: Array = []
var dialogues: Array = []
var enemies: Array = []
var techniques: Array = []
var syntax_fragments: Array = []
var items: Array = []
var codex: Array = []
var curriculum: Array = []
var zones: Array = []
var banters: Array = []
var skill_nodes: Array = []

var characters_by_id: Dictionary = {}
var dialogues_by_id: Dictionary = {}
var enemies_by_id: Dictionary = {}
var techniques_by_id: Dictionary = {}
var syntax_by_id: Dictionary = {}
var items_by_id: Dictionary = {}
var codex_by_id: Dictionary = {}
var zones_by_id: Dictionary = {}
var banters_by_id: Dictionary = {}
var skill_nodes_by_id: Dictionary = {}
var zone_aliases: Dictionary = {}


func load_all() -> Array[String]:
	var errors: Array[String] = []
	characters = _load_json_array("characters.json", errors)
	dialogues = _load_json_array("dialogues.json", errors)
	enemies = _load_json_array("enemies.json", errors)
	techniques = _load_json_array("techniques.json", errors)
	syntax_fragments = _load_json_array("syntax.json", errors)
	items = _load_json_array("items.json", errors)
	codex = _load_json_array("codex.json", errors)
	curriculum = _load_json_array("curriculum.json", errors)
	zones = _load_json_array("zones.json", errors)
	banters = _load_json_array("banter.json", errors)
	skill_nodes = _load_json_array("skill_tree.json", errors)

	characters_by_id = _index_by_id(characters)
	dialogues_by_id = _index_by_id(dialogues)
	enemies_by_id = _index_by_id(enemies)
	techniques_by_id = _index_by_id(techniques)
	syntax_by_id = _index_by_id(syntax_fragments)
	items_by_id = _index_by_id(items)
	codex_by_id = _index_by_id(codex)
	zones_by_id = _index_by_id(zones)
	banters_by_id = _index_by_id(banters)
	skill_nodes_by_id = _index_by_id(skill_nodes)
	zone_aliases = {}
	for z_var: Variant in zones:
		if z_var is Dictionary:
			var zd: Dictionary = z_var as Dictionary
			var zid: String = str(zd.get("id", ""))
			var lid: String = str(zd.get("legacy_id", ""))
			if not zid.is_empty():
				zone_aliases[zid] = zid
				if not lid.is_empty():
					zone_aliases[lid] = zid
	return errors


func resolve_zone_id(raw_id: String) -> String:
	var key: String = raw_id.strip_edges()
	if zone_aliases.has(key):
		return str(zone_aliases[key])
	var normalized: String = key.replace("-", "_")
	if zones_by_id.has(normalized):
		return normalized
	return "bengkel_hinel"


func get_zone(raw_id: String) -> Dictionary:
	var zid: String = resolve_zone_id(raw_id)
	return zones_by_id.get(zid, {}) as Dictionary


func _load_json_array(filename: String, errors: Array[String]) -> Array:
	var path: String = DATA_ROOT + filename
	if not FileAccess.file_exists(path):
		errors.append("Missing content file: %s" % path)
		return []
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_ARRAY:
		errors.append("Invalid JSON array in %s" % path)
		return []
	return parsed as Array


func _index_by_id(entries: Array) -> Dictionary:
	var out: Dictionary = {}
	for entry_var: Variant in entries:
		if entry_var is Dictionary:
			var d: Dictionary = entry_var as Dictionary
			var id_val: String = str(d.get("id", ""))
			if not id_val.is_empty():
				out[id_val] = d
	return out
