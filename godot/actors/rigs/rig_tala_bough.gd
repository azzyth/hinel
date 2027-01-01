class_name RigTalaBough
extends CharacterVisual3D

## Articulated stylized cel-shaded 3D rig for Tala of the Moss Gear (~1.68m total height).
## Kaanul-inspired Mesoamerican-clockwork forest guardian silhouette:
## - Moss-green woven cloak embroidered with copper wire trim & layered shoulder mantle
## - Gnarled root bangles & brass gear hairpin
## - Tall carved-wood & brass spore lantern staff with glowing teal moss core
## - Planar faceted anime head with swept forest-dark hair spikes (zero smooth spheres)

var _face_mat: ShaderMaterial = null
var _skin_col: Color = Color(0.80, 0.63, 0.48)
var _eye_col: Color = Color(0.22, 0.72, 0.50)
var _brow_col: Color = Color(0.16, 0.14, 0.11)
var _lantern_mat: ShaderMaterial = null
var _staff_pivot: Node3D = null
var _tala_time: float = 0.0


func set_portrait_expression(expression: String, mouth_open: float = 0.0, blink: bool = false) -> void:
	if _face_mat == null:
		return
	var tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(
		_eye_col,
		_eye_col,
		_skin_col,
		_brow_col,
		false,
		expression,
		mouth_open,
		blink
	)
	_face_mat.set_shader_parameter("albedo_tex", tex)


func _build_character_meshes() -> void:
	pelvis.position = Vector3(0.0, 0.82, 0.0)
	torso.position = Vector3(0.0, 0.05, 0.0)
	head.position = Vector3(0.0, 0.48, 0.0)
	left_arm.position = Vector3(0.215, 0.42, 0.0)
	right_arm.position = Vector3(-0.215, 0.42, 0.0)
	left_arm.rotation_degrees = Vector3(0.0, 0.0, 4.0)
	right_arm.rotation_degrees = Vector3(0.0, 0.0, -4.0)
	left_leg.position = Vector3(0.095, 0.0, 0.0)
	right_leg.position = Vector3(-0.095, 0.0, 0.0)
	cape_coat.position = Vector3(0.0, 0.04, -0.02)
	accessories.position = Vector3.ZERO

	idle_breath_amp = 0.015
	arm_swing_rad = 0.46
	leg_swing_rad = 0.56

	var shadow_tint: Color = Color(0.11, 0.16, 0.18)
	var emerald_rim: Color = Color(0.56, 0.96, 0.72)
	var gold_rim: Color = Color(0.98, 0.90, 0.60)

	var mat_moss: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.16, 0.36, 0.24), shadow_tint, emerald_rim, 0.015
	)
	var mat_moss_dark: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.09, 0.22, 0.15), shadow_tint, emerald_rim, 0.014
	)
	var mat_tunic: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.84, 0.80, 0.66), shadow_tint, gold_rim, 0.012
	)
	var mat_copper: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.72, 0.42, 0.22), shadow_tint, gold_rim, 0.011
	)
	var mat_brass: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.88, 0.70, 0.28), shadow_tint, gold_rim, 0.011
	)
	var mat_root: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.32, 0.22, 0.14), shadow_tint, gold_rim, 0.013
	)
	var mat_sole: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.12, 0.10, 0.09), shadow_tint, gold_rim, 0.010
	)
	var mat_skin: ShaderMaterial = ToonCharMaterials.make_toon_material(
		_skin_col, shadow_tint, gold_rim, 0.012
	)
	var mat_hair: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.14, 0.16, 0.12), shadow_tint, emerald_rim, 0.014
	)
	_lantern_mat = ToonCharMaterials.make_toon_material(
		Color(0.28, 0.94, 0.78), shadow_tint, emerald_rim, 0.006, 0.0, null, Color(0.24, 0.98, 0.78), 1.75
	)

	var face_tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(
		_eye_col, _eye_col, _skin_col, _brow_col, false
	)
	_face_mat = ToonCharMaterials.make_toon_material(
		Color.WHITE, shadow_tint, gold_rim, 0.012, 0.0, face_tex
	)

	# --- 1. PELVIS & WOVEN ROOT BELT ---
	pelvis.add_child(_box(Vector3(0.29, 0.15, 0.19), Vector3(0.0, 0.02, 0.0), mat_moss_dark))
	pelvis.add_child(_box(Vector3(0.32, 0.055, 0.22), Vector3(0.0, 0.06, 0.0), mat_root))
	pelvis.add_child(_cyl(0.044, 0.044, 0.024, Vector3(0.0, 0.06, 0.115), mat_brass, Vector3(90.0, 0.0, 0.0), 8))
	pelvis.add_child(_cyl(0.018, 0.018, 0.030, Vector3(0.0, 0.06, 0.118), _lantern_mat, Vector3(90.0, 0.0, 0.0), 6))

	# --- 2. TORSO: MOSS-GREEN WOVEN CLOAK + COPPER WIRE EMBROIDERY ---
	torso.add_child(_box(Vector3(0.25, 0.41, 0.17), Vector3(0.0, 0.21, 0.0), mat_tunic))
	torso.add_child(_box(Vector3(0.31, 0.42, 0.105), Vector3(0.0, 0.21, -0.05), mat_moss))
	torso.add_child(_box(Vector3(0.125, 0.40, 0.10), Vector3(-0.098, 0.21, 0.048), mat_moss, Vector3(0.0, 8.0, 3.0)))
	torso.add_child(_box(Vector3(0.125, 0.40, 0.10), Vector3(0.098, 0.21, 0.048), mat_moss, Vector3(0.0, -8.0, -3.0)))
	# Copper wire chevron embroidery across front shoulders
	torso.add_child(_box(Vector3(0.29, 0.022, 0.028), Vector3(0.0, 0.36, 0.104), mat_copper))
	torso.add_child(_box(Vector3(0.24, 0.018, 0.026), Vector3(0.0, 0.28, 0.102), mat_brass))
	# Layered leaf-cut shoulder mantle
	for side_f: float in [-1.0, 1.0]:
		torso.add_child(_box(Vector3(0.145, 0.06, 0.21), Vector3(side_f * 0.185, 0.43, 0.0), mat_moss_dark, Vector3(0.0, 0.0, -side_f * 16.0)))
		torso.add_child(_box(Vector3(0.04, 0.02, 0.22), Vector3(side_f * 0.22, 0.41, 0.0), mat_copper, Vector3(0.0, 0.0, -side_f * 16.0)))
	# High mossy collar shawl
	torso.add_child(_cyl(0.118, 0.148, 0.088, Vector3(0.0, 0.445, 0.0), mat_moss_dark, Vector3.ZERO, 8))

	# --- 3. FLARED WOVEN FOREST CAPE (cape_coat) ---
	cape_coat.add_child(_box(Vector3(0.28, 0.56, 0.03), Vector3(0.0, -0.28, -0.115), mat_moss, Vector3(10.0, 0.0, 0.0)))
	cape_coat.add_child(_box(Vector3(0.29, 0.04, 0.034), Vector3(0.0, -0.545, -0.168), mat_copper, Vector3(10.0, 0.0, 0.0)))
	for side_f: float in [-1.0, 1.0]:
		cape_coat.add_child(_box(Vector3(0.15, 0.52, 0.026), Vector3(side_f * 0.15, -0.26, -0.07), mat_moss_dark, Vector3(8.0, -side_f * 28.0, side_f * 9.0)))

	# --- 4. ARMS WITH GNARLED ROOT BANGLES ---
	for side_f: float in [-1.0, 1.0]:
		var arm_root: Node3D = left_arm if side_f > 0.0 else right_arm
		arm_root.add_child(_cyl(0.052, 0.046, 0.23, Vector3(0.0, -0.115, 0.0), mat_tunic, Vector3.ZERO, 8))
		arm_root.add_child(_cyl(0.052, 0.052, 0.036, Vector3(0.0, -0.235, 0.0), mat_root, Vector3.ZERO, 7))
		arm_root.add_child(_cyl(0.045, 0.042, 0.21, Vector3(0.0, -0.35, 0.01), mat_moss, Vector3(-6.0, 0.0, 0.0), 8))
		arm_root.add_child(_cyl(0.050, 0.050, 0.032, Vector3(0.0, -0.44, 0.018), mat_root, Vector3(-6.0, 0.0, 0.0), 7))
		arm_root.add_child(_cyl(0.047, 0.047, 0.018, Vector3(0.0, -0.47, 0.020), mat_brass, Vector3(-6.0, 0.0, 0.0), 8))
		arm_root.add_child(_box(Vector3(0.048, 0.046, 0.052), Vector3(0.0, -0.525, 0.024), mat_skin))

	# --- 5. SPORE LANTERN STAFF (mounted beside right arm) ---
	_staff_pivot = Node3D.new()
	_staff_pivot.name = "SporeLanternStaff"
	_staff_pivot.position = Vector3(-0.30, 0.16, 0.18)
	_staff_pivot.rotation_degrees = Vector3(8.0, 0.0, -6.0)
	_staff_pivot.add_child(_cyl(0.022, 0.028, 1.72, Vector3(0.0, 0.42, 0.0), mat_root, Vector3.ZERO, 6))
	# Curved copper lantern cradle & glowing teal spore glass
	_staff_pivot.add_child(_box(Vector3(0.14, 0.03, 0.14), Vector3(0.0, 1.28, 0.0), mat_copper))
	_staff_pivot.add_child(_cyl(0.068, 0.056, 0.16, Vector3(0.0, 1.16, 0.0), _lantern_mat, Vector3.ZERO, 6))
	_staff_pivot.add_child(_box(Vector3(0.12, 0.026, 0.12), Vector3(0.0, 1.07, 0.0), mat_brass))
	accessories.add_child(_staff_pivot)

	# --- 6. LEGS & LEAF-BOUND BOOTS ---
	for side_f: float in [-1.0, 1.0]:
		var leg_root: Node3D = left_leg if side_f > 0.0 else right_leg
		leg_root.add_child(_cyl(0.068, 0.056, 0.38, Vector3(0.0, -0.19, 0.0), mat_moss_dark, Vector3.ZERO, 8))
		leg_root.add_child(_cyl(0.062, 0.054, 0.34, Vector3(0.0, -0.57, 0.0), mat_root, Vector3.ZERO, 8))
		leg_root.add_child(_cyl(0.066, 0.066, 0.024, Vector3(0.0, -0.45, 0.0), mat_copper, Vector3.ZERO, 8))
		leg_root.add_child(_box(Vector3(0.10, 0.08, 0.195), Vector3(0.0, -0.76, 0.04), mat_root))
		leg_root.add_child(_box(Vector3(0.108, 0.032, 0.208), Vector3(0.0, -0.804, 0.045), mat_sole))

	# --- 7. PLANAR FACETED HEAD + BRASS GEAR HAIRPIN ---
	head.add_child(_cyl(0.044, 0.050, 0.095, Vector3(0.0, 0.035, 0.0), mat_skin, Vector3.ZERO, 8))

	var head_mi: MeshInstance3D = MeshInstance3D.new()
	head_mi.name = "TalaFacetedHead"
	head_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	head_mi.position = Vector3(0.0, 0.172, 0.0)
	head_mi.scale = Vector3(0.96, 0.99, 0.96)
	head_mi.material_override = _face_mat
	head.add_child(head_mi)

	# Faceted ears & copper hoop ornaments
	for sf: float in [-1.0, 1.0]:
		head.add_child(_box(Vector3(0.022, 0.058, 0.034), Vector3(sf * 0.118, 0.162, -0.01), mat_skin, Vector3(0.0, sf * 14.0, sf * 10.0)))
		head.add_child(_cyl(0.016, 0.016, 0.010, Vector3(sf * 0.124, 0.132, 0.0), mat_brass, Vector3(0.0, 0.0, 90.0), 8))

	# Swept forest hair cap + back braid volume + brass gear hairpin
	head.add_child(_cyl(0.116, 0.138, 0.145, Vector3(0.0, 0.252, -0.022), mat_hair, Vector3(-12.0, 0.0, 0.0), 8))
	head.add_child(_box(Vector3(0.23, 0.22, 0.14), Vector3(0.0, 0.170, -0.075), mat_hair, Vector3(6.0, 0.0, 0.0)))
	# Side braids framing face
	head.add_child(_box(Vector3(0.055, 0.26, 0.055), Vector3(-0.124, 0.10, 0.035), mat_hair, Vector3(8.0, 0.0, 6.0)))
	head.add_child(_box(Vector3(0.055, 0.26, 0.055), Vector3(0.124, 0.10, 0.035), mat_hair, Vector3(8.0, 0.0, -6.0)))
	# Layered faceted bangs
	_add_hair_spike(head, 0.135, 0.066, 0.044, Vector3(-0.046, 0.285, 0.104), Vector3(156.0, -18.0, 26.0), mat_hair)
	_add_hair_spike(head, 0.140, 0.070, 0.046, Vector3(0.020, 0.292, 0.106), Vector3(158.0, 14.0, -28.0), mat_hair)
	_add_hair_spike(head, 0.126, 0.058, 0.040, Vector3(0.080, 0.275, 0.085), Vector3(152.0, 32.0, -34.0), mat_hair)
	# Brass clockwork gear hairpin on left temple
	head.add_child(_cyl(0.040, 0.040, 0.016, Vector3(0.118, 0.255, 0.045), mat_brass, Vector3(0.0, 0.0, 74.0), 8))
	head.add_child(_cyl(0.016, 0.016, 0.022, Vector3(0.118, 0.255, 0.045), _lantern_mat, Vector3(0.0, 0.0, 74.0), 6))


func _process(delta: float) -> void:
	super._process(delta)
	_tala_time += delta
	if _lantern_mat != null:
		_lantern_mat.set_shader_parameter("emission_energy", 1.5 + sin(_tala_time * 3.1) * 0.35)


func _add_hair_spike(parent: Node3D, h: float, w: float, d: float, pos: Vector3, rot_deg: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = ToonCharMaterials.make_hair_spike_mesh(h, w, d)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)


static func _box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi


static func _cyl(top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 8) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi
