extends Node3D

## Reproducible 3D-to-2D Animated Portrait Sprite Sheet Baker for HINEL v1.20.
## Renders all 7 speaking characters x 6 expressions x 6 animation frames (idle + blink + talk)
## directly from their articulated 3D rigs (and respects drop-in .glb models if present)
## into res://assets/portraits_3d/<char_id>_sheet.png (1536x1536, 256x256 cells).
##
## Run with real Vulkan GPU binary (NOT --headless):
##   Godot_v4.8-stable_win64_console.exe --path godot --scene res://tools/bake_3d_portraits.tscn

const CELL_SIZE: int = 256
const COLS: int = 6 # [idle_0, idle_1, idle_blink, talk_0, talk_1, talk_2]
const EXPRESSIONS: Array[String] = ["neutral", "smile", "sad", "worried", "determined", "surprised"]
const OUT_DIR: String = "res://assets/portraits_3d"

var _sub_vp: SubViewport = null
var _cam: Camera3D = null
var _stage: Node3D = null
var _rim_light: DirectionalLight3D = null


func _ready() -> void:
	_setup_studio()
	call_deferred("_run_bake")


func _setup_studio() -> void:
	_sub_vp = SubViewport.new()
	_sub_vp.size = Vector2i(CELL_SIZE, CELL_SIZE)
	_sub_vp.transparent_bg = true
	_sub_vp.own_world_3d = true
	_sub_vp.msaa_3d = Viewport.MSAA_4X
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sub_vp)

	# Studio WorldEnvironment with AgX tonemapping + subtle glow for emissive eyes/gauges
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.48, 0.56)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.18
	env.glow_hdr_threshold = 1.1
	env_node.environment = env
	_sub_vp.add_child(env_node)

	# 3-Point Steampunk Portrait Lighting
	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	key_light.light_color = Color(1.0, 0.91, 0.76)
	key_light.light_energy = 1.65
	key_light.rotation_degrees = Vector3(-26.0, 28.0, 0.0)
	_sub_vp.add_child(key_light)

	_rim_light = DirectionalLight3D.new()
	_rim_light.light_color = Color(0.46, 0.92, 0.84)
	_rim_light.light_energy = 1.15
	_rim_light.rotation_degrees = Vector3(-16.0, -142.0, 0.0)
	_sub_vp.add_child(_rim_light)

	var fill_light: OmniLight3D = OmniLight3D.new()
	fill_light.position = Vector3(-1.4, 2.0, 2.4)
	fill_light.light_color = Color(0.95, 0.80, 0.62)
	fill_light.light_energy = 0.85
	fill_light.omni_range = 8.0
	_sub_vp.add_child(fill_light)

	_cam = Camera3D.new()
	_cam.fov = 28.0
	_cam.near = 0.05
	_cam.far = 30.0
	_cam.current = true
	_sub_vp.add_child(_cam)

	_stage = Node3D.new()
	_stage.name = "PortraitStage"
	_sub_vp.add_child(_stage)


func _run_bake() -> void:
	var abs_out: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_out)

	var specs: Array[Dictionary] = [
		{
			"id": "mc",
			"cam_pos": Vector3(0.20, 1.66, 1.58),
			"cam_target": Vector3(0.0, 1.61, 0.02),
			"rim": Color(0.98, 0.82, 0.48),
		},
		{
			"id": "automaton",
			"cam_pos": Vector3(0.24, 1.06, 1.74),
			"cam_target": Vector3(0.0, 1.00, 0.04),
			"rim": Color(0.32, 0.96, 0.84),
		},
		{
			"id": "bob-the-slayer",
			"cam_pos": Vector3(0.22, 1.92, 1.70),
			"cam_target": Vector3(0.0, 1.87, 0.06),
			"rim": Color(0.76, 0.36, 0.98),
		},
		{
			"id": "shopkeeper-marta",
			"cam_pos": Vector3(0.20, 1.60, 1.52),
			"cam_target": Vector3(0.0, 1.55, 0.02),
			"rim": Color(1.0, 0.82, 0.42),
		},
		{
			"id": "citizen-burnout",
			"cam_pos": Vector3(0.20, 1.54, 1.56),
			"cam_target": Vector3(0.0, 1.49, 0.10),
			"rim": Color(0.68, 0.56, 0.92),
		},
		{
			"id": "negafront-syntax",
			"cam_pos": Vector3(0.42, 2.46, 3.85),
			"cam_target": Vector3(0.0, 2.38, 0.0),
			"rim": Color(0.86, 0.36, 1.0),
		},
		{
			"id": "negafront-shifter",
			"cam_pos": Vector3(0.36, 2.98, 2.90),
			"cam_target": Vector3(0.0, 2.86, 0.06),
			"rim": Color(0.28, 0.96, 0.86),
		},
		{
			"id": "npc-nora-tides",
			"cam_pos": Vector3(0.20, 1.62, 1.54),
			"cam_target": Vector3(0.0, 1.57, 0.02),
			"rim": Color(0.28, 0.88, 0.82),
		},
		{
			"id": "negafront-sludge-mire",
			"cam_pos": Vector3(0.42, 2.12, 4.35),
			"cam_target": Vector3(0.0, 1.92, 0.0),
			"rim": Color(0.88, 0.56, 0.24),
		},
		{
			"id": "negafront-leakage-illusionist",
			"cam_pos": Vector3(0.40, 2.42, 3.85),
			"cam_target": Vector3(0.0, 2.32, 0.02),
			"rim": Color(0.25, 0.96, 0.86),
		},
		{
			"id": "npc-tala-bough",
			"cam_pos": Vector3(0.20, 1.58, 1.52),
			"cam_target": Vector3(0.0, 1.53, 0.02),
			"rim": Color(0.42, 0.96, 0.68),
		},
		{
			"id": "negafront-briar-judge",
			"cam_pos": Vector3(0.32, 2.38, 5.20),
			"cam_target": Vector3(0.0, 2.24, 0.0),
			"rim": Color(0.46, 0.96, 0.62),
		},
		{
			"id": "negafront-splintered-self",
			"cam_pos": Vector3(0.18, 2.28, 5.65),
			"cam_target": Vector3(0.0, 2.18, 0.0),
			"rim": Color(0.62, 0.96, 0.82),
		},
		{
			"id": "npc-kaelen-warden",
			"cam_pos": Vector3(0.22, 1.80, 1.62),
			"cam_target": Vector3(0.0, 1.74, 0.02),
			"rim": Color(0.70, 0.84, 0.98),
		},
		{
			"id": "negafront-overshoot-stag",
			"cam_pos": Vector3(0.28, 2.42, 4.95),
			"cam_target": Vector3(0.0, 2.30, 0.0),
			"rim": Color(0.98, 0.78, 0.48),
		},
		{
			"id": "negafront-vanishing-wraith",
			"cam_pos": Vector3(0.24, 2.52, 4.45),
			"cam_target": Vector3(0.0, 2.42, 0.0),
			"rim": Color(0.56, 0.82, 1.0),
		},
		{
			"id": "negafront-false-positive-phantom",
			"cam_pos": Vector3(0.24, 2.46, 4.55),
			"cam_target": Vector3(0.0, 2.36, 0.0),
			"rim": Color(1.0, 0.42, 0.34),
		},
		{
			"id": "negafront-furnace-warden",
			"cam_pos": Vector3(0.28, 2.58, 5.15),
			"cam_target": Vector3(0.0, 2.42, 0.0),
			"rim": Color(1.0, 0.56, 0.22),
		},
		{
			"id": "mc-negafront",
			"cam_pos": Vector3(0.28, 2.94, 4.95),
			"cam_target": Vector3(0.0, 2.82, 0.08),
			"rim": Color(0.96, 0.36, 1.0),
		},
	]

	for spec: Dictionary in specs:
		await _bake_character_sheet(spec)

	print("Baked all %d animated 3D portrait sprite sheets (%d expressions x %d frames each) into %s" % [specs.size(), EXPRESSIONS.size(), COLS, OUT_DIR])
	get_tree().quit(0)


func _bake_character_sheet(spec: Dictionary) -> void:
	for c: Node in _stage.get_children():
		c.queue_free()
	await get_tree().process_frame

	var cid: String = str(spec["id"])
	_rim_light.light_color = spec["rim"] as Color
	_cam.position = spec["cam_pos"] as Vector3
	_cam.look_at(spec["cam_target"] as Vector3, Vector3.UP)

	var actor_info: Dictionary = _spawn_portrait_actor(cid)
	var root_node: Node3D = actor_info["root"] as Node3D
	_stage.add_child(root_node)

	# Freeze autonomous _process animations so every frame is posed deterministically
	_freeze_tree(root_node)
	var tala_staff: Node3D = root_node.find_child("SporeLanternStaff", true, false) as Node3D
	if tala_staff != null:
		tala_staff.visible = false
	await get_tree().process_frame
	await get_tree().process_frame

	var sheet: Image = Image.create(CELL_SIZE * COLS, CELL_SIZE * EXPRESSIONS.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.0, 0.0, 0.0, 0.0))

	# 6 columns: [idle_0, idle_1, idle_blink, talk_0, talk_1, talk_2]
	var col_configs: Array[Dictionary] = [
		{"mouth": 0.0, "blink": false, "bob_y": 0.000, "pitch": 0.00, "yaw": 0.00, "orbit": 0.0},
		{"mouth": 0.0, "blink": false, "bob_y": 0.016, "pitch": -0.025, "yaw": 0.035, "orbit": 0.25},
		{"mouth": 0.0, "blink": true,  "bob_y": 0.006, "pitch": 0.015, "yaw": 0.010, "orbit": 0.45},
		{"mouth": 0.48, "blink": false, "bob_y": 0.012, "pitch": -0.035, "yaw": -0.025, "orbit": 0.70},
		{"mouth": 1.00, "blink": false, "bob_y": 0.024, "pitch": -0.060, "yaw": 0.030, "orbit": 1.05},
		{"mouth": 0.30, "blink": false, "bob_y": 0.008, "pitch": 0.010, "yaw": -0.015, "orbit": 1.35},
	]

	for row_i: int in EXPRESSIONS.size():
		var expr: String = EXPRESSIONS[row_i]
		for col_i: int in COLS:
			var cfg: Dictionary = col_configs[col_i]
			_apply_pose_and_expression(
				cid,
				actor_info,
				expr,
				float(cfg["mouth"]),
				bool(cfg["blink"]),
				float(cfg["bob_y"]),
				float(cfg["pitch"]),
				float(cfg["yaw"]),
				float(cfg["orbit"])
			)
			await get_tree().process_frame
			await get_tree().process_frame
			var frame_img: Image = _sub_vp.get_texture().get_image()
			if frame_img.get_format() != Image.FORMAT_RGBA8:
				frame_img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(frame_img, Rect2i(0, 0, CELL_SIZE, CELL_SIZE), Vector2i(col_i * CELL_SIZE, row_i * CELL_SIZE))

	var save_path: String = ProjectSettings.globalize_path("%s/%s_sheet.png" % [OUT_DIR, cid])
	var err: Error = sheet.save_png(save_path)
	if err != OK:
		push_error("Failed saving portrait sheet for %s: error %d" % [cid, err])
	else:
		print("  -> baked %s (%dx%d)" % [save_path, sheet.get_width(), sheet.get_height()])


func _spawn_portrait_actor(cid: String) -> Dictionary:
	match cid:
		"mc":
			var rig: RigHinelDanka = RigHinelDanka.new()
			return {"root": rig, "rig": rig, "kind": "human"}
		"automaton":
			var rig0: RigHinel0 = RigHinel0.new()
			return {"root": rig0, "rig": rig0, "kind": "automaton"}
		"bob-the-slayer":
			var rigb: RigBobSlayer = RigBobSlayer.new()
			return {"root": rigb, "rig": rigb, "kind": "bob"}
		"shopkeeper-marta":
			var rigm: RigNpcTownsfolk = RigNpcTownsfolk.new()
			rigm.role_style = "marta"
			rigm.coat_color = Color(0.42, 0.22, 0.16)
			rigm.accent_color = Color(0.95, 0.78, 0.28)
			return {"root": rigm, "rig": rigm, "kind": "human"}
		"citizen-burnout":
			var rigd: RigNpcTownsfolk = RigNpcTownsfolk.new()
			rigd.role_style = "draftsman"
			rigd.coat_color = Color(0.20, 0.22, 0.28)
			rigd.accent_color = Color(0.68, 0.65, 0.74)
			return {"root": rigd, "rig": rigd, "kind": "draftsman"}
		"negafront-syntax":
			var root: Node3D = Node3D.new()
			var body_p: Node3D = Node3D.new()
			root.add_child(body_p)
			var ll: Node3D = Node3D.new()
			var rl: Node3D = Node3D.new()
			var orb: Node3D = Node3D.new()
			# Seat orbiting cubes slightly behind the mask so they frame Syntax without blocking its mouth!
			orb.position = Vector3(0.0, 1.85, -1.25)
			orb.scale = Vector3(0.82, 0.82, 0.55)
			body_p.add_child(ll)
			body_p.add_child(rl)
			root.add_child(orb)
			EnemyActor3D.build_syntax_visual(body_p, ll, rl, orb, 0.0)
			var mask_mi: MeshInstance3D = body_p.get_node_or_null("SyntaxPorcelainMask") as MeshInstance3D
			var mask_mat: ShaderMaterial = mask_mi.material_override as ShaderMaterial if mask_mi != null else null
			return {"root": root, "body": body_p, "orbit": orb, "mask_mat": mask_mat, "kind": "syntax"}
		"negafront-shifter":
			var root2: Node3D = Node3D.new()
			var body_p2: Node3D = Node3D.new()
			root2.add_child(body_p2)
			var orb2: Node3D = Node3D.new()
			orb2.position = Vector3(0.0, 2.15, -0.85)
			root2.add_child(orb2)
			var refs: Dictionary = EnemyActor3D.build_shifter_visual(body_p2, orb2, 0.0)
			var skel: Node3D = refs.get("skeleton", null) as Node3D
			var skull_mat: ShaderMaterial = null
			if skel != null:
				# Apply expressive neural skull texture and lift the front forehead crystal to a crown halo
				# so Shifter's glowing teal eyes & neural jaw stay 100% unobstructed in bust portraits!
				for child: Node in skel.get_children():
					if child is MeshInstance3D:
						var mi: MeshInstance3D = child as MeshInstance3D
						if mi.position.y > 2.95 and absf(mi.position.z - 0.06) < 0.08:
							var init_tex: ImageTexture = ToonCharMaterials.make_shifter_skull_texture_expr("neutral", 0.0, false)
							skull_mat = ToonCharMaterials.make_toon_material(
								Color.WHITE,
								Color(0.11, 0.08, 0.20),
								Color(0.42, 0.96, 0.90),
								0.020,
								0.0,
								init_tex,
								Color(0.18, 0.72, 0.66),
								0.42
							)
							mi.material_override = skull_mat
							mi.scale = Vector3(2.35, 2.55, 2.15)
						elif mi.position.y > 2.85 and mi.position.z > 0.16:
							# Move obstructive front forehead octahedron up into a floating crown halo
							mi.position = Vector3(0.0, 3.55, 0.05)
							mi.scale = Vector3(0.62, 0.62, 0.62)
			return {"root": root2, "body": body_p2, "orbit": orb2, "skull_mat": skull_mat, "kind": "shifter"}
		"npc-nora-tides":
			var rign: RigNoraTides = RigNoraTides.new()
			return {"root": rign, "rig": rign, "kind": "human"}
		"negafront-sludge-mire":
			var roots: Node3D = Node3D.new()
			var body_ps: Node3D = Node3D.new()
			roots.add_child(body_ps)
			var orbs: Node3D = Node3D.new()
			orbs.position = Vector3(0.0, 1.90, -0.65)
			orbs.scale = Vector3(0.88, 0.88, 0.65)
			roots.add_child(orbs)
			var srefs: Dictionary = EnemyActor3D.build_sludge_mire_visual(body_ps, orbs, 0.0)
			var core_mi: MeshInstance3D = srefs.get("core", null) as MeshInstance3D
			var core_mat: ShaderMaterial = core_mi.material_override as ShaderMaterial if core_mi != null else null
			return {"root": roots, "body": body_ps, "orbit": orbs, "core_mat": core_mat, "kind": "sludge"}
		"negafront-leakage-illusionist":
			var rootl: Node3D = Node3D.new()
			var body_pl: Node3D = Node3D.new()
			rootl.add_child(body_pl)
			var orbl: Node3D = Node3D.new()
			orbl.position = Vector3(0.0, 2.20, -1.45)
			orbl.scale = Vector3(0.90, 0.90, 0.35)
			rootl.add_child(orbl)
			var lrefs: Dictionary = EnemyActor3D.build_leakage_illusionist_visual(body_pl, orbl, 0.0)
			var mask_node: Node3D = lrefs.get("mask_node", null) as Node3D
			var mask_face: MeshInstance3D = lrefs.get("mask_face", null) as MeshInstance3D
			var mask_mat: ShaderMaterial = mask_face.material_override as ShaderMaterial if mask_face != null else null
			return {"root": rootl, "body": body_pl, "orbit": orbl, "mask_node": mask_node, "mask_mat": mask_mat, "kind": "leakage"}
		"npc-tala-bough":
			var rigt: RigTalaBough = RigTalaBough.new()
			var staff_node: Node3D = rigt.accessories.get_node_or_null("SporeLanternStaff") as Node3D
			if staff_node != null:
				staff_node.visible = false
			return {"root": rigt, "rig": rigt, "kind": "human"}
		"negafront-briar-judge":
			var rootb: Node3D = Node3D.new()
			var body_pb: Node3D = Node3D.new()
			rootb.add_child(body_pb)
			var orbb: Node3D = Node3D.new()
			orbb.position = Vector3(0.0, 2.25, -1.65)
			rootb.add_child(orbb)
			var brefs: Dictionary = EnemyActor3D.build_briar_judge_visual(body_pb, orbb, 0.0)
			var bmask: MeshInstance3D = brefs.get("mask_face", null) as MeshInstance3D
			var bmat: ShaderMaterial = bmask.material_override as ShaderMaterial if bmask != null else null
			return {"root": rootb, "body": body_pb, "orbit": orbb, "mask_mat": bmat, "kind": "briar"}
		"negafront-splintered-self":
			var roots2: Node3D = Node3D.new()
			var body_ps2: Node3D = Node3D.new()
			roots2.add_child(body_ps2)
			var orbs2: Node3D = Node3D.new()
			orbs2.position = Vector3(0.0, 0.0, 0.0)
			roots2.add_child(orbs2)
			var srefs2: Dictionary = EnemyActor3D.build_splintered_self_visual(body_ps2, orbs2, 0.0)
			# Arrange masks facing forward so the center crimson/teal/violet trio reads cleanly in portrait!
			var mlist: Array = srefs2.get("masks", []) as Array
			if mlist.size() >= 3:
				(mlist[0] as Node3D).position = Vector3(0.0, 2.40, 0.85)
				(mlist[1] as Node3D).position = Vector3(-0.98, 2.16, 0.35)
				(mlist[2] as Node3D).position = Vector3(0.98, 2.16, 0.35)
			return {"root": roots2, "body": body_ps2, "orbit": orbs2, "mask_mat": srefs2.get("mask_mat", null), "kind": "splinter"}
		"npc-kaelen-warden":
			var rigk: RigKaelenWarden = RigKaelenWarden.new()
			return {"root": rigk, "rig": rigk, "kind": "human"}
		"negafront-overshoot-stag":
			var r_os: Node3D = Node3D.new()
			var b_os: Node3D = Node3D.new()
			var o_os: Node3D = Node3D.new()
			o_os.position = Vector3(0.0, 2.0, -1.3)
			r_os.add_child(b_os)
			r_os.add_child(o_os)
			var ref_os: Dictionary = EnemyActor3D.build_overshoot_stag_visual(b_os, o_os, 0.0)
			return {"root": r_os, "body": b_os, "orbit": o_os, "mask_mat": ref_os.get("mask_mat", null), "kind": "p3boss", "accent": Color(0.98, 0.72, 0.34), "base": Color(0.76, 0.86, 0.96)}
		"negafront-vanishing-wraith":
			var r_vw: Node3D = Node3D.new()
			var b_vw: Node3D = Node3D.new()
			var o_vw: Node3D = Node3D.new()
			o_vw.position = Vector3(0.0, 2.2, -1.0)
			r_vw.add_child(b_vw)
			r_vw.add_child(o_vw)
			var ref_vw: Dictionary = EnemyActor3D.build_vanishing_wraith_visual(b_vw, o_vw, 0.0)
			return {"root": r_vw, "body": b_vw, "orbit": o_vw, "mask_mat": ref_vw.get("mask_mat", null), "kind": "p3boss", "accent": Color(0.46, 0.82, 1.0), "base": Color(0.74, 0.86, 0.98)}
		"negafront-false-positive-phantom":
			var r_fp: Node3D = Node3D.new()
			var b_fp: Node3D = Node3D.new()
			var o_fp: Node3D = Node3D.new()
			o_fp.position = Vector3(0.0, 2.1, -1.2)
			r_fp.add_child(b_fp)
			r_fp.add_child(o_fp)
			var ref_fp: Dictionary = EnemyActor3D.build_false_positive_phantom_visual(b_fp, o_fp, 0.0)
			return {"root": r_fp, "body": b_fp, "orbit": o_fp, "mask_mat": ref_fp.get("mask_mat", null), "kind": "p3boss", "accent": Color(1.0, 0.28, 0.26), "base": Color(0.84, 0.82, 0.86)}
		"negafront-furnace-warden":
			var r_fw: Node3D = Node3D.new()
			var b_fw: Node3D = Node3D.new()
			var o_fw: Node3D = Node3D.new()
			o_fw.position = Vector3(0.0, 1.8, -1.2)
			r_fw.add_child(b_fw)
			r_fw.add_child(o_fw)
			var ref_fw: Dictionary = EnemyActor3D.build_furnace_warden_visual(b_fw, o_fw, 0.0)
			return {"root": r_fw, "body": b_fw, "orbit": o_fw, "mask_mat": ref_fw.get("mask_mat", null), "kind": "p3boss", "accent": Color(1.0, 0.52, 0.16), "base": Color(0.32, 0.28, 0.28)}
		"mc-negafront":
			var r_mn: Node3D = Node3D.new()
			var b_mn: Node3D = Node3D.new()
			var o_mn: Node3D = Node3D.new()
			o_mn.position = Vector3(0.0, 2.15, -2.05)
			r_mn.add_child(b_mn)
			r_mn.add_child(o_mn)
			var ref_mn: Dictionary = EnemyActor3D.build_mc_negafront_visual(b_mn, o_mn, 0.0)
			return {"root": r_mn, "body": b_mn, "orbit": o_mn, "mask_mat": ref_mn.get("mask_mat", null), "kind": "p3boss", "accent": Color(0.96, 0.34, 1.0), "base": Color(0.28, 0.21, 0.36)}
		_:
			var fallback: RigHinelDanka = RigHinelDanka.new()
			return {"root": fallback, "rig": fallback, "kind": "human"}


func _apply_pose_and_expression(
	_cid: String,
	info: Dictionary,
	expr: String,
	mouth: float,
	blink: bool,
	bob_y: float,
	pitch: float,
	yaw: float,
	orbit: float
) -> void:
	var kind: String = str(info["kind"])

	# Emotional posture offsets (subtle, expressive silhouette shift per emotion)
	var expr_pitch: float = 0.0
	var expr_roll: float = 0.0
	var expr_lift: float = 0.0
	match expr:
		"smile":
			expr_pitch = -0.05
			expr_roll = 0.05
			expr_lift = 0.012
		"sad":
			expr_pitch = 0.14
			expr_roll = -0.06
			expr_lift = -0.020
		"worried":
			expr_pitch = 0.06
			expr_roll = 0.08
			expr_lift = -0.010
		"determined":
			expr_pitch = -0.06
			expr_roll = -0.02
			expr_lift = 0.006
		"surprised":
			expr_pitch = -0.10
			expr_roll = 0.0
			expr_lift = 0.024

	if kind == "human" or kind == "bob" or kind == "draftsman" or kind == "automaton":
		var rig: CharacterVisual3D = info["rig"] as CharacterVisual3D
		if rig.has_method("set_portrait_expression"):
			rig.call("set_portrait_expression", expr, mouth, blink)
		rig.position = Vector3(0.0, bob_y + expr_lift, 0.0)
		var base_torso_x: float = 0.14 if kind == "draftsman" else (0.10 if kind == "bob" else 0.0)
		var base_head_x: float = 0.02 if kind == "draftsman" else (-0.06 if kind == "bob" else 0.0)
		rig.torso.rotation = Vector3(base_torso_x + expr_pitch * 0.30, yaw * 0.35, expr_roll * 0.30)
		rig.head.rotation = Vector3(base_head_x + expr_pitch + pitch, yaw + 0.06, expr_roll)
	elif kind == "syntax":
		var body_p: Node3D = info["body"] as Node3D
		var orb: Node3D = info["orbit"] as Node3D
		var mask_mat: ShaderMaterial = info["mask_mat"] as ShaderMaterial
		if mask_mat != null:
			mask_mat.set_shader_parameter("albedo_tex", ToonCharMaterials.make_syntax_mask_texture_expr(expr, mouth, blink))
			mask_mat.set_shader_parameter("emission_energy", 0.25 + mouth * 0.35)
		body_p.position = Vector3(0.0, (bob_y + expr_lift) * 2.5, 0.0)
		body_p.rotation = Vector3(expr_pitch * 0.8 + pitch, yaw * 1.4, expr_roll * 1.3)
		if orb != null:
			orb.rotation.y = orbit
	elif kind == "shifter":
		var body_p2: Node3D = info["body"] as Node3D
		var orb2: Node3D = info["orbit"] as Node3D
		var skull_mat: ShaderMaterial = info["skull_mat"] as ShaderMaterial
		if skull_mat != null:
			skull_mat.set_shader_parameter("albedo_tex", ToonCharMaterials.make_shifter_skull_texture_expr(expr, mouth, blink))
			skull_mat.set_shader_parameter("emission_energy", 0.35 + mouth * 0.50)
		body_p2.position = Vector3(0.0, (bob_y + expr_lift) * 2.2, 0.0)
		body_p2.rotation = Vector3(expr_pitch * 0.7 + pitch, yaw * 1.3, expr_roll * 1.1)
		if orb2 != null:
			orb2.rotation.y = -orbit
	elif kind == "sludge":
		var body_ps: Node3D = info["body"] as Node3D
		var orbs: Node3D = info["orbit"] as Node3D
		var core_mat: ShaderMaterial = info["core_mat"] as ShaderMaterial
		if core_mat != null:
			core_mat.set_shader_parameter("albedo_tex", EnemyActor3D.make_sludge_core_texture_expr(expr, mouth, blink))
			core_mat.set_shader_parameter("emission_energy", 0.72 + mouth * 0.45)
		body_ps.position = Vector3(0.0, (bob_y + expr_lift) * 2.0, 0.0)
		body_ps.rotation = Vector3(expr_pitch * 0.6 + pitch, yaw * 1.1, expr_roll * 0.9)
		if orbs != null:
			orbs.rotation.y = orbit
	elif kind == "leakage":
		var body_pl: Node3D = info["body"] as Node3D
		var orbl: Node3D = info["orbit"] as Node3D
		var mask_node: Node3D = info["mask_node"] as Node3D
		var mask_mat: ShaderMaterial = info["mask_mat"] as ShaderMaterial
		if mask_mat != null:
			mask_mat.set_shader_parameter("albedo_tex", EnemyActor3D.make_leakage_mask_texture_expr(expr, mouth, blink))
			mask_mat.set_shader_parameter("emission_energy", 0.36 + mouth * 0.42)
		body_pl.position = Vector3(0.0, (bob_y + expr_lift) * 2.2, 0.0)
		body_pl.rotation = Vector3(expr_pitch * 0.65 + pitch, yaw * 1.2, expr_roll * 1.0)
		if mask_node != null:
			mask_node.rotation.y = sin(orbit * 1.8) * 0.14
		if orbl != null:
			orbl.rotation.y = -orbit
	elif kind == "briar":
		var b_body: Node3D = info["body"] as Node3D
		var b_orb: Node3D = info["orbit"] as Node3D
		var b_mat: ShaderMaterial = info["mask_mat"] as ShaderMaterial
		if b_mat != null:
			b_mat.set_shader_parameter("albedo_tex", EnemyActor3D.make_briar_mask_texture_expr(expr, mouth, blink))
		b_body.position = Vector3(0.0, (bob_y + expr_lift) * 1.8, 0.0)
		b_body.rotation = Vector3(expr_pitch * 0.5 + pitch, yaw * 1.0, expr_roll * 0.8)
		if b_orb != null:
			b_orb.rotation.y = orbit
	elif kind == "splinter":
		var sp_body: Node3D = info["body"] as Node3D
		var sp_orb: Node3D = info["orbit"] as Node3D
		var sp_mat: ShaderMaterial = info["mask_mat"] as ShaderMaterial
		if sp_mat != null:
			sp_mat.set_shader_parameter("albedo_tex", EnemyActor3D.make_splinter_mask_texture_expr(expr, mouth, blink, Color(0.96, 0.40, 0.36)))
		sp_body.position = Vector3(0.0, (bob_y + expr_lift) * 1.8, 0.0)
		if sp_orb != null:
			sp_orb.rotation.y = sin(orbit * 1.4) * 0.14
	elif kind == "p3boss":
		var p_body: Node3D = info["body"] as Node3D
		var p_orb: Node3D = info["orbit"] as Node3D
		var p_mat: ShaderMaterial = info["mask_mat"] as ShaderMaterial
		if p_mat != null:
			p_mat.set_shader_parameter("albedo_tex", EnemyActor3D.make_phase3_boss_texture_expr(expr, mouth, blink, info["accent"] as Color, info["base"] as Color))
		p_body.position = Vector3(0.0, (bob_y + expr_lift) * 1.8, 0.0)
		p_body.rotation = Vector3(expr_pitch * 0.55 + pitch, yaw * 1.0, expr_roll * 0.85)
		if p_orb != null:
			p_orb.rotation.y = orbit


func _freeze_tree(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	if node is GPUParticles3D:
		(node as GPUParticles3D).emitting = false
	for child: Node in node.get_children():
		_freeze_tree(child)
