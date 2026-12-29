class_name AlpineProps
extends RefCounted

## Compound multi-part alpine steampunk architecture & snow-shear VFX factory for Zone 6 (Puncak Gradien).
## Builds Brass Observatory with revolving copper dome & telescope, snow-capped contour crags,
## Contour Arch Bridge, Local Minimum Basin bowl, Gradient Calibration Gyro-Pylons, and driving snow/wind particles.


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


static func snow_rock_material() -> ShaderMaterial:
	return ProceduralMaterials.painterly_bevel_stone(
		Color(0.26, 0.30, 0.38),
		Color(0.18, 0.22, 0.29),
		Color(0.90, 0.94, 0.99),
		0.86,
		0.75
	)


static func build_brass_observatory(pos: Vector3) -> Dictionary:
	## Iconic snow-capped stone rotunda topped with revolving slotted brass/copper observatory dome,
	## protruding brass refractor telescope, glowing warm instrument windows, and spinning anemometer.
	var root: Node3D = Node3D.new()
	root.name = "BrassObservatory"
	root.position = pos

	var stone: Material = snow_rock_material()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var iron: Material = ProceduralMaterials.forged_iron()
	var warm_glass: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.78, 0.38), 2.8, 0.94)
	var teal_glass: Material = ProceduralMaterials.glowing_glass(Color(0.247, 0.90, 0.80), 2.8, 0.94)

	# Stepped octagonal snow-capped stone tower base
	root.add_child(_cyl(3.2, 3.6, 1.4, Vector3(0.0, 0.7, 0.0), stone, Vector3.ZERO, 8))
	root.add_child(_cyl(2.65, 2.85, 3.2, Vector3(0.0, 2.9, 0.0), stone, Vector3.ZERO, 12))
	root.add_child(_torus(2.68, 2.92, Vector3(0.0, 4.45, 0.0), brass))
	# Glowing warm arched observatory windows
	for wi in 4:
		var ang: float = float(wi) * (PI * 0.5) + PI * 0.25
		root.add_child(_box(Vector3(0.72, 1.25, 0.22), Vector3(cos(ang) * 2.65, 2.75, sin(ang) * 2.65), warm_glass, Vector3(0.0, -rad_to_deg(ang) + 90.0, 0.0)))

	# Revolving brass & copper dome + refractor telescope barrel
	var dome_pivot: Node3D = Node3D.new()
	dome_pivot.name = "ObservatoryDomePivot"
	dome_pivot.position = Vector3(0.0, 4.55, 0.0)
	root.add_child(dome_pivot)

	var dome_sph: SphereMesh = SphereMesh.new()
	dome_sph.radius = 2.55
	dome_sph.height = 4.2
	dome_sph.radial_segments = 16
	dome_sph.rings = 8
	dome_pivot.add_child(_mesh(dome_sph, Vector3(0.0, 0.4, 0.0), copper))
	dome_pivot.add_child(_torus(2.45, 2.65, Vector3(0.0, 0.2, 0.0), brass))
	# Telescope slot & protruding brass optical barrel
	dome_pivot.add_child(_box(Vector3(0.65, 2.1, 0.55), Vector3(0.0, 1.3, 2.1), iron, Vector3(-28.0, 0.0, 0.0)))
	dome_pivot.add_child(_cyl(0.32, 0.42, 3.2, Vector3(0.0, 1.75, 2.45), brass, Vector3(62.0, 0.0, 0.0), 12))
	dome_pivot.add_child(_cyl(0.28, 0.28, 0.16, Vector3(0.0, 2.50, 3.85), teal_glass, Vector3(62.0, 0.0, 0.0), 12))

	# Spinning roof anemometer cups reacting to alpine wind shear
	var vane: Node3D = Node3D.new()
	vane.position = Vector3(-2.6, 5.1, 1.4)
	root.add_child(vane)
	vane.add_child(_cyl(0.05, 0.06, 1.5, Vector3(0.0, -0.5, 0.0), iron, Vector3.ZERO, 8))
	for ai in 3:
		var aang: float = float(ai) * (TAU / 3.0)
		vane.add_child(_box(Vector3(0.55, 0.05, 0.05), Vector3(cos(aang) * 0.28, 0.22, sin(aang) * 0.28), brass, Vector3(0.0, -rad_to_deg(aang), 0.0)))
		vane.add_child(_cyl(0.11, 0.04, 0.14, Vector3(cos(aang) * 0.56, 0.22, sin(aang) * 0.56), copper, Vector3(0.0, 0.0, 90.0), 8))

	var obs_light: OmniLight3D = OmniLight3D.new()
	obs_light.position = Vector3(0.0, 3.2, 3.4)
	obs_light.light_color = Color(1.0, 0.80, 0.46)
	obs_light.light_energy = 2.8
	obs_light.omni_range = 12.0
	root.add_child(obs_light)

	return {"root": root, "dome": dome_pivot, "vane": vane}


static func build_contour_arch_bridge(pos: Vector3, rot_y_deg: float = 0.0) -> Node3D:
	## Snow-capped stone & riveted iron mountain bridge gate.
	var root: Node3D = Node3D.new()
	root.name = "ContourBridgeGate"
	root.position = pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)

	var stone: Material = snow_rock_material()
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()

	root.add_child(_box(Vector3(1.1, 3.8, 0.85), Vector3(0.0, 1.9, -1.7), stone))
	root.add_child(_box(Vector3(1.1, 3.8, 0.85), Vector3(0.0, 1.9, 1.7), stone))
	root.add_child(_box(Vector3(1.25, 0.55, 4.4), Vector3(0.0, 3.9, 0.0), stone))
	root.add_child(_torus(1.35, 1.58, Vector3(0.35, 2.55, 0.0), iron, Vector3(0.0, 0.0, 90.0)))
	root.add_child(_box(Vector3(0.16, 0.16, 3.8), Vector3(0.56, 3.65, 0.0), brass))

	var lamp: Node3D = SteampunkProps.build_oil_lantern(2.4, 9.0, 1.1)
	lamp.position = Vector3(0.58, 3.25, 0.0)
	root.add_child(lamp)
	return root


static func build_gradient_gyro_pylon(pos: Vector3, pylon_name: String) -> Dictionary:
	## Interactive Gradient Calibration Pylon: snow-capped plinth + gimballed brass gyroscope rings
	## + core energy prism (amber-orange Overshoot/Stuck -> crisp teal Converged).
	var root: Node3D = Node3D.new()
	root.name = pylon_name
	root.position = pos

	var stone: Material = snow_rock_material()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()

	root.add_child(_cyl(0.52, 0.68, 0.55, Vector3(0.0, 0.275, 0.0), stone, Vector3.ZERO, 8))
	root.add_child(_cyl(0.18, 0.24, 1.1, Vector3(0.0, 1.05, 0.0), copper, Vector3.ZERO, 10))

	var gyro: Node3D = Node3D.new()
	gyro.position = Vector3(0.0, 2.1, 0.0)
	root.add_child(gyro)
	gyro.add_child(_torus(0.46, 0.54, Vector3.ZERO, brass, Vector3(90.0, 0.0, 0.0)))
	gyro.add_child(_torus(0.34, 0.40, Vector3.ZERO, copper, Vector3(0.0, 0.0, 90.0)))

	var core_mat: StandardMaterial3D = ProceduralMaterials.glowing_glass(Color(1.0, 0.54, 0.22), 3.0, 0.94)
	gyro.add_child(_cyl(0.02, 0.22, 0.44, Vector3(0.0, 0.22, 0.0), core_mat, Vector3.ZERO, 6))
	gyro.add_child(_cyl(0.22, 0.02, 0.44, Vector3(0.0, -0.22, 0.0), core_mat, Vector3.ZERO, 6))

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 2.15, 0.2)
	light.light_color = Color(1.0, 0.54, 0.22)
	light.light_energy = 2.4
	light.omni_range = 7.5
	root.add_child(light)

	return {"root": root, "gyro": gyro, "core_mat": core_mat, "light": light}


static func build_local_minimum_basin(pos: Vector3) -> Node3D:
	## Sunken terraced stone bowl symbolizing a deceptive Local Minimum trap.
	var root: Node3D = Node3D.new()
	root.name = "LocalMinimumBasin"
	root.position = pos

	var stone: Material = snow_rock_material()
	var brass: Material = ProceduralMaterials.brushed_brass()

	for i in 8:
		var ang: float = float(i) * (TAU / 8.0)
		root.add_child(_box(Vector3(1.55, 0.58, 0.55), Vector3(cos(ang) * 2.35, 0.28, sin(ang) * 2.35), stone, Vector3(0.0, -rad_to_deg(ang) + 90.0, 0.0)))
	root.add_child(_torus(1.9, 2.08, Vector3(0.0, 0.06, 0.0), brass))

	var trap_ring: MeshInstance3D = MeshInstance3D.new()
	var tq: QuadMesh = QuadMesh.new()
	tq.size = Vector2(3.6, 3.6)
	trap_ring.mesh = tq
	trap_ring.position = Vector3(0.0, 0.04, 0.0)
	trap_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	trap_ring.material_override = ProceduralMaterials.circuit_ring(Color(1.0, 0.58, 0.24), -0.6, 1.5)
	root.add_child(trap_ring)
	return root


static func build_mountain_crag_backdrop() -> Node3D:
	## Colossal distant snow-capped mountain peaks framed behind the Observatory in alpine aerial haze.
	var root: Node3D = Node3D.new()
	root.name = "AlpineMountainBackdrop"
	var stone: Material = snow_rock_material()

	var peaks: Array = [
		[Vector3(-18.0, 6.5, -18.0), 8.5, 16.0],
		[Vector3(-6.0, 8.5, -22.0), 10.5, 20.5],
		[Vector3(8.5, 10.0, -21.0), 11.5, 23.0],
		[Vector3(21.0, 7.5, -17.0), 9.0, 18.0],
	]
	for pk: Array in peaks:
		var c: CylinderMesh = CylinderMesh.new()
		c.top_radius = 0.65
		c.bottom_radius = float(pk[1])
		c.height = float(pk[2])
		c.radial_segments = 6
		root.add_child(_mesh(c, pk[0] as Vector3, stone, Vector3(0.0, float(pk[1]) * 11.0, 0.0)))
	return root


static func build_driving_snow_particles(box_extents: Vector3, count: int = 1400) -> GPUParticles3D:
	## Brisk diagonal driving alpine snow flurries following the mountain wind shear!
	var p: GPUParticles3D = GPUParticles3D.new()
	p.name = "DiagonalDrivingSnow"
	p.amount = count
	p.lifetime = 3.2
	p.preprocess = 1.6

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box_extents
	pm.direction = Vector3(0.92, -0.45, -0.22)
	pm.spread = 16.0
	pm.gravity = Vector3(2.8, -1.8, -0.6)
	pm.initial_velocity_min = 3.6
	pm.initial_velocity_max = 6.2
	pm.scale_min = 0.55
	pm.scale_max = 1.25
	pm.color = Color(0.94, 0.97, 1.0, 0.78)
	p.process_material = pm

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.94, 0.97, 1.0, 0.78)
	mat.albedo_texture = BiomeVfx._make_glow_dot_texture()
	quad.material = mat
	p.draw_pass_1 = quad
	return p
