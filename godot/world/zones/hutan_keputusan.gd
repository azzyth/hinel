class_name ZoneHutanKeputusan
extends ZoneBase

## Zone 5: Hutan Keputusan (Chapter 3 — Lush Emerald Clockwork Forest).
## Indivisible-inspired painterly emerald glade: dappled wind-swaying sunlight floor shader,
## 7 diagonal volumetric god-rays, gnarled clockwork trees gripping mossy bevelled ruins,
## MultiMesh lush grass & pastel wildflowers, swirling falling leaves + bioluminescent pollen +
## wind airflow ribbons, interactive 3-Node "Binary Split" ML puzzle, and Mother Tree Ensemble Shrine.

const SPLIT_NODES: Array = [
	{
		"key": "puzzle.hutan.split_root",
		"name": "Root Split (Gini)",
		"pos": Vector3(-5.8, 0.0, -2.6),
		"lesson": "Root split calibrated: Gini impurity dropped sharply along the primary threshold.",
	},
	{
		"key": "puzzle.hutan.split_branch",
		"name": "Branch Split (Entropy)",
		"pos": Vector3(-0.2, 0.0, 2.2),
		"lesson": "Branch split calibrated: information gain separated the mixed classes cleanly.",
	},
	{
		"key": "puzzle.hutan.prune_lock",
		"name": "Pruning Lock (Max Depth)",
		"pos": Vector3(5.0, 0.0, -2.8),
		"lesson": "Max depth pruned: overfitting leaves trimmed before memorizing forest noise.",
	},
]

var _tree_gears: Array[Node3D] = []
var _mother_orbit: Node3D = null
var _mother_ring: MeshInstance3D = null
var _shrines: Dictionary = {}
var _east_bridge_glow: MeshInstance3D = null
var _tala_npc: NpcBillboard = null
var _briar_effigy: Node3D = null
var _splinter_effigy: Node3D = null
var _note2_plinth: Node3D = null
var _t: float = 0.0


func _ready() -> void:
	zone_id = "hutan_keputusan"
	zone_title = "Hutan Keputusan"
	zone_subtitle = "Emerald Clockwork Forest · Root Gate & Binary Crossroads"
	camera_bounds_xz = Rect2(-11.0, -4.6, 22.0, 8.2)
	spawn_points = {
		"default": Vector3(-11.8, 0.0, 0.4),
		"from_pelabuhan": Vector3(-11.8, 0.0, 0.4),
		"from_mental": Vector3(-8.2, 0.0, 5.2),
		"from_puncak": Vector3(12.2, 0.0, -0.4),
		"from_benteng": Vector3(11.6, 0.0, 4.4),
	}

	setup_steampunk_environment(
		Color(0.310, 0.722, 0.584),
		Color(0.149, 0.361, 0.263),
		0.75,
		Color(0.42, 0.74, 0.58),
		0.022,
		Color(1.0, 0.953, 0.690),
		1.15,
		Vector3(-40.0, -34.0, 0.0)
	)

	var ground_mat: Material = ProceduralMaterials.forest_moss_ground()
	var moss_stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.30, 0.35, 0.35), Color(0.20, 0.24, 0.25), Color(0.20, 0.58, 0.24), 0.74, 0.9
	)
	var brass_mat: Material = ProceduralMaterials.brushed_brass()

	# === LUSH DAPPLED EMERALD FOREST FLOOR (34 x 18 m) ===
	add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(34.0, 1.0, 18.0), ground_mat, "ForestGladeFloor")
	# Terraced mossy stone ruins along north edge (Indivisible depth framing!)
	add_solid_box(Vector3(0.0, 1.6, -8.8), Vector3(34.0, 4.2, 2.2), moss_stone, "NorthRuinTerrace")
	add_invisible_boundary(Vector3(0.0, 1.2, 7.6), Vector3(34.0, 2.6, 0.5), "SouthForestGuard")
	add_invisible_boundary(Vector3(-16.4, 1.2, 0.0), Vector3(0.5, 2.6, 18.0), "WestForestGuard")
	add_invisible_boundary(Vector3(16.4, 1.2, 0.0), Vector3(0.5, 2.6, 18.0), "EastForestGuard")

	# Distant ruined Kaanul watchtower silhouette behind the canopy
	add_decor_box(Vector3(-2.5, 6.4, -14.5), Vector3(4.2, 12.8, 3.6), moss_stone)
	add_decor_box(Vector3(-2.5, 13.0, -14.5), Vector3(4.8, 0.8, 4.2), moss_stone)

	# === GNARLED CLOCKWORK EMERALD TREES & MULTI-MESH GRASS / WILDFLOWERS ===
	var tree_spots: Array = [
		[Vector3(-12.5, 0.0, -6.2), 1.15, 11],
		[Vector3(-7.4, 0.0, -6.8), 1.25, 22],
		[Vector3(-1.8, 0.0, -6.5), 1.10, 33],
		[Vector3(12.2, 0.0, -6.4), 1.20, 44],
		[Vector3(-13.8, 0.0, 5.4), 0.95, 55],
		[Vector3(2.8, 0.0, 6.8), 1.05, 66],
		[Vector3(13.6, 0.0, 6.2), 1.00, 77],
	]
	for tdata: Array in tree_spots:
		var tp: Dictionary = ForestProps.build_clockwork_tree(tdata[0] as Vector3, float(tdata[1]), int(tdata[2]))
		add_child(tp["root"] as Node3D)
		if tp.get("gear", null) is Node3D:
			_tree_gears.append(tp["gear"] as Node3D)

	var meadow: Node3D = ForestProps.build_grass_and_wildflower_meadow(850, 160, 15.2, 6.8, 303)
	add_child(meadow)
	tag_clutter_lod(meadow)

	# === LANDMARK 1: GERBANG AKAR (ROOT NODE GATE — WEST -> JALUR KABUT AKAR) ===
	var root_gate: Node3D = ForestProps.build_root_gate_arch(Vector3(-15.2, 0.0, 0.4), 0.0)
	add_child(root_gate)
	add_interactable(
		Vector3(-13.5, 0.0, 0.4),
		"back-pelabuhan",
		"Salt-to-Canopy Road · Jalur Kabut Akar",
		"zone",
		"jalur_kabut_akar",
		{},
		"from_hutan",
		2.0,
		root_gate,
		Vector3(-14.6, 2.7, 0.4)
	)

	# === CHAPTER 3 NPC: TALA OF THE MOSS GEAR ===
	_tala_npc = NpcBillboard.new()
	_tala_npc.name = "NpcTalaBough"
	_tala_npc.position = Vector3(-9.2, 0.0, 2.2)
	_tala_npc.sprite_sheet_path = "npc-tala-bough"
	_tala_npc.set("npc_style", "tala")
	_tala_npc.coat_color = Color(0.16, 0.36, 0.24)
	_tala_npc.accent_color = Color(0.72, 0.42, 0.22)
	add_child(_tala_npc)
	add_interactable(
		Vector3(-9.2, 0.0, 3.2),
		"hutan-tala-intro",
		"Speak with Tala",
		"dialogue",
		"hutan-tala-intro",
		{"kind": "not", "condition": {"kind": "flag", "key": "story.bab3.tala-met"}},
		"default",
		1.85,
		_tala_npc,
		Vector3(-9.2, 2.25, 2.2)
	)
	add_interactable(
		Vector3(-9.2, 0.0, 3.2),
		"hutan-hubris-mistake",
		"Override Windbreak Lanterns (Tala)",
		"dialogue",
		"hutan-hubris-mistake",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "story.bab3.tala-met"},
				{"kind": "not", "condition": {"kind": "flag", "key": "story.bab3.hubris-seen"}},
			],
		},
		"default",
		1.85,
		_tala_npc,
		Vector3(-9.2, 2.25, 2.2)
	)

	# === CHAPTER 3 MID-BOSS: BRIAR-JUDGE (Unpruned Decision Tree) ===
	_briar_effigy = Node3D.new()
	_briar_effigy.name = "BriarJudgeEffigy"
	_briar_effigy.position = Vector3(-3.2, 0.0, -3.2)
	add_child(_briar_effigy)
	var b_orb: Node3D = Node3D.new()
	b_orb.position = Vector3(0.0, 2.0, 0.0)
	_briar_effigy.add_child(b_orb)
	EnemyActor3D.build_briar_judge_visual(_briar_effigy, b_orb, 0.017)
	add_interactable(
		Vector3(-3.2, 0.0, -1.6),
		"boss-briar-judge",
		"Confront Briar-Judge",
		"dialogue",
		"hutan-briar-intro",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "story.bab3.hubris-seen"},
				{"kind": "not", "condition": {"kind": "flag", "key": "story.bab3.briar-defeated"}},
			],
		},
		"default",
		2.05,
		_briar_effigy,
		Vector3(-3.2, 2.7, -3.2)
	)

	# === PIONEER NOTE #2: CONVOLUTION FORGE (Yann LeCun withheld until Ch.5) ===
	_note2_plinth = BiomeVfx.build_kaanul_crystal_pillar(Vector3(2.4, 0.0, -4.4), Color(0.95, 0.78, 0.36), 1.9)
	add_child(_note2_plinth)
	add_interactable(
		Vector3(2.4, 0.0, -3.0),
		"pioneer-note-2",
		"Inspect Bark Scroll",
		"dialogue",
		"hutan-pioneer-note-2",
		{},
		"default",
		1.85,
		_note2_plinth,
		Vector3(2.4, 2.1, -4.4)
	)

	# === CHAPTER 3 BOSS: SPLINTERED-SELF (Ensemble / High Variance) ===
	_splinter_effigy = Node3D.new()
	_splinter_effigy.name = "SplinteredSelfEffigy"
	_splinter_effigy.position = Vector3(8.8, 0.0, -1.2)
	add_child(_splinter_effigy)
	var sp_orb: Node3D = Node3D.new()
	sp_orb.position = Vector3(0.0, 0.0, 0.0)
	_splinter_effigy.add_child(sp_orb)
	EnemyActor3D.build_splintered_self_visual(_splinter_effigy, sp_orb, 0.020)
	add_interactable(
		Vector3(8.8, 0.0, 0.4),
		"boss-splintered-self",
		"Confront Splintered-Self",
		"dialogue",
		"hutan-splintered-intro",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "story.bab3.briar-defeated"},
				{"kind": "flag", "key": "puzzle.hutan.tree_pruned"},
				{"kind": "not", "condition": {"kind": "flag", "key": "story.bab3.splintered-defeated"}},
			],
		},
		"default",
		2.15,
		_splinter_effigy,
		Vector3(8.8, 2.8, -1.2)
	)

	# Root Tablet explaining Decision Trees & Gini Impurity
	var tablet: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-10.2, 0.0, -2.5), Color(0.31, 0.92, 0.68), 2.0)
	add_child(tablet)
	add_interactable(
		Vector3(-10.2, 0.0, -1.0),
		"root-tablet",
		"Read Root Node Tablet",
		"dialogue",
		"hutan-root-tablet",
		{},
		"default",
		1.85,
		tablet,
		Vector3(-10.2, 2.2, -2.5)
	)

	# === LANDMARK 2: ABYSS ROOT CONDUIT (SOUTH-WEST -> RUANG MENTAL) ===
	var abyss_ring: MeshInstance3D = MeshInstance3D.new()
	var arq: QuadMesh = QuadMesh.new()
	arq.size = Vector2(2.6, 2.6)
	abyss_ring.mesh = arq
	abyss_ring.position = Vector3(-8.2, 0.04, 6.0)
	abyss_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	abyss_ring.material_override = ProceduralMaterials.circuit_ring(Color(0.75, 0.34, 0.96), -0.85, 1.8)
	add_child(abyss_ring)
	var abyss_pillar: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-9.7, 0.0, 5.8), Color(0.78, 0.36, 0.98), 2.1)
	add_child(abyss_pillar)
	add_interactable(
		Vector3(-8.2, 0.0, 5.8),
		"to-mental-secret",
		"Abyss Conduit: Ruang Mental",
		"zone",
		"ruang_mental",
		{},
		"from_hutan",
		1.9,
		abyss_pillar,
		Vector3(-8.2, 1.8, 6.0)
	)

	# === LANDMARK 3: BINARY SPLIT CROSSROADS (3 CONDITION LANTERN SHRINES) ===
	for sdef_var: Variant in SPLIT_NODES:
		var sdef: Dictionary = sdef_var as Dictionary
		var skey: String = str(sdef["key"])
		var sname: String = str(sdef["name"])
		var spos: Vector3 = sdef["pos"] as Vector3
		var slesson: String = str(sdef["lesson"])
		var spack: Dictionary = ForestProps.build_condition_lantern_shrine(spos, skey.replace(".", "_"))
		var sroot: Node3D = spack["root"] as Node3D
		add_child(sroot)
		var prop: InteractableProp = add_interactable(
			spos + Vector3(0.0, 0.0, 1.15 if spos.z < 0.0 else -1.15),
			skey,
			"Calibrate " + sname,
			"custom",
			skey,
			{},
			"default",
			1.95,
			sroot,
			spos + Vector3(0.0, 2.5, 0.0)
		)
		prop.triggered.connect(func(_p: InteractableProp) -> void:
			_on_split_node_activated(skey, sname, slesson)
		)
		spack["prop"] = prop
		_shrines[skey] = spack

	# === LANDMARK 4: KUIL POHON INDUK (MOTHER TREE ENSEMBLE SHRINE — NORTH-EAST) ===
	var mother_pack: Dictionary = ForestProps.build_mother_tree_shrine(Vector3(6.8, 0.0, -4.4))
	var mother_root: Node3D = mother_pack["root"] as Node3D
	add_child(mother_root)
	if mother_pack.get("gear", null) is Node3D:
		_tree_gears.append(mother_pack["gear"] as Node3D)
	_mother_orbit = mother_pack["orbit"] as Node3D
	_mother_ring = mother_pack["ring"] as MeshInstance3D

	add_interactable(
		Vector3(6.8, 0.0, -2.5),
		"mother-tree-shrine",
		"Commune with Mother Tree Ensemble",
		"dialogue",
		"hutan-ensemble-shrine",
		{"kind": "flag", "key": "puzzle.hutan.tree_pruned"},
		"default",
		2.2,
		mother_root,
		Vector3(6.8, 3.2, -3.2)
	)

	# === LANDMARK 5: EAST BRIDGE -> PUNCAK GRADIEN & IRON RAIL -> BENTENG BESI ===
	var east_gate: Node3D = ForestProps.build_root_gate_arch(Vector3(15.2, 0.0, -0.4), 180.0)
	add_child(east_gate)
	_east_bridge_glow = add_decor_box(
		Vector3(15.0, 1.8, -0.4),
		Vector3(0.18, 3.2, 2.6),
		ProceduralMaterials.glowing_glass(Color(0.96, 0.78, 0.56), 2.2, 0.76)
	)
	add_interactable(
		Vector3(13.6, 0.0, -0.4),
		"to-puncak",
		"3-Tier Ascent: Jalur Lereng Angin",
		"zone",
		"jalur_lereng_angin",
		{"kind": "flag", "key": "story.bab3.complete"},
		"from_hutan",
		2.0,
		east_gate,
		Vector3(14.5, 2.8, -0.4)
	)

	var iron_spur: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(14.2, 0.0, 4.6), Color(1.0, 0.38, 0.22), 2.4)
	add_child(iron_spur)
	add_decor_box(Vector3(14.4, 0.08, 4.6), Vector3(3.4, 0.12, 1.2), brass_mat)
	add_interactable(
		Vector3(12.8, 0.0, 4.6),
		"to-benteng",
		"Iron Rail: Benteng Besi",
		"zone",
		"benteng_besi",
		{"kind": "flag", "key": "story.bab4.complete"},
		"from_hutan",
		1.9,
		iron_spur,
		Vector3(14.2, 2.6, 4.6)
	)

	# === 7 PROMINENT DIAGONAL VOLUMETRIC GOD-RAYS (INDIVISIBLE PAINTOVER COMPOSITION!) ===
	var ray_col: Color = Color(0.867, 0.973, 0.780)
	var ray_specs: Array = [
		[Vector3(-11.2, 3.6, -2.2), 2.4, 9.2, Vector3(14.0, 0.0, -32.0), 0.42],
		[Vector3(-6.4, 3.8, -1.6), 2.8, 9.6, Vector3(16.0, 0.0, -34.0), 0.46],
		[Vector3(-1.4, 3.5, 0.2), 2.2, 8.8, Vector3(14.0, 0.0, -30.0), 0.38],
		[Vector3(3.2, 3.8, -1.8), 2.6, 9.4, Vector3(16.0, 0.0, -33.0), 0.44],
		[Vector3(7.4, 4.0, -2.4), 3.0, 10.0, Vector3(15.0, 0.0, -32.0), 0.46],
		[Vector3(11.8, 3.5, -0.6), 2.2, 8.6, Vector3(14.0, 0.0, -30.0), 0.36],
		[Vector3(-3.8, 3.2, 3.6), 1.9, 7.8, Vector3(12.0, 0.0, -28.0), 0.34],
	]
	for rs: Array in ray_specs:
		add_child(BiomeVfx.build_god_ray_shaft(rs[0] as Vector3, float(rs[1]), float(rs[2]), rs[3] as Vector3, ray_col, float(rs[4])))

	# === RICH DUAL-TIER FOREST WIND & PARTICLE LAYERS (PC Ultra -> Mobile Lite 0.20x) ===
	# 1. Swirling Falling Leaves: 1500 PC Ultra / 300 Mobile Lite
	var leaves: GPUParticles3D = ForestProps.build_swirling_leaves_particles(Vector3(16.5, 3.8, 8.5), 1500)
	leaves.position = Vector3(-1.0, 4.8, -0.5)
	add_child(leaves)

	# 2. Floating Forest Pollen & Bioluminescent Spores: 800 PC Ultra / 160 Mobile Lite
	var spores: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(15.5, 2.8, 7.5),
		Color(0.66, 1.0, 0.62, 0.68),
		800,
		Vector3(0.32, 0.06, 0.14),
		0.08,
		0.26,
		Vector2(0.08, 0.08),
		6.8
	)
	spores.position = Vector3(0.0, 2.4, 0.0)
	add_child(spores)

	# 3. Wind Airflow Ribbons: 140 PC Ultra / 28 Mobile Lite
	var ribbons: GPUParticles3D = ForestProps.build_wind_ribbon_particles(Vector3(14.0, 2.2, 7.0), 140)
	ribbons.position = Vector3(-3.0, 2.6, 0.0)
	add_child(ribbons)

	# 4. Sunlit Forest Mist hovering over moss & brook: 180 PC Ultra / 36 Mobile Lite
	var mist: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(14.0, 0.4, 4.2),
		Color(0.62, 0.94, 0.80, 0.18),
		180,
		Vector3(0.45, 0.04, 0.15),
		0.15,
		0.45,
		Vector2(0.85, 0.85),
		5.4,
		false
	)
	mist.position = Vector3(0.0, 0.55, 3.8)
	add_child(mist)

	if GameState:
		GameState.state_changed.connect(_sync_forest_state)
	_sync_forest_state()


func _on_split_node_activated(flag_key: String, node_name: String, lesson_msg: String) -> void:
	if not GameState:
		return
	if bool(GameState.get_flag(flag_key, false)):
		GameState.emit_notice("%s is already balanced." % node_name)
		return

	GameState.set_flag(flag_key, true)
	var spack: Dictionary = _shrines.get(flag_key, {}) as Dictionary
	var halo: Node3D = spack.get("halo", null) as Node3D
	if halo != null and DisplayServer.get_name() != "headless":
		var tw: Tween = create_tween()
		tw.tween_property(halo, "rotation_degrees:y", halo.rotation_degrees.y + 360.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	GameState.emit_notice(lesson_msg)
	_check_all_splits_calibrated()


func _check_all_splits_calibrated() -> void:
	if not GameState:
		return
	if get_calibrated_split_count() >= SPLIT_NODES.size() and not bool(GameState.get_flag("puzzle.hutan.tree_pruned", false)):
		GameState.set_flag("puzzle.hutan.tree_pruned", true)
		GameState.unlock_codex("decision-trees")
		if not bool(GameState.get_flag("puzzle.hutan.rewarded", false)):
			GameState.set_flag("puzzle.hutan.rewarded", true)
			GameState.add_scrap(30)
			GameState.player["insight"] = int(GameState.player.get("insight", 0)) + 1
			GameState.state_changed.emit()
		GameState.emit_notice("All 3 Decision Nodes calibrated (+30 Scrap, +1 Insight)! The Mother Tree Ensemble awaits.")


func get_calibrated_split_count() -> int:
	if not GameState:
		return 0
	var c: int = 0
	for sdef_var: Variant in SPLIT_NODES:
		if bool(GameState.get_flag(str((sdef_var as Dictionary)["key"]), false)):
			c += 1
	return c


func _sync_forest_state() -> void:
	for sdef_var: Variant in SPLIT_NODES:
		var sdef: Dictionary = sdef_var as Dictionary
		var skey: String = str(sdef["key"])
		var sname: String = str(sdef["name"])
		var pure: bool = bool(GameState.get_flag(skey, false)) if GameState else false
		var spack: Dictionary = _shrines.get(skey, {}) as Dictionary
		if spack.is_empty():
			continue
		var cmat: StandardMaterial3D = spack.get("crystal_mat", null) as StandardMaterial3D
		var light: OmniLight3D = spack.get("light", null) as OmniLight3D
		var prop: InteractableProp = spack.get("prop", null) as InteractableProp
		var col: Color = Color(0.247, 0.90, 0.72) if pure else Color(0.98, 0.52, 0.24)
		if cmat != null:
			cmat.albedo_color = col
			cmat.emission = col
		if light != null:
			light.light_color = col
		if prop != null:
			prop.label = ("%s (Pure)" % sname) if pure else ("Calibrate " + sname)

	var pruned: bool = bool(GameState.get_flag("puzzle.hutan.tree_pruned", false)) if GameState else false
	var bab3_done: bool = bool(GameState.get_flag("story.bab3.complete", false)) if GameState else false
	var briar_down: bool = bool(GameState.get_flag("story.bab3.briar-defeated", false)) if GameState else false
	var splinter_down: bool = bool(GameState.get_flag("story.bab3.splintered-defeated", false)) if GameState else false
	if _briar_effigy != null:
		_briar_effigy.visible = not briar_down
	if _splinter_effigy != null:
		_splinter_effigy.visible = briar_down and pruned and not splinter_down
	if _mother_ring != null:
		_mother_ring.visible = pruned
	if _east_bridge_glow != null:
		_east_bridge_glow.visible = bab3_done


func _process(delta: float) -> void:
	_t += delta
	for g: Node3D in _tree_gears:
		if is_instance_valid(g):
			g.rotate_z(delta * 0.45)
	if _mother_orbit != null:
		_mother_orbit.rotate_y(delta * 0.85)
		_mother_orbit.position.y = 2.3 + sin(_t * 1.8) * 0.14
	if _briar_effigy != null and _briar_effigy.visible:
		_briar_effigy.position.y = sin(_t * 1.9) * 0.08
	if _splinter_effigy != null and _splinter_effigy.visible:
		_splinter_effigy.position.y = sin(_t * 2.1) * 0.12
	for skey_var: Variant in _shrines.keys():
		var spack: Dictionary = _shrines[skey_var] as Dictionary
		var halo: Node3D = spack.get("halo", null) as Node3D
		if halo != null:
			halo.rotate_y(delta * 0.65)
			halo.position.y = 2.15 + sin(_t * 2.1 + float(str(skey_var).length())) * 0.08
