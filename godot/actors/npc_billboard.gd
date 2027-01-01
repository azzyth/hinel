class_name NpcBillboard
extends Node3D

## Mounts stylized cel-shaded 3D character rigs via VisualRigSlot:
## - Bob the Slayer (when sprite_sheet_path contains "bob-the-slayer")
## - Articulated steampunk townsfolk (Marta, Exhausted Draftsman, citizens)
## Preserves all existing @export fields for Distrik Kuningan compatibility,
## plus a stylized cel-shaded + vertex-boil hovering Negative Frontal shadow entity.

@export var sprite_sheet_path: String = ""
@export var npc_style: String = ""
@export var coat_color: Color = Color(0.24, 0.2, 0.16)
@export var accent_color: Color = Color(0.85, 0.68, 0.25)
@export var has_negafront_shadow: bool = false
@export var idle_walk_anim: bool = false

const SHADOW_STEP_FPS: float = 10.0

var rig_slot: VisualRigSlot = null
var _shadow_node: Node3D = null
var _shadow_shards: Node3D = null
var _t: float = 0.0
var _shadow_step_accum: float = 0.0


func _ready() -> void:
	rig_slot = VisualRigSlot.new()
	rig_slot.name = "VisualRigSlot"
	add_child(rig_slot)

	if sprite_sheet_path.find("bob-the-slayer") != -1:
		var bob_rig: RigBobSlayer = RigBobSlayer.new()
		rig_slot.setup("bob_the_slayer", bob_rig, 0.0)
		rig_slot.set_facing_yaw(0.28, true)
	elif npc_style.to_lower() == "nora" or sprite_sheet_path.to_lower().find("nora") != -1:
		var nora_rig: RigNoraTides = RigNoraTides.new()
		rig_slot.setup("npc_nora_tides", nora_rig, 0.0)
		rig_slot.set_facing_yaw(-0.22, true)
	elif npc_style.to_lower() == "tala" or sprite_sheet_path.to_lower().find("tala") != -1:
		var tala_rig: RigTalaBough = RigTalaBough.new()
		rig_slot.setup("npc_tala_bough", tala_rig, 0.0)
		rig_slot.set_facing_yaw(-0.28, true)
	elif npc_style.to_lower() == "kaelen" or sprite_sheet_path.to_lower().find("kaelen") != -1:
		var kael_rig: RigKaelenWarden = RigKaelenWarden.new()
		rig_slot.setup("npc_kaelen_warden", kael_rig, 0.0)
		rig_slot.set_facing_yaw(-0.24, true)
	else:
		var role: String = _infer_townsfolk_role()
		var npc_rig: RigNpcTownsfolk = RigNpcTownsfolk.new()
		npc_rig.coat_color = coat_color
		npc_rig.accent_color = accent_color
		npc_rig.role_style = role
		var model_key: String = "npc_%s" % role
		rig_slot.setup(model_key, npc_rig, 0.0)
		if role == "draftsman":
			rig_slot.set_facing_yaw(-0.24, true)

	if has_negafront_shadow:
		_build_shadow_entity()


func _infer_townsfolk_role() -> String:
	if has_negafront_shadow:
		return "draftsman"
	if coat_color.r > coat_color.b + 0.12:
		return "marta"
	return "townsfolk"


func _build_shadow_entity() -> void:
	## Hovering stylized cel-shaded + vertex-boil Negative Frontal shadow wraith
	_shadow_node = Node3D.new()
	_shadow_node.name = "NegafrontShadow"
	_shadow_node.position = Vector3(0.62, 1.50, -0.45)
	add_child(_shadow_node)

	var shadow_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.18, 0.06, 0.28),
		Color(0.08, 0.03, 0.14),
		Color(0.84, 0.34, 0.98),
		0.018,
		0.018,
		null,
		Color(0.56, 0.16, 0.86),
		0.62
	)
	var eye_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.96, 0.72, 1.0),
		Color(0.55, 0.18, 0.85),
		Color(1.0, 0.85, 1.0),
		0.0,
		0.016,
		null,
		Color(0.88, 0.36, 1.0),
		2.8
	)

	# Faceted void wraith core torso (tapered prism/octahedral column)
	var core: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.26
	cyl.bottom_radius = 0.08
	cyl.height = 0.95
	cyl.radial_segments = 6
	cyl.rings = 1
	core.mesh = cyl
	core.material_override = shadow_mat
	_shadow_node.add_child(core)

	# Faceted hooded head leaning over the draftsman
	var head_m: MeshInstance3D = MeshInstance3D.new()
	head_m.mesh = ToonCharMaterials.make_faceted_head_mesh()
	head_m.position = Vector3(-0.04, 0.56, 0.08)
	head_m.rotation = Vector3(0.24, -0.25, 0.0)
	head_m.scale = Vector3(1.08, 1.15, 1.08)
	head_m.material_override = shadow_mat
	_shadow_node.add_child(head_m)

	# Twin glowing hollow violet eyes
	for ex: float in [-0.055, 0.055]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var eb: BoxMesh = BoxMesh.new()
		eb.size = Vector3(0.042, 0.022, 0.025)
		eye.mesh = eb
		eye.position = Vector3(-0.04 + ex, 0.56, 0.23)
		eye.material_override = eye_mat
		_shadow_node.add_child(eye)

	# Looming hunched shadow tendril arms reaching forward/down over the draftsman
	for sx: float in [-1.0, 1.0]:
		var arm: MeshInstance3D = MeshInstance3D.new()
		arm.mesh = ToonCharMaterials.make_hair_spike_mesh(0.58, 0.13, 0.10)
		arm.position = Vector3(sx * 0.22, 0.30, 0.06)
		arm.rotation = Vector3(2.25, sx * 0.35, -sx * 0.22)
		arm.material_override = shadow_mat
		_shadow_node.add_child(arm)

	# Orbiting splinter shards around the shadow entity
	_shadow_shards = Node3D.new()
	_shadow_node.add_child(_shadow_shards)
	for i: int in 3:
		var ang: float = float(i) * (TAU / 3.0)
		var shard: MeshInstance3D = MeshInstance3D.new()
		var sb: BoxMesh = BoxMesh.new()
		sb.size = Vector3(0.11, 0.11, 0.11)
		shard.mesh = sb
		shard.position = Vector3(cos(ang) * 0.52, -0.10 + float(i) * 0.16, sin(ang) * 0.52)
		shard.rotation = Vector3(0.6, ang, 0.4)
		shard.material_override = shadow_mat
		_shadow_shards.add_child(shard)


func _process(delta: float) -> void:
	if _shadow_node == null:
		return
	# 10 FPS stepped motion strictly on the hovering Negative Frontal shadow entity
	var step_dt: float = 1.0 / SHADOW_STEP_FPS
	_shadow_step_accum += delta
	if _shadow_step_accum < step_dt:
		return
	var consumed: float = floorf(_shadow_step_accum / step_dt) * step_dt
	_shadow_step_accum -= consumed
	_t += consumed
	_shadow_node.position.y = 1.50 + sin(_t * 2.4) * 0.15
	_shadow_node.rotation.y = -0.35 + sin(_t * 1.1) * 0.22
	if _shadow_shards != null:
		_shadow_shards.rotate_y(consumed * 1.6)
