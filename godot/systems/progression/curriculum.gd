class_name CurriculumSystem
extends RefCounted

## Resolves the active ML curriculum chapter slot from story flags (with level fallback).


static func get_current_slot(curriculum: Array, level: int, flags: Dictionary) -> Dictionary:
	if curriculum.is_empty():
		return {"slot": "Chapter 1", "topic": "Supervised Learning"}
	if bool(flags.get("story.bab5.complete", false)):
		var s: Dictionary = _find_by_zone(curriculum, "pusat_frontal")
		if not s.is_empty():
			return s
	if bool(flags.get("story.bab4.complete", false)):
		var s: Dictionary = _find_by_zone(curriculum, "benteng_besi")
		if not s.is_empty():
			return s
	if bool(flags.get("story.bab3.complete", false)):
		var s: Dictionary = _find_by_zone(curriculum, "puncak_gradien")
		if not s.is_empty():
			return s
	if bool(flags.get("story.bab2.complete", false)):
		var s: Dictionary = _find_by_zone(curriculum, "hutan_keputusan")
		if not s.is_empty():
			return s
	if bool(flags.get("story.bab1.complete", false)):
		var s: Dictionary = _find_by_zone(curriculum, "pelabuhan_data")
		if not s.is_empty():
			return s
	if bool(flags.get("story.bab1.intro-seen", false)):
		var s: Dictionary = _find_by_zone(curriculum, "ruang_mental")
		if not s.is_empty():
			return s
	var idx: int = clampi(level - 1, 0, curriculum.size() - 1)
	return curriculum[idx]


static func _find_by_zone(curriculum: Array, target_zone_id: String) -> Dictionary:
	for entry_var: Variant in curriculum:
		if entry_var is Dictionary:
			var d: Dictionary = entry_var as Dictionary
			if str(d.get("zoneId", "")) == target_zone_id:
				return d
	return {}
