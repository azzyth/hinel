class_name CombatVfx3D
extends Node3D

## Stylized 3D comic-steampunk combat VFX generator for HINEL:
## - Directional Smear Arcs & Lances (crisp unshaded geometry, zero motion blur)
## - Ensemble Vote 3-Clone holographic HINEL-0 shadows firing converging beams
## - K-Means Pulse 3-centroid shockwave + inertia spokes
## - L2 Anchor brass-teal stabilizer pylon in the arena
## - Backprop Chain 3-stage reverse chain-rule lightning (L3 -> L2 -> L1)
## - Feature Forge prismatic beam, Momentum Surge ring, and dual-tier spark bursts.

static func _make_unshaded_mat(col: Color, energy: float = 2.4, alpha: float = 0.88) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = Color(col.r, col.g, col.b, 1.0)
	m.emission_energy_multiplier = energy
	return m


static func spawn_smear_slash(parent: Node3D, origin: Vector3, target: Vector3, col: Color, scale_mult: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var root: Node3D = Node3D.new()
	root.name = "SmearSlashVfx"
	parent.add_child(root)
	var mid: Vector3 = origin.lerp(target, 0.35) + Vector3(0.0, 1.05, 0.0)
	root.global_position = mid
	var dir: Vector3 = target - origin
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		root.rotation.y = atan2(dir.x, dir.z)

	# Crescent smear wedge + outer ink edge (snaps in 2 frames, dissolves crisply)
	var arc: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.78 * scale_mult
	torus.outer_radius = 1.38 * scale_mult
	torus.rings = 14
	torus.ring_segments = 6
	arc.mesh = torus
	arc.scale = Vector3(1.25, 0.14, 1.65)
	arc.rotation = Vector3(0.22, 0.0, 0.35)
	var mat: StandardMaterial3D = _make_unshaded_mat(col, 3.0, 0.92)
	arc.material_override = mat
	root.add_child(arc)

	# Secondary inner white-gold flash core
	var core: MeshInstance3D = MeshInstance3D.new()
	core.mesh = torus
	core.scale = Vector3(1.05, 0.09, 1.35)
	core.rotation = Vector3(0.22, 0.12, 0.35)
	var cmat: StandardMaterial3D = _make_unshaded_mat(Color(1.0, 0.95, 0.78), 3.6, 0.85)
	core.material_override = cmat
	root.add_child(core)

	var tw: Tween = root.create_tween()
	tw.set_ignore_time_scale(true)
	tw.parallel().tween_property(arc, "rotation:y", 1.35, 0.14).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.parallel().tween_property(cmat, "albedo_color:a", 0.0, 0.13)
	tw.tween_callback(root.queue_free)


static func spawn_smear_beam(parent: Node3D, start_pos: Vector3, end_pos: Vector3, col: Color, thickness: float = 0.16, duration: float = 0.22) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var diff: Vector3 = end_pos - start_pos
	var dist: float = maxf(0.2, diff.length())
	var root: Node3D = Node3D.new()
	root.name = "SmearBeamVfx"
	parent.add_child(root)
	root.global_position = start_pos.lerp(end_pos, 0.5)
	if dist > 0.01:
		var up: Vector3 = Vector3.UP if absf(diff.normalized().dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		root.look_at(end_pos, up)

	var beam: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = thickness
	cyl.bottom_radius = thickness * 1.35
	cyl.height = dist
	cyl.radial_segments = 8
	beam.mesh = cyl
	beam.rotation.x = PI * 0.5
	var mat: StandardMaterial3D = _make_unshaded_mat(col, 3.2, 0.92)
	beam.material_override = mat
	root.add_child(beam)

	var core: MeshInstance3D = MeshInstance3D.new()
	var ccyl: CylinderMesh = CylinderMesh.new()
	ccyl.top_radius = thickness * 0.45
	ccyl.bottom_radius = thickness * 0.45
	ccyl.height = dist
	ccyl.radial_segments = 6
	core.mesh = ccyl
	core.rotation.x = PI * 0.5
	var cmat: StandardMaterial3D = _make_unshaded_mat(Color(1.0, 0.97, 0.88), 4.0, 0.95)
	core.material_override = cmat
	root.add_child(core)

	var tw: Tween = root.create_tween()
	tw.set_ignore_time_scale(true)
	tw.parallel().tween_property(beam, "scale", Vector3(0.15, 1.0, 0.15), duration)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.parallel().tween_property(cmat, "albedo_color:a", 0.0, duration * 0.75)
	tw.tween_callback(root.queue_free)


static func spawn_spark_burst(parent: Node3D, world_pos: Vector3, col: Color, count: int = 10, spread: float = 1.6) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var mobile: bool = PlatformGraphics != null and PlatformGraphics.is_mobile_graphics_tier()
	var actual_count: int = maxi(4, int(roundf(float(count) * (0.5 if mobile else 1.0))))
	var root: Node3D = Node3D.new()
	root.name = "SparkBurstVfx"
	parent.add_child(root)
	root.global_position = world_pos

	var mat: StandardMaterial3D = _make_unshaded_mat(col, 3.0, 0.96)
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.10, 0.10, 0.34)
	var tw: Tween = root.create_tween()
	tw.set_ignore_time_scale(true)
	for i in actual_count:
		var ang: float = (TAU / float(actual_count)) * float(i) + 0.25
		var elev: float = 0.25 + fmod(float(i) * 0.37, 0.85)
		var dir: Vector3 = Vector3(cos(ang), elev, sin(ang)).normalized()
		var shard: MeshInstance3D = MeshInstance3D.new()
		shard.mesh = box
		shard.material_override = mat
		shard.rotation = Vector3(-elev * 0.8, ang, 0.0)
		root.add_child(shard)
		tw.parallel().tween_property(shard, "position", dir * spread, 0.26).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(shard, "scale", Vector3(0.05, 0.05, 0.05), 0.26)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.26)
	tw.tween_callback(root.queue_free)


static func spawn_kmeans_pulse(parent: Node3D, center_pos: Vector3, enemy_pos: Vector3) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var root: Node3D = Node3D.new()
	root.name = "KMeansPulseVfx"
	parent.add_child(root)
	root.global_position = Vector3(center_pos.x, 0.12, center_pos.z)

	# Expanding teal ring
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.04
	ring.mesh = torus
	var rmat: StandardMaterial3D = _make_unshaded_mat(Color(0.28, 0.94, 0.84), 2.8, 0.90)
	ring.material_override = rmat
	root.add_child(ring)

	# 3 Cluster Centroids + inertia spokes pulling toward enemy
	var palette: Array[Color] = [
		Color(0.30, 0.95, 0.82),
		Color(1.0, 0.84, 0.32),
		Color(0.84, 0.44, 0.98),
	]
	var tw: Tween = root.create_tween()
	tw.set_ignore_time_scale(true)
	tw.parallel().tween_property(ring, "scale", Vector3(4.6, 1.0, 4.6), 0.42).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(rmat, "albedo_color:a", 0.0, 0.46)

	for ci in 3:
		var ang: float = float(ci) * (TAU / 3.0) + 0.4
		var c_world: Vector3 = enemy_pos + Vector3(cos(ang) * 2.1, 1.15, sin(ang) * 2.1)
		var orb: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 0.24
		sp.height = 0.48
		orb.mesh = sp
		var omat: StandardMaterial3D = _make_unshaded_mat(palette[ci], 3.2, 0.95)
		orb.material_override = omat
		root.add_child(orb)
		orb.global_position = c_world
		spawn_smear_beam(parent, c_world, enemy_pos + Vector3(0.0, 1.1, 0.0), palette[ci], 0.08, 0.42)
		tw.parallel().tween_property(orb, "scale", Vector3(0.05, 0.05, 0.05), 0.45)
		tw.parallel().tween_property(omat, "albedo_color:a", 0.0, 0.45)

	tw.tween_callback(root.queue_free)


static func spawn_ensemble_clones(parent: Node3D, companion_pos: Vector3, enemy_pos: Vector3) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var offsets: Array[Vector3] = [
		Vector3(-2.1, 0.0, 0.35),
		Vector3(0.0, 0.45, -0.65),
		Vector3(2.1, 0.0, 0.35),
	]
	var colors: Array[Color] = [
		Color(0.28, 0.96, 0.82),
		Color(1.0, 0.86, 0.34),
		Color(0.55, 0.94, 1.0),
	]
	var root: Node3D = Node3D.new()
	root.name = "EnsembleClonesVfx"
	parent.add_child(root)

	var tw: Tween = root.create_tween()
	tw.set_ignore_time_scale(true)
	for i in 3:
		var clone_pos: Vector3 = companion_pos + offsets[i] + Vector3(0.0, 0.95, 0.0)
		var sil: MeshInstance3D = MeshInstance3D.new()
		var cap: CapsuleMesh = CapsuleMesh.new()
		cap.radius = 0.34
		cap.height = 1.05
		sil.mesh = cap
		var smat: StandardMaterial3D = _make_unshaded_mat(colors[i], 2.8, 0.82)
		sil.material_override = smat
		root.add_child(sil)
		sil.global_position = clone_pos
		# Brass crown ring around each Random Forest clone
		var halo: MeshInstance3D = MeshInstance3D.new()
		var t: TorusMesh = TorusMesh.new()
		t.inner_radius = 0.38
		t.outer_radius = 0.46
		halo.mesh = t
		halo.position = Vector3(0.0, 0.42, 0.0)
		halo.material_override = smat
		sil.add_child(halo)

		spawn_smear_beam(parent, clone_pos, enemy_pos + Vector3(0.0, 1.15, 0.0), colors[i], 0.14, 0.30)
		tw.parallel().tween_property(sil, "scale", Vector3(1.3, 0.1, 1.3), 0.36)
		tw.parallel().tween_property(smat, "albedo_color:a", 0.0, 0.36)
	tw.tween_callback(root.queue_free)


static func spawn_backprop_chain(parent: Node3D, enemy_pos: Vector3, companion_pos: Vector3) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var p3: Vector3 = enemy_pos + Vector3(0.0, 1.85, 0.0)
	var p2: Vector3 = enemy_pos.lerp(companion_pos, 0.45) + Vector3(1.4, 1.35, 0.0)
	var p1: Vector3 = enemy_pos + Vector3(-1.2, 0.95, 0.35)
	var core_hit: Vector3 = enemy_pos + Vector3(0.0, 1.0, 0.0)

	# 3-stage reverse chain rule arcs (L3 -> L2 -> L1 -> Core)
	spawn_smear_beam(parent, p3, p2, Color(1.0, 0.84, 0.28), 0.16, 0.34)
	spawn_smear_beam(parent, p2, p1, Color(1.0, 0.56, 0.22), 0.18, 0.38)
	spawn_smear_beam(parent, p1, core_hit, Color(0.32, 0.98, 0.86), 0.24, 0.44)
	spawn_spark_burst(parent, core_hit, Color(1.0, 0.82, 0.28), 14, 2.2)


static func spawn_l2_anchor_pylon(parent: Node3D, world_pos: Vector3, duration: float = 8.0) -> Node3D:
	if parent == null or not is_instance_valid(parent):
		return null
	var root: Node3D = Node3D.new()
	root.name = "L2AnchorPylon"
	parent.add_child(root)
	root.global_position = Vector3(world_pos.x, 0.0, world_pos.z)

	var stake: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.14
	cyl.bottom_radius = 0.24
	cyl.height = 1.65
	stake.mesh = cyl
	stake.position = Vector3(0.0, 0.82, 0.0)
	stake.material_override = _make_unshaded_mat(Color(0.54, 0.84, 1.0), 2.2, 0.92)
	root.add_child(stake)

	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 2.65
	torus.outer_radius = 2.82
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.08, 0.0)
	ring.material_override = _make_unshaded_mat(Color(0.28, 0.86, 0.96), 1.8, 0.52)
	root.add_child(ring)

	var tw: Tween = root.create_tween()
	tw.tween_interval(maxf(0.5, duration - 0.35))
	tw.tween_property(root, "scale", Vector3(0.05, 0.05, 0.05), 0.35)
	tw.tween_callback(root.queue_free)
	return root


static func spawn_dome_pulse(parent: Node3D, world_pos: Vector3, col: Color, max_radius: float = 2.8, duration: float = 0.42) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var dome: MeshInstance3D = MeshInstance3D.new()
	dome.name = "DomePulseVfx"
	var sp: SphereMesh = SphereMesh.new()
	sp.radius = 0.65
	sp.height = 1.3
	dome.mesh = sp
	var mat: StandardMaterial3D = _make_unshaded_mat(col, 2.8, 0.55)
	dome.material_override = mat
	parent.add_child(dome)
	dome.global_position = world_pos + Vector3(0.0, 1.0, 0.0)

	var tw: Tween = dome.create_tween()
	tw.set_ignore_time_scale(true)
	tw.parallel().tween_property(dome, "scale", Vector3(max_radius, max_radius, max_radius), duration).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_callback(dome.queue_free)
