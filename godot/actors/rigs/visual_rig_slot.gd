class_name VisualRigSlot
extends Node3D

## Drop-in visual character container for HINEL v1.10.
## Checks for an external stylized .glb at `res://assets/models/<model_name>.glb`:
## if present, loads it and wraps every surface in stylized_toon_char.gdshader + outline;
## otherwise mounts the supplied procedural CharacterVisual3D fallback rig.
## Forwards movement, recoil, hit-flash, squash, stepped-FPS, and afterimage calls seamlessly.

var active_rig: CharacterVisual3D = null
var external_model: Node3D = null
var model_name: String = ""

var _vertex_boil: float = 0.0
var _stepped_fps: float = 0.0
var _step_accum: float = 0.0
var _ext_target_yaw: float = 0.0
var _ext_speed_ratio: float = 0.0
var _ext_is_dashing: bool = false
var _ext_time: float = 0.0
var _ext_base_scale: Vector3 = Vector3.ONE
var _ext_squash_tween: Tween = null
var _ext_flash_timer: float = 0.0
var _ext_flash_duration: float = 0.16
var _ext_flash_color: Color = Color.WHITE
var _ext_flash_peak: float = 0.85
var _ext_recoil_timer: float = 0.0
var _ext_mats: Array[ShaderMaterial] = []


func setup(p_model_name: String, fallback_rig: CharacterVisual3D, vertex_boil: float = 0.0) -> void:
	_clear_mounted()
	model_name = p_model_name
	_vertex_boil = vertex_boil

	var glb_path: String = "res://assets/models/%s.glb" % p_model_name
	if not p_model_name.is_empty() and ResourceLoader.exists(glb_path):
		var packed: PackedScene = load(glb_path) as PackedScene
		if packed != null:
			var inst: Node = packed.instantiate()
			if inst is Node3D:
				external_model = inst as Node3D
				ToonCharMaterials.apply_toon_recursive(external_model, vertex_boil)
				add_child(external_model)
				_ext_base_scale = external_model.scale
				_collect_external_mats(external_model)
				if fallback_rig != null and not fallback_rig.is_inside_tree():
					fallback_rig.free()
				return
			elif inst != null:
				inst.free()

	if fallback_rig != null:
		active_rig = fallback_rig
		if vertex_boil > 0.0 and not active_rig.is_node_ready():
			var boil_val: float = vertex_boil
			var target_rig: CharacterVisual3D = active_rig
			active_rig.ready.connect(func() -> void:
				if is_instance_valid(target_rig):
					_apply_vertex_boil_to_node(target_rig, boil_val)
			, CONNECT_ONE_SHOT)
		add_child(active_rig)
		if vertex_boil > 0.0 and active_rig.is_node_ready():
			_apply_vertex_boil_to_node(active_rig, vertex_boil)
		if _stepped_fps > 0.0:
			active_rig.set_stepped_fps(_stepped_fps)


func _clear_mounted() -> void:
	if active_rig != null and is_instance_valid(active_rig):
		active_rig.queue_free()
	active_rig = null
	if external_model != null and is_instance_valid(external_model):
		external_model.queue_free()
	external_model = null
	_ext_mats.clear()


func _apply_vertex_boil_to_node(node: Node, boil: float) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		_set_boil_on_mat(mi.material_override, boil)
		if mi.mesh != null:
			for s: int in mi.mesh.get_surface_count():
				_set_boil_on_mat(mi.get_surface_override_material(s), boil)
				_set_boil_on_mat(mi.mesh.surface_get_material(s), boil)
	for child: Node in node.get_children():
		_apply_vertex_boil_to_node(child, boil)


func _set_boil_on_mat(mat: Material, boil: float) -> void:
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat as ShaderMaterial
		sm.set_shader_parameter("vertex_boil", boil)
		if sm.next_pass is ShaderMaterial:
			(sm.next_pass as ShaderMaterial).set_shader_parameter("vertex_boil", boil)


func _collect_external_mats(node: Node) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		_try_add_ext_mat(mi.material_override)
		if mi.mesh != null:
			for s: int in mi.mesh.get_surface_count():
				_try_add_ext_mat(mi.get_surface_override_material(s))
				_try_add_ext_mat(mi.mesh.surface_get_material(s))
	for child: Node in node.get_children():
		_collect_external_mats(child)


func _try_add_ext_mat(mat: Material) -> void:
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat as ShaderMaterial
		if not _ext_mats.has(sm):
			_ext_mats.append(sm)
		if sm.next_pass is ShaderMaterial:
			var np: ShaderMaterial = sm.next_pass as ShaderMaterial
			if not _ext_mats.has(np):
				_ext_mats.append(np)


func set_move_state(speed_ratio: float, move_dir_xz: Vector2, is_dashing: bool = false) -> void:
	if active_rig != null:
		active_rig.set_move_state(speed_ratio, move_dir_xz, is_dashing)
		return
	_ext_speed_ratio = clampf(speed_ratio, 0.0, 1.5)
	_ext_is_dashing = is_dashing
	if move_dir_xz.length_squared() > 0.0009:
		_ext_target_yaw = atan2(move_dir_xz.x, move_dir_xz.y)


func set_facing_yaw(yaw_rad: float, immediate: bool = false) -> void:
	if active_rig != null:
		active_rig.set_facing_yaw(yaw_rad, immediate)
		return
	_ext_target_yaw = yaw_rad
	if immediate and external_model != null:
		external_model.rotation.y = yaw_rad


func trigger_attack_recoil() -> void:
	if active_rig != null:
		active_rig.trigger_attack_recoil()
		return
	_ext_recoil_timer = 0.22


func play_combat_action(action_id: String, duration: float = 0.32, hold_ratio: float = 0.32) -> void:
	if active_rig != null:
		active_rig.play_combat_action(action_id, duration, hold_ratio)
		return
	_ext_recoil_timer = maxf(0.18, duration)


func set_combat_stance(enabled: bool) -> void:
	if active_rig != null:
		active_rig.set_combat_stance(enabled)


func set_shield_brace(enabled: bool) -> void:
	if active_rig != null:
		active_rig.set_shield_brace(enabled)


func set_look_target(world_pos: Vector3) -> void:
	if active_rig != null:
		active_rig.set_look_target(world_pos)


func clear_look_target() -> void:
	if active_rig != null:
		active_rig.clear_look_target()


func set_overfit_stress(level: float) -> void:
	if active_rig != null:
		active_rig.set_overfit_stress(level)


func set_fatigue_level(level: float) -> void:
	if active_rig != null:
		active_rig.set_fatigue_level(level)


func set_cadence_burst(duration_sec: float = 0.22) -> void:
	if active_rig != null:
		active_rig.set_cadence_burst(duration_sec)


func get_effective_cadence_fps() -> float:
	if active_rig != null:
		return active_rig.get_effective_cadence_fps()
	return CharacterVisual3D.CADENCE_TWOS


func trigger_eye_dart(yaw_offset: float = 0.14) -> void:
	if active_rig != null and active_rig.has_method("trigger_eye_dart"):
		active_rig.call("trigger_eye_dart", yaw_offset)


func flash_tint(col: Color, duration: float = 0.16) -> void:
	if active_rig != null:
		active_rig.flash_tint(col, duration)
		return
	_ext_flash_color = col
	_ext_flash_duration = maxf(0.02, duration)
	_ext_flash_timer = _ext_flash_duration
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	var reduce: bool = (gs != null and bool(gs.get("reduce_flash")))
	_ext_flash_peak = 0.36 if reduce else 0.85
	_apply_ext_flash(_ext_flash_peak)


func pop_squash(stretch: Vector3 = Vector3(1.18, 0.84, 1.18)) -> void:
	if active_rig != null:
		active_rig.pop_squash(stretch)
		return
	if external_model == null:
		return
	if _ext_squash_tween != null and _ext_squash_tween.is_valid():
		_ext_squash_tween.kill()
	external_model.scale = _ext_base_scale * stretch
	_ext_squash_tween = create_tween()
	_ext_squash_tween.set_ignore_time_scale(true)
	_ext_squash_tween.tween_property(external_model, "scale", _ext_base_scale, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_stepped_fps(fps: float) -> void:
	_stepped_fps = maxf(0.0, fps)
	_step_accum = 0.0
	if active_rig != null:
		active_rig.set_stepped_fps(_stepped_fps)


func spawn_afterimage(tint: Color = Color(0.32, 0.88, 0.78, 0.55), duration: float = 0.24) -> void:
	if active_rig != null:
		active_rig.spawn_afterimage(tint, duration)
		return
	if external_model == null or not is_inside_tree():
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

	_clone_ext_meshes(external_model, ghost_root, ghost_mat)

	var tw: Tween = ghost_root.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(ghost_mat, "albedo_color:a", 0.0, maxf(0.05, duration)).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ghost_root.queue_free)


func _clone_ext_meshes(node: Node, ghost_root: Node3D, ghost_mat: Material) -> void:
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
		_clone_ext_meshes(child, ghost_root, ghost_mat)


func _apply_ext_flash(mix_val: float) -> void:
	for sm: ShaderMaterial in _ext_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("flash_mix", mix_val)
			sm.set_shader_parameter("flash_color", _ext_flash_color)


func _process(delta: float) -> void:
	if external_model == null:
		return

	if _ext_flash_timer > 0.0:
		_ext_flash_timer = maxf(0.0, _ext_flash_timer - delta)
		var ratio: float = _ext_flash_timer / maxf(0.01, _ext_flash_duration)
		_apply_ext_flash(ratio * _ext_flash_peak)

	external_model.rotation.y = lerp_angle(external_model.rotation.y, _ext_target_yaw, 1.0 - exp(-12.0 * delta))

	if _stepped_fps > 0.0:
		var step_dt: float = 1.0 / _stepped_fps
		_step_accum += delta
		if _step_accum < step_dt:
			return
		var consumed: float = floorf(_step_accum / step_dt) * step_dt
		_step_accum -= consumed
		_update_external_motion(consumed)
	else:
		_update_external_motion(delta)


func _update_external_motion(dt: float) -> void:
	_ext_time += dt
	if _ext_recoil_timer > 0.0:
		_ext_recoil_timer = maxf(0.0, _ext_recoil_timer - dt)

	var walk_w: float = clampf(_ext_speed_ratio, 0.0, 1.0)
	var bob: float = absf(sin(_ext_time * 9.5)) * 0.045 * walk_w
	var dash_lean: float = 0.24 if _ext_is_dashing else 0.0
	var recoil_pitch: float = sin((_ext_recoil_timer / 0.22) * PI) * 0.22 if _ext_recoil_timer > 0.0 else 0.0

	external_model.position.y = bob
	external_model.rotation.x = walk_w * 0.08 + dash_lean + recoil_pitch
