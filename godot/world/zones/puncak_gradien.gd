class_name ZonePuncakGradien
extends ZoneBase

## Zone 6: Puncak Gradien (Chapter 4 — Crisp Alpine Sunset & Wind Shear).
## Features snow-capped terraced mountain contours, low-angle golden-peach sunset lighting,
## colossal mountain backdrop in alpine aerial perspective, Brass Observatory with revolving dome
## & wind-reactive anemometer, Local Minimum Basin vs Global Minimum Summit, 3 Gradient Calibration
## Gyro-Pylons (Learning Rate, Momentum, L2 Regularization), and diagonal driving snow + wind ribbons.

const PYLON_DEFS: Array = [
	{
		"key": "puzzle.puncak.lr_tuned",
		"name": "Step Size Damper (LR)",
		"pos": Vector3(-7.6, 0.0, -2.4),
		"lesson": "Learning rate damped: steps stopped overshooting across the canyon walls.",
	},
	{
		"key": "puzzle.puncak.momentum_engaged",
		"name": "Momentum Flywheel",
		"pos": Vector3(-4.5, 0.0, 2.6),
		"lesson": "Momentum engaged: rolling inertia carried descent right out of the Local Minimum Basin.",
	},
	{
		"key": "puzzle.puncak.ridge_regularized",
		"name": "L2 Ridge Stabilizer",
		"pos": Vector3(3.4, 0.0, 3.2),
		"lesson": "L2 penalty active: sharp cliff weights smoothed into a stable bowl.",
	},
]

var _obs_dome: Node3D = null
var _obs_vane: Node3D = null
var _pylons: Dictionary = {}
var _summit_ring: MeshInstance3D = null
var _benteng_glow: MeshInstance3D = null
var _pusat_rift_ring: MeshInstance3D = null
var _t: float = 0.0


func _ready() -> void:
	zone_id = "puncak_gradien"
	zone_title = "Puncak Gradien"
	zone_subtitle = "Alpine Sunset Contours · Wind Shear & Brass Observatory"
	camera_bounds_xz = Rect2(-11.0, -4.6, 22.0, 8.2)
	spawn_points = {
		"default": Vector3(-11.8, 0.0, 2.0),
		"from_district": Vector3(-11.2, 0.0, -3.4),
		"from_hutan": Vector3(-11.8, 0.0, 2.0),
		"from_benteng": Vector3(11.6, 0.0, 4.2),
		"from_pusat": Vector3(11.8, 0.0, -3.8),
	}

	setup_steampunk_environment(
		Color(0.118, 0.302, 0.482),
		Color(0.44, 0.50, 0.66),
		0.72,
		Color(0.56, 0.66, 0.80),
		0.016,
		Color(1.0, 0.78, 0.52),
		1.25,
		Vector3(-20.0, -58.0, 0.0)
	)

	var ground_mat: Material = ProceduralMaterials.alpine_contour_snow()
	var rock_mat: Material = AlpineProps.snow_rock_material()
	var iron_mat: Material = ProceduralMaterials.forged_iron()
	var brass_mat: Material = ProceduralMaterials.brushed_brass()

	# === TERRACED ALPINE SNOW & CONTOUR LOSS-LANDSCAPE FLOOR (34 x 18 m) ===
	add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(34.0, 1.0, 18.0), ground_mat, "AlpineContourFloor")
	add_solid_box(Vector3(0.0, 1.5, -8.8), Vector3(34.0, 4.0, 2.2), rock_mat, "NorthRidgeCliff")
	add_invisible_boundary(Vector3(0.0, 1.2, 7.6), Vector3(34.0, 2.6, 0.5), "SouthCliffGuard")
	add_invisible_boundary(Vector3(-16.4, 1.2, 0.0), Vector3(0.5, 2.6, 18.0), "WestRidgeGuard")
	add_invisible_boundary(Vector3(16.4, 1.2, 0.0), Vector3(0.5, 2.6, 18.0), "EastRidgeGuard")

	# Colossal snow-capped alpine peaks in distant aerial haze
	add_child(AlpineProps.build_mountain_crag_backdrop())

	# Terraced snow-capped contour stone steps flanking the north observatory ridge
	for bx: float in [-11.5, -5.2, 5.2, 11.8]:
		add_decor_box(Vector3(bx, 0.55, -7.2), Vector3(4.2, 1.1, 1.6), rock_mat)

	# === LANDMARK 1: CONTOUR ARCH BRIDGE (WEST-SOUTH -> HUTAN KEPUTUSAN) & NORTH EXPRESS -> DISTRIK ===
	var bridge_gate: Node3D = AlpineProps.build_contour_arch_bridge(Vector3(-15.2, 0.0, 2.0), 0.0)
	add_child(bridge_gate)
	add_interactable(
		Vector3(-13.4, 0.0, 2.0),
		"back-hutan",
		"3-Tier Ascent: Jalur Lereng Angin",
		"zone",
		"jalur_lereng_angin",
		{},
		"from_puncak",
		2.0,
		bridge_gate,
		Vector3(-14.6, 2.8, 2.0)
	)

	# === CHAPTER 4 NPC: WARDEN KAELEN ===
	var kaelen_npc: NpcBillboard = NpcBillboard.new()
	kaelen_npc.name = "NpcKaelenWarden"
	kaelen_npc.position = Vector3(-9.6, 0.0, 2.2)
	kaelen_npc.sprite_sheet_path = "npc-kaelen-warden"
	kaelen_npc.set("npc_style", "kaelen")
	add_child(kaelen_npc)
	add_interactable(
		Vector3(-9.6, 0.0, 3.2),
		"puncak-kaelen-intro",
		"Confront Warden Kaelen",
		"dialogue",
		"puncak-kaelen-intro",
		{"kind": "not", "condition": {"kind": "flag", "key": "story.bab4.kaelen-met"}},
		"default",
		1.9,
		kaelen_npc,
		Vector3(-9.6, 2.35, 2.2)
	)

	# === CHAPTER 4 MID-BOSS: OVERSHOOT-STAG ===
	var stag_effigy: Node3D = Node3D.new()
	stag_effigy.name = "OvershootStagEffigy"
	stag_effigy.position = Vector3(-2.6, 0.0, -1.8)
	add_child(stag_effigy)
	var stag_orb: Node3D = Node3D.new()
	stag_orb.position = Vector3(0.0, 2.0, 0.0)
	stag_effigy.add_child(stag_orb)
	EnemyActor3D.build_overshoot_stag_visual(stag_effigy, stag_orb, 0.017)
	add_interactable(
		Vector3(-2.6, 0.0, -0.4),
		"boss-overshoot-stag",
		"Confront Overshoot-Stag",
		"dialogue",
		"puncak-overshoot-intro",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "story.bab4.kaelen-met"},
				{"kind": "not", "condition": {"kind": "flag", "key": "story.bab4.stag-defeated"}},
			],
		},
		"default",
		2.05,
		stag_effigy,
		Vector3(-2.6, 2.8, -1.8)
	)

	# === PIONEER NOTE #3: [DESCENT LEDGER] (Andrew Ng withheld until Ch.5 WANTED wall) ===
	var note3_pillar: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(2.8, 0.0, -4.2), Color(0.42, 0.78, 1.0), 1.9)
	add_child(note3_pillar)
	add_interactable(
		Vector3(2.8, 0.0, -2.8),
		"pioneer-note-3",
		"Inspect Survey Page",
		"dialogue",
		"puncak-pioneer-note-3",
		{},
		"default",
		1.85,
		note3_pillar,
		Vector3(2.8, 2.1, -4.2)
	)

	# === CHAPTER 4 BOSS: VANISHING-GRADIENT WRAITH ===
	var wraith_effigy: Node3D = Node3D.new()
	wraith_effigy.name = "VanishingWraithEffigy"
	wraith_effigy.position = Vector3(8.8, 0.0, -1.4)
	add_child(wraith_effigy)
	var wr_orb: Node3D = Node3D.new()
	wr_orb.position = Vector3(0.0, 2.2, 0.0)
	wraith_effigy.add_child(wr_orb)
	EnemyActor3D.build_vanishing_wraith_visual(wraith_effigy, wr_orb, 0.022)
	add_interactable(
		Vector3(8.8, 0.0, 0.2),
		"boss-vanishing-wraith",
		"Confront Vanishing-Gradient Wraith",
		"dialogue",
		"puncak-wraith-intro",
		{
			"kind": "all",
			"conditions": [
				{"kind": "flag", "key": "story.bab4.stag-defeated"},
				{"kind": "not", "condition": {"kind": "flag", "key": "story.bab4.wraith-defeated"}},
			],
		},
		"default",
		2.15,
		wraith_effigy,
		Vector3(8.8, 2.9, -1.4)
	)

	var express_arch: Node3D = AlpineProps.build_contour_arch_bridge(Vector3(-15.2, 0.0, -3.4), 0.0)
	add_child(express_arch)
	add_decor_box(Vector3(-14.2, 0.08, -3.4), Vector3(2.8, 0.12, 1.3), iron_mat)
	add_interactable(
		Vector3(-13.4, 0.0, -3.4),
		"back-district",
		"North Express: Distrik Kuningan",
		"zone",
		"distrik_kuningan",
		{},
		"from_puncak",
		2.0,
		express_arch,
		Vector3(-14.6, 2.8, -3.4)
	)

	# === LANDMARK 2: BRASS OBSERVATORY STATION (NORTH-CENTER) ===
	var obs_pack: Dictionary = AlpineProps.build_brass_observatory(Vector3(0.0, 0.0, -5.8))
	var obs_root: Node3D = obs_pack["root"] as Node3D
	_obs_dome = obs_pack["dome"] as Node3D
	_obs_vane = obs_pack["vane"] as Node3D
	add_child(obs_root)
	add_invisible_boundary(Vector3(0.0, 1.8, -5.8), Vector3(6.6, 3.6, 5.6), "ObservatoryCollider")

	# === LANDMARK 3: LOCAL MINIMUM BASIN & 3 GRADIENT CALIBRATION GYRO-PYLONS ===
	var basin: Node3D = AlpineProps.build_local_minimum_basin(Vector3(-4.5, 0.0, 2.6))
	add_child(basin)
	add_interactable(
		Vector3(-4.5, 0.0, 0.4),
		"basin-note",
		"Inspect Local Minimum Basin",
		"dialogue",
		"puncak-basin-note",
		{},
		"default",
		1.85,
		basin,
		Vector3(-4.5, 1.8, 2.6)
	)

	for pdef_var: Variant in PYLON_DEFS:
		var pdef: Dictionary = pdef_var as Dictionary
		var pkey: String = str(pdef["key"])
		var pname: String = str(pdef["name"])
		var ppos: Vector3 = pdef["pos"] as Vector3
		var plesson: String = str(pdef["lesson"])
		var ppack: Dictionary = AlpineProps.build_gradient_gyro_pylon(ppos, pkey.replace(".", "_"))
		var proot: Node3D = ppack["root"] as Node3D
		add_child(proot)
		var prop: InteractableProp = add_interactable(
			ppos + Vector3(0.0, 0.0, 1.15 if ppos.z < 0.0 else -1.15),
			pkey,
			"Tune " + pname,
			"custom",
			pkey,
			{},
			"default",
			1.95,
			proot,
			ppos + Vector3(0.0, 2.5, 0.0)
		)
		prop.triggered.connect(func(_p: InteractableProp) -> void:
			_on_pylon_activated(pkey, pname, plesson)
		)
		ppack["prop"] = prop
		_pylons[pkey] = ppack

	# === LANDMARK 4: GLOBAL MINIMUM OBSERVATION SUMMIT (EAST-CENTER) ===
	var summit_dais: MeshInstance3D = MeshInstance3D.new()
	var sq: QuadMesh = QuadMesh.new()
	sq.size = Vector2(5.6, 4.8)
	summit_dais.mesh = sq
	summit_dais.position = Vector3(6.5, 0.02, -2.5)
	summit_dais.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	summit_dais.material_override = ProceduralMaterials.energy_crystal_tile(
		Color(0.20, 0.25, 0.34), Color(0.247, 0.88, 0.80), 0.9
	)
	add_child(summit_dais)

	_summit_ring = MeshInstance3D.new()
	var srq: QuadMesh = QuadMesh.new()
	srq.size = Vector2(3.5, 3.5)
	_summit_ring.mesh = srq
	_summit_ring.position = Vector3(6.5, 0.05, -2.5)
	_summit_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_summit_ring.material_override = ProceduralMaterials.circuit_ring(Color(1.0, 0.80, 0.45), 0.85, 2.0)
	add_child(_summit_ring)

	var summit_pillar: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(6.5, 0.0, -4.6), Color(0.247, 0.92, 0.82), 2.6)
	add_child(summit_pillar)
	add_interactable(
		Vector3(6.5, 0.0, -1.8),
		"observatory-summit",
		"Log Global Minimum Convergence",
		"dialogue",
		"puncak-observatory-summit",
		{"kind": "flag", "key": "puzzle.puncak.global_min_found"},
		"default",
		2.15,
		summit_pillar,
		Vector3(6.5, 2.8, -4.2)
	)

	# === LANDMARK 5: EAST EXITS -> BENTENG BESI (SOUTH-EAST) & PUSAT FRONTAL RIFT (NORTH-EAST) ===
	var benteng_gate: Node3D = AlpineProps.build_contour_arch_bridge(Vector3(15.2, 0.0, 4.2), 180.0)
	add_child(benteng_gate)
	_benteng_glow = add_decor_box(
		Vector3(15.0, 1.8, 4.2),
		Vector3(0.18, 3.1, 2.5),
		ProceduralMaterials.glowing_glass(Color(1.0, 0.40, 0.20), 2.4, 0.78)
	)
	add_interactable(
		Vector3(13.5, 0.0, 4.2),
		"to-benteng",
		"3-Tier Descent: Jalur Abu Besi",
		"zone",
		"jalur_abu_besi",
		{"kind": "flag", "key": "story.bab4.complete"},
		"from_puncak",
		2.0,
		benteng_gate,
		Vector3(14.5, 2.8, 4.2)
	)

	var rift_pillar: Node3D = BiomeVfx.build_kaanul_crystal_pillar(Vector3(14.2, 0.0, -3.8), Color(0.92, 0.30, 1.0), 2.8)
	add_child(rift_pillar)
	_pusat_rift_ring = MeshInstance3D.new()
	var prq: QuadMesh = QuadMesh.new()
	prq.size = Vector2(2.8, 2.8)
	_pusat_rift_ring.mesh = prq
	_pusat_rift_ring.position = Vector3(13.0, 0.05, -3.8)
	_pusat_rift_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_pusat_rift_ring.material_override = ProceduralMaterials.circuit_ring(Color(0.92, 0.30, 1.0), -1.15, 2.2)
	add_child(_pusat_rift_ring)
	add_decor_box(Vector3(14.4, 0.08, -3.8), Vector3(1.6, 0.12, 1.6), brass_mat)
	add_interactable(
		Vector3(12.8, 0.0, -3.8),
		"to-pusat",
		"3-Tier Approach: Jalur Celah Frontal",
		"zone",
		"jalur_celah_frontal",
		{"kind": "flag", "key": "story.bab5.complete"},
		"from_puncak",
		2.0,
		rift_pillar,
		Vector3(14.0, 2.9, -3.8)
	)

	# === LOW-ANGLE GOLDEN-PEACH SUNSET GOD-RAYS ===
	var sun_col: Color = Color(1.0, 0.82, 0.62)
	for gr: Array in [
		[Vector3(-9.5, 3.2, -1.8), 2.4, 9.5, Vector3(12.0, 0.0, -52.0), 0.30],
		[Vector3(-1.5, 3.8, -2.5), 2.8, 10.2, Vector3(12.0, 0.0, -54.0), 0.34],
		[Vector3(6.2, 3.6, -2.2), 2.6, 9.8, Vector3(12.0, 0.0, -50.0), 0.32],
		[Vector3(11.8, 3.2, 1.2), 2.0, 8.8, Vector3(10.0, 0.0, -48.0), 0.28],
	]:
		add_child(BiomeVfx.build_god_ray_shaft(gr[0] as Vector3, float(gr[1]), float(gr[2]), gr[3] as Vector3, sun_col, float(gr[4])))

	# === DUAL-TIER ALPINE WIND SHEAR & SNOW PARTICLES (PC Ultra -> Mobile Lite 0.20x) ===
	# 1. Diagonal Driving Snow Flurries: 1400 PC Ultra / 280 Mobile Lite
	var snow: GPUParticles3D = AlpineProps.build_driving_snow_particles(Vector3(17.0, 4.5, 8.5), 1400)
	snow.position = Vector3(-2.5, 4.6, 0.0)
	add_child(snow)

	# 2. Ground Snow Drift Wisps skimming terraced floor: 420 PC Ultra / 84 Mobile Lite
	var drift: GPUParticles3D = BiomeVfx.build_ambient_particles(
		Vector3(15.5, 0.45, 7.2),
		Color(0.90, 0.94, 1.0, 0.26),
		420,
		Vector3(2.4, 0.06, -0.5),
		1.2,
		2.8,
		Vector2(0.65, 0.32),
		2.8,
		false
	)
	drift.position = Vector3(-2.0, 0.35, 0.0)
	add_child(drift)

	# 3. Cold White Wind Ribbons visualizing strong alpine shear: 180 PC Ultra / 36 Mobile Lite
	var ribbons: GPUParticles3D = ForestProps.build_wind_ribbon_particles(Vector3(15.0, 2.8, 7.5), 180)
	ribbons.position = Vector3(-3.0, 2.6, 0.0)
	add_child(ribbons)

	if GameState:
		GameState.state_changed.connect(_sync_alpine_state)
	_sync_alpine_state()


func _on_pylon_activated(flag_key: String, pylon_name: String, lesson_msg: String) -> void:
	if not GameState:
		return
	if bool(GameState.get_flag(flag_key, false)):
		GameState.emit_notice("%s is already locked in." % pylon_name)
		return

	GameState.set_flag(flag_key, true)
	var ppack: Dictionary = _pylons.get(flag_key, {}) as Dictionary
	var gyro: Node3D = ppack.get("gyro", null) as Node3D
	if gyro != null and DisplayServer.get_name() != "headless":
		var tw: Tween = create_tween()
		tw.tween_property(gyro, "rotation_degrees:y", gyro.rotation_degrees.y + 360.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	GameState.emit_notice(lesson_msg)
	_check_all_pylons_tuned()


func _check_all_pylons_tuned() -> void:
	if not GameState:
		return
	if get_tuned_pylon_count() >= PYLON_DEFS.size() and not bool(GameState.get_flag("puzzle.puncak.global_min_found", false)):
		GameState.set_flag("puzzle.puncak.global_min_found", true)
		GameState.unlock_codex("momentum-minima")
		if not bool(GameState.get_flag("puzzle.puncak.rewarded", false)):
			GameState.set_flag("puzzle.puncak.rewarded", true)
			GameState.add_scrap(35)
			GameState.player["insight"] = int(GameState.player.get("insight", 0)) + 1
			GameState.state_changed.emit()
		GameState.emit_notice("Gradient converged on the Global Minimum (+35 Scrap, +1 Insight)! Log results at the East Summit.")


func get_tuned_pylon_count() -> int:
	if not GameState:
		return 0
	var c: int = 0
	for pdef_var: Variant in PYLON_DEFS:
		if bool(GameState.get_flag(str((pdef_var as Dictionary)["key"]), false)):
			c += 1
	return c


func _sync_alpine_state() -> void:
	for pdef_var: Variant in PYLON_DEFS:
		var pdef: Dictionary = pdef_var as Dictionary
		var pkey: String = str(pdef["key"])
		var pname: String = str(pdef["name"])
		var tuned: bool = bool(GameState.get_flag(pkey, false)) if GameState else false
		var ppack: Dictionary = _pylons.get(pkey, {}) as Dictionary
		if ppack.is_empty():
			continue
		var cmat: StandardMaterial3D = ppack.get("core_mat", null) as StandardMaterial3D
		var light: OmniLight3D = ppack.get("light", null) as OmniLight3D
		var prop: InteractableProp = ppack.get("prop", null) as InteractableProp
		var col: Color = Color(0.247, 0.92, 0.82) if tuned else Color(1.0, 0.54, 0.22)
		if cmat != null:
			cmat.albedo_color = col
			cmat.emission = col
		if light != null:
			light.light_color = col
		if prop != null:
			prop.label = ("%s (Locked)" % pname) if tuned else ("Tune " + pname)

	var converged: bool = bool(GameState.get_flag("puzzle.puncak.global_min_found", false)) if GameState else false
	var bab4_done: bool = bool(GameState.get_flag("story.bab4.complete", false)) if GameState else false
	var bab5_done: bool = bool(GameState.get_flag("story.bab5.complete", false)) if GameState else false
	if _summit_ring != null:
		_summit_ring.visible = converged
	if _benteng_glow != null:
		_benteng_glow.visible = bab4_done
	if _pusat_rift_ring != null:
		_pusat_rift_ring.visible = bab5_done


func _process(delta: float) -> void:
	_t += delta
	var wind_now: float = 1.5
	var atmo: Node = get_node_or_null("/root/BiomeAtmosphereManager")
	if atmo != null:
		wind_now = maxf(0.4, float(atmo.get("current_wind_strength")))
	if _obs_dome != null:
		_obs_dome.rotation_degrees.y = sin(_t * 0.24) * 34.0
	if _obs_vane != null:
		_obs_vane.rotate_y(delta * (2.6 + wind_now * 2.2))
	for pkey_var: Variant in _pylons.keys():
		var ppack: Dictionary = _pylons[pkey_var] as Dictionary
		var gyro: Node3D = ppack.get("gyro", null) as Node3D
		if gyro != null:
			gyro.rotate_y(delta * 1.1)
			gyro.position.y = 2.1 + sin(_t * 2.2 + float(str(pkey_var).length())) * 0.08
