class_name CharacterVisual3D
extends Node3D

## Articulated 3D stylized character rig base for HINEL v1.10.
## Provides standard pivot hierarchy (pelvis -> torso -> head/arms/cape/accessories,
## pelvis -> legs), procedural idle/walk/dash/recoil animations, smooth yaw turning
## with turn banking, stepped-FPS pose quantization (e.g. 10 FPS for bosses),
## shader hit-flash, squash-and-stretch, and dash afterimage ghost trails.

var pelvis: Node3D = null
var torso: Node3D = null
var head: Node3D = null
var left_arm: Node3D = null
var right_arm: Node3D = null
var left_leg: Node3D = null
var right_leg: Node3D = null
var cape_coat: Node3D = null
var accessories: Node3D = null

@export var turn_speed: float = 12.0
@export var walk_bob_height: float = 0.055
@export var arm_swing_rad: float = 0.56
@export var leg_swing_rad: float = 0.68
@export var idle_breath_amp: float = 0.018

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
var _target_yaw: float = 0.0
var _anim_time: float = 0.0
var _walk_phase: float = 0.0
var _turn_bank: float = 0.0

var _attack_timer: float = 0.0
var _attack_duration: float = 0.24
var _attack_strength: float = 1.0

var _flash_timer: float = 0.0
var _flash_duration: float = 0.16
var _flash_color: Color = Color.WHITE
var _flash_peak: float = 0.85

var _stepped_fps: float = 0.0
var _step_accum: float = 0.0

var _squash_tween: Tween = null
var _cached_toon_mats: Array[ShaderMaterial] = []
var _mats_collected: bool = false


func _init() -> void:
	_ensure_pivots()


func _ready() -> void:
	_ensure_pivots()
	_base_scale = scale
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


## Optional virtual hook invoked whenever the pose updates (respects set_stepped_fps).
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
	_speed_ratio = clampf(speed_ratio, 0.0, 1.5)
	_is_dashing = is_dashing
	if move_dir_xz.length_squared() > 0.0009:
		_target_yaw = atan2(move_dir_xz.x, move_dir_xz.y)


func set_facing_yaw(yaw_rad: float, immediate: bool = false) -> void:
	_target_yaw = yaw_rad
	if immediate:
		rotation.y = yaw_rad


func trigger_attack_recoil() -> void:
	_attack_strength = 1.0
	_attack_timer = _attack_duration


func set_stepped_fps(fps: float) -> void:
	_stepped_fps = maxf(0.0, fps)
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
	_squash_tween.tween_property(self, "scale", _base_scale, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	ghost_mat.emission_energy_multiplier = 1.1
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

	# Smooth flash decay every frame
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		var ratio: float = _flash_timer / maxf(0.01, _flash_duration)
		_apply_flash_uniforms(ratio * _flash_peak)

	# Smooth yaw rotation & turn banking (parent moves smoothly at 60 FPS)
	var yaw_diff: float = wrapf(_target_yaw - rotation.y, -PI, PI)
	var turn_t: float = 1.0 - exp(-turn_speed * delta)
	rotation.y = lerp_angle(rotation.y, _target_yaw, turn_t)
	var desired_bank: float = clampf(-yaw_diff * 0.22 * maxf(0.25, _speed_ratio), -0.22, 0.22)
	_turn_bank = lerpf(_turn_bank, desired_bank, 1.0 - exp(-10.0 * delta))

	# Stepped FPS pose quantization (e.g. 10 FPS for Negative Frontal bosses)
	if _stepped_fps > 0.0:
		var step_dt: float = 1.0 / _stepped_fps
		_step_accum += delta
		if _step_accum < step_dt:
			return
		var consumed: float = floorf(_step_accum / step_dt) * step_dt
		_step_accum -= consumed
		_update_procedural_pose(consumed)
	else:
		_update_procedural_pose(delta)


func _update_procedural_pose(dt: float) -> void:
	_anim_time += dt
	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - dt)

	var walk_w: float = clampf(_speed_ratio, 0.0, 1.0)
	if walk_w > 0.04:
		_walk_phase += dt * lerpf(6.0, 12.2, walk_w)
	else:
		# Settle walk phase smoothly toward neutral
		_walk_phase = lerpf(_walk_phase, roundf(_walk_phase / PI) * PI, clampf(dt * 8.0, 0.0, 1.0))

	var breath: float = sin(_anim_time * 2.6)
	var swing: float = sin(_walk_phase)
	var bob: float = absf(swing) * walk_bob_height * walk_w

	# Attack recoil curve: sharp snap then elastic settle
	var atk_t: float = 0.0
	if _attack_timer > 0.0:
		var u: float = _attack_timer / maxf(0.01, _attack_duration)
		atk_t = sin(u * PI) * _attack_strength

	var dash_w: float = 1.0 if _is_dashing else 0.0

	# Pelvis: idle breath + walk bounce + subtle hip twist + turn banking
	pelvis.position = _pelvis_rest_pos + Vector3(0.0, breath * idle_breath_amp * (1.0 - walk_w * 0.5) + bob - dash_w * 0.08, 0.0)
	pelvis.rotation = Vector3(
		dash_w * 0.16,
		swing * 0.08 * walk_w + atk_t * 0.24,
		_turn_bank
	)

	# Torso: breathing pitch + walk lean + dash lean + attack twist
	torso.rotation = _torso_rest_rot + Vector3(
		breath * 0.025 + walk_w * 0.10 + dash_w * 0.30 + atk_t * 0.18,
		-swing * 0.10 * walk_w - atk_t * 0.42,
		_turn_bank * 0.35
	)

	# Head: subtle counter-stabilization during dash/walk + breathing nod
	head.rotation = _head_rest_rot + Vector3(
		-breath * 0.02 - dash_w * 0.20 - atk_t * 0.08,
		swing * 0.05 * walk_w + atk_t * 0.18,
		-_turn_bank * 0.45
	)

	# Legs: opposing walk stride or wide dash stride
	var leg_stride: float = swing * leg_swing_rad * walk_w
	left_leg.rotation = _left_leg_rest_rot + Vector3(leg_stride - dash_w * 0.35, 0.0, 0.0)
	right_leg.rotation = _right_leg_rest_rot + Vector3(-leg_stride + dash_w * 0.42, 0.0, 0.0)

	# Arms: counter-swinging walk + swept-back dash + punchy right-arm recoil
	var arm_stride: float = swing * arm_swing_rad * walk_w
	left_arm.rotation = _left_arm_rest_rot + Vector3(
		-arm_stride - dash_w * 0.52 + atk_t * 0.25,
		0.0,
		0.06 + breath * 0.025 + dash_w * 0.18
	)
	right_arm.rotation = _right_arm_rest_rot + Vector3(
		arm_stride - dash_w * 0.52 - atk_t * 1.15,
		0.0,
		-0.06 - breath * 0.025 - dash_w * 0.18
	)

	# Cape / coat tail: reactive trail flare on walk, dash, and attack
	cape_coat.rotation = _cape_rest_rot + Vector3(
		-0.05 - walk_w * 0.16 - bob * 1.8 - dash_w * 0.48 - atk_t * 0.22,
		0.0,
		sin(_anim_time * 3.1) * 0.03 * (0.4 + walk_w) - _turn_bank * 0.65
	)

	_on_pose_update(dt, _anim_time)
