class_name RigHinelDanka
extends CharacterVisual3D

## Articulated stylized cel-shaded 3D rig for Hinel Danka (~1.85m total height).
## Features planar faceted anime head, messy layered dark-brown hair spikes,
## forehead brass steampunk goggles, high-collared long dark leather coat with
## brass trim, cross-body strap, hip notebook, hanging brass lantern with warm
## OmniLight3D, and articulated limbs/boots.

const LANTERN_COLOR: Color = Color(1.0, 0.824, 0.290) # #FFD24A

var hip_lantern_light: OmniLight3D = null

var _lantern_pivot: Node3D = null
var _lantern_time: float = 0.0
var _face_mat: ShaderMaterial = null
var _skin_col: Color = Color(0.95, 0.74, 0.56)


func set_portrait_expression(expression: String, mouth_open: float = 0.0, blink: bool = false) -> void:
	if _face_mat == null:
		return
	var tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(
		Color(0.29, 0.16, 0.09),
		Color(0.29, 0.16, 0.09),
		_skin_col,
		Color(0.13, 0.09, 0.08),
		false,
		expression,
		mouth_open,
		blink
	)
	_face_mat.set_shader_parameter("albedo_tex", tex)


func _build_character_meshes() -> void:
	# Pivot layout (~1.85m total height, feet grounded cleanly at y = 0.0, +Z forward)
	# Matches CharacterVisual3D convention: anatomical left = +X, anatomical right = -X
	pelvis.position = Vector3(0.0, 0.88, 0.0)
	torso.position = Vector3(0.0, 0.06, 0.0)
	head.position = Vector3(0.0, 0.55, 0.0)
	left_arm.position = Vector3(0.265, 0.45, 0.0)
	right_arm.position = Vector3(-0.265, 0.45, 0.0)
	left_arm.rotation_degrees = Vector3(0.0, 0.0, 4.0)
	right_arm.rotation_degrees = Vector3(0.0, 0.0, -4.0)
	left_leg.position = Vector3(0.105, 0.0, 0.0)
	right_leg.position = Vector3(-0.105, 0.0, 0.0)
	cape_coat.position = Vector3(0.0, 0.04, -0.02)
	accessories.position = Vector3.ZERO

	# --- Material Palette (matches hinel-danka-portrait.png) ---
	var skin_col: Color = Color(0.95, 0.74, 0.56)
	var hair_col: Color = Color(0.14, 0.10, 0.09)
	var coat_col: Color = Color(0.16, 0.14, 0.16)
	var coat_panel_col: Color = Color(0.21, 0.18, 0.20)
	var tunic_col: Color = Color(0.22, 0.29, 0.38)
	var trousers_col: Color = Color(0.19, 0.17, 0.19)
	var leather_col: Color = Color(0.36, 0.22, 0.12)
	var boot_col: Color = Color(0.24, 0.15, 0.10)
	var sole_col: Color = Color(0.11, 0.08, 0.08)
	var brass_col: Color = Color(0.84, 0.64, 0.25)
	var copper_col: Color = Color(0.66, 0.39, 0.22)
	var paper_col: Color = Color(0.93, 0.87, 0.74)
	var goggle_lens_col: Color = Color(0.32, 0.60, 0.62)

	var shadow_tint: Color = Color(0.169, 0.118, 0.200)
	var warm_rim: Color = Color(0.98, 0.86, 0.62)
	var hair_rim: Color = Color(0.75, 0.60, 0.48)
	var brass_rim: Color = Color(1.0, 0.92, 0.66)

	var face_tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(
		Color(0.29, 0.16, 0.09),
		Color(0.29, 0.16, 0.09),
		skin_col,
		Color(0.13, 0.09, 0.08),
		false
	)

	var mat_face: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color.WHITE, shadow_tint, warm_rim, 0.012, 0.0, face_tex
	)
	_face_mat = mat_face
	var mat_skin: ShaderMaterial = ToonCharMaterials.make_toon_material(
		skin_col, shadow_tint, warm_rim, 0.012
	)
	var mat_hair: ShaderMaterial = ToonCharMaterials.make_toon_material(
		hair_col, shadow_tint, hair_rim, 0.015
	)
	var mat_coat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		coat_col, shadow_tint, warm_rim, 0.016
	)
	var mat_coat_panel: ShaderMaterial = ToonCharMaterials.make_toon_material(
		coat_panel_col, shadow_tint, warm_rim, 0.014
	)
	var mat_tunic: ShaderMaterial = ToonCharMaterials.make_toon_material(
		tunic_col, shadow_tint, warm_rim, 0.013
	)
	var mat_trousers: ShaderMaterial = ToonCharMaterials.make_toon_material(
		trousers_col, shadow_tint, warm_rim, 0.014
	)
	var mat_leather: ShaderMaterial = ToonCharMaterials.make_toon_material(
		leather_col, shadow_tint, warm_rim, 0.012
	)
	var mat_boot: ShaderMaterial = ToonCharMaterials.make_toon_material(
		boot_col, shadow_tint, warm_rim, 0.014
	)
	var mat_sole: ShaderMaterial = ToonCharMaterials.make_toon_material(
		sole_col, shadow_tint, warm_rim, 0.012
	)
	var mat_brass: ShaderMaterial = ToonCharMaterials.make_toon_material(
		brass_col, shadow_tint, brass_rim, 0.011
	)
	var mat_copper: ShaderMaterial = ToonCharMaterials.make_toon_material(
		copper_col, shadow_tint, brass_rim, 0.011
	)
	var mat_paper: ShaderMaterial = ToonCharMaterials.make_toon_material(
		paper_col, shadow_tint, warm_rim, 0.008
	)
	var mat_lens: ShaderMaterial = ToonCharMaterials.make_toon_material(
		goggle_lens_col, shadow_tint, brass_rim, 0.008, 0.0, null, Color(0.45, 0.78, 0.72), 0.45
	)
	var mat_lantern_glass: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(1.0, 0.74, 0.18), shadow_tint, brass_rim, 0.006, 0.0, null, LANTERN_COLOR, 1.55
	)

	# --- 1. PELVIS & WAIST BELT ---
	pelvis.add_child(_box(Vector3(0.32, 0.16, 0.21), Vector3(0.0, 0.02, 0.0), mat_coat))
	pelvis.add_child(_box(Vector3(0.35, 0.055, 0.235), Vector3(0.0, 0.06, 0.0), mat_leather))
	pelvis.add_child(_box(Vector3(0.08, 0.068, 0.03), Vector3(0.0, 0.06, 0.12), mat_brass))

	# --- 2. TORSO: HIGH-COLLARED LEATHER COAT + TUNIC + PAULDRONS + CROSS-BODY STRAP ---
	# Inner slate-blue tunic core & front V-vest
	torso.add_child(_box(Vector3(0.30, 0.46, 0.19), Vector3(0.0, 0.24, 0.0), mat_tunic))
	torso.add_child(_cyl(0.075, 0.082, 0.10, Vector3(0.0, 0.49, 0.01), mat_tunic, Vector3.ZERO, 8))
	torso.add_child(_box(Vector3(0.035, 0.035, 0.025), Vector3(0.0, 0.46, 0.095), mat_brass))

	# Sculpted coat side panels & back forming crisp front V-opening
	torso.add_child(_box(Vector3(0.37, 0.47, 0.12), Vector3(0.0, 0.24, -0.055), mat_coat))
	torso.add_child(_box(Vector3(0.145, 0.46, 0.12), Vector3(-0.115, 0.24, 0.055), mat_coat, Vector3(0.0, 8.0, 4.0)))
	torso.add_child(_box(Vector3(0.145, 0.46, 0.12), Vector3(0.115, 0.24, 0.055), mat_coat, Vector3(0.0, -8.0, -4.0)))

	# Coat lapels & double-breasted brass buttons
	torso.add_child(_box(Vector3(0.085, 0.22, 0.03), Vector3(-0.105, 0.35, 0.115), mat_coat_panel, Vector3(-6.0, 16.0, 14.0)))
	torso.add_child(_box(Vector3(0.085, 0.22, 0.03), Vector3(0.105, 0.35, 0.115), mat_coat_panel, Vector3(-6.0, -16.0, -14.0)))
	for row_i in 3:
		var by: float = 0.13 + float(row_i) * 0.095
		torso.add_child(_cyl(0.015, 0.015, 0.016, Vector3(-0.075, by, 0.118), mat_brass, Vector3(90.0, 0.0, 0.0), 8))
		torso.add_child(_cyl(0.015, 0.015, 0.016, Vector3(0.075, by, 0.118), mat_brass, Vector3(90.0, 0.0, 0.0), 8))

	# Dramatic popped high collar with brass edge trim (5 faceted panels)
	torso.add_child(_box(Vector3(0.22, 0.15, 0.03), Vector3(0.0, 0.54, -0.115), mat_coat, Vector3(-18.0, 0.0, 0.0)))
	torso.add_child(_box(Vector3(0.225, 0.022, 0.036), Vector3(0.0, 0.612, -0.138), mat_brass, Vector3(-18.0, 0.0, 0.0)))

	torso.add_child(_box(Vector3(0.032, 0.15, 0.15), Vector3(-0.125, 0.535, -0.025), mat_coat, Vector3(0.0, -16.0, 22.0)))
	torso.add_child(_box(Vector3(0.038, 0.022, 0.155), Vector3(-0.152, 0.605, -0.025), mat_brass, Vector3(0.0, -16.0, 22.0)))

	torso.add_child(_box(Vector3(0.032, 0.15, 0.15), Vector3(0.125, 0.535, -0.025), mat_coat, Vector3(0.0, 16.0, -22.0)))
	torso.add_child(_box(Vector3(0.038, 0.022, 0.155), Vector3(0.152, 0.605, -0.025), mat_brass, Vector3(0.0, 16.0, -22.0)))

	# Faceted shoulder panels / pauldrons with brass straps
	for side_f: float in [-1.0, 1.0]:
		torso.add_child(_box(Vector3(0.14, 0.06, 0.22), Vector3(side_f * 0.215, 0.475, 0.0), mat_coat_panel, Vector3(0.0, 0.0, -side_f * 14.0)))
		torso.add_child(_box(Vector3(0.11, 0.035, 0.18), Vector3(side_f * 0.235, 0.498, 0.0), mat_leather, Vector3(0.0, 0.0, -side_f * 20.0)))
		torso.add_child(_cyl(0.018, 0.018, 0.02, Vector3(side_f * 0.245, 0.51, 0.06), mat_brass, Vector3(0.0, 0.0, -side_f * 20.0), 8))

	# Cross-body leather belt (front + back diagonal straps + brass chest ring)
	torso.add_child(_box(Vector3(0.052, 0.54, 0.025), Vector3(0.0, 0.25, 0.122), mat_leather, Vector3(0.0, 0.0, 34.0)))
	torso.add_child(_box(Vector3(0.052, 0.54, 0.025), Vector3(0.0, 0.25, -0.122), mat_leather, Vector3(0.0, 0.0, -34.0)))
	torso.add_child(_box(Vector3(0.072, 0.052, 0.032), Vector3(-0.08, 0.36, 0.128), mat_brass, Vector3(0.0, 0.0, 34.0)))

	# --- 3. FLARED ANIMATED LONG COAT TAIL (cape_coat) ---
	# 5 faceted overlapping panels flaring around hips & back down to mid-calf
	cape_coat.add_child(_box(Vector3(0.28, 0.68, 0.032), Vector3(0.0, -0.34, -0.125), mat_coat, Vector3(11.0, 0.0, 0.0)))
	cape_coat.add_child(_box(Vector3(0.285, 0.028, 0.036), Vector3(0.0, -0.665, -0.19), mat_brass, Vector3(11.0, 0.0, 0.0)))

	for side_f: float in [-1.0, 1.0]:
		# Back-flank panel
		cape_coat.add_child(_box(Vector3(0.18, 0.66, 0.03), Vector3(side_f * 0.155, -0.33, -0.075), mat_coat, Vector3(8.0, -side_f * 32.0, side_f * 9.0)))
		cape_coat.add_child(_box(Vector3(0.185, 0.026, 0.034), Vector3(side_f * 0.195, -0.645, -0.115), mat_brass, Vector3(8.0, -side_f * 32.0, side_f * 9.0)))
		# Side-hip panel (leaves front knees open for crisp stride)
		cape_coat.add_child(_box(Vector3(0.03, 0.62, 0.16), Vector3(side_f * 0.195, -0.31, 0.03), mat_coat_panel, Vector3(-4.0, side_f * 14.0, side_f * 11.0)))

	# --- 4. ACCESSORIES: STRAPPED HIP NOTEBOOK + HANGING BRASS HIP LANTERN ---
	# Strapped Notebook on left hip (+X), tucked neatly behind arm swing
	var notebook: Node3D = Node3D.new()
	notebook.name = "HipNotebook"
	notebook.position = Vector3(0.188, -0.02, 0.115)
	notebook.rotation_degrees = Vector3(6.0, -28.0, -8.0)
	notebook.add_child(_box(Vector3(0.042, 0.20, 0.15), Vector3.ZERO, mat_leather))
	notebook.add_child(_box(Vector3(0.032, 0.185, 0.135), Vector3(0.008, 0.0, 0.008), mat_paper))
	notebook.add_child(_box(Vector3(0.046, 0.028, 0.156), Vector3(0.0, 0.04, 0.0), mat_brass))
	notebook.add_child(_box(Vector3(0.048, 0.055, 0.055), Vector3(0.004, -0.02, 0.0), mat_brass, Vector3(45.0, 0.0, 0.0)))
	# Strap connecting notebook to waist belt
	notebook.add_child(_box(Vector3(0.03, 0.08, 0.035), Vector3(-0.02, 0.11, -0.02), mat_leather, Vector3(0.0, 0.0, 18.0)))
	accessories.add_child(notebook)

	# Hanging Small Brass Hip Lantern on right-front hip (-X), clear of arm swing, with warm OmniLight3D
	_lantern_pivot = Node3D.new()
	_lantern_pivot.name = "HipLantern"
	_lantern_pivot.position = Vector3(-0.172, 0.02, 0.145)
	_lantern_pivot.scale = Vector3(0.86, 0.86, 0.86)
	_lantern_pivot.add_child(_box(Vector3(0.018, 0.05, 0.018), Vector3(0.0, -0.025, 0.0), mat_brass))
	_lantern_pivot.add_child(_cyl(0.032, 0.056, 0.035, Vector3(0.0, -0.062, 0.0), mat_brass, Vector3.ZERO, 6))
	_lantern_pivot.add_child(_cyl(0.042, 0.038, 0.095, Vector3(0.0, -0.125, 0.0), mat_lantern_glass, Vector3.ZERO, 6))
	_lantern_pivot.add_child(_cyl(0.054, 0.046, 0.025, Vector3(0.0, -0.182, 0.0), mat_copper, Vector3.ZERO, 6))
	# 4 brass lantern cage ribs
	for cage_i in 4:
		var ang: float = float(cage_i) * PI * 0.5 + PI * 0.25
		_lantern_pivot.add_child(_box(
			Vector3(0.011, 0.105, 0.011),
			Vector3(cos(ang) * 0.046, -0.125, sin(ang) * 0.046),
			mat_brass
		))

	hip_lantern_light = OmniLight3D.new()
	hip_lantern_light.name = "HipLanternLight"
	hip_lantern_light.position = Vector3(-0.04, -0.12, 0.14)
	hip_lantern_light.light_color = LANTERN_COLOR
	hip_lantern_light.light_energy = 1.35
	hip_lantern_light.omni_range = 6.2
	_lantern_pivot.add_child(hip_lantern_light)
	accessories.add_child(_lantern_pivot)

	# --- 5. ARTICULATED ARMS (left_arm = +X, right_arm = -X) ---
	for side_f: float in [-1.0, 1.0]:
		var arm_root: Node3D = left_arm if side_f > 0.0 else right_arm
		# Upper coat sleeve
		arm_root.add_child(_cyl(0.068, 0.058, 0.26, Vector3(0.0, -0.13, 0.0), mat_coat, Vector3.ZERO, 8))
		# Brass elbow strap
		arm_root.add_child(_cyl(0.064, 0.064, 0.035, Vector3(0.0, -0.26, 0.0), mat_leather, Vector3.ZERO, 8))
		# Forearm sleeve + brass cuff
		arm_root.add_child(_cyl(0.056, 0.050, 0.24, Vector3(0.0, -0.39, 0.01), mat_coat_panel, Vector3(-6.0, 0.0, 0.0), 8))
		arm_root.add_child(_cyl(0.056, 0.058, 0.04, Vector3(0.0, -0.495, 0.02), mat_brass, Vector3(-6.0, 0.0, 0.0), 8))
		# Faceted gloved hand
		arm_root.add_child(_box(Vector3(0.065, 0.055, 0.075), Vector3(0.0, -0.545, 0.025), mat_leather))
		arm_root.add_child(_box(Vector3(0.058, 0.055, 0.062), Vector3(0.0, -0.585, 0.028), mat_skin))

	# --- 6. ARTICULATED LEGS & LEATHER BOOTS (left_leg = +X, right_leg = -X) ---
	for side_f: float in [-1.0, 1.0]:
		var leg_root: Node3D = left_leg if side_f > 0.0 else right_leg
		# Thigh (dark trousers)
		leg_root.add_child(_cyl(0.084, 0.068, 0.42, Vector3(0.0, -0.21, 0.0), mat_trousers, Vector3.ZERO, 8))
		# Boot knee cuff
		leg_root.add_child(_cyl(0.078, 0.072, 0.065, Vector3(0.0, -0.44, 0.0), mat_leather, Vector3.ZERO, 8))
		# Boot shin shaft + two brass buckle straps
		leg_root.add_child(_cyl(0.070, 0.062, 0.34, Vector3(0.0, -0.62, 0.0), mat_boot, Vector3.ZERO, 8))
		leg_root.add_child(_cyl(0.074, 0.074, 0.024, Vector3(0.0, -0.53, 0.0), mat_brass, Vector3.ZERO, 8))
		leg_root.add_child(_cyl(0.070, 0.070, 0.024, Vector3(0.0, -0.68, 0.0), mat_brass, Vector3.ZERO, 8))
		# Boot foot & thick dark sole grounded cleanly at y = -0.88 (world y = 0.0)
		leg_root.add_child(_box(Vector3(0.115, 0.09, 0.22), Vector3(0.0, -0.815, 0.048), mat_boot))
		leg_root.add_child(_box(Vector3(0.122, 0.036, 0.235), Vector3(0.0, -0.862, 0.052), mat_sole))

	# --- 7. PLANAR FACETED ANIME HEAD + MESSY HAIR SPIKES + BRASS GOGGLES ---
	# Neck
	head.add_child(_cyl(0.052, 0.058, 0.11, Vector3(0.0, 0.04, 0.0), mat_skin, Vector3.ZERO, 8))

	# Planar faceted anime head mesh (NO smooth sphere!)
	var head_mi: MeshInstance3D = MeshInstance3D.new()
	head_mi.name = "FacetedAnimeHead"
	head_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	head_mi.position = Vector3(0.0, 0.19, 0.0)
	head_mi.scale = Vector3(1.06, 1.06, 1.06)
	head_mi.material_override = mat_face
	head.add_child(head_mi)

	# Stylized faceted ears
	head.add_child(_box(Vector3(0.028, 0.068, 0.042), Vector3(-0.132, 0.175, -0.01), mat_skin, Vector3(0.0, -14.0, -10.0)))
	head.add_child(_box(Vector3(0.028, 0.068, 0.042), Vector3(0.132, 0.175, -0.01), mat_skin, Vector3(0.0, 14.0, 10.0)))

	# Faceted hair crown & back skull cap (zero bald gaps from elevated or rear camera angles)
	head.add_child(_cyl(0.128, 0.152, 0.16, Vector3(0.0, 0.27, -0.025), mat_hair, Vector3(-12.0, 0.0, 0.0), 8))
	head.add_child(_box(Vector3(0.26, 0.22, 0.15), Vector3(0.0, 0.185, -0.082), mat_hair, Vector3(6.0, 0.0, 0.0)))
	head.add_child(_box(Vector3(0.20, 0.11, 0.10), Vector3(0.0, 0.095, -0.086), mat_hair, Vector3(14.0, 0.0, 0.0)))

	# Layered messy dark-brown anime hair spikes (forehead bangs, crown, temples, back)
	# Forehead bangs framing brow cleanly under goggles
	_add_hair_spike(head, 0.11, 0.058, 0.040, Vector3(0.0, 0.315, 0.118), Vector3(166.0, 0.0, -8.0), mat_hair)
	_add_hair_spike(head, 0.12, 0.060, 0.042, Vector3(-0.058, 0.312, 0.112), Vector3(162.0, -14.0, 16.0), mat_hair)
	_add_hair_spike(head, 0.12, 0.060, 0.042, Vector3(0.058, 0.312, 0.112), Vector3(162.0, 14.0, -16.0), mat_hair)
	_add_hair_spike(head, 0.11, 0.054, 0.038, Vector3(-0.102, 0.295, 0.088), Vector3(156.0, -30.0, 24.0), mat_hair)
	_add_hair_spike(head, 0.11, 0.054, 0.038, Vector3(0.102, 0.295, 0.088), Vector3(156.0, 30.0, -24.0), mat_hair)

	# Dynamic swept crown spikes bursting above & behind goggles
	_add_hair_spike(head, 0.20, 0.082, 0.068, Vector3(0.0, 0.325, -0.01), Vector3(-28.0, 4.0, 6.0), mat_hair)
	_add_hair_spike(head, 0.19, 0.078, 0.062, Vector3(-0.078, 0.315, 0.005), Vector3(-22.0, -18.0, 36.0), mat_hair)
	_add_hair_spike(head, 0.19, 0.078, 0.062, Vector3(0.078, 0.315, 0.005), Vector3(-22.0, 18.0, -36.0), mat_hair)
	_add_hair_spike(head, 0.18, 0.076, 0.060, Vector3(-0.115, 0.295, -0.035), Vector3(-34.0, -36.0, 56.0), mat_hair)
	_add_hair_spike(head, 0.18, 0.076, 0.060, Vector3(0.115, 0.295, -0.035), Vector3(-34.0, 36.0, -56.0), mat_hair)
	_add_hair_spike(head, 0.17, 0.074, 0.058, Vector3(0.025, 0.335, -0.065), Vector3(-52.0, -10.0, -14.0), mat_hair)

	# Side temple locks framing jaw
	_add_hair_spike(head, 0.15, 0.058, 0.046, Vector3(-0.132, 0.235, 0.042), Vector3(156.0, -64.0, 12.0), mat_hair)
	_add_hair_spike(head, 0.15, 0.058, 0.046, Vector3(0.132, 0.235, 0.042), Vector3(156.0, 64.0, -12.0), mat_hair)
	_add_hair_spike(head, 0.16, 0.066, 0.052, Vector3(-0.138, 0.225, -0.025), Vector3(-118.0, -78.0, 16.0), mat_hair)
	_add_hair_spike(head, 0.16, 0.066, 0.052, Vector3(0.138, 0.225, -0.025), Vector3(-118.0, 78.0, -16.0), mat_hair)

	# Swept nape & back spikes for rich rear silhouette
	_add_hair_spike(head, 0.19, 0.086, 0.062, Vector3(0.0, 0.245, -0.115), Vector3(-102.0, 0.0, 0.0), mat_hair)
	_add_hair_spike(head, 0.18, 0.078, 0.058, Vector3(-0.085, 0.235, -0.105), Vector3(-106.0, -28.0, 18.0), mat_hair)
	_add_hair_spike(head, 0.18, 0.078, 0.058, Vector3(0.085, 0.235, -0.105), Vector3(-106.0, 28.0, -18.0), mat_hair)
	_add_hair_spike(head, 0.15, 0.072, 0.050, Vector3(-0.05, 0.155, -0.118), Vector3(-135.0, -18.0, 10.0), mat_hair)
	_add_hair_spike(head, 0.15, 0.072, 0.050, Vector3(0.05, 0.155, -0.118), Vector3(-135.0, 18.0, -10.0), mat_hair)
	_add_hair_spike(head, 0.14, 0.076, 0.048, Vector3(0.0, 0.135, -0.115), Vector3(-152.0, 0.0, 0.0), mat_hair)

	# --- BRASS STEAMPUNK GOGGLES ON FOREHEAD ---
	var goggles: Node3D = Node3D.new()
	goggles.name = "SteampunkGoggles"
	goggles.position = Vector3(0.0, 0.296, 0.018)
	goggles.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	# Leather head strap band
	goggles.add_child(_cyl(0.154, 0.154, 0.044, Vector3(0.0, 0.0, -0.025), mat_leather, Vector3.ZERO, 12))
	# Central brass nose bridge & side strap rivets
	goggles.add_child(_box(Vector3(0.045, 0.022, 0.026), Vector3(0.0, 0.005, 0.132), mat_brass))
	for side_f: float in [-1.0, 1.0]:
		var gx: float = side_f * 0.068
		# Brass cylindrical goggle frame
		goggles.add_child(_cyl(0.052, 0.054, 0.052, Vector3(gx, 0.005, 0.125), mat_brass, Vector3(90.0, side_f * 14.0, 0.0), 12))
		# Copper inner rim ring
		goggles.add_child(_cyl(0.045, 0.045, 0.058, Vector3(gx, 0.005, 0.128), mat_copper, Vector3(90.0, side_f * 14.0, 0.0), 12))
		# Reflective teal-gold glass lens
		goggles.add_child(_cyl(0.039, 0.039, 0.062, Vector3(gx, 0.005, 0.130), mat_lens, Vector3(90.0, side_f * 14.0, 0.0), 12))
		# Side brass strap clasp
		goggles.add_child(_box(Vector3(0.024, 0.048, 0.048), Vector3(side_f * 0.148, 0.0, 0.015), mat_brass))
	head.add_child(goggles)


func _on_pose_update(_delta: float, _anim_time_sec: float) -> void:
	# Keep long coat tail flaring cleanly backward (-Z) on walk/dash without leg clipping
	if cape_coat != null:
		cape_coat.rotation.x = absf(cape_coat.rotation.x)


func _process(delta: float) -> void:
	super._process(delta)
	_lantern_time += delta
	if _lantern_pivot != null:
		# Subtle organic swing of hanging hip lantern
		_lantern_pivot.rotation.z = sin(_lantern_time * 3.1) * 0.06
		_lantern_pivot.rotation.x = cos(_lantern_time * 2.4) * 0.05
	if hip_lantern_light != null:
		hip_lantern_light.light_energy = 1.32 + sin(_lantern_time * 7.3) * 0.09 + cos(_lantern_time * 11.7) * 0.05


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
