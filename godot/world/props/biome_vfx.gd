class_name BiomeVfx
extends RefCounted

## Reusable Biome Atmospheric VFX & Architectural Prop Factory for HINEL.
## Provides diagonal volumetric God-Ray shafts, Kaanul crystal pillars, Steampunk-Neon signage,
## Dual-Tier GPUParticles3D presets (golden dust, neon embers, rain drizzle, steam vents,
## chalk math glyphs, counter-flowing void sparks), and wind-swaying foliage clusters.

static var _glyph_tex_cache: Texture2D = null
static var _streak_tex_cache: Texture2D = null
static var _glow_dot_cache: Texture2D = null


static func _make_glow_dot_texture() -> Texture2D:
	if _glow_dot_cache != null:
		return _glow_dot_cache
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.55), Color(1.0, 1.0, 1.0, 0.0)])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	_glow_dot_cache = tex
	return tex


static func _make_rain_streak_texture() -> Texture2D:
	if _streak_tex_cache != null:
		return _streak_tex_cache
	var w: int = 8
	var h: int = 32
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var vy: float = sin(float(y) / float(h - 1) * PI)
		for x in w:
			var vx: float = 1.0 - absf((float(x) / float(w - 1)) * 2.0 - 1.0)
			var a: float = pow(clampf(vx, 0.0, 1.0), 1.8) * pow(clampf(vy, 0.0, 1.0), 0.7)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_streak_tex_cache = ImageTexture.create_from_image(img)
	return _streak_tex_cache


static func _make_chalk_glyph_texture() -> Texture2D:
	if _glyph_tex_cache != null:
		return _glyph_tex_cache
	var sz: int = 32
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var c: Color = Color(0.95, 0.92, 1.0, 0.95)
	# Draw crisp Sigma-like math glyph for drifting Mind Realm particles
	for x in range(7, 25):
		img.set_pixel(x, 6, c)
		img.set_pixel(x, 7, c)
		img.set_pixel(x, 24, c)
		img.set_pixel(x, 25, c)
	for i in range(0, 10):
		img.set_pixel(8 + i, 7 + i, c)
		img.set_pixel(9 + i, 7 + i, c)
		img.set_pixel(17 - i, 16 + i, c)
		img.set_pixel(18 - i, 16 + i, c)
	_glyph_tex_cache = ImageTexture.create_from_image(img)
	return _glyph_tex_cache


static func build_god_ray_shaft(
	pos: Vector3,
	width: float,
	length: float,
	rot_deg: Vector3,
	col: Color = Color(1.0, 0.89, 0.60),
	opacity: float = 0.34
) -> Node3D:
	## Crossed diagonal volumetric sunbeam planes using god_ray_shaft.gdshader.
	## Tagged in group "god_ray_shaft" so BiomeAtmosphereManager updates tint & Mobile opacity live.
	var root: Node3D = Node3D.new()
	root.name = "GodRayShaft"
	root.position = pos
	root.rotation_degrees = rot_deg

	var mat: ShaderMaterial = ProceduralMaterials.god_ray_shaft(col, opacity)
	for angle_y: float in [0.0, 58.0]:
		var mi: MeshInstance3D = MeshInstance3D.new()
		var q: QuadMesh = QuadMesh.new()
		q.size = Vector2(width, length)
		mi.mesh = q
		mi.rotation_degrees = Vector3(0.0, angle_y, 0.0)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("god_ray_shaft")
		root.add_child(mi)
	return root


static func build_kaanul_crystal_pillar(pos: Vector3, crystal_col: Color = Color(0.247, 0.88, 0.78), height: float = 2.4) -> Node3D:
	## Indivisible Kaanul-inspired bevelled stone plinth cradling a glowing faceted crystal core.
	var root: Node3D = Node3D.new()
	root.name = "KaanulCrystalPillar"
	root.position = pos

	var stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.20, 0.22, 0.26), Color(0.14, 0.15, 0.19), Color(0.24, 0.78, 0.68), 0.0, 1.1
	)
	var brass: Material = ProceduralMaterials.brushed_brass()
	var crystal_mat: Material = ProceduralMaterials.glowing_glass(crystal_col, 2.8, 0.92)

	# Stepped stone pedestal
	var b1: MeshInstance3D = MeshInstance3D.new()
	var c1: CylinderMesh = CylinderMesh.new()
	c1.top_radius = 0.42
	c1.bottom_radius = 0.54
	c1.height = 0.45
	c1.radial_segments = 6
	b1.mesh = c1
	b1.position = Vector3(0.0, 0.225, 0.0)
	b1.material_override = stone
	root.add_child(b1)

	# Upper stone cap bracket
	var b2: MeshInstance3D = MeshInstance3D.new()
	var c2: CylinderMesh = CylinderMesh.new()
	c2.top_radius = 0.36
	c2.bottom_radius = 0.28
	c2.height = 0.30
	c2.radial_segments = 6
	b2.mesh = c2
	b2.position = Vector3(0.0, height - 0.15, 0.0)
	b2.material_override = stone
	root.add_child(b2)

	# Faceted hexagonal crystal core
	var crys: MeshInstance3D = MeshInstance3D.new()
	var cc: CylinderMesh = CylinderMesh.new()
	cc.top_radius = 0.16
	cc.bottom_radius = 0.20
	cc.height = maxf(0.6, height - 0.72)
	cc.radial_segments = 6
	crys.mesh = cc
	crys.position = Vector3(0.0, height * 0.5, 0.0)
	crys.material_override = crystal_mat
	root.add_child(crys)

	# Brass side clasps
	for side: float in [-1.0, 1.0]:
		var clasp: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.10, height * 0.72, 0.14)
		clasp.mesh = bm
		clasp.position = Vector3(side * 0.30, height * 0.5, 0.0)
		clasp.material_override = brass
		root.add_child(clasp)

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, height * 0.55, 0.0)
	light.light_color = crystal_col
	light.light_energy = 1.6
	light.omni_range = 5.2
	root.add_child(light)
	return root


static func build_neon_signboard(
	pos: Vector3,
	size: Vector2,
	neon_col: Color,
	rot_deg: Vector3 = Vector3.ZERO,
	add_light: bool = true
) -> Node3D:
	## Steampunk-Neon glass vacuum tube signboard framed in forged iron & brass brackets.
	var root: Node3D = Node3D.new()
	root.name = "NeonSignboard"
	root.position = pos
	root.rotation_degrees = rot_deg

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var tube_mat: Material = ProceduralMaterials.glowing_glass(neon_col, 3.6, 0.96)

	var backing: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.14)
	backing.mesh = bm
	backing.material_override = iron
	root.add_child(backing)

	# Top & bottom horizontal glowing gas tubes
	for sy: float in [-size.y * 0.32, 0.0, size.y * 0.32]:
		var tube: MeshInstance3D = MeshInstance3D.new()
		var tc: CylinderMesh = CylinderMesh.new()
		tc.top_radius = 0.036
		tc.bottom_radius = 0.036
		tc.height = size.x * 0.86
		tc.radial_segments = 10
		tube.mesh = tc
		tube.position = Vector3(0.0, sy, 0.10)
		tube.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		tube.material_override = tube_mat
		root.add_child(tube)

	# Brass side terminal caps
	for sx: float in [-size.x * 0.48, size.x * 0.48]:
		var cap: MeshInstance3D = MeshInstance3D.new()
		var cb: BoxMesh = BoxMesh.new()
		cb.size = Vector3(0.12, size.y + 0.08, 0.22)
		cap.mesh = cb
		cap.position = Vector3(sx, 0.0, 0.02)
		cap.material_override = brass
		root.add_child(cap)

	if add_light:
		var fl: FlickerLight3D = FlickerLight3D.new()
		fl.position = Vector3(0.0, -0.2, 0.85)
		fl.light_color = neon_col
		fl.base_energy = 2.6
		fl.flicker_amplitude = 0.18
		fl.flicker_speed = 4.2
		fl.omni_range = 9.0
		root.add_child(fl)
	return root


static func build_workshop_window_foliage(pos: Vector3) -> Node3D:
	## Framed sunlit atelier window showing wind-swaying emerald valley branches outside!
	var root: Node3D = Node3D.new()
	root.name = "AtelierSunWindow"
	root.position = pos

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var glass: Material = ProceduralMaterials.glowing_glass(Color(0.95, 0.92, 0.62), 2.0, 0.85)
	var leaf_mat: Material = ProceduralMaterials.wind_foliage(Color(0.16, 0.46, 0.24), Color(0.54, 0.86, 0.36), 0.26)

	# Arched iron window frame + warm valley glow backing
	for sx: float in [-1.05, 1.05]:
		var post: MeshInstance3D = MeshInstance3D.new()
		var pb: BoxMesh = BoxMesh.new()
		pb.size = Vector3(0.16, 2.2, 0.18)
		post.mesh = pb
		post.position = Vector3(sx, 0.0, 0.0)
		post.material_override = iron
		root.add_child(post)
	for sy: float in [-1.08, 0.0, 1.08]:
		var bar: MeshInstance3D = MeshInstance3D.new()
		var bb: BoxMesh = BoxMesh.new()
		bb.size = Vector3(2.26, 0.14, 0.18)
		bar.mesh = bb
		bar.position = Vector3(0.0, sy, 0.0)
		bar.material_override = brass if sy < 0.0 else iron
		root.add_child(bar)

	var pane: MeshInstance3D = MeshInstance3D.new()
	var pq: QuadMesh = QuadMesh.new()
	pq.size = Vector2(1.96, 2.04)
	pane.mesh = pq
	pane.position = Vector3(0.0, 0.0, -0.05)
	pane.material_override = glass
	root.add_child(pane)

	# Stylized emerald leaf fronds gently swaying in window recess
	for i in 5:
		var frond: MeshInstance3D = MeshInstance3D.new()
		var fq: QuadMesh = QuadMesh.new()
		fq.size = Vector2(0.45, 0.68)
		frond.mesh = fq
		frond.position = Vector3(-0.62 + float(i) * 0.30, 0.45 - absf(float(i - 2)) * 0.14, 0.04)
		frond.rotation_degrees = Vector3(0.0, 0.0, -24.0 + float(i) * 12.0)
		frond.material_override = leaf_mat
		root.add_child(frond)
	return root


static func build_ambient_particles(
	box_extents: Vector3,
	col: Color,
	count: int,
	gravity_vec: Vector3 = Vector3(0.0, 0.04, 0.0),
	vel_min: float = 0.06,
	vel_max: float = 0.18,
	quad_size: Vector2 = Vector2(0.12, 0.12),
	lifetime: float = 5.5,
	additive: bool = true,
	use_glyph: bool = false,
	use_streak: bool = false
) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = count
	p.lifetime = lifetime
	p.preprocess = minf(2.5, lifetime * 0.5)

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box_extents
	pm.gravity = gravity_vec
	pm.initial_velocity_min = vel_min
	pm.initial_velocity_max = vel_max
	pm.direction = Vector3(0.25, -0.85, 0.15) if use_streak else Vector3(0.2, 0.65, 0.1)
	pm.spread = 10.0 if use_streak else 155.0
	pm.scale_min = 0.65
	pm.scale_max = 1.25
	pm.color = col
	p.process_material = pm

	var quad: QuadMesh = QuadMesh.new()
	quad.size = quad_size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if use_streak else BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = col
	if use_glyph:
		mat.albedo_texture = _make_chalk_glyph_texture()
	elif use_streak:
		mat.albedo_texture = _make_rain_streak_texture()
	else:
		mat.albedo_texture = _make_glow_dot_texture()
	quad.material = mat
	p.draw_pass_1 = quad
	return p


static func build_floating_void_debris(count: int, radius_min: float, radius_max: float, seed_val: int = 909) -> MultiMeshInstance3D:
	## Kaanul-style floating faceted stone cubes orbiting the Mind Realm abyss via MultiMeshInstance3D.
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.65, 0.65, 0.65)
	mm.mesh = box
	mm.instance_count = count

	for i in count:
		var a: float = Rng.random_at(seed_val, i * 5) * TAU
		var r: float = lerpf(radius_min, radius_max, Rng.random_at(seed_val, i * 5 + 1))
		var y: float = lerpf(-2.6, 4.8, Rng.random_at(seed_val, i * 5 + 2))
		var sc: float = lerpf(0.45, 1.45, Rng.random_at(seed_val, i * 5 + 3))
		var rot_y: float = Rng.random_at(seed_val, i * 5 + 4) * TAU
		var basis: Basis = Basis.from_euler(Vector3(rot_y * 0.35, rot_y, rot_y * 0.22)).scaled(Vector3(sc, sc, sc))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(cos(a) * r, y, sin(a) * r)))

	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "FloatingVoidDebris"
	mmi.multimesh = mm
	mmi.material_override = ProceduralMaterials.painterly_bevel_stone(
		Color(0.18, 0.12, 0.28), Color(0.12, 0.08, 0.20), Color(0.42, 0.22, 0.68), 0.35, 1.2
	)
	return mmi
