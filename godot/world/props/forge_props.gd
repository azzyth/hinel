class_name ForgeProps
extends RefCounted

## Compound multi-part industrial iron-forge props for Zone 7 (Benteng Besi).
## Includes the Main Gear Gate, Hidden-Layer Blast Furnaces, Patrol Searchlight Towers,
## Interactive Backpropagation Layer Nodes, Furnace Core Arena, Rising Embers / Falling Ash VFX,
## and the iconic 5-Pioneer "WANTED: DEAD OR ALIVE" ML Legends Authority Poster Wall!

const WANTED_PIONEERS: Array = [
	{"id": "andrew_ng", "name": "ANDREW NG", "alias": "THE COURSE-ARCHITECT", "bounty": "50,000", "glasses": false, "beard": false, "hair": 0, "accent": Color(0.24, 0.72, 0.88)},
	{"id": "yann_lecun", "name": "YANN LECUN", "alias": "THE CONVOLUTIONIST", "bounty": "65,000", "glasses": true, "beard": true, "hair": 1, "accent": Color(0.88, 0.36, 0.24)},
	{"id": "geoffrey_hinton", "name": "GEOFFREY HINTON", "alias": "THE BACKPROP PHANTOM", "bounty": "75,000", "glasses": true, "beard": false, "hair": 2, "accent": Color(0.76, 0.44, 0.94)},
	{"id": "yoshua_bengio", "name": "YOSHUA BENGIO", "alias": "THE SEQUENCE WEAVER", "bounty": "60,000", "glasses": true, "beard": true, "hair": 3, "accent": Color(0.25, 0.86, 0.72)},
	{"id": "fei_fei_li", "name": "FEI-FEI LI", "alias": "THE VISION CURATOR", "bounty": "70,000", "glasses": false, "beard": false, "hair": 4, "accent": Color(0.96, 0.74, 0.28)},
]

static var _poster_mat_cache: Dictionary = {}


static func _mesh(m: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi


static func _box(sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var b: BoxMesh = BoxMesh.new()
	b.size = sz
	return _mesh(b, pos, mat, rot_deg)


static func _cyl(tr: float, br: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = tr
	c.bottom_radius = br
	c.height = h
	c.radial_segments = segs
	return _mesh(c, pos, mat, rot_deg)


static func _torus(ir: float, orad: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var t: TorusMesh = TorusMesh.new()
	t.inner_radius = ir
	t.outer_radius = orad
	return _mesh(t, pos, mat, rot_deg)


static func build_main_gear_gate(pos: Vector3, rot_y_deg: float = 0.0) -> Dictionary:
	## Colossal riveted iron fortress gate flanked by twin interlocking grinding brass/iron gears.
	var root: Node3D = Node3D.new()
	root.name = "MainGearGate"
	root.position = pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var ember_glass: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.33, 0.16), 2.8, 0.94)

	root.add_child(_box(Vector3(1.3, 4.4, 1.0), Vector3(0.0, 2.2, -1.85), iron))
	root.add_child(_box(Vector3(1.3, 4.4, 1.0), Vector3(0.0, 2.2, 1.85), iron))
	root.add_child(_box(Vector3(1.45, 0.85, 4.9), Vector3(0.0, 4.55, 0.0), iron))
	root.add_child(_box(Vector3(0.18, 0.25, 4.5), Vector3(0.68, 4.2, 0.0), brass))

	var gear_a: MeshInstance3D = _torus(0.75, 1.08, Vector3(0.55, 3.6, -1.45), brass, Vector3(0.0, 0.0, 90.0))
	var gear_b: MeshInstance3D = _torus(0.55, 0.82, Vector3(0.55, 3.6, 1.45), copper, Vector3(0.0, 0.0, 90.0))
	root.add_child(gear_a)
	root.add_child(gear_b)

	# Glowing warning ember slits
	root.add_child(_box(Vector3(0.12, 1.8, 0.18), Vector3(0.68, 1.8, -1.85), ember_glass))
	root.add_child(_box(Vector3(0.12, 1.8, 0.18), Vector3(0.68, 1.8, 1.85), ember_glass))

	return {"root": root, "gear_a": gear_a, "gear_b": gear_b}


static func build_blast_furnace_bay(pos: Vector3, phase_off: float = 0.0) -> Node3D:
	## Towering industrial Blast Furnace housing molten orange-red slag grate & iron smokestack.
	var root: Node3D = Node3D.new()
	root.name = "BlastFurnaceBay"
	root.position = pos

	var iron: Material = ProceduralMaterials.forged_iron()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var fire_mat: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.34, 0.14), 3.6, 0.96)

	root.add_child(_box(Vector3(3.4, 4.8, 2.2), Vector3(0.0, 2.4, 0.0), iron))
	root.add_child(_box(Vector3(3.6, 0.25, 2.4), Vector3(0.0, 4.85, 0.0), brass))
	# Recessed glowing furnace firebox mouth with vertical iron grate bars
	root.add_child(_box(Vector3(2.2, 2.0, 0.25), Vector3(0.0, 1.4, 1.05), fire_mat))
	for gx: float in [-0.75, -0.25, 0.25, 0.75]:
		root.add_child(_cyl(0.06, 0.06, 2.1, Vector3(gx, 1.4, 1.22), iron, Vector3.ZERO, 8))
	# Tall copper-iron blast chimney
	root.add_child(_cyl(0.55, 0.78, 3.6, Vector3(0.0, 6.5, -0.2), copper, Vector3.ZERO, 12))
	root.add_child(_torus(0.58, 0.72, Vector3(0.0, 7.8, -0.2), brass))

	var fl: FlickerLight3D = FlickerLight3D.new()
	fl.position = Vector3(0.0, 1.6, 1.9)
	fl.light_color = Color(1.0, 0.33, 0.15)
	fl.base_energy = 3.2
	fl.flicker_amplitude = 0.45
	fl.flicker_speed = 6.2
	fl.omni_range = 10.5
	fl.phase_offset = phase_off
	root.add_child(fl)
	return root


static func build_patrol_searchlight(pos: Vector3) -> Dictionary:
	## Cold blue-white Authority Patrol Searchlight turret sweeping across the smoky iron corridor.
	var root: Node3D = Node3D.new()
	root.name = "PatrolSearchlight"
	root.position = pos

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var lens_mat: Material = ProceduralMaterials.glowing_glass(Color(0.68, 0.84, 1.0), 3.6, 0.96)

	root.add_child(_cyl(0.28, 0.38, 1.4, Vector3(0.0, 0.7, 0.0), iron, Vector3.ZERO, 10))
	var head: Node3D = Node3D.new()
	head.position = Vector3(0.0, 1.45, 0.0)
	root.add_child(head)
	head.add_child(_cyl(0.32, 0.24, 0.72, Vector3(0.0, 0.0, 0.18), iron, Vector3(90.0, 0.0, 0.0), 12))
	head.add_child(_torus(0.28, 0.35, Vector3(0.0, 0.0, 0.52), brass, Vector3(90.0, 0.0, 0.0)))
	head.add_child(_cyl(0.26, 0.26, 0.08, Vector3(0.0, 0.0, 0.52), lens_mat, Vector3(90.0, 0.0, 0.0), 12))

	var spot: SpotLight3D = SpotLight3D.new()
	spot.light_color = Color(0.56, 0.70, 0.85)
	spot.light_energy = 6.5
	spot.spot_range = 24.0
	spot.spot_angle = 22.0
	spot.rotation_degrees = Vector3(-34.0, 180.0, 0.0)
	head.add_child(spot)

	var cone: Node3D = BiomeVfx.build_god_ray_shaft(
		Vector3(0.0, -3.0, 4.6),
		2.0,
		10.5,
		Vector3(-56.0, 0.0, 0.0),
		Color(0.62, 0.78, 0.96),
		0.24
	)
	head.add_child(cone)

	return {"root": root, "head": head}


static func build_backprop_layer_node(pos: Vector3, layer_idx: int, node_name: String) -> Dictionary:
	## Interactive Neural Layer Node pedestal for the Reverse-Order Backpropagation puzzle (3 -> 2 -> 1).
	var root: Node3D = Node3D.new()
	root.name = node_name
	root.position = pos

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()

	root.add_child(_cyl(0.58, 0.74, 0.45, Vector3(0.0, 0.225, 0.0), iron, Vector3.ZERO, 8))
	root.add_child(_cyl(0.22, 0.28, 1.15, Vector3(0.0, 1.0, 0.0), copper, Vector3.ZERO, 10))
	# Number of stacked brass rings visually encodes Layer 1 / Layer 2 / Layer 3!
	for ri in layer_idx:
		root.add_child(_torus(0.26, 0.34, Vector3(0.0, 0.65 + float(ri) * 0.26, 0.0), brass))

	var rotor: Node3D = Node3D.new()
	rotor.position = Vector3(0.0, 2.05, 0.0)
	root.add_child(rotor)
	rotor.add_child(_torus(0.42, 0.49, Vector3.ZERO, brass, Vector3(90.0, 0.0, 0.0)))

	var core_mat: StandardMaterial3D = ProceduralMaterials.glowing_glass(Color(1.0, 0.32, 0.16), 3.0, 0.94)
	var orb: SphereMesh = SphereMesh.new()
	orb.radius = 0.26
	orb.height = 0.52
	rotor.add_child(_mesh(orb, Vector3.ZERO, core_mat))

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 2.1, 0.25)
	light.light_color = Color(1.0, 0.32, 0.16)
	light.light_energy = 2.4
	light.omni_range = 7.2
	root.add_child(light)

	return {"root": root, "rotor": rotor, "core_mat": core_mat, "light": light}


static func build_wanted_poster_wall(pos: Vector3) -> Node3D:
	## Authority Iron Bulletin Wall displaying 5 weathered "WANTED: DEAD OR ALIVE" posters
	## of iconic ML Pioneers: Andrew Ng, Yann LeCun, Geoffrey Hinton, Yoshua Bengio, and Fei-Fei Li!
	var root: Node3D = Node3D.new()
	root.name = "AuthorityWantedWall"
	root.position = pos

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var crimson: Material = ProceduralMaterials.crimson_valve_metal()

	# Riveted iron authority noticeboard backing + top crimson authority header bar
	root.add_child(_box(Vector3(6.8, 2.55, 0.22), Vector3(0.0, 1.95, 0.0), iron))
	root.add_child(_box(Vector3(7.0, 0.16, 0.30), Vector3(0.0, 3.24, 0.04), brass))
	root.add_child(_box(Vector3(7.0, 0.16, 0.30), Vector3(0.0, 0.68, 0.04), brass))
	root.add_child(_box(Vector3(4.2, 0.32, 0.26), Vector3(0.0, 3.48, 0.06), crimson))

	# Mount all 5 distinct weathered parchment Wanted Posters side-by-side with slight organic tilt
	for i in WANTED_PIONEERS.size():
		var pinfo: Dictionary = WANTED_PIONEERS[i] as Dictionary
		var px: float = -2.52 + float(i) * 1.26
		var py: float = 1.96 + (0.06 if i % 2 == 0 else -0.05)
		var tilt: float = -3.2 + float(i) * 1.5
		var poster: MeshInstance3D = MeshInstance3D.new()
		var pq: QuadMesh = QuadMesh.new()
		pq.size = Vector2(1.06, 1.58)
		poster.mesh = pq
		poster.position = Vector3(px, py, 0.14)
		poster.rotation_degrees = Vector3(0.0, 0.0, tilt)
		poster.material_override = _make_wanted_poster_material(pinfo, i)
		root.add_child(poster)

		# Brass tack pin at top center of each poster
		root.add_child(_cyl(0.04, 0.04, 0.06, Vector3(px, py + 0.72, 0.16), brass, Vector3(90.0, 0.0, 0.0), 8))

	# Overhead caged security lamp illuminating the 5 Wanted Posters
	var wall_lamp: Node3D = SteampunkProps.build_oil_lantern(2.8, 9.0, 2.3)
	wall_lamp.position = Vector3(0.0, 3.35, 0.52)
	root.add_child(wall_lamp)
	return root


static func _make_wanted_poster_material(pinfo: Dictionary, idx: int) -> StandardMaterial3D:
	var pid: String = str(pinfo.get("id", "ml_%d" % idx))
	if _poster_mat_cache.has(pid):
		return _poster_mat_cache[pid] as StandardMaterial3D

	var w: int = 128
	var h: int = 192
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var ink: Color = Color(0.14, 0.10, 0.08, 1.0)
	var crimson_ink: Color = Color(0.66, 0.12, 0.10, 1.0)
	var accent: Color = pinfo.get("accent", Color(0.8, 0.6, 0.3)) as Color

	# Aged scorched parchment background with corner grime & iron border
	for y in h:
		for x in w:
			var n: float = Rng.random_at(4100 + idx * 97, y * w + x) * 0.06
			var edge_d: float = minf(minf(float(x), float(w - 1 - x)), minf(float(y), float(h - 1 - y)))
			var scorch: float = clampf(1.0 - edge_d / 14.0, 0.0, 1.0) * 0.22
			var col: Color = Color(
				clampf(0.84 - scorch - n, 0.2, 1.0),
				clampf(0.75 - scorch * 1.1 - n, 0.2, 1.0),
				clampf(0.58 - scorch * 1.2 - n, 0.15, 1.0),
				1.0
			)
			if edge_d >= 5.0 and edge_d <= 7.0:
				col = ink
			img.set_pixel(x, y, col)

	# Bold top "WANTED" crimson banner & "DEAD OR ALIVE" sub-bar
	_fill_rect(img, 12, 12, 116, 30, crimson_ink)
	_fill_rect(img, 20, 18, 108, 24, Color(0.92, 0.84, 0.66, 1.0)) # stylized WANTED text bar
	_fill_rect(img, 18, 34, 110, 42, ink) # DEAD OR ALIVE ribbon

	# Framed portrait engraving box (x: 18..110, y: 48..134)
	_fill_rect(img, 18, 48, 110, 134, ink)
	_fill_rect(img, 22, 52, 106, 130, Color(0.74, 0.66, 0.52, 1.0).lerp(accent, 0.16))

	# Distinct woodcut bust silhouette per ML pioneer (shoulders, head, hair style, glasses, beard)
	var coat_col: Color = Color(0.18, 0.15, 0.14, 1.0).lerp(accent * 0.45, 0.35)
	_fill_rect(img, 32, 108, 96, 130, coat_col) # shoulders / jacket
	_fill_rect(img, 54, 98, 74, 112, Color(0.76, 0.62, 0.48, 1.0)) # neck
	_fill_circle(img, 64, 82, 19, Color(0.84, 0.70, 0.55, 1.0)) # head

	var hair_style: int = int(pinfo.get("hair", 0))
	var hair_col: Color = Color(0.14, 0.11, 0.10, 1.0) if (hair_style == 0 or hair_style == 4) else Color(0.56, 0.54, 0.52, 1.0)
	match hair_style:
		0: # Andrew Ng — neat short dark side-part
			_fill_rect(img, 45, 60, 83, 72, hair_col)
		1: # Yann LeCun — swept silver-grey crown
			_fill_rect(img, 44, 58, 84, 72, hair_col)
		2: # Geoffrey Hinton — classic scholarly silver hair
			_fill_rect(img, 43, 59, 85, 71, hair_col)
			_fill_rect(img, 43, 70, 48, 82, hair_col)
			_fill_rect(img, 80, 70, 85, 82, hair_col)
		3: # Yoshua Bengio — fuller wavy grey-brown hair
			_fill_rect(img, 42, 57, 86, 74, Color(0.36, 0.33, 0.31, 1.0))
		_: # Fei-Fei Li — shoulder-length dark hair framing face
			_fill_rect(img, 42, 58, 86, 74, hair_col)
			_fill_rect(img, 40, 72, 48, 112, hair_col)
			_fill_rect(img, 80, 72, 88, 112, hair_col)

	# Eyes & optional glasses / beard
	_fill_rect(img, 54, 80, 59, 84, ink)
	_fill_rect(img, 69, 80, 74, 84, ink)
	if bool(pinfo.get("glasses", false)):
		_fill_rect(img, 50, 77, 62, 87, ink)
		_fill_rect(img, 52, 79, 60, 85, Color(0.86, 0.88, 0.90, 1.0))
		_fill_rect(img, 66, 77, 78, 87, ink)
		_fill_rect(img, 68, 79, 76, 85, Color(0.86, 0.88, 0.90, 1.0))
		_fill_rect(img, 62, 81, 66, 83, ink)
	if bool(pinfo.get("beard", false)):
		_fill_rect(img, 50, 91, 78, 102, hair_col)
	else:
		_fill_rect(img, 57, 93, 71, 95, ink)

	# Lower name plate, bounty strip & crimson wax Authority seal
	_fill_rect(img, 16, 142, 112, 152, ink)
	_fill_rect(img, 24, 158, 104, 168, crimson_ink)
	_fill_rect(img, 20, 174, 88, 180, ink)
	_fill_circle(img, 102, 172, 9, crimson_ink)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.86
	mat.metallic = 0.02
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 0.14
	_poster_mat_cache[pid] = mat
	return mat


static func _fill_rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(maxi(0, y0), mini(h, y1)):
		for x in range(maxi(0, x0), mini(w, x1)):
			img.set_pixel(x, y, col)


static func _fill_circle(img: Image, cx: int, cy: int, rad: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var r2: int = rad * rad
	for y in range(maxi(0, cy - rad), mini(h, cy + rad + 1)):
		for x in range(maxi(0, cx - rad), mini(w, cx + rad + 1)):
			var dx: int = x - cx
			var dy: int = y - cy
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, col)


static func build_rising_embers_particles(box_extents: Vector3, count: int = 1000) -> GPUParticles3D:
	## Incandescent rising furnace embers & sparks swirling upward in thermal updraft!
	var p: GPUParticles3D = GPUParticles3D.new()
	p.name = "RisingFurnaceEmbers"
	p.amount = count
	p.lifetime = 3.8
	p.preprocess = 1.8

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box_extents
	pm.direction = Vector3(0.25, 1.0, -0.35)
	pm.spread = 35.0
	pm.gravity = Vector3(0.45, 1.65, -0.45)
	pm.initial_velocity_min = 0.85
	pm.initial_velocity_max = 2.4
	pm.scale_min = 0.55
	pm.scale_max = 1.25

	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 0.85, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.86, 0.36, 1.0),
		Color(1.0, 0.40, 0.14, 0.95),
		Color(0.85, 0.18, 0.10, 0.55),
		Color(0.35, 0.08, 0.06, 0.0),
	])
	var gtex: GradientTexture1D = GradientTexture1D.new()
	gtex.gradient = grad
	pm.color_ramp = gtex
	p.process_material = pm

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = BiomeVfx._make_glow_dot_texture()
	quad.material = mat
	p.draw_pass_1 = quad
	return p
