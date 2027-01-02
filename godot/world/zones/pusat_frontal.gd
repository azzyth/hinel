class_name ZonePusatFrontal
extends ZoneBase

## Zone 8: Pusat Frontal (Finale — Cosmic Singularity Vortex).
## Climactic arena beneath the real-time animated spiral sky shader (`cosmic_vortex_sky.gdshader`):
## Memory Fragment Causeway, nested rotating Singularity Core rings, orbital crystal shards MultiMesh,
## intermittent dimensional lightning arcs between monoliths, Magenta Void Pull vs Pure Teal Counter-Sparks,
## and the 3-Resonator Grand Synthesis Finale (Generalization vs Memorization & Origin of Burnout).

const RESONATOR_DEFS: Array = [
	{
		"key": "puzzle.pusat.synth_data",
		"name": "Memory I: Clean Splits",
		"pos": Vector3(-5.8, 0.0, -3.2),
		"lesson": "Synthesis I: honest train/validation splits and clean data anchor truth.",
		"dialogue_id": "pusat-resonator-data",
	},
	{
		"key": "puzzle.pusat.synth_model",
		"name": "Memory II: Generalization",
		"pos": Vector3(0.0, 0.0, 4.4),
		"lesson": "Synthesis II: pruning, momentum, and L2 regularization defeat brittle memorization.",
		"dialogue_id": "pusat-resonator-model",
	},
	{
		"key": "puzzle.pusat.synth_ethics",
		"name": "Memory III: Open Gradients",
		"pos": Vector3(5.8, 0.0, -3.2),
		"lesson": "Synthesis III: audited gradients and curiosity break the burnout spiral.",
		"dialogue_id": "pusat-resonator-ethics",
	},
]

var _outer_ring: Node3D = null
var _inner_ring: Node3D = null
var _core_mat: StandardMaterial3D = null
var _core_light: OmniLight3D = null
var _orbital_shards: Node3D = null
var _lightning_arcs: Array[Node3D] = []
var _lightning_flash: OmniLight3D = null
var _resonators: Dictionary = {}
var _arena_ring: MeshInstance3D = null
var _negafront_effigy: Node3D = null
var _t: float = 0.0
var _flash_timer: float = 2.4


func _ready() -> void:
	zone_id = "pusat_frontal"
	zone_title = "Pusat Frontal"
	zone_subtitle = "Cosmic Singularity Vortex · Origin of Burnout"
	camera_bounds_xz = Rect2(-9.8, -5.2, 19.6, 9.6)
	spawn_points = {
		"default": Vector3(-11.2, 0.0, 0.4),
		"from_puncak": Vector3(-11.0, 0.0, -2.6),
		"from_benteng": Vector3(-11.0, 0.0, 3.2),
	}

	setup_steampunk_environment(
		Color(0.035, 0.012, 0.071),
		Color(0.42, 0.18, 0.56),
		0.68,
		Color(0.20, 0.06, 0.32),
		0.024,
		Color(0.918, 0.298, 1.0),
		1.05,
		Vector3(-52.0, -16.0, 0.0)
	)

	var causeway_mat: Material = ProceduralMaterials.energy_crystal_tile(
		Color(0.09, 0.06, 0.15), Color(0.247, 0.88, 0.76), 0.85
	)
	var obsidian_mat: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.10, 0.06, 0.16), Color(0.06, 0.03, 0.10), Color(0.65, 0.24, 0.90), 0.30, 0.95
	)
	var teal_trim: Material = ProceduralMaterials.glowing_glass(Color(0.247, 0.92, 0.80), 2.8, 1.0)
	var magenta_trim: Material = ProceduralMaterials.glowing_glass(Color(0.92, 0.30, 1.0), 3.0, 1.0)

	# === JALAN SETAPAK FRAGMEN INGATAN (CAUSEWAY) & FINAL VORTEX ARENA ===
	# West Memory Causeway platform + Main Octagonal Singularity Arena (28 x 16 m)
	add_solid_box(Vector3(-9.5, -0.5, 0.4), Vector3(7.6, 1.0, 9.2), causeway_mat, "MemoryCauseway")
	add_solid_box(Vector3(1.6, -0.5, 0.0), Vector3(18.6, 1.0, 15.2), causeway_mat, "FinalVortexArena")
	add_decor_box(Vector3(1.6, -0.85, 0.0), Vector3(17.8, 0.5, 14.4), obsidian_mat)

	# Glowing dual-conflict rim trims (pure HINEL-0 teal inner path vs magenta abyss outer rim)
	add_decor_box(Vector3(1.6, 0.04, -7.5), Vector3(18.6, 0.08, 0.24), magenta_trim)
	add_decor_box(Vector3(1.6, 0.04, 7.5), Vector3(18.6, 0.08, 0.24), teal_trim)
	add_decor_box(Vector3(10.8, 0.04, 0.0), Vector3(0.24, 0.08, 15.2), magenta_trim)

	# Invisible perimeter void guard rails (sealed around both FinalVortexArena and narrower MemoryCauseway)
	add_invisible_boundary(Vector3(1.6, 1.5, -7.75), Vector3(19.2, 3.2, 0.5), "GuardN")
	add_invisible_boundary(Vector3(1.6, 1.5, 7.75), Vector3(19.2, 3.2, 0.5), "GuardS")
	add_invisible_boundary(Vector3(-13.45, 1.5, 0.4), Vector3(0.5, 3.2, 9.8), "GuardW")
	add_invisible_boundary(Vector3(11.05, 1.5, 0.0), Vector3(0.5, 3.2, 16.0), "GuardE")
	add_invisible_boundary(Vector3(-10.55, 1.5, -4.35), Vector3(6.2, 3.2, 0.5), "CausewayGuardN")
	add_invisible_boundary(Vector3(-10.55, 1.5, 5.15), Vector3(6.2, 3.2, 0.5), "CausewayGuardS")
	add_invisible_boundary(Vector3(-7.85, 1.5, -6.05), Vector3(0.5, 3.2, 3.8), "ArenaStepW_N")
	add_invisible_boundary(Vector3(-7.85, 1.5, 6.45), Vector3(0.5, 3.2, 3.0), "ArenaStepW_S")

	# === RETURN RIFTS -> JALUR CELAH FRONTAL (3-TIER APPROACH) ===
	var puncak_pillar: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-12.6, 0.0, -2.6), Color(0.96, 0.78, 0.54), 2.5)
	add_child(puncak_pillar)
	add_interactable(
		Vector3(-11.4, 0.0, -2.6),
		"back-puncak",
		"Jalur Celah Frontal (Upper)",
		"zone",
		"jalur_celah_frontal",
		{},
		"from_pusat",
		1.95,
		puncak_pillar,
		Vector3(-12.4, 2.7, -2.6)
	)

	var benteng_pillar: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-12.6, 0.0, 3.2), Color(1.0, 0.42, 0.20), 2.5)
	add_child(benteng_pillar)
	add_interactable(
		Vector3(-11.4, 0.0, 3.2),
		"back-benteng",
		"Jalur Celah Frontal (Lower)",
		"zone",
		"jalur_celah_frontal",
		{},
		"from_pusat",
		1.95,
		benteng_pillar,
		Vector3(-12.4, 2.7, 3.2)
	)

	# === LANDMARK 1: CINCIN SINGULARITAS & FINAL VORTEX CORE ===
	var core_pack: Dictionary = SingularityProps.build_singularity_core_monument(Vector3(6.8, 0.0, 0.0))
	var core_root: Node3D = core_pack["root"] as Node3D
	_outer_ring = core_pack["outer_ring"] as Node3D
	_inner_ring = core_pack["inner_ring"] as Node3D
	_core_mat = core_pack["core_mat"] as StandardMaterial3D
	_core_light = core_pack["core_light"] as OmniLight3D
	add_child(core_root)
	add_invisible_boundary(Vector3(6.8, 1.4, 0.0), Vector3(4.2, 2.8, 4.2), "SingularityCoreCol")

	_arena_ring = MeshInstance3D.new()
	var arq: QuadMesh = QuadMesh.new()
	arq.size = Vector2(5.4, 5.4)
	_arena_ring.mesh = arq
	_arena_ring.position = Vector3(6.8, 0.05, 0.0)
	_arena_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_arena_ring.material_override = ProceduralMaterials.circuit_ring(Color(0.247, 0.94, 0.80), -1.0, 2.4)
	add_child(_arena_ring)

	# === FINALE BOSS EFFIGY: THE GREAT FRONTAL (mc-negafront) ===
	_negafront_effigy = Node3D.new()
	_negafront_effigy.name = "McNegafrontEffigy"
	_negafront_effigy.position = Vector3(2.8, 0.0, -0.4)
	_negafront_effigy.rotation_degrees = Vector3(0.0, -86.0, 0.0)
	add_child(_negafront_effigy)
	var nf_orb: Node3D = Node3D.new()
	nf_orb.position = Vector3(0.0, 2.1, 0.0)
	_negafront_effigy.add_child(nf_orb)
	EnemyActor3D.build_mc_negafront_visual(_negafront_effigy, nf_orb, 0.024)

	add_interactable(
		Vector3(2.6, 0.0, 0.2),
		"boss-mc-negafront",
		"Face The Great Frontal",
		"dialogue",
		"pusat-negafront-intro",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "puzzle.pusat.synthesis_ready"},
				{"kind": "not", "condition": {"kind": "flag", "key": "story.finale.boss-defeated"}},
			],
		},
		"default",
		2.4,
		_negafront_effigy,
		Vector3(2.8, 3.6, -0.4)
	)

	add_interactable(
		Vector3(3.8, 0.0, 0.0),
		"final-vortex-core",
		"Listen to Harmonized Core",
		"dialogue",
		"pusat-final-vortex",
		{"kind": "flag", "key": "story.finale.boss-defeated"},
		"default",
		2.3,
		core_root,
		Vector3(6.8, 4.6, 0.0)
	)

	# === LANDMARK 2: 3 GRAND SYNTHESIS MEMORY RESONATORS ===
	for rdef_var: Variant in RESONATOR_DEFS:
		var rdef: Dictionary = rdef_var as Dictionary
		var rkey: String = str(rdef["key"])
		var rname: String = str(rdef["name"])
		var rpos: Vector3 = rdef["pos"] as Vector3
		var rlesson: String = str(rdef["lesson"])
		var rdlg: String = str(rdef.get("dialogue_id", ""))
		var rpack: Dictionary = SingularityProps.build_synthesis_resonator(rpos, rkey.replace(".", "_"))
		var rroot: Node3D = rpack["root"] as Node3D
		add_child(rroot)
		var prop: InteractableProp = add_interactable(
			rpos + Vector3(0.0, 0.0, 1.15 if rpos.z < 0.0 else -1.15),
			rkey,
			"Awaken " + rname,
			"custom",
			rkey,
			{},
			"default",
			1.95,
			rroot,
			rpos + Vector3(0.0, 2.4, 0.0)
		)
		prop.triggered.connect(func(_p: InteractableProp) -> void:
			_on_resonator_activated(rkey, rname, rlesson, rdlg)
		)
		rpack["prop"] = prop
		_resonators[rkey] = rpack

	# === LANDMARK 3: 4 PERIMETER MONOLITHS & INTERMITTENT DIMENSIONAL LIGHTNING ARCS ===
	var mono_pts: Array[Vector3] = [
		Vector3(-6.8, 0.0, -6.8),
		Vector3(9.8, 0.0, -6.8),
		Vector3(9.8, 0.0, 6.8),
		Vector3(-6.8, 0.0, 6.8),
	]
	for mp: Vector3 in mono_pts:
		add_child(BiomeVfx.build_kaanul_crystal_pillar(mp, Color(0.92, 0.30, 1.0), 3.6))

	var arc_pairs: Array = [
		[mono_pts[0] + Vector3(0.0, 3.3, 0.0), mono_pts[1] + Vector3(0.0, 3.3, 0.0), 101],
		[mono_pts[1] + Vector3(0.0, 3.3, 0.0), Vector3(6.8, 4.2, 0.0), 202],
		[mono_pts[2] + Vector3(0.0, 3.3, 0.0), Vector3(6.8, 4.2, 0.0), 303],
	]
	for ap: Array in arc_pairs:
		var arc: Node3D = SingularityProps.build_lightning_arc(ap[0] as Vector3, ap[1] as Vector3, Color(0.94, 0.45, 1.0), int(ap[2]))
		arc.visible = false
		add_child(arc)
		_lightning_arcs.append(arc)

	_lightning_flash = OmniLight3D.new()
	_lightning_flash.position = Vector3(2.0, 6.5, -2.0)
	_lightning_flash.light_color = Color(0.95, 0.50, 1.0)
	_lightning_flash.light_energy = 0.0
	_lightning_flash.omni_range = 30.0
	add_child(_lightning_flash)

	# === ORBITAL CRYSTAL SHARDS MULTIMESH & VOLUMETRIC SINGULARITY BEAMS ===
	_orbital_shards = Node3D.new()
	_orbital_shards.name = "OrbitalShardRing"
	_orbital_shards.position = Vector3(2.0, 1.0, 0.0)
	add_child(_orbital_shards)
	var shards_mmi: MultiMeshInstance3D = SingularityProps.build_orbital_crystal_shards(160, 12.0, 22.0, 999)
	_orbital_shards.add_child(shards_mmi)
	tag_clutter_lod(shards_mmi)

	# Singularity magenta eye beams & HINEL-0 teal counter-beams
	for mb: Array in [
		[Vector3(6.8, 5.2, 0.0), 3.2, 11.5, Vector3(8.0, 0.0, -14.0), Color(0.92, 0.30, 1.0), 0.38],
		[Vector3(0.5, 4.8, -3.5), 2.2, 10.0, Vector3(6.0, 0.0, -12.0), Color(0.76, 0.24, 0.96), 0.30],
		[Vector3(-7.5, 3.8, 0.4), 2.0, 8.2, Vector3(4.0, 0.0, 8.0), Color(0.247, 0.92, 0.80), 0.28],
	]:
		add_child(BiomeVfx.build_god_ray_shaft(mb[0] as Vector3, float(mb[1]), float(mb[2]), mb[3] as Vector3, mb[4] as Color, float(mb[5])))

	# === DUAL-TIER COSMIC PARTICLES (PC Ultra -> Mobile Lite 0.20x) ===
	# 1. Orbital Crystal Shard Dust: 180 PC Ultra / 36 Mobile Lite
	var shard_dust: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(14.5, 3.8, 9.5),
		Color(0.84, 0.56, 1.0, 0.62),
		180,
		Vector3(-0.35, 0.14, -0.25),
		0.25,
		0.75,
		Vector2(0.11, 0.11),
		6.0
	)
	shard_dust.position = Vector3(1.5, 2.8, 0.0)
	add_child(shard_dust)

	# 2. Magenta Void Pull Ribbons drawn inward toward Singularity Core: 110 PC Ultra / 22 Mobile Lite
	var void_pull: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(13.0, 3.2, 8.5),
		Color(0.92, 0.30, 1.0, 0.68),
		110,
		Vector3(1.85, 0.45, 0.0),
		0.45,
		1.35,
		Vector2(0.16, 0.06),
		3.6
	)
	void_pull.position = Vector3(-1.5, 2.6, 0.0)
	add_child(void_pull)

	# 3. Pure HINEL-0 Teal Counter-Sparks radiating from the causeway: 80 PC Ultra / 16 Mobile Lite
	var teal_counter: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(11.0, 2.2, 7.0),
		Color(0.247, 0.94, 0.80, 0.72),
		80,
		Vector3(-0.65, 0.25, 0.0),
		0.22,
		0.65,
		Vector2(0.08, 0.08),
		4.8
	)
	teal_counter.position = Vector3(1.0, 1.8, 0.0)
	add_child(teal_counter)

	if GameState:
		GameState.state_changed.connect(_sync_singularity_state)
	_sync_singularity_state()


func _on_resonator_activated(flag_key: String, res_name: String, lesson_msg: String, dialogue_id: String = "") -> void:
	if not GameState:
		return
	if bool(GameState.get_flag(flag_key, false)):
		GameState.emit_notice("%s is already resonating in harmony." % res_name)
		return

	GameState.set_flag(flag_key, true)
	var rpack: Dictionary = _resonators.get(flag_key, {}) as Dictionary
	var pivot: Node3D = rpack.get("pivot", null) as Node3D
	if pivot != null and DisplayServer.get_name() != "headless":
		var tw: Tween = create_tween()
		tw.tween_property(pivot, "rotation_degrees:y", pivot.rotation_degrees.y + 360.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	GameState.emit_notice(lesson_msg)
	_check_synthesis_complete()
	if not dialogue_id.is_empty():
		var dr: Node = get_node_or_null("/root/DialogueRunner")
		if dr != null and dr.has_method("start"):
			dr.call("start", dialogue_id)


func _check_synthesis_complete() -> void:
	if not GameState:
		return
	if get_awakened_resonator_count() >= RESONATOR_DEFS.size() and not bool(GameState.get_flag("puzzle.pusat.synthesis_ready", false)):
		GameState.set_flag("puzzle.pusat.synthesis_ready", true)
		GameState.unlock_codex("grand-synthesis")
		if not bool(GameState.get_flag("puzzle.pusat.rewarded", false)):
			GameState.set_flag("puzzle.pusat.rewarded", true)
			GameState.add_scrap(50)
			GameState.player["insight"] = int(GameState.player.get("insight", 0)) + 2
			GameState.state_changed.emit()
		GameState.emit_notice("Grand Synthesis aligned (+50 Scrap, +2 Insight)! Approach the Singularity Core.")


func get_awakened_resonator_count() -> int:
	if not GameState:
		return 0
	var c: int = 0
	for rdef_var: Variant in RESONATOR_DEFS:
		if bool(GameState.get_flag(str((rdef_var as Dictionary)["key"]), false)):
			c += 1
	return c


func _sync_singularity_state() -> void:
	for rdef_var: Variant in RESONATOR_DEFS:
		var rdef: Dictionary = rdef_var as Dictionary
		var rkey: String = str(rdef["key"])
		var rname: String = str(rdef["name"])
		var awake: bool = bool(GameState.get_flag(rkey, false)) if GameState else false
		var rpack: Dictionary = _resonators.get(rkey, {}) as Dictionary
		if rpack.is_empty():
			continue
		var cmat: StandardMaterial3D = rpack.get("cmat", null) as StandardMaterial3D
		var light: OmniLight3D = rpack.get("light", null) as OmniLight3D
		var prop: InteractableProp = rpack.get("prop", null) as InteractableProp
		var col: Color = Color(0.247, 0.94, 0.80) if awake else Color(0.92, 0.30, 1.0)
		if cmat != null:
			cmat.albedo_color = col
			cmat.emission = col
		if light != null:
			light.light_color = col
		if prop != null:
			prop.label = ("%s (Aligned)" % rname) if awake else ("Awaken " + rname)

	var ready: bool = bool(GameState.get_flag("puzzle.pusat.synthesis_ready", false)) if GameState else false
	var boss_done: bool = bool(GameState.get_flag("story.finale.boss-defeated", false)) if GameState else false
	var fin: bool = bool(GameState.get_flag("story.finale.complete", false)) if GameState else false
	if _arena_ring != null:
		_arena_ring.visible = ready
	if _negafront_effigy != null:
		_negafront_effigy.visible = ready and not boss_done
	var core_col: Color = Color(0.247, 0.94, 0.80) if fin else (Color(0.55, 0.86, 0.96) if ready else Color(0.92, 0.30, 1.0))
	if _core_mat != null:
		_core_mat.albedo_color = core_col
		_core_mat.emission = core_col
	if _core_light != null:
		_core_light.light_color = core_col


func _process(delta: float) -> void:
	_t += delta
	if _outer_ring != null:
		_outer_ring.rotate_y(delta * 0.42)
		_outer_ring.rotate_z(delta * 0.18)
	if _inner_ring != null:
		_inner_ring.rotate_x(delta * -0.78)
		_inner_ring.rotate_y(delta * 0.55)
	if _orbital_shards != null:
		_orbital_shards.rotate_y(delta * 0.12)
	if _negafront_effigy != null and _negafront_effigy.visible:
		_negafront_effigy.position.y = sin(_t * 1.65) * 0.12
	for rkey_var: Variant in _resonators.keys():
		var rpack: Dictionary = _resonators[rkey_var] as Dictionary
		var pivot: Node3D = rpack.get("pivot", null) as Node3D
		if pivot != null:
			pivot.rotate_y(delta * 0.95)
			pivot.position.y = 1.95 + sin(_t * 2.0 + float(str(rkey_var).length())) * 0.10

	# Intermittent dimensional lightning flashes between perimeter monoliths (respects reduce_flash!)
	var gs: Node = get_node_or_null("/root/GameState")
	var reduce_flash: bool = gs != null and bool(gs.get("reduce_flash"))
	if reduce_flash:
		for arc: Node3D in _lightning_arcs:
			arc.visible = false
		if _lightning_flash != null:
			_lightning_flash.light_energy = 0.0
		return

	_flash_timer -= delta
	if _flash_timer <= 0.0:
		var pick: int = int(floorf(_t * 7.0)) % maxi(1, _lightning_arcs.size())
		for i in _lightning_arcs.size():
			_lightning_arcs[i].visible = (i == pick)
		if _lightning_flash != null:
			_lightning_flash.light_energy = 4.6
		_flash_timer = 2.6 + fmod(absf(sin(_t * 1.9)), 1.0) * 2.4
	elif _lightning_flash != null and _lightning_flash.light_energy > 0.0:
		_lightning_flash.light_energy = maxf(0.0, _lightning_flash.light_energy - delta * 18.0)
		if _lightning_flash.light_energy <= 0.3:
			for arc: Node3D in _lightning_arcs:
				arc.visible = false
