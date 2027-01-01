class_name ZonePelabuhanData
extends ZoneBase

## Zone 4: Pelabuhan Data (Chapter 2 — Coastal Teal Mist & Sea Breeze).
## Features animated wind-driven teal ocean shader with reactive leakage caustics,
## Harbor Steam Railway Station, Cargo Loading Docks (Corrupt vs Clean containers),
## moored bobbing Ironclad Steamer, Teal Pump Tower + Twin Outflow Pipes,
## rotating Lighthouse Beacon, interactive 3-Valve "Leakage Valves" ML puzzle,
## Pier Boss Arena Dais, and East Forest Trail archway toward Hutan Keputusan.

const VALVE_DEFS: Array = [
	{
		"key": "puzzle.pelabuhan.valve_a",
		"name": "Valve A: Target Drain",
		"pos": Vector3(-7.2, 0.0, 3.6),
		"lesson": "Valve A sealed: target labels stopped draining into input features.",
	},
	{
		"key": "puzzle.pelabuhan.valve_b",
		"name": "Valve B: Scaler Bypass",
		"pos": Vector3(-0.6, 0.0, -2.9),
		"lesson": "Valve B sealed: normalization now fits on training rows only.",
	},
	{
		"key": "puzzle.pelabuhan.valve_c",
		"name": "Valve C: Future Lock",
		"pos": Vector3(5.6, 0.0, 3.6),
		"lesson": "Valve C sealed: future timestamps can no longer spill into past splits.",
	},
]

var _ocean_mat: ShaderMaterial = null
var _lighthouse_rotator: Node3D = null
var _pump_flywheel: MeshInstance3D = null
var _steamer_root: Node3D = null
var _steamer_paddle: MeshInstance3D = null
var _steamer_base_y: float = -1.15
var _gull_orbit: Node3D = null
var _outflow_particles: Array[GPUParticles3D] = []
var _valves: Dictionary = {}
var _arena_ring: MeshInstance3D = null
var _forest_arch_glow: MeshInstance3D = null
var _arrival_area: Area3D = null
var _nora_npc: NpcBillboard = null
var _sludge_anomaly: Node3D = null
var _sludge_core: MeshInstance3D = null
var _leakage_beacon: Node3D = null
var _leakage_prism: MeshInstance3D = null
var _pioneer_plinth: Node3D = null
var _pioneer_crystal_mat: StandardMaterial3D = null
var _story_props: Array[InteractableProp] = []
var _t: float = 0.0


func _ready() -> void:
	zone_id = "pelabuhan_data"
	zone_title = "Pelabuhan Data"
	zone_subtitle = "Coastal Teal Mist · Cargo Docks & Leakage Valves"
	camera_bounds_xz = Rect2(-10.5, -3.2, 21.0, 5.8)
	spawn_points = {
		"default": Vector3(-11.0, 0.0, 1.4),
		"from_district": Vector3(-11.0, 0.0, 1.4),
		"from_hutan": Vector3(12.2, 0.0, 0.4),
	}

	setup_steampunk_environment(
		Color(0.133, 0.212, 0.290),
		Color(0.28, 0.44, 0.50),
		0.70,
		Color(0.26, 0.40, 0.48),
		0.024,
		Color(1.0, 0.79, 0.40),
		0.92,
		Vector3(-28.0, -55.0, 0.0)
	)

	var pier_wood: Material = ProceduralMaterials.wood_planks(Vector2(15.5, 5.8))
	var quay_stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.24, 0.29, 0.33), Color(0.17, 0.21, 0.25), Color(0.18, 0.42, 0.34), 0.42, 0.85
	)
	var iron_mat: Material = ProceduralMaterials.forged_iron()
	var brass_mat: Material = ProceduralMaterials.brushed_brass()
	var copper_mat: Material = ProceduralMaterials.oxidized_copper()
	var dark_wood: Material = ProceduralMaterials.textured_wood(Color(0.18, 0.13, 0.09), 0.58)

	# === ANIMATED COASTAL TEAL OCEAN ===
	_ocean_mat = ProceduralMaterials.coastal_ocean(5.4)
	_ocean_mat.set_shader_parameter("pipe_origin_a", Vector2(-4.4, 5.8))
	_ocean_mat.set_shader_parameter("pipe_origin_b", Vector2(-1.6, 5.8))
	var ocean: MeshInstance3D = MeshInstance3D.new()
	ocean.name = "CoastalTealOcean"
	var oplane: PlaneMesh = PlaneMesh.new()
	oplane.size = Vector2(76.0, 52.0)
	oplane.subdivide_width = 48
	oplane.subdivide_depth = 36
	ocean.mesh = oplane
	ocean.position = Vector3(0.0, -1.55, 14.0)
	ocean.material_override = _ocean_mat
	add_child(ocean)

	# === MAIN WET TIMBER PIER & NORTH STONE QUAY ===
	add_solid_box(Vector3(0.0, -0.5, -0.3), Vector3(31.0, 1.0, 11.4), pier_wood, "HarborTimberPier")
	# Bevelled stone quay retaining wall along north edge
	add_solid_box(Vector3(0.0, -0.85, -6.4), Vector3(32.0, 2.4, 1.4), quay_stone, "NorthQuayWall")
	add_invisible_boundary(Vector3(0.0, 1.4, -6.0), Vector3(32.0, 2.8, 0.4), "NorthQuayGuard")
	add_decor_box(Vector3(12.2, -0.8, -8.8), Vector3(3.4, 3.2, 3.4), quay_stone) # lighthouse footing
	add_decor_box(Vector3(0.0, 0.42, -5.75), Vector3(32.2, 0.14, 0.22), iron_mat) # low quay rail
	# Invisible perimeter pier boundaries (zero foreground wall bars)
	add_invisible_boundary(Vector3(0.0, 1.2, 5.35), Vector3(31.2, 2.6, 0.4), "SouthPierGuard")
	add_invisible_boundary(Vector3(-15.4, 1.2, 0.0), Vector3(0.5, 2.6, 12.0), "WestPierGuard")
	add_invisible_boundary(Vector3(15.4, 1.2, 0.0), Vector3(0.5, 2.6, 12.0), "EastPierGuard")

	# Timber pier pilings, brass bollards & mooring curb along south water edge
	add_decor_box(Vector3(0.0, 0.09, 5.25), Vector3(31.0, 0.18, 0.28), dark_wood)
	for px: float in [-13.5, -9.5, -5.5, -1.5, 2.5, 6.5, 10.5, 13.5]:
		var pile: MeshInstance3D = MeshInstance3D.new()
		var pc: CylinderMesh = CylinderMesh.new()
		pc.top_radius = 0.24
		pc.bottom_radius = 0.28
		pc.height = 2.8
		pc.radial_segments = 10
		pile.mesh = pc
		pile.position = Vector3(px, -0.75, 5.32)
		pile.material_override = dark_wood
		add_child(pile)
		var bollard: MeshInstance3D = MeshInstance3D.new()
		var bc: CylinderMesh = CylinderMesh.new()
		bc.top_radius = 0.14
		bc.bottom_radius = 0.18
		bc.height = 0.36
		bc.radial_segments = 10
		bollard.mesh = bc
		bollard.position = Vector3(px, 0.24, 5.02)
		bollard.material_override = brass_mat
		add_child(bollard)
		tag_clutter_lod(bollard)

	# === LANDMARK 1: HARBOR STEAM RAILWAY STATION (WEST) ===
	var station: Node3D = HarborProps.build_railway_station(Vector3(-13.4, 0.0, -2.4))
	add_child(station)
	add_invisible_boundary(Vector3(-14.2, 1.2, -2.4), Vector3(3.4, 2.6, 4.6), "StationCollider")
	add_interactable(
		Vector3(-11.4, 0.0, -1.6),
		"back-district",
		"Distrik Kuningan Station",
		"zone",
		"distrik_kuningan",
		{},
		"from_pelabuhan",
		2.0,
		station,
		Vector3(-12.6, 2.6, -2.2)
	)

	# === LANDMARK 2: TEAL PUMP TOWER & TWIN GIANT OUTFLOW PIPES ===
	var pump_pack: Dictionary = HarborProps.build_pump_tower(Vector3(-3.0, 0.0, -5.6))
	var pump_root: Node3D = pump_pack["root"] as Node3D
	_pump_flywheel = pump_pack["flywheel"] as MeshInstance3D
	add_child(pump_root)
	add_invisible_boundary(Vector3(-3.0, 1.2, -5.2), Vector3(4.8, 2.6, 2.8), "PumpTowerCollider")

	# Overhead copper conduits carrying teal data stream across pier to the twin south sea outflow mouths
	for ox: float in [-4.4, -1.6]:
		var mouth: MeshInstance3D = MeshInstance3D.new()
		var mc: CylinderMesh = CylinderMesh.new()
		mc.top_radius = 0.56
		mc.bottom_radius = 0.56
		mc.height = 1.6
		mc.radial_segments = 14
		mouth.mesh = mc
		mouth.position = Vector3(ox, -0.78, 5.75)
		mouth.rotation_degrees = Vector3(84.0, 0.0, 0.0)
		mouth.material_override = copper_mat
		add_child(mouth)
		var collar: MeshInstance3D = MeshInstance3D.new()
		var tc: TorusMesh = TorusMesh.new()
		tc.inner_radius = 0.56
		tc.outer_radius = 0.68
		collar.mesh = tc
		collar.position = Vector3(ox, -0.84, 6.45)
		collar.rotation_degrees = Vector3(84.0, 0.0, 0.0)
		collar.material_override = brass_mat
		add_child(collar)

		# Glowing Teal Data Bubbles / Droplets erupting from each outflow pipe (180 x 2 = 360 PC / 72 Mobile Lite)
		var droplets: GPUParticles3D = BiomeVfx.build_ambient_particles(
			Vector3(0.55, 0.35, 0.45),
			Color(0.55, 0.42, 0.96, 0.72),
			180,
			Vector3(0.15, -1.6, 1.15),
			0.45,
			1.15,
			Vector2(0.15, 0.15),
			2.4
		)
		droplets.position = Vector3(ox, -0.82, 6.65)
		add_child(droplets)
		_outflow_particles.append(droplets)

	# === LANDMARK 3: CARGO DOCKS, BRASS CRANE & CORRUPT vs CLEAN CONTAINERS ===
	var crane: Node3D = HarborProps.build_cargo_crane(Vector3(1.8, 0.0, 3.8))
	add_child(crane)
	add_invisible_boundary(Vector3(1.8, 1.2, 3.8), Vector3(2.0, 2.4, 2.0), "CraneCollider")

	var corrupt_a: Node3D = HarborProps.build_data_container(Vector3(-7.6, 0.0, -3.4), true)
	corrupt_a.rotation_degrees = Vector3(0.0, 12.0, 0.0)
	add_child(corrupt_a)
	var corrupt_b: Node3D = HarborProps.build_data_container(Vector3(-5.8, 0.0, -3.8), true)
	corrupt_b.rotation_degrees = Vector3(0.0, -8.0, 0.0)
	add_child(corrupt_b)
	var clean_a: Node3D = HarborProps.build_data_container(Vector3(2.4, 0.0, -3.6), false)
	add_child(clean_a)
	var clean_b: Node3D = HarborProps.build_data_container(Vector3(4.3, 0.0, -3.5), false)
	clean_b.rotation_degrees = Vector3(0.0, 6.0, 0.0)
	add_child(clean_b)
	add_invisible_boundary(Vector3(-6.7, 0.6, -3.6), Vector3(3.6, 1.4, 1.6), "CorruptCargoCol")
	add_invisible_boundary(Vector3(3.3, 0.6, -3.6), Vector3(3.6, 1.4, 1.6), "CleanCargoCol")

	add_interactable(
		Vector3(-6.4, 0.0, -2.3),
		"harbor-manifest",
		"Inspect Cargo Manifest",
		"dialogue",
		"pelabuhan-manifest",
		{},
		"default",
		1.65,
		corrupt_a,
		Vector3(-6.6, 2.0, -3.2)
	)

	# === BEAT 1: ARRIVAL AUTO-TRIGGER (stepping off West Railway platform) ===
	_arrival_area = Area3D.new()
	_arrival_area.name = "PelabuhanArrivalTrigger"
	_arrival_area.position = Vector3(-8.2, 0.0, 1.4)
	_arrival_area.collision_layer = 0
	_arrival_area.collision_mask = 1 << 1 # layer 2 = player
	_arrival_area.monitoring = true
	_arrival_area.monitorable = false
	var arrival_col: CollisionShape3D = CollisionShape3D.new()
	var arrival_sphere: SphereShape3D = SphereShape3D.new()
	arrival_sphere.radius = 1.8
	arrival_col.shape = arrival_sphere
	_arrival_area.add_child(arrival_col)
	_arrival_area.body_entered.connect(_on_arrival_body_entered)
	add_child(_arrival_area)

	# === BEAT 2: NORA OF THE SALT LEDGER (Dockmaster NPC) ===
	_nora_npc = NpcBillboard.new()
	_nora_npc.name = "NpcNoraTides"
	_nora_npc.position = Vector3(-4.2, 0.0, -1.6)
	_nora_npc.sprite_sheet_path = "npc-nora-tides"
	_nora_npc.set("npc_style", "nora")
	_nora_npc.coat_color = Color(0.14, 0.24, 0.34)
	_nora_npc.accent_color = Color(0.84, 0.66, 0.26)
	add_child(_nora_npc)

	_story_props.append(add_interactable(
		Vector3(-4.2, 0.0, -0.5),
		"pelabuhan-nora-intro",
		"Speak with Nora",
		"dialogue",
		"pelabuhan-nora-intro",
		{"kind": "not", "condition": {"kind": "flag", "key": "story.bab2.nora-met"}},
		"default",
		1.75,
		_nora_npc,
		Vector3(-4.2, 2.25, -1.6)
	))
	_story_props.append(add_interactable(
		Vector3(-4.2, 0.0, -0.5),
		"pelabuhan-nora-followup",
		"Talk to Nora",
		"dialogue",
		"pelabuhan-nora-followup",
		{"kind": "flag", "key": "story.bab2.nora-met"},
		"default",
		1.75,
		_nora_npc,
		Vector3(-4.2, 2.25, -1.6)
	))

	# === BEAT 3: MID-BOSS CORRUPT CARGO ANOMALY (Sludge-Mire) ===
	_sludge_anomaly = _build_sludge_anomaly(Vector3(-6.4, 0.0, -0.4))
	_story_props.append(add_interactable(
		Vector3(-6.4, 0.0, -0.4),
		"boss-sludge-mire",
		"Confront Corrupt Cargo Anomaly",
		"dialogue",
		"pelabuhan-sludge-intro",
		{"kind": "not", "condition": {"kind": "flag", "key": "story.bab2.sludge-defeated"}},
		"default",
		1.75,
		_sludge_anomaly,
		Vector3(-6.4, 2.2, -0.4)
	))

	# === BEAT 4: PIONEER NOTE #1 WEATHERED ARCHIVE PLINTH (clears CleanCargoCol & shrine_l) ===
	_pioneer_plinth = _build_pioneer_plinth(Vector3(5.8, 0.0, -4.0), quay_stone, brass_mat, copper_mat)
	_story_props.append(add_interactable(
		Vector3(5.8, 0.0, -2.7),
		"pioneer-note-1",
		"Read Archive Plinth",
		"dialogue",
		"pelabuhan-pioneer-note-1",
		{},
		"default",
		1.75,
		_pioneer_plinth,
		Vector3(5.8, 2.0, -4.0)
	))

	# === LANDMARK 4: IRONCLAD STEAMER ("SS GENERALIZER") MOORED SOUTH-EAST ===
	var ship_pack: Dictionary = HarborProps.build_ironclad_steamer(Vector3(7.2, _steamer_base_y, 8.9))
	_steamer_root = ship_pack["root"] as Node3D
	_steamer_paddle = ship_pack["paddle"] as MeshInstance3D
	add_child(_steamer_root)

	# Funnel Cinders rising from twin steamer smokestacks: 160 PC / 32 Mobile Lite
	var cinders: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(1.1, 0.4, 0.4),
		Color(1.0, 0.56, 0.24, 0.78),
		160,
		Vector3(0.85, 0.65, 0.18),
		0.35,
		0.90,
		Vector2(0.09, 0.09),
		3.8
	)
	cinders.position = Vector3(-0.8, 5.85, 0.0)
	_steamer_root.add_child(cinders)

	# === LANDMARK 5: ROTATING COASTAL LIGHTHOUSE (NORTH-EAST BLUFF) ===
	var lh_pack: Dictionary = HarborProps.build_lighthouse(Vector3(12.2, 0.8, -8.8))
	add_child(lh_pack["root"] as Node3D)
	_lighthouse_rotator = lh_pack["rotator"] as Node3D

	# === LANDMARK 6: INTERACTIVE "LEAKAGE VALVES" PUZZLE (3 VALVES) ===
	for vdef_var: Variant in VALVE_DEFS:
		var vdef: Dictionary = vdef_var as Dictionary
		var vkey: String = str(vdef["key"])
		var vname: String = str(vdef["name"])
		var vpos: Vector3 = vdef["pos"] as Vector3
		var vlesson: String = str(vdef["lesson"])
		var vpack: Dictionary = HarborProps.build_leakage_valve(vpos, vkey.replace(".", "_"))
		var vroot: Node3D = vpack["root"] as Node3D
		add_child(vroot)
		var prop: InteractableProp = add_interactable(
			vpos + Vector3(0.0, 0.0, 0.9 if vpos.z < 0.0 else -0.9),
			vkey,
			"Turn " + vname,
			"custom",
			vkey,
			{},
			"default",
			1.85,
			vroot,
			vpos + Vector3(0.0, 2.0, 0.0)
		)
		prop.triggered.connect(func(_p: InteractableProp) -> void:
			_on_valve_activated(vkey, vname, vlesson)
		)
		vpack["prop"] = prop
		_valves[vkey] = vpack

	# === LANDMARK 7: PIER BOSS ARENA DAIS & EAST FOREST TRAIL ARCHWAY ===
	var arena_dais: MeshInstance3D = MeshInstance3D.new()
	var aq: QuadMesh = QuadMesh.new()
	aq.size = Vector2(5.6, 4.8)
	arena_dais.mesh = aq
	arena_dais.position = Vector3(9.4, 0.018, -1.6)
	arena_dais.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	arena_dais.material_override = ProceduralMaterials.energy_crystal_tile(
		Color(0.14, 0.20, 0.24), Color(0.247, 0.85, 0.72), 0.85
	)
	add_child(arena_dais)

	_arena_ring = MeshInstance3D.new()
	var arq: QuadMesh = QuadMesh.new()
	arq.size = Vector2(3.4, 3.4)
	_arena_ring.mesh = arq
	_arena_ring.position = Vector3(9.4, 0.04, -1.6)
	_arena_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_arena_ring.material_override = ProceduralMaterials.circuit_ring(Color(0.247, 0.90, 0.78), 0.8, 2.0)
	add_child(_arena_ring)

	var shrine_l: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(7.1, 0.0, -3.7), Color(0.247, 0.88, 0.78), 2.3)
	var shrine_r: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(11.7, 0.0, -3.7), Color(0.247, 0.88, 0.78), 2.3)
	add_child(shrine_l)
	add_child(shrine_r)

	_leakage_beacon = _build_leakage_beacon(Vector3(9.4, 0.0, -1.6), brass_mat)
	_story_props.append(add_interactable(
		Vector3(9.4, 0.0, -1.2),
		"boss-leakage-illusionist",
		"Confront Leakage Illusionist",
		"dialogue",
		"pelabuhan-leakage-intro",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "story.bab2.sludge-defeated"},
				{"kind": "not", "condition": {"kind": "flag", "key": "story.bab2.leakage-defeated"}},
			],
		},
		"default",
		2.1,
		_leakage_beacon,
		Vector3(9.4, 2.5, -1.6)
	))

	_story_props.append(add_interactable(
		Vector3(9.4, 0.0, -1.2),
		"pier-audit-dais",
		"Run Harbor Validation Audit",
		"dialogue",
		"pelabuhan-dock-audit",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "puzzle.pelabuhan.leakage_fixed"},
				{"kind": "flag", "key": "story.bab2.leakage-defeated"},
			],
		},
		"default",
		2.1,
		shrine_r,
		Vector3(9.4, 2.4, -1.6)
	))

	# East Forest Trail Mossy Archway -> Jalur Kabut Akar (transitional sub-map to Hutan Keputusan)
	var arch_root: Node3D = _build_forest_trail_arch(Vector3(14.5, 0.0, 0.4), quay_stone, brass_mat)
	add_interactable(
		Vector3(13.1, 0.0, 0.4),
		"to-hutan",
		"Salt-to-Canopy Road: Jalur Kabut Akar",
		"zone",
		"jalur_kabut_akar",
		{"kind": "flag", "key": "story.bab2.complete"},
		"from_pelabuhan",
		2.0,
		arch_root,
		Vector3(14.0, 2.6, 0.4)
	)

	# === HARBOR GOD-RAYS, SEA SPRAY PARTICLES & CIRCLING CLOCKWORK GULLS ===
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(-4.5, 3.0, -1.8), 2.4, 7.6, Vector3(16.0, 0.0, -40.0), Color(1.0, 0.84, 0.52), 0.30))
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(6.2, 3.2, -2.0), 2.1, 7.2, Vector3(14.0, 0.0, -38.0), Color(1.0, 0.84, 0.52), 0.26))

	# Sea Spray & Mist Clouds smashing the timber pier: 500 PC / 100 Mobile Lite
	var spray: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(15.0, 0.65, 1.2),
		Color(0.76, 0.90, 0.94, 0.28),
		500,
		Vector3(0.95, 0.28, -0.35),
		0.25,
		0.72,
		Vector2(0.42, 0.42),
		3.6,
		false
	)
	spray.position = Vector3(0.0, -0.25, 5.8)
	add_child(spray)

	# Circling brass/seagull silhouettes high over the misty harbor
	_gull_orbit = Node3D.new()
	_gull_orbit.name = "HarborSeagulls"
	_gull_orbit.position = Vector3(2.0, 7.8, 3.5)
	add_child(_gull_orbit)
	for gi in 4:
		var ang: float = float(gi) * (TAU / 4.0)
		var gull: Node3D = Node3D.new()
		gull.position = Vector3(cos(ang) * (7.0 + float(gi) * 1.4), sin(ang * 2.0) * 0.9, sin(ang) * 5.2)
		gull.rotation_degrees = Vector3(0.0, -rad_to_deg(ang), 0.0)
		for side: float in [-1.0, 1.0]:
			var wing: MeshInstance3D = MeshInstance3D.new()
			var wb: BoxMesh = BoxMesh.new()
			wb.size = Vector3(0.55, 0.04, 0.16)
			wing.mesh = wb
			wing.position = Vector3(side * 0.26, 0.06, 0.0)
			wing.rotation_degrees = Vector3(0.0, 0.0, side * 18.0)
			wing.material_override = brass_mat
			gull.add_child(wing)
		_gull_orbit.add_child(gull)
	tag_clutter_lod(_gull_orbit)

	# Warm pier lanterns along north quay
	for lx: float in [-9.2, 0.6, 7.8]:
		var sc: Node3D = SteampunkProps.build_wall_sconce(2.2, 9.5, lx * 0.3)
		sc.position = Vector3(lx, 2.3, -5.62)
		add_child(sc)
		add_decor_box(Vector3(lx, 1.15, -5.78), Vector3(0.16, 2.3, 0.16), ProceduralMaterials.forged_iron())

	if GameState:
		GameState.state_changed.connect(_sync_harbor_state)
	_sync_harbor_state()


func _build_forest_trail_arch(pos: Vector3, stone: Material, brass: Material) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "ForestTrailArch"
	root.position = pos
	add_child(root)
	var leaf_mat: Material = ProceduralMaterials.wind_foliage(Color(0.14, 0.44, 0.22), Color(0.46, 0.84, 0.32), 0.32)

	add_decor_box(Vector3(0.0, 1.8, -1.55), Vector3(0.95, 3.6, 0.62), stone, root)
	add_decor_box(Vector3(0.0, 1.8, 1.55), Vector3(0.95, 3.6, 0.62), stone, root)
	add_decor_box(Vector3(0.0, 3.65, 0.0), Vector3(1.1, 0.48, 3.8), stone, root)
	add_decor_box(Vector3(-0.48, 3.45, 0.0), Vector3(0.12, 0.14, 3.4), brass, root)

	_forest_arch_glow = add_decor_box(
		Vector3(0.2, 1.75, 0.0),
		Vector3(0.18, 3.1, 2.5),
		ProceduralMaterials.glowing_glass(Color(0.31, 0.88, 0.61), 2.2, 0.78),
		root
	)

	# Swaying emerald fern fronds teasing Hutan Keputusan
	for fz: float in [-1.4, -0.7, 0.8, 1.45]:
		var frond: MeshInstance3D = MeshInstance3D.new()
		var fq: QuadMesh = QuadMesh.new()
		fq.size = Vector2(0.75, 1.15)
		frond.mesh = fq
		frond.position = Vector3(-0.35, 3.55 if absf(fz) < 1.0 else 0.7, fz)
		frond.rotation_degrees = Vector3(0.0, -78.0, 16.0 if fz > 0.0 else -16.0)
		frond.material_override = leaf_mat
		root.add_child(frond)
	return root


func _on_valve_activated(flag_key: String, valve_name: String, lesson_msg: String) -> void:
	if not GameState:
		return
	var already_closed: bool = bool(GameState.get_flag(flag_key, false))
	if already_closed:
		GameState.emit_notice("%s is already sealed tight." % valve_name)
		return

	GameState.set_flag(flag_key, true)
	var vpack: Dictionary = _valves.get(flag_key, {}) as Dictionary
	var wheel: Node3D = vpack.get("wheel", null) as Node3D
	if wheel != null and DisplayServer.get_name() != "headless":
		var tw: Tween = create_tween()
		tw.tween_property(wheel, "rotation_degrees:z", wheel.rotation_degrees.z + 360.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	GameState.emit_notice(lesson_msg)
	_check_all_valves_sealed()


func _check_all_valves_sealed() -> void:
	if not GameState:
		return
	var closed_count: int = get_sealed_valve_count()
	if closed_count >= VALVE_DEFS.size() and not bool(GameState.get_flag("puzzle.pelabuhan.leakage_fixed", false)):
		GameState.set_flag("puzzle.pelabuhan.leakage_fixed", true)
		GameState.unlock_codex("data-leakage")
		if not bool(GameState.get_flag("puzzle.pelabuhan.rewarded", false)):
			GameState.set_flag("puzzle.pelabuhan.rewarded", true)
			GameState.add_scrap(25)
			GameState.player["insight"] = int(GameState.player.get("insight", 0)) + 1
			GameState.state_changed.emit()
		GameState.emit_notice("All 3 Leakage Valves sealed! Harbor water cleared (+25 Scrap, +1 Insight). Inspect the Pier Dais.")


func get_sealed_valve_count() -> int:
	if not GameState:
		return 0
	var count: int = 0
	for vdef_var: Variant in VALVE_DEFS:
		var vdef: Dictionary = vdef_var as Dictionary
		if bool(GameState.get_flag(str(vdef["key"]), false)):
			count += 1
	return count


func get_leakage_level() -> float:
	var total: float = float(maxi(1, VALVE_DEFS.size()))
	return clampf(1.0 - float(get_sealed_valve_count()) / total, 0.0, 1.0)


func _on_arrival_body_entered(body: Node3D) -> void:
	if body is PlayerHinel:
		try_trigger_arrival()


func try_trigger_arrival() -> bool:
	if not GameState or not DialogueRunner:
		return false
	if bool(GameState.get_flag("story.bab2.arrival-seen", false)):
		return false
	if DialogueRunner.is_active() or GameState.in_battle:
		return false
	return DialogueRunner.start_dialogue("pelabuhan-arrival")


func _build_sludge_anomaly(pos: Vector3) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "SludgeMireAnomaly"
	root.position = pos
	add_child(root)

	var ring: MeshInstance3D = MeshInstance3D.new()
	var rq: QuadMesh = QuadMesh.new()
	rq.size = Vector2(2.4, 2.4)
	ring.mesh = rq
	ring.position = Vector3(0.0, 0.04, 0.0)
	ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ring.material_override = ProceduralMaterials.circuit_ring(Color(0.92, 0.56, 0.22), 1.15, 2.1)
	root.add_child(ring)

	var brine_mat: StandardMaterial3D = ProceduralMaterials.glowing_glass(Color(0.92, 0.56, 0.22), 2.8, 0.94)
	var hull_mat: Material = ProceduralMaterials.forged_iron()

	_sludge_core = MeshInstance3D.new()
	var core_cyl: CylinderMesh = CylinderMesh.new()
	core_cyl.top_radius = 0.26
	core_cyl.bottom_radius = 0.36
	core_cyl.height = 1.05
	core_cyl.radial_segments = 6
	_sludge_core.mesh = core_cyl
	_sludge_core.position = Vector3(0.0, 0.88, 0.0)
	_sludge_core.material_override = brine_mat
	root.add_child(_sludge_core)

	# Jagged outlier crystal shards jutting out around the corroded cargo sludge
	for i: int in 4:
		var ang: float = float(i) * (TAU / 4.0) + 0.4
		var shard: MeshInstance3D = MeshInstance3D.new()
		var sc: CylinderMesh = CylinderMesh.new()
		sc.top_radius = 0.03
		sc.bottom_radius = 0.14
		sc.height = 0.72
		sc.radial_segments = 5
		shard.mesh = sc
		shard.position = Vector3(cos(ang) * 0.42, 0.46, sin(ang) * 0.42)
		shard.rotation_degrees = Vector3(sin(ang) * 28.0, 0.0, -cos(ang) * 28.0)
		shard.material_override = hull_mat if i % 2 == 0 else brine_mat
		root.add_child(shard)

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 1.35, 0.2)
	light.light_color = Color(0.94, 0.56, 0.22)
	light.light_energy = 2.4
	light.omni_range = 6.0
	root.add_child(light)
	return root


func _build_pioneer_plinth(pos: Vector3, stone: Material, brass: Material, copper: Material) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "PioneerNote1Plinth"
	root.position = pos
	add_child(root)
	add_invisible_boundary(pos + Vector3(0.0, 0.65, 0.0), Vector3(1.15, 1.3, 0.95), "PioneerPlinthCollider")

	# Weathered stone stele + brass archive plaque
	add_decor_box(Vector3(0.0, 0.18, 0.0), Vector3(1.04, 0.36, 0.84), stone, root)
	add_decor_box(Vector3(0.0, 0.74, -0.04), Vector3(0.82, 0.88, 0.58), stone, root)
	add_decor_box(Vector3(0.0, 1.22, -0.04), Vector3(0.92, 0.12, 0.68), copper, root)
	add_decor_box(Vector3(0.0, 0.76, 0.28), Vector3(0.62, 0.52, 0.06), brass, root)

	_pioneer_crystal_mat = ProceduralMaterials.glowing_glass(Color(0.247, 0.88, 0.78), 2.4, 0.94)
	var sigil: MeshInstance3D = MeshInstance3D.new()
	var sc: CylinderMesh = CylinderMesh.new()
	sc.top_radius = 0.08
	sc.bottom_radius = 0.14
	sc.height = 0.34
	sc.radial_segments = 6
	sigil.mesh = sc
	sigil.position = Vector3(0.0, 1.46, -0.04)
	sigil.material_override = _pioneer_crystal_mat
	root.add_child(sigil)

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 1.45, 0.35)
	light.light_color = Color(0.247, 0.88, 0.78)
	light.light_energy = 1.6
	light.omni_range = 4.5
	root.add_child(light)
	return root


func _build_leakage_beacon(pos: Vector3, brass: Material) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "LeakageIllusionistBeacon"
	root.position = pos
	add_child(root)

	var mirage_mat: StandardMaterial3D = ProceduralMaterials.glowing_glass(Color(0.247, 0.92, 0.84), 3.0, 0.95)
	_leakage_prism = MeshInstance3D.new()
	var pc: CylinderMesh = CylinderMesh.new()
	pc.top_radius = 0.04
	pc.bottom_radius = 0.38
	pc.height = 1.45
	pc.radial_segments = 6
	_leakage_prism.mesh = pc
	_leakage_prism.position = Vector3(0.0, 1.35, 0.0)
	_leakage_prism.material_override = mirage_mat
	root.add_child(_leakage_prism)

	var halo: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 0.56
	tm.outer_radius = 0.66
	halo.mesh = tm
	halo.position = Vector3(0.0, 1.32, 0.0)
	halo.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	halo.material_override = brass
	root.add_child(halo)

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 1.6, 0.25)
	light.light_color = Color(0.247, 0.92, 0.84)
	light.light_energy = 2.6
	light.omni_range = 6.8
	root.add_child(light)
	return root


func refresh_story_props() -> void:
	if not GameState:
		return
	var sludge_done: bool = bool(GameState.get_flag("story.bab2.sludge-defeated", false))
	var leakage_done: bool = bool(GameState.get_flag("story.bab2.leakage-defeated", false))
	var note1_seen: bool = bool(GameState.get_flag("story.pioneer.note1-seen", false))

	if _sludge_anomaly != null:
		_sludge_anomaly.visible = not sludge_done
	if _leakage_beacon != null:
		_leakage_beacon.visible = sludge_done and not leakage_done
	if _pioneer_crystal_mat != null:
		var sigil_col: Color = Color(0.98, 0.80, 0.34) if note1_seen else Color(0.247, 0.88, 0.78)
		_pioneer_crystal_mat.albedo_color = sigil_col
		_pioneer_crystal_mat.emission = sigil_col

	for prop: InteractableProp in _story_props:
		if is_instance_valid(prop):
			prop.refresh_availability()


func _sync_harbor_state() -> void:
	var leak_lvl: float = get_leakage_level()
	if _ocean_mat != null:
		_ocean_mat.set_shader_parameter("leakage_level", leak_lvl)

	# Shift twin outflow pipe droplet plumes from murky violet-cyan to crisp clean teal!
	var clean_col: Color = Color(0.247, 0.94, 0.80, 0.62)
	var dirty_col: Color = Color(0.62, 0.34, 0.96, 0.78)
	var plume_col: Color = clean_col.lerp(dirty_col, leak_lvl)
	for op: GPUParticles3D in _outflow_particles:
		if op.process_material is ParticleProcessMaterial:
			(op.process_material as ParticleProcessMaterial).color = plume_col
		if op.draw_pass_1 is QuadMesh and (op.draw_pass_1 as QuadMesh).material is StandardMaterial3D:
			((op.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color = plume_col

	for vdef_var: Variant in VALVE_DEFS:
		var vdef: Dictionary = vdef_var as Dictionary
		var vkey: String = str(vdef["key"])
		var vname: String = str(vdef["name"])
		var sealed: bool = bool(GameState.get_flag(vkey, false)) if GameState else false
		var vpack: Dictionary = _valves.get(vkey, {}) as Dictionary
		if vpack.is_empty():
			continue
		var bulb_mat: StandardMaterial3D = vpack.get("bulb_mat", null) as StandardMaterial3D
		var light: OmniLight3D = vpack.get("light", null) as OmniLight3D
		var steam: GPUParticles3D = vpack.get("steam", null) as GPUParticles3D
		var prop: InteractableProp = vpack.get("prop", null) as InteractableProp
		var col: Color = Color(0.247, 0.92, 0.78) if sealed else Color(0.95, 0.32, 0.62)
		if bulb_mat != null:
			bulb_mat.albedo_color = col
			bulb_mat.emission = col
		if light != null:
			light.light_color = col
		if steam != null:
			steam.emitting = not sealed
		if prop != null:
			prop.label = ("%s (Sealed)" % vname) if sealed else ("Seal " + vname)

	var fixed: bool = bool(GameState.get_flag("puzzle.pelabuhan.leakage_fixed", false)) if GameState else false
	var bab2_done: bool = bool(GameState.get_flag("story.bab2.complete", false)) if GameState else false
	if _arena_ring != null:
		_arena_ring.visible = fixed or (bool(GameState.get_flag("story.bab2.sludge-defeated", false)) if GameState else false)
	if _forest_arch_glow != null:
		_forest_arch_glow.visible = bab2_done
	refresh_story_props()


func _process(delta: float) -> void:
	_t += delta
	if _lighthouse_rotator != null:
		_lighthouse_rotator.rotate_y(delta * 0.42)
	if _pump_flywheel != null:
		_pump_flywheel.rotate_x(delta * 1.4)
	if _steamer_root != null:
		_steamer_root.position.y = _steamer_base_y + sin(_t * 1.35) * 0.14
		_steamer_root.rotation_degrees.z = sin(_t * 0.95) * 1.8
		_steamer_root.rotation_degrees.x = cos(_t * 1.15) * 1.1
	if _steamer_paddle != null:
		_steamer_paddle.rotate_z(delta * 1.1)
	if _gull_orbit != null:
		_gull_orbit.rotate_y(delta * 0.22)
	if _sludge_anomaly != null and _sludge_anomaly.visible and _sludge_core != null:
		_sludge_core.position.y = 0.88 + sin(_t * 2.6) * 0.10
		_sludge_core.rotate_y(delta * 0.95)
	if _leakage_beacon != null and _leakage_beacon.visible and _leakage_prism != null:
		_leakage_prism.position.y = 1.35 + sin(_t * 2.2) * 0.12
		_leakage_prism.rotate_y(-delta * 1.15)
