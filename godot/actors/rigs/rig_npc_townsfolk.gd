class_name RigNpcTownsfolk
extends CharacterVisual3D

## Reusable articulated cel-shaded steampunk NPC rig for Distrik Kuningan citizens.
## Supports stylized archetypes (ZERO smooth spheres — planar faceted anime heads!):
## - "marta": Brass Stall merchant with riveted brass apron, warm kerchief/hat, pouch, lively posture
## - "draftsman": Exhausted Draftsman with slumped burnout posture, leather drafting satchel & blueprint scroll
## - "townsfolk": Generic steampunk citizen with tailored coat & brimmed cap

var coat_color: Color = Color(0.24, 0.20, 0.16)
var accent_color: Color = Color(0.85, 0.68, 0.25)
var role_style: String = "townsfolk"

var _satchel_pivot: Node3D = null
var _face_mat: ShaderMaterial = null
var _eye_col_cached: Color = Color(0.28, 0.38, 0.34)
var _skin_col_cached: Color = Color(0.84, 0.73, 0.62)
var _brow_col_cached: Color = Color(0.18, 0.16, 0.20)


func set_portrait_expression(expression: String, mouth_open: float = 0.0, blink: bool = false) -> void:
	if _face_mat == null:
		return
	var tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(
		_eye_col_cached,
		_eye_col_cached,
		_skin_col_cached,
		_brow_col_cached,
		false,
		expression,
		mouth_open,
		blink
	)
	_face_mat.set_shader_parameter("albedo_tex", tex)


func _build_character_meshes() -> void:
	var is_draftsman: bool = (role_style == "draftsman")
	var is_marta: bool = (role_style == "marta")

	# Articulated proportions tuned per archetype
	if is_draftsman:
		pelvis.position = Vector3(0.0, 0.885, 0.0)
		torso.position = Vector3(0.0, 0.05, 0.0)
		torso.rotation = Vector3(0.24, 0.0, 0.0) # heavy exhausted slump
		head.position = Vector3(0.0, 0.52, 0.04)
		head.rotation = Vector3(0.22, 0.0, 0.04) # weary downward droop
		left_arm.position = Vector3(0.215, 0.44, 0.03)
		right_arm.position = Vector3(-0.215, 0.44, 0.03)
		left_arm.rotation = Vector3(-0.16, 0.0, 0.06)
		right_arm.rotation = Vector3(-0.18, 0.0, -0.06)
		idle_breath_amp = 0.022
	elif is_marta:
		pelvis.position = Vector3(0.0, 0.885, 0.0)
		torso.position = Vector3(0.0, 0.05, 0.0)
		torso.rotation = Vector3(0.02, 0.0, 0.0)
		head.position = Vector3(0.0, 0.53, 0.0)
		left_arm.position = Vector3(0.215, 0.44, 0.0)
		right_arm.position = Vector3(-0.215, 0.44, 0.0)
		left_arm.rotation = Vector3(-0.22, 0.0, 0.10)
		right_arm.rotation = Vector3(-0.26, 0.0, -0.10)
		idle_breath_amp = 0.016
	else:
		pelvis.position = Vector3(0.0, 0.90, 0.0)
		torso.position = Vector3(0.0, 0.05, 0.0)
		head.position = Vector3(0.0, 0.54, 0.0)
		left_arm.position = Vector3(0.215, 0.44, 0.0)
		right_arm.position = Vector3(-0.215, 0.44, 0.0)

	var shadow_col: Color = Color(0.169, 0.118, 0.200)
	var rim_col: Color = Color(0.95, 0.85, 0.65) if not is_draftsman else Color(0.76, 0.68, 0.92)
	var mat_coat: ShaderMaterial = ToonCharMaterials.make_toon_material(coat_color, shadow_col, rim_col, 0.015)
	var mat_coat_dark: ShaderMaterial = ToonCharMaterials.make_toon_material(coat_color.darkened(0.26), shadow_col, rim_col, 0.015)
	var mat_accent: ShaderMaterial = ToonCharMaterials.make_toon_material(accent_color, shadow_col, Color(1.0, 0.92, 0.68), 0.014)
	var mat_leather: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.26, 0.16, 0.11), shadow_col, rim_col, 0.014)
	var mat_shirt: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.84, 0.78, 0.68), shadow_col, rim_col, 0.013)
	var mat_pants: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.17, 0.15, 0.18), shadow_col, rim_col, 0.014)
	var skin_col: Color = Color(0.88, 0.76, 0.64) if is_marta else (Color(0.78, 0.71, 0.66) if is_draftsman else Color(0.84, 0.73, 0.62))
	var mat_skin: ShaderMaterial = ToonCharMaterials.make_toon_material(skin_col, shadow_col, rim_col, 0.012)

	# --- PELVIS & LEGS ---
	_add_box(pelvis, Vector3(0.0, 0.02, 0.0), Vector3(0.32, 0.18, 0.22), mat_coat_dark)
	_add_box(pelvis, Vector3(0.0, 0.07, 0.0), Vector3(0.35, 0.065, 0.24), mat_leather)
	_add_box(pelvis, Vector3(0.0, 0.07, 0.125), Vector3(0.08, 0.065, 0.025), mat_accent)

	for side_i: int in 2:
		var leg_root: Node3D = left_leg if side_i == 0 else right_leg
		_add_taper_cyl(leg_root, Vector3(0.0, -0.22, 0.0), 0.085, 0.072, 0.44, 6, mat_pants)
		_add_taper_cyl(leg_root, Vector3(0.0, -0.60, 0.0), 0.072, 0.060, 0.36, 6, mat_pants)
		_add_box(leg_root, Vector3(0.0, -0.82, 0.04), Vector3(0.13, 0.13, 0.24), mat_leather)

	# --- TORSO ---
	_add_taper_cyl(torso, Vector3(0.0, 0.27, 0.0), 0.21, 0.17, 0.50, 6, mat_coat)
	# Under-shirt collar triangle
	_add_box(torso, Vector3(0.0, 0.44, 0.10), Vector3(0.14, 0.14, 0.08), mat_shirt)
	# Coat skirt panels on cape_coat
	_add_box(cape_coat, Vector3(0.0, -0.24, -0.04), Vector3(0.38, 0.48, 0.12), mat_coat_dark, Vector3(0.08, 0.0, 0.0))

	# --- ARMS ---
	for side_i: int in 2:
		var arm_root: Node3D = left_arm if side_i == 0 else right_arm
		var sx: float = 1.0 if side_i == 0 else -1.0
		_add_box(arm_root, Vector3(0.0, 0.01, 0.0), Vector3(0.13, 0.11, 0.14), mat_coat)
		_add_taper_cyl(arm_root, Vector3(sx * 0.02, -0.15, 0.0), 0.072, 0.058, 0.30, 6, mat_coat)
		_add_taper_cyl(arm_root, Vector3(sx * 0.02, -0.40, 0.02), 0.056, 0.046, 0.24, 6, mat_shirt if is_marta else mat_coat_dark)
		_add_box(arm_root, Vector3(sx * 0.02, -0.55, 0.03), Vector3(0.08, 0.095, 0.085), mat_skin)

	# --- PLANAR FACETED HEAD (ZERO smooth spheres!) ---
	var head_mi: MeshInstance3D = MeshInstance3D.new()
	head_mi.name = "NpcFacetedHead"
	head_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	head_mi.position = Vector3(0.0, 0.15, 0.0)
	var eye_col: Color = Color(0.76, 0.46, 0.16) if is_marta else (Color(0.32, 0.30, 0.42) if is_draftsman else Color(0.28, 0.38, 0.34))
	var brow_col: Color = Color(0.28, 0.16, 0.10) if is_marta else Color(0.18, 0.16, 0.20)
	_eye_col_cached = eye_col
	_skin_col_cached = skin_col
	_brow_col_cached = brow_col
	var face_tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(eye_col, eye_col, skin_col, brow_col, false)
	_face_mat = ToonCharMaterials.make_toon_material(Color.WHITE, shadow_col, rim_col, 0.013, 0.0, face_tex)
	head_mi.material_override = _face_mat
	head.add_child(head_mi)

	# --- ARCHETYPE-SPECIFIC COSTUME DETAILS ---
	if is_marta:
		_build_marta_details(mat_accent, mat_coat, mat_leather, shadow_col, rim_col)
	elif is_draftsman:
		_build_draftsman_details(mat_accent, mat_leather, mat_coat_dark, shadow_col, rim_col)
	else:
		_build_generic_hat(mat_coat_dark, mat_accent, shadow_col, rim_col)


func _build_marta_details(mat_brass: Material, mat_coat: Material, mat_leather: Material, shadow_col: Color, rim_col: Color) -> void:
	# Riveted brass stall apron across front of torso + waist
	var mat_apron: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.74, 0.56, 0.24), shadow_col, Color(1.0, 0.92, 0.65), 0.014)
	var mat_kerchief: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.76, 0.28, 0.20), shadow_col, Color(1.0, 0.80, 0.58), 0.014)
	var mat_hair: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.30, 0.17, 0.11), shadow_col, rim_col, 0.012)

	# Apron bib + brass pocket + riveted lower apron skirt
	_add_box(accessories, Vector3(0.0, 0.26, 0.145), Vector3(0.28, 0.34, 0.05), mat_apron)
	_add_box(accessories, Vector3(0.0, 0.06, 0.155), Vector3(0.32, 0.26, 0.05), mat_apron)
	_add_box(accessories, Vector3(0.0, 0.12, 0.185), Vector3(0.18, 0.12, 0.03), mat_leather)
	_add_box(accessories, Vector3(0.08, 0.39, 0.16), Vector3(0.04, 0.04, 0.03), mat_brass)
	_add_box(accessories, Vector3(-0.08, 0.39, 0.16), Vector3(0.04, 0.04, 0.03), mat_brass)
	# Shoulder apron straps
	_add_box(accessories, Vector3(0.10, 0.44, 0.06), Vector3(0.045, 0.18, 0.22), mat_leather)
	_add_box(accessories, Vector3(-0.10, 0.44, 0.06), Vector3(0.045, 0.18, 0.22), mat_leather)
	# Brass coin pouch at hip
	_add_box(pelvis, Vector3(0.20, 0.0, 0.04), Vector3(0.10, 0.13, 0.11), mat_leather)
	_add_box(pelvis, Vector3(0.20, 0.05, 0.08), Vector3(0.06, 0.04, 0.04), mat_brass)

	# Warm merchant kerchief / faceted bonnet + tucked hair locks
	_add_taper_cyl(head, Vector3(0.0, 0.28, -0.02), 0.15, 0.19, 0.14, 7, mat_kerchief, Vector3(-0.16, 0.0, 0.0))
	_add_box(head, Vector3(0.0, 0.24, 0.07), Vector3(0.29, 0.065, 0.16), mat_brass, Vector3(-0.10, 0.0, 0.0))
	# Tied kerchief tails at back of head
	_add_box(head, Vector3(-0.06, 0.16, -0.17), Vector3(0.08, 0.18, 0.05), mat_kerchief, Vector3(0.32, 0.0, 0.18))
	_add_box(head, Vector3(0.06, 0.15, -0.17), Vector3(0.08, 0.20, 0.05), mat_kerchief, Vector3(0.28, 0.0, -0.22))
	# Hair spikes framing cheeks
	for sx: float in [-1.0, 1.0]:
		var lock: MeshInstance3D = MeshInstance3D.new()
		lock.mesh = ToonCharMaterials.make_hair_spike_mesh(0.15, 0.075, 0.06)
		lock.position = Vector3(sx * 0.125, 0.22, 0.04)
		lock.rotation = Vector3(2.85, 0.0, -sx * 0.22)
		lock.material_override = mat_hair
		head.add_child(lock)
	# Warm scarf collar (seated cleanly beneath chin)
	_add_taper_cyl(accessories, Vector3(0.0, 0.475, 0.0), 0.135, 0.165, 0.075, 6, mat_coat)


func _build_draftsman_details(mat_accent: Material, mat_leather: Material, mat_coat_dark: Material, shadow_col: Color, rim_col: Color) -> void:
	var mat_hair: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.16, 0.15, 0.19), shadow_col, rim_col, 0.012)
	var mat_paper: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.86, 0.84, 0.78), shadow_col, Color(0.75, 0.88, 0.96), 0.011)
	var mat_brass: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.72, 0.56, 0.28), shadow_col, rim_col, 0.011)

	# Diagonal leather strap across chest
	_add_box(accessories, Vector3(0.0, 0.28, 0.135), Vector3(0.06, 0.56, 0.03), mat_leather, Vector3(0.0, 0.0, -0.58))
	_add_box(accessories, Vector3(0.0, 0.28, -0.135), Vector3(0.06, 0.56, 0.03), mat_leather, Vector3(0.0, 0.0, 0.58))

	# Drafting satchel hanging at right hip + rolled blueprint scroll sticking out
	_satchel_pivot = Node3D.new()
	_satchel_pivot.name = "DraftingSatchel"
	_satchel_pivot.position = Vector3(-0.23, 0.02, -0.02)
	pelvis.add_child(_satchel_pivot)
	_add_box(_satchel_pivot, Vector3(0.0, -0.10, 0.0), Vector3(0.12, 0.26, 0.28), mat_leather)
	_add_box(_satchel_pivot, Vector3(-0.04, -0.01, 0.0), Vector3(0.06, 0.11, 0.29), mat_coat_dark)
	_add_box(_satchel_pivot, Vector3(-0.07, -0.05, 0.0), Vector3(0.025, 0.06, 0.06), mat_brass)
	# Rolled blueprint scroll protruding from satchel top
	_add_taper_cyl(_satchel_pivot, Vector3(0.01, 0.06, -0.12), 0.036, 0.036, 0.34, 6, mat_paper, Vector3(0.45, 0.0, 0.18))
	_add_taper_cyl(_satchel_pivot, Vector3(0.01, 0.06, -0.12), 0.041, 0.041, 0.04, 6, mat_accent, Vector3(0.45, 0.0, 0.18))

	# Disheveled exhausted hair spikes (NO smooth spheres!)
	var spikes: Array = [
		[Vector3(0.0, 0.28, 0.02), Vector3(0.18, 0.0, 0.08), 0.17, 0.16, 0.14],
		[Vector3(-0.09, 0.26, 0.06), Vector3(2.35, 0.12, 0.40), 0.15, 0.08, 0.07],
		[Vector3(0.09, 0.26, 0.05), Vector3(2.40, -0.18, -0.35), 0.14, 0.08, 0.07],
		[Vector3(0.0, 0.24, -0.11), Vector3(-1.85, 0.0, 0.0), 0.18, 0.18, 0.11],
		[Vector3(-0.11, 0.21, -0.05), Vector3(-2.1, 0.25, 0.55), 0.16, 0.09, 0.08],
		[Vector3(0.11, 0.21, -0.05), Vector3(-2.1, -0.25, -0.55), 0.16, 0.09, 0.08],
	]
	for sp: Array in spikes:
		var sm: MeshInstance3D = MeshInstance3D.new()
		sm.mesh = ToonCharMaterials.make_hair_spike_mesh(float(sp[2]), float(sp[3]), float(sp[4]))
		sm.position = sp[0]
		sm.rotation = sp[1]
		sm.material_override = mat_hair
		head.add_child(sm)

	# Thin half-rim spectacles resting low on nose bridge so expressive eyes remain clearly visible
	_add_box(head, Vector3(0.0, 0.132, 0.146), Vector3(0.036, 0.008, 0.012), mat_brass)
	_add_box(head, Vector3(-0.046, 0.118, 0.144), Vector3(0.056, 0.008, 0.012), mat_brass, Vector3(0.0, 0.0, 0.04))
	_add_box(head, Vector3(0.046, 0.118, 0.144), Vector3(0.056, 0.008, 0.012), mat_brass, Vector3(0.0, 0.0, -0.04))


func _build_generic_hat(mat_dark: Material, mat_accent: Material, shadow_col: Color, rim_col: Color) -> void:
	var mat_hair: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.20, 0.15, 0.12), shadow_col, rim_col, 0.012)
	_add_taper_cyl(head, Vector3(0.0, 0.29, 0.0), 0.15, 0.17, 0.12, 7, mat_dark)
	_add_box(head, Vector3(0.0, 0.24, 0.04), Vector3(0.32, 0.04, 0.34), mat_accent)
	for sx: float in [-1.0, 1.0]:
		var sp: MeshInstance3D = MeshInstance3D.new()
		sp.mesh = ToonCharMaterials.make_hair_spike_mesh(0.12, 0.07, 0.06)
		sp.position = Vector3(sx * 0.12, 0.20, -0.03)
		sp.rotation = Vector3(2.9, 0.0, -sx * 0.2)
		sp.material_override = mat_hair
		head.add_child(sp)


func _on_pose_update(_delta: float, anim_time_sec: float) -> void:
	if role_style == "draftsman":
		# Heavy tired sigh + head droop
		var sigh: float = sin(anim_time_sec * 1.35)
		torso.rotation.x += sigh * 0.035
		head.rotation.x += sigh * 0.045
		head.rotation.z += sin(anim_time_sec * 0.65) * 0.04
		if _satchel_pivot != null:
			_satchel_pivot.rotation.z = sin(anim_time_sec * 1.35) * 0.03
	elif role_style == "marta":
		# Friendly shopkeeper look-around & welcoming nod
		head.rotation.y += sin(anim_time_sec * 0.92) * 0.24
		head.rotation.x += sin(anim_time_sec * 1.85) * 0.03
		left_arm.rotation.x += sin(anim_time_sec * 1.6) * 0.04
		right_arm.rotation.x -= sin(anim_time_sec * 1.6) * 0.04
	else:
		head.rotation.y += sin(anim_time_sec * 0.7) * 0.16


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot_rad: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot_rad
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _add_taper_cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, segs: int, mat: Material, rot_rad: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot_rad
	mi.material_override = mat
	parent.add_child(mi)
	return mi
