class_name RigKaelenWarden
extends CharacterVisual3D

## Articulated stylized cel-shaded 3D rig for Warden Kaelen (~1.84m total height).
## Core Crew #7 — Former Senior Authority Warden of Benteng Besi (redemption arc ala Dhar):
## - Broad dark ash-iron trench coat with copper-bolted pauldrons & weathered crimson scarf
## - Cracked brass Authority watch badge on chest
## - Heavy leather boots & faceted stern head with swept silver-streaked charcoal hair

var _face_mat: ShaderMaterial = null
var _skin_col: Color = Color(0.84, 0.70, 0.58)
var _eye_col: Color = Color(0.46, 0.58, 0.72)
var _brow_col: Color = Color(0.20, 0.20, 0.24)


func set_portrait_expression(expression: String, mouth_open: float = 0.0, blink: bool = false) -> void:
	if _face_mat == null:
		return
	var tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(
		_eye_col, _eye_col, _skin_col, _brow_col, false, expression, mouth_open, blink
	)
	_face_mat.set_shader_parameter("albedo_tex", tex)


func _build_character_meshes() -> void:
	pelvis.position = Vector3(0.0, 0.90, 0.0)
	torso.position = Vector3(0.0, 0.06, 0.0)
	head.position = Vector3(0.0, 0.54, 0.0)
	left_arm.position = Vector3(0.26, 0.46, 0.0)
	right_arm.position = Vector3(-0.26, 0.46, 0.0)
	left_arm.rotation_degrees = Vector3(0.0, 0.0, 4.0)
	right_arm.rotation_degrees = Vector3(0.0, 0.0, -4.0)
	left_leg.position = Vector3(0.11, 0.0, 0.0)
	right_leg.position = Vector3(-0.11, 0.0, 0.0)
	cape_coat.position = Vector3(0.0, 0.05, -0.02)
	accessories.position = Vector3.ZERO

	var shadow_tint: Color = Color(0.12, 0.11, 0.18)
	var ice_rim: Color = Color(0.70, 0.84, 0.98)
	var ember_rim: Color = Color(0.98, 0.62, 0.40)

	var mat_iron: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.20, 0.21, 0.25), shadow_tint, ice_rim, 0.016)
	var mat_iron_dark: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.11, 0.11, 0.14), shadow_tint, ice_rim, 0.015)
	var mat_scarf: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.58, 0.16, 0.16), shadow_tint, ember_rim, 0.014)
	var mat_copper: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.68, 0.40, 0.22), shadow_tint, ember_rim, 0.012)
	var mat_brass: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.86, 0.68, 0.28), shadow_tint, ember_rim, 0.011)
	var mat_skin: ShaderMaterial = ToonCharMaterials.make_toon_material(_skin_col, shadow_tint, ice_rim, 0.012)
	var mat_hair: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.18, 0.19, 0.22), shadow_tint, ice_rim, 0.014)
	var mat_silver: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.68, 0.72, 0.76), shadow_tint, ice_rim, 0.012)
	var face_tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(_eye_col, _eye_col, _skin_col, _brow_col, false)
	_face_mat = ToonCharMaterials.make_toon_material(Color.WHITE, shadow_tint, ice_rim, 0.012, 0.0, face_tex)

	# Pelvis & heavy buckled belt
	pelvis.add_child(_box(Vector3(0.35, 0.17, 0.22), Vector3(0.0, 0.02, 0.0), mat_iron_dark))
	pelvis.add_child(_box(Vector3(0.37, 0.06, 0.24), Vector3(0.0, 0.06, 0.0), mat_copper))

	# Broad warden trench coat + crimson scarf + cracked brass badge
	torso.add_child(_box(Vector3(0.36, 0.47, 0.21), Vector3(0.0, 0.23, 0.0), mat_iron))
	torso.add_child(_box(Vector3(0.28, 0.45, 0.23), Vector3(0.0, 0.23, 0.01), mat_iron_dark))
	torso.add_child(_cyl(0.135, 0.16, 0.10, Vector3(0.0, 0.48, 0.0), mat_scarf, Vector3.ZERO, 8))
	torso.add_child(_box(Vector3(0.11, 0.22, 0.036), Vector3(-0.08, 0.36, 0.125), mat_scarf, Vector3(-6.0, 8.0, 12.0)))
	# Cracked brass watch badge
	torso.add_child(_cyl(0.044, 0.044, 0.02, Vector3(0.10, 0.34, 0.122), mat_brass, Vector3(90.0, 0.0, 0.0), 6))
	# Copper bolted pauldrons
	for sf: float in [-1.0, 1.0]:
		torso.add_child(_box(Vector3(0.16, 0.08, 0.24), Vector3(sf * 0.22, 0.46, 0.0), mat_copper, Vector3(0.0, 0.0, -sf * 16.0)))
		torso.add_child(_cyl(0.02, 0.02, 0.028, Vector3(sf * 0.25, 0.495, 0.05), mat_brass, Vector3(0.0, 0.0, -sf * 16.0), 6))

	# Coat skirt
	cape_coat.add_child(_box(Vector3(0.34, 0.62, 0.036), Vector3(0.0, -0.31, -0.12), mat_iron_dark, Vector3(8.0, 0.0, 0.0)))
	for sf: float in [-1.0, 1.0]:
		cape_coat.add_child(_box(Vector3(0.16, 0.58, 0.032), Vector3(sf * 0.165, -0.29, -0.06), mat_iron, Vector3(6.0, -sf * 28.0, sf * 8.0)))

	# Arms & heavy iron gauntlets
	for sf: float in [-1.0, 1.0]:
		var arm_root: Node3D = left_arm if sf > 0.0 else right_arm
		arm_root.add_child(_cyl(0.064, 0.058, 0.25, Vector3(0.0, -0.12, 0.0), mat_iron, Vector3.ZERO, 8))
		arm_root.add_child(_cyl(0.058, 0.054, 0.24, Vector3(0.0, -0.36, 0.01), mat_iron_dark, Vector3(-6.0, 0.0, 0.0), 8))
		arm_root.add_child(_box(Vector3(0.062, 0.058, 0.072), Vector3(0.0, -0.51, 0.025), mat_copper))

	# Legs & heavy iron boots grounded at y = 0
	for sf: float in [-1.0, 1.0]:
		var leg_root: Node3D = left_leg if sf > 0.0 else right_leg
		leg_root.add_child(_cyl(0.080, 0.068, 0.42, Vector3(0.0, -0.21, 0.0), mat_iron, Vector3.ZERO, 8))
		leg_root.add_child(_cyl(0.072, 0.064, 0.36, Vector3(0.0, -0.62, 0.0), mat_iron_dark, Vector3.ZERO, 8))
		leg_root.add_child(_box(Vector3(0.12, 0.10, 0.22), Vector3(0.0, -0.84, 0.05), mat_iron_dark))

	# Stern faceted head + silver-streaked swept charcoal hair
	head.add_child(_cyl(0.052, 0.058, 0.10, Vector3(0.0, 0.035, 0.0), mat_skin, Vector3.ZERO, 8))
	var head_mi: MeshInstance3D = MeshInstance3D.new()
	head_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	head_mi.position = Vector3(0.0, 0.18, 0.0)
	head_mi.scale = Vector3(1.02, 1.03, 1.02)
	head_mi.material_override = _face_mat
	head.add_child(head_mi)
	head.add_child(_cyl(0.126, 0.148, 0.145, Vector3(0.0, 0.262, -0.02), mat_hair, Vector3(-12.0, 0.0, 0.0), 8))
	head.add_child(_box(Vector3(0.25, 0.21, 0.14), Vector3(0.0, 0.18, -0.08), mat_hair, Vector3(6.0, 0.0, 0.0)))
	_add_spike(head, 0.14, 0.07, 0.046, Vector3(-0.04, 0.295, 0.108), Vector3(156.0, -18.0, 24.0), mat_silver)
	_add_spike(head, 0.15, 0.075, 0.048, Vector3(0.03, 0.30, 0.106), Vector3(158.0, 16.0, -26.0), mat_hair)
	_add_spike(head, 0.13, 0.06, 0.042, Vector3(0.09, 0.28, 0.088), Vector3(152.0, 32.0, -32.0), mat_hair)


func _add_spike(parent: Node3D, h: float, w: float, d: float, pos: Vector3, rot_deg: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = ToonCharMaterials.make_hair_spike_mesh(h, w, d)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)


static func _box(sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi


static func _cyl(tr: float, br: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 8) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = tr
	cm.bottom_radius = br
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi
