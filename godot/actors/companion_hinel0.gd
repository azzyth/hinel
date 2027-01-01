class_name CompanionHinel0
extends Node3D

## HINEL-0 steampunk automaton companion (skinned PBR model, 24fps mixed-cadence animation).
## Follows Hinel Danka, syncs live Cortex status & overfit tremor to its chest gauge & eye lens,
## and executes stylized smear bolts, Threshold Shift firing arcs, and ML skill animations.

var visual_slot: VisualRigSlot = null
var follow_target: Node3D = null

var _rig: RigModelHinel0 = null
var _shield_mesh: MeshInstance3D = null
var _bob_time: float = 0.0
var _shield_active: bool = false
var _last_facing: Vector2 = Vector2(0.0, 1.0)
var _last_cortex_status: String = ""


func _ready() -> void:
	visual_slot = VisualRigSlot.new()
	visual_slot.name = "VisualRigSlot"
	add_child(visual_slot)
	_rig = RigModelHinel0.new()
	visual_slot.setup("", _rig)
	if visual_slot.active_rig != _rig:
		_rig = null

	_shield_mesh = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.22
	sphere.height = 2.15
	_shield_mesh.mesh = sphere
	_shield_mesh.position = Vector3(0.0, 0.95, 0.0)
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.25, 0.88, 0.74, 0.28)
	smat.emission_enabled = true
	smat.emission = Color(0.25, 0.88, 0.74)
	smat.emission_energy_multiplier = 1.45
	_shield_mesh.material_override = smat
	_shield_mesh.visible = false
	add_child(_shield_mesh)

	if GameState != null and not GameState.state_changed.is_connected(_sync_cortex_status):
		GameState.state_changed.connect(_sync_cortex_status)
	_sync_cortex_status()


func set_shield_visual(active: bool) -> void:
	var changed: bool = active != _shield_active
	_shield_active = active
	if _shield_mesh != null:
		_shield_mesh.visible = active
	if visual_slot != null:
		visual_slot.set_shield_brace(active)
	if changed and active and visual_slot != null:
		visual_slot.pop_squash(Vector3(1.16, 0.86, 1.16))
		visual_slot.flash_tint(Color(0.35, 0.95, 0.82), 0.16)


func set_combat_focus(target_world_pos: Vector3, in_combat: bool) -> void:
	if visual_slot == null:
		return
	visual_slot.set_combat_stance(in_combat)
	if in_combat:
		visual_slot.set_look_target(target_world_pos)
	else:
		visual_slot.clear_look_target()


func play_skill_pose(action_id: String, accent_col: Color, target_world_pos: Vector3) -> void:
	var dir_to: Vector3 = target_world_pos - global_position
	var flat_dir: Vector2 = Vector2(dir_to.x, dir_to.z)
	if flat_dir.length_squared() > 0.001:
		_last_facing = flat_dir.normalized()
	if visual_slot != null:
		visual_slot.set_move_state(0.0, _last_facing, false)
		visual_slot.play_combat_action(action_id, 0.36, 0.28)
		visual_slot.set_cadence_burst(0.28)
		visual_slot.pop_squash(Vector3(1.26, 0.78, 1.26))
		visual_slot.flash_tint(accent_col, 0.20)
		visual_slot.spawn_afterimage(Color(accent_col.r, accent_col.g, accent_col.b, 0.50), 0.22)
	if _rig != null:
		_rig.trigger_eye_squint(0.42)


func fire_bolt_visual(target_world_pos: Vector3, is_seen: bool, strong_hit: bool, combo_step: int = 0, threshold_mode: String = "balanced") -> void:
	var dir_to: Vector3 = target_world_pos - global_position
	var flat_dir: Vector2 = Vector2(dir_to.x, dir_to.z)
	if flat_dir.length_squared() > 0.001:
		_last_facing = flat_dir.normalized()
	var action_name: String = "strike_3" if combo_step >= 2 else ("strike_2" if combo_step == 1 else "strike_1")
	if visual_slot != null:
		visual_slot.set_move_state(0.0, _last_facing, false)
		visual_slot.play_combat_action(action_name, 0.30 if combo_step >= 2 else 0.24, 0.26)
		visual_slot.pop_squash(Vector3(1.26, 0.80, 1.26) if combo_step >= 2 else Vector3(1.18, 0.86, 1.18))
	if _rig != null:
		_rig.trigger_eye_squint(0.36)

	var col: Color = Color(1.0, 0.82, 0.29) if is_seen else Color(0.25, 0.90, 0.78)
	if not strong_hit:
		col = Color(0.84, 0.34, 0.32)
	elif threshold_mode == "precision":
		col = Color(0.45, 0.98, 0.90)
	elif threshold_mode == "recall":
		col = Color(1.0, 0.78, 0.28)

	var parent_node: Node3D = get_parent() as Node3D
	if parent_node == null:
		return
	var start_pos: Vector3 = global_position + Vector3(0.0, 0.96, 0.0)
	var end_pos: Vector3 = target_world_pos + Vector3(0.0, 1.10, 0.0)

	# Stylized smear beam + spark burst tailored to combo step & threshold stance
	var thick: float = 0.22 if combo_step >= 2 else (0.14 if strong_hit else 0.08)
	if threshold_mode == "precision":
		CombatVfx3D.spawn_smear_beam(parent_node, start_pos, end_pos, col, thick * 0.72, 0.22)
	elif threshold_mode == "recall":
		CombatVfx3D.spawn_smear_slash(parent_node, global_position, target_world_pos, col, 1.18)
		CombatVfx3D.spawn_smear_beam(parent_node, start_pos, end_pos, col, thick, 0.20)
	else:
		if combo_step == 1:
			CombatVfx3D.spawn_smear_slash(parent_node, global_position, target_world_pos, col, 1.05)
		CombatVfx3D.spawn_smear_beam(parent_node, start_pos, end_pos, col, thick, 0.22 if combo_step >= 2 else 0.16)

	CombatVfx3D.spawn_spark_burst(parent_node, end_pos, col, 12 if combo_step >= 2 else 7, 1.7 if strong_hit else 0.9)


func _sync_cortex_status() -> void:
	if _rig == null or GameState == null:
		return
	var cortex: Dictionary = GameState.robot.get("cortex", {})
	var status: String = str(cortex.get("status", "untrained"))
	if status != _last_cortex_status:
		_last_cortex_status = status
		_rig.set_cortex_status(status)
	# Additive overfit heat vibration & fatigue breath synced live to HINEL-0
	var overfit_v: float = 1.0 if status == "overfit" else (0.25 if status == "underfit" else 0.0)
	_rig.set_overfit_stress(overfit_v)
	var hp_cur: float = float(GameState.robot.get("hp", 70))
	var hp_max: float = maxf(1.0, float((GameState.robot.get("frame", {}) as Dictionary).get("max_hp", 70)))
	_rig.set_fatigue_level(clampf(1.0 - (hp_cur / hp_max), 0.0, 1.0))

	var unlocked_techs: Array = GameState.robot.get("unlocked_techniques", []) as Array
	var filter_unlocked: bool = bool(GameState.get_flag("story.bab2.leakage-defeated", false)) or unlocked_techs.has("tech-clean-manifest")
	_rig.set_filter_ring_unlocked(filter_unlocked)
	var unlocked_syn: Array = GameState.robot.get("unlocked_syntax", []) as Array
	var crystals_unlocked: bool = bool(GameState.get_flag("story.bab3.splintered-defeated", false)) or unlocked_syn.has("syntax-ensemble-vote")
	_rig.set_voting_crystals_unlocked(crystals_unlocked)
	var gyro_unlocked: bool = bool(GameState.get_flag("story.bab4.wraith-defeated", false)) or unlocked_syn.has("syntax-l2-anchor")
	_rig.set_momentum_gyro_unlocked(gyro_unlocked)
	var halo_unlocked: bool = bool(GameState.get_flag("story.bab5.warden-defeated", false)) or unlocked_syn.has("syntax-backprop-chain")
	_rig.set_backprop_halo_unlocked(halo_unlocked)


func _process(delta: float) -> void:
	_bob_time += delta
	_sync_cortex_status()

	var speed_ratio: float = 0.0
	if follow_target != null and is_instance_valid(follow_target):
		var offset: Vector3 = Vector3(-1.35, 0.0, -0.75)
		var desired: Vector3 = follow_target.global_position + offset
		var prev_pos: Vector3 = global_position
		var dist: float = global_position.distance_to(desired)
		var t: float = 1.0 - exp(-6.8 * delta)
		if dist > 0.20:
			var step: Vector3 = desired - global_position
			global_position = global_position.lerp(desired, t)
			var flat_step: Vector2 = Vector2(step.x, step.z)
			if flat_step.length_squared() > 0.001:
				_last_facing = flat_step.normalized()
			var moved: float = Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length()
			speed_ratio = clampf(moved / maxf(0.001, delta * 5.2), 0.0, 1.2)
		if _shield_mesh != null and _shield_active:
			_shield_mesh.global_position = follow_target.global_position + Vector3(0.0, 0.95, 0.0)

	if visual_slot != null:
		visual_slot.set_move_state(speed_ratio, _last_facing, false)
		visual_slot.position.y = sin(_bob_time * 3.2) * 0.055
