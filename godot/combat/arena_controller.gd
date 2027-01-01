class_name ArenaController
extends Node3D

## Manages Real-Time 3D Action + Tactical Slow-Mo ML encounters.
## Connects Hinel's movement/dodging, HINEL-0's accuracy-scaled strikes, telegraphed entity attacks,
## collectible Data Shards, 3D ML holograms, and victory/defeat state transitions.

signal boss_hud_updated(visible_flag: bool, enemy_name: String, hp: int, max_hp: int, phase_name: String)
signal slow_mo_workbench_requested(enemy_id: String, open_flag: bool)

const PLAYER_ATTACK_CD: float = 0.62

var active: bool = false
var enemy_id: String = ""
var enemy_def: Dictionary = {}
var enemy_hp: int = 100
var enemy_max_hp: int = 100
var enemy_phase_index: int = 0
var battle_seed: int = 1
var rng_cursor: int = 0
var analyzed: bool = false
var rewards_granted: bool = false

var outlier_disruption_timer: float = 0.0
var mirage_exposed: bool = false
var backflow_suppressed: bool = false
var branch_overflow_timer: float = 0.0
var variance_conflict_active: bool = false
var finale_grace_ready: bool = false
var finale_peace_timer: float = 0.0
var finale_grace_resolved: bool = false

var _player: PlayerHinel = null
var _companion: CompanionHinel0 = null
var _camera: Hd2dCameraRig = null
var _enemy_actor: EnemyActor3D = null
var _hologram: MlHologram3D = null
var _arena_center: Vector3 = Vector3.ZERO
var _attack_cd_timer: float = 0.0
var _enemy_atk_timer: float = 1.4
var _telegraph_holder: Node3D = null
var _shard_resonance_bonus: float = 0.0
var _active_shards: Array[DataShard] = []


func _ready() -> void:
	_telegraph_holder = Node3D.new()
	_telegraph_holder.name = "CombatObjects"
	add_child(_telegraph_holder)
	if GameState != null and not GameState.syntax_cast.is_connected(_on_syntax_cast):
		GameState.syntax_cast.connect(_on_syntax_cast)


func get_outlier_disruption_timer() -> float:
	return outlier_disruption_timer


func is_mirage_exposed() -> bool:
	return mirage_exposed


func is_backflow_suppressed() -> bool:
	return backflow_suppressed


func get_shard_resonance_bonus() -> float:
	return _shard_resonance_bonus


func get_branch_overflow_timer() -> float:
	return branch_overflow_timer


func is_variance_conflict_active() -> bool:
	return variance_conflict_active


func start_encounter(p_enemy_id: String, player: PlayerHinel, companion: CompanionHinel0, cam: Hd2dCameraRig) -> void:
	_cleanup_arena()
	enemy_id = p_enemy_id
	enemy_def = GameState.db.enemies_by_id.get(enemy_id, {})
	if enemy_def.is_empty():
		return

	_player = player
	_companion = companion
	_camera = cam
	active = true
	rewards_granted = false
	analyzed = false
	enemy_max_hp = int(enemy_def.get("maxHp", 100))
	enemy_hp = enemy_max_hp
	enemy_phase_index = 0
	battle_seed = Rng.combine_seed(GameState.seed_val, enemy_id)
	rng_cursor = 0
	_attack_cd_timer = 0.0
	_enemy_atk_timer = 1.5
	outlier_disruption_timer = 0.0
	branch_overflow_timer = 0.0
	variance_conflict_active = false
	finale_grace_ready = false
	finale_peace_timer = 0.0
	finale_grace_resolved = false
	_shard_resonance_bonus = 0.0

	var unlocked_techs: Array = GameState.robot.get("unlocked_techniques", []) as Array
	mirage_exposed = CombatMath.has_false_score_immunity(unlocked_techs, GameState.db.techniques_by_id)
	backflow_suppressed = bool(GameState.get_flag("puzzle.pelabuhan.leakage_fixed", false))

	_arena_center = Vector3(player.global_position.x, 0.0, player.global_position.z - 2.2)
	player.global_position = _arena_center + Vector3(0.0, 0.1, 3.6)
	player.combat_mode = true
	player.set_arena_bounds(Rect2(_arena_center.x - 6.2, _arena_center.z - 4.8, 12.4, 10.6))

	if not player.command_attack_requested.is_connected(_on_player_attack):
		player.command_attack_requested.connect(_on_player_attack)
	if not player.command_shield_requested.is_connected(_on_player_shield):
		player.command_shield_requested.connect(_on_player_shield)
	if not player.damaged.is_connected(_on_player_damaged):
		player.damaged.connect(_on_player_damaged)

	_enemy_actor = EnemyActor3D.new()
	_enemy_actor.enemy_id = enemy_id
	_enemy_actor.position = _arena_center + Vector3(0.0, 0.0, -2.2)
	_telegraph_holder.add_child(_enemy_actor)

	_hologram = MlHologram3D.new()
	_hologram.position = _enemy_actor.position
	_hologram.set_cluster_mode(str(enemy_def.get("datasetKind", "binary")) == "clusters", 0)
	_telegraph_holder.add_child(_hologram)

	_emit_boss_hud()
	GameState.emit_notice("%s appeared. Press Tab or Right-Click for Tactical Slow-Mo ML." % str(enemy_def.get("name", enemy_id)))


func perform_analyze() -> void:
	if not active:
		return
	var comp: int = int(GameState.robot.get("compute", 0))
	if comp < CombatMath.ANALYZE_COMPUTE_COST:
		GameState.emit_notice("Not enough Compute to Analyze.")
		return
	GameState.robot["compute"] = comp - CombatMath.ANALYZE_COMPUTE_COST
	analyzed = true

	if enemy_id == "nf-sludge-mire":
		_unveil_all_active_shards()
		outlier_disruption_timer = 0.0
	elif enemy_id == "nf-leakage-illusionist":
		mirage_exposed = true
		_emit_boss_hud()
	elif enemy_id == "nf-briar-judge":
		branch_overflow_timer = 0.0
		_emit_boss_hud()
	elif enemy_id == "nf-splintered-self":
		variance_conflict_active = false
		_emit_boss_hud()
	elif enemy_id == "mc-negafront" and enemy_phase_index >= 3:
		_trigger_finale_grace_resolution("Accepted through calm analysis.")

	var vcount: int = int(enemy_def.get("variantCount", 6))
	var seen_c: int = int(ceil(float(vcount) / 2.0))
	var phases: Array = enemy_def.get("phases", [])
	var pname: String = str((phases[enemy_phase_index] as Dictionary).get("name", "-")) if enemy_phase_index < phases.size() else "-"
	GameState.emit_notice("Analyze: %d Seen / %d Unseen variants, %s (+20%% Precision Lock)" % [seen_c, vcount - seen_c, pname])
	GameState.state_changed.emit()


func _on_syntax_cast(syntax_id: String) -> void:
	if not active:
		return
	match syntax_id:
		"syntax-impute-guard":
			_unveil_all_active_shards()
			outlier_disruption_timer = 0.0
			if _enemy_actor != null:
				_enemy_actor.spawn_callout("IMPUTE GUARD!", Color(0.28, 0.94, 0.82))
		"syntax-fit-train-only":
			mirage_exposed = true
			backflow_suppressed = true
			_stop_all_shard_pull()
			_emit_boss_hud()
			if _enemy_actor != null:
				_enemy_actor.spawn_callout("MIRAGE EXPOSED!", Color(0.28, 0.94, 0.82))
		"syntax-split-bersih":
			backflow_suppressed = true
			_stop_all_shard_pull()
		"syntax-prune-depth":
			branch_overflow_timer = 0.0
			_emit_boss_hud()
			if _enemy_actor != null:
				_enemy_actor.spawn_callout("DEPTH PRUNED!", Color(0.36, 0.96, 0.68))
		"syntax-ensemble-vote":
			variance_conflict_active = false
			_emit_boss_hud()
			if _enemy_actor != null:
				_enemy_actor.spawn_callout("MAJORITY VOTE!", Color(0.42, 0.96, 0.84))
		"syntax-momentum-step":
			outlier_disruption_timer = 0.0
			if _enemy_actor != null:
				_enemy_actor.spawn_callout("MOMENTUM STEADY!", Color(0.98, 0.84, 0.42))
		"syntax-l2-anchor":
			branch_overflow_timer = 0.0
			if _enemy_actor != null:
				_enemy_actor.spawn_callout("L2 ANCHORED!", Color(0.56, 0.84, 1.0))
		"syntax-subgroup-audit":
			mirage_exposed = true
			if _enemy_actor != null:
				_enemy_actor.spawn_callout("SUBGROUP AUDITED!", Color(1.0, 0.48, 0.36))
		"syntax-backprop-chain":
			variance_conflict_active = false
			branch_overflow_timer = 0.0
			if _enemy_actor != null:
				_enemy_actor.spawn_callout("BACKPROP CHAIN!", Color(1.0, 0.82, 0.28))
		"syntax-early-stop":
			if enemy_id == "mc-negafront" and enemy_phase_index >= 3:
				_trigger_finale_grace_resolution("early_stop(): you let yourself pause.")
		"syntax-generalize-grace":
			outlier_disruption_timer = 0.0
			branch_overflow_timer = 0.0
			variance_conflict_active = false
			mirage_exposed = true
			if enemy_id == "mc-negafront" and enemy_phase_index >= 3:
				_trigger_finale_grace_resolution("generalize_grace(): burnout met with honesty.")
			elif _enemy_actor != null:
				_enemy_actor.spawn_callout("GRACE APPLIED!", Color(0.32, 0.96, 0.82))


func _on_player_shield(is_shielding: bool) -> void:
	if _companion:
		_companion.set_shield_visual(is_shielding)


func _on_player_attack() -> void:
	if not active or _attack_cd_timer > 0.0 or _enemy_actor == null:
		return
	_attack_cd_timer = PLAYER_ATTACK_CD

	var vcount: int = int(enemy_def.get("variantCount", 6))
	var roll: Dictionary = CombatMath.roll_variant_seen(battle_seed, rng_cursor, vcount)
	rng_cursor = int(roll["next_cursor"])
	var is_seen: bool = bool(roll["is_seen"])

	var accuracy_penalty: float = 0.0
	var status: String = str((GameState.robot.get("cortex", {}) as Dictionary).get("status", "untrained"))
	if enemy_id == "nf-sludge-mire" and outlier_disruption_timer > 0.0:
		accuracy_penalty = 0.22
	elif enemy_id == "nf-leakage-illusionist" and not mirage_exposed and not is_seen and status == "overfit":
		accuracy_penalty = 0.12
	elif enemy_id == "nf-briar-judge" and branch_overflow_timer > 0.0:
		accuracy_penalty = 0.18
	elif enemy_id == "nf-splintered-self" and variance_conflict_active and not is_seen:
		accuracy_penalty = 0.16
	elif enemy_id == "nf-overshoot-stag" and outlier_disruption_timer > 0.0:
		accuracy_penalty = 0.20
	elif enemy_id == "nf-vanishing-wraith" and branch_overflow_timer > 0.0:
		accuracy_penalty = 0.18
	elif enemy_id == "nf-false-positive-phantom" and not mirage_exposed and not is_seen:
		accuracy_penalty = 0.16
	elif enemy_id == "nf-furnace-warden" and variance_conflict_active and not is_seen:
		accuracy_penalty = 0.20

	var cluster_match_bonus: float = (1.2 if analyzed else 1.0) * (1.0 + _shard_resonance_bonus)
	_shard_resonance_bonus = 0.0

	var res: Dictionary = CombatMath.compute_player_damage(
		GameState.robot,
		enemy_def,
		is_seen,
		GameState.db.techniques_by_id,
		cluster_match_bonus,
		accuracy_penalty,
		GameState.get_skill_bonuses()
	)
	var dmg: int = int(res["damage"])
	var acc: float = float(res["accuracy"])
	var strong: bool = acc >= 0.72

	enemy_hp = maxi(0, enemy_hp - dmg)
	if _companion:
		_companion.fire_bolt_visual(_enemy_actor.global_position, is_seen, strong)

	var tag: String = "SEEN" if is_seen else "UNSEEN"
	var callout_col: Color = Color(1.0, 0.85, 0.32) if is_seen else Color(0.28, 0.92, 0.80)
	if not strong:
		callout_col = Color(0.95, 0.42, 0.38)
	var suffix: String = " (OVERFIT!)" if (status == "overfit" and not is_seen) else ""
	if enemy_id == "nf-sludge-mire" and outlier_disruption_timer > 0.0:
		suffix += " [OUTLIER -22%]"
	elif enemy_id == "nf-leakage-illusionist" and accuracy_penalty > 0.0:
		suffix += " [MIRAGE -12%]"
	_enemy_actor.spawn_callout("%s %d%% -> -%d%s" % [tag, int(roundf(acc * 100.0)), dmg, suffix], callout_col)
	_enemy_actor.play_hit_pop(strong)

	if AudioManager:
		AudioManager.play_sfx("attack_hit" if strong else "attack_glance")
	if strong:
		TimeController.hit_stop(0.05, 0.05)
		if _camera:
			_camera.add_trauma(0.28)
	elif _camera:
		_camera.add_trauma(0.12)

	# Check boss phase transition
	var next_phase: int = CombatMath.resolve_phase_index(enemy_def, enemy_hp, enemy_phase_index)
	if next_phase > enemy_phase_index:
		enemy_phase_index = next_phase
		_enemy_actor.enter_phase(enemy_phase_index)
		if _hologram and str(enemy_def.get("datasetKind", "")) == "clusters":
			_hologram.set_cluster_mode(true, enemy_phase_index % 3)
		if enemy_id == "nf-sludge-mire" and enemy_phase_index >= 1:
			outlier_disruption_timer = 7.0
		elif enemy_id == "nf-leakage-illusionist" and enemy_phase_index >= 1 and not backflow_suppressed:
			_apply_boss_pull_to_active_shards()
		elif enemy_id == "nf-briar-judge" and enemy_phase_index >= 1:
			branch_overflow_timer = 8.0
		elif enemy_id == "nf-splintered-self" and enemy_phase_index >= 1:
			variance_conflict_active = true
		elif enemy_id == "nf-overshoot-stag" and enemy_phase_index >= 1:
			outlier_disruption_timer = 7.0
		elif enemy_id == "nf-vanishing-wraith" and enemy_phase_index >= 1:
			branch_overflow_timer = 8.0
		elif enemy_id == "nf-false-positive-phantom" and enemy_phase_index >= 1:
			mirage_exposed = false
		elif enemy_id == "nf-furnace-warden" and enemy_phase_index >= 1:
			variance_conflict_active = true
		elif enemy_id == "mc-negafront":
			if enemy_phase_index == 1:
				outlier_disruption_timer = 7.0
			elif enemy_phase_index == 2:
				variance_conflict_active = true
			elif enemy_phase_index >= 3:
				finale_grace_ready = true
				finale_peace_timer = 0.0
				variance_conflict_active = false
				outlier_disruption_timer = 0.0
				GameState.emit_notice("PHASE IV — The Question: Hold Shield in Slow-Mo, or cast early_stop() / generalize_grace().")

		var phases: Array = enemy_def.get("phases", [])
		var pline: String = str((phases[enemy_phase_index] as Dictionary).get("line", ""))
		GameState.emit_notice("PHASE SHIFT: %s" % pline)
		if AudioManager:
			AudioManager.play_sfx("phase_shift")
		if _camera:
			_camera.add_trauma(0.55)

	_emit_boss_hud()
	if enemy_hp <= 0:
		_handle_victory()


func _on_player_damaged(_raw: int) -> void:
	if not active or _player == null:
		return
	var dmg: int = CombatMath.compute_enemy_damage(enemy_def, enemy_phase_index, GameState.robot, _player.defending)
	var cur_hp: int = int(GameState.robot.get("hp", 70))
	GameState.robot["hp"] = maxi(0, cur_hp - dmg)
	if _player.defending:
		GameState.restore_compute(1)
	GameState.state_changed.emit()
	if _camera:
		_camera.add_trauma(0.45)
	if int(GameState.robot["hp"]) <= 0:
		_handle_defeat()


func _spawn_enemy_telegraph() -> void:
	if not active or _player == null:
		return
	var count: int = 1 if enemy_phase_index == 0 else 2
	for i in count:
		var vcount: int = int(enemy_def.get("variantCount", 6))
		var roll: Dictionary = CombatMath.roll_variant_seen(battle_seed, rng_cursor, vcount)
		rng_cursor = int(roll["next_cursor"])
		var is_seen: bool = bool(roll["is_seen"])
		# Phase 2 bosses bias slightly more toward unseen variants!
		if enemy_phase_index >= 1 and i == 1:
			is_seen = false
		# Mirage Ledger Phase 1 biases telegraphs toward Unseen teal patterns
		if enemy_id == "nf-leakage-illusionist" and enemy_phase_index == 0:
			is_seen = false

		var tg: AttackTelegraph = AttackTelegraph.new()
		tg.is_seen = is_seen
		tg.radius = 1.9 if enemy_phase_index == 0 else 2.2
		tg.windup_sec = 1.25 if enemy_phase_index == 0 else 1.05
		tg.damage = int(enemy_def.get("attack", 8))
		tg.player_ref = _player
		tg.spawn_shard_on_end = (i == 0)

		var jitter_x: float = (Rng.random_at(battle_seed, rng_cursor) - 0.5) * (0.8 if i == 0 else 4.2)
		rng_cursor += 1
		var jitter_z: float = (Rng.random_at(battle_seed, rng_cursor) - 0.5) * (0.8 if i == 0 else 3.6)
		rng_cursor += 1
		tg.position = Vector3(_player.global_position.x + jitter_x, 0.0, _player.global_position.z + jitter_z)
		tg.detonated.connect(_on_telegraph_detonated)
		_telegraph_holder.add_child(tg)


func _on_telegraph_detonated(world_pos: Vector3, _hit_player: bool, spawn_shard: bool) -> void:
	if not active or not spawn_shard:
		return
	var shard: DataShard = DataShard.new()
	shard.position = world_pos
	shard.player_ref = _player

	if enemy_id == "nf-sludge-mire":
		if enemy_phase_index == 0:
			shard.set_veiled(true)
		else:
			shard.set_corrupted(true)
	elif enemy_id == "nf-leakage-illusionist" and enemy_phase_index >= 1 and not backflow_suppressed and _enemy_actor != null:
		shard.set_pull(_enemy_actor.global_position, 2.4)

	shard.collected.connect(_on_shard_collected)
	shard.absorbed_by_boss.connect(_on_shard_absorbed_by_boss)
	_telegraph_holder.add_child(shard)
	_active_shards.append(shard)


func _on_shard_collected(is_corrupted: bool) -> void:
	if is_corrupted:
		outlier_disruption_timer = 0.0
	else:
		var unlocked_techs: Array = GameState.robot.get("unlocked_techniques", []) as Array
		var mult: float = CombatMath.data_shard_multiplier(unlocked_techs, GameState.db.techniques_by_id)
		if mult > 1.0:
			_shard_resonance_bonus = minf(0.24, _shard_resonance_bonus + (mult - 1.0))


func _on_shard_absorbed_by_boss() -> void:
	if not active:
		return
	enemy_hp = mini(enemy_max_hp, enemy_hp + 4)
	if _enemy_actor != null:
		_enemy_actor.spawn_callout("BACKFLOW +4 HP", Color(0.28, 0.92, 0.84))
	_emit_boss_hud()


func _unveil_all_active_shards() -> void:
	for shard: DataShard in _active_shards:
		if is_instance_valid(shard):
			shard.unveil()


func _apply_boss_pull_to_active_shards() -> void:
	if _enemy_actor == null:
		return
	for shard: DataShard in _active_shards:
		if is_instance_valid(shard):
			shard.set_pull(_enemy_actor.global_position, 2.4)


func _stop_all_shard_pull() -> void:
	for shard: DataShard in _active_shards:
		if is_instance_valid(shard):
			shard.set_pull(Vector3.ZERO, 0.0)


func _handle_victory() -> void:
	active = false
	if enemy_id == "mc-negafront" and not finale_grace_resolved:
		GameState.set_flag("story.finale.path", "endure")
	var granted: bool = rewards_granted
	rewards_granted = true
	if AudioManager:
		AudioManager.play_sfx("victory")
	TimeController.reset_time()
	slow_mo_workbench_requested.emit(enemy_id, false)
	_cleanup_arena()
	boss_hud_updated.emit(false, "", 0, 1, "")
	var logs: Array[String] = GameState.complete_battle_victory(enemy_id, granted)
	if not logs.is_empty():
		GameState.emit_notice(logs[0])


func _handle_defeat() -> void:
	active = false
	TimeController.reset_time()
	slow_mo_workbench_requested.emit(enemy_id, false)
	_cleanup_arena()
	boss_hud_updated.emit(false, "", 0, 1, "")
	GameState.complete_battle_defeat(enemy_id)


func _cleanup_arena() -> void:
	outlier_disruption_timer = 0.0
	branch_overflow_timer = 0.0
	variance_conflict_active = false
	finale_grace_ready = false
	finale_peace_timer = 0.0
	finale_grace_resolved = false
	_shard_resonance_bonus = 0.0
	_active_shards.clear()
	if _player != null and is_instance_valid(_player):
		_player.combat_mode = false
		_player.defending = false
		_player.clear_arena_bounds()
	if _companion != null and is_instance_valid(_companion):
		_companion.set_shield_visual(false)
	if _telegraph_holder != null:
		for c: Node in _telegraph_holder.get_children():
			c.queue_free()
	_enemy_actor = null
	_hologram = null


func _emit_boss_hud() -> void:
	var phases: Array = enemy_def.get("phases", [])
	var pname: String = str((phases[enemy_phase_index] as Dictionary).get("name", "")) if enemy_phase_index < phases.size() else ""
	if enemy_id == "nf-leakage-illusionist" and enemy_phase_index == 0 and not mirage_exposed:
		pname = "Phase I: Mirage Ledger (99% Mirage)"
	boss_hud_updated.emit(true, str(enemy_def.get("name", enemy_id)), enemy_hp, enemy_max_hp, pname)


func _trigger_finale_grace_resolution(reason: String) -> void:
	if not active or finale_grace_resolved:
		return
	finale_grace_resolved = true
	GameState.set_flag("story.finale.path", "grace")
	GameState.emit_notice(reason)
	if _enemy_actor != null:
		_enemy_actor.spawn_callout("ACCEPTED", Color(0.32, 0.96, 0.82))
	enemy_hp = 0
	_handle_victory()


func _process(delta: float) -> void:
	if not active:
		return
	if outlier_disruption_timer > 0.0:
		outlier_disruption_timer = maxf(0.0, outlier_disruption_timer - delta)
	if branch_overflow_timer > 0.0:
		branch_overflow_timer = maxf(0.0, branch_overflow_timer - delta)
	if _attack_cd_timer > 0.0:
		_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)

	# Phase IV acceptance path: hold Shield in Slow-Mo for 1.2s real time (~0.12s scaled or check unscaled)
	if enemy_id == "mc-negafront" and finale_grace_ready and not finale_grace_resolved:
		var holding_shield: bool = _player != null and is_instance_valid(_player) and _player.defending
		if holding_shield and TimeController != null and TimeController.slow_mo_active:
			finale_peace_timer += delta * 10.0
			if finale_peace_timer >= 1.2:
				_trigger_finale_grace_resolution("Shield + Slow-Mo held: you stopped fighting your own exhaustion.")
				return
		elif holding_shield:
			finale_peace_timer += delta * 0.45
			if finale_peace_timer >= 1.2:
				_trigger_finale_grace_resolution("Shield held steady: you stopped fighting your own exhaustion.")
				return
		else:
			finale_peace_timer = maxf(0.0, finale_peace_timer - delta * 0.3)

	# Prune freed shards cleanly
	var idx: int = _active_shards.size() - 1
	while idx >= 0:
		if not is_instance_valid(_active_shards[idx]):
			_active_shards.remove_at(idx)
		idx -= 1

	_enemy_atk_timer -= delta
	if _enemy_atk_timer <= 0.0:
		var base_iv: float = float(enemy_def.get("attackInterval", 2.3))
		_enemy_atk_timer = base_iv * (1.0 if enemy_phase_index == 0 else 0.82)
		_spawn_enemy_telegraph()


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event.is_action_pressed("slow_mo"):
		get_viewport().set_input_as_handled()
		TimeController.toggle_slow_mo()
		slow_mo_workbench_requested.emit(enemy_id, TimeController.slow_mo_active)
