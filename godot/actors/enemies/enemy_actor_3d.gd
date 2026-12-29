class_name EnemyActor3D
extends Node3D

## Stylized cel-shaded 3D Negative Frontal & Steampunk Boss actors for Chapter 1:
## - scrap-hound: riveted cel-shaded copper mechanical hound (Cortex Drill)
## - nf-syntax: cracked pale smiling porcelain faceted mask + 2 articulated stick legs
##              + orbiting memorized copper cubes that burst outward in Phase II
## - nf-shifter: tall skeletal neural-network ribcage/spine + glowing teal nodes linked by
##               brass synapse struts, dissolving into 3 orbiting cel-shaded cluster cores in Phase II
##
## Visuals are wrapped in VisualRigSlot (supports drop-in .glb replacement), shaded with
## stylized_toon_char.gdshader + #181014 outlines, micro vertex boil on Negative Frontal bosses,
## and 10 FPS Spider-Verse stepped pose animation strictly on the visuals while the actor root stays 60 FPS.

const STEP_FPS: float = 10.0

var enemy_id: String = "scrap-hound"
var phase_index: int = 0

var _rig_slot: VisualRigSlot = null
var _core_pivot: Node3D = null
var _orbit_ring: Node3D = null
var _phase2_clusters: Node3D = null
var _shifter_skeleton: Node3D = null
var _syntax_cubes: Array[Node3D] = []
var _hound_tail: Node3D = null
var _hound_jaw: Node3D = null
var _t: float = 0.0
var _step_accum: float = 0.0

static var _cached_syntax_tex: ImageTexture = null
static var _cached_octa_mesh: ArrayMesh = null


func _ready() -> void:
	_rig_slot = VisualRigSlot.new()
	_rig_slot.name = "BossRigSlot"
	add_child(_rig_slot)

	var model_key: String = _model_key_for(enemy_id)
	var boil: float = _boil_for(enemy_id)

	var fallback_rig: CharacterVisual3D = CharacterVisual3D.new()
	fallback_rig.name = "ProceduralBossRig"
	fallback_rig.pelvis.position = Vector3.ZERO
	fallback_rig.torso.position = Vector3.ZERO
	fallback_rig.left_leg.position = Vector3.ZERO
	fallback_rig.right_leg.position = Vector3.ZERO
	fallback_rig.idle_breath_amp = 0.0

	_core_pivot = Node3D.new()
	_core_pivot.name = "BossCorePivot"
	fallback_rig.accessories.add_child(_core_pivot)

	var boss_left_leg: Node3D = Node3D.new()
	boss_left_leg.name = "BossLeftLeg"
	_core_pivot.add_child(boss_left_leg)
	var boss_right_leg: Node3D = Node3D.new()
	boss_right_leg.name = "BossRightLeg"
	_core_pivot.add_child(boss_right_leg)

	_orbit_ring = Node3D.new()
	_orbit_ring.name = "OrbitRing"
	_orbit_ring.position = Vector3(0.0, 1.95, 0.0)
	fallback_rig.pelvis.add_child(_orbit_ring)

	_build_visual_into_rig(boss_left_leg, boss_right_leg, boil)

	_rig_slot.setup(model_key, fallback_rig, boil)
	_rig_slot.set_stepped_fps(STEP_FPS)


func _model_key_for(eid: String) -> String:
	match eid:
		"nf-syntax":
			return "nf_syntax"
		"nf-shifter":
			return "nf_shifter"
		_:
			return "scrap_hound"


func _boil_for(eid: String) -> float:
	match eid:
		"nf-syntax":
			return 0.018
		"nf-shifter":
			return 0.020
		_:
			return 0.0


func _build_visual_into_rig(left_leg_node: Node3D, right_leg_node: Node3D, boil: float) -> void:
	match enemy_id:
		"nf-syntax":
			var refs: Dictionary = build_syntax_visual(_core_pivot, left_leg_node, right_leg_node, _orbit_ring, boil)
			_syntax_cubes = refs.get("cubes", []) as Array[Node3D]
		"nf-shifter":
			var refs: Dictionary = build_shifter_visual(_core_pivot, _orbit_ring, boil)
			_shifter_skeleton = refs.get("skeleton", null) as Node3D
			_phase2_clusters = refs.get("phase2_clusters", null) as Node3D
		_:
			var refs: Dictionary = build_scrap_hound_visual(_core_pivot, left_leg_node, right_leg_node)
			_hound_tail = refs.get("tail", null) as Node3D
			_hound_jaw = refs.get("jaw", null) as Node3D


func enter_phase(new_phase: int) -> void:
	phase_index = new_phase
	if _rig_slot != null:
		_rig_slot.flash_tint(Color(0.92, 0.42, 1.0) if enemy_id == "nf-syntax" else Color(0.32, 0.96, 0.86), 0.28)
		_rig_slot.pop_squash(Vector3(1.24, 0.82, 1.24))

	if _core_pivot != null:
		var tw: Tween = create_tween()
		tw.tween_property(_core_pivot, "scale", Vector3(1.16, 1.16, 1.16), 0.35).set_trans(Tween.TRANS_BACK)

	if new_phase >= 1:
		if enemy_id == "nf-syntax":
			# Memorized copper cubes burst outward into erratic shattered orbit!
			for i: int in _syntax_cubes.size():
				var cube: Node3D = _syntax_cubes[i]
				if is_instance_valid(cube):
					var ang: float = float(i) * (TAU / float(maxi(1, _syntax_cubes.size())))
					var target_pos: Vector3 = Vector3(
						cos(ang) * 2.35,
						sin(float(i) * 1.9) * 0.65,
						sin(ang) * 2.35
					)
					var ctw: Tween = create_tween()
					ctw.tween_property(cube, "position", target_pos, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					ctw.parallel().tween_property(cube, "scale", Vector3(1.22, 1.22, 1.22), 0.35)
		elif enemy_id == "nf-shifter":
			# Dissolve skeletal ribcage core and unveil 3 orbiting cel-shaded cluster cores!
			if _shifter_skeleton != null:
				var stw: Tween = create_tween()
				stw.tween_property(_shifter_skeleton, "scale", Vector3(0.42, 0.55, 0.42), 0.42).set_trans(Tween.TRANS_QUAD)
			if _phase2_clusters != null:
				_phase2_clusters.visible = true
				_phase2_clusters.scale = Vector3(0.2, 0.2, 0.2)
				var ptw: Tween = create_tween()
				ptw.tween_property(_phase2_clusters, "scale", Vector3.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif _orbit_ring != null:
			_orbit_ring.scale = Vector3(1.45, 1.45, 1.45)


func play_hit_pop(strong: bool) -> void:
	if _rig_slot != null:
		_rig_slot.flash_tint(Color(1.0, 0.88, 0.48) if strong else Color(0.95, 0.48, 0.45), 0.16)
		_rig_slot.pop_squash(Vector3(1.25, 0.78, 1.25) if strong else Vector3(1.09, 0.93, 1.09))
		return
	if _core_pivot == null:
		return
	var base: Vector3 = Vector3(1.16, 1.16, 1.16) if phase_index >= 1 else Vector3.ONE
	_core_pivot.scale = base * (Vector3(1.25, 0.78, 1.25) if strong else Vector3(1.08, 0.94, 1.08))
	var tw: Tween = create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_core_pivot, "scale", base, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func spawn_callout(text: String, col: Color) -> void:
	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = col
	lbl.outline_modulate = Color(0.05, 0.03, 0.04)
	lbl.outline_size = 8
	lbl.font_size = 34
	lbl.pixel_size = 0.01
	add_child(lbl)
	lbl.position = Vector3(0.0, 2.75, 0.0)
	var tw: Tween = lbl.create_tween()
	tw.set_ignore_time_scale(true)
	tw.parallel().tween_property(lbl, "position:y", 4.15, 0.85).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.85)
	tw.tween_callback(lbl.queue_free)


func _process(delta: float) -> void:
	# 10 FPS Spider-Verse stepped quantized pose animation strictly on visuals; root stays 60 FPS!
	var step_dt: float = 1.0 / STEP_FPS
	_step_accum += delta
	if _step_accum < step_dt:
		return
	var consumed: float = floorf(_step_accum / step_dt) * step_dt
	_step_accum -= consumed
	_t += consumed

	if _core_pivot != null:
		match enemy_id:
			"nf-syntax":
				_core_pivot.position.y = sin(_t * 2.4) * 0.14
				_core_pivot.rotation.z = sin(_t * (1.8 if phase_index == 0 else 4.2)) * (0.07 if phase_index == 0 else 0.18)
				_core_pivot.rotation.y = sin(_t * 1.1) * 0.14
			"nf-shifter":
				_core_pivot.position.y = sin(_t * 2.1) * 0.18
				_core_pivot.rotation.y = sin(_t * 0.9) * 0.16
			_:
				# Scrap Hound predatory low mechanical idle bob
				_core_pivot.position.y = absf(sin(_t * 3.8)) * 0.06
				if _hound_tail != null:
					_hound_tail.rotation.y = sin(_t * 5.2) * 0.34
				if _hound_jaw != null:
					_hound_jaw.rotation.x = 0.08 + maxf(0.0, sin(_t * 2.8)) * 0.22

	if _orbit_ring != null:
		var spin: float = 1.55 if phase_index == 0 else 2.85
		_orbit_ring.rotate_y(consumed * spin)
		if enemy_id == "nf-syntax":
			for i: int in _syntax_cubes.size():
				var cube: Node3D = _syntax_cubes[i]
				if is_instance_valid(cube):
					cube.rotate_x(consumed * (1.2 if phase_index == 0 else 3.2))
					cube.rotate_z(consumed * (0.8 if phase_index == 0 else 2.6))
		elif enemy_id == "nf-shifter" and _phase2_clusters != null and _phase2_clusters.visible:
			_phase2_clusters.rotate_y(-consumed * 2.1)
			_phase2_clusters.position.y = 2.0 + sin(_t * 3.0) * 0.18


# ==============================================================================
# SHARED STATIC CEL-SHADED BOSS BUILDERS (reused by Ruang Mental altar effigies!)
# ==============================================================================

static func build_syntax_visual(
	body_parent: Node3D,
	left_leg_parent: Node3D,
	right_leg_parent: Node3D,
	orbit_parent: Node3D,
	boil: float = 0.018
) -> Dictionary:
	var shadow_col: Color = Color(0.14, 0.08, 0.22)
	var violet_rim: Color = Color(0.84, 0.38, 1.0)

	# Cracked pale smiling porcelain faceted mask (~1.45m tall centerpiece)
	var mask_tex: ImageTexture = make_syntax_mask_texture()
	var mask_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.96, 0.93, 0.87),
		shadow_col,
		violet_rim,
		0.022,
		boil,
		mask_tex,
		Color(0.68, 0.24, 0.92),
		0.22
	)
	var dark_limb_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.18, 0.11, 0.24),
		Color(0.08, 0.04, 0.12),
		violet_rim,
		0.018,
		boil * 0.85
	)
	var crown_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.66, 0.42, 0.26),
		shadow_col,
		Color(1.0, 0.82, 0.48),
		0.018,
		boil
	)
	var cube_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.64, 0.36, 0.22),
		shadow_col,
		Color(0.95, 0.62, 1.0),
		0.018,
		boil,
		null,
		Color(0.58, 0.20, 0.86),
		0.32
	)
	var glow_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.90, 0.52, 1.0),
		Color(0.45, 0.14, 0.68),
		Color(1.0, 0.85, 1.0),
		0.012,
		boil,
		null,
		Color(0.82, 0.30, 1.0),
		2.2
	)

	var mask_mi: MeshInstance3D = MeshInstance3D.new()
	mask_mi.name = "SyntaxPorcelainMask"
	mask_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	mask_mi.position = Vector3(0.0, 2.25, 0.0)
	mask_mi.scale = Vector3(4.6, 4.7, 4.1)
	mask_mi.material_override = mask_mat
	body_parent.add_child(mask_mi)

	# Geometric rigid collar / jagged memorized halo spikes framing the mask
	for i: int in 5:
		var ang: float = -0.78 + float(i) * 0.39
		var spike: MeshInstance3D = MeshInstance3D.new()
		spike.mesh = ToonCharMaterials.make_hair_spike_mesh(0.58 + (0.14 if i == 2 else 0.0), 0.20, 0.16)
		spike.position = Vector3(sin(ang) * 0.56, 2.86, -0.05)
		spike.rotation = Vector3(-0.18, 0.0, -ang * 0.95)
		spike.material_override = crown_mat if i % 2 == 0 else dark_limb_mat
		body_parent.add_child(spike)

	# Glowing violet core gem embedded in chin/collar hinge
	var gem: MeshInstance3D = MeshInstance3D.new()
	gem.mesh = make_octahedron_mesh(0.18)
	gem.position = Vector3(0.0, 1.48, 0.20)
	gem.material_override = glow_mat
	body_parent.add_child(gem)

	# 2 Long Articulated Stick Legs (upper femur + knee octahedron + needle shin)
	var leg_parents: Array[Node3D] = [left_leg_parent, right_leg_parent]
	for idx: int in 2:
		var lp: Node3D = leg_parents[idx]
		var sx: float = 1.0 if idx == 0 else -1.0
		var ox: float = sx * 0.36
		var femur: MeshInstance3D = _make_cyl(0.055, 0.042, 0.88, 6, dark_limb_mat)
		femur.position = Vector3(ox, 1.18, 0.0)
		femur.rotation = Vector3(0.12, 0.0, sx * 0.16)
		lp.add_child(femur)

		var knee: MeshInstance3D = MeshInstance3D.new()
		knee.mesh = make_octahedron_mesh(0.11)
		knee.position = Vector3(ox + sx * 0.09, 0.78, 0.07)
		knee.material_override = glow_mat
		lp.add_child(knee)

		var shin: MeshInstance3D = _make_cyl(0.042, 0.018, 0.84, 6, dark_limb_mat)
		shin.position = Vector3(ox + sx * 0.04, 0.38, 0.02)
		shin.rotation = Vector3(-0.10, 0.0, -sx * 0.10)
		lp.add_child(shin)

	# 6 Orbiting cel-shaded memorized copper cubes with glowing seam trim
	var cubes: Array[Node3D] = []
	for i: int in 6:
		var ang: float = float(i) * (TAU / 6.0)
		var holder: Node3D = Node3D.new()
		holder.position = Vector3(cos(ang) * 1.62, sin(float(i) * 1.1) * 0.22, sin(ang) * 1.62)
		orbit_parent.add_child(holder)

		var cube: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.36, 0.36, 0.36)
		cube.mesh = bm
		cube.material_override = cube_mat
		holder.add_child(cube)

		var band: MeshInstance3D = MeshInstance3D.new()
		var bbm: BoxMesh = BoxMesh.new()
		bbm.size = Vector3(0.39, 0.08, 0.39)
		band.mesh = bbm
		band.material_override = glow_mat
		holder.add_child(band)
		cubes.append(holder)

	return {"cubes": cubes}


static func build_shifter_visual(
	body_parent: Node3D,
	orbit_parent: Node3D,
	boil: float = 0.020
) -> Dictionary:
	var shadow_col: Color = Color(0.11, 0.08, 0.20)
	var teal_col: Color = Color(0.24, 0.90, 0.78)
	var violet_rim: Color = Color(0.62, 0.94, 0.96)

	var bone_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.20, 0.14, 0.28),
		shadow_col,
		violet_rim,
		0.020,
		boil
	)
	var brass_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.78, 0.60, 0.26),
		shadow_col,
		Color(1.0, 0.92, 0.66),
		0.015,
		boil * 0.85
	)
	var teal_node_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
		teal_col,
		Color(0.10, 0.32, 0.38),
		Color(0.85, 1.0, 0.98),
		0.016,
		boil,
		null,
		teal_col,
		1.95
	)

	var skeleton: Node3D = Node3D.new()
	skeleton.name = "ShifterSkeleton"
	body_parent.add_child(skeleton)

	# Tall segmented skeletal spine (6 vertebrae + floating neural skull crest)
	for v: int in 6:
		var vy: float = 0.65 + float(v) * 0.38
		var vert: MeshInstance3D = _make_cyl(0.14 - float(v) * 0.008, 0.16 - float(v) * 0.008, 0.28, 6, bone_mat)
		vert.position = Vector3(0.0, vy, -0.05 * sin(float(v) * 0.6))
		skeleton.add_child(vert)

	# Skeletal ribcage arches (4 pairs)
	for r: int in 4:
		var ry: float = 1.25 + float(r) * 0.32
		var spread: float = 0.56 + sin(float(r) * 0.85) * 0.20
		for sx: float in [-1.0, 1.0]:
			var rib_a: Vector3 = Vector3(0.0, ry, -0.04)
			var rib_mid: Vector3 = Vector3(sx * spread, ry + 0.06, 0.14)
			var rib_tip: Vector3 = Vector3(sx * (spread * 0.55), ry - 0.10, 0.42)
			add_synapse_strut(skeleton, rib_a, rib_mid, 0.055, bone_mat)
			add_synapse_strut(skeleton, rib_mid, rib_tip, 0.045, bone_mat)

	# Fractured neural skull crown at top of spine
	var skull: MeshInstance3D = MeshInstance3D.new()
	skull.mesh = ToonCharMaterials.make_faceted_head_mesh()
	skull.position = Vector3(0.0, 3.02, 0.06)
	skull.scale = Vector3(1.85, 2.05, 1.75)
	skull.material_override = bone_mat
	skeleton.add_child(skull)

	# Glowing teal neural-network nodes + brass synapse struts linking them
	var node_positions: Array[Vector3] = [
		Vector3(0.0, 3.04, 0.28),     # Forehead cortex core
		Vector3(-1.02, 2.38, 0.18),   # Left upper cluster node
		Vector3(1.02, 2.38, 0.18),    # Right upper cluster node
		Vector3(-0.84, 1.38, -0.14),  # Left lower cluster node
		Vector3(0.84, 1.38, -0.14),   # Right lower cluster node
		Vector3(0.0, 1.92, 0.38),     # Sternum central hub
	]
	for npos: Vector3 in node_positions:
		var nm: MeshInstance3D = MeshInstance3D.new()
		nm.mesh = make_octahedron_mesh(0.24)
		nm.position = npos
		nm.material_override = teal_node_mat
		skeleton.add_child(nm)

	# Brass synapse struts wiring the neural lattice
	var edges: Array = [
		[0, 1], [0, 2], [0, 5],
		[1, 5], [2, 5], [1, 3],
		[2, 4], [3, 5], [4, 5],
		[1, 2], [3, 4],
	]
	for edge: Array in edges:
		var a: Vector3 = node_positions[int(edge[0])]
		var b: Vector3 = node_positions[int(edge[1])]
		add_synapse_strut(skeleton, a, b, 0.032, brass_mat)

	# Subtle Phase I ambient data satellites on orbit_parent
	for i: int in 3:
		var ang: float = float(i) * (TAU / 3.0)
		var sat: MeshInstance3D = MeshInstance3D.new()
		sat.mesh = make_octahedron_mesh(0.16)
		sat.position = Vector3(cos(ang) * 1.48, 0.15 * sin(float(i) * 2.0), sin(ang) * 1.48)
		sat.material_override = teal_node_mat
		orbit_parent.add_child(sat)

	# Phase II: 3 distinct orbiting cel-shaded cluster cores (hidden until Phase II!)
	var p2_root: Node3D = Node3D.new()
	p2_root.name = "ShifterPhase2Clusters"
	p2_root.position = Vector3(0.0, 2.0, 0.0)
	p2_root.visible = false
	body_parent.add_child(p2_root)

	var cluster_cols: Array[Color] = [
		Color(0.24, 0.92, 0.80), # Cluster A: Teal
		Color(1.0, 0.78, 0.28),  # Cluster B: Amber Gold
		Color(0.84, 0.34, 0.98), # Cluster C: Violet
	]
	for c_idx: int in 3:
		var c_ang: float = float(c_idx) * (TAU / 3.0)
		var c_pivot: Node3D = Node3D.new()
		c_pivot.position = Vector3(cos(c_ang) * 1.55, (float(c_idx) - 1.0) * 0.35, sin(c_ang) * 1.55)
		p2_root.add_child(c_pivot)

		var c_col: Color = cluster_cols[c_idx]
		var c_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(
			c_col,
			shadow_col,
			Color.WHITE,
			0.020,
			boil,
			null,
			c_col,
			2.1
		)
		var core_m: MeshInstance3D = MeshInstance3D.new()
		core_m.mesh = make_octahedron_mesh(0.36)
		core_m.material_override = c_mat
		c_pivot.add_child(core_m)

		# 3 mini satellite points wired to each cluster centroid via brass struts
		for s_idx: int in 3:
			var s_ang: float = float(s_idx) * (TAU / 3.0) + float(c_idx) * 0.5
			var s_pos: Vector3 = Vector3(cos(s_ang) * 0.55, sin(s_ang * 1.5) * 0.25, sin(s_ang) * 0.55)
			var sat_m: MeshInstance3D = MeshInstance3D.new()
			sat_m.mesh = make_octahedron_mesh(0.12)
			sat_m.position = s_pos
			sat_m.material_override = c_mat
			c_pivot.add_child(sat_m)
			add_synapse_strut(c_pivot, Vector3.ZERO, s_pos, 0.022, brass_mat)

	return {
		"skeleton": skeleton,
		"phase2_clusters": p2_root,
	}


static func build_scrap_hound_visual(
	body_parent: Node3D,
	left_leg_parent: Node3D,
	right_leg_parent: Node3D
) -> Dictionary:
	var shadow_col: Color = Color(0.169, 0.118, 0.200)
	var rim_col: Color = Color(1.0, 0.84, 0.52)

	var mat_copper: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.64, 0.35, 0.20), shadow_col, rim_col, 0.018)
	var mat_iron: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.24, 0.22, 0.25), shadow_col, rim_col, 0.016)
	var mat_brass: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.82, 0.64, 0.28), shadow_col, Color(1.0, 0.94, 0.68), 0.015)
	var mat_visor: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(1.0, 0.80, 0.26),
		Color(0.55, 0.28, 0.08),
		Color(1.0, 0.95, 0.72),
		0.010,
		0.0,
		null,
		Color(1.0, 0.72, 0.18),
		2.5
	)

	# Riveted octagonal-feel copper chassis + iron spine plates
	var torso_box: MeshInstance3D = _make_box(Vector3(0.96, 0.64, 1.42), mat_copper)
	torso_box.position = Vector3(0.0, 0.88, 0.0)
	body_parent.add_child(torso_box)

	var shoulder_plate: MeshInstance3D = _make_box(Vector3(1.08, 0.44, 0.56), mat_iron)
	shoulder_plate.position = Vector3(0.0, 0.98, 0.36)
	body_parent.add_child(shoulder_plate)

	# Dorsal twin brass steam-boiler exhaust pipes
	for sx: float in [-0.26, 0.26]:
		var pipe: MeshInstance3D = _make_cyl(0.085, 0.095, 0.86, 6, mat_brass)
		pipe.position = Vector3(sx, 1.24, -0.10)
		pipe.rotation = Vector3(1.42, 0.0, 0.0)
		body_parent.add_child(pipe)

	# Angular hound head + glowing amber visor eye + angled copper ear fins
	var head_box: MeshInstance3D = _make_box(Vector3(0.58, 0.44, 0.62), mat_copper)
	head_box.position = Vector3(0.0, 1.12, 0.88)
	body_parent.add_child(head_box)

	var visor: MeshInstance3D = _make_box(Vector3(0.48, 0.16, 0.12), mat_visor)
	visor.position = Vector3(0.0, 1.16, 1.18)
	body_parent.add_child(visor)

	for sx: float in [-1.0, 1.0]:
		var ear: MeshInstance3D = MeshInstance3D.new()
		ear.mesh = ToonCharMaterials.make_hair_spike_mesh(0.32, 0.14, 0.12)
		ear.position = Vector3(sx * 0.24, 1.32, 0.72)
		ear.rotation = Vector3(-0.35, 0.0, -sx * 0.28)
		ear.material_override = mat_brass
		body_parent.add_child(ear)

	# Articulated lower jaw
	var jaw: Node3D = Node3D.new()
	jaw.position = Vector3(0.0, 0.94, 0.82)
	body_parent.add_child(jaw)
	var jaw_m: MeshInstance3D = _make_box(Vector3(0.46, 0.14, 0.48), mat_iron)
	jaw_m.position = Vector3(0.0, -0.04, 0.20)
	jaw.add_child(jaw_m)

	# 4 Mechanical Piston Legs (left side on left_leg_parent, right side on right_leg_parent)
	for side_i: int in 2:
		var lp: Node3D = left_leg_parent if side_i == 0 else right_leg_parent
		var sx: float = 1.0 if side_i == 0 else -1.0
		for lz: float in [0.46, -0.46]:
			var upper: MeshInstance3D = _make_box(Vector3(0.18, 0.44, 0.20), mat_iron)
			upper.position = Vector3(sx * 0.46, 0.62, lz)
			lp.add_child(upper)
			var piston: MeshInstance3D = _make_cyl(0.065, 0.055, 0.46, 6, mat_brass)
			piston.position = Vector3(sx * 0.46, 0.26, lz + 0.05)
			lp.add_child(piston)
			var paw: MeshInstance3D = _make_box(Vector3(0.22, 0.12, 0.28), mat_copper)
			paw.position = Vector3(sx * 0.46, 0.06, lz + 0.08)
			lp.add_child(paw)

	# Segmented brass whip-tail
	var tail: Node3D = Node3D.new()
	tail.position = Vector3(0.0, 1.02, -0.72)
	body_parent.add_child(tail)
	var tail_seg: MeshInstance3D = _make_cyl(0.045, 0.07, 0.58, 6, mat_brass)
	tail_seg.position = Vector3(0.0, 0.14, -0.22)
	tail_seg.rotation = Vector3(-1.05, 0.0, 0.0)
	tail.add_child(tail_seg)

	return {
		"tail": tail,
		"jaw": jaw,
	}


static func make_syntax_mask_texture() -> ImageTexture:
	if _cached_syntax_tex != null:
		return _cached_syntax_tex

	var w: int = 128
	var h: int = 128
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var porcelain: Color = Color(0.95, 0.92, 0.86, 1.0)
	var ink: Color = Color(0.094, 0.063, 0.078, 1.0)
	var violet: Color = Color(0.84, 0.34, 1.0, 1.0)
	var crack: Color = Color(0.22, 0.12, 0.26, 1.0)
	img.fill(porcelain)

	# Hollow dark eye sockets with eerie glowing violet pinprick irises
	for cx: int in [41, 87]:
		_fill_disc(img, cx, 56, 13, 10, ink)
		_fill_disc(img, cx, 56, 4, 4, violet)
		_fill_disc(img, cx, 56, 2, 2, Color.WHITE)

	# Wide eerie carved smiling mouth arc + stitch teeth marks
	for sx: int in range(32, 97):
		var u: float = (float(sx) - 64.0) / 32.0
		var sy: int = int(roundf(96.0 - (u * u) * 14.0))
		_draw_dot(img, sx, sy, 2, ink)
		if sx % 8 == 0:
			_draw_line(img, sx, sy - 5, sx, sy + 5, ink, 1)

	# Porcelain hairline cracks radiating from brow & right cheek
	_draw_line(img, 24, 16, 42, 42, crack, 1)
	_draw_line(img, 42, 42, 34, 52, crack, 1)
	_draw_line(img, 42, 42, 54, 48, crack, 1)
	_draw_line(img, 96, 68, 114, 88, crack, 1)
	_draw_line(img, 96, 68, 86, 84, crack, 1)
	_draw_line(img, 64, 14, 61, 34, crack, 1)

	# Clean corner for back/side UVs
	for y: int in 8:
		for x: int in 8:
			img.set_pixel(x, y, porcelain)

	_cached_syntax_tex = ImageTexture.create_from_image(img)
	return _cached_syntax_tex


static func make_octahedron_mesh(radius: float) -> ArrayMesh:
	if _cached_octa_mesh != null and is_equal_approx(radius, 0.24):
		return _cached_octa_mesh
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Vector3 = Vector3(0.0, radius * 1.25, 0.0)
	var bot: Vector3 = Vector3(0.0, -radius * 1.25, 0.0)
	var ring: Array[Vector3] = [
		Vector3(0.0, 0.0, radius),
		Vector3(radius, 0.0, 0.0),
		Vector3(0.0, 0.0, -radius),
		Vector3(-radius, 0.0, 0.0),
	]
	for i: int in 4:
		var ni: int = (i + 1) % 4
		_add_flat_tri(st, ring[i], ring[ni], top)
		_add_flat_tri(st, ring[ni], ring[i], bot)
	st.generate_normals()
	var m: ArrayMesh = st.commit()
	if is_equal_approx(radius, 0.24):
		_cached_octa_mesh = m
	return m


static func add_synapse_strut(parent: Node3D, a: Vector3, b: Vector3, thickness: float, mat: Material) -> MeshInstance3D:
	var diff: Vector3 = b - a
	var dist: float = diff.length()
	if dist < 0.002:
		return null
	var y_axis: Vector3 = diff / dist
	var ref: Vector3 = Vector3.RIGHT if absf(y_axis.y) > 0.95 else Vector3.UP
	var x_axis: Vector3 = ref.cross(y_axis).normalized()
	var z_axis: Vector3 = x_axis.cross(y_axis).normalized()

	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = thickness
	cm.bottom_radius = thickness
	cm.height = dist
	cm.radial_segments = 5
	cm.rings = 1
	mi.mesh = cm
	mi.basis = Basis(x_axis, y_axis, z_axis)
	mi.position = (a + b) * 0.5
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _add_flat_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var tri_center: Vector3 = (a + b + c) / 3.0
	var normal_cw: Vector3 = (c - a).cross(b - a)
	st.set_smooth_group(-1)
	if normal_cw.dot(tri_center) >= 0.0:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
	else:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)


static func _make_box(sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	return mi


static func _make_cyl(top_r: float, bot_r: float, h: float, segs: int, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	return mi


static func _fill_disc(img: Image, cx: int, cy: int, rx: int, ry: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var frx: float = maxf(1.0, float(rx))
	var fry: float = maxf(1.0, float(ry))
	for y: int in range(maxi(0, cy - ry), mini(h, cy + ry + 1)):
		var dy: float = float(y - cy) / fry
		for x: int in range(maxi(0, cx - rx), mini(w, cx + rx + 1)):
			var dx: float = float(x - cx) / frx
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, col)


static func _draw_dot(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y: int in range(maxi(0, cy - r), mini(h, cy + r + 1)):
		for x: int in range(maxi(0, cx - r), mini(w, cx + r + 1)):
			img.set_pixel(x, y, col)


static func _draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, r: int) -> void:
	var steps: int = maxi(absi(x1 - x0), absi(y1 - y0))
	if steps <= 0:
		_draw_dot(img, x0, y0, r, col)
		return
	for s: int in steps + 1:
		var t: float = float(s) / float(steps)
		var px: int = int(roundf(lerpf(float(x0), float(x1), t)))
		var py: int = int(roundf(lerpf(float(y0), float(y1), t)))
		_draw_dot(img, px, py, r, col)
