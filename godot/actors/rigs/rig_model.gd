class_name RigModel
extends CharacterVisual3D

## Skinned 3D character built by tools/characters3d (A-pose bind, PBR atlas, blendshapes).
## Drives Skeleton3D from the locked 24 FPS mixed-cadence pivot poses with:
## - Knee/elbow bends + joint corrective shapes (JCM)
## - TwoBoneIK3D foot locking while standing/bracing, crisp FK stride when moving
## - SpringBoneSimulator3D hair, coat tails & scarf secondary motion
## - Expressive 3D face acting: eye darts/saccades, tension blink cadence, brow-cheek coupling,
##   and on-twos viseme lip-sync quantization.

const MODEL_DIR: String = "res://assets/characters3d/"
const PBR_SHADER: String = "res://assets/shaders/char_pbr.gdshader"
const HAIR_SHADER: String = "res://assets/shaders/char_hair.gdshader"
const OUTLINE_SHADER: String = "res://assets/shaders/char_outline.gdshader"
const ARM_RELAX: float = 0.55 # brings the A-pose arms down to a natural hang
const GESTURE_TIME: float = 1.6
const EXPRESSIONS: Dictionary = {
	"neutral": {},
	"smile": {"mouthSmile": 1.0, "browUp": 0.35},
	"sad": {"mouthFrown": 0.9, "browSad": 1.0, "eyeBlink": 0.25},
	"worried": {"browSad": 0.8, "mouthFrown": 0.45, "eyeWide": 0.5},
	"determined": {"browDown": 1.0, "mouthFrown": 0.25},
	"surprised": {"eyeWide": 1.0, "browUp": 1.0, "jawOpen": 0.55},
}

static var _manifest: Dictionary = {}

var character_id: String = ""
var model: Node3D = null
var skeleton: Skeleton3D = null
var body_mesh: MeshInstance3D = null
var leg_ik: TwoBoneIK3D = null
var springs: SpringBoneSimulator3D = null

var _bones: Dictionary = {}
var _rest_basis: Dictionary = {}
var _rest_q: Dictionary = {}
var _floating: bool = false
var _blink_wait: float = 2.0
var _blink_left: float = 0.0
var _gesture_left: float = 0.0
var _expression: String = "neutral"
var _mouth: float = 0.0
var _saccade_yaw: float = 0.0
var _saccade_wait: float = 1.4
var _last_position: Vector3 = Vector3.INF


func _init(p_character_id: String = "") -> void:
	super()
	character_id = p_character_id
	_floating = character_id == "npc-sera"


static func model_path(id: String) -> String:
	return "%s%s.glb" % [MODEL_DIR, id]


static func has_model(id: String) -> bool:
	return ResourceLoader.exists(model_path(id))


static func manifest() -> Dictionary:
	if _manifest.is_empty():
		var file: FileAccess = FileAccess.open(MODEL_DIR + "manifest.json", FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				_manifest = parsed
	return _manifest


func _build_character_meshes() -> void:
	if model != null or not has_model(character_id):
		return
	model = (load(model_path(character_id)) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	skeleton = _find_skeleton(model)
	if skeleton == null:
		return
	for i: int in skeleton.get_bone_count():
		_bones[skeleton.get_bone_name(i)] = i
		_rest_basis[i] = skeleton.get_bone_global_rest(i).basis.orthonormalized()
		_rest_q[i] = skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	for mesh: MeshInstance3D in _meshes(model):
		mesh.material_override = _make_material(mesh.name)
		if mesh.name == "Body":
			body_mesh = mesh
	if _bones.has("hips"):
		pelvis.position = skeleton.get_bone_global_rest(_bones["hips"]).origin
	_build_leg_ik()
	_build_springs()
	_blink_wait = 1.0 + fmod(float(absi(hash(character_id))) * 0.001, 2.5)
	_saccade_wait = 0.8 + fmod(float(absi(hash(character_id))) * 0.002, 1.8)
	_anim_time = fmod(float(absi(hash(character_id))) * 0.01, 2.0)
	apply_pose()


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child: Node in node.get_children():
		var found: Skeleton3D = _find_skeleton(child)
		if found != null:
			return found
	return null


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		out.append_array(_meshes(child))
	return out


func _make_material(mesh_name: String) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	if mesh_name == "HairCards":
		mat.shader = load(HAIR_SHADER) as Shader
		mat.set_shader_parameter("strands", load(MODEL_DIR + "hair_strands.png"))
		var hair: String = str((manifest().get(character_id, {}) as Dictionary).get("hair", "#6b3a22"))
		mat.set_shader_parameter("tint", Color(hair))
		return mat
	mat.shader = load(PBR_SHADER) as Shader
	for slot: String in ["albedo", "normal", "orm", "mask"]:
		var path: String = "%s%s_%s.png" % [MODEL_DIR, character_id, slot]
		if ResourceLoader.exists(path):
			mat.set_shader_parameter("%s_tex" % slot, load(path))
	var outline: ShaderMaterial = ShaderMaterial.new()
	outline.shader = load(OUTLINE_SHADER) as Shader
	outline.set_shader_parameter("outline_width", 0.0045)
	mat.next_pass = outline
	return mat


func _build_leg_ik() -> void:
	if not (_bones.has("thigh_l") and _bones.has("foot_l")):
		return
	leg_ik = TwoBoneIK3D.new()
	leg_ik.name = "LegIK"
	var targets: Array[Node3D] = []
	var poles: Array[Node3D] = []
	for side: String in ["l", "r"]:
		var target: Node3D = Node3D.new()
		target.name = "FootTarget_" + side
		target.position = skeleton.get_bone_global_rest(_bones["foot_" + side]).origin
		add_child(target)
		targets.append(target)
		var pole: Node3D = Node3D.new()
		pole.name = "KneePole_" + side
		pole.position = skeleton.get_bone_global_rest(_bones["shin_" + side]).origin + Vector3(0.0, 0.0, 0.6)
		add_child(pole)
		poles.append(pole)
	skeleton.add_child(leg_ik)
	leg_ik.setting_count = 2
	var up_prefix: String = _relative_prefix_to_self(leg_ik)
	for i: int in 2:
		var side: String = "l" if i == 0 else "r"
		leg_ik.set_root_bone_name(i, "thigh_" + side)
		leg_ik.set_middle_bone_name(i, "shin_" + side)
		leg_ik.set_end_bone_name(i, "foot_" + side)
		leg_ik.set_target_node(i, leg_ik.get_path_to(targets[i]) if leg_ik.is_inside_tree() else NodePath(up_prefix + "FootTarget_" + side))
		leg_ik.set_pole_node(i, leg_ik.get_path_to(poles[i]) if leg_ik.is_inside_tree() else NodePath(up_prefix + "KneePole_" + side))


func _relative_prefix_to_self(descendant: Node) -> String:
	var hops: int = 0
	var cur: Node = descendant
	while cur != null and cur != self and hops < 16:
		cur = cur.get_parent()
		hops += 1
	return "../".repeat(maxi(1, hops))


func _build_springs() -> void:
	var chains: Array[PackedStringArray] = []
	for bone: String in _bones:
		if not bone.ends_with("_1"):
			continue
		var prefix: String = bone.trim_suffix("_1")
		var last: int = 1
		while _bones.has("%s_%d" % [prefix, last + 1]):
			last += 1
		chains.append(PackedStringArray([bone, "%s_%d" % [prefix, last]]))
	if chains.is_empty():
		return
	springs = SpringBoneSimulator3D.new()
	springs.name = "SpringBones"
	skeleton.add_child(springs)
	springs.setting_count = chains.size()
	for i: int in chains.size():
		var head_gear: bool = chains[i][0].begins_with("antenna")
		springs.set_root_bone_name(i, chains[i][0])
		springs.set_end_bone_name(i, chains[i][1])
		springs.set_extend_end_bone(i, true)
		springs.set_end_bone_length(i, 0.07)
		springs.set_stiffness(i, 1.35 if head_gear else 2.4)
		springs.set_drag(i, 0.58)
		springs.set_gravity(i, 0.0)


# ---------------------------------------------------------------- posing
func _rotate_bone(bone: String, rotation_in_model: Basis) -> void:
	var idx: int = _bones.get(bone, -1)
	if idx < 0:
		return
	var rest: Basis = _rest_basis[idx]
	var local: Basis = rest.inverse() * rotation_in_model * rest
	skeleton.set_bone_pose_rotation(idx, (_rest_q[idx] as Quaternion) * local.get_rotation_quaternion())


func _euler(x: float, y: float = 0.0, z: float = 0.0) -> Basis:
	return Basis.from_euler(Vector3(x, y, z))


func _set_shape(shape: String, value: float) -> void:
	if body_mesh == null:
		return
	var idx: int = body_mesh.find_blend_shape_by_name(shape)
	if idx >= 0:
		body_mesh.set_blend_shape_value(idx, clampf(value, 0.0, 1.0))


func trigger_eye_dart(yaw_offset: float = 0.14) -> void:
	_saccade_yaw = clampf(yaw_offset, -0.22, 0.22)
	_saccade_wait = 0.45


## Copies the stepped 24fps pivots (plus combat elbows/knees & face acting) onto the skeleton.
func apply_pose() -> void:
	if skeleton == null:
		return
	var walk: float = clampf(_speed_ratio, 0.0, 1.0)
	var swing: float = cos(_walk_phase)
	var breath: float = sin(_anim_time * 2.6)
	var atk: float = sin(_attack_timer / maxf(0.01, _attack_duration) * PI) if _attack_timer > 0.0 else 0.0

	var hips: int = _bones.get("hips", -1)
	if hips >= 0:
		var parent: int = skeleton.get_bone_parent(hips)
		var offset: Vector3 = pelvis.position - _pelvis_rest_pos
		if parent >= 0:
			offset = (_rest_basis[parent] as Basis).inverse() * offset
		skeleton.set_bone_pose_position(hips, skeleton.get_bone_rest(hips).origin + offset)
		_rotate_bone("hips", Basis.from_euler(pelvis.rotation))

	var half_torso: Basis = Basis.from_euler(torso.rotation * 0.5)
	_rotate_bone("spine", half_torso)
	_rotate_bone("chest", half_torso)
	var head_rot: Vector3 = head.rotation + Vector3(0.0, _saccade_yaw, 0.0)
	_rotate_bone("neck", Basis.from_euler(head_rot * 0.42))
	_rotate_bone("head", Basis.from_euler(head_rot * 0.58))

	var relax: float = ARM_RELAX if character_id != "automaton" else 0.0
	var wave: float = 0.0
	if _gesture_left > 0.0:
		wave = clampf(minf(_gesture_left, GESTURE_TIME - _gesture_left) * 4.0, 0.0, 1.0)

	var bracing: bool = _shield_bracing and _action_state == "idle"
	for side: String in ["l", "r"]:
		var left: bool = side == "l"
		var arm: Node3D = left_arm if left else right_arm
		var down: float = -relax if left else relax
		var raise: float = 0.0 if left else wave
		var action_open: float = 0.45 if (_action_state != "idle" or bracing) else 0.0
		var arm_basis: Basis = Basis.from_euler(arm.rotation) * _euler(0.0, 0.0, down * (1.0 - maxf(raise * 0.35, action_open)))
		arm_basis = _euler(-raise * 0.75) * arm_basis
		var elbow: float = 0.18 + walk * (0.38 + 0.28 * maxf(0.0, -swing if left else swing)) + raise * 1.35
		if _combat_stance:
			elbow += 0.32
		if bracing:
			elbow += 0.95 if left else 0.72
		if _action_state != "idle":
			if not left:
				elbow += atk * 0.95
			elif _action_state == "strike_3" or _action_state == "skill_cast" or _action_state == "parry_counter":
				elbow += atk * 0.85
		_rotate_bone("upper_arm_" + side, arm_basis)
		_rotate_bone("forearm_" + side, _euler(-minf(1.95, elbow)))
		var twist: float = raise * sin(_anim_time * 10.0) * 0.5
		if _action_state == "strike_2" and not left:
			twist += 0.55
		_rotate_bone("forearm_twist_" + side, _euler(0.0, twist * 0.5))
		_rotate_bone("hand_" + side, _euler(0.0, twist, 0.0))
		_set_shape("jcm_elbow_" + side, minf(1.0, elbow / 1.5))

		var leg: Node3D = left_leg if left else right_leg
		var stance_knee: float = 0.24 if (_combat_stance and walk < 0.15) else 0.0
		var knee: float = maxf(0.0, -swing if left else swing) * 1.18 * walk + stance_knee + (0.28 if bracing else 0.0)
		_rotate_bone("thigh_" + side, Basis.from_euler(leg.rotation))
		_rotate_bone("shin_" + side, _euler(minf(1.5, knee)))
		_rotate_bone("foot_" + side, _euler(-(leg.rotation.x + knee) * 0.55))
		_set_shape("jcm_knee_" + side, minf(1.0, knee / 1.3))

	# Foot locking via TwoBoneIK3D while idle/braced; FK stride takes over cleanly during movement/dash.
	if leg_ik != null:
		leg_ik.influence = 1.0 - clampf(walk * 5.0 + (1.0 if _is_dashing else 0.0), 0.0, 1.0)
	_apply_face(breath)


func _apply_face(_breath: float) -> void:
	var expr_key: String = _expression
	if _combat_stance and expr_key == "neutral":
		if _action_state == "flinch" or _overfit_stress >= 0.6:
			expr_key = "worried"
		elif _action_state != "idle" or _shield_bracing:
			expr_key = "determined"
	var weights: Dictionary = (EXPRESSIONS.get(expr_key, {}) as Dictionary).duplicate()

	# Brow-cheek coupling during intense holds, skills, and overfit strain
	if _action_state == "heavy_hold" or _action_state == "skill_cast" or _action_state == "strike_3":
		weights["browDown"] = maxf(float(weights.get("browDown", 0.0)), 0.95)
		weights["mouthFrown"] = maxf(float(weights.get("mouthFrown", 0.0)), 0.40)
	elif _action_state == "parry_counter":
		weights["eyeWide"] = maxf(float(weights.get("eyeWide", 0.0)), 0.55)
		weights["browDown"] = maxf(float(weights.get("browDown", 0.0)), 0.85)

	if _mouth > 0.0:
		# Quantize viseme jaw opening on stepped levels (0.0, 0.35, 0.72)
		var q_mouth: float = roundf(_mouth * 3.0) / 3.0
		weights["jawOpen"] = maxf(float(weights.get("jawOpen", 0.0)), q_mouth)
	if _blink_left > 0.0:
		weights["eyeBlink"] = 1.0
		weights["eyeWide"] = 0.0
	for shape: String in ["eyeBlink", "eyeWide", "browUp", "browDown", "browSad", "mouthSmile", "mouthFrown", "jawOpen"]:
		_set_shape(shape, float(weights.get(shape, 0.0)))


func set_portrait_expression(expression: String, mouth_open: float = 0.0, blink: bool = false) -> void:
	_expression = expression.to_lower()
	_mouth = mouth_open
	_blink_left = 0.1 if blink else 0.0
	apply_pose()


func play_gesture() -> void:
	_gesture_left = GESTURE_TIME


func _on_pose_update(delta: float, _time_sec: float) -> void:
	# Tension-reactive blink cadence (shorter intervals during combat or overfit stress)
	_blink_wait -= delta
	_blink_left = maxf(0.0, _blink_left - delta)
	if _blink_wait <= 0.0:
		_blink_left = 0.12
		var base_cd: float = 1.35 if (_combat_stance or _overfit_stress > 0.3) else 2.4
		_blink_wait = base_cd + fmod(_anim_time * 0.73, 1.8)

	# Natural eye darts / saccades scanning arena threats
	_saccade_wait -= delta
	if _saccade_wait <= 0.0:
		if _combat_stance:
			_saccade_yaw = (0.14 if fmod(_anim_time * 3.7, 2.0) > 1.0 else -0.14) if _action_state == "idle" else 0.0
			_saccade_wait = 0.85 + fmod(_anim_time * 0.41, 0.9)
		else:
			_saccade_yaw = 0.0
			_saccade_wait = 2.0

	if _gesture_left > 0.0:
		_gesture_left = maxf(0.0, _gesture_left - delta)
		# On-twos stepped phoneme mouth cycle
		_mouth = maxf(0.0, sin(_anim_time * 16.0)) * 0.68 if _gesture_left > 0.0 else 0.0
	apply_pose()
	if model != null and _floating:
		model.position.y = 0.16 + sin(_anim_time * 2.0) * 0.07


func _process(delta: float) -> void:
	super(delta)
	# a zone change teleports the actor: let the spring chains start again from rest
	if springs != null and is_inside_tree():
		if _last_position != Vector3.INF and _last_position.distance_to(global_position) > 2.0:
			springs.reset()
		_last_position = global_position


func spawn_afterimage(tint: Color = Color(0.32, 0.88, 0.78, 0.55), duration: float = 0.24) -> void:
	if not is_inside_tree() or model == null:
		return
	var host: Node = get_tree().current_scene
	if host == null:
		host = get_parent()
	var ghost: Node3D = model.duplicate() as Node3D
	ghost.name = "DashAfterimage"
	var ghost_skeleton: Skeleton3D = _find_skeleton(ghost)
	if ghost_skeleton != null:
		for child: Node in ghost_skeleton.get_children():
			if child is SkeletonModifier3D:
				child.free()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = Color(tint.r, tint.g, tint.b, 1.0)
	mat.emission_energy_multiplier = 1.2
	for mesh: MeshInstance3D in _meshes(ghost):
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(ghost)
	ghost.global_transform = model.global_transform
	var tween: Tween = ghost.create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(mat, "albedo_color:a", 0.0, maxf(0.05, duration)).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ghost.queue_free)
