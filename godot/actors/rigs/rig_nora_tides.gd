class_name RigNoraTides
extends CharacterVisual3D

## Articulated stylized cel-shaded 3D rig for Nora of the Salt Ledger (~1.72m total height).
## Coastal-maritime dockmaster silhouette:
## - Weathered teal-navy oilskin coat with flared storm skirt & warm rust-ochre harbor scarf
## - Brass maritime astrolabe belt buckle & salt-worn leather sea boots
## - Rolled harbor manifest scroll & brass caliper tools at hips
## - Planar faceted anime head with swept coastal hair spikes (zero smooth spheres)

var _face_mat: ShaderMaterial = null
var _skin_col: Color = Color(0.88, 0.74, 0.60)
var _eye_col: Color = Color(0.18, 0.56, 0.54)
var _brow_col: Color = Color(0.24, 0.14, 0.11)
var _scroll_pivot: Node3D = null
var _caliper_pivot: Node3D = null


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
	# Coastal dockmaster proportions (~1.72m total height, feet cleanly grounded at y = 0.0, +Z forward)
	# Matches CharacterVisual3D convention: anatomical left = +X, anatomical right = -X
	pelvis.position = Vector3(0.0, 0.84, 0.0)
	torso.position = Vector3(0.0, 0.05, 0.0)
	head.position = Vector3(0.0, 0.50, 0.0)
	left_arm.position = Vector3(0.225, 0.43, 0.0)
	right_arm.position = Vector3(-0.225, 0.43, 0.0)
	left_arm.rotation_degrees = Vector3(0.0, 0.0, 4.0)
	right_arm.rotation_degrees = Vector3(0.0, 0.0, -4.0)
	left_leg.position = Vector3(0.10, 0.0, 0.0)
	right_leg.position = Vector3(-0.10, 0.0, 0.0)
	cape_coat.position = Vector3(0.0, 0.04, -0.02)
	accessories.position = Vector3.ZERO

	idle_breath_amp = 0.016
	arm_swing_rad = 0.50
	leg_swing_rad = 0.62

	var shadow_tint: Color = Color(0.145, 0.118, 0.210)
	var teal_rim: Color = Color(0.55, 0.92, 0.88)
	var warm_rim: Color = Color(0.98, 0.88, 0.64)

	var mat_oilskin: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.10, 0.24, 0.30), shadow_tint, teal_rim, 0.015
	)
	var mat_oilskin_dark: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.07, 0.16, 0.21), shadow_tint, teal_rim, 0.014
	)
	var mat_scarf: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.72, 0.36, 0.18), shadow_tint, warm_rim, 0.013
	)
	var mat_linen: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.86, 0.82, 0.72), shadow_tint, warm_rim, 0.012
	)
	var mat_trousers: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.15, 0.17, 0.21), shadow_tint, teal_rim, 0.013
	)
	var mat_leather: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.24, 0.16, 0.12), shadow_tint, warm_rim, 0.013
	)
	var mat_salt_cuff: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.46, 0.44, 0.40), shadow_tint, warm_rim, 0.012
	)
	var mat_sole: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.10, 0.09, 0.10), shadow_tint, warm_rim, 0.011
	)
	var mat_brass: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.85, 0.66, 0.26), shadow_tint, Color(1.0, 0.94, 0.68), 0.011
	)
	var mat_copper: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.66, 0.40, 0.24), shadow_tint, warm_rim, 0.011
	)
	var mat_parchment: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.92, 0.87, 0.74), shadow_tint, warm_rim, 0.009
	)
	var mat_teal_seal: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.24, 0.82, 0.72), shadow_tint, teal_rim, 0.008, 0.0, null, Color(0.24, 0.86, 0.76), 0.55
	)
	var mat_skin: ShaderMaterial = ToonCharMaterials.make_toon_material(
		_skin_col, shadow_tint, warm_rim, 0.012
	)
	var mat_hair: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.28, 0.15, 0.11), shadow_tint, Color(0.86, 0.64, 0.50), 0.014
	)

	var face_tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(
		_eye_col, _eye_col, _skin_col, _brow_col, false
	)
	_face_mat = ToonCharMaterials.make_toon_material(
		Color.WHITE, shadow_tint, warm_rim, 0.012, 0.0, face_tex
	)

	# --- 1. PELVIS & BRASS MARITIME ASTROLABE BELT BUCKLE ---
	pelvis.add_child(_box(Vector3(0.30, 0.16, 0.20), Vector3(0.0, 0.02, 0.0), mat_oilskin_dark))
	pelvis.add_child(_box(Vector3(0.33, 0.056, 0.225), Vector3(0.0, 0.06, 0.0), mat_leather))
	# Astrolabe maritime belt buckle (octagonal brass ring + crosshairs + sighting hub)
	var buckle: Node3D = Node3D.new()
	buckle.name = "AstrolabeBuckle"
	buckle.position = Vector3(0.0, 0.06, 0.118)
	buckle.add_child(_cyl(0.050, 0.050, 0.022, Vector3.ZERO, mat_brass, Vector3(90.0, 0.0, 0.0), 8))
	buckle.add_child(_cyl(0.032, 0.032, 0.026, Vector3.ZERO, mat_oilskin_dark, Vector3(90.0, 0.0, 0.0), 8))
	buckle.add_child(_box(Vector3(0.072, 0.012, 0.028), Vector3.ZERO, mat_brass, Vector3(0.0, 0.0, 32.0)))
	buckle.add_child(_box(Vector3(0.012, 0.072, 0.028), Vector3.ZERO, mat_brass, Vector3(0.0, 0.0, 32.0)))
	buckle.add_child(_cyl(0.014, 0.014, 0.030, Vector3.ZERO, mat_teal_seal, Vector3(90.0, 0.0, 0.0), 8))
	pelvis.add_child(buckle)

	# --- 2. TORSO: WEATHERED TEAL-NAVY OILSKIN COAT + STORM SCARF ---
	# Salt-linen inner tunic
	torso.add_child(_box(Vector3(0.26, 0.43, 0.175), Vector3(0.0, 0.22, 0.0), mat_linen))
	# Oilskin coat back & tailored front panels
	torso.add_child(_box(Vector3(0.32, 0.44, 0.11), Vector3(0.0, 0.22, -0.052), mat_oilskin))
	torso.add_child(_box(Vector3(0.128, 0.43, 0.11), Vector3(-0.10, 0.22, 0.050), mat_oilskin, Vector3(0.0, 8.0, 3.0)))
	torso.add_child(_box(Vector3(0.128, 0.43, 0.11), Vector3(0.10, 0.22, 0.050), mat_oilskin, Vector3(0.0, -8.0, -3.0)))
	# Oilskin storm lapels & brass toggle buttons
	torso.add_child(_box(Vector3(0.075, 0.20, 0.026), Vector3(-0.092, 0.33, 0.106), mat_oilskin_dark, Vector3(-6.0, 14.0, 12.0)))
	torso.add_child(_box(Vector3(0.075, 0.20, 0.026), Vector3(0.092, 0.33, 0.106), mat_oilskin_dark, Vector3(-6.0, -14.0, -12.0)))
	for bi: int in 3:
		var by: float = 0.12 + float(bi) * 0.088
		torso.add_child(_cyl(0.014, 0.014, 0.016, Vector3(-0.068, by, 0.110), mat_brass, Vector3(90.0, 0.0, 0.0), 8))
		torso.add_child(_cyl(0.014, 0.014, 0.016, Vector3(0.068, by, 0.110), mat_brass, Vector3(90.0, 0.0, 0.0), 8))

	# Weathered rust-ochre coastal storm scarf & high oilskin collar
	torso.add_child(_cyl(0.125, 0.145, 0.09, Vector3(0.0, 0.455, 0.005), mat_scarf, Vector3.ZERO, 8))
	torso.add_child(_box(Vector3(0.10, 0.16, 0.032), Vector3(0.055, 0.38, 0.115), mat_scarf, Vector3(-8.0, -10.0, -14.0)))
	torso.add_child(_box(Vector3(0.21, 0.11, 0.028), Vector3(0.0, 0.495, -0.105), mat_oilskin_dark, Vector3(-16.0, 0.0, 0.0)))

	# Shoulder weather-flaps with brass rivets
	for side_f: float in [-1.0, 1.0]:
		torso.add_child(_box(Vector3(0.125, 0.052, 0.195), Vector3(side_f * 0.19, 0.445, 0.0), mat_oilskin_dark, Vector3(0.0, 0.0, -side_f * 14.0)))
		torso.add_child(_cyl(0.015, 0.015, 0.018, Vector3(side_f * 0.215, 0.468, 0.05), mat_brass, Vector3(0.0, 0.0, -side_f * 14.0), 8))

	# --- 3. FLARED OILSKIN COAT SKIRT (cape_coat) ---
	cape_coat.add_child(_box(Vector3(0.26, 0.56, 0.030), Vector3(0.0, -0.28, -0.118), mat_oilskin, Vector3(10.0, 0.0, 0.0)))
	cape_coat.add_child(_box(Vector3(0.265, 0.042, 0.034), Vector3(0.0, -0.545, -0.17), mat_oilskin_dark, Vector3(10.0, 0.0, 0.0)))
	for side_f: float in [-1.0, 1.0]:
		cape_coat.add_child(_box(Vector3(0.16, 0.54, 0.028), Vector3(side_f * 0.145, -0.27, -0.072), mat_oilskin, Vector3(8.0, -side_f * 30.0, side_f * 9.0)))
		cape_coat.add_child(_box(Vector3(0.028, 0.50, 0.145), Vector3(side_f * 0.178, -0.25, 0.025), mat_oilskin_dark, Vector3(-4.0, side_f * 14.0, side_f * 10.0)))

	# --- 4. ROLLED MANIFEST SCROLL (+X HIP) & BRASS CALIPER (-X HIP) ---
	_scroll_pivot = Node3D.new()
	_scroll_pivot.name = "ManifestScroll"
	_scroll_pivot.position = Vector3(0.185, -0.01, 0.05)
	_scroll_pivot.rotation_degrees = Vector3(14.0, -18.0, -16.0)
	# Rolled parchment cylinder + brass endcaps + teal harbor wax seal band
	_scroll_pivot.add_child(_cyl(0.034, 0.034, 0.30, Vector3.ZERO, mat_parchment, Vector3(72.0, 0.0, 0.0), 8))
	_scroll_pivot.add_child(_cyl(0.039, 0.039, 0.028, Vector3(0.0, 0.038, 0.125), mat_brass, Vector3(72.0, 0.0, 0.0), 8))
	_scroll_pivot.add_child(_cyl(0.039, 0.039, 0.028, Vector3(0.0, -0.038, -0.125), mat_brass, Vector3(72.0, 0.0, 0.0), 8))
	_scroll_pivot.add_child(_cyl(0.038, 0.038, 0.036, Vector3.ZERO, mat_teal_seal, Vector3(72.0, 0.0, 0.0), 8))
	_scroll_pivot.add_child(_box(Vector3(0.028, 0.085, 0.032), Vector3(-0.02, 0.06, 0.0), mat_leather))
	accessories.add_child(_scroll_pivot)

	_caliper_pivot = Node3D.new()
	_caliper_pivot.name = "BrassCaliper"
	_caliper_pivot.position = Vector3(-0.182, 0.0, 0.06)
	_caliper_pivot.rotation_degrees = Vector3(8.0, 14.0, 12.0)
	# Leather hip loop + twin hinged brass caliper jaws & measuring arc
	_caliper_pivot.add_child(_box(Vector3(0.032, 0.09, 0.055), Vector3(0.015, 0.04, 0.0), mat_leather))
	_caliper_pivot.add_child(_cyl(0.026, 0.026, 0.024, Vector3(0.0, -0.01, 0.0), mat_copper, Vector3(0.0, 0.0, 90.0), 8))
	_caliper_pivot.add_child(_box(Vector3(0.016, 0.24, 0.028), Vector3(-0.008, -0.13, 0.038), mat_brass, Vector3(14.0, 0.0, 0.0)))
	_caliper_pivot.add_child(_box(Vector3(0.016, 0.24, 0.028), Vector3(-0.008, -0.13, -0.038), mat_brass, Vector3(-14.0, 0.0, 0.0)))
	_caliper_pivot.add_child(_box(Vector3(0.014, 0.022, 0.115), Vector3(-0.010, -0.12, 0.0), mat_copper))
	accessories.add_child(_caliper_pivot)

	# --- 5. ARTICULATED ARMS (left_arm = +X, right_arm = -X) ---
	for side_f: float in [-1.0, 1.0]:
		var arm_root: Node3D = left_arm if side_f > 0.0 else right_arm
		arm_root.add_child(_cyl(0.058, 0.050, 0.24, Vector3(0.0, -0.12, 0.0), mat_oilskin, Vector3.ZERO, 8))
		arm_root.add_child(_cyl(0.054, 0.054, 0.032, Vector3(0.0, -0.24, 0.0), mat_leather, Vector3.ZERO, 8))
		arm_root.add_child(_cyl(0.048, 0.044, 0.22, Vector3(0.0, -0.36, 0.01), mat_oilskin_dark, Vector3(-6.0, 0.0, 0.0), 8))
		arm_root.add_child(_cyl(0.050, 0.052, 0.036, Vector3(0.0, -0.455, 0.02), mat_brass, Vector3(-6.0, 0.0, 0.0), 8))
		arm_root.add_child(_box(Vector3(0.056, 0.050, 0.066), Vector3(0.0, -0.505, 0.024), mat_leather))
		arm_root.add_child(_box(Vector3(0.050, 0.048, 0.054), Vector3(0.0, -0.542, 0.026), mat_skin))

	# --- 6. ARTICULATED LEGS & SALT-WORN LEATHER BOOTS ---
	for side_f: float in [-1.0, 1.0]:
		var leg_root: Node3D = left_leg if side_f > 0.0 else right_leg
		leg_root.add_child(_cyl(0.074, 0.060, 0.39, Vector3(0.0, -0.195, 0.0), mat_trousers, Vector3.ZERO, 8))
		# Salt-dusted folded leather boot cuff
		leg_root.add_child(_cyl(0.072, 0.066, 0.065, Vector3(0.0, -0.415, 0.0), mat_salt_cuff, Vector3.ZERO, 8))
		# Weathered sea-boot shaft + brass buckle straps
		leg_root.add_child(_cyl(0.064, 0.056, 0.32, Vector3(0.0, -0.59, 0.0), mat_leather, Vector3.ZERO, 8))
		leg_root.add_child(_cyl(0.068, 0.068, 0.022, Vector3(0.0, -0.50, 0.0), mat_brass, Vector3.ZERO, 8))
		leg_root.add_child(_cyl(0.064, 0.064, 0.022, Vector3(0.0, -0.64, 0.0), mat_brass, Vector3.ZERO, 8))
		# Boot foot & thick sole grounded cleanly at y = -0.84 (world y = 0.0)
		leg_root.add_child(_box(Vector3(0.106, 0.085, 0.205), Vector3(0.0, -0.78, 0.044), mat_leather))
		leg_root.add_child(_box(Vector3(0.114, 0.034, 0.220), Vector3(0.0, -0.823, 0.048), mat_sole))

	# --- 7. PLANAR FACETED HEAD + SWEPT COASTAL HAIR (NO SMOOTH SPHERES!) ---
	head.add_child(_cyl(0.046, 0.052, 0.10, Vector3(0.0, 0.035, 0.0), mat_skin, Vector3.ZERO, 8))

	var head_mi: MeshInstance3D = MeshInstance3D.new()
	head_mi.name = "NoraFacetedHead"
	head_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	head_mi.position = Vector3(0.0, 0.175, 0.0)
	head_mi.scale = Vector3(0.98, 1.00, 0.98)
	head_mi.material_override = _face_mat
	head.add_child(head_mi)

	# Faceted ears
	head.add_child(_box(Vector3(0.024, 0.060, 0.036), Vector3(-0.122, 0.165, -0.01), mat_skin, Vector3(0.0, -14.0, -10.0)))
	head.add_child(_box(Vector3(0.024, 0.060, 0.036), Vector3(0.122, 0.165, -0.01), mat_skin, Vector3(0.0, 14.0, 10.0)))

	# Faceted hair cap & back cranium volume (zero bald seams)
	head.add_child(_cyl(0.118, 0.140, 0.145, Vector3(0.0, 0.255, -0.022), mat_hair, Vector3(-12.0, 0.0, 0.0), 8))
	head.add_child(_box(Vector3(0.24, 0.20, 0.14), Vector3(0.0, 0.175, -0.078), mat_hair, Vector3(6.0, 0.0, 0.0)))

	# Swept coastal hair: asymmetrical wind-swept bangs + tied dockmaster hair tail
	_add_hair_spike(head, 0.135, 0.068, 0.044, Vector3(-0.048, 0.285, 0.106), Vector3(156.0, -18.0, 26.0), mat_hair)
	_add_hair_spike(head, 0.145, 0.072, 0.046, Vector3(0.018, 0.292, 0.108), Vector3(158.0, 14.0, -28.0), mat_hair)
	_add_hair_spike(head, 0.130, 0.062, 0.042, Vector3(0.082, 0.275, 0.088), Vector3(152.0, 32.0, -34.0), mat_hair)
	_add_hair_spike(head, 0.120, 0.056, 0.038, Vector3(-0.098, 0.270, 0.082), Vector3(150.0, -34.0, 24.0), mat_hair)

	# Side coastal locks framing jaw
	_add_hair_spike(head, 0.175, 0.060, 0.046, Vector3(-0.125, 0.220, 0.035), Vector3(162.0, -68.0, 14.0), mat_hair)
	_add_hair_spike(head, 0.175, 0.060, 0.046, Vector3(0.125, 0.220, 0.035), Vector3(162.0, 68.0, -14.0), mat_hair)

	# Swept crown ridges & brass hair-clasp + dynamic wind-swept ponytail at back
	_add_hair_spike(head, 0.16, 0.080, 0.062, Vector3(0.0, 0.305, -0.025), Vector3(-42.0, 8.0, -12.0), mat_hair)
	_add_hair_spike(head, 0.15, 0.074, 0.058, Vector3(-0.075, 0.295, -0.025), Vector3(-38.0, -24.0, 34.0), mat_hair)
	_add_hair_spike(head, 0.15, 0.074, 0.058, Vector3(0.075, 0.295, -0.025), Vector3(-38.0, 24.0, -34.0), mat_hair)

	# Brass maritime clasp & swept ponytail spikes
	head.add_child(_cyl(0.036, 0.036, 0.036, Vector3(0.0, 0.175, -0.145), mat_brass, Vector3(72.0, 0.0, 0.0), 8))
	_add_hair_spike(head, 0.26, 0.095, 0.076, Vector3(0.0, 0.18, -0.148), Vector3(-118.0, 0.0, -8.0), mat_hair)
	_add_hair_spike(head, 0.22, 0.078, 0.060, Vector3(-0.042, 0.175, -0.142), Vector3(-122.0, -16.0, 14.0), mat_hair)
	_add_hair_spike(head, 0.22, 0.078, 0.060, Vector3(0.042, 0.175, -0.142), Vector3(-122.0, 16.0, -18.0), mat_hair)


func _on_pose_update(_delta: float, anim_time_sec: float) -> void:
	# Watchful coastal dockmaster stance: steady scan & gentle sea-breeze sway on scroll/coat
	head.rotation.y += sin(anim_time_sec * 0.78) * 0.18
	head.rotation.x += sin(anim_time_sec * 1.45) * 0.025
	if cape_coat != null:
		cape_coat.rotation.x = absf(cape_coat.rotation.x)
	if _scroll_pivot != null:
		_scroll_pivot.rotation.z = deg_to_rad(-16.0) + sin(anim_time_sec * 1.9) * 0.03
	if _caliper_pivot != null:
		_caliper_pivot.rotation.z = deg_to_rad(12.0) - sin(anim_time_sec * 1.7) * 0.025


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


static func _add_hair_spike(parent: Node3D, length: float, width: float, depth: float, pos: Vector3, rot_deg: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = ToonCharMaterials.make_hair_spike_mesh(length, width, depth)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
