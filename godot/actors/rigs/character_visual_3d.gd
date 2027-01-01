class_name CharacterVisual3D
extends Node3D

## Articulated 3D stylized character rig base for HINEL (v1.40+ Combat & Animation Overhaul).
## Implements a locked 24 FPS timeline with dynamic mixed frame-rate cadence:
## - On Twos (12 FPS): default locomotion, idle contrapposto, lip-sync & combat readiness
## - On Threes/Fours (8-6 FPS): heavy holds, wind-up anticipation, shield brace, flinch
## - On Ones (24 FPS): selective climax bursts (dash smear, parry counter, skill release)
## Features stepped blocking poses, upper/lower body masking, additive recoil/overfit layers,
## quaternion SLERP turning, look-at target tracking, squash-and-stretch, and echo trails.

const TIMELINE_FPS: float = 24.0
const CADENCE_ONES: float = 24.0
const CADENCE_TWOS: float = 12.0
const CADENCE_THREES: float = 8.0
const CADENCE_FOURS: float = 6.0

var pelvis: Node3D = null
var torso: Node3D = null
var head: Node3D = null
var left_arm: Node3D = null
var right_arm: Node3D = null
var left_leg: Node3D = null
var right_leg: Node3D = null
var cape_coat: Node3D = null
var accessories: Node3D = null

@export var turn_speed: float = 15.0
@export var walk_bob_height: float = 0.062
@export var arm_swing_rad: float = 0.62
@export var leg_swing_rad: float = 0.74
@export var idle_breath_amp: float = 0.020

var _pivots_ready: bool = false
var _base_scale: Vector3 = Vector3.ONE
var _pelvis_rest_pos: Vector3 = Vector3(0.0, 0.90, 0.0)
var _torso_rest_rot: Vector3 = Vector3.ZERO
var _head_rest_rot: Vector3 = Vector3.ZERO
var _left_arm_rest_rot: Vector3 = Vector3.ZERO
var _right_arm_rest_rot: Vector3 = Vector3.ZERO
var _left_leg_rest_rot: Vector3 = Vector3.ZERO
var _right_leg_rest_rot: Vector3 = Vector3.ZERO
var _cape_rest_rot: Vector3 = Vector3.ZERO

var _speed_ratio: float = 0.0
var _is_dashing: bool = false
var _combat_stance: bool = false
var _shield_bracing: bool = false
var _target_yaw: float = 0.0
var _facing_quat: Quaternion = Quaternion.IDENTITY
var _anim_time: float = 0.0
var _walk_phase: float = 0.0
var _turn_bank: float = 0.0

# Stepped Combat Action State Machine (upper-body masked over locomotion)
var _action_state: String = "idle"
var _action_elapsed: float = 0.0
var _action_duration: float = 0.0
var _action_hold_ratio: float = 0.30

# Legacy recoil timer kept in sync for backward compatibility
var _attack_timer: float = 0.0
var _attack_duration: float = 0.26
var _attack_strength: float = 1.0

# Additive layers (overfit heat vibration, fatigue breath, impulse kick)
var _overfit_stress: float = 0.0
var _fatigue_level: float = 0.0
var _additive_kick: float = 0.0

# Look-at threat tracking (clamped head/neck offset)
var _has_look_target: bool = false
var _look_target_world: Vector3 = Vector3.ZERO
var _head_look_yaw: float = 0.0
var _head_look_pitch: float = 0.0

# Flash & squash feedback
var _flash_timer: float = 0.0
var _flash_duration: float = 0.16
var _flash_color: Color = Color.WHITE
var _flash_peak: float = 0.85

# Mixed-cadence 24fps stepper
var _pinned_stepped_fps: float = 0.0 # >0 overrides dynamic cadence (e.g. bosses at 10 FPS)
var _cadence_burst_timer: float = 0.0
var _step_accum: float = 0.0
var _current_cadence_fps: float = CADENCE_TWOS

var _squash_tween: Tween = null
var _cached_toon_mats: Array[ShaderMaterial] = []
var _mats_collected: bool = false


func _init() -> void:
	_ensure_pivots()


func _ready() -> void:
	_ensure_pivots()
	_base_scale = scale
	_facing_quat = Quaternion.from_euler(Vector3(0.0, rotation.y, 0.0))
	_build_character_meshes()
	_capture_rest_pose()
	refresh_material_cache()


func _ensure_pivots() -> void:
	if _pivots_ready:
		return
	_pivots_ready = true

	pelvis = Node3D.new()
	pelvis.name = "Pelvis"
	pelvis.position = Vector3(0.0, 0.90, 0.0)
	add_child(pelvis)

	torso = Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0.0, 0.05, 0.0)
	pelvis.add_child(torso)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, 0.54, 0.0)
	torso.add_child(head)

	left_arm = Node3D.new()
	left_arm.name = "LeftArm"
	left_arm.position = Vector3(0.26, 0.44, 0.0)
	torso.add_child(left_arm)

	right_arm = Node3D.new()
	right_arm.name = "RightArm"
	right_arm.position = Vector3(-0.26, 0.44, 0.0)
	torso.add_child(right_arm)

	cape_coat = Node3D.new()
	cape_coat.name = "CapeCoat"
	cape_coat.position = Vector3(0.0, 0.10, -0.10)
	torso.add_child(cape_coat)

	accessories = Node3D.new()
	accessories.name = "Accessories"
	accessories.position = Vector3.ZERO
	torso.add_child(accessories)

	left_leg = Node3D.new()
	left_leg.name = "LeftLeg"
	left_leg.position = Vector3(0.12, 0.0, 0.0)
	pelvis.add_child(left_leg)

	right_leg = Node3D.new()
	right_leg.name = "RightLeg"
	right_leg.position = Vector3(-0.12, 0.0, 0.0)
	pelvis.add_child(right_leg)


## Virtual method overridden by character subclasses to attach meshes to pivots.
func _build_character_meshes() -> void:
	pass


## Optional virtual hook invoked whenever the stepped pose updates.
func _on_pose_update(_delta: float, _anim_time_sec: float) -> void:
	pass


func _capture_rest_pose() -> void:
	_pelvis_rest_pos = pelvis.position
	_torso_rest_rot = torso.rotation
	_head_rest_rot = head.rotation
	_left_arm_rest_rot = left_arm.rotation
	_right_arm_rest_rot = right_arm.rotation
	_left_leg_rest_rot = left_leg.rotation
	_right_leg_rest_rot = right_leg.rotation
	_cape_rest_rot = cape_coat.rotation


func refresh_material_cache() -> void:
	_cached_toon_mats.clear()
	_collect_shader_mats(self)
	_mats_collected = true


func _collect_shader_mats(node: Node) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		_try_register_mat(mi.material_override)
		if mi.mesh != null:
			var sc: int = mi.mesh.get_surface_count()
			for i: int in sc:
				_try_register_mat(mi.get_surface_override_material(i))
				_try_register_mat(mi.mesh.surface_get_material(i))
	for child: Node in node.get_children():
		_collect_shader_mats(child)


func _try_register_mat(mat: Material) -> void:
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat as ShaderMaterial
		if not _cached_toon_mats.has(sm):
			_cached_toon_mats.append(sm)
		if sm.next_pass is ShaderMaterial:
			var np: ShaderMaterial = sm.next_pass as ShaderMaterial
			if not _cached_toon_mats.has(np):
				_cached_toon_mats.append(np)


func set_move_state(speed_ratio: float, move_dir_xz: Vector2, is_dashing: bool = false) -> void:
	_speed_ratio = clampf(speed_ratio, 0.0, 1.6)
	_is_dashing = is_dashing
	if move_dir_xz.length_squared() > 0.0009:
		_target_yaw = atan2(move_dir_xz.x, move_dir_xz.y)


func set_facing_yaw(yaw_rad: float, immediate: bool = false) -> void:
	_target_yaw = yaw_rad
	if immediate:
		_facing_quat = Quaternion.from_euler(Vector3(0.0, yaw_rad, 0.0))
		rotation.y = yaw_rad


func set_combat_stance(enabled: bool) -> void:
	_combat_stance = enabled


func set_shield_brace(enabled: bool) -> void:
	_shield_bracing = enabled


func set_overfit_stress(level: float) -> void:
	_overfit_stress = clampf(level, 0.0, 1.0)


func set_fatigue_level(level: float) -> void:
	_fatigue_level = clampf(level, 0.0, 1.0)


func set_look_target(world_pos: Vector3) -> void:
	_has_look_target = true
	_look_target_world = world_pos


func clear_look_target() -> void:
	_has_look_target = false


func set_cadence_burst(duration_sec: float = 0.22) -> void:
	_cadence_burst_timer = maxf(_cadence_burst_timer, duration_sec)


func get_effective_cadence_fps() -> float:
	if _pinned_stepped_fps > 0.0:
		return _pinned_stepped_fps
	if _cadence_burst_timer > 0.0 or _is_dashing:
		return CADENCE_ONES
	if _action_state == "heavy_hold" or _action_state == "flinch":
		return CADENCE_FOURS
	if _action_state == "skill_cast" and _action_duration > 0.0:
		var u: float = _action_elapsed / _action_duration
		if u < _action_hold_ratio:
			return CADENCE_THREES # snappy wind-up / moving hold on threes
		return CADENCE_ONES       # explosive release on ones
	if _action_state == "parry_counter":
		return CADENCE_ONES
	if _shield_bracing and _speed_ratio < 0.15:
		return CADENCE_THREES
	return CADENCE_TWOS


func get_action_state() -> String:
	return _action_state


func play_combat_action(action_id: String, duration: float = 0.32, hold_ratio: float = 0.32) -> void:
	_action_state = action_id
	_action_elapsed = 0.0
	_action_duration = maxf(0.12, duration)
	_action_hold_ratio = clampf(hold_ratio, 0.08, 0.68)
	_attack_strength = 1.25 if (action_id == "strike_3" or action_id == "skill_cast" or action_id == "parry_counter") else 1.0
	_attack_duration = _action_duration
	_attack_timer = _action_duration
	_additive_kick = 1.0
	if action_id == "parry_counter" or action_id == "strike_3":
		set_cadence_burst(0.22)
	# Force immediate hard-cut pose snap (inertialization / snappy timing)
	_step_accum = 1.0


func trigger_attack_recoil() -> void:
	play_combat_action("strike_1", 0.26, 0.25)


func set_stepped_fps(fps: float) -> void:
	_pinned_stepped_fps = maxf(0.0, fps)
	_step_accum = 0.0


func flash_tint(col: Color, duration: float = 0.16) -> void:
	if not _mats_collected:
		refresh_material_cache()
	_flash_color = col
	_flash_duration = maxf(0.02, duration)
	_flash_timer = _flash_duration
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	var reduce: bool = (gs != null and bool(gs.get("reduce_flash")))
	_flash_peak = 0.36 if reduce else 0.85
	_apply_flash_uniforms(_flash_peak)


func pop_squash(stretch: Vector3 = Vector3(1.18, 0.84, 1.18)) -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	scale = _base_scale * stretch
	_squash_tween = create_tween()
	_squash_tween.set_ignore_time_scale(true)
	_squash_tween.tween_property(self, "scale", _base_scale, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func spawn_afterimage(tint: Color = Color(0.32, 0.88, 0.78, 0.55), duration: float = 0.24) -> void:
	if not is_inside_tree():
		return
	var host: Node = get_tree().current_scene
	if host == null:
		host = get_parent()
	if host == null:
		return

	var ghost_root: Node3D = Node3D.new()
	ghost_root.name = "DashAfterimage"
	host.add_child(ghost_root)

	var ghost_mat: StandardMaterial3D = StandardMaterial3D.new()
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.albedo_color = tint
	ghost_mat.emission_enabled = true
	ghost_mat.emission = Color(tint.r, tint.g, tint.b, 1.0)
	ghost_mat.emission_energy_multiplier = 1.25
	ghost_mat.no_depth_test = false
	ghost_mat.cull_mode = BaseMaterial3D.CULL_BACK

	_clone_meshes_to_ghost(self, ghost_root, ghost_mat)

	var tw: Tween = ghost_root.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(ghost_mat, "albedo_color:a", 0.0, maxf(0.05, duration)).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ghost_root.queue_free)


func _clone_meshes_to_ghost(node: Node, ghost_root: Node3D, ghost_mat: Material) -> void:
	if node is MeshInstance3D:
		var src: MeshInstance3D = node as MeshInstance3D
		if src.visible and src.mesh != null:
			var copy: MeshInstance3D = MeshInstance3D.new()
			copy.mesh = src.mesh
			copy.material_override = ghost_mat
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ghost_root.add_child(copy)
			copy.global_transform = src.global_transform
	for child: Node in node.get_children():
		_clone_meshes_to_ghost(child, ghost_root, ghost_mat)


func _apply_flash_uniforms(mix_val: float) -> void:
	for sm: ShaderMaterial in _cached_toon_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("flash_mix", mix_val)
			sm.set_shader_parameter("flash_color", _flash_color)


func _process(delta: float) -> void:
	if not _pivots_ready:
		return

	if _cadence_burst_timer > 0.0:
		_cadence_burst_timer = maxf(0.0, _cadence_burst_timer - delta)
	if _additive_kick > 0.0:
		_additive_kick = maxf(0.0, _additive_kick - delta * 6.5)

	# Smooth flash decay every frame
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		var ratio: float = _flash_timer / maxf(0.01, _flash_duration)
		_apply_flash_uniforms(ratio * _flash_peak)

	# Quaternion SLERP yaw turning (gimbal-lock free) + turn banking
	var target_q: Quaternion = Quaternion.from_euler(Vector3(0.0, _target_yaw, 0.0))
	var turn_t: float = 1.0 - exp(-turn_speed * delta)
	_facing_quat = _facing_quat.slerp(target_q, turn_t).normalized()
	var new_yaw: float = _facing_quat.get_euler().y
	var yaw_diff: float = wrapf(_target_yaw - new_yaw, -PI, PI)
	rotation.y = new_yaw
	var desired_bank: float = clampf(-yaw_diff * 0.24 * maxf(0.28, _speed_ratio), -0.26, 0.26)
	_turn_bank = lerpf(_turn_bank, desired_bank, 1.0 - exp(-12.0 * delta))

	# Look-at threat angle calculation (clamped to natural neck range)
	if _has_look_target and is_inside_tree():
		var to_t: Vector3 = _look_target_world - (global_position + Vector3(0.0, 1.35, 0.0))
		if to_t.length_squared() > 0.04:
			var world_yaw: float = atan2(to_t.x, to_t.z)
			var rel_yaw: float = clampf(wrapf(world_yaw - rotation.y, -PI, PI), -0.78, 0.78)
			var horiz: float = maxf(0.2, Vector2(to_t.x, to_t.z).length())
			var rel_pitch: float = clampf(-atan2(to_t.y, horiz), -0.32, 0.28)
			_head_look_yaw = lerpf(_head_look_yaw, rel_yaw, 1.0 - exp(-14.0 * delta))
			_head_look_pitch = lerpf(_head_look_pitch, rel_pitch, 1.0 - exp(-14.0 * delta))
	else:
		_head_look_yaw = lerpf(_head_look_yaw, 0.0, 1.0 - exp(-10.0 * delta))
		_head_look_pitch = lerpf(_head_look_pitch, 0.0, 1.0 - exp(-10.0 * delta))

	# Mixed-cadence stepped 24 FPS timeline
	_current_cadence_fps = get_effective_cadence_fps()
	var step_dt: float = 1.0 / maxf(4.0, _current_cadence_fps)
	_step_accum += delta
	if _step_accum < step_dt:
		return
	var consumed: float = minf(0.12, floorf(_step_accum / step_dt) * step_dt)
	_step_accum = fmod(_step_accum, step_dt)
	_update_procedural_pose(consumed)


func _step_wave(phase: float, steps: int = 4) -> float:
	# Quantizes a sine wave into snappy stepped blocking poses (contact/down/passing/up).
	var q: float = floorf((phase / TAU) * float(steps)) / float(steps) * TAU
	return sin(q)


func _update_procedural_pose(dt: float) -> void:
	_anim_time += dt
	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - dt)

	# Advance combat action state machine
	if _action_duration > 0.0 and _action_state != "idle":
		_action_elapsed += dt
		if _action_elapsed >= _action_duration:
			_action_state = "idle"
			_action_elapsed = 0.0
			_action_duration = 0.0

	var walk_w: float = clampf(_speed_ratio, 0.0, 1.0)
	if walk_w > 0.04:
		_walk_phase += dt * lerpf(6.8, 13.0, walk_w)
	else:
		_walk_phase = lerpf(_walk_phase, roundf(_walk_phase / PI) * PI, clampf(dt * 12.0, 0.0, 1.0))

	# Fatigue-amplified breath + stepped locomotion cycle (contact, down, passing, up)
	var breath_freq: float = 2.6 + _fatigue_level * 1.8
	var breath: float = sin(_anim_time * breath_freq) * (1.0 + _fatigue_level * 0.65)
	var swing: float = _step_wave(_walk_phase, 8) if walk_w > 0.1 else sin(_walk_phase)
	var bob: float = absf(swing) * walk_bob_height * walk_w

	# Contrapposto & combat readiness center-of-mass shift
	var stance_w: float = (1.0 if _combat_stance else 0.0) * (1.0 - walk_w * 0.65)
	var contrapposto_hip: float = 0.12 * stance_w + (0.06 if not _combat_stance and walk_w < 0.08 else 0.0)
	var contrapposto_roll: float = -0.045 * stance_w

	# Compute stepped upper-body combat keyframe offsets (anticipation -> moving hold -> explosive release)
	var act_pelvis_y: float = 0.0
	var act_pelvis_yaw: float = 0.0
	var act_torso_rot: Vector3 = Vector3.ZERO
	var act_larm_rot: Vector3 = Vector3.ZERO
	var act_rarm_rot: Vector3 = Vector3.ZERO
	var act_cape_flare: float = 0.0

	if _action_state != "idle" and _action_duration > 0.0:
		var u: float = clampf(_action_elapsed / _action_duration, 0.0, 1.0)
		var micro_tremor: float = sin(_anim_time * 48.0) * 0.035 # moving hold pressurized vibration
		match _action_state:
			"strike_1": # Prototype Strike: crisp snap-point anticipation -> forward punch
				if u < _action_hold_ratio:
					act_pelvis_y = -0.05
					act_pelvis_yaw = -0.22
					act_torso_rot = Vector3(0.08, -0.34, 0.04)
					act_rarm_rot = Vector3(0.55, 0.0, -0.35)
					act_larm_rot = Vector3(-0.35, 0.0, 0.28)
				elif u < 0.72:
					act_pelvis_y = 0.02
					act_pelvis_yaw = 0.28
					act_torso_rot = Vector3(0.22, 0.46, -0.06)
					act_rarm_rot = Vector3(-1.38, 0.0, -0.18)
					act_larm_rot = Vector3(0.45, 0.0, 0.34)
					act_cape_flare = 0.34
				else:
					act_torso_rot = Vector3(0.10, 0.16, 0.0)
					act_rarm_rot = Vector3(-0.65, 0.0, -0.12)
			"strike_2": # Train/Val Partition: wide cross-body calibration slash
				if u < _action_hold_ratio:
					act_pelvis_y = -0.07
					act_pelvis_yaw = 0.30
					act_torso_rot = Vector3(0.12, 0.48, -0.08)
					act_rarm_rot = Vector3(-0.85, 0.35, -0.82)
					act_larm_rot = Vector3(-0.65, 0.0, 0.45)
				elif u < 0.74:
					act_pelvis_y = 0.03
					act_pelvis_yaw = -0.36
					act_torso_rot = Vector3(0.24, -0.56, 0.10)
					act_rarm_rot = Vector3(-1.12, -0.45, 0.42)
					act_larm_rot = Vector3(0.55, 0.0, 0.48)
					act_cape_flare = 0.46
				else:
					act_torso_rot = Vector3(0.08, -0.22, 0.04)
					act_rarm_rot = Vector3(-0.48, -0.15, 0.15)
			"strike_3": # Gradient Bolt Finisher: deep crouch wind-up -> double-hand surge
				if u < _action_hold_ratio:
					act_pelvis_y = -0.12
					act_pelvis_yaw = -0.32
					act_torso_rot = Vector3(0.24 + micro_tremor, -0.42, 0.08)
					act_rarm_rot = Vector3(0.75, 0.0, -0.55)
					act_larm_rot = Vector3(0.55, 0.0, 0.48)
				elif u < 0.78:
					act_pelvis_y = 0.05
					act_pelvis_yaw = 0.36
					act_torso_rot = Vector3(-0.10, 0.52, -0.08)
					act_rarm_rot = Vector3(-1.55, 0.0, -0.10)
					act_larm_rot = Vector3(-1.25, 0.0, 0.16)
					act_cape_flare = 0.62
				else:
					act_torso_rot = Vector3(0.06, 0.18, 0.0)
					act_rarm_rot = Vector3(-0.72, 0.0, -0.12)
			"skill_cast", "heavy_hold": # Iconic Cortex Command moving hold -> release
				if u < _action_hold_ratio:
					act_pelvis_y = -0.10
					act_torso_rot = Vector3(0.18 + micro_tremor, -0.28 + micro_tremor, 0.06)
					act_rarm_rot = Vector3(-1.85 + micro_tremor, 0.0, -0.42)
					act_larm_rot = Vector3(-0.95, 0.0, 0.52)
					act_cape_flare = 0.28
				elif u < 0.76:
					act_pelvis_y = 0.04
					act_pelvis_yaw = 0.24
					act_torso_rot = Vector3(0.20, 0.38, -0.06)
					act_rarm_rot = Vector3(-1.42, 0.0, -0.12)
					act_larm_rot = Vector3(-1.18, 0.0, 0.35)
					act_cape_flare = 0.58
				else:
					act_torso_rot = Vector3(0.06, 0.12, 0.0)
					act_rarm_rot = Vector3(-0.62, 0.0, -0.18)
			"parry_counter": # Early Stop precision parry -> open teal counter flash
				if u < 0.28:
					act_pelvis_y = -0.09
					act_torso_rot = Vector3(0.16, -0.35, 0.08)
					act_larm_rot = Vector3(-1.28, 0.45, 0.55)
					act_rarm_rot = Vector3(-1.15, -0.35, -0.45)
				else:
					act_pelvis_y = 0.04
					act_torso_rot = Vector3(-0.14, 0.42, -0.08)
					act_larm_rot = Vector3(-0.45, 0.0, 0.95)
					act_rarm_rot = Vector3(-1.48, 0.0, -0.75)
					act_cape_flare = 0.65
			"flinch": # Heavy stagger override pose
				act_pelvis_y = -0.06
				act_torso_rot = Vector3(-0.28 + micro_tremor, 0.22, -0.14)
				act_larm_rot = Vector3(-0.55, 0.0, 0.62)
				act_rarm_rot = Vector3(-0.48, 0.0, -0.62)
				act_cape_flare = 0.38

	# Shield brace override (compatible with running sideways via upper-body mask)
	var brace_w: float = 1.0 if (_shield_bracing and _action_state == "idle") else 0.0
	if brace_w > 0.0:
		act_pelvis_y -= 0.07 * brace_w
		act_torso_rot += Vector3(0.16, -0.26, 0.05) * brace_w
		act_larm_rot += Vector3(-1.12, 0.35, 0.42) * brace_w
		act_rarm_rot += Vector3(-0.92, -0.25, -0.28) * brace_w

	# Additive overfit heat tremor & shot kick
	var overfit_jit: float = sin(_anim_time * 54.0) * 0.04 * _overfit_stress
	var dash_w: float = 1.0 if _is_dashing else 0.0

	# Pelvis: CoM drop on anticipation/brace/dash + stepped stride bounce + contrapposto
	pelvis.position = _pelvis_rest_pos + Vector3(
		0.0,
		breath * idle_breath_amp * (1.0 - walk_w * 0.5) + bob - dash_w * 0.11 + act_pelvis_y,
		0.0
	)
	pelvis.rotation = Vector3(
		dash_w * 0.22,
		swing * 0.09 * walk_w + contrapposto_hip + act_pelvis_yaw + overfit_jit,
		_turn_bank + contrapposto_roll
	)

	# Torso: line-of-action pitch/twist + upper-body masked combat action + additive kick
	torso.rotation = _torso_rest_rot + Vector3(
		breath * 0.028 + walk_w * 0.12 + dash_w * 0.36 + stance_w * 0.09 - _additive_kick * 0.06,
		-swing * 0.11 * walk_w - contrapposto_hip * 0.8 + overfit_jit,
		_turn_bank * 0.38 - contrapposto_roll * 0.7
	) + act_torso_rot

	# Head: look-at tracking + counter-stabilization during dash/stance
	head.rotation = _head_rest_rot + Vector3(
		-breath * 0.022 - dash_w * 0.22 + _head_look_pitch,
		swing * 0.05 * walk_w + _head_look_yaw * 0.85,
		-_turn_bank * 0.45
	)

	# Legs (lower body mask): stepped stride cycles or dynamic combat split stance
	var leg_stride: float = swing * leg_swing_rad * walk_w
	var stance_split: float = 0.20 * stance_w
	left_leg.rotation = _left_leg_rest_rot + Vector3(leg_stride - dash_w * 0.42 - stance_split, 0.0, 0.04 * stance_w)
	right_leg.rotation = _right_leg_rest_rot + Vector3(-leg_stride + dash_w * 0.50 + stance_split, 0.0, -0.04 * stance_w)

	# Arms (upper body mask): suppresses swing when executing a combat action or bracing
	var action_mask: float = 0.18 if (_action_state != "idle" or brace_w > 0.0) else 1.0
	var arm_stride: float = swing * arm_swing_rad * walk_w * action_mask
	var ready_arm_l: float = -0.34 * stance_w * action_mask
	var ready_arm_r: float = -0.24 * stance_w * action_mask
	left_arm.rotation = _left_arm_rest_rot + Vector3(
		-arm_stride - dash_w * 0.62 + ready_arm_l,
		0.0,
		0.07 + breath * 0.025 + dash_w * 0.22 + 0.12 * stance_w
	) + act_larm_rot
	right_arm.rotation = _right_arm_rest_rot + Vector3(
		arm_stride - dash_w * 0.62 + ready_arm_r,
		0.0,
		-0.07 - breath * 0.025 - dash_w * 0.22 - 0.12 * stance_w
	) + act_rarm_rot

	# Cape / coat tail: exaggerated follow-through & overlapping secondary action
	cape_coat.rotation = _cape_rest_rot + Vector3(
		-0.06 - walk_w * 0.20 - bob * 2.1 - dash_w * 0.58 - act_cape_flare,
		0.0,
		sin(_anim_time * 3.4) * 0.035 * (0.4 + walk_w) - _turn_bank * 0.78
	)

	_on_pose_update(dt, _anim_time)
