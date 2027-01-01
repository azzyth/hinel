class_name ZoneBengkelHinel
extends ZoneBase

## Zone 1: Bengkel HINEL — Overhauled HD-2D Steampunk Workshop.
## Uses procedural Wood Planks, Brick & Baseboard, Brushed Brass/Oxidized Copper PBR shaders,
## compound multi-part hero props, overhead chandelier + wall sconces (ZERO center poles!),
## 3-point warm-brass vs. cortex-teal lighting, and dust/steam GPUParticles3D.


func _ready() -> void:
	zone_id = "bengkel_hinel"
	zone_title = "Bengkel HINEL"
	zone_subtitle = "Hinel Danka's Workshop · ML Workbench & Calibration Hub"
	# Tight camera bounds so viewport fills with warm workshop architecture (zero empty bottom bar!)
	camera_bounds_xz = Rect2(-2.2, -1.8, 4.4, 2.8)
	spawn_points = {
		"default": Vector3(-0.6, 0.0, 1.8),
		"from_district": Vector3(5.1, 0.0, 0.9),
	}

	setup_steampunk_environment(
		Color(0.065, 0.052, 0.044),
		Color(0.36, 0.28, 0.24),
		0.62,
		Color(0.18, 0.14, 0.11),
		0.018,
		Color(0.96, 0.78, 0.56),
		0.72,
		Vector3(-38.0, -48.0, 0.0)
	)

	var floor_mat: Material = ProceduralMaterials.wood_planks(Vector2(7.5, 5.0))
	var wall_mat: Material = ProceduralMaterials.brick_wall(0.85)
	var beam_wood: Material = ProceduralMaterials.textured_wood(Color(0.20, 0.125, 0.075), 0.8)
	var iron_mat: Material = ProceduralMaterials.forged_iron()
	var brass_mat: Material = ProceduralMaterials.brushed_brass()

	# Textured Wood Plank Floor & Aged Brick + Baseboard Walls (15 x 10 m)
	add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(15.6, 1.0, 10.6), floor_mat, "WorkshopFloor")
	add_solid_box(Vector3(0.0, 2.6, -5.0), Vector3(15.6, 5.2, 0.5), wall_mat, "NorthWall")
	add_solid_box(Vector3(-7.6, 2.6, 0.0), Vector3(0.5, 5.2, 10.6), wall_mat, "WestWall")
	add_solid_box(Vector3(7.6, 2.6, 0.0), Vector3(0.5, 5.2, 10.6), wall_mat, "EastWall")
	# Invisible south collision boundary (zero foreground obstruction!)
	add_invisible_boundary(Vector3(0.0, 1.2, 4.9), Vector3(15.6, 2.6, 0.4), "SouthBoundary")

	# Architectural vertical timber/iron support columns & upper wall cornice
	for bx: float in [-7.2, -2.5, 2.5, 7.2]:
		add_decor_box(Vector3(bx, 2.5, -4.68), Vector3(0.32, 5.0, 0.26), beam_wood)
		add_decor_box(Vector3(bx, 0.12, -4.62), Vector3(0.40, 0.24, 0.34), iron_mat)
		add_decor_box(Vector3(bx, 4.35, -4.62), Vector3(0.38, 0.18, 0.32), brass_mat)

	# Overhead roof timber rafters (flanking sides so Chalkboard stays 100% clear!) & steam pipe
	for rx: float in [-5.8, 5.8]:
		add_decor_box(Vector3(rx, 4.75, -0.5), Vector3(0.28, 0.30, 9.6), beam_wood)
	var pipe_north: Node3D = SteampunkProps.build_wall_pipe_with_valve(14.6)
	pipe_north.position = Vector3(0.0, 3.85, -4.55)
	add_child(pipe_north)

	# Worn woven steampunk rug centered on the workshop floor
	var rug_mesh: MeshInstance3D = MeshInstance3D.new()
	var rug_quad: QuadMesh = QuadMesh.new()
	rug_quad.size = Vector2(5.2, 3.4)
	rug_mesh.mesh = rug_quad
	rug_mesh.position = Vector3(-0.3, 0.015, 1.35)
	rug_mesh.rotation_degrees = Vector3(-90.0, 2.0, 0.0)
	rug_mesh.material_override = ProceduralMaterials.woven_rug()
	add_child(rug_mesh)

	# === HERO MULTI-PART PROPS ===

	# 1. ML Workbench (west-north) — 4 legs, brass plate, CRT oscilloscope, books, oil bottle, mini 3D hologram
	var wb: Node3D = SteampunkProps.build_ml_workbench()
	wb.position = Vector3(-4.55, 0.0, -2.55)
	add_child(wb)
	add_invisible_boundary(Vector3(-4.55, 0.6, -2.55), Vector3(3.3, 1.2, 1.5), "MLWorkbenchCollider")
	add_interactable(Vector3(-4.55, 0.0, -1.05), "ml-workbench", "ML Workbench", "workbench", "training-sim", {}, "default", 1.85, wb, Vector3(-4.55, 2.15, -2.55))

	# 2. Curriculum Chalkboard (north wall) — procedural loss curve + scatter plot + decision boundary!
	var cb: Node3D = SteampunkProps.build_chalkboard()
	cb.position = Vector3(0.0, 2.35, -4.72)
	add_child(cb)
	add_interactable(Vector3(0.0, 0.0, -3.55), "curriculum-board", "Curriculum Map", "dialogue", "curriculum-bab1", {}, "default", 1.85, cb, Vector3(0.0, 3.15, -4.55))
	add_interactable(Vector3(0.0, 0.0, -2.55), "epilogue-reflect", "Reflect on the Journey", "dialogue", "pusat-epilogue-return", {"kind": "flag", "key": "story.finale.complete"}, "default", 1.85, cb, Vector3(0.0, 3.65, -4.55))

	# 3. Calibration Bay (center-east) — octagonal tiered brass/iron platform, rotating teal circuit ring, 2 arched patch cables
	var bay: Node3D = SteampunkProps.build_calibration_bay()
	bay.position = Vector3(2.55, 0.0, -1.75)
	add_child(bay)
	add_interactable(Vector3(2.55, 0.0, -0.35), "calibration-bay", "Calibration Bay", "dialogue", "hinel0-brief", {}, "default", 1.95, bay, Vector3(2.55, 1.95, -1.75))

	# 4. Save Station (north-east) — side table, open leather notebook, inkwell, flickering #FFD24A oil lantern
	var save_st: Node3D = SteampunkProps.build_save_station()
	save_st.position = Vector3(5.65, 0.0, -3.45)
	add_child(save_st)
	add_invisible_boundary(Vector3(5.65, 0.5, -3.45), Vector3(1.5, 1.0, 1.1), "SaveDeskCollider")
	add_interactable(Vector3(5.65, 0.0, -2.15), "save-notebook", "Save Notebook", "save", "", {}, "default", 1.85, save_st, Vector3(5.65, 1.85, -3.45))

	# 5. Arched Exit Door to Brass District (east wall) + warm dusk sunset spill
	var door: Node3D = SteampunkProps.build_district_door()
	door.position = Vector3(7.28, 0.0, 0.9)
	add_child(door)
	add_interactable(Vector3(6.05, 0.0, 0.9), "to-district", "Brass District", "zone", "distrik_kuningan", {}, "from_workshop", 1.95, door, Vector3(6.85, 2.35, 0.9))

	# === SET DRESSING & CLUTTER ===
	var rack: Node3D = SteampunkProps.build_tool_rack()
	rack.position = Vector3(-4.85, 2.15, -4.70)
	add_child(rack)
	tag_clutter_lod(rack)

	var crates_sw: Node3D = SteampunkProps.build_crate_cluster()
	crates_sw.position = Vector3(-6.35, 0.0, 2.25)
	add_child(crates_sw)
	tag_clutter_lod(crates_sw)
	add_invisible_boundary(Vector3(-6.0, 0.6, 2.3), Vector3(2.1, 1.4, 1.4), "CratesColliderSW")

	var crates_nw: Node3D = SteampunkProps.build_crate_cluster()
	crates_nw.position = Vector3(-6.45, 0.0, -3.75)
	crates_nw.scale = Vector3(0.75, 0.75, 0.75)
	add_child(crates_nw)
	tag_clutter_lod(crates_nw)

	# === 3-POINT STEAMPUNK LIGHTING (ZERO CENTER OBSTRUCTING POLES!) ===
	# Overhead Ceiling Chandelier (Key Light #FFD24A, high & forward so chalkboard is unobstructed!)
	var chandelier: Node3D = SteampunkProps.build_hanging_chandelier(3.4, 13.0)
	chandelier.position = Vector3(-0.3, 4.65, 2.05)
	add_child(chandelier)

	# Wall Sconces on North & West Walls (warm key fills)
	var sc_nw: Node3D = SteampunkProps.build_wall_sconce(1.9, 8.0, 0.5)
	sc_nw.position = Vector3(-2.5, 2.75, -4.68)
	add_child(sc_nw)

	var sc_ne: Node3D = SteampunkProps.build_wall_sconce(1.9, 8.0, 2.1)
	sc_ne.position = Vector3(2.5, 2.75, -4.68)
	add_child(sc_ne)

	var sc_w: Node3D = SteampunkProps.build_wall_sconce(1.6, 7.5, 3.4)
	sc_w.position = Vector3(-7.28, 2.7, 0.2)
	sc_w.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	add_child(sc_w)

	# === BIOME ATMOSPHERE: Warm Amber Atelier ===
	# Sunlit back-left window with wind-swaying valley branches + diagonal golden god-rays over the workbench
	var sun_window: Node3D = BiomeVfx.build_workshop_window_foliage(Vector3(-5.2, 3.0, -4.72))
	add_child(sun_window)
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(-4.3, 2.2, -2.9), 1.6, 5.6, Vector3(18.0, 0.0, -34.0), Color(1.0, 0.886, 0.6), 0.38))
	add_child(BiomeVfx.build_god_ray_shaft(Vector3(-2.6, 2.3, -2.4), 1.1, 5.0, Vector3(16.0, 0.0, -30.0), Color(1.0, 0.886, 0.6), 0.26))

	# Kaanul-style crystal pillars flanking the Calibration Bay
	add_child(BiomeVfx.build_kaanul_crystal_pillar(Vector3(4.35, 0.0, -2.75), Color(0.247, 0.88, 0.75), 1.7))
	add_child(BiomeVfx.build_kaanul_crystal_pillar(Vector3(0.85, 0.0, -2.85), Color(0.247, 0.88, 0.75), 1.5))

	# === DUAL-TIER GPU PARTICLES (PC Ultra counts; BiomeAtmosphereManager scales per tier) ===
	# Golden sunbeam dust: 350 PC / ~70 Mobile Lite
	var dust: GPUParticles3D = BiomeVfx.build_ambient_particles(Vector3(6.2, 1.9, 4.0), Color(1.0, 0.88, 0.55, 0.42), 350, Vector3(0.02, 0.03, 0.0), 0.03, 0.10, Vector2(0.08, 0.08), 7.0)
	dust.position = Vector3(-0.5, 2.1, 0.0)
	add_child(dust)

	# Pipe valve steam hiss: 180 PC / ~36 Mobile Lite
	var steam: GPUParticles3D = SteampunkProps.build_steam_vent_particles(Color(0.86, 0.90, 0.92, 0.20), 180)
	steam.position = Vector3(-3.2, 3.72, -4.32)
	add_child(steam)

	# Teal data micro-sparks orbiting the ML Workbench hologram: 90 PC / ~18 Mobile Lite
	var data_sparks: GPUParticles3D = BiomeVfx.build_ambient_particles(Vector3(0.7, 0.4, 0.5), Color(0.25, 0.95, 0.80, 0.85), 90, Vector3(0.0, 0.08, 0.0), 0.05, 0.16, Vector2(0.05, 0.05), 2.4)
	data_sparks.position = Vector3(-4.07, 1.62, -2.41)
	add_child(data_sparks)
