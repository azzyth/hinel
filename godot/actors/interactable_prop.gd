class_name InteractableProp
extends Area3D

## Diegetic proximity 3D trigger for NPCs, doors, ML Workbench, Save Notebook, and Boss Altars.
## Zero floor debug rings: when Hinel approaches, applies a soft Fresnel rim highlight
## to `highlight_target` and exposes a world-space anchor for the screen-space Floating Prompt Pill.

signal triggered(prop: InteractableProp)

const RIM_SHADER_PATH: String = "res://assets/shaders/prop_highlight_rim.gdshader"

@export var prop_id: String = ""
@export var label: String = "Inspect"
@export var action_kind: String = "dialogue" # dialogue | zone | workbench | shop | save | battle | codex
@export var target_id: String = ""
@export var spawn_tag: String = "default"
@export var condition: Dictionary = {}
@export var trigger_radius: float = 1.85

var highlight_target: Node3D = null
var prompt_anchor_offset: Vector3 = Vector3(0.0, 1.9, 0.0)
var use_explicit_anchor: bool = false
var explicit_anchor_pos: Vector3 = Vector3.ZERO

var _is_highlighted: bool = false
var _rim_mat: ShaderMaterial = null

static var _shared_rim_shader: Shader = null


func _ready() -> void:
	collision_layer = 1 << 3 # layer 4 = interactables
	collision_mask = 1 << 1  # layer 2 = player
	monitorable = true
	monitoring = true

	var col: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = trigger_radius
	col.shape = sphere
	add_child(col)

	if GameState:
		GameState.state_changed.connect(refresh_availability)
	refresh_availability()


func get_prompt_world_position() -> Vector3:
	if use_explicit_anchor:
		return explicit_anchor_pos
	if highlight_target != null and is_instance_valid(highlight_target):
		return highlight_target.global_position + prompt_anchor_offset
	return global_position + prompt_anchor_offset


func get_accent_color() -> Color:
	match action_kind:
		"workbench", "codex":
			return Color(0.247, 0.85, 0.72)
		"battle":
			return Color(0.76, 0.36, 0.98)
		"zone":
			return Color(1.0, 0.84, 0.42)
		_:
			return Color(0.98, 0.80, 0.32)


func set_highlighted(active: bool) -> void:
	if _is_highlighted == active:
		return
	_is_highlighted = active
	if highlight_target == null or not is_instance_valid(highlight_target):
		return
	if active:
		if _rim_mat == null:
			_rim_mat = _build_rim_material()
		_apply_overlay_recursive(highlight_target, _rim_mat)
	else:
		_apply_overlay_recursive(highlight_target, null)


func _build_rim_material() -> ShaderMaterial:
	if _shared_rim_shader == null:
		_shared_rim_shader = load(RIM_SHADER_PATH) as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _shared_rim_shader
	var col: Color = get_accent_color()
	mat.set_shader_parameter("rim_color", Vector3(col.r, col.g, col.b))
	mat.set_shader_parameter("rim_power", 2.5)
	mat.set_shader_parameter("rim_strength", 0.88)
	mat.set_shader_parameter("pulse_speed", 3.4)
	return mat


func _apply_overlay_recursive(node: Node, overlay_mat: Material) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if not (mi.mesh is QuadMesh):
			mi.material_overlay = overlay_mat
	for child: Node in node.get_children():
		_apply_overlay_recursive(child, overlay_mat)


func refresh_availability() -> void:
	var available: bool = true
	if not condition.is_empty() and GameState:
		if action_kind == "zone" and GameState.dev_mode_unlocked:
			available = true
		else:
			available = GameState.eval_condition(condition)
	visible = available
	set_deferred("monitoring", available)
	set_deferred("monitorable", available)
	if not available and _is_highlighted:
		set_highlighted(false)


func activate() -> void:
	if not visible:
		return
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	triggered.emit(self)
	if highlight_target is NpcBillboard:
		(highlight_target as NpcBillboard).play_gesture()
	match action_kind:
		"dialogue":
			DialogueRunner.start_dialogue(target_id)
		"zone":
			GameState.zone_requested.emit(target_id, spawn_tag)
		"workbench":
			GameState.workbench_requested.emit(target_id if not target_id.is_empty() else "training-sim")
		"shop":
			GameState.shop_requested.emit()
		"save":
			GameState.save_game()
		"battle":
			GameState.begin_battle(target_id)
		"codex":
			GameState.codex_requested.emit()
		"custom":
			pass
