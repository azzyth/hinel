class_name SteampunkProps
extends RefCounted

## Compound multi-part 3D architectural prop & set-dressing factory for HINEL v1.10.
## Every hero prop is assembled from layered sub-meshes (frames, bevels, rivets, curved cables,
## glowing screens, holograms, valve wheels) with procedural PBR/shader materials.


static func _mesh_node(mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi


static func _box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	return _mesh_node(bm, pos, mat, rot_deg)


static func _cyl(top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 16) -> MeshInstance3D:
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	return _mesh_node(cm, pos, mat, rot_deg)


static func _torus(inner_r: float, outer_r: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	return _mesh_node(tm, pos, mat, rot_deg)


static func _add_rivet_multimesh(parent: Node3D, points: Array[Vector3], mat: Material, radius: float = 0.032) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 1.4
	sph.radial_segments = 8
	sph.rings = 4
	mm.mesh = sph
	mm.instance_count = points.size()
	for i in points.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, points[i]))
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	parent.add_child(mmi)
	return mmi


static func _add_curved_cable(parent: Node3D, p0: Vector3, p1: Vector3, p2: Vector3, radius: float, mat: Material, segments: int = 12) -> void:
	# Builds a smooth quadratic-Bezier arched conduit from segmented tubes.
	var prev: Vector3 = p0
	for i in range(1, segments + 1):
		var t: float = float(i) / float(segments)
		var q0: Vector3 = p0.lerp(p1, t)
		var q1: Vector3 = p1.lerp(p2, t)
		var cur: Vector3 = q0.lerp(q1, t)
		var seg_vec: Vector3 = cur - prev
		var seg_len: float = seg_vec.length()
		if seg_len > 0.005:
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = radius
			cyl.bottom_radius = radius
			cyl.height = seg_len + radius * 0.6
			cyl.radial_segments = 8
			var mi: MeshInstance3D = MeshInstance3D.new()
			mi.mesh = cyl
			mi.material_override = mat
			var mid: Vector3 = (prev + cur) * 0.5
			var up_dir: Vector3 = seg_vec.normalized()
			var ref_axis: Vector3 = Vector3.RIGHT if absf(up_dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
			var right_axis: Vector3 = ref_axis.cross(up_dir).normalized()
			var fwd_axis: Vector3 = up_dir.cross(right_axis).normalized()
			mi.transform = Transform3D(Basis(right_axis, up_dir, fwd_axis), mid)
			parent.add_child(mi)
		prev = cur


static func build_ml_workbench() -> Node3D:
	## 4-legged brass-plated workbench with CRT oscilloscope, tilted notebooks, oil bottle,
	## brass rivets (MultiMesh), and floating 3D holographic ML data-point projection!
	var root: Node3D = Node3D.new()
	root.name = "MLWorkbenchProp"
	var wood: Material = ProceduralMaterials.textured_wood(Color(0.28, 0.17, 0.10))
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var iron: Material = ProceduralMaterials.forged_iron()
	var leather: Material = ProceduralMaterials.leather_pbr()
	var paper: Material = ProceduralMaterials.parchment_pbr()
	var teal_glass: Material = ProceduralMaterials.glowing_glass(Color(0.25, 0.88, 0.75), 2.2, 0.92)
	var holo_mat: Material = ProceduralMaterials.hologram_grid(Color(0.25, 0.90, 0.76, 0.85), 8.0)

	# 4 corner legs + brass foot caps
	for lx: float in [-1.45, 1.45]:
		for lz: float in [-0.58, 0.58]:
			root.add_child(_box(Vector3(0.14, 0.96, 0.14), Vector3(lx, 0.48, lz), iron))
			root.add_child(_box(Vector3(0.18, 0.12, 0.18), Vector3(lx, 0.06, lz), brass))

	# Lower shelf + supply boxes
	root.add_child(_box(Vector3(2.85, 0.08, 1.12), Vector3(0.0, 0.28, 0.0), wood))
	root.add_child(_box(Vector3(0.65, 0.34, 0.55), Vector3(-0.85, 0.49, 0.05), ProceduralMaterials.textured_wood(Color(0.36, 0.23, 0.13)), Vector3(0.0, 8.0, 0.0)))
	root.add_child(_box(Vector3(0.52, 0.28, 0.48), Vector3(0.95, 0.46, -0.05), copper, Vector3(0.0, -12.0, 0.0)))

	# Thick wood tabletop + brushed brass workplate + beveled edge rails
	root.add_child(_box(Vector3(3.25, 0.12, 1.44), Vector3(0.0, 1.0, 0.0), wood))
	root.add_child(_box(Vector3(2.96, 0.04, 1.24), Vector3(0.0, 1.07, 0.0), brass))
	root.add_child(_box(Vector3(3.30, 0.08, 0.06), Vector3(0.0, 1.02, 0.72), copper))
	root.add_child(_box(Vector3(3.30, 0.08, 0.06), Vector3(0.0, 1.02, -0.72), copper))

	# Corner rivets along front brass edge
	var rivets: Array[Vector3] = []
	for i in 9:
		var rx: float = lerpf(-1.45, 1.45, float(i) / 8.0)
		rivets.append(Vector3(rx, 1.09, 0.62))
		rivets.append(Vector3(rx, 1.09, -0.62))
	_add_rivet_multimesh(root, rivets, iron, 0.026)

	# Curved-tube CRT Oscilloscope / ML Monitor (center-left)
	var mon: Node3D = Node3D.new()
	mon.position = Vector3(-0.32, 1.09, -0.18)
	mon.rotation_degrees = Vector3(0.0, 10.0, 0.0)
	root.add_child(mon)
	mon.add_child(_box(Vector3(1.18, 0.86, 0.68), Vector3(0.0, 0.45, 0.0), copper))
	mon.add_child(_box(Vector3(1.24, 0.92, 0.12), Vector3(0.0, 0.45, 0.32), brass)) # front bezel
	# Curved glass cathode screen
	var screen_cyl: CylinderMesh = CylinderMesh.new()
	screen_cyl.top_radius = 0.44
	screen_cyl.bottom_radius = 0.44
	screen_cyl.height = 0.62
	mon.add_child(_mesh_node(screen_cyl, Vector3(-0.08, 0.47, 0.16), teal_glass, Vector3(0.0, 0.0, 90.0)))
	# Copper tuning dials beside screen
	for dy: float in [0.26, 0.44, 0.62]:
		mon.add_child(_cyl(0.055, 0.06, 0.08, Vector3(0.45, dy, 0.39), brass, Vector3(90.0, 0.0, 0.0), 12))
	# Top copper antenna coils
	mon.add_child(_cyl(0.025, 0.035, 0.36, Vector3(-0.35, 1.06, -0.12), brass, Vector3(0.0, 0.0, 12.0), 10))
	mon.add_child(_cyl(0.025, 0.035, 0.28, Vector3(0.32, 1.02, -0.12), brass, Vector3(0.0, 0.0, -14.0), 10))

	# Tilted notebook & paper stack (right side of desk)
	root.add_child(_box(Vector3(0.46, 0.06, 0.34), Vector3(1.02, 1.12, 0.18), leather, Vector3(0.0, -18.0, 0.0)))
	root.add_child(_box(Vector3(0.40, 0.05, 0.30), Vector3(1.05, 1.17, 0.15), paper, Vector3(0.0, -8.0, 0.0)))
	root.add_child(_box(Vector3(0.38, 0.04, 0.28), Vector3(0.96, 1.21, 0.21), leather, Vector3(0.0, 14.0, 0.0)))

	# Glass oil bottle & brass cup (left front corner)
	root.add_child(_cyl(0.075, 0.085, 0.24, Vector3(-1.22, 1.21, 0.32), ProceduralMaterials.glowing_glass(Color(0.95, 0.72, 0.22), 0.7, 0.72), Vector3.ZERO, 12))
	root.add_child(_cyl(0.035, 0.045, 0.08, Vector3(-1.22, 1.36, 0.32), copper, Vector3.ZERO, 10))

	# Mini 3D ML Hologram projection hovering above center-right of desk
	var holo_root: Node3D = Node3D.new()
	holo_root.position = Vector3(0.48, 1.56, 0.14)
	root.add_child(holo_root)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.86, 0.58)
	holo_root.add_child(_mesh_node(quad, Vector3.ZERO, holo_mat, Vector3(0.0, -14.0, 0.0)))
	var pt_teal: Material = ProceduralMaterials.glowing_glass(Color(0.25, 0.95, 0.80), 3.0, 1.0)
	var pt_vio: Material = ProceduralMaterials.glowing_glass(Color(0.85, 0.38, 0.98), 3.0, 1.0)
	var sample_pts: Array[Vector3] = [
		Vector3(-0.24, 0.14, 0.08), Vector3(-0.14, 0.06, -0.05), Vector3(-0.08, 0.19, 0.04),
		Vector3(0.16, -0.10, 0.06), Vector3(0.24, -0.02, -0.06), Vector3(0.09, -0.16, 0.03),
	]
	for i in sample_pts.size():
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 0.048
		sph.height = 0.096
		holo_root.add_child(_mesh_node(sph, sample_pts[i], pt_teal if i < 3 else pt_vio))

	# Cool Cortex Teal accent light from workbench
	var accent: OmniLight3D = OmniLight3D.new()
	accent.position = Vector3(0.0, 1.75, 0.45)
	accent.light_color = Color(0.247, 0.749, 0.624)
	accent.light_energy = 2.0
	accent.omni_range = 6.2
	root.add_child(accent)
	return root


static func build_calibration_bay() -> Node3D:
	## Octagonal tiered brass/iron calibration platform with rotating teal circuit ring
	## and 2 arched patch-cable conduits from copper relay stanchions.
	var root: Node3D = Node3D.new()
	root.name = "CalibrationBayProp"
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var teal_glow: Material = ProceduralMaterials.glowing_glass(Color(0.25, 0.88, 0.75), 2.5, 1.0)
	var ring_mat: Material = ProceduralMaterials.circuit_ring(Color(0.25, 0.90, 0.78), 0.95, 2.0)

	# Stepped octagonal base (iron base -> beveled brass mid -> iron docking disc)
	root.add_child(_cyl(1.58, 1.72, 0.14, Vector3(0.0, 0.07, 0.0), iron, Vector3.ZERO, 8))
	root.add_child(_cyl(1.36, 1.46, 0.10, Vector3(0.0, 0.19, 0.0), brass, Vector3.ZERO, 8))
	root.add_child(_cyl(1.06, 1.12, 0.06, Vector3(0.0, 0.26, 0.0), iron, Vector3.ZERO, 8))
	root.add_child(_torus(1.08, 1.18, Vector3(0.0, 0.27, 0.0), copper))

	# Rotating teal circuit / rune ring shader plane
	var ring_quad: QuadMesh = QuadMesh.new()
	ring_quad.size = Vector2(2.45, 2.45)
	root.add_child(_mesh_node(ring_quad, Vector3(0.0, 0.32, 0.0), ring_mat, Vector3(-90.0, 0.0, 0.0)))

	# 2 flanking copper relay stanchions with curved patch cables into the docking core
	for side: float in [-1.0, 1.0]:
		var sx: float = side * 1.42
		root.add_child(_cyl(0.13, 0.18, 0.22, Vector3(sx, 0.11, -0.82), iron, Vector3.ZERO, 8))
		root.add_child(_cyl(0.09, 0.11, 1.45, Vector3(sx, 0.84, -0.82), copper, Vector3.ZERO, 12))
		root.add_child(_torus(0.09, 0.14, Vector3(sx, 1.42, -0.82), brass))
		var bulb: SphereMesh = SphereMesh.new()
		bulb.radius = 0.12
		bulb.height = 0.24
		root.add_child(_mesh_node(bulb, Vector3(sx, 1.60, -0.82), teal_glow))

		_add_curved_cable(
			root,
			Vector3(sx, 1.38, -0.82),
			Vector3(sx * 0.72, 1.75, -0.25),
			Vector3(side * 0.68, 0.28, -0.22),
			0.042,
			iron,
			12
		)

	var bay_light: OmniLight3D = OmniLight3D.new()
	bay_light.position = Vector3(0.0, 1.25, 0.0)
	bay_light.light_color = Color(0.247, 0.78, 0.65)
	bay_light.light_energy = 2.4
	bay_light.omni_range = 6.5
	root.add_child(bay_light)
	return root


static func build_save_station() -> Node3D:
	## Side table with open leather notebook, inkwell, and flickering warm oil lantern (#FFD24A).
	var root: Node3D = Node3D.new()
	root.name = "SaveStationProp"
	var wood: Material = ProceduralMaterials.textured_wood(Color(0.30, 0.19, 0.11))
	var brass: Material = ProceduralMaterials.brushed_brass()
	var iron: Material = ProceduralMaterials.forged_iron()
	var leather: Material = ProceduralMaterials.leather_pbr(Color(0.35, 0.15, 0.09))
	var paper: Material = ProceduralMaterials.parchment_pbr()

	for lx: float in [-0.62, 0.62]:
		for lz: float in [-0.42, 0.42]:
			root.add_child(_box(Vector3(0.09, 0.86, 0.09), Vector3(lx, 0.43, lz), iron))
	root.add_child(_box(Vector3(1.42, 0.09, 0.98), Vector3(0.0, 0.89, 0.0), wood))
	root.add_child(_box(Vector3(1.46, 0.04, 1.02), Vector3(0.0, 0.94, 0.0), brass))
	root.add_child(_box(Vector3(1.24, 0.06, 0.82), Vector3(0.0, 0.26, 0.0), wood))

	# Open leather notebook (left/right splayed pages)
	var book: Node3D = Node3D.new()
	book.position = Vector3(-0.18, 0.98, 0.08)
	book.rotation_degrees = Vector3(0.0, -12.0, 0.0)
	root.add_child(book)
	book.add_child(_box(Vector3(0.56, 0.03, 0.38), Vector3(0.0, 0.0, 0.0), leather))
	book.add_child(_box(Vector3(0.25, 0.025, 0.34), Vector3(-0.13, 0.03, 0.0), paper, Vector3(0.0, 0.0, 8.0)))
	book.add_child(_box(Vector3(0.25, 0.025, 0.34), Vector3(0.13, 0.03, 0.0), paper, Vector3(0.0, 0.0, -8.0)))

	# Inkwell + angled quill
	root.add_child(_cyl(0.045, 0.055, 0.09, Vector3(0.22, 1.00, 0.22), iron, Vector3.ZERO, 10))
	root.add_child(_cyl(0.012, 0.008, 0.28, Vector3(0.25, 1.13, 0.22), paper, Vector3(0.0, 0.0, -24.0), 6))

	# Warm table oil lantern (#FFD24A)
	var lantern: Node3D = build_oil_lantern(2.3, 6.5, 1.7)
	lantern.position = Vector3(0.42, 0.96, -0.22)
	root.add_child(lantern)
	return root


static func build_oil_lantern(energy: float = 2.4, light_range: float = 7.0, phase: float = 0.0) -> Node3D:
	var root: Node3D = Node3D.new()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var glass: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.824, 0.29), 3.4, 0.92)

	root.add_child(_cyl(0.13, 0.16, 0.07, Vector3(0.0, 0.035, 0.0), brass, Vector3.ZERO, 10))
	root.add_child(_cyl(0.095, 0.105, 0.22, Vector3(0.0, 0.18, 0.0), glass, Vector3.ZERO, 12))
	root.add_child(_cyl(0.07, 0.15, 0.10, Vector3(0.0, 0.33, 0.0), copper, Vector3.ZERO, 10))
	root.add_child(_torus(0.04, 0.06, Vector3(0.0, 0.41, 0.0), brass, Vector3(90.0, 0.0, 0.0)))

	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		root.add_child(_cyl(0.012, 0.012, 0.24, Vector3(cos(a) * 0.115, 0.18, sin(a) * 0.115), brass, Vector3.ZERO, 6))

	var fl: FlickerLight3D = FlickerLight3D.new()
	fl.position = Vector3(0.0, 0.24, 0.0)
	fl.light_color = Color(1.0, 0.824, 0.29)
	fl.base_energy = energy
	fl.omni_range = light_range
	fl.phase_offset = phase
	root.add_child(fl)
	return root


static func build_hanging_chandelier(energy: float = 3.2, light_range: float = 11.5) -> Node3D:
	## Overhead ceiling chandelier mounted high above the play space (zero camera obstruction!).
	var root: Node3D = Node3D.new()
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()

	root.add_child(_cyl(0.04, 0.04, 1.35, Vector3(0.0, 0.68, 0.0), iron, Vector3.ZERO, 8))
	root.add_child(_torus(0.62, 0.72, Vector3(0.0, 0.0, 0.0), brass))
	for i in 3:
		var ang: float = float(i) * (TAU / 3.0)
		var lx: float = cos(ang) * 0.66
		var lz: float = sin(ang) * 0.66
		root.add_child(_cyl(0.02, 0.02, 0.68, Vector3(lx * 0.5, 0.32, lz * 0.5), iron, Vector3(sin(ang) * 45.0, 0.0, -cos(ang) * 45.0), 6))
		var globe: MeshInstance3D = _cyl(0.11, 0.11, 0.24, Vector3(lx, -0.14, lz), ProceduralMaterials.glowing_glass(Color(1.0, 0.824, 0.29), 3.6, 0.94), Vector3.ZERO, 12)
		root.add_child(globe)

	var fl: FlickerLight3D = FlickerLight3D.new()
	fl.position = Vector3(0.0, -0.22, 0.0)
	fl.light_color = Color(1.0, 0.824, 0.29)
	fl.base_energy = energy
	fl.flicker_amplitude = 0.20
	fl.omni_range = light_range
	fl.shadow_enabled = true
	root.add_child(fl)
	return root


static func build_wall_sconce(energy: float = 2.0, light_range: float = 8.0, phase: float = 0.0) -> Node3D:
	var root: Node3D = Node3D.new()
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	root.add_child(_box(Vector3(0.24, 0.38, 0.06), Vector3(0.0, 0.0, 0.0), iron))
	root.add_child(_box(Vector3(0.07, 0.07, 0.34), Vector3(0.0, 0.04, 0.18), brass))
	var lan: Node3D = build_oil_lantern(energy, light_range, phase)
	lan.position = Vector3(0.0, -0.14, 0.32)
	root.add_child(lan)
	return root


static func build_district_door() -> Node3D:
	## Arched steampunk workshop exit door on the east wall with iron straps, round porthole window,
	## and warm dusk sunset light spill entering the room.
	var root: Node3D = Node3D.new()
	root.name = "DistrictArchwayDoor"
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var wood: Material = ProceduralMaterials.textured_wood(Color(0.26, 0.15, 0.09))
	var dusk_glass: Material = ProceduralMaterials.glowing_glass(Color(1.0, 0.66, 0.34), 2.8, 0.94)

	# Archway frame pilasters & segmented arch top (facing -X into workshop)
	root.add_child(_box(Vector3(0.38, 2.55, 0.28), Vector3(0.0, 1.275, -1.04), iron))
	root.add_child(_box(Vector3(0.38, 2.55, 0.28), Vector3(0.0, 1.275, 1.04), iron))
	root.add_child(_box(Vector3(0.42, 0.26, 2.38), Vector3(0.0, 2.62, 0.0), iron))
	root.add_child(_torus(0.86, 1.08, Vector3(0.0, 2.15, 0.0), brass, Vector3(0.0, 0.0, 90.0)))

	# Heavy timber door leaf + iron hinge straps + brass handle
	root.add_child(_box(Vector3(0.18, 2.52, 1.82), Vector3(0.06, 1.26, 0.0), wood))
	for sy: float in [0.48, 1.18, 2.08]:
		root.add_child(_box(Vector3(0.24, 0.11, 1.80), Vector3(0.05, sy, 0.0), iron))
	root.add_child(_cyl(0.04, 0.04, 0.22, Vector3(-0.08, 1.18, 0.68), brass, Vector3(0.0, 0.0, 90.0), 10))

	# Round brass-framed porthole glowing with dusk light
	root.add_child(_torus(0.26, 0.34, Vector3(-0.04, 1.72, 0.0), brass, Vector3(0.0, 0.0, 90.0)))
	root.add_child(_cyl(0.26, 0.26, 0.06, Vector3(-0.03, 1.72, 0.0), dusk_glass, Vector3(0.0, 0.0, 90.0), 16))

	# Warm dusk fill light spilling in through the porthole & door gap
	var dusk_fill: OmniLight3D = OmniLight3D.new()
	dusk_fill.position = Vector3(-1.05, 1.72, 0.0)
	dusk_fill.light_color = Color(0.95, 0.65, 0.42)
	dusk_fill.light_energy = 1.9
	dusk_fill.omni_range = 8.5
	root.add_child(dusk_fill)
	return root


static func build_chalkboard() -> Node3D:
	## Framed Curriculum Chalkboard with chalk tray and procedural ML sketches (loss curve + scatter).
	var root: Node3D = Node3D.new()
	root.name = "ChalkboardProp"
	var wood: Material = ProceduralMaterials.textured_wood(Color(0.24, 0.14, 0.08))
	var brass: Material = ProceduralMaterials.brushed_brass()
	var chalk_mat: Material = ProceduralMaterials.chalkboard_curriculum()

	# Slate canvas (facing +Z)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(3.55, 1.98)
	root.add_child(_mesh_node(quad, Vector3(0.0, 0.0, 0.06), chalk_mat))
	# Back & beveled timber/brass outer frame
	root.add_child(_box(Vector3(3.65, 2.08, 0.08), Vector3(0.0, 0.0, 0.0), wood))
	root.add_child(_box(Vector3(3.84, 0.14, 0.14), Vector3(0.0, 1.05, 0.03), brass))
	root.add_child(_box(Vector3(3.84, 0.14, 0.14), Vector3(0.0, -1.05, 0.03), brass))
	root.add_child(_box(Vector3(0.14, 2.22, 0.14), Vector3(-1.86, 0.0, 0.03), brass))
	root.add_child(_box(Vector3(0.14, 2.22, 0.14), Vector3(1.86, 0.0, 0.03), brass))
	# Chalk ledge + chalk sticks
	root.add_child(_box(Vector3(3.6, 0.06, 0.22), Vector3(0.0, -1.12, 0.12), wood))
	root.add_child(_cyl(0.02, 0.02, 0.16, Vector3(-0.6, -1.07, 0.16), ProceduralMaterials.parchment_pbr(), Vector3(0.0, 0.0, 90.0), 8))
	root.add_child(_box(Vector3(0.22, 0.07, 0.10), Vector3(0.55, -1.06, 0.15), ProceduralMaterials.leather_pbr()))
	return root


static func build_wall_pipe_with_valve(pipe_len: float = 14.4) -> Node3D:
	## Overhead horizontal copper steam pipe with flanged collars and spoked crimson valve wheel.
	var root: Node3D = Node3D.new()
	var copper: Material = ProceduralMaterials.oxidized_copper()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var valve_mat: Material = ProceduralMaterials.crimson_valve_metal()

	root.add_child(_cyl(0.11, 0.11, pipe_len, Vector3.ZERO, copper, Vector3(0.0, 0.0, 90.0), 12))
	for fx: float in [-5.2, -1.8, 1.8, 5.2]:
		if absf(fx) < pipe_len * 0.48:
			root.add_child(_cyl(0.16, 0.16, 0.16, Vector3(fx, 0.0, 0.0), brass, Vector3(0.0, 0.0, 90.0), 12))

	# Valve assembly
	var valve: Node3D = Node3D.new()
	valve.position = Vector3(-3.2, -0.18, 0.24)
	root.add_child(valve)
	valve.add_child(_cyl(0.045, 0.045, 0.28, Vector3(0.0, 0.08, -0.12), brass, Vector3(90.0, 0.0, 0.0), 10))
	valve.add_child(_torus(0.20, 0.26, Vector3.ZERO, valve_mat, Vector3(90.0, 0.0, 0.0)))
	for ang_deg: float in [0.0, 45.0, 90.0, 135.0]:
		valve.add_child(_cyl(0.02, 0.02, 0.44, Vector3.ZERO, valve_mat, Vector3(0.0, 0.0, ang_deg), 6))
	return root


static func build_tool_rack() -> Node3D:
	var root: Node3D = Node3D.new()
	var wood: Material = ProceduralMaterials.textured_wood(Color(0.24, 0.15, 0.09))
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var copper: Material = ProceduralMaterials.oxidized_copper()

	root.add_child(_box(Vector3(1.85, 0.85, 0.08), Vector3.ZERO, wood))
	root.add_child(_cyl(0.025, 0.025, 1.72, Vector3(0.0, 0.24, 0.08), brass, Vector3(0.0, 0.0, 90.0), 8))
	# Hanging wrenches, hammers, spare gears
	for tx: float in [-0.65, -0.30, 0.05]:
		root.add_child(_box(Vector3(0.07, 0.48, 0.04), Vector3(tx, -0.04, 0.09), iron))
		root.add_child(_torus(0.05, 0.09, Vector3(tx, -0.28, 0.09), brass, Vector3(90.0, 0.0, 0.0)))
	root.add_child(_torus(0.14, 0.22, Vector3(0.55, -0.05, 0.09), copper, Vector3(90.0, 0.0, 0.0)))
	return root


static func build_crate_cluster() -> Node3D:
	var root: Node3D = Node3D.new()
	var wood_a: Material = ProceduralMaterials.textured_wood(Color(0.35, 0.23, 0.13))
	var wood_b: Material = ProceduralMaterials.textured_wood(Color(0.27, 0.18, 0.11))
	var iron: Material = ProceduralMaterials.forged_iron()

	var c1: Node3D = _framed_crate(Vector3(0.95, 0.85, 0.95), wood_a, iron)
	c1.position = Vector3(0.0, 0.425, 0.0)
	root.add_child(c1)

	var c2: Node3D = _framed_crate(Vector3(0.75, 0.70, 0.75), wood_b, iron)
	c2.position = Vector3(0.92, 0.35, 0.18)
	c2.rotation_degrees = Vector3(0.0, -16.0, 0.0)
	root.add_child(c2)

	var c3: Node3D = _framed_crate(Vector3(0.62, 0.58, 0.62), wood_a, iron)
	c3.position = Vector3(0.12, 1.14, -0.04)
	c3.rotation_degrees = Vector3(0.0, 14.0, 0.0)
	root.add_child(c3)
	return root


static func _framed_crate(sz: Vector3, wood: Material, iron: Material) -> Node3D:
	var n: Node3D = Node3D.new()
	n.add_child(_box(sz, Vector3.ZERO, wood))
	n.add_child(_box(Vector3(sz.x + 0.04, 0.08, sz.z + 0.04), Vector3(0.0, sz.y * 0.44, 0.0), iron))
	n.add_child(_box(Vector3(sz.x + 0.04, 0.08, sz.z + 0.04), Vector3(0.0, -sz.y * 0.44, 0.0), iron))
	return n


static func _make_soft_circle_texture() -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.45), Color(1.0, 1.0, 1.0, 0.0)])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	return tex


static func build_dust_motes_particles(box_extents: Vector3, col: Color = Color(1.0, 0.88, 0.55, 0.45), count: int = 42) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = count
	p.lifetime = 6.0
	p.preprocess = 3.0
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box_extents
	pm.gravity = Vector3(0.0, 0.035, 0.0)
	pm.initial_velocity_min = 0.04
	pm.initial_velocity_max = 0.12
	pm.direction = Vector3(0.2, 0.6, 0.1)
	pm.spread = 180.0
	pm.scale_min = 0.05
	pm.scale_max = 0.12
	pm.color = col
	p.process_material = pm

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = col
	mat.albedo_texture = _make_soft_circle_texture()
	quad.material = mat
	p.draw_pass_1 = quad
	return p


static func build_steam_vent_particles(col: Color = Color(0.85, 0.88, 0.90, 0.22), count: int = 24) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = count
	p.lifetime = 2.6
	p.preprocess = 1.5
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.12
	pm.direction = Vector3(0.15, 0.85, 0.25)
	pm.spread = 24.0
	pm.gravity = Vector3(0.0, 0.25, 0.0)
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.85
	pm.scale_min = 0.30
	pm.scale_max = 0.95
	pm.color = col
	p.process_material = pm

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.62, 0.62)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = col
	mat.albedo_texture = _make_soft_circle_texture()
	quad.material = mat
	p.draw_pass_1 = quad
	return p
