class_name WorldMapDiorama3D
extends Node3D

## Live 3D Miniature Steampunk World Map Diorama rendered inside WorldMapUI's SubViewport.
## Built 100% from HINEL's real 3D procedural props, shaders, and zone landmarks (zero AI images!).
## Exposes exact 3D anchor coordinates for all 8 regions so HUD pins track the 3D miniature world.

const REGION_POSITIONS: Dictionary = {
	"bengkel_hinel": Vector3(-7.4, 0.45, -3.1),
	"distrik_kuningan": Vector3(-3.6, 0.45, -1.9),
	"ruang_mental": Vector3(0.0, 0.15, 0.2),
	"pelabuhan_data": Vector3(-5.0, 0.30, 3.1),
	"jalur_kabut_akar": Vector3(-1.7, 0.32, 3.6),
	"hutan_keputusan": Vector3(1.6, 0.40, 3.8),
	"jalur_lereng_angin": Vector3(2.7, 0.66, 0.65),
	"puncak_gradien": Vector3(3.6, 0.90, -2.5),
	"jalur_abu_besi": Vector3(5.2, 0.68, -0.15),
	"benteng_besi": Vector3(6.6, 0.45, 2.2),
	"jalur_celah_frontal": Vector3(6.0, 0.85, -1.6),
	"pusat_frontal": Vector3(7.2, 1.05, -3.3),
}

const ROUTE_LINKS: Array = [
	["bengkel_hinel", "distrik_kuningan", "pipe"],
	["distrik_kuningan", "ruang_mental", "rift"],
	["distrik_kuningan", "pelabuhan_data", "rail"],
	["distrik_kuningan", "puncak_gradien", "rail"],
	["pelabuhan_data", "jalur_kabut_akar", "pipe"],
	["jalur_kabut_akar", "hutan_keputusan", "pipe"],
	["ruang_mental", "hutan_keputusan", "pipe"],
	["hutan_keputusan", "jalur_lereng_angin", "pipe"],
	["jalur_lereng_angin", "puncak_gradien", "pipe"],
	["hutan_keputusan", "benteng_besi", "rail"],
	["puncak_gradien", "jalur_abu_besi", "rail"],
	["jalur_abu_besi", "benteng_besi", "rail"],
	["puncak_gradien", "jalur_celah_frontal", "rift"],
	["benteng_besi", "jalur_celah_frontal", "rift"],
	["jalur_celah_frontal", "pusat_frontal", "rift"],
]

var map_camera: Camera3D = null

var _spin_nodes: Array[Node3D] = []
var _bob_nodes: Array[Node3D] = []
var _beacon: Node3D = null
var _select_ring: MeshInstance3D = null
var _t: float = 0.0


func _ready() -> void:
	_setup_lighting_and_camera()
	_build_ocean_and_continent()
	_build_route_connections()
	_build_all_8_miniature_landmarks()
	_build_active_markers()
	_build_sub_map_orbs()


func _setup_lighting_and_camera() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.90, 0.72)
	sun.light_energy = 1.25
	sun.shadow_enabled = false
	add_child(sun)

	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25.0, 140.0, 0.0)
	fill.light_color = Color(0.35, 0.78, 0.74)
	fill.light_energy = 0.52
	add_child(fill)

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.085, 0.125, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.34, 0.36, 0.44)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.22
	env.glow_hdr_threshold = 1.05

	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)

	map_camera = Camera3D.new()
	map_camera.name = "DioramaMapCamera"
	map_camera.fov = 38.0
	map_camera.position = Vector3(0.1, 14.5, 12.6)
	map_camera.look_at_from_position(map_camera.position, Vector3(0.1, 0.2, 0.25), Vector3.UP)
	map_camera.current = true
	add_child(map_camera)


func _build_ocean_and_continent() -> void:
	# Animated coastal teal sea encircling the continent
	var sea: MeshInstance3D = MeshInstance3D.new()
	var splane: PlaneMesh = PlaneMesh.new()
	splane.size = Vector2(36.0, 24.0)
	splane.subdivide_width = 24
	splane.subdivide_depth = 16
	sea.mesh = splane
	sea.position = Vector3(0.0, -0.35, 0.0)
	var sea_mat: ShaderMaterial = ProceduralMaterials.coastal_ocean(0.0)
	sea_mat.set_shader_parameter("leakage_level", 0.25)
	sea_mat.set_shader_parameter("wave_height", 0.06)
	sea.material_override = sea_mat
	add_child(sea)

	# Stylized sculpted brass-framed landmass islands per biome cluster
	var land_moss: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.26, 0.38, 0.24), Color(0.18, 0.29, 0.18), Color(0.22, 0.54, 0.26), 0.72, 0.8
	)
	var land_city: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.32, 0.27, 0.23), Color(0.22, 0.19, 0.17), Color(0.42, 0.35, 0.26), 0.55, 0.9
	)
	var land_snow: Material = AlpineProps.snow_rock_material()
	var land_iron: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.22, 0.17, 0.17), Color(0.15, 0.12, 0.12), Color(0.36, 0.18, 0.14), 0.45, 0.9
	)
	var land_void: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.16, 0.08, 0.26), Color(0.10, 0.04, 0.18), Color(0.58, 0.22, 0.86), 0.40, 1.0
	)
	var brass: Material = ProceduralMaterials.brushed_brass()

	# Continent foundation plates
	_add_island_disc(Vector3(-7.4, -0.05, -3.1), 2.5, 0.75, land_moss, 7)      # Bengkel Valley
	_add_island_disc(Vector3(-3.6, -0.05, -1.9), 3.1, 0.80, land_city, 8)      # Distrik Kuningan
	_add_island_disc(Vector3(-5.0, -0.10, 3.1), 2.4, 0.65, land_city, 7)       # Pelabuhan Data
	_add_island_disc(Vector3(1.6, -0.05, 3.8), 3.2, 0.75, land_moss, 8)        # Hutan Keputusan
	_add_island_disc(Vector3(3.6, 0.15, -2.5), 3.0, 1.25, land_snow, 7)        # Puncak Gradien Ridge
	_add_island_disc(Vector3(6.6, -0.05, 2.2), 2.5, 0.80, land_iron, 7)        # Benteng Besi Isle
	_add_island_disc(Vector3(0.0, -0.22, 0.2), 2.5, 0.45, land_void, 6)        # Ruang Mental Chasm
	_add_island_disc(Vector3(7.2, 0.25, -3.3), 2.3, 0.95, land_void, 6)        # Pusat Frontal Rift

	# Decorative steampunk brass compass rose at bottom-left ocean corner
	var compass: Node3D = Node3D.new()
	compass.position = Vector3(-9.2, -0.18, 4.4)
	add_child(compass)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.05
	tm.outer_radius = 1.22
	ring.mesh = tm
	ring.material_override = brass
	compass.add_child(ring)
	for ai in 4:
		var needle: MeshInstance3D = MeshInstance3D.new()
		var nb: BoxMesh = BoxMesh.new()
		nb.size = Vector3(0.16, 0.08, 2.1)
		needle.mesh = nb
		needle.rotation_degrees = Vector3(0.0, float(ai) * 45.0, 0.0)
		needle.material_override = brass
		compass.add_child(needle)
	_spin_nodes.append(compass)


func _add_island_disc(pos: Vector3, radius: float, height: float, mat: Material, segs: int) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius * 0.88
	cyl.bottom_radius = radius * 1.08
	cyl.height = height
	cyl.radial_segments = segs
	mi.mesh = cyl
	mi.position = pos
	mi.material_override = mat
	add_child(mi)


func _build_route_connections() -> void:
	var pipe_mat: Material = ProceduralMaterials.glowing_glass(Color(0.247, 0.88, 0.76), 1.9, 0.92)
	var rail_mat: Material = ProceduralMaterials.brushed_brass()
	var rift_mat: Material = ProceduralMaterials.glowing_glass(Color(0.84, 0.34, 1.0), 2.2, 0.90)

	for link: Array in ROUTE_LINKS:
		var p0: Vector3 = (REGION_POSITIONS[str(link[0])] as Vector3) + Vector3(0.0, -0.05, 0.0)
		var p1: Vector3 = (REGION_POSITIONS[str(link[1])] as Vector3) + Vector3(0.0, -0.05, 0.0)
		var kind: String = str(link[2])
		var mat: Material = pipe_mat if kind == "pipe" else (rift_mat if kind == "rift" else rail_mat)
		var vec: Vector3 = p1 - p0
		var dist: float = vec.length()
		if dist < 0.05:
			continue
		var seg: MeshInstance3D = MeshInstance3D.new()
		var c: CylinderMesh = CylinderMesh.new()
		c.top_radius = 0.075 if kind != "rail" else 0.09
		c.bottom_radius = c.top_radius
		c.height = dist
		c.radial_segments = 6
		seg.mesh = c
		seg.material_override = mat
		var up_dir: Vector3 = vec.normalized()
		var ref_axis: Vector3 = Vector3.RIGHT if absf(up_dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
		var right_axis: Vector3 = ref_axis.cross(up_dir).normalized()
		var fwd_axis: Vector3 = up_dir.cross(right_axis).normalized()
		seg.transform = Transform3D(Basis(right_axis, up_dir, fwd_axis), (p0 + p1) * 0.5)
		add_child(seg)


func _build_all_8_miniature_landmarks() -> void:
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var iron: Material = ProceduralMaterials.forged_iron()
	var brick: Material = ProceduralMaterials.brick_wall(0.5)
	var amber: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.80, 0.34), 2.6, 0.96)
	var cyan: Material = ProceduralMaterials.glowing_glass(Color(0.14, 1.0, 0.88), 2.8, 0.96)
	var magenta: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.20, 0.60), 2.8, 0.96)

	# 1. Bengkel HINEL — Miniature Warm Steampunk Atelier + Oil Lantern + Teal Window
	var p_bengkel: Vector3 = REGION_POSITIONS["bengkel_hinel"] as Vector3
	var bengkel: Node3D = Node3D.new()
	bengkel.position = p_bengkel
	add_child(bengkel)
	_mini_box(bengkel, Vector3(1.5, 1.0, 1.1), Vector3(0.0, 0.5, 0.0), brick)
	_mini_box(bengkel, Vector3(1.65, 0.22, 1.25), Vector3(0.0, 1.08, 0.0), copper)
	_mini_cyl(bengkel, 0.14, 0.18, 0.9, Vector3(0.45, 1.45, -0.2), copper)
	_mini_box(bengkel, Vector3(0.45, 0.42, 0.12), Vector3(-0.25, 0.48, 0.56), amber)
	_mini_box(bengkel, Vector3(0.38, 0.38, 0.12), Vector3(0.35, 0.48, 0.56), cyan)

	# 2. Distrik Kuningan — Miniature Steampunk-Neon Townhouses + Clock Tower + Rotating Brass Cog
	var p_distrik: Vector3 = REGION_POSITIONS["distrik_kuningan"] as Vector3
	var distrik: Node3D = Node3D.new()
	distrik.position = p_distrik
	add_child(distrik)
	_mini_box(distrik, Vector3(0.95, 1.85, 0.95), Vector3(0.0, 0.92, -0.2), brick)
	_mini_cyl(distrik, 0.12, 0.55, 0.75, Vector3(0.0, 2.2, -0.2), brass)
	_mini_box(distrik, Vector3(0.85, 1.25, 0.85), Vector3(-1.05, 0.62, 0.15), brick)
	_mini_box(distrik, Vector3(0.85, 1.35, 0.85), Vector3(1.05, 0.68, 0.15), brick)
	_mini_box(distrik, Vector3(0.75, 0.14, 0.12), Vector3(-1.05, 1.05, 0.62), magenta)
	_mini_box(distrik, Vector3(0.75, 0.14, 0.12), Vector3(1.05, 1.05, 0.62), cyan)
	var cog: MeshInstance3D = MeshInstance3D.new()
	var ctm: TorusMesh = TorusMesh.new()
	ctm.inner_radius = 0.28
	ctm.outer_radius = 0.42
	cog.mesh = ctm
	cog.position = Vector3(0.0, 0.55, 0.72)
	cog.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	cog.material_override = brass
	distrik.add_child(cog)
	_spin_nodes.append(cog)

	# 3. Ruang Mental — Miniature Hovering Violet/Teal Crystal Void Chasm
	var p_mental: Vector3 = REGION_POSITIONS["ruang_mental"] as Vector3
	var mental: Node3D = Node3D.new()
	mental.position = p_mental
	add_child(mental)
	var mental_ring: MeshInstance3D = MeshInstance3D.new()
	var mrq: QuadMesh = QuadMesh.new()
	mrq.size = Vector2(2.6, 2.6)
	mental_ring.mesh = mrq
	mental_ring.position = Vector3(0.0, 0.08, 0.0)
	mental_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mental_ring.material_override = ProceduralMaterials.circuit_ring(Color(0.80, 0.30, 1.0), -1.1, 2.2)
	mental.add_child(mental_ring)
	var cube_cluster: Node3D = Node3D.new()
	cube_cluster.position = Vector3(0.0, 0.72, 0.0)
	mental.add_child(cube_cluster)
	_mini_box(cube_cluster, Vector3(0.72, 0.72, 0.72), Vector3.ZERO, ProceduralMaterials.glowing_glass(Color(0.76, 0.28, 0.98), 2.4, 0.92), Vector3(24.0, 35.0, 18.0))
	_bob_nodes.append(cube_cluster)
	_spin_nodes.append(cube_cluster)

	# 4. Pelabuhan Data — Miniature Real HarborProps Steamer + Lighthouse + Outflow Pipes
	var p_pelabuhan: Vector3 = REGION_POSITIONS["pelabuhan_data"] as Vector3
	var harbor_mini: Node3D = Node3D.new()
	harbor_mini.position = p_pelabuhan
	add_child(harbor_mini)
	var steamer: Node3D = HarborProps.build_ironclad_steamer(Vector3(0.95, 0.0, 0.55))["root"] as Node3D
	steamer.scale = Vector3(0.24, 0.24, 0.24)
	steamer.rotation_degrees = Vector3(0.0, -25.0, 0.0)
	harbor_mini.add_child(steamer)
	var lh: Node3D = HarborProps.build_lighthouse(Vector3(-0.9, 0.0, -0.4))["root"] as Node3D
	lh.scale = Vector3(0.20, 0.20, 0.20)
	harbor_mini.add_child(lh)
	_mini_cyl(harbor_mini, 0.14, 0.14, 0.95, Vector3(-0.2, 0.18, 0.75), cyan, Vector3(72.0, 0.0, 0.0))
	_mini_cyl(harbor_mini, 0.14, 0.14, 0.95, Vector3(0.22, 0.18, 0.75), cyan, Vector3(72.0, 0.0, 0.0))

	# 5. Hutan Keputusan — Miniature Real ForestProps Clockwork Emerald Trees
	var p_hutan: Vector3 = REGION_POSITIONS["hutan_keputusan"] as Vector3
	var forest_mini: Node3D = Node3D.new()
	forest_mini.position = p_hutan
	add_child(forest_mini)
	for td: Array in [[Vector3(0.0, 0.0, -0.25), 0.34, 11], [Vector3(-1.05, 0.0, 0.35), 0.25, 22], [Vector3(1.05, 0.0, 0.35), 0.25, 33]]:
		var tp: Dictionary = ForestProps.build_clockwork_tree(td[0] as Vector3, float(td[1]), int(td[2]))
		forest_mini.add_child(tp["root"] as Node3D)

	# 6. Puncak Gradien — Miniature Snow Peaks + Real AlpineProps Brass Observatory
	var p_puncak: Vector3 = REGION_POSITIONS["puncak_gradien"] as Vector3
	var alpine_mini: Node3D = Node3D.new()
	alpine_mini.position = p_puncak
	add_child(alpine_mini)
	_mini_cyl(alpine_mini, 0.12, 1.35, 2.2, Vector3(-0.55, 0.95, -0.55), AlpineProps.snow_rock_material())
	var obs_pack: Dictionary = AlpineProps.build_brass_observatory(Vector3(0.65, 0.05, 0.35))
	var obs_root: Node3D = obs_pack["root"] as Node3D
	obs_root.scale = Vector3(0.24, 0.24, 0.24)
	alpine_mini.add_child(obs_root)
	_spin_nodes.append(obs_pack["dome"] as Node3D)

	# 7. Benteng Besi — Miniature Iron Citadel + Real ForgeProps Blast Furnace
	var p_benteng: Vector3 = REGION_POSITIONS["benteng_besi"] as Vector3
	var forge_mini: Node3D = Node3D.new()
	forge_mini.position = p_benteng
	add_child(forge_mini)
	var fb: Node3D = ForgeProps.build_blast_furnace_bay(Vector3(0.0, 0.0, -0.2), 0.0)
	fb.scale = Vector3(0.32, 0.32, 0.32)
	forge_mini.add_child(fb)
	for cx: float in [-0.95, 0.95]:
		_mini_box(forge_mini, Vector3(0.55, 1.15, 0.55), Vector3(cx, 0.55, 0.45), iron)
		_mini_box(forge_mini, Vector3(0.62, 0.14, 0.62), Vector3(cx, 1.16, 0.45), brass)

	# 8. Pusat Frontal — Miniature Real SingularityProps Rotating Gyroscope Core!
	var p_pusat: Vector3 = REGION_POSITIONS["pusat_frontal"] as Vector3
	var core_pack: Dictionary = SingularityProps.build_singularity_core_monument(p_pusat)
	var core_root: Node3D = core_pack["root"] as Node3D
	core_root.scale = Vector3(0.38, 0.38, 0.38)
	add_child(core_root)
	_spin_nodes.append(core_pack["outer_ring"] as Node3D)
	_spin_nodes.append(core_pack["inner_ring"] as Node3D)


func _build_active_markers() -> void:
	# Glowing golden compass beacon hovering above the player's current region
	_beacon = Node3D.new()
	_beacon.name = "CurrentRegionBeacon"
	var beam_mat: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.86, 0.28), 3.4, 0.88)
	_mini_cyl(_beacon, 0.02, 0.34, 0.85, Vector3(0.0, 2.2, 0.0), beam_mat)
	_mini_cyl(_beacon, 0.34, 0.02, 0.85, Vector3(0.0, 3.05, 0.0), beam_mat)
	add_child(_beacon)
	_bob_nodes.append(_beacon)

	# Rotating selection highlight ring around inspected region
	_select_ring = MeshInstance3D.new()
	var sq: QuadMesh = QuadMesh.new()
	sq.size = Vector2(3.4, 3.4)
	_select_ring.mesh = sq
	_select_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_select_ring.material_override = ProceduralMaterials.circuit_ring(Color(1.0, 0.94, 0.62), 1.2, 2.2)
	add_child(_select_ring)


## Small brass orbs circling each region, one per sub-map.
func _game_db() -> ContentDB:
	# looked up by path so headless test scripts can compile this class without autoloads
	var gs: Node = get_node_or_null("/root/GameState")
	return gs.get("db") as ContentDB if gs != null else null


func _build_sub_map_orbs() -> void:
	var db: ContentDB = _game_db()
	if db == null:
		return
	var orb_mat: Material = ProceduralMaterials.glowing_glass(Color(0.42, 0.96, 0.9), 2.4, 0.9)
	var counts: Dictionary = {}
	for z_var: Variant in db.zones:
		var z: Dictionary = z_var as Dictionary
		var parent: String = str(z.get("parent_zone", ""))
		if parent.is_empty() or not REGION_POSITIONS.has(parent):
			continue
		var i: int = int(counts.get(parent, 0))
		counts[parent] = i + 1
		var at: Vector3 = (REGION_POSITIONS[parent] as Vector3) + Vector3(-1.35 if i % 2 == 0 else 1.35, 0.35, 0.85)
		_mini_cyl(self, 0.02, 0.2, 0.22, at + Vector3(0.0, 0.11, 0.0), orb_mat)
		_mini_cyl(self, 0.2, 0.02, 0.22, at + Vector3(0.0, -0.11, 0.0), orb_mat)


func set_markers(current_zone_id: String, selected_zone_id: String) -> void:
	var db: ContentDB = _game_db()
	if db != null:
		current_zone_id = str(db.get_zone(current_zone_id).get("parent_zone", current_zone_id))
		selected_zone_id = str(db.get_zone(selected_zone_id).get("parent_zone", selected_zone_id))
	if _beacon != null and REGION_POSITIONS.has(current_zone_id):
		var cp: Vector3 = REGION_POSITIONS[current_zone_id] as Vector3
		_beacon.position = Vector3(cp.x, cp.y, cp.z)
	if _select_ring != null and REGION_POSITIONS.has(selected_zone_id):
		var sp: Vector3 = REGION_POSITIONS[selected_zone_id] as Vector3
		_select_ring.position = Vector3(sp.x, sp.y + 0.14, sp.z)


func get_region_world_pos(zone_id: String) -> Vector3:
	return (REGION_POSITIONS.get(zone_id, Vector3.ZERO) as Vector3) + Vector3(0.0, 1.45, 0.0)


func _mini_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)


func _mini_cyl(parent: Node3D, tr: float, br: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = tr
	c.bottom_radius = br
	c.height = h
	c.radial_segments = 8
	mi.mesh = c
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)


func _process(delta: float) -> void:
	_t += delta
	for i in _spin_nodes.size():
		var n: Node3D = _spin_nodes[i]
		if is_instance_valid(n):
			n.rotate_y(delta * (0.65 if i % 2 == 0 else -0.85))
	for j in _bob_nodes.size():
		var b: Node3D = _bob_nodes[j]
		if is_instance_valid(b):
			b.position.y += sin(_t * 2.5 + float(j)) * delta * 0.18
