class_name CompanionHinel0
extends Node3D

## HINEL-0 steampunk automaton companion (skinned PBR model).
## Smoothly follows Hinel Danka in exploration, syncs live Cortex status to its
## chest pressure gauge & eye lens, and fires accuracy-scaled Cortex bolts & shields in battle.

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
	sphere.radius = 1.15
	sphere.height = 2.0
	_shield_mesh.mesh = sphere
	_shield_mesh.position = Vector3(0.0, 0.95, 0.0)
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.25, 0.85, 0.72, 0.26)
	smat.emission_enabled = true
	smat.emission = Color(0.25, 0.85, 0.72)
	smat.emission_energy_multiplier = 1.3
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
	if changed and active and visual_slot != null:
		visual_slot.pop_squash(Vector3(1.12, 0.90, 1.12))
		visual_slot.flash_tint(Color(0.35, 0.95, 0.82), 0.16)


func fire_bolt_visual(target_world_pos: Vector3, is_seen: bool, strong_hit: bool) -> void:
	var dir_to: Vector3 = target_world_pos - global_position
	var flat_dir: Vector2 = Vector2(dir_to.x, dir_to.z)
	if flat_dir.length_squared() > 0.001:
		_last_facing = flat_dir.normalized()
	if visual_slot != null:
		visual_slot.set_move_state(0.0, _last_facing, false)
		visual_slot.trigger_attack_recoil()
		visual_slot.pop_squash(Vector3(1.22, 0.86, 1.22))
	if _rig != null:
		_rig.trigger_eye_squint(0.36)

	var bolt: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.22 if strong_hit else 0.13
	bolt.mesh = sphere
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var col: Color = Color(1.0, 0.82, 0.29) if is_seen else Color(0.25, 0.85, 0.72)
	if not strong_hit:
		col = Color(0.75, 0.35, 0.32)
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.6 if strong_hit else 1.2
	bolt.material_override = mat

	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	parent_node.add_child(bolt)
	bolt.global_position = global_position + Vector3(0.0, 0.92, 0.0)
	var tw: Tween = bolt.create_tween()
	tw.tween_property(bolt, "global_position", target_world_pos + Vector3(0.0, 1.1, 0.0), 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_callback(bolt.queue_free)


func _sync_cortex_status() -> void:
	if _rig == null or GameState == null:
		return
	var cortex: Dictionary = GameState.robot.get("cortex", {})
	var status: String = str(cortex.get("status", "untrained"))
	if status != _last_cortex_status:
		_last_cortex_status = status
		_rig.set_cortex_status(status)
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
		var t: float = 1.0 - exp(-6.5 * delta)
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
