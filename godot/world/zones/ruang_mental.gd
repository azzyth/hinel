class_name ZoneRuangMental
extends ZoneBase

## Zone 3: Ruang Mental (Mind Realm) — Overhauled Surreal Deep-Purple Inverted Void.
## Void-chalk equation floor shader, beveled iron platform undersides, interlocking hanging copper chains,
## floating chalk-equation monoliths, multi-part cel-shaded Syntax/Shifter/Hound altar effigies with
## micro vertex boil and 10 FPS stepped motion matching combat bosses, and drifting violet/teal GPUParticles3D.

const EFFIGY_STEP_FPS: float = 10.0

var _shifter_bridge: Node3D = null
var _shifter_bridge_col: StaticBody3D = null
var _shifter_gate_blocker: StaticBody3D = null
var _syntax_statue: Node3D = null
var _shifter_statue: Node3D = null
var _hound_effigy: Node3D = null
var _t: float = 0.0
var _step_accum: float = 0.0


func _ready() -> void:
	zone_id = "ruang_mental"
	zone_title = "Mind Realm"
	zone_subtitle = "Ruang Mental · Manifestations of Abstract Burnout"
	camera_bounds_xz = Rect2(-8.2, -7.2, 16.4, 12.6)
	spawn_points = {
		"default": Vector3(0.0, 0.0, 5.8),
		"from_district": Vector3(0.0, 0.0, 5.8),
		"from_hutan": Vector3(-6.8, 0.0, 5.4),
	}

	setup_steampunk_environment(
		Color(0.055, 0.022, 0.105),
		Color(0.36, 0.22, 0.52),
		0.72,
		Color(0.11, 0.04, 0.20),
		0.020,
		Color(0.72, 0.52, 0.98),
		0.95,
		Vector3(-42.0, -24.0, 0.0)
	)

	var floor_mat: Material = ProceduralMaterials.void_chalk_floor()
	var iron_mat: Material = ProceduralMaterials.forged_iron()
	var brass_mat: Material = ProceduralMaterials.brushed_brass()
	var copper_mat: Material = ProceduralMaterials.oxidized_copper()
	var trim_teal: Material = ProceduralMaterials.glowing_glass(Color(0.25, 0.88, 0.76), 2.4, 1.0)
	var trim_violet: Material = ProceduralMaterials.glowing_glass(Color(0.72, 0.26, 0.96), 2.6, 1.0)

	# Main floating void platform (18 x 16 m) with forged-iron beveled rim
	add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(18.0, 1.0, 16.0), floor_mat, "CentralPlatform")
	add_decor_box(Vector3(0.0, -0.85, 0.0), Vector3(17.2, 0.5, 15.2), iron_mat)
	add_decor_box(Vector3(0.0, 0.03, -7.9), Vector3(18.0, 0.08, 0.22), trim_violet)
	add_decor_box(Vector3(0.0, 0.03, 7.9), Vector3(18.0, 0.08, 0.22), trim_teal)
	add_decor_box(Vector3(-8.9, 0.03, 0.0), Vector3(0.22, 0.08, 16.0), trim_violet)

	# Invisible perimeter void guard rails (CentralPlatform + bridge + ShifterDais)
	add_invisible_boundary(Vector3(0.0, 1.5, -8.15), Vector3(18.6, 3.2, 0.4), "GuardN")
	add_invisible_boundary(Vector3(0.0, 1.5, 8.15), Vector3(18.6, 3.2, 0.4), "GuardS")
	add_invisible_boundary(Vector3(-9.15, 1.5, 0.0), Vector3(0.4, 3.2, 16.6), "GuardW")
	add_invisible_boundary(Vector3(9.15, 1.5, -6.65), Vector3(0.4, 3.2, 3.2), "GuardE_North")
	add_invisible_boundary(Vector3(9.15, 1.5, 3.15), Vector3(0.4, 3.2, 10.2), "GuardE_South")
	_shifter_gate_blocker = add_invisible_boundary(Vector3(9.15, 1.5, -3.5), Vector3(0.4, 3.2, 3.4), "ShifterGateBlocker")

	# East Shifter Void Dais + flag-gated holographic bridge
	add_solid_box(Vector3(14.6, -0.5, -3.5), Vector3(7.4, 1.0, 7.8), floor_mat, "ShifterDais")
	add_decor_box(Vector3(14.6, -0.85, -3.5), Vector3(6.8, 0.45, 7.2), iron_mat)
	add_decor_box(Vector3(14.6, 0.04, -3.5), Vector3(7.0, 0.06, 7.4), trim_violet)
	add_invisible_boundary(Vector3(14.6, 1.5, -7.55), Vector3(7.8, 3.2, 0.4), "ShifterGuardN")
	add_invisible_boundary(Vector3(14.6, 1.5, 0.55), Vector3(7.8, 3.2, 0.4), "ShifterGuardS")
	add_invisible_boundary(Vector3(18.45, 1.5, -3.5), Vector3(0.4, 3.2, 8.2), "ShifterGuardE")
	add_invisible_boundary(Vector3(10.75, 1.5, -6.35), Vector3(0.4, 3.2, 2.5), "ShifterGuardW_N")
	add_invisible_boundary(Vector3(10.75, 1.5, -0.65), Vector3(0.4, 3.2, 2.5), "ShifterGuardW_S")
	add_invisible_boundary(Vector3(10.0, 1.5, -5.15), Vector3(2.8, 3.2, 0.35), "BridgeGuardN")
	add_invisible_boundary(Vector3(10.0, 1.5, -1.85), Vector3(2.8, 3.2, 0.35), "BridgeGuardS")

	_shifter_bridge = Node3D.new()
	_shifter_bridge.name = "ShifterBridgeVisual"
	_shifter_bridge.position = Vector3(10.0, 0.0, -3.5)
	add_child(_shifter_bridge)
	add_decor_box(Vector3(0.0, -0.08, 0.0), Vector3(3.4, 0.16, 3.1), ProceduralMaterials.hologram_grid(Color(0.25, 0.90, 0.78, 0.9), 8.0), _shifter_bridge)
	add_decor_box(Vector3(0.0, 0.04, -1.52), Vector3(3.4, 0.14, 0.14), brass_mat, _shifter_bridge)
	add_decor_box(Vector3(0.0, 0.04, 1.52), Vector3(3.4, 0.14, 0.14), brass_mat, _shifter_bridge)
	_shifter_bridge_col = add_invisible_boundary(Vector3(10.0, -0.45, -3.5), Vector3(3.4, 0.9, 3.2), "ShifterBridgeCol")

	# Interlocking hanging copper chains drifting into the abyss
	for cpos: Vector3 in [Vector3(-8.4, 0.0, -7.2), Vector3(8.4, 0.0, -7.2), Vector3(-6.2, 0.0, -7.5), Vector3(6.2, 0.0, -7.5)]:
		_build_hanging_chain(cpos, copper_mat)

	# Floating Chalk-Equation Monoliths flanking the northern abyss
	for mdata: Array in [[Vector3(-5.8, 2.8, -8.8), Vector3(6.0, 22.0, -4.0)], [Vector3(5.8, 3.1, -8.8), Vector3(-5.0, -24.0, 5.0)]]:
		var mono: Node3D = SteampunkProps.build_chalkboard()
		mono.position = mdata[0]
		mono.rotation_degrees = mdata[1]
		mono.scale = Vector3(0.75, 0.75, 0.75)
		add_child(mono)

	# 1. Return Portal to Brass District (south edge — rotating teal circuit ring)
	var ret_ring: MeshInstance3D = MeshInstance3D.new()
	var rq: QuadMesh = QuadMesh.new()
	rq.size = Vector2(2.6, 2.6)
	ret_ring.mesh = rq
	ret_ring.position = Vector3(0.0, 0.04, 6.9)
	ret_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ret_ring.material_override = ProceduralMaterials.circuit_ring(Color(0.25, 0.90, 0.78), 0.9, 2.0)
	add_child(ret_ring)
	add_interactable(Vector3(0.0, 0.0, 6.9), "back-district", "Brass District", "zone", "distrik_kuningan", {}, "from_mental", 1.95, null, Vector3(0.0, 1.4, 6.9))

	# 2. Scrap Hound Drill Pedestal (west side — repeatable training fight!)
	var hound_pad: Node3D = _build_hound_pedestal(Vector3(-6.2, 0.0, 1.2), iron_mat, copper_mat, brass_mat)
	add_interactable(Vector3(-6.2, 0.0, 2.65), "enemy-hound", "Scrap Hound Drill", "battle", "scrap-hound", {}, "default", 1.95, hound_pad, Vector3(-6.2, 2.1, 1.2))

	# 3. Syntax Mid-Boss Altar (north-center — hidden once defeated)
	_syntax_statue = _build_boss_altar(Vector3(0.0, 0.0, -5.0), true, iron_mat, brass_mat)
	add_interactable(
		Vector3(0.0, 0.0, -3.4),
		"boss-syntax",
		"Confront Syntax",
		"dialogue",
		"syntax-intro",
		{"kind": "not", "condition": {"kind": "flag", "key": "story.bab1.syntax-defeated"}},
		"default",
		2.05,
		_syntax_statue,
		Vector3(0.0, 3.4, -5.0)
	)

	# 4. Shifter Chapter Boss Altar (east dais — unlocked after Syntax defeated)
	_shifter_statue = _build_boss_altar(Vector3(14.8, 0.0, -3.5), false, iron_mat, brass_mat)
	add_interactable(
		Vector3(13.0, 0.0, -3.5),
		"boss-shifter",
		"Confront Shifter",
		"dialogue",
		"shifter-intro",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "story.bab1.syntax-defeated"},
				{"kind": "not", "condition": {"kind": "flag", "key": "story.bab1.shifter-defeated"}},
			],
		},
		"default",
		2.05,
		_shifter_statue,
		Vector3(14.8, 3.5, -3.5)
	)

	# Surreal void accent lights + floating motes
	for ldata: Array in [
		[Vector3(-6.2, 2.6, 1.2), Color(0.25, 0.85, 0.72), 2.4, 11.0],
		[Vector3(0.0, 3.0, -4.6), Color(0.75, 0.25, 0.95), 3.0, 12.0],
		[Vector3(14.6, 3.0, -3.5), Color(0.28, 0.92, 0.82), 3.0, 12.0],
	]:
		var l: OmniLight3D = OmniLight3D.new()
		l.position = ldata[0]
		l.light_color = ldata[1]
		l.light_energy = float(ldata[2])
		l.omni_range = float(ldata[3])
		add_child(l)

	# === BIOME ATMOSPHERE: Surreal Violet Void & Kaanul Chalk Ruins ===
	# Kaanul carved energy-tile inlay under the Syntax arena
	var tile_inlay: MeshInstance3D = MeshInstance3D.new()
	var tq: QuadMesh = QuadMesh.new()
	tq.size = Vector2(7.0, 5.0)
	tile_inlay.mesh = tq
	tile_inlay.position = Vector3(0.0, 0.012, -3.6)
	tile_inlay.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	tile_inlay.material_override = ProceduralMaterials.energy_crystal_tile(Color(0.12, 0.10, 0.17), Color(0.247, 0.749, 0.624), 0.9)
	add_child(tile_inlay)

	# Floating Compute crystal pillars along the abyss edge
	for cdata: Array in [[Vector3(-7.6, 0.0, -6.4), 2.6], [Vector3(7.6, 0.0, -6.4), 2.8], [Vector3(-7.6, 0.0, 4.6), 2.2], [Vector3(7.6, 0.0, 4.6), 2.2]]:
		add_child(BiomeVfx.build_kaanul_crystal_pillar(cdata[0], Color(0.247, 0.88, 0.78), float(cdata[1])))

	# Vertical violet-magenta rift beams onto the Syntax & Shifter arenas
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(0.0, 4.0, -5.0), 2.4, 8.0, Vector3(0.0, 0.0, -6.0), Color(0.77, 0.30, 1.0), 0.36))
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(14.6, 4.0, -3.5), 2.2, 8.0, Vector3(0.0, 0.0, 8.0), Color(0.86, 0.36, 1.0), 0.30))

	# Floating faceted debris orbiting the abyss (MultiMesh, deterministic placement)
	var debris: MultiMeshInstance3D = BiomeVfx.build_floating_void_debris(42, 11.5, 19.0)
	add_child(debris)
	tag_clutter_lod(debris)

	# Secret Root Conduit to Hutan Keputusan (Chapter 3, unlocks after Chapter 2)
	var conduit_ring: MeshInstance3D = MeshInstance3D.new()
	var cq: QuadMesh = QuadMesh.new()
	cq.size = Vector2(2.2, 2.2)
	conduit_ring.mesh = cq
	conduit_ring.position = Vector3(-6.8, 0.04, 6.4)
	conduit_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	conduit_ring.material_override = ProceduralMaterials.circuit_ring(Color(0.31, 0.88, 0.61), 0.6, 1.4)
	add_child(conduit_ring)
	add_interactable(Vector3(-6.8, 0.0, 6.4), "to-hutan-secret", "Root Conduit: Hutan Keputusan", "zone", "hutan_keputusan", {"kind": "flag", "key": "story.bab2.complete"}, "from_mental", 1.7, null, Vector3(-6.8, 1.4, 6.4))

	# === BOB'S MEMORY ALTAR ("Aha!" return payoff with prune_depth() + ensemble_vote(3)) ===
	var mem_altar: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-4.4, 0.0, 5.4), Color(0.92, 0.64, 0.28), 2.0)
	add_child(mem_altar)
	add_interactable(
		Vector3(-4.4, 0.0, 6.2),
		"bob-memory-altar",
		"Sealed Watch Altar (Bob's Memory)",
		"dialogue",
		"mental-bob-memory",
		{},
		"default",
		1.85,
		mem_altar,
		Vector3(-4.4, 2.15, 5.4)
	)

	# === DUAL-TIER GPU PARTICLES ===
	# Drifting chalk glyphs rising from the abyss: 70 PC
	var glyphs: GPUParticles3D = BiomeVfx.build_ambient_particles(Vector3(10.0, 1.5, 8.0), Color(0.92, 0.88, 1.0, 0.55), 70, Vector3(0.0, 0.22, 0.0), 0.05, 0.18, Vector2(0.22, 0.22), 8.0, true, true)
	glyphs.position = Vector3(1.5, 0.6, -1.0)
	add_child(glyphs)
	# Counter-flowing violet fracture embers vs teal validation sparks: 120 PC
	var violet_sparks: GPUParticles3D = BiomeVfx.build_ambient_particles(Vector3(10.0, 2.6, 7.0), Color(0.80, 0.35, 1.0, 0.6), 65, Vector3(-0.35, 0.10, 0.25), 0.1, 0.3, Vector2(0.07, 0.07), 5.0)
	violet_sparks.position = Vector3(1.5, 2.4, -1.0)
	add_child(violet_sparks)
	var teal_sparks: GPUParticles3D = BiomeVfx.build_ambient_particles(Vector3(10.0, 2.6, 7.0), Color(0.25, 0.95, 0.80, 0.6), 55, Vector3(0.35, 0.10, -0.25), 0.1, 0.3, Vector2(0.07, 0.07), 5.0)
	teal_sparks.position = Vector3(1.5, 2.4, -1.0)
	add_child(teal_sparks)

	if GameState:
		GameState.state_changed.connect(_refresh_void_state)
	_refresh_void_state()


func _build_hanging_chain(base_pos: Vector3, mat: Material) -> void:
	var root: Node3D = Node3D.new()
	root.position = base_pos
	add_child(root)
	for i: int in 12:
		var link: MeshInstance3D = MeshInstance3D.new()
		var tm: TorusMesh = TorusMesh.new()
		tm.inner_radius = 0.08
		tm.outer_radius = 0.15
		link.mesh = tm
		link.position = Vector3(0.0, float(i) * 0.42 + 0.5, 0.0)
		link.rotation_degrees = Vector3(90.0, 90.0 if i % 2 == 0 else 0.0, 0.0)
		link.material_override = mat
		root.add_child(link)
	tag_clutter_lod(root)


func _build_hound_pedestal(pos: Vector3, iron: Material, _copper: Material, brass: Material) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = pos
	add_child(root)

	var pad: MeshInstance3D = MeshInstance3D.new()
	var pc: CylinderMesh = CylinderMesh.new()
	pc.top_radius = 1.25
	pc.bottom_radius = 1.45
	pc.height = 0.24
	pc.radial_segments = 8
	pad.mesh = pc
	pad.position = Vector3(0.0, 0.12, 0.0)
	pad.material_override = iron
	root.add_child(pad)
	add_decor_box(Vector3(0.0, 0.26, 0.0), Vector3(1.5, 0.06, 1.5), brass, root)

	# Stylized cel-shaded Scrap Hound effigy matching combat EnemyActor3D seamlessly!
	_hound_effigy = Node3D.new()
	_hound_effigy.name = "HoundEffigy"
	_hound_effigy.position = Vector3(0.0, 0.29, 0.0)
	_hound_effigy.rotation_degrees = Vector3(0.0, 32.0, 0.0)
	_hound_effigy.scale = Vector3(0.88, 0.88, 0.88)
	root.add_child(_hound_effigy)

	var l_legs: Node3D = Node3D.new()
	var r_legs: Node3D = Node3D.new()
	_hound_effigy.add_child(l_legs)
	_hound_effigy.add_child(r_legs)
	EnemyActor3D.build_scrap_hound_visual(_hound_effigy, l_legs, r_legs)
	return root


func _build_boss_altar(pos: Vector3, is_syntax: bool, iron: Material, _brass: Material) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = pos
	add_child(root)

	# Stepped octagonal altar base
	var base_c: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.6
	cyl.bottom_radius = 1.9
	cyl.height = 0.34
	cyl.radial_segments = 8
	base_c.mesh = cyl
	base_c.position = Vector3(0.0, 0.17, 0.0)
	base_c.material_override = iron
	root.add_child(base_c)

	var ring: MeshInstance3D = MeshInstance3D.new()
	var rq: QuadMesh = QuadMesh.new()
	rq.size = Vector2(3.1, 3.1)
	ring.mesh = rq
	ring.position = Vector3(0.0, 0.36, 0.0)
	ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ring.material_override = ProceduralMaterials.circuit_ring(Color(0.78, 0.28, 0.96) if is_syntax else Color(0.25, 0.92, 0.82), 1.1 if is_syntax else -1.1, 2.2)
	root.add_child(ring)

	# Stylized cel-shaded hovering boss effigy matching combat EnemyActor3D!
	var effigy: Node3D = Node3D.new()
	effigy.name = "Effigy"
	effigy.position = Vector3(0.0, 0.48, 0.0)
	root.add_child(effigy)

	var orbit: Node3D = Node3D.new()
	orbit.name = "EffigyOrbit"
	orbit.position = Vector3(0.0, 2.0, 0.0)
	effigy.add_child(orbit)

	if is_syntax:
		var l_leg: Node3D = Node3D.new()
		var r_leg: Node3D = Node3D.new()
		effigy.add_child(l_leg)
		effigy.add_child(r_leg)
		EnemyActor3D.build_syntax_visual(effigy, l_leg, r_leg, orbit, 0.018)
	else:
		effigy.rotation_degrees = Vector3(0.0, -75.0, 0.0)
		EnemyActor3D.build_shifter_visual(effigy, orbit, 0.020)

	return root


func _refresh_void_state() -> void:
	var syntax_down: bool = bool(GameState.get_flag("story.bab1.syntax-defeated", false)) if GameState else false
	var shifter_down: bool = bool(GameState.get_flag("story.bab1.shifter-defeated", false)) if GameState else false
	if _syntax_statue:
		_syntax_statue.visible = not syntax_down
	if _shifter_statue:
		_shifter_statue.visible = syntax_down and not shifter_down
	if _shifter_bridge:
		_shifter_bridge.visible = syntax_down
	if _shifter_bridge_col:
		_shifter_bridge_col.process_mode = Node.PROCESS_MODE_INHERIT if syntax_down else Node.PROCESS_MODE_DISABLED
		_shifter_bridge_col.collision_layer = (1 << 0) if syntax_down else 0
	if _shifter_gate_blocker:
		_shifter_gate_blocker.process_mode = Node.PROCESS_MODE_DISABLED if syntax_down else Node.PROCESS_MODE_INHERIT
		_shifter_gate_blocker.collision_layer = 0 if syntax_down else (1 << 0)
	camera_bounds_xz = Rect2(-8.2, -7.2, 24.5 if syntax_down else 16.4, 12.6)


func _process(delta: float) -> void:
	# 10 FPS stepped hover & orbit motion on exploration boss effigies matching combat bosses!
	var step_dt: float = 1.0 / EFFIGY_STEP_FPS
	_step_accum += delta
	if _step_accum < step_dt:
		return
	var consumed: float = floorf(_step_accum / step_dt) * step_dt
	_step_accum -= consumed
	_t += consumed

	if _syntax_statue and _syntax_statue.visible:
		var ef: Node3D = _syntax_statue.get_node_or_null("Effigy") as Node3D
		if ef:
			ef.position.y = 0.48 + sin(_t * 2.0) * 0.18
			ef.rotation.y = sin(_t * 0.75) * 0.24
			var orb: Node3D = ef.get_node_or_null("EffigyOrbit") as Node3D
			if orb:
				orb.rotate_y(consumed * 1.35)

	if _shifter_statue and _shifter_statue.visible:
		var ef2: Node3D = _shifter_statue.get_node_or_null("Effigy") as Node3D
		if ef2:
			ef2.position.y = 0.48 + cos(_t * 1.8) * 0.20
			ef2.rotation.y = deg_to_rad(-75.0) + sin(_t * 0.85) * 0.20
			var orb2: Node3D = ef2.get_node_or_null("EffigyOrbit") as Node3D
			if orb2:
				orb2.rotate_y(-consumed * 1.45)

	if _hound_effigy != null:
		_hound_effigy.position.y = 0.29 + absf(sin(_t * 3.2)) * 0.04
