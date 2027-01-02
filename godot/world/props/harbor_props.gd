class_name HarborProps
extends RefCounted

## Compound multi-part maritime steampunk architectural props for Zone 4 (Pelabuhan Data).
## Zero greybox cubes: ironclad steamer, brass dock crane, rotating lighthouse, harbor railway depot,
## teal pump tower with twin outflow pipes, corrupt vs clean data containers, and Leakage Valves.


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


static func _cyl(tr: float, br: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 14) -> MeshInstance3D:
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


static func build_railway_station(pos: Vector3) -> Node3D:
	## Steampunk Harbor Steam Railway Depot with arched roof canopy, brass clock, and signal lamp.
	var root: Node3D = Node3D.new()
	root.name = "HarborRailwayStation"
	root.position = pos

	var brick: Material = ProceduralMaterials.brick_wall(0.8, Color(0.24, 0.16, 0.14), Color(0.16, 0.12, 0.12))
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var amber_glass: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.78, 0.34), 2.8, 0.94)
	var teal_glass: Material = ProceduralMaterials.glowing_glass(Color(0.25, 0.90, 0.78), 2.6, 0.94)

	# Depot masonry ticket house
	root.add_child(_box(Vector3(3.4, 3.8, 4.4), Vector3(-1.2, 1.9, 0.0), brick))
	root.add_child(_box(Vector3(3.8, 0.25, 4.8), Vector3(-1.2, 3.9, 0.0), iron))
	root.add_child(_box(Vector3(3.1, 0.7, 4.2), Vector3(-1.2, 4.35, 0.0), copper))

	# Arched platform canopy posts & corrugated copper awning
	for pz: float in [-1.8, 1.8]:
		root.add_child(_cyl(0.11, 0.14, 3.5, Vector3(1.5, 1.75, pz), iron, Vector3.ZERO, 10))
		root.add_child(_torus(0.12, 0.17, Vector3(1.5, 3.35, pz), brass))
	root.add_child(_box(Vector3(3.2, 0.16, 4.8), Vector3(0.7, 3.55, 0.0), copper, Vector3(0.0, 0.0, -8.0)))

	# Glowing ticket window + brass station clock
	root.add_child(_box(Vector3(0.12, 1.4, 1.9), Vector3(0.52, 1.65, 0.0), iron))
	root.add_child(_box(Vector3(0.08, 1.15, 1.65), Vector3(0.56, 1.65, 0.0), amber_glass))
	root.add_child(_cyl(0.52, 0.52, 0.12, Vector3(0.54, 3.15, 0.0), brass, Vector3(0.0, 0.0, 90.0), 16))
	root.add_child(_cyl(0.42, 0.42, 0.14, Vector3(0.56, 3.15, 0.0), teal_glass, Vector3(0.0, 0.0, 90.0), 16))

	# Iron railway tracks leading west into the harbor tunnel
	for rz: float in [-0.65, 0.65]:
		root.add_child(_box(Vector3(6.8, 0.08, 0.10), Vector3(-1.4, 0.04, rz + 3.2), iron))
	for i in 10:
		var tx: float = -4.4 + float(i) * 0.68
		root.add_child(_box(Vector3(0.18, 0.05, 1.65), Vector3(tx, 0.025, 3.2), ProceduralMaterials.textured_wood(Color(0.22, 0.15, 0.10))))

	var lamp: Node3D = SteampunkProps.build_oil_lantern(2.5, 9.5, 0.4)
	lamp.position = Vector3(1.5, 3.1, 0.0)
	root.add_child(lamp)
	return root


static func build_pump_tower(pos: Vector3) -> Dictionary:
	## Teal Filtration Pump Tower + Twin Giant Copper Outflow Pipes plunging into the harbor sea.
	## Returns {"root": Node3D, "flywheel": MeshInstance3D, "sight_glass": MeshInstance3D}.
	var root: Node3D = Node3D.new()
	root.name = "TealPumpTower"
	root.position = pos

	var stone: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.20, 0.25, 0.29), Color(0.14, 0.18, 0.22), Color(0.18, 0.40, 0.34), 0.35, 0.9
	)
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var teal_glow: Material = ProceduralMaterials.glowing_glass(Color(0.247, 0.88, 0.78), 2.8, 0.90)

	# Octagonal bevelled stone pump foundation & riveted copper boiler drum
	root.add_child(_cyl(2.25, 2.55, 1.4, Vector3(0.0, 0.7, 0.0), stone, Vector3.ZERO, 8))
	root.add_child(_cyl(1.75, 1.90, 3.4, Vector3(0.0, 3.0, 0.0), copper, Vector3.ZERO, 12))
	for ry: float in [1.6, 2.8, 4.1]:
		root.add_child(_torus(1.76, 1.92, Vector3(0.0, ry, 0.0), brass))
	# Dome roof & pressure spire
	root.add_child(_cyl(0.45, 1.80, 1.2, Vector3(0.0, 5.2, 0.0), iron, Vector3.ZERO, 12))
	root.add_child(_cyl(0.16, 0.22, 1.4, Vector3(0.0, 6.3, 0.0), brass, Vector3.ZERO, 10))

	# Front luminous Teal Pressure Sight-Glass
	var sight_glass: MeshInstance3D = _cyl(0.42, 0.42, 2.2, Vector3(0.0, 3.0, 1.65), teal_glow, Vector3.ZERO, 12)
	root.add_child(sight_glass)
	for sy: float in [1.9, 3.0, 4.1]:
		root.add_child(_torus(0.44, 0.52, Vector3(0.0, sy, 1.65), brass))

	# Rotating side brass flywheel
	var flywheel: MeshInstance3D = _torus(0.72, 0.96, Vector3(2.05, 2.4, 0.2), brass, Vector3(0.0, 0.0, 90.0))
	root.add_child(flywheel)

	# Twin Giant Outflow Pipes angling forward into the sea
	for px: float in [-1.4, 1.4]:
		root.add_child(_cyl(0.54, 0.54, 4.2, Vector3(px, 1.6, 2.6), copper, Vector3(72.0, 0.0, 0.0), 14))
		root.add_child(_torus(0.56, 0.68, Vector3(px, 0.95, 4.45), brass, Vector3(72.0, 0.0, 0.0)))
		root.add_child(_cyl(0.42, 0.42, 0.35, Vector3(px, 0.92, 4.55), teal_glow, Vector3(72.0, 0.0, 0.0), 12))

	var tower_light: OmniLight3D = OmniLight3D.new()
	tower_light.position = Vector3(0.0, 3.2, 2.5)
	tower_light.light_color = Color(0.247, 0.88, 0.78)
	tower_light.light_energy = 2.8
	tower_light.omni_range = 10.5
	root.add_child(tower_light)

	return {"root": root, "flywheel": flywheel, "sight_glass": sight_glass}


static func build_lighthouse(pos: Vector3) -> Dictionary:
	## Striped Coastal Steampunk Lighthouse with rotating warm #FFC966 SpotLight3D + God-Ray beacon cone.
	var root: Node3D = Node3D.new()
	root.name = "HarborLighthouse"
	root.position = pos

	var stone_a: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.68, 0.66, 0.60), Color(0.56, 0.54, 0.48), Color(0.20, 0.42, 0.36), 0.25, 0.8
	)
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var crimson: Material = ProceduralMaterials.crimson_valve_metal()
	var beacon_glass: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.82, 0.42), 4.0, 0.95)

	root.add_child(_cyl(1.45, 1.85, 3.0, Vector3(0.0, 1.5, 0.0), stone_a, Vector3.ZERO, 12))
	root.add_child(_cyl(1.22, 1.45, 2.4, Vector3(0.0, 4.2, 0.0), crimson, Vector3.ZERO, 12))
	root.add_child(_cyl(1.05, 1.22, 2.4, Vector3(0.0, 6.6, 0.0), stone_a, Vector3.ZERO, 12))
	# Gallery balcony + brass railing
	root.add_child(_cyl(1.42, 1.25, 0.28, Vector3(0.0, 7.9, 0.0), iron, Vector3.ZERO, 12))
	root.add_child(_torus(1.32, 1.40, Vector3(0.0, 8.35, 0.0), brass))
	# Lantern room + copper dome
	root.add_child(_cyl(0.88, 0.88, 1.45, Vector3(0.0, 8.75, 0.0), beacon_glass, Vector3.ZERO, 12))
	root.add_child(_cyl(0.12, 1.05, 1.10, Vector3(0.0, 10.0, 0.0), iron, Vector3.ZERO, 12))

	# Rotating beacon head (SpotLight3D + volumetric beam plane)
	var rotator: Node3D = Node3D.new()
	rotator.name = "BeaconRotator"
	rotator.position = Vector3(0.0, 8.75, 0.0)
	root.add_child(rotator)

	var spot: SpotLight3D = SpotLight3D.new()
	spot.light_color = Color(1.0, 0.79, 0.40)
	spot.light_energy = 7.5
	spot.spot_range = 34.0
	spot.spot_angle = 26.0
	spot.spot_attenuation = 0.85
	spot.rotation_degrees = Vector3(-20.0, 0.0, 0.0)
	rotator.add_child(spot)

	var beam: Node3D = BiomeVfx.build_god_ray_shaft(
		Vector3(0.0, -2.4, -7.2),
		2.8,
		15.5,
		Vector3(70.0, 0.0, 0.0),
		Color(1.0, 0.84, 0.50),
		0.32
	)
	rotator.add_child(beam)

	return {"root": root, "rotator": rotator}


static func build_ironclad_steamer(pos: Vector3) -> Dictionary:
	## Moored Steampunk Ironclad Cargo Steamer with paddlewheel, bridgehouse, portholes & twin copper funnels.
	var root: Node3D = Node3D.new()
	root.name = "IroncladSteamer"
	root.position = pos

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var wood: Material = ProceduralMaterials.textured_wood(Color(0.26, 0.17, 0.11))
	var amber: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.76, 0.34), 2.8, 0.94)

	# Stepped riveted iron hull + pointed prow
	root.add_child(_box(Vector3(7.4, 1.6, 3.0), Vector3(0.0, 0.75, 0.0), iron))
	root.add_child(_cyl(1.4, 1.0, 2.2, Vector3(4.3, 0.85, 0.0), iron, Vector3(0.0, 0.0, 90.0), 6))
	root.add_child(_box(Vector3(7.8, 0.16, 3.16), Vector3(0.0, 1.56, 0.0), brass))
	# Timber main deck + bridgehouse
	root.add_child(_box(Vector3(6.8, 0.12, 2.7), Vector3(-0.2, 1.64, 0.0), wood))
	root.add_child(_box(Vector3(2.8, 1.65, 2.2), Vector3(-0.8, 2.48, 0.0), wood))
	root.add_child(_box(Vector3(3.0, 0.14, 2.4), Vector3(-0.8, 3.36, 0.0), iron))
	# Glowing brass-rimmed portholes
	for px: float in [-1.5, -0.8, -0.1]:
		root.add_child(_cyl(0.22, 0.22, 0.10, Vector3(px, 2.55, -1.12), amber, Vector3(90.0, 0.0, 0.0), 12))
		root.add_child(_torus(0.22, 0.28, Vector3(px, 2.55, -1.14), brass, Vector3(90.0, 0.0, 0.0)))

	# Twin copper smokestacks
	for fx: float in [-1.4, -0.2]:
		root.add_child(_cyl(0.32, 0.38, 2.6, Vector3(fx, 4.5, 0.0), copper, Vector3.ZERO, 12))
		root.add_child(_torus(0.33, 0.40, Vector3(fx, 5.55, 0.0), brass))

	# Side paddlewheel
	var paddle: MeshInstance3D = _cyl(1.05, 1.05, 0.55, Vector3(0.8, 1.0, -1.68), copper, Vector3(90.0, 0.0, 0.0), 10)
	root.add_child(paddle)

	return {"root": root, "paddle": paddle}


static func build_cargo_crane(pos: Vector3) -> Node3D:
	## Steampunk Brass & Iron Harbor Loading Crane with jib boom & hanging data-crate hook.
	var root: Node3D = Node3D.new()
	root.name = "HarborCargoCrane"
	root.position = pos

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()

	root.add_child(_box(Vector3(1.9, 0.45, 1.9), Vector3(0.0, 0.225, 0.0), iron))
	root.add_child(_cyl(0.45, 0.62, 3.8, Vector3(0.0, 2.2, 0.0), iron, Vector3.ZERO, 8))
	root.add_child(_box(Vector3(1.3, 1.2, 1.3), Vector3(0.0, 3.6, 0.0), copper))
	# Angled jib arm + tension cable
	root.add_child(_box(Vector3(0.28, 4.8, 0.28), Vector3(1.5, 5.4, 0.6), brass, Vector3(12.0, 0.0, -40.0)))
	root.add_child(_cyl(0.03, 0.03, 2.8, Vector3(2.9, 5.3, 1.1), iron, Vector3.ZERO, 8))
	# Suspended cargo crate
	var crate: Node3D = build_data_container(Vector3(2.9, 3.65, 1.1), false)
	crate.scale = Vector3(0.8, 0.8, 0.8)
	root.add_child(crate)
	return root


static func build_data_container(pos: Vector3, is_corrupt: bool) -> Node3D:
	## Cargo data container: corrupt (cracked dark iron + violet/amber hazard) vs clean (brass + teal rune).
	var root: Node3D = Node3D.new()
	root.name = "CorruptDataContainer" if is_corrupt else "CleanDataContainer"
	root.position = pos

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var accent: Material = ProceduralMaterials.glowing_glass(
		Color(0.86, 0.30, 0.96) if is_corrupt else Color(0.247, 0.90, 0.78),
		2.8,
		0.94
	)

	root.add_child(_box(Vector3(1.65, 1.15, 1.15), Vector3(0.0, 0.575, 0.0), iron))
	root.add_child(_box(Vector3(1.72, 0.10, 1.22), Vector3(0.0, 1.14, 0.0), brass))
	root.add_child(_box(Vector3(1.72, 0.10, 1.22), Vector3(0.0, 0.06, 0.0), brass))
	# Glowing data status strips along sides
	root.add_child(_box(Vector3(1.38, 0.16, 1.20), Vector3(0.0, 0.62, 0.0), accent))
	if is_corrupt:
		# Skewed lid showing overflow/outlier leak
		root.add_child(_box(Vector3(1.42, 0.14, 1.02), Vector3(0.14, 1.24, 0.05), iron, Vector3(0.0, 9.0, -7.0)))
	return root


static func build_leakage_valve(pos: Vector3, valve_name: String) -> Dictionary:
	## Interactive Leakage Valve assembly: copper standpipe, rotating crimson valve wheel,
	## status lamp (warning magenta-amber -> clean teal), and localized steam leak emitter.
	var root: Node3D = Node3D.new()
	root.name = valve_name
	root.position = pos

	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var crimson: Material = ProceduralMaterials.crimson_valve_metal()

	root.add_child(_cyl(0.36, 0.44, 0.24, Vector3(0.0, 0.12, 0.0), iron, Vector3.ZERO, 8))
	root.add_child(_cyl(0.20, 0.22, 1.25, Vector3(0.0, 0.82, 0.0), copper, Vector3.ZERO, 12))
	root.add_child(_torus(0.22, 0.28, Vector3(0.0, 1.22, 0.0), brass))

	# Spoked wheel pivot (rotates smoothly when closed!)
	var wheel: Node3D = Node3D.new()
	wheel.position = Vector3(0.0, 1.02, 0.30)
	root.add_child(wheel)
	wheel.add_child(_cyl(0.05, 0.05, 0.24, Vector3(0.0, 0.0, -0.10), brass, Vector3(90.0, 0.0, 0.0), 8))
	wheel.add_child(_torus(0.26, 0.33, Vector3.ZERO, crimson, Vector3(90.0, 0.0, 0.0)))
	for ang: float in [0.0, 45.0, 90.0, 135.0]:
		wheel.add_child(_cyl(0.025, 0.025, 0.56, Vector3.ZERO, crimson, Vector3(0.0, 0.0, ang), 6))

	# Status pressure beacon bulb on top
	var bulb_mat: StandardMaterial3D = ProceduralMaterials.glowing_glass(Color(0.95, 0.32, 0.62), 3.0, 0.96)
	var bulb: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.15
	sph.height = 0.30
	bulb.mesh = sph
	bulb.position = Vector3(0.0, 1.56, 0.0)
	bulb.material_override = bulb_mat
	root.add_child(bulb)

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 1.62, 0.25)
	light.light_color = Color(0.95, 0.32, 0.62)
	light.light_energy = 2.0
	light.omni_range = 5.0
	root.add_child(light)

	var leak_steam: GPUParticles3D = SteampunkProps.build_steam_vent_particles(Color(0.75, 0.34, 0.96, 0.32), 16)
	leak_steam.position = Vector3(0.0, 1.32, 0.0)
	root.add_child(leak_steam)

	return {
		"root": root,
		"wheel": wheel,
		"bulb_mat": bulb_mat,
		"light": light,
		"steam": leak_steam,
	}
