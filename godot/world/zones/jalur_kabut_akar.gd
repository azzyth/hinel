class_name ZoneJalurKabutAkar
extends ZoneBase

## Transitional Sub-Map: Jalur Kabut Akar (Salt-to-Canopy Causeway).
## Physically bridges Pelabuhan Data (wet timber pier, teal pipes, sea mist) on the west
## into Hutan Keputusan (mossy bevelled stone, clockwork trees, wildflowers, falling emerald leaves)
## on the east. Features roaming minor anomalies (nf-salt-briar + scrap-hound) & border marker lore.

var _tree_gears: Array[Node3D] = []
var _salt_effigy: Node3D = null
var _hound_effigy: Node3D = null
var _t: float = 0.0


func _ready() -> void:
	zone_id = "jalur_kabut_akar"
	zone_title = "Jalur Kabut Akar"
	zone_subtitle = "Salt-to-Canopy Causeway · Border Road & Roaming Anomalies"
	camera_bounds_xz = Rect2(-10.5, -3.6, 21.0, 7.2)
	spawn_points = {
		"default": Vector3(-11.2, 0.0, 0.4),
		"from_pelabuhan": Vector3(-11.2, 0.0, 0.4),
		"from_hutan": Vector3(11.2, 0.0, 0.4),
	}

	setup_steampunk_environment(
		Color(0.20, 0.48, 0.50),
		Color(0.18, 0.34, 0.30),
		0.72,
		Color(0.36, 0.62, 0.58),
		0.024,
		Color(0.98, 0.90, 0.68),
		1.05,
		Vector3(-36.0, -42.0, 0.0)
	)

	var dock_wood: Material = ProceduralMaterials.wood_planks()
	var moss_stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.28, 0.34, 0.34), Color(0.19, 0.24, 0.24), Color(0.20, 0.56, 0.26), 0.72, 0.85
	)
	var moss_ground: Material = ProceduralMaterials.forest_moss_ground()
	var brass_mat: Material = ProceduralMaterials.brushed_brass()
	var copper_mat: Material = ProceduralMaterials.oxidized_copper()

	# West half: wet coastal pier boardwalk blending straight into East emerald mossy causeway!
	add_solid_box(Vector3(-7.8, -0.5, 0.2), Vector3(14.5, 1.0, 12.0), dock_wood, "WestCoastalBoardwalk")
	add_solid_box(Vector3(7.4, -0.5, 0.2), Vector3(16.0, 1.0, 12.8), moss_ground, "EastForestCauseway")
	add_decor_box(Vector3(-0.3, 0.015, 0.2), Vector3(2.8, 0.05, 11.4), moss_stone) # transition threshold slab

	# Border walls & cliff framing
	add_invisible_boundary(Vector3(0.0, 1.2, -5.8), Vector3(31.0, 2.6, 0.5), "NorthGuard")
	add_invisible_boundary(Vector3(0.0, 1.2, 6.2), Vector3(31.0, 2.6, 0.5), "SouthGuard")
	add_invisible_boundary(Vector3(-14.8, 1.2, 0.0), Vector3(0.5, 2.6, 12.8), "WestGuard")
	add_invisible_boundary(Vector3(14.8, 1.2, 0.0), Vector3(0.5, 2.6, 12.8), "EastGuard")

	# Coastal sea strip lapping gently along the far west/south edge
	var sea: MeshInstance3D = MeshInstance3D.new()
	var sp: PlaneMesh = PlaneMesh.new()
	sp.size = Vector2(20.0, 10.0)
	sp.subdivide_width = 12
	sp.subdivide_depth = 8
	sea.mesh = sp
	sea.position = Vector3(-9.5, -0.75, 9.5)
	sea.material_override = ProceduralMaterials.coastal_ocean(0.25)
	add_child(sea)

	# West harbor lamps & teal data pipes tapering off toward the center border
	for lx: float in [-11.5, -7.2, -3.4]:
		add_decor_box(Vector3(lx, 1.5, -4.6), Vector3(0.22, 3.0, 0.22), copper_mat)
		var lbulb: MeshInstance3D = add_decor_box(Vector3(lx, 3.05, -4.6), Vector3(0.38, 0.34, 0.38), ProceduralMaterials.glowing_glass(Color(0.28, 0.90, 0.80), 2.4, 0.95))
		var omni: OmniLight3D = OmniLight3D.new()
		omni.position = lbulb.position + Vector3(0.0, -0.2, 0.6)
		omni.light_color = Color(0.28, 0.90, 0.82)
		omni.light_energy = 1.6
		omni.omni_range = 7.5
		add_child(omni)
	add_decor_box(Vector3(-7.6, 0.26, -4.9), Vector3(11.0, 0.28, 0.28), copper_mat)

	# East lush trees, roots, and wildflowers gradually thickening across the road!
	var trees: Array = [
		[Vector3(1.8, 0.0, -4.4), 0.82, 101],
		[Vector3(5.8, 0.0, -4.8), 1.08, 102],
		[Vector3(10.6, 0.0, -4.5), 1.22, 103],
		[Vector3(4.2, 0.0, 5.2), 0.90, 104],
		[Vector3(9.4, 0.0, 5.0), 1.06, 105],
	]
	for td: Array in trees:
		var tp: Dictionary = ForestProps.build_clockwork_tree(td[0] as Vector3, float(td[1]), int(td[2]))
		add_child(tp["root"] as Node3D)
		if tp.get("gear", null) is Node3D:
			_tree_gears.append(tp["gear"] as Node3D)

	var meadow: Node3D = ForestProps.build_grass_and_wildflower_meadow(380, 75, 7.6, 5.2, 412)
	meadow.position = Vector3(6.8, 0.0, 0.2)
	add_child(meadow)
	tag_clutter_lod(meadow)

	# Border Marker Stone (center threshold — salt meets moss!)
	var marker: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(-0.3, 0.0, -2.5), Color(0.38, 0.92, 0.78), 1.9)
	add_child(marker)
	add_interactable(
		Vector3(-0.3, 0.0, -1.0),
		"border-marker",
		"Read Border Marker",
		"dialogue",
		"jalur-border-marker",
		{},
		"default",
		1.85,
		marker,
		Vector3(-0.3, 2.1, -2.5)
	)

	# Roaming Minor Encounter 1: Salt-Briar Scout (coastal-forest border anomaly, repeatable!)
	_salt_effigy = Node3D.new()
	_salt_effigy.name = "SaltBriarEffigy"
	_salt_effigy.position = Vector3(-4.6, 0.0, 1.8)
	add_child(_salt_effigy)
	EnemyActor3D.build_salt_briar_visual(_salt_effigy, 0.010)
	add_interactable(
		Vector3(-4.6, 0.0, 1.8),
		"enemy-salt-briar",
		"Confront Salt-Briar Scout",
		"battle",
		"nf-salt-briar",
		{},
		"default",
		1.9,
		_salt_effigy,
		Vector3(-4.6, 2.1, 1.8)
	)

	# Roaming Minor Encounter 2: Stray Scrap Hound near the eastern mossy ruins
	_hound_effigy = Node3D.new()
	_hound_effigy.name = "RouteHoundEffigy"
	_hound_effigy.position = Vector3(5.6, 0.0, 1.5)
	_hound_effigy.rotation_degrees = Vector3(0.0, -48.0, 0.0)
	_hound_effigy.scale = Vector3(0.84, 0.84, 0.84)
	add_child(_hound_effigy)
	var ll: Node3D = Node3D.new()
	var rl: Node3D = Node3D.new()
	_hound_effigy.add_child(ll)
	_hound_effigy.add_child(rl)
	EnemyActor3D.build_scrap_hound_visual(_hound_effigy, ll, rl)
	add_interactable(
		Vector3(5.6, 0.0, 1.5),
		"enemy-route-hound",
		"Stray Scrap Hound",
		"battle",
		"scrap-hound",
		{},
		"default",
		1.9,
		_hound_effigy,
		Vector3(5.6, 2.0, 1.5)
	)

	# West Portal -> Pelabuhan Data (coastal timber-brass archway)
	var west_gate: Node3D = Node3D.new()
	west_gate.position = Vector3(-13.4, 0.0, 0.4)
	add_child(west_gate)
	add_decor_box(Vector3(0.0, 1.8, -1.55), Vector3(0.45, 3.6, 0.45), copper_mat, west_gate)
	add_decor_box(Vector3(0.0, 1.8, 1.55), Vector3(0.45, 3.6, 0.45), copper_mat, west_gate)
	add_decor_box(Vector3(0.0, 3.55, 0.0), Vector3(0.65, 0.50, 3.8), brass_mat, west_gate)
	add_decor_box(Vector3(0.12, 1.5, 0.0), Vector3(0.14, 2.8, 2.5), ProceduralMaterials.glowing_glass(Color(0.25, 0.88, 0.84), 1.6, 0.42), west_gate)
	add_interactable(
		Vector3(-12.2, 0.0, 0.4),
		"back-pelabuhan",
		"Pelabuhan Data",
		"zone",
		"pelabuhan_data",
		{},
		"from_hutan",
		2.0,
		west_gate,
		Vector3(-13.2, 2.5, 0.4)
	)

	# East Portal -> Hutan Keputusan
	var east_gate: Node3D = ForestProps.build_root_gate_arch(Vector3(13.4, 0.0, 0.4), 180.0)
	add_child(east_gate)
	add_decor_box(Vector3(13.2, 1.4, 0.4), Vector3(0.16, 2.8, 2.0), ProceduralMaterials.glowing_glass(Color(0.32, 0.94, 0.68), 1.8, 0.55))
	add_interactable(
		Vector3(12.2, 0.0, 0.4),
		"to-hutan",
		"Hutan Keputusan",
		"zone",
		"hutan_keputusan",
		{},
		"from_pelabuhan",
		2.0,
		east_gate,
		Vector3(13.2, 2.6, 0.4)
	)

	# Blended God-Rays (shifting from cool sea-teal on west to golden-emerald on east!)
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(-6.2, 3.6, -1.0), 2.2, 8.6, Vector3(12.0, 0.0, -24.0), Color(0.54, 0.92, 0.88), 0.30))
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(1.4, 3.6, -1.2), 2.4, 9.0, Vector3(14.0, 0.0, -28.0), Color(0.74, 0.96, 0.80), 0.36))
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(8.2, 3.8, -0.8), 2.6, 9.4, Vector3(16.0, 0.0, -32.0), Color(0.88, 0.97, 0.78), 0.42))

	# Dual-tier blended particles: sea mist on west + swirling falling leaves across center/east!
	var sea_mist: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(7.0, 1.2, 5.5),
		Color(0.62, 0.88, 0.88, 0.24),
		240,
		Vector3(0.55, 0.04, 0.14),
		0.20,
		0.55,
		Vector2(0.80, 0.80),
		4.8,
		false
	)
	sea_mist.position = Vector3(-7.0, 0.9, 0.2)
	add_child(sea_mist)

	var leaves: GPUParticles3D = ForestProps.build_swirling_leaves_particles(Vector3(9.5, 3.4, 6.2), 750)
	leaves.position = Vector3(5.6, 4.2, 0.0)
	add_child(leaves)


func _process(delta: float) -> void:
	_t += delta
	for g: Node3D in _tree_gears:
		if is_instance_valid(g):
			g.rotate_z(delta * 0.45)
	if _salt_effigy != null:
		_salt_effigy.position.y = absf(sin(_t * 3.1)) * 0.08
		_salt_effigy.rotation.y = sin(_t * 1.4) * 0.22
	if _hound_effigy != null:
		_hound_effigy.position.y = absf(sin(_t * 3.6 + 1.0)) * 0.05
