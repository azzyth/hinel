class_name CombatMath
extends RefCounted

## Pure deterministic combat math for HINEL-0 vs. Negative Frontal entities.
## Seen patterns scale with train_accuracy; unseen patterns scale with validation_accuracy.

const TRAIN_COMPUTE_COST: int = 2
const ANALYZE_COMPUTE_COST: int = 1
const SYNTAX_COMPUTE_COST: int = 1


static func technique_bonus(unlocked_techniques: Array, techniques_by_id: Dictionary, kind: String) -> float:
	var total: float = 0.0
	for tid_var: Variant in unlocked_techniques:
		var tid: String = str(tid_var)
		if not techniques_by_id.has(tid):
			continue
		var tdef: Dictionary = techniques_by_id[tid]
		var eff: Dictionary = tdef.get("effect", {})
		if str(eff.get("kind", "")) == kind:
			total += float(eff.get("amount", 0.0))
	return total


static func data_shard_multiplier(unlocked_techniques: Array, techniques_by_id: Dictionary) -> float:
	return 1.0 + technique_bonus(unlocked_techniques, techniques_by_id, "shard-effectiveness")


static func has_false_score_immunity(unlocked_techniques: Array, techniques_by_id: Dictionary) -> bool:
	for tid_var: Variant in unlocked_techniques:
		var tid: String = str(tid_var)
		if not techniques_by_id.has(tid):
			continue
		var tdef: Dictionary = techniques_by_id[tid]
		var eff: Dictionary = tdef.get("effect", {})
		if bool(eff.get("falseScoreImmunity", eff.get("false_score_immunity", false))):
			return true
	return false


static func accuracy_for(robot: Dictionary, is_seen: bool, techniques_by_id: Dictionary, skill_bonuses: Dictionary = {}) -> float:
	var cortex: Dictionary = robot.get("cortex", {})
	var status: String = str(cortex.get("status", "untrained"))
	var metrics: Dictionary = cortex.get("metrics", {})
	var base: float = 0.35
	if status != "untrained":
		base = float(metrics.get("train_accuracy", 0.35)) if is_seen else float(metrics.get("validation_accuracy", 0.35))
	var val_bonus: float = technique_bonus(robot.get("unlocked_techniques", []), techniques_by_id, "validation-bonus")
	val_bonus += float(skill_bonuses.get("validation_bonus", 0.0))
	return clampf(base + val_bonus, 0.05, 0.99)


static func roll_variant_seen(battle_seed: int, rng_cursor: int, variant_count: int) -> Dictionary:
	var roll: float = Rng.random_at(battle_seed, rng_cursor)
	var count: int = maxi(2, variant_count)
	var seen_count: int = int(ceil(float(count) / 2.0))
	var variant: int = int(floor(roll * float(count)))
	return {
		"is_seen": variant < seen_count,
		"next_cursor": rng_cursor + 1,
		"variant_index": variant,
	}


static func compute_player_damage(
	robot: Dictionary,
	enemy: Dictionary,
	is_seen: bool,
	techniques_by_id: Dictionary,
	cluster_match_bonus: float = 1.0,
	accuracy_penalty: float = 0.0,
	skill_bonuses: Dictionary = {}
) -> Dictionary:
	var accuracy: float = clampf(accuracy_for(robot, is_seen, techniques_by_id, skill_bonuses) - maxf(0.0, accuracy_penalty), 0.05, 0.99)
	var frame: Dictionary = robot.get("frame", {})
	var base_power: float = float(frame.get("power", 10))
	var dmg_bonus: float = technique_bonus(robot.get("unlocked_techniques", []), techniques_by_id, "damage-bonus")
	dmg_bonus += float(skill_bonuses.get("power_bonus", 0))
	var defense: float = float(enemy.get("defense", 0))
	var raw: float = (base_power + dmg_bonus - defense * 0.4) * (0.55 + accuracy) * cluster_match_bonus
	var damage: int = maxi(1, int(roundf(raw)))
	return {
		"damage": damage,
		"accuracy": accuracy,
		"is_seen": is_seen,
	}


static func compute_enemy_damage(enemy: Dictionary, phase_index: int, robot: Dictionary, defending: bool) -> int:
	var phases: Array = enemy.get("phases", [])
	var phase: Dictionary = phases[clampi(phase_index, 0, maxi(0, phases.size() - 1))] if not phases.is_empty() else {}
	var mult: float = float(phase.get("attackMultiplier", phase.get("attack_multiplier", 1.0)))
	var raw_atk: int = int(roundf(float(enemy.get("attack", 6)) * mult))
	var frame: Dictionary = robot.get("frame", {})
	var armor: int = int(frame.get("armor", 0))
	var mitigated: int = maxi(1, raw_atk - int(roundf(float(armor) * 0.5)))
	return int(ceil(float(mitigated) * 0.5)) if defending else mitigated


static func resolve_phase_index(enemy: Dictionary, current_hp: int, current_phase_index: int) -> int:
	var max_hp: float = maxf(1.0, float(enemy.get("maxHp", enemy.get("max_hp", 100))))
	var hp_pct: float = float(current_hp) / max_hp
	var phases: Array = enemy.get("phases", [])
	var idx: int = current_phase_index
	while idx + 1 < phases.size():
		var next_phase: Dictionary = phases[idx + 1]
		var threshold: float = float(next_phase.get("atHpPercent", next_phase.get("at_hp_percent", 0.5)))
		if hp_pct <= threshold:
			idx += 1
		else:
			break
	return idx
