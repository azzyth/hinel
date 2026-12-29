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


func _freeze_tree(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	if node is GPUParticles3D:
		(node as GPUParticles3D).emitting = false
	for child: Node in node.get_children():
		_freeze_tree(child)
