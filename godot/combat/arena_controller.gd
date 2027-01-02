class_name ArenaController
extends Node3D

## Manages Real-Time 3D Action + Tactical Slow-Mo ML encounters (v1.40+ Combat Overhaul).
## Orchestrates:
## - 3-hit stepped ML combo (Prototype Strike -> Train/Val Partition -> Gradient Bolt)
## - Active ML Skill Wheel ([1]-[4] + [Q] cycle) & Threshold Shift ([R] Balanced / Precision / Recall / F1 Overdrive)
## - Early Stop precision parry reflection + 1-2 frame Impact Frames + Hitstop + Whip-Pan
## - 3D smear arcs/beams, Ensemble Vote 3-clone shadows, K-Means inertia pulses, L2 Anchor pylons,
##   Backprop Chain reverse lightning, and 2D comic line-work + chromatic aberration FX.

signal boss_hud_updated(visible_flag: bool, enemy_name: String, hp: int, max_hp: int, phase_name: String)
signal slow_mo_workbench_requested(enemy_id: String, open_flag: bool)
signal combat_deck_updated(deck_state: Dictionary)

const PLAYER_ATTACK_CD: float = 0.44
const COMBO_WINDOW_SEC: float = 1.85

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

# Enhanced ML Combat State
var combo_step: int = 0
var combo_count: int = 0
var combo_window_timer: float = 0.0
var skill_page: int = 0
var threshold_mode: String = "balanced" # "balanced" | "precision" | "recall"
var weakpoint_timer: float = 0.0
var partition_val_buff_timer: float = 0.0
var l2_anchor_timer: float = 0.0
var skill_cooldowns: Dictionary = {}
var screen_fx: CombatScreenFxUI = null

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
var _active_telegraphs: Array[AttackTelegraph] = []
var _deck_sync_accum: float = 0.0


func _ready() -> void:
	_telegraph_holder = Node3D.new()
	_telegraph_holder.name = "CombatObjects"
	add_child(_telegraph_holder)
	if GameState != null and not GameState.syntax_cast.is_connected(_on_syntax_cast):
		GameState.syntax_cast.connect(_on_syntax_cast)


func set_screen_fx(fx: CombatScreenFxUI) -> void:
	screen_fx = fx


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


func is_f1_overdrive_active() -> bool:
	if GameState == null:
		return false
	var status: String = str((GameState.robot.get("cortex", {}) as Dictionary).get("status", "untrained"))
	return combo_count >= 3 and status == "balanced"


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

	combo_step = 0
	combo_count = 0
	combo_window_timer = 0.0
	skill_page = 0
	threshold_mode = "balanced"
	weakpoint_timer = 0.0
	partition_val_buff_timer = 0.0
	l2_anchor_timer = 0.0
	skill_cooldowns.clear()

	var unlocked_techs: Array = GameState.robot.get("unlocked_techniques", []) as Array
	mirage_exposed = CombatMath.has_false_score_immunity(unlocked_techs, GameState.db.techniques_by_id)
	backflow_suppressed = bool(GameState.get_flag("puzzle.pelabuhan.leakage_fixed", false))

	# Preserve player's current elevation (crucial on Tier 2/3 elevated transitional sub-maps!)
	# and keep player on valid ground instead of shoving south through a perimeter barrier.
	var floor_y: float = maxf(0.0, player.global_position.y)
	_arena_center = Vector3(player.global_position.x, floor_y, player.global_position.z - 2.0)
	player.global_position = Vector3(player.global_position.x, floor_y + 0.08, player.global_position.z)
	player.set_safe_spawn_pos(player.global_position)
	player.combat_mode = true
	player.set_arena_bounds(Rect2(_arena_center.x - 6.0, _arena_center.z - 4.2, 12.0, 8.6))

	if not player.command_attack_requested.is_connected(_on_player_attack):
		player.command_attack_requested.connect(_on_player_attack)
	if not player.command_shield_requested.is_connected(_on_player_shield):
		player.command_shield_requested.connect(_on_player_shield)
	if not player.skill_slot_requested.is_connected(cast_skill_slot):
		player.skill_slot_requested.connect(cast_skill_slot)
	if not player.skill_cycle_requested.is_connected(cycle_skill_page):
		player.skill_cycle_requested.connect(cycle_skill_page)
	if not player.threshold_shift_requested.is_connected(cycle_threshold_mode):
		player.threshold_shift_requested.connect(cycle_threshold_mode)
	if not player.parry_succeeded.is_connected(_on_player_parry):
		player.parry_succeeded.connect(_on_player_parry)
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

	if player.visual_slot != null:
		player.visual_slot.set_look_target(_enemy_actor.global_position)
	if _companion != null:
		_companion.set_combat_focus(_enemy_actor.global_position, true)

	_emit_boss_hud()
	_emit_combat_deck()
	GameState.emit_notice("%s appeared! [J] 3-Hit Combo · [1-4] ML Skills · [K] Parry/Shield · [R] Threshold · [Tab] 0.1x ML" % str(enemy_def.get("name", enemy_id)))


func cycle_skill_page() -> void:
	if not active:
		return
	var page_data: Dictionary = MlCombatSkills.get_hotbar_page(GameState.robot, skill_page + 1, GameState.dev_mode_unlocked)
	skill_page = int(page_data["page"])
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	_emit_combat_deck()


func cycle_threshold_mode() -> void:
	if not active:
		return
	threshold_mode = MlCombatSkills.next_threshold_mode(threshold_mode)
	var tmeta: Dictionary = MlCombatSkills.THRESHOLD_META.get(threshold_mode, {}) as Dictionary
	if AudioManager:
		AudioManager.play_sfx("threshold_shift")
	if _player != null and _player.visual_slot != null:
		_player.visual_slot.flash_tint(tmeta.get("color", Color.WHITE) as Color, 0.14)
	if screen_fx != null:
		screen_fx.trigger_comic_burst(str(tmeta.get("glyph", "F1")), tmeta.get("color", Color.WHITE) as Color, Vector2(-1, -1), false)
	GameState.emit_notice("Threshold Shift -> %s" % str(tmeta.get("label", threshold_mode)))
	_emit_combat_deck()


func cast_skill_slot(slot_index: int) -> bool:
	if not active:
		return false
	var page_data: Dictionary = MlCombatSkills.get_hotbar_page(GameState.robot, skill_page, GameState.dev_mode_unlocked)
	var slots: Array = page_data.get("slots", []) as Array
	if slot_index < 0 or slot_index >= slots.size():
		return false
	var sdef: Dictionary = slots[slot_index] as Dictionary
	return cast_skill_by_id(str(sdef.get("id", "")))


func cast_skill_by_id(skill_id: String) -> bool:
	if not active or _enemy_actor == null:
		return false
	var sdef: Dictionary = MlCombatSkills.get_skill_def(skill_id)
	if sdef.is_empty():
		return false
	if not MlCombatSkills.is_skill_unlocked(sdef, GameState.robot, GameState.dev_mode_unlocked):
		GameState.emit_notice("Skill not unlocked yet.")
		return false
	if float(skill_cooldowns.get(skill_id, 0.0)) > 0.0:
		GameState.emit_notice("%s cooling down..." % str(sdef.get("name", skill_id)))
		return false

	var cost: int = int(sdef.get("cost", 1))
	var comp: int = int(GameState.robot.get("compute", 0))
	if comp < cost:
		GameState.emit_notice("Need %d Compute for %s (collect Data Shards or Parry)." % [cost, str(sdef.get("name", skill_id))])
		if AudioManager:
			AudioManager.play_sfx("overfit_clank")
		return false

	GameState.robot["compute"] = comp - cost
	skill_cooldowns[skill_id] = float(sdef.get("cooldown", 3.0))

	var col: Color = sdef.get("color", SteampunkTheme.COL_TEAL) as Color
	var glyph: String = str(sdef.get("glyph", "ML"))
	var vfx_kind: String = str(sdef.get("vfx", "partition_slash"))
	var sfx_id: String = str(sdef.get("sfx", "skill_cast"))
	var dmg_mult: float = float(sdef.get("damage_mult", 1.0))

	# Trigger stepped anticipation -> climax pose on Hinel & HINEL-0
	if _player != null and _player.visual_slot != null:
		_player.visual_slot.play_combat_action("skill_cast", 0.38, 0.30)
		_player.visual_slot.flash_tint(col, 0.20)
		_player.visual_slot.pop_squash(Vector3(1.22, 0.80, 1.22))
	if _companion != null:
		_companion.play_skill_pose("skill_cast", col, _enemy_actor.global_position)

	if AudioManager:
		AudioManager.play_sfx(sfx_id)

	var p_pos: Vector3 = _player.global_position if _player != null else _arena_center
	var c_pos: Vector3 = _companion.global_position if _companion != null else p_pos
	var e_pos: Vector3 = _enemy_actor.global_position

	# Skill-specific ML mechanical & visual execution
	var heavy_fx: bool = false
	match skill_id:
		"train_val_partition":
			partition_val_buff_timer = 6.5
			_trim_nearby_telegraphs(0.65)
			CombatVfx3D.spawn_smear_slash(_telegraph_holder, p_pos, e_pos, col, 1.35)
			_enemy_actor.spawn_callout("TRAIN/VAL SPLIT!", col)
		"feature_forge":
			weakpoint_timer = 6.0
			CombatVfx3D.spawn_smear_beam(_telegraph_holder, c_pos + Vector3(0.0, 1.0, 0.0), e_pos + Vector3(0.0, 1.1, 0.0), col, 0.24, 0.32)
			CombatVfx3D.spawn_spark_burst(_telegraph_holder, e_pos + Vector3(0.0, 1.1, 0.0), col, 14, 2.0)
			_enemy_actor.spawn_callout("WEAKPOINT EXPOSED!", col)
			heavy_fx = true
		"kmeans_pulse":
			analyzed = true
			if _hologram != null:
				_hologram.set_cluster_mode(true, (enemy_phase_index + 1) % 3)
			CombatVfx3D.spawn_kmeans_pulse(_telegraph_holder, p_pos, e_pos)
			_enemy_actor.spawn_callout("K-MEANS k=3!", col)
			heavy_fx = true
		"early_stop_stance":
			if _player != null:
				_player.open_parry_window(1.10)
			CombatVfx3D.spawn_dome_pulse(_telegraph_holder, p_pos, col, 2.4, 0.36)
			_enemy_actor.spawn_callout("EARLY STOP READY!", col)
		"impute_guard":
			_unveil_all_active_shards()
			outlier_disruption_timer = 0.0
			CombatVfx3D.spawn_smear_slash(_telegraph_holder, p_pos, e_pos, col, 1.25)
			_enemy_actor.spawn_callout("IMPUTE GUARD!", col)
		"fit_train_only":
			mirage_exposed = true
			backflow_suppressed = true
			_stop_all_shard_pull()
			CombatVfx3D.spawn_smear_beam(_telegraph_holder, c_pos + Vector3(0.0, 1.0, 0.0), e_pos + Vector3(0.0, 1.1, 0.0), col, 0.22, 0.30)
			if screen_fx != null:
				screen_fx.trigger_chromatic_hit(0.020, 0.20)
			_enemy_actor.spawn_callout("MIRAGE SHATTERED!", col)
			heavy_fx = true
		"gini_split":
			branch_overflow_timer = 0.0
			CombatVfx3D.spawn_smear_slash(_telegraph_holder, p_pos, e_pos, col, 1.48)
			CombatVfx3D.spawn_smear_beam(_telegraph_holder, c_pos + Vector3(0.0, 1.0, 0.0), e_pos + Vector3(0.0, 1.1, 0.0), col, 0.20, 0.28)
			_enemy_actor.spawn_callout("GINI SPLIT!", col)
			heavy_fx = true
		"ensemble_vote":
			variance_conflict_active = false
			CombatVfx3D.spawn_ensemble_clones(_telegraph_holder, c_pos, e_pos)
			_enemy_actor.spawn_callout("ENSEMBLE VOTE 3/3!", col)
			heavy_fx = true
		"momentum_step":
			outlier_disruption_timer = 0.0
			if _player != null:
				_player.trigger_momentum_burst(e_pos - p_pos)
			CombatVfx3D.spawn_dome_pulse(_telegraph_holder, p_pos, col, 2.2, 0.28)
			_enemy_actor.spawn_callout("MOMENTUM SURGE!", col)
		"l2_anchor":
			branch_overflow_timer = 0.0
			l2_anchor_timer = 8.0
			CombatVfx3D.spawn_l2_anchor_pylon(_telegraph_holder, p_pos + Vector3(0.0, 0.0, -1.1), 8.0)
			_enemy_actor.spawn_callout("L2 ANCHORED!", col)
			heavy_fx = true
		"backprop_chain":
			variance_conflict_active = false
			branch_overflow_timer = 0.0
			if _player != null:
				_player.reset_dash_cooldown()
			CombatVfx3D.spawn_backprop_chain(_telegraph_holder, e_pos, c_pos)
			if screen_fx != null:
				screen_fx.trigger_chromatic_hit(0.022, 0.24)
			_enemy_actor.spawn_callout("L3 -> L2 -> L1!", col)
			heavy_fx = true
		"generalize_grace":
			outlier_disruption_timer = 0.0
			branch_overflow_timer = 0.0
			variance_conflict_active = false
			mirage_exposed = true
			var fdict: Dictionary = GameState.robot.get("frame", {})
			GameState.robot["hp"] = mini(int(fdict.get("max_hp", 70)), int(GameState.robot.get("hp", 70)) + 16)
			CombatVfx3D.spawn_dome_pulse(_telegraph_holder, p_pos, col, 4.2, 0.55)
			if enemy_id == "mc-negafront" and enemy_phase_index >= 3:
				_trigger_finale_grace_resolution("generalize_grace(): burnout met with honesty.")
				return true
			_enemy_actor.spawn_callout("GRACE +16 HP!", col)
			heavy_fx = true
		_:
			CombatVfx3D.spawn_smear_slash(_telegraph_holder, p_pos, e_pos, col, 1.2)

	if screen_fx != null:
		screen_fx.trigger_comic_burst(glyph, col, _project_screen_pos(e_pos + Vector3(0.0, 1.2, 0.0)), heavy_fx)
		if heavy_fx:
			screen_fx.trigger_impact_frame(col, 0.06)

	if heavy_fx:
		TimeController.hit_stop(0.065, 0.04)
		if _camera != null:
			_camera.add_trauma(0.42)
			_camera.trigger_whip_pan(e_pos, 5.2, 0.26)
	elif _camera != null:
		_camera.add_trauma(0.22)

	# Apply skill damage if offensive
	if dmg_mult > 0.0:
		var is_ensemble: bool = (skill_id == "ensemble_vote")
		var force_unseen_ok: bool = is_ensemble or skill_id == "backprop_chain" or skill_id == "gini_split"
		_apply_player_strike(false if force_unseen_ok else true, dmg_mult, glyph, col, heavy_fx, is_ensemble)

	GameState.state_changed.emit()
	_emit_boss_hud()
	_emit_combat_deck()
	return true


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
	_emit_combat_deck()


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
			l2_anchor_timer = 8.0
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
			if _player != null:
				_player.open_parry_window(1.1)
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
	_emit_combat_deck()


func _on_player_shield(is_shielding: bool) -> void:
	if _companion:
		_companion.set_shield_visual(is_shielding)


func _on_player_parry(reflected_damage: int) -> void:
	if not active or _enemy_actor == null:
		return
	GameState.restore_compute(2)
	partition_val_buff_timer = maxf(partition_val_buff_timer, 5.0)
	var counter_dmg: int = maxi(8, reflected_damage * 2)
	enemy_hp = maxi(0, enemy_hp - counter_dmg)

	var p_pos: Vector3 = _player.global_position if _player != null else _arena_center
	var e_pos: Vector3 = _enemy_actor.global_position
	var teal: Color = Color(0.30, 0.98, 0.86)

	CombatVfx3D.spawn_dome_pulse(_telegraph_holder, p_pos, teal, 2.5, 0.30)
	CombatVfx3D.spawn_smear_beam(_telegraph_holder, p_pos + Vector3(0.0, 1.0, 0.0), e_pos + Vector3(0.0, 1.1, 0.0), teal, 0.26, 0.32)
	CombatVfx3D.spawn_spark_burst(_telegraph_holder, e_pos + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.86, 0.34), 14, 2.2)

	_enemy_actor.spawn_callout("EARLY STOP PARRY! -%d (+2 CMP)" % counter_dmg, teal)
	_enemy_actor.play_hit_pop(true)

	if AudioManager:
		AudioManager.play_sfx("parry_clang")
	if screen_fx != null:
		screen_fx.trigger_impact_frame(teal, 0.075)
		screen_fx.trigger_comic_burst("EARLY STOP!", teal, _project_screen_pos(p_pos + Vector3(0.0, 1.3, 0.0)), true)
	TimeController.hit_stop(0.085, 0.03)
	if _camera != null:
		_camera.add_trauma(0.46)
		_camera.trigger_whip_pan(e_pos, 6.0, 0.28)

	_check_phase_and_victory()
	_emit_combat_deck()


func _on_player_attack() -> void:
	if not active or _attack_cd_timer > 0.0 or _enemy_actor == null:
		return
	_attack_cd_timer = PLAYER_ATTACK_CD

	var cur_step: int = combo_step
	var step_def: Dictionary = MlCombatSkills.COMBO_STEPS[clampi(cur_step, 0, MlCombatSkills.COMBO_STEPS.size() - 1)]
	var action_id: String = str(step_def.get("action", "strike_1"))
	var step_glyph: String = str(step_def.get("glyph", "1-NN"))
	var step_col: Color = step_def.get("color", SteampunkTheme.COL_BRASS) as Color

	if _player != null and _player.visual_slot != null:
		_player.visual_slot.play_combat_action(action_id, 0.34 if cur_step == 2 else 0.26, 0.26)
		var burst_sec: float = float(step_def.get("cadence_burst", 0.0))
		if burst_sec > 0.0:
			_player.visual_slot.set_cadence_burst(burst_sec)

	var vcount: int = int(enemy_def.get("variantCount", 6))
	var roll: Dictionary = CombatMath.roll_variant_seen(battle_seed, rng_cursor, vcount)
	rng_cursor = int(roll["next_cursor"])
	var is_seen: bool = bool(roll["is_seen"])

	var cfg: Dictionary = (GameState.robot.get("cortex", {}) as Dictionary).get("config", {})
	var lr_val: float = float(cfg.get("learning_rate", 1.4))
	var f1_od: bool = is_f1_overdrive_active()
	var dmg_mult: float = MlCombatSkills.compute_combo_multiplier(cur_step, threshold_mode, f1_od, lr_val, weakpoint_timer > 0.0)
	if weakpoint_timer > 0.0:
		weakpoint_timer = 0.0

	if _companion != null:
		_companion.fire_bolt_visual(_enemy_actor.global_position, is_seen, true, cur_step, threshold_mode)

	var hit_ok: bool = _apply_player_strike(is_seen, dmg_mult, step_glyph, step_col, cur_step == 2, false)
	if hit_ok:
		combo_step = (cur_step + 1) % MlCombatSkills.COMBO_STEPS.size()
		combo_count = mini(99, combo_count + 1)
		combo_window_timer = COMBO_WINDOW_SEC
		if cur_step == 2 and AudioManager:
			AudioManager.play_sfx("combo_finisher")
	else:
		combo_step = 0
		combo_count = 0
		combo_window_timer = 0.0

	_emit_combat_deck()


func _apply_player_strike(is_seen: bool, dmg_mult: float, glyph: String, accent_col: Color, is_finisher: bool, guaranteed_majority: bool) -> bool:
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

	# Active buff bonuses (Partition / L2 Anchor / Threshold Shift)
	var tmeta: Dictionary = MlCombatSkills.THRESHOLD_META.get(threshold_mode, MlCombatSkills.THRESHOLD_META["balanced"]) as Dictionary
	var acc_bonus: float = float(tmeta.get("acc_bonus", 0.0))
	if partition_val_buff_timer > 0.0 and not is_seen:
		acc_bonus += 0.12
	if l2_anchor_timer > 0.0 and not is_seen:
		acc_bonus += 0.14
	var eff_penalty: float = maxf(0.0, accuracy_penalty - maxf(0.0, acc_bonus))

	var cluster_match_bonus: float = (1.2 if analyzed else 1.0) * (1.0 + _shard_resonance_bonus) * dmg_mult
	_shard_resonance_bonus = 0.0

	var res: Dictionary = CombatMath.compute_player_damage(
		GameState.robot,
		enemy_def,
		is_seen,
		GameState.db.techniques_by_id,
		cluster_match_bonus,
		eff_penalty,
		GameState.get_skill_bonuses()
	)
	var dmg: int = int(res["damage"])
	var acc: float = clampf(float(res["accuracy"]) + maxf(0.0, acc_bonus), 0.05, 0.99)
	if guaranteed_majority:
		acc = maxf(acc, 0.84)
	var strong: bool = acc >= 0.72

	# Overfit deflect penalty on unseen hits: dull clank + chromatic aberration edge warning!
	var overfit_deflect: bool = (status == "overfit" and not is_seen and not guaranteed_majority)
	if overfit_deflect:
		dmg = maxi(1, int(roundf(float(dmg) * 0.65)))
		strong = false

	enemy_hp = maxi(0, enemy_hp - dmg)

	var tag: String = "SEEN" if is_seen else "UNSEEN"
	var callout_col: Color = accent_col if strong else Color(0.95, 0.42, 0.38)
	var suffix: String = " (OVERFIT DEFLECT!)" if overfit_deflect else ""
	if enemy_id == "nf-sludge-mire" and outlier_disruption_timer > 0.0:
		suffix += " [OUTLIER -22%]"
	elif enemy_id == "nf-leakage-illusionist" and accuracy_penalty > 0.0:
		suffix += " [MIRAGE -12%]"
	elif is_f1_overdrive_active() and strong:
		suffix += " [F1 OVERDRIVE]"
	_enemy_actor.spawn_callout("%s %d%% -> -%d%s" % [tag, int(roundf(acc * 100.0)), dmg, suffix], callout_col)
	_enemy_actor.play_hit_pop(strong)

	if AudioManager:
		if overfit_deflect:
			AudioManager.play_sfx("overfit_clank")
		else:
			AudioManager.play_sfx("attack_hit" if strong else "attack_glance")

	if overfit_deflect:
		if screen_fx != null:
			screen_fx.trigger_chromatic_hit(0.018, 0.22)
		if _camera != null:
			_camera.add_trauma(0.18)
	elif strong:
		TimeController.hit_stop(0.065 if is_finisher else 0.045, 0.04)
		if screen_fx != null:
			screen_fx.trigger_comic_burst(glyph, accent_col, _project_screen_pos(_enemy_actor.global_position + Vector3(0.0, 1.25, 0.0)), is_finisher)
			if is_finisher:
				screen_fx.trigger_impact_frame(accent_col, 0.055)
		if _camera != null:
			_camera.add_trauma(0.36 if is_finisher else 0.24)
			if is_finisher:
				_camera.trigger_whip_pan(_enemy_actor.global_position, 4.2, 0.22)
	elif _camera != null:
		_camera.add_trauma(0.12)

	_check_phase_and_victory()
	return not overfit_deflect


func _check_phase_and_victory() -> void:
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
		if screen_fx != null:
			screen_fx.trigger_impact_frame(SteampunkTheme.COL_VIOLET, 0.07)
			screen_fx.trigger_chromatic_hit(0.022, 0.24)
			screen_fx.trigger_comic_burst("PHASE SHIFT!", SteampunkTheme.COL_VIOLET, Vector2(-1, -1), true)
		if _camera:
			_camera.add_trauma(0.58)
			_camera.trigger_whip_pan(_enemy_actor.global_position, 6.5, 0.34)

	_emit_boss_hud()
	if enemy_hp <= 0:
		_handle_victory()


func _on_player_damaged(_raw: int) -> void:
	if not active or _player == null:
		return
	var dmg: int = CombatMath.compute_enemy_damage(enemy_def, enemy_phase_index, GameState.robot, _player.defending)
	if l2_anchor_timer > 0.0:
		dmg = maxi(1, int(roundf(float(dmg) * 0.72)))
	var cur_hp: int = int(GameState.robot.get("hp", 70))
	GameState.robot["hp"] = maxi(0, cur_hp - dmg)
	if _player.defending:
		GameState.restore_compute(1)
	else:
		combo_step = 0
		combo_count = 0
	GameState.state_changed.emit()
	if screen_fx != null and not _player.defending:
		screen_fx.trigger_chromatic_hit(0.014, 0.16)
	if _camera:
		_camera.add_trauma(0.45)
	_emit_combat_deck()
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
		if enemy_phase_index >= 1 and i == 1:
			is_seen = false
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
		_active_telegraphs.append(tg)

		# Eye saccade glance toward incoming Unseen threat
		if not is_seen and _player.visual_slot != null:
			_player.visual_slot.trigger_eye_dart(0.18 if jitter_x >= 0.0 else -0.18)


func _trim_nearby_telegraphs(factor: float) -> void:
	for tg: AttackTelegraph in _active_telegraphs:
		if is_instance_valid(tg):
			tg.radius = maxf(0.85, tg.radius * factor)
			tg.scale = Vector3(factor, 1.0, factor)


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
	_emit_combat_deck()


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


func _project_screen_pos(world_pos: Vector3) -> Vector2:
	if _camera != null and _camera.camera != null and not _camera.camera.is_position_behind(world_pos):
		return _camera.camera.unproject_position(world_pos)
	return Vector2(-1.0, -1.0)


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
	_emit_combat_deck()
	var logs: Array[String] = GameState.complete_battle_victory(enemy_id, granted)
	if not logs.is_empty():
		GameState.emit_notice(logs[0])


func _handle_defeat() -> void:
	active = false
	TimeController.reset_time()
	slow_mo_workbench_requested.emit(enemy_id, false)
	_cleanup_arena()
	boss_hud_updated.emit(false, "", 0, 1, "")
	_emit_combat_deck()
	GameState.complete_battle_defeat(enemy_id)


func _cleanup_arena() -> void:
	outlier_disruption_timer = 0.0
	branch_overflow_timer = 0.0
	variance_conflict_active = false
	finale_grace_ready = false
	finale_peace_timer = 0.0
	finale_grace_resolved = false
	_shard_resonance_bonus = 0.0
	combo_step = 0
	combo_count = 0
	combo_window_timer = 0.0
	weakpoint_timer = 0.0
	partition_val_buff_timer = 0.0
	l2_anchor_timer = 0.0
	skill_cooldowns.clear()
	_active_shards.clear()
	_active_telegraphs.clear()
	if _player != null and is_instance_valid(_player):
		_player.combat_mode = false
		_player.defending = false
		_player.clear_arena_bounds()
		if _player.command_attack_requested.is_connected(_on_player_attack):
			_player.command_attack_requested.disconnect(_on_player_attack)
		if _player.command_shield_requested.is_connected(_on_player_shield):
			_player.command_shield_requested.disconnect(_on_player_shield)
		if _player.skill_slot_requested.is_connected(cast_skill_slot):
			_player.skill_slot_requested.disconnect(cast_skill_slot)
		if _player.skill_cycle_requested.is_connected(cycle_skill_page):
			_player.skill_cycle_requested.disconnect(cycle_skill_page)
		if _player.threshold_shift_requested.is_connected(cycle_threshold_mode):
			_player.threshold_shift_requested.disconnect(cycle_threshold_mode)
		if _player.parry_succeeded.is_connected(_on_player_parry):
			_player.parry_succeeded.disconnect(_on_player_parry)
		if _player.damaged.is_connected(_on_player_damaged):
			_player.damaged.disconnect(_on_player_damaged)
	if _companion != null and is_instance_valid(_companion):
		_companion.set_shield_visual(false)
		_companion.set_combat_focus(Vector3.ZERO, false)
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


func _emit_combat_deck() -> void:
	if not active or GameState == null:
		combat_deck_updated.emit({"active": false})
		return
	var page_data: Dictionary = MlCombatSkills.get_hotbar_page(GameState.robot, skill_page, GameState.dev_mode_unlocked)
	var cadence_fps: float = _player.visual_slot.get_effective_cadence_fps() if (_player != null and _player.visual_slot != null) else 12.0
	var step_def: Dictionary = MlCombatSkills.COMBO_STEPS[clampi(combo_step, 0, MlCombatSkills.COMBO_STEPS.size() - 1)]
	combat_deck_updated.emit({
		"active": true,
		"page": int(page_data["page"]),
		"total_pages": int(page_data["total_pages"]),
		"slots": page_data["slots"],
		"cooldowns": skill_cooldowns.duplicate(),
		"compute": int(GameState.robot.get("compute", 0)),
		"combo_step": combo_step,
		"combo_count": combo_count,
		"next_combo_name": str(step_def.get("name", "Prototype Strike")),
		"threshold_mode": threshold_mode,
		"f1_overdrive": is_f1_overdrive_active(),
		"momentum_stacks": _player.momentum_stacks if _player != null else 0,
		"cadence_fps": cadence_fps,
		"l2_anchored": l2_anchor_timer > 0.0,
		"weakpoint": weakpoint_timer > 0.0,
	})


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
	if weakpoint_timer > 0.0:
		weakpoint_timer = maxf(0.0, weakpoint_timer - delta)
	if partition_val_buff_timer > 0.0:
		partition_val_buff_timer = maxf(0.0, partition_val_buff_timer - delta)
	if l2_anchor_timer > 0.0:
		l2_anchor_timer = maxf(0.0, l2_anchor_timer - delta)
	if combo_window_timer > 0.0:
		combo_window_timer = maxf(0.0, combo_window_timer - delta)
		if combo_window_timer <= 0.0:
			combo_step = 0
			combo_count = 0

	# Tick skill cooldowns
	var cd_changed: bool = false
	for sid: String in skill_cooldowns.keys():
		var left: float = float(skill_cooldowns[sid]) - delta
		if left <= 0.0:
			skill_cooldowns.erase(sid)
			cd_changed = true
		else:
			skill_cooldowns[sid] = left
			cd_changed = true

	# Sync look-at & overfit stress onto Hinel during battle
	if _player != null and is_instance_valid(_player) and _player.visual_slot != null and _enemy_actor != null:
		_player.visual_slot.set_look_target(_enemy_actor.global_position)
		var st: String = str((GameState.robot.get("cortex", {}) as Dictionary).get("status", "untrained"))
		_player.visual_slot.set_overfit_stress(0.75 if st == "overfit" else 0.0)

	# Phase IV acceptance path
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

	# Prune freed shards & telegraphs
	var idx: int = _active_shards.size() - 1
	while idx >= 0:
		if not is_instance_valid(_active_shards[idx]):
			_active_shards.remove_at(idx)
		idx -= 1
	var tidx: int = _active_telegraphs.size() - 1
	while tidx >= 0:
		if not is_instance_valid(_active_telegraphs[tidx]):
			_active_telegraphs.remove_at(tidx)
		tidx -= 1

	_deck_sync_accum += delta
	if cd_changed and _deck_sync_accum >= 0.12:
		_deck_sync_accum = 0.0
		_emit_combat_deck()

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
