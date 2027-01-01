class_name ZoneBase
extends Node3D

## Base builder for HINEL v1.10 HD-2D 3D zones.
## Configures Forward+ WorldEnvironment (AgX, SSAO, SSIL, HDR Glow, Volumetric Fog)
## and provides collision-backed architectural helpers.

var zone_id: String = ""
var zone_title: String = ""
var zone_subtitle: String = ""
var camera_bounds_xz: Rect2 = Rect2(-6.0, -3.5, 12.0, 7.0)
var spawn_points: Dictionary = {"default": Vector3(0.0, 0.0, 2.0)}


func get_spawn_position(tag: String) -> Vector3:
	if spawn_points.has(tag):
		return spawn_points[tag]
	return spawn_points.get("default", Vector3.ZERO)


func add_solid_box(pos: Vector3, size: Vector3, mat: Material, node_name: String = "Block") -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1 << 0 # layer 1 = world
	body.collision_mask = 0

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	add_child(body)
	return body


func add_walkable_ramp(
	x_start: float,
	y_start: float,
	x_end: float,
	y_end: float,
	z_center: float,
	width_z: float,
	mat: Material,
	node_name: String = "Ramp"
) -> StaticBody3D:
	## Sloped collision-backed ramp whose top face runs flush from (x_start, y_start) to (x_end, y_end).
	var dx: float = x_end - x_start
	var dy: float = y_end - y_start
	var run_len: float = sqrt(dx * dx + dy * dy)
	var angle_z: float = atan2(dy, dx)
	var thickness: float = 0.60

	var mid: Vector3 = Vector3((x_start + x_end) * 0.5, (y_start + y_end) * 0.5, z_center)
	var inward_normal: Vector3 = Vector3(sin(angle_z), -cos(angle_z), 0.0)
	var ramp_size: Vector3 = Vector3(run_len + 0.16, thickness, width_z)

	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = mid + inward_normal * (thickness * 0.5)
	body.rotation = Vector3(0.0, 0.0, angle_z)
	body.collision_layer = 1 << 0
	body.collision_mask = 0

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = ramp_size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = ramp_size
	col.shape = shape
	body.add_child(col)

	add_child(body)
	return body


func add_invisible_boundary(pos: Vector3, size: Vector3, node_name: String = "Boundary") -> StaticBody3D:
	## Invisible physics collider (keeps foreground clean with zero ugly brown wall bars!).
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1 << 0
	body.collision_mask = 0

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	add_child(body)
	return body


func add_decor_box(pos: Vector3, size: Vector3, mat: Material, parent: Node = self) -> MeshInstance3D:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.position = pos
	mesh_inst.material_override = mat
	parent.add_child(mesh_inst)
	return mesh_inst


func tag_clutter_lod(node: Node) -> void:
	## Marks non-hero clutter meshes so PlatformGraphics applies visibility_range_end on Mobile tiers.
	if node == null:
		return
	if node is MeshInstance3D:
		node.add_to_group("clutter_lod")
	for child: Node in node.get_children():
		tag_clutter_lod(child)


func add_interactable(
	pos: Vector3,
	pid: String,
	plabel: String,
	akind: String,
	tid: String,
	cond: Dictionary = {},
	stag: String = "default",
	radius: float = 1.85,
	highlight_node: Node3D = null,
	anchor_world_pos: Vector3 = Vector3.ZERO
) -> InteractableProp:
	var prop: InteractableProp = InteractableProp.new()
	prop.position = pos
	prop.prop_id = pid
	prop.label = plabel
	prop.action_kind = akind
	prop.target_id = tid
	prop.condition = cond
	prop.spawn_tag = stag
	prop.trigger_radius = radius
	prop.highlight_target = highlight_node
	if anchor_world_pos != Vector3.ZERO:
		prop.use_explicit_anchor = true
		prop.explicit_anchor_pos = anchor_world_pos
	add_child(prop)
	return prop


func setup_steampunk_environment(
	bg_col: Color,
	ambient_col: Color,
	ambient_energy: float,
	fog_col: Color,
	vol_fog_density: float,
	sun_col: Color,
	sun_energy: float,
	sun_rot_deg: Vector3 = Vector3(-42.0, -32.0, 0.0)
) -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "KeyDirectionalLight"
	sun.rotation_degrees = sun_rot_deg
	sun.light_color = sun_col
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg_col
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient_col
	env.ambient_light_energy = ambient_energy

	# Forward+ High-Craft Rendering Pipeline: AgX + SSAO + SSIL + HDR Glow + Volumetric Fog
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05

	env.ssao_enabled = true
	env.ssao_radius = 1.15
	env.ssao_intensity = 1.45

	env.ssil_enabled = true
	env.ssil_radius = 3.2
	env.ssil_intensity = 0.85

	env.glow_enabled = true
	env.glow_hdr_threshold = 1.05
	env.glow_bloom = 0.25
	env.glow_intensity = 0.58

	# Thin atmospheric haze + volumetric fog catching lantern & teal workbench beams
	env.fog_enabled = true
	env.fog_light_color = fog_col
	env.fog_density = vol_fog_density * 0.65

	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = clampf(vol_fog_density, 0.012, 0.028)
	env.volumetric_fog_albedo = fog_col.lightened(0.25)
	env.volumetric_fog_emission = fog_col * 0.25
	env.volumetric_fog_anisotropy = 0.35

	var we: WorldEnvironment = WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)
