class_name RigBobSlayer
extends CharacterVisual3D

## Stylized 3D cel-shaded rig for Bob the Slayer (~2.0m tall lanky silhouette).
## Features:
## - Articulated tall hunter posture with slight forward slouch
## - Multi-panel faceted hooded patchwork cloak (charcoal, rusted burgundy, soot cloth)
## - Shadowed planar faceted face: 1 sharp normal eye + 1 emissive glowing violet eye (#7A2E8E)
## - Chipped scrap machete strapped at his hip
## - Idle breathing & slow cautious alley head scan

const VIOLET_EYE_COL: Color = Color(0.478, 0.180, 0.557) # #7A2E8E

var _eye_glint_mat: ShaderMaterial = null
var _face_mat: ShaderMaterial = null
var _eye_core_mi: MeshInstance3D = null
var _eye_flare_mi: MeshInstance3D = null
var _cloak_left: Node3D = null
var _cloak_right: Node3D = null
var _machete_pivot: Node3D = null


func set_portrait_expression(expression: String, mouth_open: float = 0.0, blink: bool = false) -> void:
	var expr: String = expression.to_lower()
	if _face_mat != null:
		var tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(
			Color(0.30, 0.36, 0.44),
			VIOLET_EYE_COL,
			Color(0.66, 0.56, 0.50),
			Color(0.12, 0.10, 0.13),
			true,
			expr,
			mouth_open,
			blink
		)
		_face_mat.set_shader_parameter("albedo_tex", tex)
	if _eye_core_mi != null and _eye_flare_mi != null:
		var sy: float = 0.25 if blink else (1.35 if expr == "surprised" else (0.70 if expr == "determined" or expr == "smile" else 1.0))
		_eye_core_mi.scale = Vector3(1.0, sy, 1.0)
		_eye_flare_mi.scale = Vector3(1.3 if expr == "determined" or expr == "surprised" else 0.9, 1.0, 1.0)
		if _eye_glint_mat != null:
			var energy: float = 1.1 if blink else (3.3 if expr == "determined" or expr == "surprised" else (1.9 if expr == "sad" else 2.55))
			_eye_glint_mat.set_shader_parameter("emission_energy", energy)


func _build_character_meshes() -> void:
	# Tall lanky ~2.0m proportions with slight forward hunter slouch
	pelvis.position = Vector3(0.0, 1.06, 0.0)
	torso.position = Vector3(0.0, 0.06, 0.0)
	torso.rotation = Vector3(0.13, 0.0, 0.0)
	head.position = Vector3(0.0, 0.65, 0.03)
	head.rotation = Vector3(-0.07, 0.0, 0.0)
	left_arm.position = Vector3(0.27, 0.54, 0.02)
	right_arm.position = Vector3(-0.27, 0.54, 0.02)
	left_leg.position = Vector3(0.115, 0.0, 0.0)
	right_leg.position = Vector3(-0.115, 0.0, 0.0)
	cape_coat.position = Vector3(0.0, 0.56, -0.06)

	idle_breath_amp = 0.015
	arm_swing_rad = 0.48
	leg_swing_rad = 0.62

	# Palette: mismatched patchwork dark charcoal, rusted burgundy, soot cloth, worn leather, scrap steel
	var shadow_col: Color = Color(0.145, 0.098, 0.188)
	var rim_warm: Color = Color(0.86, 0.68, 0.94)
	var mat_charcoal: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.15, 0.135, 0.17), shadow_col, rim_warm, 0.016)
	var mat_burgundy: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.39, 0.145, 0.175), shadow_col, Color(0.95, 0.62, 0.68), 0.016)
	var mat_soot: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.105, 0.095, 0.115), shadow_col, rim_warm, 0.015)
	var mat_leather: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.24, 0.16, 0.12), shadow_col, Color(0.85, 0.72, 0.55), 0.014)
	var mat_brass: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.76, 0.58, 0.26), shadow_col, Color(1.0, 0.90, 0.62), 0.012)
	var mat_steel: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.56, 0.58, 0.62), shadow_col, Color(0.88, 0.92, 0.98), 0.013)

	# --- PELVIS & LEGS (lanky hunter stance, ~1.06m leg length) ---
	_add_box(pelvis, Vector3(0.0, 0.02, 0.0), Vector3(0.32, 0.18, 0.22), mat_soot)
	# Utility scavenger belt + brass buckle
	_add_box(pelvis, Vector3(0.0, 0.07, 0.0), Vector3(0.36, 0.075, 0.25), mat_leather)
	_add_box(pelvis, Vector3(0.0, 0.07, 0.13), Vector3(0.09, 0.075, 0.03), mat_brass)

	for side_i: int in 2:
		var leg_root: Node3D = left_leg if side_i == 0 else right_leg
		# Lean thigh
		_add_taper_cyl(leg_root, Vector3(0.0, -0.26, 0.0), 0.078, 0.064, 0.52, 6, mat_soot)
		# Shin + ragged gaiter wrap
		_add_taper_cyl(leg_root, Vector3(0.0, -0.74, -0.01), 0.064, 0.056, 0.46, 6, mat_charcoal)
		_add_box(leg_root, Vector3(0.0, -0.58, 0.0), Vector3(0.13, 0.09, 0.13), mat_leather)
		# Tall angular scavenger boot
		_add_box(leg_root, Vector3(0.0, -0.99, 0.045), Vector3(0.13, 0.14, 0.26), mat_leather)
		_add_box(leg_root, Vector3(0.0, -0.94, 0.11), Vector3(0.11, 0.05, 0.08), mat_brass)

	# --- TORSO (lean broad-shouldered hunter chest + layered patchwork vest) ---
	_add_taper_cyl(torso, Vector3(0.0, 0.30, 0.0), 0.21, 0.15, 0.56, 6, mat_charcoal)
	# Patchwork diagonal chest panel (rusted burgundy) & soot cross-strap
	_add_box(torso, Vector3(0.06, 0.34, 0.105), Vector3(0.22, 0.32, 0.06), mat_burgundy, Vector3(0.0, 0.0, -0.14))
	_add_box(torso, Vector3(-0.07, 0.28, 0.11), Vector3(0.18, 0.26, 0.05), mat_soot, Vector3(0.0, 0.0, 0.12))
	_add_box(torso, Vector3(0.0, 0.33, 0.135), Vector3(0.07, 0.54, 0.03), mat_leather, Vector3(0.0, 0.0, 0.42))
	# High draped patchwork collar / scarf wrap around neck
	_add_taper_cyl(torso, Vector3(0.0, 0.56, 0.02), 0.18, 0.22, 0.16, 7, mat_burgundy)
	_add_box(torso, Vector3(-0.08, 0.54, 0.14), Vector3(0.18, 0.12, 0.09), mat_charcoal, Vector3(0.15, 0.18, -0.10))

	# --- ARMS (lanky sleeves + fingerless leather wraps) ---
	for side_i: int in 2:
		var arm_root: Node3D = left_arm if side_i == 0 else right_arm
		var sx: float = 1.0 if side_i == 0 else -1.0
		# Patchwork shoulder mantle cap
		_add_box(arm_root, Vector3(sx * 0.05, 0.04, 0.0), Vector3(0.20, 0.13, 0.22), mat_burgundy if side_i == 0 else mat_charcoal, Vector3(0.0, 0.0, -sx * 0.28))
		# Lean upper arm & slightly bent forearm
		_add_taper_cyl(arm_root, Vector3(sx * 0.02, -0.18, 0.0), 0.064, 0.052, 0.36, 6, mat_charcoal)
		_add_taper_cyl(arm_root, Vector3(sx * 0.02, -0.49, 0.04), 0.054, 0.046, 0.32, 6, mat_soot, Vector3(-0.18, 0.0, 0.0))
		# Forearm leather cuff + gloved hand
		_add_box(arm_root, Vector3(sx * 0.02, -0.58, 0.07), Vector3(0.105, 0.12, 0.105), mat_leather, Vector3(-0.18, 0.0, 0.0))
		_add_box(arm_root, Vector3(sx * 0.02, -0.69, 0.09), Vector3(0.085, 0.11, 0.095), mat_leather)

	# --- FACETED PLANAR HEAD + SHADOWED HOOD + GLOWING VIOLET EYE ---
	var head_mi: MeshInstance3D = MeshInstance3D.new()
	head_mi.name = "BobFacetedHead"
	head_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	head_mi.position = Vector3(0.0, 0.15, 0.0)
	head_mi.scale = Vector3(1.02, 1.06, 1.02)
	var face_tex: ImageTexture = ToonCharMaterials.make_anime_face_texture(
		Color(0.30, 0.36, 0.44), # Left normal sharp steel-slate eye
		VIOLET_EYE_COL,          # Right glowing violet eye (#7A2E8E)
		Color(0.66, 0.56, 0.50), # Hood-shadowed skin tone
		Color(0.12, 0.10, 0.13), # Dark brow
		true                     # Glow right eye
	)
	var face_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.88, 0.84, 0.86),
		Color(0.12, 0.07, 0.16),
		Color(0.68, 0.44, 0.88),
		0.013,
		0.0,
		face_tex
	)
	_face_mat = face_mat
	head_mi.material_override = face_mat
	head.add_child(head_mi)

	# Emissive Glowing Violet Eye (#7A2E8E) piercing the hood shadow!
	_eye_glint_mat = ToonCharMaterials.make_toon_material(
		VIOLET_EYE_COL.lightened(0.18),
		VIOLET_EYE_COL,
		Color(0.85, 0.42, 1.0),
		0.0,
		0.0,
		null,
		VIOLET_EYE_COL.lightened(0.14),
		2.55
	)
	var eye_core: MeshInstance3D = MeshInstance3D.new()
	var eye_box: BoxMesh = BoxMesh.new()
	eye_box.size = Vector3(0.032, 0.024, 0.018)
	eye_core.mesh = eye_box
	eye_core.position = Vector3(0.044, 0.163, 0.137)
	eye_core.material_override = _eye_glint_mat
	_eye_core_mi = eye_core
	head.add_child(eye_core)

	# Crisp violet glint cross-sparkle over the glowing eye
	var eye_flare: MeshInstance3D = MeshInstance3D.new()
	var flare_box: BoxMesh = BoxMesh.new()
	flare_box.size = Vector3(0.068, 0.008, 0.010)
	eye_flare.mesh = flare_box
	eye_flare.position = Vector3(0.044, 0.163, 0.142)
	eye_flare.material_override = _eye_glint_mat
	_eye_flare_mi = eye_flare
	head.add_child(eye_flare)

	# Dark tousled hair spikes peeking beneath the front hood rim
	var mat_hair: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.11, 0.09, 0.12), shadow_col, rim_warm, 0.010)
	for hdata: Array in [
		[Vector3(-0.075, 0.25, 0.10), Vector3(2.45, 0.15, 0.35), 0.13, 0.06, 0.05],
		[Vector3(-0.015, 0.26, 0.12), Vector3(2.55, 0.0, 0.12), 0.11, 0.055, 0.045],
		[Vector3(0.065, 0.25, 0.09), Vector3(2.38, -0.20, -0.30), 0.10, 0.05, 0.045],
	]:
		var spike: MeshInstance3D = MeshInstance3D.new()
		spike.mesh = ToonCharMaterials.make_hair_spike_mesh(float(hdata[2]), float(hdata[3]), float(hdata[4]))
		spike.position = hdata[0]
		spike.rotation = hdata[1]
		spike.material_override = mat_hair
		head.add_child(spike)

	# Multi-panel Faceted Patchwork Hood (deep brow shadow overhang + rear peak)
	var hood_root: Node3D = Node3D.new()
	hood_root.name = "FacetedHood"
	hood_root.position = Vector3(0.0, 0.15, 0.0)
	head.add_child(hood_root)

	# Peaked faceted hunter hood gable (angled left/right cowl planes + shadow brow beak)
	_add_box(hood_root, Vector3(0.095, 0.190, 0.020), Vector3(0.22, 0.065, 0.38), mat_charcoal, Vector3(0.14, 0.0, -0.34))
	_add_box(hood_root, Vector3(-0.095, 0.190, 0.020), Vector3(0.22, 0.065, 0.38), mat_soot, Vector3(0.14, 0.0, 0.34))
	_add_box(hood_root, Vector3(0.0, 0.162, 0.195), Vector3(0.24, 0.042, 0.10), mat_charcoal, Vector3(0.42, 0.0, 0.0))
	# Asymmetric patchwork hood side panels (left burgundy, right soot)
	_add_box(hood_root, Vector3(0.162, 0.01, 0.01), Vector3(0.065, 0.33, 0.35), mat_burgundy, Vector3(0.06, -0.10, -0.14))
	_add_box(hood_root, Vector3(-0.162, 0.01, 0.01), Vector3(0.065, 0.33, 0.35), mat_soot, Vector3(0.06, 0.10, 0.14))
	# Rear hood drape + pointed hunter hood tail
	_add_box(hood_root, Vector3(0.0, 0.03, -0.165), Vector3(0.34, 0.34, 0.08), mat_charcoal, Vector3(-0.14, 0.0, 0.0))
	var hood_peak: MeshInstance3D = MeshInstance3D.new()
	hood_peak.mesh = ToonCharMaterials.make_hair_spike_mesh(0.28, 0.24, 0.22)
	hood_peak.position = Vector3(0.0, 0.16, -0.13)
	hood_peak.rotation = Vector3(-1.35, 0.0, 0.0)
	hood_peak.material_override = mat_burgundy
	hood_root.add_child(hood_peak)

	# --- LAYERED RAGGED PATCHWORK CLOAK (on cape_coat pivot) ---
	# Center long charcoal spine cloak panel
	_add_box(cape_coat, Vector3(0.0, -0.46, -0.11), Vector3(0.46, 0.94, 0.06), mat_charcoal, Vector3(0.09, 0.0, 0.0))
	# Patchwork lower hem ragged strips
	_add_box(cape_coat, Vector3(-0.11, -0.98, -0.16), Vector3(0.18, 0.28, 0.05), mat_burgundy, Vector3(0.14, 0.0, 0.08))
	_add_box(cape_coat, Vector3(0.10, -1.04, -0.17), Vector3(0.20, 0.34, 0.05), mat_soot, Vector3(0.16, 0.0, -0.06))
	# Left & right shoulder-draped tattered cloak wings
	_cloak_left = Node3D.new()
	_cloak_left.position = Vector3(0.22, -0.04, -0.02)
	cape_coat.add_child(_cloak_left)
	_add_box(_cloak_left, Vector3(0.05, -0.36, -0.05), Vector3(0.22, 0.76, 0.06), mat_burgundy, Vector3(0.08, -0.28, -0.09))
	_add_box(_cloak_left, Vector3(0.06, -0.78, -0.09), Vector3(0.17, 0.26, 0.045), mat_charcoal, Vector3(0.14, -0.25, -0.12))

	_cloak_right = Node3D.new()
	_cloak_right.position = Vector3(-0.22, -0.04, -0.02)
	cape_coat.add_child(_cloak_right)
	_add_box(_cloak_right, Vector3(-0.05, -0.40, -0.05), Vector3(0.22, 0.84, 0.06), mat_soot, Vector3(0.08, 0.28, 0.09))
	_add_box(_cloak_right, Vector3(-0.07, -0.86, -0.10), Vector3(0.16, 0.28, 0.045), mat_burgundy, Vector3(0.16, 0.22, 0.14))

	# Brass cloak clasp pins at collarbone
	_add_box(accessories, Vector3(0.11, 0.48, 0.13), Vector3(0.055, 0.055, 0.04), mat_brass)
	_add_box(accessories, Vector3(-0.11, 0.48, 0.13), Vector3(0.055, 0.055, 0.04), mat_brass)

	# --- CHIPPED SCRAP MACHETE STRAPPED AT HIP ---
	_machete_pivot = Node3D.new()
	_machete_pivot.name = "ScrapMachete"
	_machete_pivot.position = Vector3(-0.22, 0.02, -0.02)
	_machete_pivot.rotation = Vector3(-0.55, 0.12, 0.22)
	pelvis.add_child(_machete_pivot)

	# Leather hip loop & wrapped grip + iron crossguard
	_add_box(_machete_pivot, Vector3(0.0, 0.06, 0.0), Vector3(0.06, 0.12, 0.09), mat_leather)
	_add_taper_cyl(_machete_pivot, Vector3(0.0, 0.16, 0.0), 0.028, 0.032, 0.22, 6, mat_leather)
	_add_box(_machete_pivot, Vector3(0.0, 0.04, 0.0), Vector3(0.045, 0.035, 0.14), mat_brass)
	# Heavy chipped broad scrap blade (segmented for notched silhouette)
	_add_box(_machete_pivot, Vector3(0.0, -0.22, 0.01), Vector3(0.026, 0.46, 0.105), mat_steel)
	_add_box(_machete_pivot, Vector3(0.0, -0.54, 0.025), Vector3(0.024, 0.24, 0.135), mat_steel, Vector3(-0.08, 0.0, 0.0))
	# Chipped dark notch accent & bevel spine
	_add_box(_machete_pivot, Vector3(0.0, -0.34, -0.04), Vector3(0.030, 0.62, 0.028), mat_soot)
	# Rivet bolts along blade heel
	_add_box(_machete_pivot, Vector3(0.0, -0.05, 0.0), Vector3(0.036, 0.03, 0.03), mat_brass)
	_add_box(_machete_pivot, Vector3(0.0, -0.14, 0.0), Vector3(0.036, 0.03, 0.03), mat_brass)


func _on_pose_update(_delta: float, anim_time_sec: float) -> void:
	# Slow cautious alley head scan when standing watch
	var scan_yaw: float = sin(anim_time_sec * 0.68) * 0.28 + sin(anim_time_sec * 1.65) * 0.05
	var scan_pitch: float = sin(anim_time_sec * 0.95) * 0.04
	head.rotation.y += scan_yaw
	head.rotation.x += scan_pitch
	head.rotation.z += -scan_yaw * 0.16

	# Subtle alley breeze on ragged patchwork cloak panels & hip machete
	var gust: float = sin(anim_time_sec * 2.1) * 0.045 + sin(anim_time_sec * 4.3) * 0.018
	if _cloak_left != null:
		_cloak_left.rotation.z = -0.04 + gust
	if _cloak_right != null:
		_cloak_right.rotation.z = 0.04 - gust * 0.85
	if _machete_pivot != null:
		_machete_pivot.rotation.z = 0.22 + sin(anim_time_sec * 1.4) * 0.025

	# Subtle violet eye pulse piercing the hood shadow
	if _eye_glint_mat != null:
		_eye_glint_mat.set_shader_parameter("emission_energy", 2.45 + sin(anim_time_sec * 3.2) * 0.45)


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
