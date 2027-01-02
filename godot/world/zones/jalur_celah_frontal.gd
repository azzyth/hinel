class_name ZoneJalurCelahFrontal
extends ZoneBase

## 3-Tier Transitional Sub-Map: Jalur Celah Frontal (Fractured Approach to the Finale).
## Tier 1 (West / High): Frost-and-iron bridge where Puncak Gradien & Benteng Besi paths converge.
## Tier 2 (Center / Quiet Camp): Suspended slate flagstones & warm brass camp lantern —
##   the 7 Core Crew gather on Cortex Link for their quiet pre-finale confessions (`jalur-celah-camp`).
## Tier 3 (East / Rift Rim): Obsidian crystal threshold glowing magenta/teal straight into Pusat Frontal!

var _echo_effigy: Node3D = null
var _camp_light: OmniLight3D = null
var _t: float = 0.0


func _ready() -> void:
	zone_id = "jalur_celah_frontal"
	zone_title = "Jalur Celah Frontal"
	zone_subtitle = "3-Tier Approach · Iron & Frost -> Quiet Camp -> Singularity Rim"
	camera_bounds_xz = Rect2(-11.4, -4.4, 22.8, 8.8)
	spawn_points = {
		"default": Vector3(-12.2, 0.9, 0.0),
		"from_puncak": Vector3(-12.2, 0.9, -2.0),
		"from_benteng": Vector3(-12.2, 0.9, 2.0),
		"from_pusat": Vector3(12.2, 0.0, 0.0),
	}

	setup_steampunk_environment(
		Color(0.09, 0.05, 0.14),
		Color(0.46, 0.24, 0.44),
		0.66,
		Color(0.24, 0.11, 0.30),
		0.022,
		Color(0.95, 0.64, 0.72),
		0.92,
		Vector3(-42.0, -24.0, 0.0)
	)

	var frost_iron: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.32, 0.34, 0.42), Color(0.20, 0.22, 0.28), Color(0.76, 0.84, 0.94), 0.45, 0.85
	)
	var camp_slate: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.20, 0.18, 0.26), Color(0.13, 0.11, 0.18), Color(0.32, 0.26, 0.42), 0.30, 0.90
	)
	var rift_tile: Material = ProceduralMaterials.energy_crystal_tile(
		Color(0.09, 0.06, 0.15), Color(0.247, 0.90, 0.78), 0.85
	)
	var brass_mat: Material = ProceduralMaterials.brushed_brass()
	var ember_glass: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.78, 0.34), 2.4, 1.0)
	var magenta_trim: Material = ProceduralMaterials.glowing_glass(Color(0.92, 0.30, 1.0), 2.6, 1.0)

	# === TIER 1 (West, y=0.90): CONVERGING FROST & IRON CAUSEWAY ===
	add_solid_box(Vector3(-10.8, 0.40, 0.0), Vector3(10.0, 1.0, 13.0), frost_iron, "Tier1Converge")
	# Smooth sloped descent Tier 1 (y=0.90) -> Tier 2 (y=0.45)
	add_walkable_ramp(-5.9, 0.90, -3.1, 0.45, 0.0, 13.0, camp_slate, "Ramp12")
	# === TIER 2 (Center, y=0.45): QUIET CAMP SLATE & BRASS LANTERN ===
	add_solid_box(Vector3(0.0, -0.05, 0.0), Vector3(6.4, 1.0, 13.2), camp_slate, "Tier2Camp")
	# Smooth sloped descent Tier 2 (y=0.45) -> Tier 3 (y=0.0)
	add_walkable_ramp(3.1, 0.45, 5.9, 0.0, 0.0, 13.2, camp_slate, "Ramp23")
	# === TIER 3 (East, y=0.0): OBSIDIAN SINGULARITY RIM ===
	add_solid_box(Vector3(10.8, -0.50, 0.0), Vector3(10.0, 1.0, 13.4), rift_tile, "Tier3RiftRim")
	add_decor_box(Vector3(15.2, 0.04, 0.0), Vector3(0.26, 0.10, 13.2), magenta_trim)

	# Perimeter guards (inset cleanly inside tier edges)
	add_invisible_boundary(Vector3(0.0, 1.8, -6.35), Vector3(32.5, 3.8, 0.5), "NorthGuard")
	add_invisible_boundary(Vector3(0.0, 1.8, 6.35), Vector3(32.5, 3.8, 0.5), "SouthGuard")
	add_invisible_boundary(Vector3(-15.55, 1.8, 0.0), Vector3(0.5, 3.8, 13.6), "WestGuard")
	add_invisible_boundary(Vector3(15.55, 1.8, 0.0), Vector3(0.5, 3.8, 13.6), "EastGuard")

	# === LANDMARK: WARM BRASS CAMP LANTERN (Quiet Before the Finale) ===
	var camp_root: Node3D = Node3D.new()
	camp_root.name = "QuietCampLantern"
	camp_root.position = Vector3(-0.4, 0.45, -1.6)
	add_child(camp_root)
	var base_box: MeshInstance3D = MeshInstance3D.new()
	var bm: CylinderMesh = CylinderMesh.new()
	bm.top_radius = 0.72
	bm.bottom_radius = 0.90
	bm.height = 0.18
	base_box.mesh = bm
	base_box.position = Vector3(0.0, 0.09, 0.0)
	base_box.material_override = brass_mat
	camp_root.add_child(base_box)
	var orb: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	orb.mesh = sm
	orb.position = Vector3(0.0, 0.56, 0.0)
	orb.material_override = ember_glass
	camp_root.add_child(orb)
	_camp_light = OmniLight3D.new()
	_camp_light.position = Vector3(0.0, 1.15, 0.0)
	_camp_light.light_color = Color(1.0, 0.80, 0.40)
	_camp_light.light_energy = 2.6
	_camp_light.omni_range = 10.5
	camp_root.add_child(_camp_light)

	# Seven tiny stone seats / tea-crate markers around the warm lantern (symbolic of the 7 Core Crew)
	for i: int in 7:
		var ang: float = float(i) * (TAU / 7.0) + 0.35
		add_decor_box(
			Vector3(-0.4 + cos(ang) * 1.55, 0.62, -1.6 + sin(ang) * 1.55),
			Vector3(0.46, 0.34, 0.46),
			camp_slate
		)

	add_interactable(
		Vector3(-0.4, 0.45, 0.5),
		"celah-crew-camp",
		"Rest & Speak With the Crew",
		"dialogue",
		"jalur-celah-camp",
		{},
		"default",
		2.2,
		camp_root,
		Vector3(-0.4, 1.85, -1.6)
	)

	# === SIGNPOST: Open Map Note ===
	var marker: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-6.8, 0.90, -3.2), Color(0.55, 0.92, 0.84), 1.9)
	add_child(marker)
	add_interactable(
		Vector3(-6.8, 0.90, -1.8),
		"celah-marker",
		"Read Approach Signpost",
		"dialogue",
		"jalur-celah-marker",
		{},
		"default",
		1.85,
		marker,
		Vector3(-6.8, 3.0, -3.2)
	)

	# === OPTIONAL ROAMING ENCOUNTER: MEMORY ECHO ===
	_echo_effigy = Node3D.new()
	_echo_effigy.name = "MemoryEchoEffigy"
	_echo_effigy.position = Vector3(8.4, 0.0, 2.4)
	_echo_effigy.rotation_degrees = Vector3(0.0, -68.0, 0.0)
	add_child(_echo_effigy)
	EnemyActor3D.build_memory_echo_visual(_echo_effigy, 0.014)
	add_interactable(
		Vector3(8.4, 0.0, 2.4),
		"enemy-memory-echo",
		"Confront Memory Echo",
		"battle",
		"nf-memory-echo",
		{},
		"default",
		1.95,
		_echo_effigy,
		Vector3(8.4, 2.4, 2.4)
	)

	# === WEST RETURN PORTALS -> PUNCAK GRADIEN (NW) & BENTENG BESI (SW) ===
	var puncak_arch: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-14.6, 0.90, -2.0), Color(0.96, 0.78, 0.54), 2.4)
	add_child(puncak_arch)
	add_interactable(
		Vector3(-13.2, 0.90, -2.0),
		"back-puncak",
		"Puncak Gradien",
		"zone",
		"puncak_gradien",
		{},
		"from_pusat",
		2.0,
		puncak_arch,
		Vector3(-14.4, 3.5, -2.0)
	)

	var benteng_arch: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-14.6, 0.90, 2.0), Color(1.0, 0.44, 0.22), 2.4)
	add_child(benteng_arch)
	add_interactable(
		Vector3(-13.2, 0.90, 2.0),
		"back-benteng",
		"Benteng Besi",
		"zone",
		"benteng_besi",
		{},
		"from_pusat",
		2.0,
		benteng_arch,
		Vector3(-14.4, 3.5, 2.0)
	)

	# === EAST PORTAL -> PUSAT FRONTAL (FINALE) ===
	var rift_pillar: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(14.4, 0.0, 0.0), Color(0.92, 0.30, 1.0), 3.0)
	add_child(rift_pillar)
	var rift_ring: MeshInstance3D = MeshInstance3D.new()
	var rq: QuadMesh = QuadMesh.new()
	rq.size = Vector2(3.2, 3.2)
	rift_ring.mesh = rq
	rift_ring.position = Vector3(13.2, 0.05, 0.0)
	rift_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	rift_ring.material_override = ProceduralMaterials.circuit_ring(Color(0.92, 0.30, 1.0), -1.2, 2.4)
	add_child(rift_ring)
	add_interactable(
		Vector3(13.0, 0.0, 0.0),
		"to-pusat",
		"Enter Pusat Frontal",
		"zone",
		"pusat_frontal",
		{},
		"from_puncak",
		2.2,
		rift_pillar,
		Vector3(14.2, 3.2, 0.0)
	)

	# Blended atmosphere: warm lantern dust in the middle + violet rift sparks on the east
	var camp_dust: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(7.0, 2.8, 5.5),
		Color(1.0, 0.86, 0.50, 0.62),
		45,
		Vector3(0.0, 0.22, 0.0),
		0.15,
		0.45,
		Vector2(0.08, 0.08),
		5.2
	)
	camp_dust.position = Vector3(-0.4, 1.8, -1.2)
	add_child(camp_dust)

	var void_sparks: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(8.5, 3.4, 6.5),
		Color(0.92, 0.36, 1.0, 0.66),
		95,
		Vector3(1.15, 0.28, 0.0),
		0.30,
		0.95,
		Vector2(0.12, 0.08),
		4.0
	)
	void_sparks.position = Vector3(9.4, 2.4, 0.0)
	add_child(void_sparks)


func _process(delta: float) -> void:
	_t += delta
	if _camp_light != null:
		_camp_light.light_energy = 2.45 + sin(_t * 3.1) * 0.22 + cos(_t * 5.7) * 0.12
	if _echo_effigy != null:
		_echo_effigy.position.y = 0.0 + sin(_t * 2.1) * 0.09
