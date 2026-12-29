class_name SingularityProps
extends RefCounted

## Cosmic Singularity Finale Architecture & VFX Factory for Zone 8 (Pusat Frontal).
## Builds the nested rotating Singularity Gyroscope Rings, Grand Synthesis Memory Resonators,
## Dimensional Lightning Arc meshes, Orbital Crystal Shards MultiMesh, and Vortex Pull particles.


static func _mesh(m: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi


static func _cyl(tr: float, br: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 8) -> MeshInstance3D:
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


static func build_singularity_core_monument(pos: Vector3) -> Dictionary:
	## Colossal nested brass-and-obsidian gyroscope rings framing the Final Singularity Core eye.
	var root: Node3D = Node3D.new()
	root.name = "SingularityCoreMonument"
	root.position = pos

	var obsidian: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.10, 0.06, 0.16), Color(0.06, 0.03, 0.10), Color(0.247, 0.78, 0.68), 0.25, 1.0
	)
	var brass: Material = ProceduralMaterials.brushed_brass()
	var core_mat: StandardMaterial3D = ProceduralMaterials.glowing_glass(Color(0.92, 0.30, 1.0), 4.0, 0.96)

	root.add_child(_cyl(2.2, 2.7, 0.55, Vector3(0.0, 0.275, 0.0), obsidian, Vector3.ZERO, 8))

	var outer_ring: Node3D = Node3D.new()
	outer_ring.position = Vector3(0.0, 3.8, 0.0)
	root.add_child(outer_ring)
	outer_ring.add_child(_torus(2.65, 2.95, Vector3.ZERO, obsidian, Vector3(90.0, 0.0, 0.0)))
	outer_ring.add_child(_torus(2.38, 2.52, Vector3.ZERO, brass, Vector3(90.0, 0.0, 0.0)))

	var inner_ring: Node3D = Node3D.new()
	inner_ring.position = Vector3(0.0, 3.8, 0.0)
	root.add_child(inner_ring)
	inner_ring.add_child(_torus(1.68, 1.88, Vector3.ZERO, brass, Vector3(32.0, 0.0, 90.0)))

	var eye: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.85
	sph.height = 1.70
	sph.radial_segments = 16
	sph.rings = 10
	eye.mesh = sph
	eye.position = Vector3(0.0, 3.8, 0.0)
	eye.material_override = core_mat
	root.add_child(eye)

	var core_light: OmniLight3D = OmniLight3D.new()
	core_light.position = Vector3(0.0, 3.8, 0.6)
	core_light.light_color = Color(0.92, 0.30, 1.0)
	core_light.light_energy = 4.2
	core_light.omni_range = 16.0
	root.add_child(core_light)

	return {
		"root": root,
		"outer_ring": outer_ring,
		"inner_ring": inner_ring,
		"core_mat": core_mat,
		"core_light": core_light,
	}


static func build_synthesis_resonator(pos: Vector3, res_name: String) -> Dictionary:
	## Floating Memory Fragment Crystal Resonator representing one pillar of ML Grand Synthesis.
	var root: Node3D = Node3D.new()
	root.name = res_name
	root.position = pos

	var obsidian: Material = ProceduralMaterials.painterly_bevel_stone(
		Color(0.14, 0.08, 0.22), Color(0.08, 0.04, 0.14), Color(0.55, 0.22, 0.82), 0.35, 1.2
	)
	var brass: Material = ProceduralMaterials.brushed_brass()

	root.add_child(_cyl(0.52, 0.68, 0.50, Vector3(0.0, 0.25, 0.0), obsidian, Vector3.ZERO, 6))

	var crystal_pivot: Node3D = Node3D.new()
	crystal_pivot.position = Vector3(0.0, 1.95, 0.0)
	root.add_child(crystal_pivot)
	crystal_pivot.add_child(_torus(0.45, 0.52, Vector3.ZERO, brass, Vector3(72.0, 0.0, 0.0)))

	var cmat: StandardMaterial3D = ProceduralMaterials.glowing_glass(Color(0.92, 0.30, 1.0), 3.2, 0.94)
	crystal_pivot.add_child(_cyl(0.02, 0.24, 0.55, Vector3(0.0, 0.28, 0.0), cmat, Vector3.ZERO, 6))
	crystal_pivot.add_child(_cyl(0.24, 0.02, 0.55, Vector3(0.0, -0.28, 0.0), cmat, Vector3.ZERO, 6))

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 2.0, 0.2)
	light.light_color = Color(0.92, 0.30, 1.0)
	light.light_energy = 2.6
	light.omni_range = 8.0
	root.add_child(light)

	return {"root": root, "pivot": crystal_pivot, "cmat": cmat, "light": light}


static func build_lightning_arc(p0: Vector3, p1: Vector3, col: Color = Color(0.94, 0.45, 1.0), seed_val: int = 707) -> Node3D:
	## Jagged multi-segment glowing dimensional lightning bolt connecting two arena monoliths.
	var root: Node3D = Node3D.new()
	root.name = "DimensionalLightningArc"
	var mat: StandardMaterial3D = ProceduralMaterials.glowing_glass(col, 4.8, 0.92)
	var segs: int = 7
	var prev: Vector3 = p0
	for i in range(1, segs + 1):
		var t: float = float(i) / float(segs)
		var pt: Vector3 = p0.lerp(p1, t)
		if i < segs:
			pt.x += (Rng.random_at(seed_val, i * 3) - 0.5) * 1.15
			pt.y += (Rng.random_at(seed_val, i * 3 + 1) - 0.5) * 1.15
			pt.z += (Rng.random_at(seed_val, i * 3 + 2) - 0.5) * 0.85
		var vec: Vector3 = pt - prev
		var slen: float = vec.length()
		if slen > 0.02:
			var c: CylinderMesh = CylinderMesh.new()
			c.top_radius = 0.045
			c.bottom_radius = 0.045
			c.height = slen + 0.06
			c.radial_segments = 6
			var mi: MeshInstance3D = MeshInstance3D.new()
			mi.mesh = c
			mi.material_override = mat
			var up_dir: Vector3 = vec.normalized()
			var ref_axis: Vector3 = Vector3.RIGHT if absf(up_dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
			var right_axis: Vector3 = ref_axis.cross(up_dir).normalized()
			var fwd_axis: Vector3 = up_dir.cross(right_axis).normalized()
			mi.transform = Transform3D(Basis(right_axis, up_dir, fwd_axis), (prev + pt) * 0.5)
			root.add_child(mi)
		prev = pt
	return root


static func build_orbital_crystal_shards(count: int = 160, radius_min: float = 11.5, radius_max: float = 21.0, seed_val: int = 999) -> MultiMeshInstance3D:
	## Shattered obsidian & crystal shards orbiting the Singularity rim via MultiMeshInstance3D.
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var prism: CylinderMesh = CylinderMesh.new()
	prism.top_radius = 0.04
	prism.bottom_radius = 0.34
	prism.height = 1.25
	prism.radial_segments = 5
	mm.mesh = prism
	mm.instance_count = count

	for i in count:
		var a: float = Rng.random_at(seed_val, i * 5) * TAU
		var r: float = lerpf(radius_min, radius_max, Rng.random_at(seed_val, i * 5 + 1))
		var y: float = lerpf(-2.2, 7.2, Rng.random_at(seed_val, i * 5 + 2))
		var sc: float = lerpf(0.45, 1.65, Rng.random_at(seed_val, i * 5 + 3))
		var rot: float = Rng.random_at(seed_val, i * 5 + 4) * TAU
		var basis: Basis = Basis.from_euler(Vector3(rot * 0.4, rot, rot * 0.6)).scaled(Vector3(sc, sc, sc))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(cos(a) * r, y, sin(a) * r)))

	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "OrbitalCrystalShards"
	mmi.multimesh = mm
	mmi.material_override = ProceduralMaterials.painterly_bevel_stone(
		Color(0.16, 0.08, 0.28), Color(0.10, 0.04, 0.18), Color(0.86, 0.34, 0.98), 0.55, 1.4
	)
	return mmi
