class_name RigModelHinel0
extends RigModel

## HINEL-0 model. The Cortex status colours the eye and each unlocked part is its own mesh.

const COL_UNTRAINED: Color = Color(0.95, 0.82, 0.42)
const COL_UNDERFIT: Color = Color(0.40, 0.66, 1.0)
const COL_BALANCED: Color = Color(0.30, 0.95, 0.80)
const COL_OVERFIT: Color = Color(1.0, 0.30, 0.42)

var cortex_status: String = "untrained"

var _eye: MeshInstance3D = null
var _parts: Dictionary = {}
var _squint_left: float = 0.0


func _init() -> void:
	super("automaton")


func _build_character_meshes() -> void:
	super()
	if model == null:
		return
	for mesh: MeshInstance3D in _meshes(model):
		if mesh.name == "Eye":
			_eye = mesh
		elif mesh.name != "Body":
			_parts[str(mesh.name)] = mesh
			mesh.visible = false
	set_cortex_status(cortex_status)


static func cortex_color(status: String) -> Color:
	match status.to_lower():
		"underfit":
			return COL_UNDERFIT
		"overfit":
			return COL_OVERFIT
		"balanced":
			return COL_BALANCED
	return COL_UNTRAINED


func _tint_eye(color: Color, boost: float) -> void:
	if _eye == null:
		return
	var mat: ShaderMaterial = _eye.material_override as ShaderMaterial
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("emission_boost", boost)


func set_cortex_status(status: String) -> void:
	cortex_status = status.to_lower()
	_tint_eye(cortex_color(cortex_status), 2.4 if cortex_status == "overfit" else 1.8)


func set_portrait_expression(expression: String, talk_open: float = 0.0, blink: bool = false) -> void:
	super(expression, talk_open, blink)
	var colors: Dictionary = {"smile": COL_BALANCED, "sad": COL_UNDERFIT, "worried": COL_UNTRAINED,
		"determined": COL_BALANCED, "surprised": Color(0.75, 1.0, 0.95)}
	_tint_eye(colors.get(expression.to_lower(), cortex_color(cortex_status)), 1.6 + talk_open * 1.2)
	if _eye != null:
		var open: float = {"sad": 0.55, "worried": 0.8, "determined": 0.6, "surprised": 1.15}.get(expression.to_lower(), 1.0)
		_squash_eye(0.12 if blink else open)


func _squash_eye(open: float) -> void:
	if _eye == null or skeleton == null:
		return
	# the eye mesh is rigid on the head bone, so scale it about the socket centre
	_eye.scale = Vector3(1.0, open, 1.0)
	_eye.position = Vector3(0.0, 1.09 * (1.0 - open), 0.0)


func _set_part(part: String, unlocked: bool) -> void:
	if _parts.has(part):
		(_parts[part] as MeshInstance3D).visible = unlocked


func is_part_visible(part: String) -> bool:
	return _parts.has(part) and (_parts[part] as MeshInstance3D).visible


func set_filter_ring_unlocked(unlocked: bool) -> void:
	_set_part("FilterRing", unlocked)


func set_voting_crystals_unlocked(unlocked: bool) -> void:
	_set_part("VotingCrystals", unlocked)


func set_momentum_gyro_unlocked(unlocked: bool) -> void:
	_set_part("MomentumGyro", unlocked)


func set_backprop_halo_unlocked(unlocked: bool) -> void:
	_set_part("BackpropHalo", unlocked)


func trigger_eye_squint(duration: float = 0.36) -> void:
	_squint_left = duration


func _on_pose_update(delta: float, time_sec: float) -> void:
	super(delta, time_sec)
	_squint_left = maxf(0.0, _squint_left - delta)
	_squash_eye(0.12 if _blink_left > 0.0 else (0.4 if _squint_left > 0.0 else 1.0))
