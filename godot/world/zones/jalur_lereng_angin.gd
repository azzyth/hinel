class_name ZoneJalurLerengAngin
extends ZoneBase

## 3-Tier Transitional Sub-Map: Jalur Lereng Angin (Emerald-to-Alpine Ascent).
## Tier 1 (West / Lower): Lush emerald greenery, roots & clockwork trees from Hutan Keputusan.
## Tier 2 (Center / Climb): Elevated rocky mist switchback where moss thins into slate frost.
## Tier 3 (East / Peak): High snow-capped wind-shear ridge opening straight onto Puncak Gradien!
## Features roaming Gust-Ram encounter & border marker lore.

var _tree_gears: Array[Node3D] = []
var _ram_effigy: Node3D = null
var _t: float = 0.0


func _ready() -> void:
	zone_id = "jalur_lereng_angin"
	zone_title = "Jalur Lereng Angin"
	zone_subtitle = "3-Tier Ascent · Greenery -> Rocky Climb -> Snow Ridge"
	camera_bounds_xz = Rect2(-11.2, -4.0, 22.4, 8.0)
	spawn_points = {
		"default": Vector3(-12.2, 0.0, 0.8),
		"from_hutan": Vector3(-12.2, 0.0, 0.8),
		"from_puncak": Vector3(12.0, 0.9, -0.6),
	}

	setup_steampunk_environment(
		Color(0.22, 0.50, 0.62),
		Color(0.28, 0.42, 0.44),
		0.74,
		Color(0.50, 0.68, 0.70),
		0.022,
		Color(1.0, 0.88, 0.64),
		1.20,
		Vector3(-30.0, -48.0, 0.0)
	)

	var moss_ground: Material = ProceduralMaterials.forest_moss_ground()
	var climb_stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.32, 0.36, 0.40), Color(0.22, 0.25, 0.30), Color(0.42, 0.58, 0.48), 0.55, 0.85
	)
	var snow_mat: Material = ProceduralMaterials.alpine_contour_snow()
	var rock_mat: Material = AlpineProps.snow_rock_material()

	# === TIER 1 (West, y=0.0): LUSH GREENERY ===
	add_solid_box(Vector3(-10.6, -0.5, 0.4), Vector3(9.6, 1.0, 13.0), moss_ground, "Tier1Greenery")
	# Smooth sloped ramp Tier 1 (y=0.0) -> Tier 2 (y=0.45)
	add_walkable_ramp(-5.9, 0.0, -3.1, 0.45, 0.2, 12.6, climb_stone, "Ramp12")
	# === TIER 2 (Center, y=0.45): ROCKY MIST CLIMB ===
	add_solid_box(Vector3(0.0, -0.05, 0.2), Vector3(6.4, 1.0, 12.6), climb_stone, "Tier2Climb")
	# Smooth sloped ramp Tier 2 (y=0.45) -> Tier 3 (y=0.90)
	add_walkable_ramp(3.1, 0.45, 5.9, 0.90, 0.0, 12.4, rock_mat, "Ramp23")
	# === TIER 3 (East, y=0.90): HIGH SNOW RIDGE ===
	add_solid_box(Vector3(10.8, 0.40, -0.2), Vector3(10.0, 1.0, 12.4), snow_mat, "Tier3Peak")

	# Perimeter guards
	add_invisible_boundary(Vector3(0.0, 1.8, -6.2), Vector3(32.0, 3.6, 0.5), "NorthGuard")
	add_invisible_boundary(Vector3(0.0, 1.8, 6.6), Vector3(32.0, 3.6, 0.5), "SouthGuard")
	add_invisible_boundary(Vector3(-15.2, 1.8, 0.0), Vector3(0.5, 3.6, 13.4), "WestGuard")
	add_invisible_boundary(Vector3(15.6, 1.8, 0.0), Vector3(0.5, 3.6, 13.4), "EastGuard")

	# Tier 1 trees & meadow flowers
	for td: Array in [[Vector3(-12.2, 0.0, -4.6), 1.15, 201], [Vector3(-7.4, 0.0, -4.8), 0.96, 202], [Vector3(-9.8, 0.0, 5.2), 0.88, 203]]:
		var tp: Dictionary = ForestProps.build_clockwork_tree(td[0] as Vector3, float(td[1]), int(td[2]))
		add_child(tp["root"] as Node3D)
		if tp.get("gear", null) is Node3D:
			_tree_gears.append(tp["gear"] as Node3D)
	var meadow: Node3D = ForestProps.build_grass_and_wildflower_meadow(280, 55, 5.2, 5.2, 512)
	meadow.position = Vector3(-9.6, 0.0, 0.4)
	add_child(meadow)
	tag_clutter_lod(meadow)

	# Tier 2 climbing marker & thin alpine mist boulders
	var marker: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-0.2, 0.45, -3.2), Color(0.54, 0.88, 0.92), 2.0)
	add_child(marker)
	add_interactable(
		Vector3(-0.2, 0.45, -1.6),
		"lereng-marker",
		"Read Elevation Marker",
		"dialogue",
		"lereng-border-marker",
		{},
		"default",
		1.85,
		marker,
		Vector3(-0.2, 2.5, -3.2)
	)

	# Tier 2/3 roaming monster: Gust-Ram (repeatable!)
	_ram_effigy = Node3D.new()
	_ram_effigy.name = "GustRamEffigy"
	_ram_effigy.position = Vector3(2.4, 0.45, 1.8)
	_ram_effigy.rotation_degrees = Vector3(0.0, -72.0, 0.0)
	add_child(_ram_effigy)
	EnemyActor3D.build_gust_ram_visual(_ram_effigy, 0.010)
	add_interactable(
		Vector3(2.4, 0.45, 1.8),
		"enemy-gust-ram",
		"Confront Gust-Ram",
		"battle",
		"nf-gust-ram",
		{},
		"default",
		1.95,
		_ram_effigy,
		Vector3(2.4, 2.4, 1.8)
	)

	# Tier 3 alpine backdrop crags
	add_child(AlpineProps.build_mountain_crag_backdrop())

	# West portal -> Hutan Keputusan
	var west_arch: Node3D = ForestProps.build_root_gate_arch(Vector3(-14.2, 0.0, 0.8), 0.0)
	add_child(west_arch)
	add_interactable(
		Vector3(-13.0, 0.0, 0.8),
		"back-hutan",
		"Hutan Keputusan",
		"zone",
		"hutan_keputusan",
		{},
		"from_puncak",
		2.0,
		west_arch,
		Vector3(-14.0, 2.6, 0.8)
	)

	# East portal -> Puncak Gradien
	var east_arch: Node3D = AlpineProps.build_contour_arch_bridge(Vector3(14.6, 0.9, -0.6), 180.0)
	add_child(east_arch)
	add_interactable(
		Vector3(13.2, 0.9, -0.6),
		"to-puncak",
		"Puncak Gradien",
		"zone",
		"puncak_gradien",
		{},
		"from_hutan",
		2.0,
		east_arch,
		Vector3(14.2, 3.6, -0.6)
	)

	# Blended god-rays & particles across the 3 elevation tiers!
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(-8.2, 3.8, -1.6), 2.4, 9.2, Vector3(14.0, 0.0, -28.0), Color(0.84, 0.96, 0.78), 0.36))
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(1.2, 4.0, -1.4), 2.4, 9.2, Vector3(16.0, 0.0, -34.0), Color(0.92, 0.94, 0.88), 0.32))
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(9.8, 4.4, -1.0), 2.6, 9.8, Vector3(14.0, 0.0, -46.0), Color(1.0, 0.86, 0.66), 0.32))

	var leaves: GPUParticles3D = ForestProps.build_swirling_leaves_particles(Vector3(6.0, 3.0, 5.5), 420)
	leaves.position = Vector3(-9.2, 3.8, 0.2)
	add_child(leaves)

	var snow: GPUParticles3D = AlpineProps.build_driving_snow_particles(Vector3(9.0, 3.6, 6.0), 580)
	snow.position = Vector3(8.4, 4.2, -0.2)
	add_child(snow)


func _process(delta: float) -> void:
	_t += delta
	for g: Node3D in _tree_gears:
		if is_instance_valid(g):
			g.rotate_z(delta * 0.45)
	if _ram_effigy != null:
		_ram_effigy.position.y = 0.45 + absf(sin(_t * 3.2)) * 0.07
