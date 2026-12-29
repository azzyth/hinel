class_name CurriculumSystem
extends RefCounted

## Resolves the active ML curriculum chapter slot from story flags (with level fallback).


static func get_current_slot(curriculum: Array, level: int, flags: Dictionary) -> Dictionary:
	if curriculum.is_empty():
		return {"slot": "Chapter 1", "topic": "Supervised Learning"}
	if bool(flags.get("story.bab1.complete", false)) and curriculum.size() > 2:
		return curriculum[2]
	if bool(flags.get("story.bab1.intro-seen", false)) and curriculum.size() > 1:
		return curriculum[1]
	var idx: int = clampi(level - 1, 0, curriculum.size() - 1)
	return curriculum[idx]
