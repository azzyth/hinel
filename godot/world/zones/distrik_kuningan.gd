class_name ZoneDistrikKuningan
extends ZoneBase

## Zone 2: Distrik Kuningan (Brass District) — Overhauled HD-2D Dusk Steampunk Street & Plaza.
## Wet cobblestone shader, multi-part brick townhouses with glowing arched windows & steam stacks,
## rotating octagonal cog monument, Marta's detailed market stall, wall sconces (no foreground poles!),
## animated 8-bit Bob the Slayer, Exhausted Draftsman + Negative Frontal shadow, and arched Cellar Portal.

var _gear_big: MeshInstance3D = null
var _gear_small: MeshInstance3D = null
var _crate_beacon_mat: StandardMaterial3D = null
var _crate_beacon_light: OmniLight3D = null
var _authority_crate_prop: InteractableProp = null


func _ready() -> void:
	zone_id = "distrik_kuningan"
	zone_title = "Brass District"
	zone_subtitle = "Distrik Kuningan · Dusk Alleys, Marta's Stall & The Eastern Cellar"
	camera_bounds_xz = Rect2(-8.2, -4.5, 16.4, 7.2)
	spawn_points = {
		"default": Vector3(-9.5, 0.0, 1.5),
		"from_workshop": Vector3(-10.2, 0.0, 1.5),
		"from_mental": Vector3(9.8, 0.0, 0.6),
		"from_pelabuhan": Vector3(6.4, 0.0, 5.6),
		"from_puncak": Vector3(-6.0, 0.0, 5.6),
	}

	setup_steampunk_environment(
		Color(0.06, 0.045, 0.085),
		Color(0.32, 0.24, 0.34),
		0.66,
		Color(0.14, 0.10, 0.18),
		0.017,
		Color(0.98, 0.72, 0.46),
		0.82,
		Vector3(-34.0, -40.0, 0.0)
	)

	var cobble_mat: Material = ProceduralMaterials.neon_wet_surface(0.7)
	var brick_mat: Material = ProceduralMaterials.brick_wall(0.95, Color(0.26, 0.14, 0.11), Color(0.19, 0.10, 0.09))
	var brick_alt: Material = ProceduralMaterials.brick_wall(0.95, Color(0.22, 0.13, 0.13), Color(0.16, 0.09, 0.10))
	var brass_mat: Material = ProceduralMaterials.brushed_brass()
	var copper_mat: Material = ProceduralMaterials.oxidized_copper()
	var iron_mat: Material = ProceduralMaterials.forged_iron()
	var wood_mat: Material = ProceduralMaterials.textured_wood(Color(0.26, 0.16, 0.10))
	var win_amber: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.76, 0.34), 2.4, 0.94)
	var void_glass: Material = ProceduralMaterials.glowing_glass(Color(0.68, 0.24, 0.92), 3.0, 0.88)

	# Wet dusk cobblestone plaza (28 x 18 m) + invisible north/south perimeter boundaries
	add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(28.0, 1.0, 18.0), cobble_mat, "PlazaFloor")
	add_invisible_boundary(Vector3(0.0, 1.8, -8.85), Vector3(28.4, 3.8, 0.5), "NorthBoundary")
	add_invisible_boundary(Vector3(0.0, 1.2, 8.2), Vector3(28.0, 2.6, 0.5), "SouthBoundary")

	# Multi-part Steampunk Townhouses along North, West, and East facades + recessed brick alley arch
	_build_townhouse(Vector3(-8.2, 0.0, -8.3), Vector3(11.2, 6.6, 2.0), brick_mat, brass_mat, iron_mat, copper_mat, win_amber)
	_build_townhouse(Vector3(5.6, 0.0, -8.3), Vector3(14.0, 7.6, 2.0), brick_alt, brass_mat, iron_mat, copper_mat, win_amber)
	add_solid_box(Vector3(-1.95, 3.0, -9.8), Vector3(2.8, 6.0, 0.8), brick_alt, "AlleyBackWall")
	add_decor_box(Vector3(-1.95, 3.6, -7.8), Vector3(2.4, 0.45, 0.6), iron_mat)
	var alley_sconce: Node3D = SteampunkProps.build_wall_sconce(1.8, 8.0, 1.3)
	alley_sconce.position = Vector3(-1.95, 2.5, -9.32)
	add_child(alley_sconce)
	add_solid_box(Vector3(-13.8, 3.2, 0.0), Vector3(1.2, 6.4, 18.0), brick_mat, "WestFacade")
	add_solid_box(Vector3(13.8, 3.2, 0.0), Vector3(1.2, 6.4, 18.0), brick_alt, "EastFacade")

	# Overhead copper street steam conduits & wall sconces (ZERO foreground obstructing poles!)
	var street_pipe: Node3D = SteampunkProps.build_wall_pipe_with_valve(24.0)
	street_pipe.position = Vector3(-0.5, 4.4, -7.15)
	add_child(street_pipe)

	for sx: float in [-9.5, -3.5, 3.2, 8.8]:
		var sc: Node3D = SteampunkProps.build_wall_sconce(2.4, 10.5, sx * 0.4)
		sc.position = Vector3(sx, 3.1, -7.2)
		add_child(sc)

	# Central Octagonal Brass Cog Monument (positioned cleanly to frame plaza without blocking foreground)
	_build_cog_monument(Vector3(-2.6, 0.0, 3.4), iron_mat, brass_mat, copper_mat)

	# 1. Workshop Return Door (west wall archway)
	var back_door: Node3D = SteampunkProps.build_district_door()
	back_door.position = Vector3(-13.15, 0.0, 1.5)
	back_door.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	add_child(back_door)
	add_interactable(Vector3(-11.7, 0.0, 1.5), "back-workshop", "Bengkel HINEL", "zone", "bengkel_hinel", {}, "from_district", 1.95, back_door, Vector3(-12.5, 2.35, 1.5))

	# 2. Bob the Slayer (3D articulated rig in north-west alley corner + stacked crates)
	var bob: NpcBillboard = NpcBillboard.new()
	bob.position = Vector3(-6.2, 0.0, -4.5)
	bob.sprite_sheet_path = "res://assets/sprites/bob-the-slayer-sprite-sheet.png"
	bob.idle_walk_anim = true
	add_child(bob)
	var bob_crates: Node3D = SteampunkProps.build_crate_cluster()
	bob_crates.position = Vector3(-8.4, 0.0, -5.4)
	add_child(bob_crates)
	tag_clutter_lod(bob_crates)
	add_interactable(Vector3(-6.2, 0.0, -3.3), "npc-bob", "Bob the Slayer", "dialogue", "bob-dialogue", {}, "default", 1.85, bob, Vector3(-6.2, 2.35, -4.5))

	# 3. Marta's Multi-Part Brass Stall (north-center plaza — working Scrap Shop & Insight Tree)
	var stall_root: Node3D = _build_marta_stall(Vector3(1.6, 0.0, -5.4), wood_mat, brass_mat, iron_mat, copper_mat)
	var marta: NpcBillboard = NpcBillboard.new()
	marta.position = Vector3(1.6, 0.0, -6.3)
	marta.coat_color = Color(0.42, 0.22, 0.16)
	marta.accent_color = Color(0.95, 0.78, 0.28)
	add_child(marta)
	add_interactable(Vector3(1.6, 0.0, -3.85), "npc-marta", "Marta's Brass Stall", "dialogue", "shopkeeper-marta", {}, "default", 1.95, stall_root, Vector3(1.6, 2.65, -5.4))

	# 3b. Authority Archive Crate (riveted Iron & Brass crate beside Marta's stall — Fast Travel [M] "Aha!" Loop)
	var crate_root: Node3D = _build_authority_crate(Vector3(4.4, 0.0, -5.3), iron_mat, brass_mat, copper_mat)
	_authority_crate_prop = add_interactable(
		Vector3(4.4, 0.0, -3.9),
		"distrik-authority-crate",
		"Authority Archive Crate",
		"dialogue",
		"distrik-authority-crate",
		{},
		"default",
		1.9,
		crate_root,
		Vector3(4.4, 1.85, -5.3)
	)

	# 4. Exhausted Draftsman on timber bench + pulsing violet Negative Frontal shadow
	add_solid_box(Vector3(4.4, 0.32, 4.7), Vector3(2.2, 0.64, 0.75), wood_mat, "PlazaBench")
	var citizen: NpcBillboard = NpcBillboard.new()
	citizen.position = Vector3(4.2, 0.0, 4.1)
	citizen.coat_color = Color(0.20, 0.22, 0.28)
	citizen.accent_color = Color(0.68, 0.65, 0.74)
	citizen.has_negafront_shadow = true
	add_child(citizen)
	add_interactable(Vector3(4.2, 0.0, 2.9), "npc-draftsman", "Exhausted Draftsman", "dialogue", "citizen-burnout", {}, "default", 1.85, citizen, Vector3(4.2, 2.25, 4.1))

	# 5. Eastern Cellar Archway -> Mind Realm (Ruang Mental)
	var cellar_root: Node3D = _build_cellar_archway(Vector3(12.6, 0.0, 0.6), iron_mat, brass_mat, void_glass)
	add_interactable(Vector3(11.1, 0.0, 0.6), "to-mental", "Mind Realm Cellar", "zone", "ruang_mental", {}, "from_district", 1.95, cellar_root, Vector3(12.0, 2.65, 0.6))

	# === BIOME ATMOSPHERE: Steampunk-Neon Metropolis ===
	# Neon vacuum-tube signage: cyan/mint over Marta's stall, amber on the main street, magenta/violet in Bob's alley
	add_child(BiomeVfx.build_neon_signboard(Vector3(1.6, 4.3, -7.05), Vector2(3.0, 0.9), Color(0.133, 1.0, 0.898)))
	add_child(BiomeVfx.build_neon_signboard(Vector3(6.8, 5.0, -7.05), Vector2(2.4, 0.8), Color(0.247, 0.749, 0.624)))
	add_child(BiomeVfx.build_neon_signboard(Vector3(10.2, 3.6, -7.05), Vector2(2.2, 0.75), Color(1.0, 0.722, 0.2)))
	add_child(BiomeVfx.build_neon_signboard(Vector3(-6.4, 3.9, -7.05), Vector2(2.6, 0.85), Color(1.0, 0.18, 0.576)))
	add_child(BiomeVfx.build_neon_signboard(Vector3(-1.95, 4.4, -9.32), Vector2(2.0, 0.7), Color(0.608, 0.231, 1.0)))
	# Cyan neon cone wash through the volumetric fog over the plaza
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(1.6, 2.2, -5.0), 1.8, 4.8, Vector3(10.0, 0.0, -8.0), Color(0.133, 0.96, 0.88), 0.22))
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(-6.4, 2.0, -5.4), 1.5, 4.4, Vector3(8.0, 0.0, 10.0), Color(1.0, 0.18, 0.58), 0.20))

	# South Steam Railway gate (Pelabuhan Data, unlocks after Chapter 1) & North Express platform
	var rail_gate: Node3D = BiomeVfx.build_neon_signboard(Vector3(6.4, 2.6, 7.4), Vector2(2.4, 0.6), Color(1.0, 0.722, 0.2), Vector3(0.0, 180.0, 0.0), false)
	add_child(rail_gate)
	add_interactable(Vector3(6.4, 0.0, 6.4), "to-pelabuhan", "South Railway: Pelabuhan Data", "zone", "pelabuhan_data", {"kind": "flag", "key": "story.bab1.complete"}, "from_district", 1.85, rail_gate, Vector3(6.4, 3.2, 7.2))
	var north_gate: Node3D = BiomeVfx.build_neon_signboard(Vector3(-6.0, 2.6, 7.4), Vector2(2.4, 0.6), Color(0.133, 1.0, 0.898), Vector3(0.0, 180.0, 0.0), false)
	add_child(north_gate)
	add_interactable(Vector3(-6.0, 0.0, 6.4), "to-puncak", "North Express: Puncak Gradien", "zone", "puncak_gradien", {"kind": "flag", "key": "story.bab3.complete"}, "from_district", 1.85, north_gate, Vector3(-6.0, 3.2, 7.2))

	# === DUAL-TIER GPU PARTICLES (PC Ultra counts; scaled to 0.75x / 0.35x / 0.20x per tier) ===
	# Neon dust & electric embers: 110 PC
	var neon_dust: GPUParticles3D = BiomeVfx.build_ambient_particles(Vector3(12.0, 2.6, 6.5), Color(0.25, 1.0, 0.92, 0.55), 55, Vector3(0.05, 0.04, 0.0), 0.04, 0.14, Vector2(0.07, 0.07), 6.0)
	neon_dust.position = Vector3(0.0, 2.4, 0.0)
	add_child(neon_dust)
	var magenta_embers: GPUParticles3D = BiomeVfx.build_ambient_particles(Vector3(12.0, 2.6, 6.5), Color(1.0, 0.25, 0.62, 0.55), 55, Vector3(0.05, 0.05, 0.0), 0.04, 0.14, Vector2(0.07, 0.07), 6.0)
	magenta_embers.position = Vector3(0.0, 2.4, 0.0)
	add_child(magenta_embers)

	# Light urban drizzle slanting with the night wind: 140 PC
	var drizzle: GPUParticles3D = BiomeVfx.build_ambient_particles(Vector3(13.0, 0.5, 8.0), Color(0.72, 0.86, 1.0, 0.32), 140, Vector3(1.4, -9.0, -0.6), 2.0, 3.2, Vector2(0.025, 0.42), 1.2, true, false, true)
	drizzle.position = Vector3(0.0, 7.5, 0.0)
	add_child(drizzle)

	# Street steam vents from gutters: 48 PC split across 2 grates
	for vpos: Vector3 in [Vector3(-4.6, 0.05, 1.2), Vector3(8.2, 0.05, 3.6)]:
		var vent: GPUParticles3D = SteampunkProps.build_steam_vent_particles(Color(0.78, 0.84, 0.95, 0.24), 24)
		vent.position = vpos
		add_child(vent)

	# Burnout aura smoke curling around the Exhausted Draftsman: 24 PC
	var burnout: GPUParticles3D = BiomeVfx.build_ambient_particles(Vector3(0.7, 0.9, 0.7), Color(0.42, 0.18, 0.62, 0.45), 24, Vector3(0.0, 0.18, 0.0), 0.05, 0.2, Vector2(0.28, 0.28), 2.6, false)
	burnout.position = Vector3(4.2, 1.1, 4.1)
	add_child(burnout)

	var void_motes: GPUParticles3D = SteampunkProps.build_dust_motes_particles(Vector3(1.8, 1.6, 2.2), Color(0.76, 0.32, 0.96, 0.52), 10)
	void_motes.position = Vector3(11.6, 1.5, 0.6)
	add_child(void_motes)

	if GameState:
		GameState.state_changed.connect(_refresh_zone_state)
	_refresh_zone_state()


func _build_townhouse(pos: Vector3, sz: Vector3, brick: Material, brass: Material, iron: Material, copper: Material, win_mat: Material) -> void:
	add_solid_box(pos + Vector3(0.0, sz.y * 0.5, 0.0), sz, brick, "Townhouse")
	# Horizontal cornice ledges & iron pilasters
	add_decor_box(pos + Vector3(0.0, sz.y + 0.12, 0.15), Vector3(sz.x + 0.3, 0.26, sz.z + 0.3), iron)
	add_decor_box(pos + Vector3(0.0, 3.3, sz.z * 0.5 + 0.08), Vector3(sz.x, 0.16, 0.18), brass)
	# Glowing arched brass-framed windows
	var count: int = maxi(2, int(sz.x / 3.4))
	for i in count:
		var wx: float = pos.x - sz.x * 0.36 + float(i) * (sz.x * 0.72 / float(maxi(1, count - 1)))
		for wy: float in [2.05, 4.6]:
			if wy + 0.8 < sz.y:
				add_decor_box(Vector3(wx, wy, pos.z + sz.z * 0.5 + 0.06), Vector3(1.18, 1.52, 0.10), iron)
				add_decor_box(Vector3(wx, wy, pos.z + sz.z * 0.5 + 0.11), Vector3(0.92, 1.24, 0.06), win_mat)
				add_decor_box(Vector3(wx, wy - 0.80, pos.z + sz.z * 0.5 + 0.16), Vector3(1.32, 0.10, 0.24), brass)
	# Copper smokestack with rising steam
	var stack: MeshInstance3D = MeshInstance3D.new()
	var scyl: CylinderMesh = CylinderMesh.new()
	scyl.top_radius = 0.28
	scyl.bottom_radius = 0.38
	scyl.height = 2.4
	stack.mesh = scyl
	stack.position = pos + Vector3(sz.x * 0.32, sz.y + 1.1, 0.0)
	stack.material_override = copper
	add_child(stack)
	var steam: GPUParticles3D = SteampunkProps.build_steam_vent_particles(Color(0.75, 0.72, 0.78, 0.22), 10)
	steam.position = stack.position + Vector3(0.0, 1.25, 0.0)
	add_child(steam)


func _build_cog_monument(pos: Vector3, iron: Material, brass: Material, copper: Material) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	add_child(root)
	add_invisible_boundary(pos + Vector3(0.0, 0.8, 0.0), Vector3(3.1, 1.8, 3.1), "CogMonumentCollider")

	# Tiered octagonal iron & brass pedestal
	var b1: MeshInstance3D = MeshInstance3D.new()
	var c1: CylinderMesh = CylinderMesh.new()
	c1.top_radius = 1.65
	c1.bottom_radius = 1.85
	c1.height = 0.32
	c1.radial_segments = 8
	b1.mesh = c1
	b1.position = Vector3(0.0, 0.16, 0.0)
	b1.material_override = iron
	root.add_child(b1)

	var b2: MeshInstance3D = MeshInstance3D.new()
	var c2: CylinderMesh = CylinderMesh.new()
	c2.top_radius = 1.25
	c2.bottom_radius = 1.42
	c2.height = 0.42
	c2.radial_segments = 8
	b2.mesh = c2
	b2.position = Vector3(0.0, 0.52, 0.0)
	b2.material_override = brass
	root.add_child(b2)

	var col: MeshInstance3D = MeshInstance3D.new()
	var cc: CylinderMesh = CylinderMesh.new()
	cc.top_radius = 0.26
	cc.bottom_radius = 0.34
	cc.height = 1.55
	col.mesh = cc
	col.position = Vector3(0.0, 1.35, 0.0)
	col.material_override = copper
	root.add_child(col)

	_gear_big = MeshInstance3D.new()
	var t1: TorusMesh = TorusMesh.new()
	t1.inner_radius = 0.56
	t1.outer_radius = 0.86
	_gear_big.mesh = t1
	_gear_big.position = Vector3(0.0, 1.85, 0.0)
	_gear_big.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_gear_big.material_override = brass
	root.add_child(_gear_big)

	_gear_small = MeshInstance3D.new()
	var t2: TorusMesh = TorusMesh.new()
	t2.inner_radius = 0.30
	t2.outer_radius = 0.52
	_gear_small.mesh = t2
	_gear_small.position = Vector3(0.85, 1.32, 0.0)
	_gear_small.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_gear_small.material_override = copper
	root.add_child(_gear_small)


func _build_marta_stall(pos: Vector3, wood: Material, brass: Material, iron: Material, copper: Material) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = pos
	add_child(root)
	add_invisible_boundary(pos + Vector3(0.0, 0.6, 0.0), Vector3(3.8, 1.2, 1.5), "MartaStallCollider")

	# Counter + brass edge + 4 corner canopy posts
	add_decor_box(Vector3(0.0, 0.55, 0.0), Vector3(3.6, 1.1, 1.3), wood, root)
	add_decor_box(Vector3(0.0, 1.12, 0.0), Vector3(3.75, 0.08, 1.42), brass, root)
	for lx: float in [-1.72, 1.72]:
		for lz: float in [-0.62, 0.62]:
			add_decor_box(Vector3(lx, 1.45, lz), Vector3(0.12, 2.9, 0.12), iron, root)
	# Sloped crimson awning
	var awning: MeshInstance3D = add_decor_box(Vector3(0.0, 2.82, 0.05), Vector3(4.1, 0.14, 2.1), ProceduralMaterials.crimson_valve_metal(), root)
	awning.rotation_degrees = Vector3(10.0, 0.0, 0.0)

	# Compute Cell glowing teal tubes & repair kit box displayed on counter
	var cell_glass: Material = ProceduralMaterials.glowing_glass(Color(0.25, 0.90, 0.78), 2.4, 0.92)
	for cx: float in [-1.1, -0.82, -0.54]:
		var tube: MeshInstance3D = MeshInstance3D.new()
		var tc: CylinderMesh = CylinderMesh.new()
		tc.top_radius = 0.07
		tc.bottom_radius = 0.07
		tc.height = 0.28
		tube.mesh = tc
		tube.position = Vector3(cx, 1.30, 0.22)
		tube.material_override = cell_glass
		root.add_child(tube)
	add_decor_box(Vector3(0.55, 1.29, 0.18), Vector3(0.48, 0.26, 0.34), copper, root)
	var lan: Node3D = SteampunkProps.build_oil_lantern(2.2, 7.5, 0.9)
	lan.position = Vector3(1.35, 1.18, 0.25)
	root.add_child(lan)
	return root


func _build_cellar_archway(pos: Vector3, iron: Material, brass: Material, void_glass: Material) -> Node3D:
	var root: Node3D = Node3D.new()
	root.position = pos
	add_child(root)
	add_decor_box(Vector3(0.0, 1.8, -1.6), Vector3(1.1, 3.6, 0.55), iron, root)
	add_decor_box(Vector3(0.0, 1.8, 1.6), Vector3(1.1, 3.6, 0.55), iron, root)
	add_decor_box(Vector3(0.0, 3.65, 0.0), Vector3(1.2, 0.35, 3.85), iron, root)

	var arch: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.28
	tm.outer_radius = 1.56
	arch.mesh = tm
	arch.position = Vector3(-0.15, 2.35, 0.0)
	arch.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	arch.material_override = brass
	root.add_child(arch)

	add_decor_box(Vector3(0.25, 1.7, 0.0), Vector3(0.22, 3.1, 2.8), void_glass, root)

	# Rotating violet floor rune outside cellar
	var rune: MeshInstance3D = MeshInstance3D.new()
	var rq: QuadMesh = QuadMesh.new()
	rq.size = Vector2(2.6, 2.6)
	rune.mesh = rq
	rune.position = Vector3(-1.55, 0.04, 0.0)
	rune.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	rune.material_override = ProceduralMaterials.circuit_ring(Color(0.75, 0.28, 0.96), -1.1, 2.0)
	root.add_child(rune)

	var vlight: OmniLight3D = OmniLight3D.new()
	vlight.position = Vector3(-1.3, 2.1, 0.0)
	vlight.light_color = Color(0.72, 0.26, 0.96)
	vlight.light_energy = 3.2
	vlight.omni_range = 9.5
	root.add_child(vlight)
	return root


func _build_authority_crate(pos: Vector3, iron: Material, brass: Material, copper: Material) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "AuthorityArchiveCrate"
	root.position = pos
	add_child(root)
	add_invisible_boundary(pos + Vector3(0.0, 0.58, 0.0), Vector3(1.36, 1.18, 1.16), "AuthorityCrateCollider")

	# Riveted Iron body & reinforced brass frame
	add_decor_box(Vector3(0.0, 0.44, 0.0), Vector3(1.18, 0.88, 0.96), iron, root)
	add_decor_box(Vector3(0.0, 0.92, 0.0), Vector3(1.26, 0.12, 1.04), brass, root)
	add_decor_box(Vector3(0.0, 0.05, 0.0), Vector3(1.26, 0.10, 1.04), brass, root)
	for cx: float in [-0.56, 0.56]:
		for cz: float in [-0.45, 0.45]:
			add_decor_box(Vector3(cx, 0.46, cz), Vector3(0.10, 0.92, 0.10), copper, root)

	# Front Authority cipher clasp plate
	add_decor_box(Vector3(0.0, 0.52, 0.50), Vector3(0.36, 0.36, 0.06), brass, root)
	add_decor_box(Vector3(0.0, 0.52, 0.53), Vector3(0.20, 0.20, 0.04), iron, root)

	# Faceted cipher beacon prism & OmniLight3D on crate lid
	_crate_beacon_mat = ProceduralMaterials.glowing_glass(Color(0.86, 0.22, 0.48), 2.8, 0.95)
	var beacon: MeshInstance3D = MeshInstance3D.new()
	var bcyl: CylinderMesh = CylinderMesh.new()
	bcyl.top_radius = 0.08
	bcyl.bottom_radius = 0.14
	bcyl.height = 0.26
	bcyl.radial_segments = 6
	beacon.mesh = bcyl
	beacon.position = Vector3(0.0, 1.11, 0.0)
	beacon.material_override = _crate_beacon_mat
	root.add_child(beacon)

	var collar: MeshInstance3D = MeshInstance3D.new()
	var tc: TorusMesh = TorusMesh.new()
	tc.inner_radius = 0.13
	tc.outer_radius = 0.18
	collar.mesh = tc
	collar.position = Vector3(0.0, 0.99, 0.0)
	collar.material_override = brass
	root.add_child(collar)

	_crate_beacon_light = OmniLight3D.new()
	_crate_beacon_light.position = Vector3(0.0, 1.32, 0.18)
	_crate_beacon_light.light_color = Color(0.86, 0.22, 0.48)
	_crate_beacon_light.light_energy = 1.9
	_crate_beacon_light.omni_range = 4.6
	root.add_child(_crate_beacon_light)
	return root


func _refresh_zone_state() -> void:
	if not GameState:
		return
	var unlocked_syn: Array = GameState.robot.get("unlocked_syntax", []) as Array
	var has_fit_train: bool = unlocked_syn.has("syntax-fit-train-only")
	var opened: bool = bool(GameState.get_flag("story.distrik.authority-crate-opened", false))
	var beacon_col: Color = Color(0.247, 0.92, 0.78) if (has_fit_train or opened) else Color(0.86, 0.22, 0.48)
	if _crate_beacon_mat != null:
		_crate_beacon_mat.albedo_color = beacon_col
		_crate_beacon_mat.emission = beacon_col
	if _crate_beacon_light != null:
		_crate_beacon_light.light_color = beacon_col
		_crate_beacon_light.light_energy = 2.4 if has_fit_train and not opened else (1.2 if opened else 1.9)
	if _authority_crate_prop != null:
		if opened:
			_authority_crate_prop.label = "Authority Archive Crate (Unsealed)"
		elif has_fit_train:
			_authority_crate_prop.label = "Unseal Authority Archive Crate"
		else:
			_authority_crate_prop.label = "Authority Archive Crate"


func _process(delta: float) -> void:
	if _gear_big:
		_gear_big.rotate_z(delta * 0.55)
	if _gear_small:
		_gear_small.rotate_z(-delta * 0.92)
