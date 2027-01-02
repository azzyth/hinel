class_name ZoneJalurAbuBesi
extends ZoneBase

## 3-Tier Transitional Sub-Map: Jalur Abu Besi (Alpine-to-Furnace Descent).
## Tier 1 (West / Upper): Sunset snow ridge descending from Puncak Gradien.
## Tier 2 (Center / Soot & Pipes): Gray ash stone with rusted steam pipes & patrol beam glow.
## Tier 3 (East / Lower): Molten forged-iron grate approach leading straight to Benteng Besi!
## Features roaming Cinder Sentinel encounter & border marker lore.

var _cinder_effigy: Node3D = null
var _searchlight: Node3D = null
var _t: float = 0.0


func _ready() -> void:
	zone_id = "jalur_abu_besi"
	zone_title = "Jalur Abu Besi"
	zone_subtitle = "3-Tier Descent · Snow -> Soot & Pipes -> Molten Gate"
	camera_bounds_xz = Rect2(-11.2, -4.0, 22.4, 8.0)
	spawn_points = {
		"default": Vector3(-12.0, 0.9, -0.6),
		"from_puncak": Vector3(-12.0, 0.9, -0.6),
		"from_benteng": Vector3(12.0, 0.0, 0.6),
	}

	setup_steampunk_environment(
		Color(0.14, 0.14, 0.22),
		Color(0.36, 0.28, 0.28),
		0.64,
		Color(0.34, 0.22, 0.20),
		0.024,
		Color(0.98, 0.62, 0.42),
		0.96,
		Vector3(-34.0, -38.0, 0.0)
	)

	var snow_mat: Material = ProceduralMaterials.alpine_contour_snow()
	var ash_stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.24, 0.22, 0.22), Color(0.16, 0.14, 0.15), Color(0.32, 0.22, 0.18), 0.35, 0.8
	)
	var forge_mat: Material = ProceduralMaterials.forge_grate_floor()
	var copper_mat: Material = ProceduralMaterials.oxidized_copper()

	# === TIER 1 (West, y=0.90): ALPINE SNOW ===
	add_solid_box(Vector3(-10.7, 0.40, -0.2), Vector3(9.8, 1.0, 12.6), snow_mat, "Tier1Snow")
	# Smooth sloped descent Tier 1 (y=0.90) -> Tier 2 (y=0.45)
	add_walkable_ramp(-5.9, 0.90, -3.1, 0.45, 0.0, 12.6, ash_stone, "Ramp12")
	# === TIER 2 (Center, y=0.45): SOOT & STEAM PIPES ===
	add_solid_box(Vector3(0.0, -0.05, 0.2), Vector3(6.4, 1.0, 12.6), ash_stone, "Tier2Ash")
	# Smooth sloped descent Tier 2 (y=0.45) -> Tier 3 (y=0.0)
	add_walkable_ramp(3.1, 0.45, 5.9, 0.0, 0.2, 12.6, ash_stone, "Ramp23")
	# === TIER 3 (East, y=0.0): MOLTEN FORGE GATE APPROACH ===
	add_solid_box(Vector3(10.7, -0.5, 0.4), Vector3(9.8, 1.0, 13.0), forge_mat, "Tier3Forge")

	# Perimeter guards (inset safely inside all 3 staggered tier footprints)
	add_invisible_boundary(Vector3(0.0, 1.8, -5.95), Vector3(32.0, 3.8, 0.5), "NorthGuard")
	add_invisible_boundary(Vector3(0.0, 1.8, 5.95), Vector3(32.0, 3.8, 0.5), "SouthGuard")
	add_invisible_boundary(Vector3(-15.35, 1.8, 0.0), Vector3(0.5, 3.8, 13.0), "WestGuard")
	add_invisible_boundary(Vector3(15.35, 1.8, 0.0), Vector3(0.5, 3.8, 13.0), "EastGuard")

	# Tier 2 rusted pipes + patrol searchlight
	add_decor_box(Vector3(1.5, 0.90, -5.0), Vector3(11.5, 0.42, 0.42), copper_mat)
	var sl: Dictionary = ForgeProps.build_patrol_searchlight(Vector3(2.2, 3.6, -5.6))
	add_child(sl["root"] as Node3D)
	_searchlight = sl["head"] as Node3D

	# Border Marker
	var marker: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-0.4, 0.45, -3.0), Color(1.0, 0.52, 0.24), 1.9)
	add_child(marker)
	add_interactable(
		Vector3(-0.4, 0.45, -1.5),
		"abu-marker",
		"Read Descent Signpost",
		"dialogue",
		"abu-border-marker",
		{},
		"default",
		1.85,
		marker,
		Vector3(-0.4, 2.5, -3.0)
	)

	# Roaming Minor Encounter: Cinder Sentinel
	_cinder_effigy = Node3D.new()
	_cinder_effigy.name = "CinderSentinelEffigy"
	_cinder_effigy.position = Vector3(2.2, 0.45, 1.8)
	_cinder_effigy.rotation_degrees = Vector3(0.0, -64.0, 0.0)
	add_child(_cinder_effigy)
	EnemyActor3D.build_cinder_sentinel_visual(_cinder_effigy, 0.011)
	add_interactable(
		Vector3(2.2, 0.45, 1.8),
		"enemy-cinder-sentinel",
		"Confront Cinder Sentinel",
		"battle",
		"nf-cinder-sentinel",
		{},
		"default",
		1.95,
		_cinder_effigy,
		Vector3(2.2, 2.5, 1.8)
	)

	# West portal -> Puncak Gradien
	var west_arch: Node3D = AlpineProps.build_contour_arch_bridge(Vector3(-14.6, 0.9, -0.6), 0.0)
	add_child(west_arch)
	add_interactable(
		Vector3(-13.2, 0.9, -0.6),
		"back-puncak",
		"Puncak Gradien",
		"zone",
		"puncak_gradien",
		{},
		"from_benteng",
		2.0,
		west_arch,
		Vector3(-14.2, 3.6, -0.6)
	)

	# East portal -> Benteng Besi
	var east_gate: Dictionary = ForgeProps.build_main_gear_gate(Vector3(14.2, 0.0, 0.6), 180.0)
	add_child(east_gate["root"] as Node3D)
	add_interactable(
		Vector3(13.0, 0.0, 0.6),
		"to-benteng",
		"Benteng Besi",
		"zone",
		"benteng_besi",
		{},
		"from_puncak",
		2.0,
		east_gate["root"] as Node3D,
		Vector3(14.0, 3.0, 0.6)
	)

	# Blended particles: snow drifting down on west + rising embers on east!
	var snow: GPUParticles3D = AlpineProps.build_driving_snow_particles(Vector3(7.0, 3.4, 5.5), 70)
	snow.position = Vector3(-8.8, 4.0, -0.2)
	add_child(snow)

	var embers: GPUParticles3D = ForgeProps.build_rising_embers_particles(Vector3(9.0, 0.8, 6.2), 85)
	embers.position = Vector3(8.0, 0.4, 0.2)
	add_child(embers)


func _process(delta: float) -> void:
	_t += delta
	if _searchlight != null:
		_searchlight.rotation_degrees.y = sin(_t * 0.7) * 32.0
	if _cinder_effigy != null:
		_cinder_effigy.position.y = 0.45 + sin(_t * 2.4) * 0.06
