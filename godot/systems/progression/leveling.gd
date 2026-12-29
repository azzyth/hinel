class_name LevelingSystem
extends RefCounted

## Player XP curve and HINEL-0 frame stat scaling on level up.


static func xp_for_next_level(level: int) -> int:
	return maxi(1, level) * 100


static func grant_xp(player: Dictionary, amount: int, robot: Dictionary) -> Dictionary:
	var next_player: Dictionary = player.duplicate(true)
	var next_robot: Dictionary = robot.duplicate(true)

	var xp: int = int(next_player.get("xp", 0)) + maxi(0, amount)
	var level: int = int(next_player.get("level", 1))
	var levels_gained: int = 0

	while xp >= xp_for_next_level(level):
		xp -= xp_for_next_level(level)
		level += 1
		levels_gained += 1

	next_player["xp"] = xp
	next_player["level"] = level

	if levels_gained > 0:
		var frame: Dictionary = next_robot.get("frame", {})
		frame["max_hp"] = int(frame.get("max_hp", 70)) + 10 * levels_gained
		frame["power"] = int(frame.get("power", 11)) + 2 * levels_gained
		frame["armor"] = int(frame.get("armor", 4)) + 1 * levels_gained
		next_robot["frame"] = frame
		next_robot["hp"] = mini(int(frame["max_hp"]), int(next_robot.get("hp", 70)) + 10 * levels_gained)

	return {
		"player": next_player,
		"robot": next_robot,
		"levels_gained": levels_gained,
	}
