class_name ForestProps
extends RefCounted

## Indivisible-Inspired Emerald Clockwork Forest Prop & Vegetation Factory for Zone 5 (Hutan Keputusan).
## Builds gnarled root-wrapped stone ruins, bronze-gear emerald canopy trees, MultiMesh lush wind grass
## & pastel wildflowers, swaying hanging vines, Condition Lantern Shrines, Mother Tree Ensemble Shrine,
## and swirling falling-leaf / pollen / wind-ribbon GPUParticles3D.

static var _leaf_tex_cache: Texture2D = null
static var _ribbon_tex_cache: Texture2D = null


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


static func _cyl(tr: float, br: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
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


static func _make_leaf_blade_texture() -> Texture2D:
	if _leaf_tex_cache != null:
		return _leaf_tex_cache
	var sz: int = 32
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in sz:
		var ny: float = (float(y) / float(sz - 1)) * 2.0 - 1.0
		var half_w: float = maxf(0.0, (1.0 - ny * ny) * 0.62)
		for x in sz:
			var nx: float = (float(x) / float(sz - 1)) * 2.0 - 1.0
			var dist: float = absf(nx)
			if dist <= half_w:
				var vein: float = 0.85 + 0.15 * (1.0 - clampf(dist / maxf(0.05, half_w), 0.0, 1.0))
				var edge_a: float = clampf((half_w - dist) * 8.0, 0.0, 1.0)
				img.set_pixel(x, y, Color(vein, 1.0, vein * 0.85, edge_a))
	_leaf_tex_cache = ImageTexture.create_from_image(img)
	return _leaf_tex_cache


static func _make_wind_ribbon_texture() -> Texture2D:
	if _ribbon_tex_cache != null:
		return _ribbon_tex_cache
	var w: int = 64
	var h: int = 12
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var vy: float = 1.0 - absf((float(y) / float(h - 1)) * 2.0 - 1.0)
		for x in w:
			var vx: float = sin(float(x) / float(w - 1) * PI)
			var a: float = pow(clampf(vx, 0.0, 1.0), 1.4) * pow(clampf(vy, 0.0, 1.0), 2.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_ribbon_tex_cache = ImageTexture.create_from_image(img)
	return _ribbon_tex_cache


static func build_clockwork_tree(pos: Vector3, scale_fac: float = 1.0, seed_val: int = 41) -> Dictionary:
	## Gnarled Indivisible-style emerald tree wrapping mossy bevelled stone ruins with embedded bronze gears
	## and lush wind-swaying layered foliage canopy + hanging vines.
	var root: Node3D = Node3D.new()
	root.name = "ClockworkForestTree"
	root.position = pos
	root.scale = Vector3(scale_fac, scale_fac, scale_fac)

	var bark: Material = ProceduralMaterials.textured_wood(Color(0.32, 0.21, 0.12), 0.82)
	var moss_stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.32, 0.35, 0.37), Color(0.22, 0.25, 0.28), Color(0.20, 0.56, 0.24), 0.72, 1.1
	)
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var canopy_deep: Material = ProceduralMaterials.wind_foliage(Color(0.08, 0.32, 0.15), Color(0.28, 0.68, 0.24), 0.24)
	var canopy_sun: Material = ProceduralMaterials.wind_foliage(Color(0.18, 0.48, 0.20), Color(0.56, 0.88, 0.32), 0.32)

	# Stacked bevelled ruin stones gripped by the roots
	for i in 5:
		var ang: float = float(i) * (TAU / 5.0) + Rng.random_at(seed_val, i) * 0.4
		var r: float = 0.85 + Rng.random_at(seed_val, i + 10) * 0.55
		var ssz: Vector3 = Vector3(0.75 + Rng.random_at(seed_val, i + 20) * 0.45, 0.52 + Rng.random_at(seed_val, i + 30) * 0.4, 0.68)
		root.add_child(_box(ssz, Vector3(cos(ang) * r, ssz.y * 0.45, sin(ang) * r), moss_stone, Vector3(0.0, rad_to_deg(ang), 0.0)))

	# Muscular flared root buttresses climbing over the stones
	for i in 6:
		var ang: float = float(i) * (TAU / 6.0)
		var root_branch: MeshInstance3D = _cyl(0.14, 0.32, 1.9, Vector3(cos(ang) * 0.72, 0.62, sin(ang) * 0.72), bark, Vector3(sin(ang) * 42.0, 0.0, -cos(ang) * 42.0), 8)
		root.add_child(root_branch)

	# Main sculpted gnarled trunk + upper branching limbs
	root.add_child(_cyl(0.46, 0.72, 3.6, Vector3(0.0, 1.95, 0.0), bark, Vector3(0.0, 0.0, 3.0), 10))
	root.add_child(_cyl(0.24, 0.38, 2.2, Vector3(-0.75, 3.5, 0.25), bark, Vector3(12.0, 0.0, 34.0), 8))
	root.add_child(_cyl(0.24, 0.36, 2.2, Vector3(0.78, 3.45, -0.2), bark, Vector3(-10.0, 0.0, -32.0), 8))

	# Embedded brass clockwork gear ring inside the trunk collar
	var gear: MeshInstance3D = _torus(0.50, 0.68, Vector3(0.0, 2.35, 0.36), brass, Vector3(90.0, 0.0, 0.0))
	root.add_child(gear)
	root.add_child(_torus(0.28, 0.42, Vector3(0.55, 1.85, 0.38), copper, Vector3(90.0, 0.0, 0.0)))

	# Lush layered painterly emerald canopy domes (wind-swaying!)
	var canopy_offsets: Array = [
		[Vector3(0.0, 4.9, 0.0), Vector3(2.45, 1.55, 2.25), canopy_deep],
		[Vector3(-1.45, 4.35, 0.4), Vector3(1.75, 1.25, 1.65), canopy_sun],
		[Vector3(1.48, 4.45, -0.25), Vector3(1.85, 1.25, 1.65), canopy_sun],
		[Vector3(0.15, 5.65, -0.35), Vector3(1.70, 1.15, 1.55), canopy_sun],
		[Vector3(-0.55, 4.2, -1.1), Vector3(1.55, 1.10, 1.45), canopy_deep],
	]
	var leaf_deep: Material = PainterlyScenery.foliage_material(1, Color(0.04, 0.20, 0.17), Color(0.22, 0.52, 0.24), Color.WHITE, 0.10)
	var leaf_sun: Material = PainterlyScenery.foliage_material(1, Color(0.13, 0.38, 0.18), Color(0.66, 0.82, 0.28), Color.WHITE, 0.12)
	var crown_idx: int = 0
	for cd: Array in canopy_offsets:
		var lit: bool = cd[2] == canopy_sun
		root.add_child(PainterlyScenery.leaf_crown(cd[0] as Vector3, cd[1] as Vector3, leaf_sun if lit else leaf_deep, 24, seed_val + crown_idx * 13))
		crown_idx += 1

	# Hanging wind-swaying vines draped from the lower canopy
	for vi in 4:
		var vx: float = -1.6 + float(vi) * 1.08
		var vine: MeshInstance3D = MeshInstance3D.new()
		var vq: QuadMesh = QuadMesh.new()
		vq.size = Vector2(0.55, 1.75)
		vine.mesh = vq
		vine.position = Vector3(vx, 3.0, 1.05)
		vine.material_override = PainterlyScenery.foliage_material(3, Color(0.08, 0.28, 0.18), Color(0.48, 0.74, 0.26), Color.WHITE, 0.2)
		root.add_child(vine)

	return {"root": root, "gear": gear}


static func build_mother_tree_shrine(pos: Vector3) -> Dictionary:
	## Colossal Mother Tree Ensemble Shrine (North-East Arena): ancient brass-ringed emerald tree,
	## Kaanul carved energy-tile dais, rotating giant clockwork gears, and 3 orbiting Ensemble Crystal Nodes.
	var root: Node3D = Node3D.new()
	root.name = "MotherTreeEnsembleShrine"
	root.position = pos

	var tree_pack: Dictionary = build_clockwork_tree(Vector3(0.0, 0.25, -1.6), 1.55, 77)
	root.add_child(tree_pack["root"] as Node3D)

	var brass: Material = ProceduralMaterials.brushed_brass()
	var teal_glow: Material = ProceduralMaterials.glowing_glass(Color(0.247, 0.94, 0.78), 3.0, 0.94)
	var emerald_glow: Material = ProceduralMaterials.glowing_glass(Color(0.32, 0.96, 0.56), 2.8, 0.94)

	# Carved Kaanul energy-tile Ensemble dais
	var dais: MeshInstance3D = MeshInstance3D.new()
	var dq: QuadMesh = QuadMesh.new()
	dq.size = Vector2(6.4, 5.2)
	dais.mesh = dq
	dais.position = Vector3(0.0, 0.02, 1.2)
	dais.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	dais.material_override = ProceduralMaterials.energy_crystal_tile(
		Color(0.14, 0.24, 0.19), Color(0.247, 0.88, 0.72), 0.9
	)
	root.add_child(dais)

	var ring: MeshInstance3D = MeshInstance3D.new()
	var rq: QuadMesh = QuadMesh.new()
	rq.size = Vector2(3.6, 3.6)
	ring.mesh = rq
	ring.position = Vector3(0.0, 0.05, 1.2)
	ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ring.material_override = ProceduralMaterials.circuit_ring(Color(0.28, 0.94, 0.72), 0.75, 2.0)
	root.add_child(ring)

	# 3 Orbiting Ensemble Voting Crystals (Random Forest majority vote visual!)
	var orbit: Node3D = Node3D.new()
	orbit.position = Vector3(0.0, 2.3, 0.5)
	root.add_child(orbit)
	for i in 3:
		var ang: float = float(i) * (TAU / 3.0)
		var orb: Node3D = Node3D.new()
		orb.position = Vector3(cos(ang) * 1.95, sin(ang * 2.0) * 0.25, sin(ang) * 1.35)
		orb.add_child(_cyl(0.02, 0.20, 0.45, Vector3(0.0, 0.22, 0.0), teal_glow if i != 1 else emerald_glow, Vector3.ZERO, 6))
		orb.add_child(_cyl(0.20, 0.02, 0.45, Vector3(0.0, -0.22, 0.0), teal_glow if i != 1 else emerald_glow, Vector3.ZERO, 6))
		orb.add_child(_torus(0.24, 0.29, Vector3.ZERO, brass, Vector3(70.0, 0.0, 0.0)))
		orbit.add_child(orb)

	var shrine_light: OmniLight3D = OmniLight3D.new()
	shrine_light.position = Vector3(0.0, 2.6, 1.0)
	shrine_light.light_color = Color(0.32, 0.96, 0.72)
	shrine_light.light_energy = 3.0
	shrine_light.omni_range = 12.0
	root.add_child(shrine_light)

	return {
		"root": root,
		"gear": tree_pack["gear"],
		"orbit": orbit,
		"ring": ring,
	}


static func build_condition_lantern_shrine(pos: Vector3, shrine_name: String) -> Dictionary:
	## Binary Split Decision Node Shrine: bevelled mossy pedestal, brass gear halo,
	## and floating glowing crystal lantern (amber-red High Impurity -> teal/emerald Pure Split).
	var root: Node3D = Node3D.new()
	root.name = shrine_name
	root.position = pos

	var stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.26, 0.30, 0.30), Color(0.18, 0.22, 0.22), Color(0.20, 0.56, 0.24), 0.65, 1.2
	)
	var brass: Material = ProceduralMaterials.brushed_brass()

	root.add_child(_cyl(0.54, 0.68, 0.48, Vector3(0.0, 0.24, 0.0), stone, Vector3.ZERO, 6))
	root.add_child(_cyl(0.16, 0.22, 1.15, Vector3(0.0, 1.0, 0.0), stone, Vector3.ZERO, 6))
	root.add_child(_torus(0.28, 0.36, Vector3(0.0, 1.62, 0.0), brass))

	var halo: Node3D = Node3D.new()
	halo.position = Vector3(0.0, 2.15, 0.0)
	root.add_child(halo)
	halo.add_child(_torus(0.42, 0.50, Vector3.ZERO, brass, Vector3(90.0, 0.0, 0.0)))

	var crystal_mat: StandardMaterial3D = ProceduralMaterials.glowing_glass(Color(0.98, 0.52, 0.24), 3.0, 0.94)
	var crys_top: MeshInstance3D = _cyl(0.02, 0.24, 0.48, Vector3(0.0, 0.24, 0.0), crystal_mat, Vector3.ZERO, 6)
	var crys_bot: MeshInstance3D = _cyl(0.24, 0.02, 0.48, Vector3(0.0, -0.24, 0.0), crystal_mat, Vector3.ZERO, 6)
	halo.add_child(crys_top)
	halo.add_child(crys_bot)

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 2.2, 0.2)
	light.light_color = Color(0.98, 0.52, 0.24)
	light.light_energy = 2.4
	light.omni_range = 7.0
	root.add_child(light)

	return {
		"root": root,
		"halo": halo,
		"crystal_mat": crystal_mat,
		"light": light,
	}


static func build_root_gate_arch(pos: Vector3, rot_y_deg: float = 0.0) -> Node3D:
	## Gnarled twin-root archway wrapping mossy bevelled masonry blocks.
	var root: Node3D = Node3D.new()
	root.name = "RootNodeArchway"
	root.position = pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)

	var stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.30, 0.34, 0.34), Color(0.20, 0.24, 0.24), Color(0.20, 0.58, 0.25), 0.72, 1.0
	)
	var bark: Material = ProceduralMaterials.textured_wood(Color(0.30, 0.20, 0.11), 0.84)
	var brass: Material = ProceduralMaterials.brushed_brass()
	var leaf_mat: Material = ProceduralMaterials.wind_foliage(Color(0.12, 0.42, 0.18), Color(0.46, 0.86, 0.30), 0.34)

	root.add_child(_box(Vector3(1.05, 3.8, 0.85), Vector3(0.0, 1.9, -1.7), stone))
	root.add_child(_box(Vector3(1.05, 3.8, 0.85), Vector3(0.0, 1.9, 1.7), stone))
	root.add_child(_box(Vector3(1.20, 0.65, 4.4), Vector3(0.0, 3.95, 0.0), stone))
	# Entwined root arches & bronze gear keystone
	root.add_child(_cyl(0.18, 0.30, 4.0, Vector3(0.42, 1.9, -1.45), bark, Vector3(14.0, 0.0, 0.0), 8))
	root.add_child(_cyl(0.18, 0.30, 4.0, Vector3(0.42, 1.9, 1.45), bark, Vector3(-14.0, 0.0, 0.0), 8))
	root.add_child(_torus(0.45, 0.62, Vector3(0.45, 3.85, 0.0), brass, Vector3(0.0, 0.0, 90.0)))

	for fz: float in [-1.5, -0.6, 0.6, 1.5]:
		var frond: MeshInstance3D = MeshInstance3D.new()
		var fq: QuadMesh = QuadMesh.new()
		fq.size = Vector2(0.85, 1.35)
		frond.mesh = fq
		frond.position = Vector3(0.48, 3.45, fz)
		frond.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		frond.material_override = leaf_mat
		root.add_child(frond)
	return root


static func build_grass_and_wildflower_meadow(
	grass_count: int = 850,
	flower_count: int = 160,
	half_x: float = 15.0,
	half_z: float = 7.2,
	seed_val: int = 303
) -> Node3D:
	## MultiMeshInstance3D lush emerald grass blades & Indivisible pastel pink/white wildflowers
	## bending smoothly with global_wind_dir & global_wind_strength via wind_foliage.gdshader.
	var root: Node3D = Node3D.new()
	root.name = "EmeraldWildflowerMeadow"

	var grass_mat: ShaderMaterial = PainterlyScenery.foliage_material(0, Color(0.07, 0.27, 0.18), Color(0.58, 0.80, 0.26))
	var flower_mat: ShaderMaterial = PainterlyScenery.foliage_material(2, Color(0.10, 0.34, 0.20), Color(0.52, 0.74, 0.30), Color(1.0, 0.66, 0.62))

	var grass_mm: MultiMesh = MultiMesh.new()
	grass_mm.transform_format = MultiMesh.TRANSFORM_3D
	var blade: QuadMesh = QuadMesh.new()
	blade.size = Vector2(0.62, 0.52)
	blade.center_offset = Vector3(0.0, 0.26, 0.0)
	grass_mm.mesh = blade
	grass_mm.instance_count = grass_count

	for i in grass_count:
		var gx: float = lerpf(-half_x, half_x, Rng.random_at(seed_val, i * 4))
		var gz: float = lerpf(-half_z, half_z, Rng.random_at(seed_val, i * 4 + 1))
		# Leave crisp stone trail mostly clear of tall grass
		var path_z: float = sin(gx * 0.22) * 1.1
		if absf(gz - path_z) < 1.15:
			gz += 1.6 if gz >= path_z else -1.6
		var rot_y: float = Rng.random_at(seed_val, i * 4 + 2) * TAU
		var sc: float = lerpf(0.65, 1.35, Rng.random_at(seed_val, i * 4 + 3))
		var basis: Basis = Basis.from_euler(Vector3(0.0, rot_y, 0.0)).scaled(Vector3(sc, sc, sc))
		grass_mm.set_instance_transform(i, Transform3D(basis, Vector3(gx, 0.0, gz)))

	var grass_mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	grass_mmi.name = "WindGrassMultiMesh"
	grass_mmi.multimesh = grass_mm
	grass_mmi.material_override = grass_mat
	grass_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(grass_mmi)

	var flower_mm: MultiMesh = MultiMesh.new()
	flower_mm.transform_format = MultiMesh.TRANSFORM_3D
	var fquad: QuadMesh = QuadMesh.new()
	fquad.size = Vector2(0.32, 0.44)
	fquad.center_offset = Vector3(0.0, 0.22, 0.0)
	flower_mm.mesh = fquad
	flower_mm.instance_count = flower_count

	for j in flower_count:
		var fx: float = lerpf(-half_x, half_x, Rng.random_at(seed_val + 77, j * 4))
		var fz: float = lerpf(-half_z, half_z, Rng.random_at(seed_val + 77, j * 4 + 1))
		var p_z: float = sin(fx * 0.22) * 1.1
		if absf(fz - p_z) < 1.3:
			fz += 1.8 if fz >= p_z else -1.8
		var frot: float = Rng.random_at(seed_val + 77, j * 4 + 2) * TAU
		var fsc: float = lerpf(0.75, 1.35, Rng.random_at(seed_val + 77, j * 4 + 3))
		var fbasis: Basis = Basis.from_euler(Vector3(0.0, frot, 0.0)).scaled(Vector3(fsc, fsc, fsc))
		flower_mm.set_instance_transform(j, Transform3D(fbasis, Vector3(fx, 0.02, fz)))

	var flower_mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	flower_mmi.name = "WildflowersMultiMesh"
	flower_mmi.multimesh = flower_mm
	flower_mmi.material_override = flower_mat
	flower_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flower_mmi)
	return root


static func build_swirling_leaves_particles(box_extents: Vector3, count: int = 1500) -> GPUParticles3D:
	## Swirling emerald, sunlit lime & gold-brass falling leaves sweeping diagonally across the glade!
	var p: GPUParticles3D = GPUParticles3D.new()
	p.name = "SwirlingFallingLeaves"
	p.amount = count
	p.lifetime = 6.2
	p.preprocess = 3.0

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box_extents
	pm.direction = Vector3(0.88, -0.35, 0.32)
	pm.spread = 28.0
	pm.gravity = Vector3(1.15, -0.68, 0.42)
	pm.initial_velocity_min = 1.4
	pm.initial_velocity_max = 3.2
	pm.angular_velocity_min = -180.0
	pm.angular_velocity_max = 180.0
	pm.scale_min = 0.65
	pm.scale_max = 1.35

	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.42, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.20, 0.72, 0.30, 0.95),
		Color(0.56, 0.88, 0.34, 0.95),
		Color(0.95, 0.82, 0.32, 0.90),
		Color(0.35, 0.78, 0.42, 0.0),
	])
	var gtex: GradientTexture1D = GradientTexture1D.new()
	gtex.gradient = grad
	pm.color_ramp = gtex
	p.process_material = pm

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.18, 0.24)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _make_leaf_blade_texture()
	quad.material = mat
	p.draw_pass_1 = quad
	return p


static func build_wind_ribbon_particles(box_extents: Vector3, count: int = 140) -> GPUParticles3D:
	## Translucent horizontal airflow streaks visualizing forest wind gusts!
	var p: GPUParticles3D = GPUParticles3D.new()
	p.name = "ForestWindRibbons"
	p.amount = count
	p.lifetime = 2.1
	p.preprocess = 1.0

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box_extents
	pm.direction = Vector3(0.92, -0.05, 0.35)
	pm.spread = 6.0
	pm.gravity = Vector3(0.6, 0.0, 0.25)
	pm.initial_velocity_min = 4.2
	pm.initial_velocity_max = 6.8
	pm.scale_min = 0.8
	pm.scale_max = 1.5
	pm.color = Color(0.84, 0.98, 0.86, 0.30)
	p.process_material = pm

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.45, 0.08)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.84, 0.98, 0.86, 0.32)
	mat.albedo_texture = _make_wind_ribbon_texture()
	quad.material = mat
	p.draw_pass_1 = quad
	return p
