class_name ZoneBentengBesi
extends ZoneBase

## Zone 7: Benteng Besi (Chapter 5 — Hellish Forge Industrial & Ash).
## Features molten iron grate flooring, Main Gear Gate, Hidden-Layer Blast Furnaces,
## sweeping cold patrol searchlights, rising embers + falling ash + heavy smoke plumes,
## the Authority "WANTED: DEAD OR ALIVE" 5-ML-Pioneer Poster Wall (Andrew Ng, Yann LeCun,
## Geoffrey Hinton, Yoshua Bengio, Fei-Fei Li), and a strict Reverse-Order Backpropagation puzzle (3 -> 2 -> 1).

const LAYER_NODES: Array = [
	{
		"layer": 3,
		"key": "puzzle.benteng.layer_3",
		"req": "",
		"name": "Layer 3: Output Loss",
		"pos": Vector3(6.6, 0.0, -2.2),
		"lesson": "Layer 3 active: output error gradient dL/dy computed at the furnace core.",
	},
	{
		"layer": 2,
		"key": "puzzle.benteng.layer_2",
		"req": "puzzle.benteng.layer_3",
		"name": "Layer 2: Hidden Chain",
		"pos": Vector3(0.0, 0.0, 2.2),
		"lesson": "Layer 2 active: chain rule propagated gradients cleanly across hidden furnaces.",
	},
	{
		"layer": 1,
		"key": "puzzle.benteng.layer_1",
		"req": "puzzle.benteng.layer_2",
		"name": "Layer 1: Input Weights",
		"pos": Vector3(-6.6, 0.0, -2.2),
		"lesson": "Layer 1 active: early weights updated without vanishing gradients!",
	},
]

var _floor_mat: ShaderMaterial = null
var _gate_gears: Array[Node3D] = []
var _searchlights: Array[Node3D] = []
var _nodes: Dictionary = {}
var _core_ring: MeshInstance3D = null
var _pusat_glow: MeshInstance3D = null
var _t: float = 0.0


func _ready() -> void:
	zone_id = "benteng_besi"
	zone_title = "Benteng Besi"
	zone_subtitle = "Iron Furnace Citadel · Hidden Layers & Authority Control"
	camera_bounds_xz = Rect2(-11.0, -4.6, 22.0, 8.2)
	spawn_points = {
		"default": Vector3(-11.8, 0.0, 0.6),
		"from_hutan": Vector3(-11.6, 0.0, 3.8),
		"from_puncak": Vector3(-11.8, 0.0, -2.4),
		"from_pusat": Vector3(12.2, 0.0, 0.4),
	}

	setup_steampunk_environment(
		Color(0.102, 0.055, 0.047),
		Color(0.36, 0.18, 0.14),
		0.60,
		Color(0.26, 0.10, 0.08),
		0.025,
		Color(0.56, 0.70, 0.85),
		0.78,
		Vector3(-46.0, -28.0, 0.0)
	)

	_floor_mat = ProceduralMaterials.forge_grate_floor()
	var fortress_wall: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.18, 0.15, 0.15), Color(0.12, 0.10, 0.10), Color(0.34, 0.16, 0.12), 0.25, 0.8
	)
	var iron_mat: Material = ProceduralMaterials.forged_iron()
	var brass_mat: Material = ProceduralMaterials.brushed_brass()

	# === MOLTEN GRATE FORGE FLOOR & IRON CITADEL WALLS (34 x 18 m) ===
	add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(34.0, 1.0, 18.0), _floor_mat, "ForgeGrateFloor")
	add_solid_box(Vector3(0.0, 0.1, -8.4), Vector3(34.0, 1.4, 1.6), fortress_wall, "NorthFortressWall")
	add_invisible_boundary(Vector3(0.0, 1.8, -8.0), Vector3(34.0, 3.6, 0.4), "NorthForgeGuard")
	add_decor_box(Vector3(0.0, 0.92, -7.65), Vector3(34.2, 0.18, 0.4), iron_mat)
	add_invisible_boundary(Vector3(0.0, 1.2, 7.6), Vector3(34.0, 2.6, 0.5), "SouthForgeGuard")
	add_invisible_boundary(Vector3(-16.4, 1.2, 0.0), Vector3(0.5, 2.6, 18.0), "WestForgeGuard")
	add_invisible_boundary(Vector3(16.4, 1.2, 0.0), Vector3(0.5, 2.6, 18.0), "EastForgeGuard")

	# === LANDMARK 1: GERBANG RODA GIGI UTAMA (WEST) -> PUNCAK GRADIEN & HUTAN KEPUTUSAN ===
	var gate_n: Dictionary = ForgeProps.build_main_gear_gate(Vector3(-15.2, 0.0, -2.4), 0.0)
	add_child(gate_n["root"] as Node3D)
	_gate_gears.append(gate_n["gear_a"] as Node3D)
	_gate_gears.append(gate_n["gear_b"] as Node3D)
	add_interactable(
		Vector3(-13.4, 0.0, -2.4),
		"back-puncak",
		"3-Tier Descent: Jalur Abu Besi",
		"zone",
		"jalur_abu_besi",
		{},
		"from_benteng",
		2.0,
		gate_n["root"] as Node3D,
		Vector3(-14.5, 3.0, -2.4)
	)

	# === CHAPTER 5 NPC: WARDEN KAELEN (defected ally!) ===
	var kaelen_npc: NpcBillboard = NpcBillboard.new()
	kaelen_npc.name = "NpcKaelenWarden"
	kaelen_npc.position = Vector3(-9.6, 0.0, 0.2)
	kaelen_npc.sprite_sheet_path = "npc-kaelen-warden"
	kaelen_npc.set("npc_style", "kaelen")
	add_child(kaelen_npc)

	# === PIONEER NOTE #4: [BACKPROP CHRONICLE] (Hinton withheld until WANTED wall) ===
	var note4: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-8.2, 0.0, -4.6), Color(1.0, 0.62, 0.26), 1.8)
	add_child(note4)
	add_interactable(
		Vector3(-8.2, 0.0, -3.2),
		"pioneer-note-4",
		"Inspect Outer Conduit Note",
		"dialogue",
		"benteng-pioneer-note-4",
		{},
		"default",
		1.85,
		note4,
		Vector3(-8.2, 2.0, -4.6)
	)

	# === PIONEER NOTE #5: [ATTENTIVE CONSCIENCE] (Bengio withheld until WANTED wall) ===
	var note5: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(3.2, 0.0, -5.2), Color(0.86, 0.44, 1.0), 1.8)
	add_child(note5)
	add_interactable(
		Vector3(3.2, 0.0, -3.8),
		"pioneer-note-5",
		"Inspect Core Latch Note",
		"dialogue",
		"benteng-pioneer-note-5",
		{},
		"default",
		1.85,
		note5,
		Vector3(3.2, 2.0, -5.2)
	)

	# === CHAPTER 5 MID-BOSS: FALSE-POSITIVE PHANTOM ===
	var phantom_ef: Node3D = Node3D.new()
	phantom_ef.name = "FalsePositivePhantomEffigy"
	phantom_ef.position = Vector3(-3.2, 0.0, 2.6)
	add_child(phantom_ef)
	var ph_orb: Node3D = Node3D.new()
	ph_orb.position = Vector3(0.0, 2.0, 0.0)
	phantom_ef.add_child(ph_orb)
	EnemyActor3D.build_false_positive_phantom_visual(phantom_ef, ph_orb, 0.019)
	add_interactable(
		Vector3(-3.2, 0.0, 3.6),
		"boss-false-positive-phantom",
		"Confront False-Positive Phantom",
		"dialogue",
		"benteng-phantom-intro",
		{"kind": "not", "condition": {"kind": "flag", "key": "story.bab5.phantom-defeated"}},
		"default",
		2.05,
		phantom_ef,
		Vector3(-3.2, 2.8, 2.6)
	)

	# === CHAPTER 5 BOSS: FURNACE WARDEN ===
	var warden_ef: Node3D = Node3D.new()
	warden_ef.name = "FurnaceWardenEffigy"
	warden_ef.position = Vector3(8.2, 0.0, 2.4)
	add_child(warden_ef)
	var wd_orb: Node3D = Node3D.new()
	wd_orb.position = Vector3(0.0, 1.8, 0.0)
	warden_ef.add_child(wd_orb)
	EnemyActor3D.build_furnace_warden_visual(warden_ef, wd_orb, 0.018)
	add_interactable(
		Vector3(8.2, 0.0, 3.4),
		"boss-furnace-warden",
		"Confront Furnace Warden",
		"dialogue",
		"benteng-warden-intro",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "story.bab5.phantom-defeated"},
				{"kind": "not", "condition": {"kind": "flag", "key": "story.bab5.warden-defeated"}},
			],
		},
		"default",
		2.15,
		warden_ef,
		Vector3(8.2, 2.9, 2.4)
	)

	var gate_s: Dictionary = ForgeProps.build_main_gear_gate(Vector3(-15.2, 0.0, 3.8), 0.0)
	add_child(gate_s["root"] as Node3D)
	_gate_gears.append(gate_s["gear_a"] as Node3D)
	_gate_gears.append(gate_s["gear_b"] as Node3D)
	add_interactable(
		Vector3(-13.4, 0.0, 3.8),
		"back-hutan",
		"Iron Rail: Hutan Keputusan",
		"zone",
		"hutan_keputusan",
		{},
		"from_benteng",
		2.0,
		gate_s["root"] as Node3D,
		Vector3(-14.5, 3.0, 3.8)
	)

	# === LANDMARK 2: HIDDEN LAYERS BLAST FURNACES & SWEEPING PATROL SEARCHLIGHTS ===
	for fdata: Array in [[Vector3(-9.5, 0.0, -6.9), 0.0], [Vector3(7.6, 0.0, -6.9), 1.9]]:
		add_child(ForgeProps.build_blast_furnace_bay(fdata[0] as Vector3, float(fdata[1])))
		# Heavy black smoke & pressurized steam plumes from furnace chimneys: 150 x 2 = 300 PC / 60 Mobile Lite
		var smoke: GPUParticles3D = SteampunkProps.build_steam_vent_particles(Color(0.18, 0.14, 0.14, 0.36), 150)
		smoke.position = (fdata[0] as Vector3) + Vector3(0.0, 8.2, -0.2)
		add_child(smoke)

	for slpos: Vector3 in [Vector3(-5.2, 4.6, -7.2), Vector3(5.2, 4.6, -7.2)]:
		var sl: Dictionary = ForgeProps.build_patrol_searchlight(slpos)
		add_child(sl["root"] as Node3D)
		_searchlights.append(sl["head"] as Node3D)

	# === LANDMARK 3: AUTHORITY "WANTED: DEAD OR ALIVE" 5-ML-PIONEER POSTER WALL ===
	var wanted_wall: Node3D = ForgeProps.build_wanted_poster_wall(Vector3(-0.8, 0.0, -7.35))
	add_child(wanted_wall)
	add_interactable(
		Vector3(-0.8, 0.0, -5.6),
		"wanted-ml-wall",
		"Wanted Wall: 5 ML Pioneers",
		"dialogue",
		"benteng-wanted-wall",
		{},
		"default",
		2.2,
		wanted_wall,
		Vector3(-0.8, 2.7, -7.1)
	)

	# === LANDMARK 4: INTERACTIVE REVERSE-ORDER BACKPROPAGATION PUZZLE (LAYER 3 -> 2 -> 1) ===
	for ldef_var: Variant in LAYER_NODES:
		var ldef: Dictionary = ldef_var as Dictionary
		var lkey: String = str(ldef["key"])
		var lnum: int = int(ldef["layer"])
		var lreq: String = str(ldef["req"])
		var lname: String = str(ldef["name"])
		var lpos: Vector3 = ldef["pos"] as Vector3
		var llesson: String = str(ldef["lesson"])
		var npack: Dictionary = ForgeProps.build_backprop_layer_node(lpos, lnum, lkey.replace(".", "_"))
		var nroot: Node3D = npack["root"] as Node3D
		add_child(nroot)
		var prop: InteractableProp = add_interactable(
			lpos + Vector3(0.0, 0.0, 1.15 if lpos.z < 0.0 else -1.15),
			lkey,
			"Propagate " + lname,
			"custom",
			lkey,
			{},
			"default",
			1.95,
			nroot,
			lpos + Vector3(0.0, 2.4, 0.0)
		)
		prop.triggered.connect(func(_p: InteractableProp) -> void:
			_on_layer_node_activated(lkey, lreq, lname, llesson)
		)
		npack["prop"] = prop
		_nodes[lkey] = npack

	# === LANDMARK 5: ARENA INTI TUNGKU (FURNACE CORE) & EAST SEA RIFT -> PUSAT FRONTAL ===
	var core_dais: MeshInstance3D = MeshInstance3D.new()
	var cq: QuadMesh = QuadMesh.new()
	cq.size = Vector2(5.4, 5.0)
	core_dais.mesh = cq
	core_dais.position = Vector3(10.6, 0.02, 0.4)
	core_dais.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	core_dais.material_override = ProceduralMaterials.energy_crystal_tile(
		Color(0.18, 0.12, 0.12), Color(1.0, 0.42, 0.18), 0.9
	)
	add_child(core_dais)

	_core_ring = MeshInstance3D.new()
	var crq: QuadMesh = QuadMesh.new()
	crq.size = Vector2(3.4, 3.4)
	_core_ring.mesh = crq
	_core_ring.position = Vector3(10.6, 0.05, 0.4)
	_core_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_core_ring.material_override = ProceduralMaterials.circuit_ring(Color(0.247, 0.90, 0.78), -0.95, 2.2)
	add_child(_core_ring)

	var core_pillar: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(10.6, 0.0, -2.0), Color(1.0, 0.44, 0.20), 2.8)
	add_child(core_pillar)
	add_interactable(
		Vector3(10.6, 0.0, 0.4),
		"furnace-core-arena",
		"Stabilize Furnace Core",
		"dialogue",
		"benteng-furnace-core",
		{"kind": "flag", "key": "puzzle.benteng.backprop_complete"},
		"default",
		2.15,
		core_pillar,
		Vector3(10.6, 2.8, -1.6)
	)

	# East Sea Rift Portal -> Pusat Frontal (Finale)
	var east_gate: Dictionary = ForgeProps.build_main_gear_gate(Vector3(15.2, 0.0, 0.4), 180.0)
	add_child(east_gate["root"] as Node3D)
	_gate_gears.append(east_gate["gear_a"] as Node3D)
	_gate_gears.append(east_gate["gear_b"] as Node3D)
	_pusat_glow = add_decor_box(
		Vector3(15.0, 1.9, 0.4),
		Vector3(0.18, 3.4, 2.6),
		ProceduralMaterials.glowing_glass(Color(0.92, 0.30, 1.0), 2.8, 0.84)
	)
	add_interactable(
		Vector3(13.5, 0.0, 0.4),
		"to-pusat",
		"3-Tier Approach: Jalur Celah Frontal",
		"zone",
		"jalur_celah_frontal",
		{"kind": "flag", "key": "story.bab5.complete"},
		"from_benteng",
		2.0,
		east_gate["root"] as Node3D,
		Vector3(14.5, 3.0, 0.4)
	)

	# === FURNACE VOLUMETRIC HEAT SHAFTS ===
	var heat_col: Color = Color(1.0, 0.42, 0.20)
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(-9.0, 3.2, -3.4), 2.4, 8.2, Vector3(18.0, 0.0, -20.0), heat_col, 0.30))
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(7.4, 3.2, -3.4), 2.4, 8.2, Vector3(18.0, 0.0, -20.0), heat_col, 0.30))

	# === DUAL-TIER FORGE PARTICLES (PC Ultra -> Mobile Lite 0.20x) ===
	# 1. Rising Furnace Embers & Sparks (thermal updraft!): 1000 PC Ultra / 200 Mobile Lite
	var embers: GPUParticles3D = ForgeProps.build_rising_embers_particles(Vector3(15.5, 0.8, 7.2), 1000)
	embers.position = Vector3(0.0, 0.35, 0.0)
	add_child(embers)

	# 2. Falling Dark Ash Flakes drifting lazily through smoke: 450 PC Ultra / 90 Mobile Lite
	var ash: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(16.0, 2.2, 8.0),
		Color(0.26, 0.22, 0.22, 0.65),
		450,
		Vector3(0.25, -0.52, -0.15),
		0.12,
		0.38,
		Vector2(0.11, 0.09),
		6.4,
		false
	)
	ash.position = Vector3(0.0, 5.8, 0.0)
	add_child(ash)

	add_decor_box(Vector3(0.0, 0.05, 7.4), Vector3(32.0, 0.14, 0.25), brass_mat)

	if GameState:
		GameState.state_changed.connect(_sync_forge_state)
	_sync_forge_state()


func _on_layer_node_activated(flag_key: String, req_key: String, node_name: String, lesson_msg: String) -> void:
	if not GameState:
		return
	if bool(GameState.get_flag(flag_key, false)):
		GameState.emit_notice("%s already propagated its gradient." % node_name)
		return
	if not req_key.is_empty() and not bool(GameState.get_flag(req_key, false)):
		GameState.emit_notice("No downstream error yet! Backpropagation runs backward: activate Layer 3 -> Layer 2 -> Layer 1.")
		return

	GameState.set_flag(flag_key, true)
	var npack: Dictionary = _nodes.get(flag_key, {}) as Dictionary
	var rotor: Node3D = npack.get("rotor", null) as Node3D
	if rotor != null and DisplayServer.get_name() != "headless":
		var tw: Tween = create_tween()
		tw.tween_property(rotor, "rotation_degrees:y", rotor.rotation_degrees.y + 360.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	GameState.emit_notice(lesson_msg)
	_check_backprop_complete()


func _check_backprop_complete() -> void:
	if not GameState:
		return
	if get_active_layer_count() >= LAYER_NODES.size() and not bool(GameState.get_flag("puzzle.benteng.backprop_complete", false)):
		GameState.set_flag("puzzle.benteng.backprop_complete", true)
		GameState.unlock_codex("backpropagation")
		if not bool(GameState.get_flag("puzzle.benteng.rewarded", false)):
			GameState.set_flag("puzzle.benteng.rewarded", true)
			GameState.add_scrap(40)
			GameState.player["insight"] = int(GameState.player.get("insight", 0)) + 1
			GameState.state_changed.emit()
		GameState.emit_notice("Backpropagation complete (3 -> 2 -> 1)! +40 Scrap, +1 Insight. Stabilize the Furnace Core.")


func get_active_layer_count() -> int:
	if not GameState:
		return 0
	var c: int = 0
	for ldef_var: Variant in LAYER_NODES:
		if bool(GameState.get_flag(str((ldef_var as Dictionary)["key"]), false)):
			c += 1
	return c


func _sync_forge_state() -> void:
	var active_count: int = get_active_layer_count()
	if _floor_mat != null:
		_floor_mat.set_shader_parameter("backprop_progress", float(active_count) / float(maxi(1, LAYER_NODES.size())))

	for ldef_var: Variant in LAYER_NODES:
		var ldef: Dictionary = ldef_var as Dictionary
		var lkey: String = str(ldef["key"])
		var lname: String = str(ldef["name"])
		var done: bool = bool(GameState.get_flag(lkey, false)) if GameState else false
		var npack: Dictionary = _nodes.get(lkey, {}) as Dictionary
		if npack.is_empty():
			continue
		var cmat: StandardMaterial3D = npack.get("core_mat", null) as StandardMaterial3D
		var light: OmniLight3D = npack.get("light", null) as OmniLight3D
		var prop: InteractableProp = npack.get("prop", null) as InteractableProp
		var col: Color = Color(0.247, 0.92, 0.80) if done else Color(1.0, 0.32, 0.16)
		if cmat != null:
			cmat.albedo_color = col
			cmat.emission = col
		if light != null:
			light.light_color = col
		if prop != null:
			prop.label = ("%s (Synced)" % lname) if done else ("Propagate " + lname)

	var bp_done: bool = bool(GameState.get_flag("puzzle.benteng.backprop_complete", false)) if GameState else false
	var bab5_done: bool = bool(GameState.get_flag("story.bab5.complete", false)) if GameState else false
	if _core_ring != null:
		_core_ring.visible = bp_done
	if _pusat_glow != null:
		_pusat_glow.visible = bab5_done


func _process(delta: float) -> void:
	_t += delta
	for i in _gate_gears.size():
		var g: Node3D = _gate_gears[i]
		if is_instance_valid(g):
			g.rotate_x(delta * (0.48 if i % 2 == 0 else -0.62))
	for i in _searchlights.size():
		var sl: Node3D = _searchlights[i]
		if is_instance_valid(sl):
			sl.rotation_degrees.y = sin(_t * 0.65 + float(i) * 2.1) * 38.0
	for lkey_var: Variant in _nodes.keys():
		var npack: Dictionary = _nodes[lkey_var] as Dictionary
		var rotor: Node3D = npack.get("rotor", null) as Node3D
		if rotor != null:
			rotor.rotate_y(delta * 1.15)
			rotor.position.y = 2.05 + sin(_t * 2.4 + float(str(lkey_var).length())) * 0.08
