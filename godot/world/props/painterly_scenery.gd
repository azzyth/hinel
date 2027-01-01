class_name PainterlyScenery
extends RefCounted

## HINEL's original hand-painted "brass and banyan" look: layered parallax vistas, painted sky,
## lake or cloud sea, foreground plants and per-theme light. Everything is procedural.

const DIR: String = "res://assets/shaders/painted/"
const VISTA_OFFSET: Vector3 = Vector3(0.0, 4.1, 9.6)

# layer: [kind, z, height, lit, shade, haze]
const THEMES: Dictionary = {
	"dawn_city": {
		"sky": ["#7FA7D9", "#FFD9A8", "#6B5A63", "#FFF0DA"], "haze": "#F2C9A6", "water": ["#3F5C73", "#F4C99B", "#FFF1D6"],
		"layers": [[3, -13.0, 5.0, "#C97B55", "#5B3A4A", 0.10], [2, -21.0, 7.5, "#C89272", "#6E5268", 0.30], [0, -36.0, 10.0, "#B7909E", "#7A6588", 0.48], [0, -52.0, 14.0, "#C9A9B8", "#9B86A6", 0.62]],
		"plant": ["#1F4A38", "#8FB54A", "#FF8F6B"], "sun": ["#FFD9A0", 1.15], "ambient": ["#8A7A96", 0.80], "fog": "#E9B99A",
	},
	"neon_city": {
		"sky": ["#14204A", "#6A4A86", "#0C1228", "#8E6BB0"], "haze": "#4D4378", "water": ["#0E1A34", "#4A3D72", "#48F2E0"], "stars": 0.7,
		"layers": [[3, -13.0, 5.5, "#35507A", "#111A38", 0.08], [3, -21.0, 8.0, "#4B4D80", "#222452", 0.25], [2, -34.0, 11.0, "#5E5590", "#332E66", 0.45], [0, -52.0, 14.0, "#6D5C96", "#453C76", 0.60]],
		"plant": ["#102A3A", "#2E8A7A", "#FF6BD0"], "sun": ["#AFC4FF", 0.75], "ambient": ["#5C5C9A", 0.90], "fog": "#3E3A6E",
	},
	"harbor": {
		"sky": ["#5FA6CF", "#DDF1E6", "#33636B", "#FFFFFF"], "haze": "#BFE3DA", "water": ["#16606B", "#A8DCD3", "#F2FFF8"],
		"layers": [[4, -13.0, 5.5, "#A77A55", "#43424A", 0.08], [7, -23.0, 6.5, "#6FA88A", "#2E5C66", 0.30], [0, -36.0, 10.0, "#82B4B4", "#4F8494", 0.50], [0, -52.0, 14.0, "#A9CFD0", "#7FA9B8", 0.62]],
		"plant": ["#13463F", "#5FB27A", "#FFC15C"], "sun": ["#FFF0CF", 1.20], "ambient": ["#6E93A0", 0.80], "fog": "#BFE3DA",
	},
	"forest": {
		"sky": ["#79C3CF", "#EAF6D2", "#2C5A45", "#FFFDEB"], "haze": "#CBE8C6", "water": ["#1F665C", "#BFE6CC", "#F6FFE8"],
		"layers": [[1, -13.0, 5.2, "#9CCB4E", "#14503F", 0.04], [2, -21.0, 7.5, "#C9B57C", "#4F6D5C", 0.28], [1, -32.0, 8.0, "#86B978", "#3D7468", 0.48], [0, -50.0, 14.0, "#A6CBB4", "#7AA6A0", 0.62]],
		"plant": ["#0F3F2C", "#8FCB45", "#FFB3A0"], "sun": ["#FFF3B8", 1.25], "ambient": ["#5E8A6C", 0.80], "fog": "#BFE3BE",
	},
	"lotus": {
		"sky": ["#8CB9E6", "#FBE6CF", "#3F6A66", "#FFF6EE"], "haze": "#D9E4DE", "water": ["#2E6A78", "#E6E4DC", "#FFFFFF"],
		"layers": [[1, -17.0, 3.6, "#7FB870", "#1F5A52", 0.16], [2, -27.0, 7.0, "#D2A670", "#6A6070", 0.34], [1, -38.0, 7.0, "#8FBE9A", "#4E8288", 0.52], [0, -52.0, 13.0, "#B5C6D4", "#8D9EBC", 0.62]],
		"plant": ["#154A3A", "#6FC07A", "#FF9EC2"], "sun": ["#FFE8C4", 1.20], "ambient": ["#7E94A6", 0.82], "fog": "#D9E4DE",
	},
	"falls": {
		"sky": ["#67ACE0", "#E2F4F2", "#3D6A72", "#FFFFFF"], "haze": "#CDEBEA", "water": ["#3C8A93", "#D9F3EE", "#FFFFFF"], "cloud_sea": 1.0,
		"layers": [[7, -13.0, 5.5, "#B6A06A", "#3E4E48", 0.05], [7, -22.0, 9.0, "#93AE8A", "#3F6670", 0.30], [0, -36.0, 12.0, "#A2C4CC", "#6C93AC", 0.48], [0, -52.0, 16.0, "#C4DBE2", "#9BB6CB", 0.62]],
		"plant": ["#16483C", "#7BC45A", "#FFE27A"], "sun": ["#FFF4D6", 1.25], "ambient": ["#7496A8", 0.80], "fog": "#CDEBEA",
	},
	"alpine": {
		"sky": ["#5B7FC2", "#FFD3AE", "#55637E", "#FFEAD8"], "haze": "#E8CBC4", "water": ["#7F8FB4", "#F6DCCB", "#FFFFFF"], "cloud_sea": 1.0,
		"layers": [[0, -14.0, 4.6, "#F3E3DC", "#5C6488", 0.08], [2, -23.0, 7.5, "#E0AA86", "#6B5B80", 0.30], [0, -36.0, 12.0, "#F2D3CB", "#7C7CA6", 0.42], [0, -52.0, 17.0, "#F5DDD6", "#A09AC0", 0.60]],
		"plant": ["#2C4652", "#9CB49A", "#FFFFFF"], "sun": ["#FFDCAE", 1.20], "ambient": ["#8A8FB4", 0.85], "fog": "#E8CBC4",
	},
	"forge": {
		"sky": ["#2E1A2C", "#E0743C", "#160C10", "#8C4A46"], "haze": "#A9503A", "water": ["#3A1210", "#D2622C", "#FFC14A"],
		"layers": [[5, -13.0, 5.4, "#7A3B30", "#1E1018", 0.06], [5, -22.0, 8.0, "#8E4636", "#36192A", 0.26], [0, -36.0, 11.0, "#9A4C42", "#4E2438", 0.44], [0, -52.0, 15.0, "#B4624A", "#7A3848", 0.55]],
		"plant": ["#2A1614", "#9A5A32", "#FFB23E"], "sun": ["#FF9C5A", 1.05], "ambient": ["#8A5260", 0.85], "fog": "#8A3A2E",
	},
	"void": {
		"sky": ["#0A0720", "#5A2A7A", "#060312", "#7A3A9A"], "haze": "#3D2166", "water": ["#0D0724", "#4A2878", "#C07CFF"], "cloud_sea": 1.0, "stars": 1.0,
		"layers": [[6, -13.0, 5.5, "#8B5CC8", "#1D1040", 0.06], [6, -22.0, 8.5, "#6C4AA8", "#27164E", 0.24], [2, -34.0, 11.0, "#5A3C8E", "#221449", 0.42], [6, -50.0, 15.0, "#7A5AAE", "#3B2670", 0.55]],
		"plant": ["#1A0E38", "#6A46B8", "#5EF0E0"], "sun": ["#C9A8FF", 0.85], "ambient": ["#5E4A96", 0.95], "fog": "#3D2166",
	},
}


static func theme(name: String) -> Dictionary:
	return THEMES.get(name, THEMES["forest"]) as Dictionary


static func _shader_mat(file: String, params: Dictionary) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(DIR + file) as Shader
	for key: String in params:
		mat.set_shader_parameter(key, params[key])
	return mat


static func foliage_material(shape: int, base_col: Color, tip_col: Color, flower_col: Color = Color(0.98, 0.62, 0.55), sway: float = 0.14) -> ShaderMaterial:
	return _shader_mat("painted_foliage.gdshader", {
		"shape": shape, "color_base": base_col, "color_tip": tip_col, "color_flower": flower_col, "sway": sway,
	})


static func ground_material(stone_a: Color, stone_b: Color, seam: Color, seam_glow: float = 0.0) -> ShaderMaterial:
	return _shader_mat("painted_ground.gdshader", {"stone_a": stone_a, "stone_b": stone_b, "seam_color": seam, "seam_glow": seam_glow})


## Layered vista behind the north edge of a map. `edge_z` is where the walkable ground stops.
static func build_vista(theme_name: String, water_y: float = -2.4, seed_val: float = 1.0) -> Node3D:
	var t: Dictionary = theme(theme_name)
	var root: Node3D = Node3D.new()
	root.name = "PainterlyVista"
	var haze: Color = Color(str(t["haze"]))

	var water: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(150.0, 70.0)
	water.mesh = plane
	water.position = Vector3(0.0, water_y, -38.0)
	var wc: Array = t["water"]
	water.material_override = _shader_mat("painted_water.gdshader", {
		"near_color": Color(str(wc[0])), "far_color": Color(str(wc[1])), "glint_color": Color(str(wc[2])),
		"cloud_sea": float(t.get("cloud_sea", 0.0)),
	})
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)

	var idx: int = 0
	for layer: Array in t["layers"]:
		var z: float = float(layer[1])
		var size: Vector2 = Vector2(60.0 + absf(z) * 1.6, float(layer[2]))
		var card: MeshInstance3D = MeshInstance3D.new()
		card.name = "VistaLayer%d" % idx
		var quad: QuadMesh = QuadMesh.new()
		quad.size = size
		card.mesh = quad
		card.position = Vector3(0.0, water_y + size.y * 0.5 - 0.05, z)
		card.material_override = _shader_mat("painted_layer.gdshader", {
			"kind": int(layer[0]), "card_size": size, "seed": seed_val * 7.0 + float(idx) * 3.3,
			"lit_color": Color(str(layer[3])), "shade_color": Color(str(layer[4])),
			"haze": float(layer[5]), "haze_color": haze,
		})
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(card)
		idx += 1
	return root


static func scatter_cards(count: int, area: Rect2, y: float, size: Vector2, mat: Material, seed_val: int, keep_clear_z: float = -1000.0, clear_half: float = 0.0) -> MultiMeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.center_offset = Vector3(0.0, size.y * 0.5, 0.0)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	var xforms: Array[Transform3D] = []
	for i: int in count:
		var x: float = area.position.x + Rng.random_at(seed_val, i * 4) * area.size.x
		var z: float = area.position.y + Rng.random_at(seed_val, i * 4 + 1) * area.size.y
		if absf(z - keep_clear_z) < clear_half:
			continue
		var rot: float = (Rng.random_at(seed_val, i * 4 + 2) - 0.5) * 0.9
		var sc: float = lerpf(0.7, 1.3, Rng.random_at(seed_val, i * 4 + 3))
		xforms.append(Transform3D(Basis.from_euler(Vector3(0.0, rot, 0.0)).scaled(Vector3(sc, sc, sc)), Vector3(x, y, z)))
	mm.instance_count = xforms.size()
	for i: int in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


## A puffy tree crown made of painted leaf clumps (replaces smooth sphere canopies).
static func leaf_crown(center: Vector3, radii: Vector3, mat: Material, count: int, seed_val: int) -> MultiMeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.05, 0.95)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = count
	for i: int in count:
		var a: float = Rng.random_at(seed_val, i * 3) * TAU
		var h: float = Rng.random_at(seed_val, i * 3 + 1) * 2.0 - 1.0
		var r: float = sqrt(maxf(0.0, 1.0 - h * h)) * lerpf(0.45, 1.0, Rng.random_at(seed_val, i * 3 + 2))
		var offset: Vector3 = Vector3(cos(a) * r * radii.x, h * radii.y, sin(a) * r * radii.z)
		var basis: Basis = Basis.from_euler(Vector3(-0.3, sin(a) * 0.5, cos(a * 2.0) * 0.4))
		mm.set_instance_transform(i, Transform3D(basis, center + offset))
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	return mmi


## Small brass doorway with a swirl of theme light; marks the way into or out of a sub-map.
static func build_gate(theme_name: String) -> Node3D:
	var t: Dictionary = theme(theme_name)
	var root: Node3D = Node3D.new()
	root.name = "SubMapGate"
	var brass: Material = ProceduralMaterials.brushed_brass()
	for side: float in [-0.85, 0.85]:
		var post: CylinderMesh = CylinderMesh.new()
		post.top_radius = 0.11
		post.bottom_radius = 0.17
		post.height = 2.1
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = post
		mi.position = Vector3(side, 1.05, 0.0)
		mi.material_override = brass
		root.add_child(mi)
	var arch: TorusMesh = TorusMesh.new()
	arch.inner_radius = 0.76
	arch.outer_radius = 0.96
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = arch
	ring.position = Vector3(0.0, 2.05, 0.0)
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ring.material_override = brass
	root.add_child(ring)
	var glow: Color = Color(str((t["water"] as Array)[2])).lerp(Color(str((t["plant"] as Array)[2])), 0.5)
	var core_mat: StandardMaterial3D = StandardMaterial3D.new()
	core_mat.albedo_color = Color(glow, 0.55)
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 0.72
	disc.bottom_radius = 0.72
	disc.height = 0.04
	var core: MeshInstance3D = MeshInstance3D.new()
	core.mesh = disc
	core.position = ring.position
	core.rotation_degrees = ring.rotation_degrees
	core.material_override = core_mat
	root.add_child(core)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.7, 0.6)
	lamp.light_color = glow
	lamp.light_energy = 1.1
	lamp.omni_range = 4.5
	root.add_child(lamp)
	return root


## Applies painted sky, vivid tonemap and theme light on top of the zone's atmosphere profile.
static func apply_look(zone: Node, theme_name: String) -> void:
	var t: Dictionary = theme(theme_name)
	for child: Node in zone.get_children():
		if child is WorldEnvironment:
			var env: Environment = (child as WorldEnvironment).environment
			if env == null:
				continue
			var sc: Array = t["sky"]
			var sky: Sky = Sky.new()
			sky.sky_material = _shader_mat("painted_sky.gdshader", {
				"top_color": Color(str(sc[0])), "horizon_color": Color(str(sc[1])), "ground_color": Color(str(sc[2])),
				"cloud_color": Color(str(sc[3])), "stars": float(t.get("stars", 0.0)),
			})
			env.background_mode = Environment.BG_SKY
			if not _has_story_sky(env):
				env.sky = sky
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = 0.82
			env.ambient_light_color = Color(str(t["ambient"][0]))
			env.ambient_light_energy = float(t["ambient"][1]) * 0.72
			env.fog_light_color = Color(str(t["fog"]))
			env.fog_density = 0.0015
			env.fog_sky_affect = 0.0
			env.fog_aerial_perspective = 0.0
			env.volumetric_fog_density = 0.0015
			env.volumetric_fog_albedo = Color(str(t["fog"]))
			env.volumetric_fog_emission = Color.BLACK
			env.glow_bloom = 0.0
			env.glow_intensity = 0.35
			env.glow_hdr_threshold = 1.15
			env.adjustment_brightness = 1.0
			env.adjustment_contrast = 1.1
			env.adjustment_saturation = 1.16
			env.adjustment_color_correction = null
			child.set_meta("base_ambient_energy", env.ambient_light_energy)
			child.set_meta("base_fog_density", env.fog_density)
			child.set_meta("base_vol_fog_density", env.volumetric_fog_density)
			child.set_meta("base_glow_intensity", env.glow_intensity)
			child.set_meta("base_glow_bloom", env.glow_bloom)
		elif child is DirectionalLight3D:
			(child as DirectionalLight3D).light_color = Color(str(t["sun"][0]))
			(child as DirectionalLight3D).light_energy = float(t["sun"][1]) * 0.72
	_soften_god_rays(zone)


## Pusat Frontal's animated vortex sky is part of the story, so the painted sky leaves it alone.
static func _has_story_sky(env: Environment) -> bool:
	var mat: ShaderMaterial = env.sky.sky_material as ShaderMaterial if env.sky != null else null
	return mat != null and mat.shader != null and mat.shader.resource_path.ends_with("cosmic_vortex_sky.gdshader")


static func _soften_god_rays(node: Node) -> void:
	if node is MeshInstance3D and node.is_in_group("god_ray_shaft"):
		var mat: ShaderMaterial = (node as MeshInstance3D).material_override as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("opacity", 0.07)
	for child: Node in node.get_children():
		_soften_god_rays(child)
