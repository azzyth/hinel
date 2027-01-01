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
var _sludge_spikes: Array[Node3D] = []
var _leakage_mask_node: Node3D = null
var _leakage_vortex_ring: Node3D = null
var _briar_branches: Array[Node3D] = []
var _splinter_masks: Array[Node3D] = []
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
		"nf-sludge-mire":
			return "nf_sludge_mire"
		"nf-leakage-illusionist":
			return "nf_leakage_illusionist"
		"nf-briar-judge":
			return "nf_briar_judge"
		"nf-splintered-self":
			return "nf_splintered_self"
		"nf-salt-briar":
			return "nf_salt_briar"
		"nf-gust-ram":
			return "nf_gust_ram"
		"nf-cinder-sentinel":
			return "nf_cinder_sentinel"
		"nf-overshoot-stag":
			return "nf_overshoot_stag"
		"nf-vanishing-wraith":
			return "nf_vanishing_wraith"
		"nf-false-positive-phantom":
			return "nf_false_positive_phantom"
		"nf-furnace-warden":
			return "nf_furnace_warden"
		"nf-memory-echo":
			return "nf_memory_echo"
		"mc-negafront":
			return "mc_negafront"
		_:
			return "scrap_hound"


func _boil_for(eid: String) -> float:
	match eid:
		"nf-syntax":
			return 0.018
		"nf-shifter":
			return 0.020
		"nf-sludge-mire":
			return 0.019
		"nf-leakage-illusionist":
			return 0.021
		"nf-briar-judge":
			return 0.017
		"nf-splintered-self":
			return 0.020
		"nf-salt-briar":
			return 0.010
		"nf-gust-ram":
			return 0.010
		"nf-cinder-sentinel":
			return 0.011
		"nf-overshoot-stag":
			return 0.017
		"nf-vanishing-wraith":
			return 0.022
		"nf-false-positive-phantom":
			return 0.019
		"nf-furnace-warden":
			return 0.018
		"nf-memory-echo":
			return 0.014
		"mc-negafront":
			return 0.024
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
		"nf-sludge-mire":
			var refs: Dictionary = build_sludge_mire_visual(_core_pivot, _orbit_ring, boil)
			_sludge_spikes = refs.get("spikes", []) as Array[Node3D]
		"nf-leakage-illusionist":
			var refs: Dictionary = build_leakage_illusionist_visual(_core_pivot, _orbit_ring, boil)
			_leakage_mask_node = refs.get("mask_node", null) as Node3D
			_leakage_vortex_ring = refs.get("vortex_ring", null) as Node3D
		"nf-briar-judge":
			var brefs: Dictionary = build_briar_judge_visual(_core_pivot, _orbit_ring, boil)
			_briar_branches = brefs.get("branches", []) as Array[Node3D]
		"nf-splintered-self":
			var srefs: Dictionary = build_splintered_self_visual(_core_pivot, _orbit_ring, boil)
			_splinter_masks = srefs.get("masks", []) as Array[Node3D]
		"nf-salt-briar":
			build_salt_briar_visual(_core_pivot, boil)
		"nf-gust-ram":
			build_gust_ram_visual(_core_pivot, boil)
		"nf-cinder-sentinel":
			build_cinder_sentinel_visual(_core_pivot, boil)
		"nf-overshoot-stag":
			build_overshoot_stag_visual(_core_pivot, _orbit_ring, boil)
		"nf-vanishing-wraith":
			build_vanishing_wraith_visual(_core_pivot, _orbit_ring, boil)
		"nf-false-positive-phantom":
			build_false_positive_phantom_visual(_core_pivot, _orbit_ring, boil)
		"nf-furnace-warden":
			build_furnace_warden_visual(_core_pivot, _orbit_ring, boil)
		"nf-memory-echo":
			build_memory_echo_visual(_core_pivot, boil)
		"mc-negafront":
			build_mc_negafront_visual(_core_pivot, _orbit_ring, boil)
		_:
			var refs: Dictionary = build_scrap_hound_visual(_core_pivot, left_leg_node, right_leg_node)
			_hound_tail = refs.get("tail", null) as Node3D
			_hound_jaw = refs.get("jaw", null) as Node3D


func enter_phase(new_phase: int) -> void:
	phase_index = new_phase
	if _rig_slot != null:
		var flash_col: Color = Color(0.32, 0.96, 0.86)
		if enemy_id == "nf-syntax":
			flash_col = Color(0.92, 0.42, 1.0)
		elif enemy_id == "nf-sludge-mire":
			flash_col = Color(1.0, 0.56, 0.20)
		_rig_slot.flash_tint(flash_col, 0.28)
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
		elif enemy_id == "nf-sludge-mire":
			# Jagged outlier crystal spikes burst outward from the corroded cargo hull!
			for i: int in _sludge_spikes.size():
				var sp: Node3D = _sludge_spikes[i]
				if is_instance_valid(sp):
					var ang: float = float(i) * (TAU / float(maxi(1, _sludge_spikes.size())))
					var target_pos: Vector3 = Vector3(
						cos(ang) * 2.30,
						sin(float(i) * 1.7) * 0.58,
						sin(ang) * 2.30
					)
					var stw2: Tween = create_tween()
					stw2.tween_property(sp, "position", target_pos, 0.40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					stw2.parallel().tween_property(sp, "scale", Vector3(1.38, 1.38, 1.38), 0.36)
		elif enemy_id == "nf-leakage-illusionist":
			# Unveil surging Backflow Surge vortex ring around the figure!
			if _leakage_vortex_ring != null:
				_leakage_vortex_ring.visible = true
				_leakage_vortex_ring.scale = Vector3(0.2, 0.2, 0.2)
				var vtw: Tween = create_tween()
				vtw.tween_property(_leakage_vortex_ring, "scale", Vector3.ONE, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif enemy_id == "nf-briar-judge":
			# Infinite Branch overgrowth flares outward dramatically!
			for i: int in _briar_branches.size():
				var br: Node3D = _briar_branches[i]
				if is_instance_valid(br):
					var btw: Tween = create_tween()
					btw.tween_property(br, "scale", Vector3(1.42, 1.48, 1.42), 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif enemy_id == "nf-splintered-self":
			# 3 conflicting masks fan wide outward across Canopy Vote!
			for i: int in _splinter_masks.size():
				var mk: Node3D = _splinter_masks[i]
				if is_instance_valid(mk):
					var ang_m: float = float(i) * (TAU / 3.0)
					var mtw: Tween = create_tween()
					mtw.tween_property(mk, "position", Vector3(cos(ang_m) * 1.95, 0.45 + float(i) * 0.2, sin(ang_m) * 1.95), 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif enemy_id == "mc-negafront":
			if _orbit_ring != null:
				var sc: float = 1.0 + float(new_phase) * 0.22
				_orbit_ring.scale = Vector3(sc, sc, sc)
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
			"nf-sludge-mire":
				_core_pivot.position.y = sin(_t * 1.9) * 0.08
				_core_pivot.rotation.z = sin(_t * (1.5 if phase_index == 0 else 3.4)) * (0.05 if phase_index == 0 else 0.11)
			"nf-leakage-illusionist":
				_core_pivot.position.y = sin(_t * 2.2) * 0.16
				_core_pivot.rotation.y = sin(_t * 1.0) * 0.12
				if _leakage_mask_node != null:
					_leakage_mask_node.rotate_y(consumed * (1.1 if phase_index == 0 else 2.5))
				if _leakage_vortex_ring != null and _leakage_vortex_ring.visible:
					_leakage_vortex_ring.rotate_y(-consumed * 2.8)
			"nf-briar-judge":
				_core_pivot.position.y = sin(_t * 1.8) * 0.08
				_core_pivot.rotation.z = sin(_t * (1.4 if phase_index == 0 else 3.2)) * 0.06
			"nf-splintered-self":
				_core_pivot.position.y = sin(_t * 2.4) * 0.18
				for i: int in _splinter_masks.size():
					var mk: Node3D = _splinter_masks[i]
					if is_instance_valid(mk):
						mk.rotate_y(consumed * (1.4 if phase_index == 0 else 3.0) * (1.0 if i % 2 == 0 else -1.0))
			"nf-salt-briar":
				_core_pivot.position.y = absf(sin(_t * 3.4)) * 0.10
				_core_pivot.rotation.y = sin(_t * 2.0) * 0.28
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
		elif enemy_id == "nf-sludge-mire":
			for i: int in _sludge_spikes.size():
				var sp: Node3D = _sludge_spikes[i]
				if is_instance_valid(sp):
					sp.rotate_y(consumed * (1.0 if phase_index == 0 else 2.4))
					sp.rotate_x(consumed * (0.5 if phase_index == 0 else 1.8))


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


static func build_sludge_mire_visual(
	body_parent: Node3D,
	orbit_parent: Node3D,
	boil: float = 0.019
) -> Dictionary:
	var shadow_col: Color = Color(0.12, 0.09, 0.16)
	var amber_rim: Color = Color(1.0, 0.72, 0.30)
	var brine_rim: Color = Color(0.45, 0.88, 0.82)

	var mat_hull: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.20, 0.25, 0.24), shadow_col, brine_rim, 0.020, boil
	)
	var mat_rust: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.42, 0.23, 0.15), shadow_col, amber_rim, 0.018, boil
	)
	var mat_sludge: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.13, 0.30, 0.28), shadow_col, brine_rim, 0.016, boil, null, Color(0.16, 0.48, 0.42), 0.28
	)
	var mat_brass_corroded: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.56, 0.44, 0.22), shadow_col, amber_rim, 0.016, boil * 0.85
	)
	var core_tex: ImageTexture = make_sludge_core_texture_expr("neutral", 0.0, false)
	var mat_core: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color.WHITE,
		Color(0.32, 0.14, 0.06),
		amber_rim,
		0.018,
		boil,
		core_tex,
		Color(0.95, 0.56, 0.14),
		0.72
	)
	var mat_spike: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.94, 0.38, 0.18),
		Color(0.38, 0.10, 0.08),
		Color(1.0, 0.86, 0.44),
		0.016,
		boil,
		null,
		Color(0.96, 0.44, 0.16),
		1.85
	)

	# Heavy corroded cargo-plate legs / hull anchors
	for sx: float in [-1.0, 1.0]:
		var leg: MeshInstance3D = _make_box(Vector3(0.46, 0.85, 0.54), mat_hull)
		leg.position = Vector3(sx * 0.54, 0.44, 0.0)
		leg.rotation = Vector3(0.0, sx * 0.12, -sx * 0.08)
		body_parent.add_child(leg)

		var foot: MeshInstance3D = _make_box(Vector3(0.54, 0.24, 0.68), mat_rust)
		foot.position = Vector3(sx * 0.58, 0.12, 0.08)
		body_parent.add_child(foot)

	# Bulky asymmetrical corroded cargo-plate hull frame around hollow NaN cavity
	var lower_hull: MeshInstance3D = _make_box(Vector3(1.62, 0.62, 1.06), mat_hull)
	lower_hull.position = Vector3(0.0, 1.06, -0.04)
	body_parent.add_child(lower_hull)

	var back_plate: MeshInstance3D = _make_box(Vector3(1.76, 1.24, 0.48), mat_rust)
	back_plate.position = Vector3(0.0, 1.82, -0.36)
	body_parent.add_child(back_plate)

	for sx: float in [-1.0, 1.0]:
		var flank: MeshInstance3D = _make_box(Vector3(0.48, 1.12, 0.96), mat_rust if sx < 0.0 else mat_hull)
		flank.position = Vector3(sx * 0.72, 1.84, 0.04)
		flank.rotation = Vector3(0.08 * sx, -sx * 0.18, sx * 0.12)
		body_parent.add_child(flank)

		var shoulder: MeshInstance3D = _make_box(Vector3(0.72, 0.42, 0.86), mat_hull if sx < 0.0 else mat_rust)
		shoulder.position = Vector3(sx * 0.78, 2.38, -0.02)
		shoulder.rotation = Vector3(0.0, 0.0, -sx * 0.22)
		body_parent.add_child(shoulder)

		# Salt-corroded cargo hatch bars & dripping brine vents
		var vent: MeshInstance3D = _make_cyl(0.11, 0.14, 0.56, 6, mat_brass_corroded)
		vent.position = Vector3(sx * 0.64, 2.66, -0.18)
		vent.rotation = Vector3(-0.24, 0.0, -sx * 0.26)
		body_parent.add_child(vent)

		var sludge_drip: MeshInstance3D = _make_box(Vector3(0.30, 0.52, 0.22), mat_sludge)
		sludge_drip.position = Vector3(sx * 0.50, 1.24, 0.42)
		sludge_drip.rotation = Vector3(0.12, 0.0, sx * 0.08)
		body_parent.add_child(sludge_drip)

	# Upper lintel cargo beam crowning the hollow core
	var lintel: MeshInstance3D = _make_box(Vector3(1.52, 0.32, 0.66), mat_hull)
	lintel.position = Vector3(0.0, 2.48, 0.04)
	lintel.rotation = Vector3(0.0, 0.0, -0.06)
	body_parent.add_child(lintel)

	# Glowing brine-amber NaN hollow core centered at y = 1.90 for clear combat & portrait framing
	var core_mi: MeshInstance3D = MeshInstance3D.new()
	core_mi.name = "SludgeNanCore"
	core_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	core_mi.position = Vector3(0.0, 1.90, 0.18)
	core_mi.scale = Vector3(2.85, 2.75, 2.45)
	core_mi.material_override = mat_core
	body_parent.add_child(core_mi)

	# 8 Jagged outlier crystal spikes around orbit_parent (tucked in Phase I, burst outward in Phase II!)
	var spikes: Array[Node3D] = []
	for i: int in 8:
		var ang: float = float(i) * (TAU / 8.0)
		var holder: Node3D = Node3D.new()
		holder.position = Vector3(cos(ang) * 1.18, sin(float(i) * 1.4) * 0.36, sin(ang) * 1.18)
		orbit_parent.add_child(holder)

		var spike_mi: MeshInstance3D = MeshInstance3D.new()
		spike_mi.mesh = ToonCharMaterials.make_hair_spike_mesh(0.66, 0.24, 0.22)
		spike_mi.rotation = Vector3(0.45, -ang, 1.25)
		spike_mi.material_override = mat_spike
		holder.add_child(spike_mi)
		spikes.append(holder)

	return {
		"core": core_mi,
		"spikes": spikes,
	}


static func build_leakage_illusionist_visual(
	body_parent: Node3D,
	orbit_parent: Node3D,
	boil: float = 0.021
) -> Dictionary:
	var shadow_col: Color = Color(0.10, 0.11, 0.22)
	var teal_rim: Color = Color(0.32, 0.98, 0.90)
	var brass_rim: Color = Color(1.0, 0.88, 0.54)

	var mat_teal_robe: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.09, 0.24, 0.28), shadow_col, teal_rim, 0.020, boil
	)
	var mat_brass: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.82, 0.64, 0.26), shadow_col, brass_rim, 0.017, boil * 0.9
	)
	var mat_copper: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.64, 0.38, 0.22), shadow_col, brass_rim, 0.016, boil * 0.9
	)
	var mat_mirage_glow: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.24, 0.96, 0.86),
		Color(0.08, 0.28, 0.34),
		Color(0.88, 1.0, 0.98),
		0.014,
		boil,
		null,
		Color(0.22, 0.94, 0.86),
		2.05
	)
	var mat_violet_leak: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.64, 0.34, 0.96),
		Color(0.18, 0.08, 0.32),
		teal_rim,
		0.014,
		boil,
		null,
		Color(0.62, 0.30, 0.96),
		1.95
	)
	var mask_tex: ImageTexture = make_leakage_mask_texture_expr("neutral", 0.0, false)
	var mat_mask: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color.WHITE,
		shadow_col,
		teal_rim,
		0.020,
		boil,
		mask_tex,
		Color(0.26, 0.78, 0.72),
		0.36
	)

	# Tall hovering brass-and-teal mirage figure column (~2.85m tall)
	var lower_column: MeshInstance3D = _make_cyl(0.44, 0.14, 1.48, 8, mat_teal_robe)
	lower_column.position = Vector3(0.0, 0.92, 0.0)
	body_parent.add_child(lower_column)

	# Brass rib-conduit waist & floating collar rings
	for ry: float in [0.95, 1.38, 1.78]:
		var ring: MeshInstance3D = _make_cyl(0.48 - (ry - 0.95) * 0.06, 0.50 - (ry - 0.95) * 0.06, 0.08, 8, mat_brass)
		ring.position = Vector3(0.0, ry, 0.0)
		body_parent.add_child(ring)

	# Vertical glowing mirage intake slit along front torso
	var core_slit: MeshInstance3D = _make_box(Vector3(0.16, 0.92, 0.12), mat_mirage_glow)
	core_slit.position = Vector3(0.0, 1.36, 0.32)
	body_parent.add_child(core_slit)

	# Sculpted brass & teal shoulder mantle + flowing mirage wings
	var shoulders: MeshInstance3D = _make_box(Vector3(1.18, 0.28, 0.52), mat_brass)
	shoulders.position = Vector3(0.0, 1.92, 0.0)
	body_parent.add_child(shoulders)

	for sx: float in [-1.0, 1.0]:
		var wing: MeshInstance3D = _make_box(Vector3(0.24, 1.36, 0.42), mat_teal_robe)
		wing.position = Vector3(sx * 0.62, 1.34, -0.10)
		wing.rotation = Vector3(0.10, sx * 0.22, -sx * 0.16)
		body_parent.add_child(wing)

		# Twin leaking outflow pipe horns curving up from shoulders!
		var pipe_base: MeshInstance3D = _make_cyl(0.11, 0.13, 0.64, 8, mat_copper)
		pipe_base.position = Vector3(sx * 0.54, 2.24, -0.06)
		pipe_base.rotation = Vector3(-0.12, 0.0, -sx * 0.38)
		body_parent.add_child(pipe_base)

		var pipe_bend: MeshInstance3D = _make_cyl(0.10, 0.11, 0.48, 8, mat_brass)
		pipe_bend.position = Vector3(sx * 0.74, 2.66, 0.06)
		pipe_bend.rotation = Vector3(0.32, 0.0, sx * 0.28)
		body_parent.add_child(pipe_bend)

		var pipe_collar: MeshInstance3D = _make_cyl(0.145, 0.145, 0.07, 8, mat_mirage_glow if sx > 0.0 else mat_violet_leak)
		pipe_collar.position = Vector3(sx * 0.68, 2.86, 0.14)
		pipe_collar.rotation = Vector3(0.32, 0.0, sx * 0.28)
		body_parent.add_child(pipe_collar)

	# Rotating faceted split-mirror ledger mask centered at y = 2.35
	var mask_node: Node3D = Node3D.new()
	mask_node.name = "LeakageMirrorMask"
	mask_node.position = Vector3(0.0, 2.35, 0.04)
	body_parent.add_child(mask_node)

	var mask_face: MeshInstance3D = MeshInstance3D.new()
	mask_face.name = "LeakageMaskFace"
	mask_face.mesh = ToonCharMaterials.make_faceted_head_mesh()
	mask_face.scale = Vector3(3.25, 3.65, 2.75)
	mask_face.material_override = mat_mask
	mask_node.add_child(mask_face)

	# Split-mirror wing blades framing the ledger mask (left = brass mirage, right = teal split)
	var left_mirror: MeshInstance3D = _make_box(Vector3(0.16, 0.88, 0.34), mat_brass)
	left_mirror.position = Vector3(-0.42, 0.04, -0.06)
	left_mirror.rotation = Vector3(0.0, -0.26, 0.14)
	mask_node.add_child(left_mirror)

	var right_mirror: MeshInstance3D = _make_box(Vector3(0.16, 0.88, 0.34), mat_mirage_glow)
	right_mirror.position = Vector3(0.42, 0.04, -0.06)
	right_mirror.rotation = Vector3(0.0, 0.26, -0.14)
	mask_node.add_child(right_mirror)

	var crown_spike: MeshInstance3D = MeshInstance3D.new()
	crown_spike.mesh = ToonCharMaterials.make_hair_spike_mesh(0.56, 0.24, 0.18)
	crown_spike.position = Vector3(0.0, 0.48, -0.02)
	crown_spike.material_override = mat_brass
	mask_node.add_child(crown_spike)

	# Phase I subtle orbiting ledger prisms
	for i: int in 4:
		var ang: float = float(i) * (TAU / 4.0)
		var orb_m: MeshInstance3D = MeshInstance3D.new()
		orb_m.mesh = make_octahedron_mesh(0.16)
		orb_m.position = Vector3(cos(ang) * 1.48, 0.18 * sin(float(i) * 1.8), sin(ang) * 1.48)
		orb_m.material_override = mat_mirage_glow if i % 2 == 0 else mat_violet_leak
		orbit_parent.add_child(orb_m)

	# Phase II surging Backflow Vortex Ring (hidden until Phase II!)
	var vortex_ring: Node3D = Node3D.new()
	vortex_ring.name = "LeakageVortexRing"
	vortex_ring.position = Vector3(0.0, 1.55, 0.0)
	vortex_ring.visible = false
	body_parent.add_child(vortex_ring)

	var torus_mi: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.42
	tm.outer_radius = 1.68
	tm.rings = 12
	tm.ring_segments = 6
	torus_mi.mesh = tm
	torus_mi.material_override = mat_mirage_glow
	vortex_ring.add_child(torus_mi)

	for vi: int in 6:
		var vang: float = float(vi) * (TAU / 6.0)
		var drop: MeshInstance3D = MeshInstance3D.new()
		drop.mesh = make_octahedron_mesh(0.22)
		drop.position = Vector3(cos(vang) * 1.65, 0.22 * sin(float(vi) * 2.0), sin(vang) * 1.65)
		drop.material_override = mat_violet_leak if vi % 2 == 0 else mat_mirage_glow
		vortex_ring.add_child(drop)

	return {
		"mask_node": mask_node,
		"mask_face": mask_face,
		"vortex_ring": vortex_ring,
	}


static func make_sludge_core_texture_expr(
	expression: String = "neutral",
	mouth_open: float = 0.0,
	blink: bool = false
) -> ImageTexture:
	var w: int = 256
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var expr: String = expression.to_lower()
	var amber_core: Color = Color(0.92, 0.56, 0.18, 1.0)
	var rust_dark: Color = Color(0.28, 0.14, 0.10, 1.0)
	var ink: Color = Color(0.094, 0.063, 0.078, 1.0)
	var glow_hot: Color = Color(1.0, 0.88, 0.42, 1.0)
	var brine: Color = Color(0.18, 0.46, 0.42, 1.0)
	img.fill(amber_core)

	# Corroded brine-stained rim & NaN crack lines
	_fill_rect(img, 0, 0, 256, 26, brine)
	_fill_rect(img, 0, 232, 256, 24, rust_dark)
	_draw_line(img, 42, 34, 78, 82, ink, 2)
	_draw_line(img, 214, 42, 180, 92, ink, 2)
	_draw_line(img, 128, 28, 128, 64, rust_dark, 2)

	# Glowing hollow NaN eye cavities
	for side_i: int in 2:
		var cx: int = 80 if side_i == 0 else 176
		var sx: int = -1 if side_i == 0 else 1
		var cy: int = 114
		if blink:
			_draw_line(img, cx - 26, cy, cx + 26, cy, ink, 4)
			_draw_line(img, cx - 16, cy, cx + 16, cy, glow_hot, 2)
		else:
			var rx: int = 26 if expr != "surprised" else 30
			var ry: int = 12 if expr == "determined" else (26 if expr == "surprised" else 20)
			_fill_disc(img, cx, cy, rx, ry, ink)
			if expr == "smile":
				_fill_disc(img, cx, cy + 12, rx, 10, amber_core)
			elif expr == "determined":
				_draw_line(img, cx - 24, cy - sx * 8 - 4, cx + 24, cy + sx * 8 - 4, amber_core, 5)
			elif expr == "sad":
				_draw_line(img, cx - 24, cy + sx * 8 - 4, cx + 24, cy - sx * 8 - 4, amber_core, 5)
			var ir: int = 11 if expr == "surprised" else 8
			_fill_disc(img, cx, cy, ir, ir, glow_hot)
			_fill_disc(img, cx, cy, 4, 4, Color.WHITE)

	# Jagged NaN core mouth slit
	var open_amt: float = clampf(mouth_open, 0.0, 1.0)
	if expr == "surprised" and open_amt < 0.5:
		open_amt = 0.75
	if open_amt >= 0.25:
		var ry: int = int(roundf(lerpf(10.0, 26.0, open_amt)))
		_fill_disc(img, 128, 186, 46, ry, ink)
		_fill_disc(img, 128, 186, 32, maxi(4, ry - 8), glow_hot)
		for tx: int in range(90, 167, 16):
			_draw_line(img, tx, 186 - ry, tx, 186 + ry, rust_dark, 2)
	else:
		for mx: int in range(68, 189):
			var u: float = (float(mx) - 128.0) / 60.0
			var my: int = 188
			match expr:
				"smile":
					my = int(roundf(196.0 - (u * u) * 28.0))
				"sad":
					my = int(roundf(174.0 + (u * u) * 24.0))
				"worried":
					my = int(roundf(184.0 + sin(u * PI * 2.5) * 8.0))
				"determined":
					my = int(roundf(186.0 - (u * u) * 12.0))
				_:
					my = int(roundf(188.0 + sin(u * PI * 3.0) * 5.0))
			_draw_dot(img, mx, my, 3, ink)

	_fill_rect(img, 0, 0, 16, 16, amber_core)
	return ImageTexture.create_from_image(img)


static func make_leakage_mask_texture_expr(
	expression: String = "neutral",
	mouth_open: float = 0.0,
	blink: bool = false
) -> ImageTexture:
	var w: int = 256
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var expr: String = expression.to_lower()
	var brass_side: Color = Color(0.88, 0.70, 0.30, 1.0)
	var teal_side: Color = Color(0.24, 0.86, 0.80, 1.0)
	var ink: Color = Color(0.094, 0.063, 0.078, 1.0)
	var bright: Color = Color(0.92, 1.0, 0.98, 1.0)
	var gold_glow: Color = Color(1.0, 0.90, 0.44, 1.0)

	# Split-mirror face halves (left = brass mirage, right = teal split)
	_fill_rect(img, 0, 0, 128, 256, brass_side)
	_fill_rect(img, 128, 0, 128, 256, teal_side)
	# Crisp dark mirror split-seam down center
	_draw_line(img, 128, 18, 128, 238, ink, 3)

	# Expressive split-mirror eyes
	for side_i: int in 2:
		var cx: int = 80 if side_i == 0 else 176
		var sx: int = -1 if side_i == 0 else 1
		var cy: int = 116
		var side_base: Color = brass_side if side_i == 0 else teal_side
		var side_glow: Color = gold_glow if side_i == 0 else bright
		if blink:
			_draw_line(img, cx - 22, cy, cx + 22, cy, ink, 4)
			_draw_line(img, cx - 14, cy, cx + 14, cy, side_glow, 2)
		else:
			var rx: int = 24 if expr != "surprised" else 28
			var ry: int = 11 if expr == "determined" else (24 if expr == "surprised" else 18)
			_fill_disc(img, cx, cy, rx, ry, ink)
			if expr == "smile":
				_fill_disc(img, cx, cy + 10, rx, 10, side_base)
			elif expr == "determined":
				_draw_line(img, cx - 22, cy - sx * 8 - 4, cx + 22, cy + sx * 8 - 4, side_base, 5)
			elif expr == "sad":
				_draw_line(img, cx - 22, cy + sx * 7 - 4, cx + 22, cy - sx * 7 - 4, side_base, 5)
			elif expr == "worried":
				_draw_line(img, cx - 20, cy - sx * 4 - 18, cx + 20, cy + sx * 4 - 18, ink, 3)
			var ir: int = 10 if expr == "surprised" else 7
			_fill_disc(img, cx, cy, ir, ir, side_glow)
			_fill_disc(img, cx, cy, 3, 3, Color.WHITE)

	# Calculating ledger-slit mouth across the split seam
	var open_amt: float = clampf(mouth_open, 0.0, 1.0)
	if expr == "surprised" and open_amt < 0.5:
		open_amt = 0.72
	if open_amt >= 0.25:
		var ry: int = int(roundf(lerpf(8.0, 22.0, open_amt)))
		_fill_disc(img, 128, 186, 40, ry, ink)
		_fill_disc(img, 128, 186, 26, maxi(3, ry - 7), bright)
	else:
		for mx: int in range(74, 183):
			var u: float = (float(mx) - 128.0) / 54.0
			var my: int = 188
			match expr:
				"smile":
					my = int(roundf(196.0 - (u * u) * 26.0))
				"sad":
					my = int(roundf(176.0 + (u * u) * 20.0))
				"worried":
					my = int(roundf(184.0 + sin(u * PI * 2.0) * 6.0))
				"determined":
					my = int(roundf(186.0 - (u * u) * 10.0))
				_:
					my = int(roundf(188.0 - (u * u) * 16.0))
			_draw_dot(img, mx, my, 3, ink)

	_fill_rect(img, 0, 0, 16, 16, brass_side)
	return ImageTexture.create_from_image(img)


static func _fill_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y: int in range(maxi(0, y0), mini(h, y0 + rh)):
		for x: int in range(maxi(0, x0), mini(w, x0 + rw)):
			img.set_pixel(x, y, col)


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


static func build_salt_briar_visual(body_parent: Node3D, boil: float = 0.010) -> Dictionary:
	var shadow_col: Color = Color(0.10, 0.16, 0.18)
	var rim_col: Color = Color(0.42, 0.94, 0.72)
	var bark_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.28, 0.24, 0.18), shadow_col, rim_col, 0.018, boil)
	var salt_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.68, 0.80, 0.78), shadow_col, rim_col, 0.014, boil)
	var glow_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.32, 0.94, 0.72), shadow_col, rim_col, 0.008, boil, null, Color(0.32, 0.96, 0.72), 1.8)

	var body: MeshInstance3D = _make_cyl(0.46, 0.28, 1.15, 7, bark_mat)
	body.position = Vector3(0.0, 0.85, 0.0)
	body_parent.add_child(body)
	for i: int in 4:
		var ang: float = float(i) * (TAU / 4.0) + 0.4
		var thorn: MeshInstance3D = _make_cyl(0.02, 0.11, 0.85, 5, salt_mat if i % 2 == 0 else bark_mat)
		thorn.position = Vector3(cos(ang) * 0.42, 1.18, sin(ang) * 0.42)
		thorn.rotation_degrees = Vector3(sin(ang) * 48.0, 0.0, -cos(ang) * 48.0)
		body_parent.add_child(thorn)
	var eye: MeshInstance3D = _make_box(Vector3(0.26, 0.10, 0.12), glow_mat)
	eye.position = Vector3(0.0, 1.05, 0.40)
	body_parent.add_child(eye)
	return {"body": body}


static func build_briar_judge_visual(body_parent: Node3D, orbit_parent: Node3D, boil: float = 0.017) -> Dictionary:
	var shadow_col: Color = Color(0.11, 0.14, 0.12)
	var rim_emerald: Color = Color(0.48, 0.96, 0.64)
	var mat_bronze: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.56, 0.42, 0.20), shadow_col, rim_emerald, 0.020, boil)
	var mat_thorn: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.22, 0.30, 0.16), shadow_col, rim_emerald, 0.018, boil)
	var mat_amber_lamp: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(1.0, 0.72, 0.24), shadow_col, rim_emerald, 0.008, boil, null, Color(1.0, 0.72, 0.24), 2.1)
	var mat_teal_lamp: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.26, 0.96, 0.74), shadow_col, rim_emerald, 0.008, boil, null, Color(0.26, 0.96, 0.74), 2.1)
	var face_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color.WHITE, shadow_col, rim_emerald, 0.018, boil, make_briar_mask_texture_expr("neutral", 0.0, false), Color(0.46, 0.92, 0.62), 0.36)

	# Tall stag chassis
	var torso: MeshInstance3D = _make_cyl(0.62, 0.42, 1.55, 7, mat_bronze)
	torso.position = Vector3(0.0, 1.25, 0.0)
	body_parent.add_child(torso)
	for lx: float in [-0.34, 0.34]:
		var leg: MeshInstance3D = _make_cyl(0.11, 0.08, 0.85, 6, mat_thorn)
		leg.position = Vector3(lx, 0.42, 0.06)
		body_parent.add_child(leg)

	# Carved bronze stag mask head
	var mask_mi: MeshInstance3D = MeshInstance3D.new()
	mask_mi.name = "BriarMaskFace"
	mask_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	mask_mi.position = Vector3(0.0, 2.24, 0.24)
	mask_mi.scale = Vector3(2.4, 2.6, 2.0)
	mask_mi.material_override = face_mat
	body_parent.add_child(mask_mi)

	# Branching IF/ELSE thorn antlers with hanging condition lanterns
	var branches: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var ant: Node3D = Node3D.new()
		ant.position = Vector3(side * 0.42, 2.45, 0.0)
		var main_b: MeshInstance3D = _make_cyl(0.05, 0.12, 1.45, 6, mat_thorn)
		main_b.position = Vector3(side * 0.45, 0.58, 0.0)
		main_b.rotation_degrees = Vector3(0.0, 0.0, -side * 38.0)
		ant.add_child(main_b)
		var sub_b: MeshInstance3D = _make_cyl(0.03, 0.08, 0.92, 5, mat_bronze)
		sub_b.position = Vector3(side * 0.88, 0.95, 0.12)
		sub_b.rotation_degrees = Vector3(12.0, 0.0, -side * 16.0)
		ant.add_child(sub_b)
		var lamp: MeshInstance3D = _make_cyl(0.11, 0.09, 0.22, 6, mat_teal_lamp if side > 0.0 else mat_amber_lamp)
		lamp.position = Vector3(side * 0.96, 0.48, 0.10)
		ant.add_child(lamp)
		body_parent.add_child(ant)
		branches.append(ant)

	for i: int in 4:
		var ang: float = float(i) * (TAU / 4.0)
		var orb: Node3D = Node3D.new()
		orb.position = Vector3(cos(ang) * 1.45, -0.25, sin(ang) * 1.45)
		var lm: MeshInstance3D = _make_cyl(0.09, 0.09, 0.20, 6, mat_amber_lamp if i % 2 == 0 else mat_teal_lamp)
		orb.add_child(lm)
		orbit_parent.add_child(orb)
		branches.append(orb)

	return {"branches": branches, "mask_face": mask_mi}


static func build_splintered_self_visual(body_parent: Node3D, orbit_parent: Node3D, boil: float = 0.020) -> Dictionary:
	var shadow_col: Color = Color(0.12, 0.11, 0.20)
	var rim_col: Color = Color(0.54, 0.96, 0.82)
	var stone_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.28, 0.34, 0.32), shadow_col, rim_col, 0.022, boil)
	var brass_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.84, 0.68, 0.28), shadow_col, rim_col, 0.014, boil)
	var mask_cols: Array[Color] = [
		Color(0.96, 0.40, 0.36), # panic / aggressive
		Color(0.28, 0.96, 0.78), # careful / balanced
		Color(0.84, 0.46, 0.98), # noise-chaser / denial
	]

	# Mossy fractured monolith torso
	var plinth: MeshInstance3D = _make_cyl(0.58, 0.74, 2.05, 6, stone_mat)
	plinth.position = Vector3(0.0, 1.15, 0.0)
	body_parent.add_child(plinth)
	var halo: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 0.76
	tm.outer_radius = 0.86
	halo.mesh = tm
	halo.position = Vector3(0.0, 2.30, 0.0)
	halo.material_override = brass_mat
	body_parent.add_child(halo)

	# 3 floating conflicting wooden-bronze masks!
	var masks: Array[Node3D] = []
	var face_mat: ShaderMaterial = null
	for i: int in 3:
		var ang: float = float(i) * (TAU / 3.0)
		var m_root: Node3D = Node3D.new()
		m_root.position = Vector3(cos(ang) * 1.18, 2.25 + sin(float(i) * 2.0) * 0.14, sin(ang) * 1.18)
		var fm: ShaderMaterial = ToonCharMaterials.make_toon_material(
			Color.WHITE, shadow_col, mask_cols[i], 0.018, boil,
			make_splinter_mask_texture_expr("neutral", 0.0, false, mask_cols[i]),
			mask_cols[i], 0.48
		)
		if i == 0:
			face_mat = fm
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
		mi.scale = Vector3(2.05, 2.25, 1.65)
		mi.material_override = fm
		m_root.add_child(mi)
		var rim_b: MeshInstance3D = _make_box(Vector3(0.70, 0.10, 0.16), brass_mat)
		rim_b.position = Vector3(0.0, 0.34, 0.0)
		m_root.add_child(rim_b)
		orbit_parent.add_child(m_root)
		masks.append(m_root)

	return {"masks": masks, "mask_mat": face_mat, "core": plinth}


static func make_briar_mask_texture_expr(expr: String, mouth_open: float, blink: bool) -> ImageTexture:
	var img: Image = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var bronze: Color = Color(0.72, 0.56, 0.28, 1.0)
	var ink: Color = Color(0.10, 0.08, 0.06, 1.0)
	var glow: Color = Color(0.32, 0.98, 0.72, 1.0)
	img.fill(bronze)
	for cx: int in [88, 168]:
		var ry: int = 3 if blink else (18 if expr == "surprised" else 12)
		_fill_disc(img, cx, 112, 22, ry, ink)
		if not blink:
			_fill_disc(img, cx, 112, 9, maxi(3, ry - 4), glow)
	var my: int = 186
	var open_amt: float = clampf(mouth_open, 0.0, 1.0)
	if open_amt >= 0.25:
		_fill_disc(img, 128, my, 36, int(roundf(lerpf(8.0, 22.0, open_amt))), ink)
	else:
		_draw_line(img, 88, my, 168, my - (10 if expr == "smile" else (-8 if expr == "sad" else 0)), ink, 3)
	_fill_rect(img, 0, 0, 16, 16, bronze)
	return ImageTexture.create_from_image(img)


static func make_splinter_mask_texture_expr(expr: String, mouth_open: float, blink: bool, accent: Color) -> ImageTexture:
	var img: Image = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var wood: Color = Color(0.84, 0.78, 0.68, 1.0)
	var ink: Color = Color(0.11, 0.08, 0.14, 1.0)
	img.fill(wood)
	_fill_rect(img, 122, 0, 12, 256, ink) # split seam down center
	for cx: int in [84, 172]:
		var ry: int = 3 if blink else (19 if expr == "surprised" else 13)
		_fill_disc(img, cx, 110, 24, ry, ink)
		if not blink:
			_fill_disc(img, cx, 110, 10, maxi(3, ry - 4), accent)
	var open_amt: float = clampf(mouth_open, 0.0, 1.0)
	if open_amt >= 0.25:
		_fill_disc(img, 128, 186, 38, int(roundf(lerpf(9.0, 24.0, open_amt))), ink)
		_fill_disc(img, 128, 186, 22, maxi(3, int(roundf(lerpf(5.0, 14.0, open_amt)))), accent)
	else:
		_draw_line(img, 86, 186, 170, 186, ink, 4)
	_fill_rect(img, 0, 0, 16, 16, wood)
	return ImageTexture.create_from_image(img)


static func build_gust_ram_visual(body_parent: Node3D, boil: float = 0.010) -> Dictionary:
	var sh: Color = Color(0.11, 0.14, 0.22)
	var rim: Color = Color(0.86, 0.94, 1.0)
	var slate: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.32, 0.38, 0.46), sh, rim, 0.016, boil)
	var brass: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.84, 0.68, 0.30), sh, rim, 0.013, boil)
	var body: MeshInstance3D = _make_box(Vector3(0.86, 0.72, 1.25), slate)
	body.position = Vector3(0.0, 0.92, 0.0)
	body_parent.add_child(body)
	var head_b: MeshInstance3D = _make_box(Vector3(0.56, 0.50, 0.62), slate)
	head_b.position = Vector3(0.0, 1.26, 0.68)
	body_parent.add_child(head_b)
	for sx: float in [-1.0, 1.0]:
		var horn: MeshInstance3D = _make_cyl(0.03, 0.11, 0.78, 6, brass)
		horn.position = Vector3(sx * 0.38, 1.48, 0.74)
		horn.rotation_degrees = Vector3(38.0, 0.0, -sx * 36.0)
		body_parent.add_child(horn)
	return {"body": body}


static func build_cinder_sentinel_visual(body_parent: Node3D, boil: float = 0.011) -> Dictionary:
	var sh: Color = Color(0.14, 0.08, 0.08)
	var rim: Color = Color(1.0, 0.46, 0.22)
	var iron: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.22, 0.20, 0.22), sh, rim, 0.018, boil)
	var glow: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(1.0, 0.54, 0.20), sh, rim, 0.008, boil, null, Color(1.0, 0.48, 0.18), 2.1)
	var body: MeshInstance3D = _make_cyl(0.46, 0.38, 1.55, 6, iron)
	body.position = Vector3(0.0, 1.15, 0.0)
	body_parent.add_child(body)
	var lamp: MeshInstance3D = _make_box(Vector3(0.42, 0.24, 0.22), glow)
	lamp.position = Vector3(0.0, 1.62, 0.34)
	body_parent.add_child(lamp)
	return {"body": body}


static func build_overshoot_stag_visual(body_parent: Node3D, orbit_parent: Node3D, boil: float = 0.017) -> Dictionary:
	var sh: Color = Color(0.12, 0.16, 0.26)
	var rim: Color = Color(0.98, 0.76, 0.48)
	var brass: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.84, 0.62, 0.28), sh, rim, 0.018, boil)
	var frost: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.76, 0.88, 0.98), sh, rim, 0.016, boil)
	var fmat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color.WHITE, sh, rim, 0.018, boil, make_phase3_boss_texture_expr("neutral", 0.0, false, Color(0.98, 0.72, 0.34), Color(0.76, 0.86, 0.96)), Color(0.98, 0.74, 0.38), 0.38)
	var torso: MeshInstance3D = _make_cyl(0.58, 0.42, 1.50, 7, brass)
	torso.position = Vector3(0.0, 1.25, 0.0)
	body_parent.add_child(torso)
	var mask_mi: MeshInstance3D = MeshInstance3D.new()
	mask_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	mask_mi.position = Vector3(0.0, 2.28, 0.22)
	mask_mi.scale = Vector3(2.3, 2.5, 1.9)
	mask_mi.material_override = fmat
	body_parent.add_child(mask_mi)
	for sx: float in [-1.0, 1.0]:
		var antler: MeshInstance3D = _make_cyl(0.03, 0.11, 1.48, 6, frost)
		antler.position = Vector3(sx * 0.72, 2.86, 0.0)
		antler.rotation_degrees = Vector3(0.0, 0.0, -sx * 44.0)
		body_parent.add_child(antler)
	for i: int in 4:
		var ang: float = float(i) * (TAU / 4.0)
		var ar: MeshInstance3D = _make_box(Vector3(0.24, 0.24, 0.24), brass)
		ar.position = Vector3(cos(ang) * 1.4, 0.0, sin(ang) * 1.4)
		orbit_parent.add_child(ar)
	return {"mask_mat": fmat}


static func build_vanishing_wraith_visual(body_parent: Node3D, orbit_parent: Node3D, boil: float = 0.022) -> Dictionary:
	var sh: Color = Color(0.08, 0.12, 0.24)
	var rim: Color = Color(0.56, 0.80, 1.0)
	var robe: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.20, 0.34, 0.56), sh, rim, 0.020, boil)
	var fmat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color.WHITE, sh, rim, 0.018, boil, make_phase3_boss_texture_expr("sad", 0.0, false, Color(0.46, 0.82, 1.0), Color(0.74, 0.86, 0.98)), Color(0.46, 0.78, 1.0), 0.52)
	var body: MeshInstance3D = _make_cyl(0.52, 0.14, 2.15, 6, robe)
	body.position = Vector3(0.0, 1.25, 0.0)
	body_parent.add_child(body)
	var mask_mi: MeshInstance3D = MeshInstance3D.new()
	mask_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	mask_mi.position = Vector3(0.0, 2.48, 0.22)
	mask_mi.scale = Vector3(2.3, 2.6, 1.8)
	mask_mi.material_override = fmat
	body_parent.add_child(mask_mi)
	var halo: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 0.88
	tm.outer_radius = 0.98
	halo.mesh = tm
	halo.position = Vector3(0.0, 0.45, 0.0)
	halo.material_override = robe
	orbit_parent.add_child(halo)
	return {"mask_mat": fmat}


static func build_false_positive_phantom_visual(body_parent: Node3D, orbit_parent: Node3D, boil: float = 0.019) -> Dictionary:
	var sh: Color = Color(0.16, 0.08, 0.10)
	var rim: Color = Color(1.0, 0.40, 0.34)
	var iron: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.24, 0.22, 0.26), sh, rim, 0.020, boil)
	var crimson: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.98, 0.26, 0.24), sh, rim, 0.008, boil, null, Color(1.0, 0.26, 0.24), 2.3)
	var fmat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color.WHITE, sh, rim, 0.018, boil, make_phase3_boss_texture_expr("determined", 0.0, false, Color(1.0, 0.28, 0.26), Color(0.84, 0.82, 0.86)), Color(0.98, 0.30, 0.24), 0.42)
	var body: MeshInstance3D = _make_cyl(0.56, 0.34, 1.95, 6, iron)
	body.position = Vector3(0.0, 1.15, 0.0)
	body_parent.add_child(body)
	var mask_mi: MeshInstance3D = MeshInstance3D.new()
	mask_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	mask_mi.position = Vector3(0.0, 2.38, 0.22)
	mask_mi.scale = Vector3(2.25, 2.5, 1.85)
	mask_mi.material_override = fmat
	body_parent.add_child(mask_mi)
	var crown: MeshInstance3D = _make_cyl(0.28, 0.16, 0.34, 6, crimson)
	crown.position = Vector3(0.0, 3.04, 0.10)
	body_parent.add_child(crown)
	for i: int in 3:
		var ang: float = float(i) * (TAU / 3.0)
		var lens: MeshInstance3D = _make_box(Vector3(0.26, 0.26, 0.18), crimson)
		lens.position = Vector3(cos(ang) * 1.45, 0.18, sin(ang) * 1.45)
		orbit_parent.add_child(lens)
	return {"mask_mat": fmat}


static func build_furnace_warden_visual(body_parent: Node3D, orbit_parent: Node3D, boil: float = 0.018) -> Dictionary:
	var sh: Color = Color(0.14, 0.06, 0.06)
	var rim: Color = Color(1.0, 0.56, 0.22)
	var iron: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.18, 0.16, 0.18), sh, rim, 0.022, boil)
	var ember: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(1.0, 0.44, 0.14), sh, rim, 0.008, boil, null, Color(1.0, 0.48, 0.14), 2.4)
	var brass: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.86, 0.66, 0.26), sh, rim, 0.015, boil)
	var fmat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color.WHITE, sh, rim, 0.018, boil, make_phase3_boss_texture_expr("determined", 0.0, false, Color(1.0, 0.52, 0.16), Color(0.32, 0.28, 0.28)), Color(1.0, 0.48, 0.14), 0.58)
	var hull: MeshInstance3D = _make_box(Vector3(1.55, 1.85, 1.05), iron)
	hull.position = Vector3(0.0, 1.38, 0.0)
	body_parent.add_child(hull)
	var grate: MeshInstance3D = _make_box(Vector3(0.95, 0.85, 0.18), ember)
	grate.position = Vector3(0.0, 1.35, 0.52)
	body_parent.add_child(grate)
	var mask_mi: MeshInstance3D = MeshInstance3D.new()
	mask_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	mask_mi.position = Vector3(0.0, 2.55, 0.28)
	mask_mi.scale = Vector3(2.45, 2.55, 1.95)
	mask_mi.material_override = fmat
	body_parent.add_child(mask_mi)
	for sx: float in [-1.0, 1.0]:
		var stack: MeshInstance3D = _make_cyl(0.18, 0.22, 1.15, 8, brass)
		stack.position = Vector3(sx * 0.92, 2.45, -0.25)
		body_parent.add_child(stack)
	for i: int in 3:
		var ring: MeshInstance3D = MeshInstance3D.new()
		var tm: TorusMesh = TorusMesh.new()
		tm.inner_radius = 1.05 + float(i) * 0.22
		tm.outer_radius = 1.13 + float(i) * 0.22
		ring.mesh = tm
		ring.position = Vector3(0.0, float(i) * 0.28, 0.0)
		ring.material_override = ember if i == 1 else brass
		orbit_parent.add_child(ring)
	return {"mask_mat": fmat}


static func make_phase3_boss_texture_expr(expr: String, mouth_open: float, blink: bool, accent: Color, base_col: Color) -> ImageTexture:
	var img: Image = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var ink: Color = Color(0.08, 0.06, 0.09, 1.0)
	img.fill(base_col)
	for cx: int in [86, 170]:
		var ry: int = 3 if blink else (19 if expr == "surprised" else 13)
		_fill_disc(img, cx, 112, 24, ry, ink)
		if not blink:
			_fill_disc(img, cx, 112, 10, maxi(3, ry - 4), accent)
	var open_amt: float = clampf(mouth_open, 0.0, 1.0)
	if open_amt >= 0.25:
		_fill_disc(img, 128, 186, 38, int(roundf(lerpf(8.0, 22.0, open_amt))), ink)
		_fill_disc(img, 128, 186, 24, maxi(3, int(roundf(lerpf(4.0, 12.0, open_amt)))), accent)
	else:
		_draw_line(img, 86, 186, 170, 186 - (10 if expr == "smile" else (-8 if expr == "sad" else 0)), ink, 4)
	_fill_rect(img, 0, 0, 16, 16, base_col)
	return ImageTexture.create_from_image(img)


static func build_memory_echo_visual(body_parent: Node3D, boil: float = 0.014) -> Dictionary:
	var sh: Color = Color(0.14, 0.08, 0.20)
	var rim: Color = Color(0.92, 0.56, 1.0)
	var cloak: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.24, 0.16, 0.34), sh, rim, 0.018, boil)
	var glow: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.92, 0.44, 1.0), sh, rim, 0.008, boil, null, Color(0.92, 0.44, 1.0), 2.1)
	var body: MeshInstance3D = _make_cyl(0.28, 0.52, 1.55, 6, cloak)
	body.position = Vector3(0.0, 0.92, 0.0)
	body_parent.add_child(body)
	var lantern: MeshInstance3D = MeshInstance3D.new()
	lantern.mesh = make_octahedron_mesh(0.32)
	lantern.position = Vector3(0.0, 1.98, 0.0)
	lantern.material_override = glow
	body_parent.add_child(lantern)
	return {"lantern": lantern}


static func build_mc_negafront_visual(body_parent: Node3D, orbit_parent: Node3D, boil: float = 0.024) -> Dictionary:
	# Colossal mirrored silhouette of Hinel himself: tapered high-collared obsidian coat,
	# dark messy anime hair spikes, snug brass forehead goggles (one magenta, one teal lens),
	# fractured duality chest core, sweeping crystalline wings, and orbiting halo rings.
	var sh: Color = Color(0.11, 0.05, 0.16)
	var rim_m: Color = Color(0.96, 0.34, 1.0)
	var rim_t: Color = Color(0.247, 0.96, 0.84)
	var coat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.14, 0.10, 0.20), sh, rim_m, 0.020, boil)
	var hair_mat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.10, 0.07, 0.14), sh, rim_m, 0.015, boil)
	var brass: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.76, 0.56, 0.24), sh, rim_m, 0.014, boil)
	var mag_glow: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.86, 0.22, 0.94), sh, rim_m, 0.008, boil, null, Color(0.92, 0.26, 0.98), 1.65)
	var teal_glow: ShaderMaterial = ToonCharMaterials.make_toon_material(Color(0.18, 0.86, 0.74), sh, rim_t, 0.008, boil, null, Color(0.22, 0.92, 0.80), 1.55)
	var fmat: ShaderMaterial = ToonCharMaterials.make_toon_material(Color.WHITE, sh, rim_m, 0.018, boil, make_phase3_boss_texture_expr("sad", 0.0, false, Color(0.96, 0.34, 1.0), Color(0.28, 0.21, 0.36)), Color(0.86, 0.30, 0.98), 0.42)

	# Tapered high-collared coat hull + layered shoulder pauldrons & upturned V-collar
	var torso: MeshInstance3D = _make_cyl(0.56, 0.38, 1.92, 8, coat)
	torso.position = Vector3(0.0, 1.38, 0.0)
	body_parent.add_child(torso)
	var chest: MeshInstance3D = _make_box(Vector3(1.12, 0.72, 0.68), coat)
	chest.position = Vector3(0.0, 2.08, 0.02)
	body_parent.add_child(chest)
	for sx: float in [-1.0, 1.0]:
		# Swept shoulder mantle & brass trim
		var shoulder: MeshInstance3D = _make_box(Vector3(0.52, 0.34, 0.66), coat)
		shoulder.position = Vector3(sx * 0.72, 2.34, 0.0)
		shoulder.rotation_degrees = Vector3(0.0, 0.0, -sx * 18.0)
		body_parent.add_child(shoulder)
		var trim: MeshInstance3D = _make_box(Vector3(0.54, 0.08, 0.70), brass)
		trim.position = Vector3(sx * 0.74, 2.48, 0.0)
		trim.rotation_degrees = Vector3(0.0, 0.0, -sx * 18.0)
		body_parent.add_child(trim)
		# High upturned coat lapels framing the neck/jawline
		var collar: MeshInstance3D = _make_box(Vector3(0.14, 0.52, 0.44), coat)
		collar.position = Vector3(sx * 0.34, 2.66, 0.06)
		collar.rotation_degrees = Vector3(8.0, 0.0, -sx * 16.0)
		body_parent.add_child(collar)
		var lapel: MeshInstance3D = _make_box(Vector3(0.10, 0.62, 0.14), brass)
		lapel.position = Vector3(sx * 0.24, 2.18, 0.39)
		lapel.rotation_degrees = Vector3(0.0, 0.0, -sx * 20.0)
		body_parent.add_child(lapel)

	# Fractured heart-core (smaller, sharper, balanced contrast)
	var core_m: MeshInstance3D = _make_box(Vector3(0.18, 0.34, 0.10), mag_glow)
	core_m.position = Vector3(-0.11, 2.02, 0.38)
	body_parent.add_child(core_m)
	var core_t: MeshInstance3D = _make_box(Vector3(0.18, 0.34, 0.10), teal_glow)
	core_t.position = Vector3(0.11, 2.02, 0.38)
	body_parent.add_child(core_t)

	# Mirrored faceted head (Hinel proportions) + dark spiky hair crown
	var mask_mi: MeshInstance3D = MeshInstance3D.new()
	mask_mi.mesh = ToonCharMaterials.make_faceted_head_mesh()
	mask_mi.position = Vector3(0.0, 2.98, 0.16)
	mask_mi.scale = Vector3(2.15, 2.35, 1.85)
	mask_mi.material_override = fmat
	body_parent.add_child(mask_mi)
	var neck: MeshInstance3D = _make_cyl(0.16, 0.20, 0.34, 8, coat)
	neck.position = Vector3(0.0, 2.52, 0.08)
	body_parent.add_child(neck)

	# Swept dark anime hair spikes echoing Hinel Danka
	for hi: int in 7:
		var ang_h: float = (float(hi) - 3.0) * 0.34
		var spike: MeshInstance3D = _make_cyl(0.02, 0.14, 0.56, 5, hair_mat)
		spike.position = Vector3(sin(ang_h) * 0.34, 3.30 - absf(ang_h) * 0.06, -0.02 - cos(ang_h) * 0.12)
		spike.rotation_degrees = Vector3(-22.0, 0.0, -rad_to_deg(ang_h) * 0.85)
		body_parent.add_child(spike)

	# Snug brass goggles resting neatly ON the brow (not Mickey ears!)
	var band: MeshInstance3D = _make_box(Vector3(0.68, 0.09, 0.28), brass)
	band.position = Vector3(0.0, 3.19, 0.24)
	body_parent.add_child(band)
	for sx: float in [-1.0, 1.0]:
		var rim_cup: MeshInstance3D = _make_cyl(0.115, 0.125, 0.16, 10, brass)
		rim_cup.position = Vector3(sx * 0.16, 3.19, 0.38)
		rim_cup.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		body_parent.add_child(rim_cup)
		var lens: MeshInstance3D = _make_cyl(0.082, 0.082, 0.175, 10, mag_glow if sx < 0.0 else teal_glow)
		lens.position = Vector3(sx * 0.16, 3.19, 0.388)
		lens.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		body_parent.add_child(lens)

	# Asymmetric colossal wings swept cleanly behind the shoulders
	for i: int in 3:
		var wl: MeshInstance3D = _make_box(Vector3(0.22, 1.65 - float(i) * 0.26, 0.10), mag_glow if i == 1 else coat)
		wl.position = Vector3(-1.12 - float(i) * 0.44, 2.38 + float(i) * 0.14, -0.58)
		wl.rotation_degrees = Vector3(0.0, 16.0, 30.0 + float(i) * 14.0)
		body_parent.add_child(wl)
		var wr: MeshInstance3D = _make_box(Vector3(0.22, 1.65 - float(i) * 0.26, 0.10), teal_glow if i == 1 else coat)
		wr.position = Vector3(1.12 + float(i) * 0.44, 2.38 + float(i) * 0.14, -0.58)
		wr.rotation_degrees = Vector3(0.0, -16.0, -30.0 - float(i) * 14.0)
		body_parent.add_child(wr)

	# Orbiting singularity ledger rings behind/around silhouette + 3 waist-level cracked slates
	for r_i: int in 2:
		var ring: MeshInstance3D = MeshInstance3D.new()
		var tm: TorusMesh = TorusMesh.new()
		tm.inner_radius = 1.48 + float(r_i) * 0.36
		tm.outer_radius = 1.54 + float(r_i) * 0.36
		ring.mesh = tm
		ring.rotation_degrees = Vector3(22.0 if r_i == 0 else -22.0, 0.0, 16.0 if r_i == 0 else -16.0)
		ring.material_override = mag_glow if r_i == 0 else teal_glow
		orbit_parent.add_child(ring)
	for j: int in 3:
		var ang: float = float(j) * (TAU / 3.0) + 0.5
		var slate: MeshInstance3D = _make_box(Vector3(0.26, 0.36, 0.06), brass)
		slate.position = Vector3(cos(ang) * 1.85, -0.55, sin(ang) * 1.85)
		orbit_parent.add_child(slate)

	return {"mask_mat": fmat}
