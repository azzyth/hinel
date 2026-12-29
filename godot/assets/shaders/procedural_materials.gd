class_name ProceduralMaterials
extends RefCounted

## Central procedural PBR & ShaderMaterial library for HINEL v1.10 HD-2D 3D zones.
## Eliminates flat untextured surfaces using NoiseTexture2D normal/roughness maps,
## custom spatial shaders, and procedural ImageTextures (chalkboard sketches, woven rug).

static var _cache: Dictionary = {}


static func _resolve_tex_size(default_size: int) -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var pg: Node = tree.root.get_node_or_null("PlatformGraphics")
		if pg != null and pg.has_method("get_procedural_texture_size"):
			var tier_sz: int = int(pg.call("get_procedural_texture_size"))
			return clampi(mini(tier_sz, maxi(default_size, 512)), 128, 1024)
	return default_size


static func _make_noise_texture(
	seed_val: int,
	freq: float,
	as_normal: bool = false,
	bump_strength: float = 4.0,
	seamless: bool = true,
	tex_size: int = 256
) -> NoiseTexture2D:
	var final_sz: int = _resolve_tex_size(tex_size)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = freq
	noise.fractal_octaves = 2 if final_sz <= 128 else 4

	var tex: NoiseTexture2D = NoiseTexture2D.new()
	tex.width = final_sz
	tex.height = final_sz
	tex.seamless = seamless
	tex.noise = noise
	if as_normal:
		tex.as_normal_map = true
		tex.bump_strength = bump_strength
	return tex


static func wood_planks(half_extents: Vector2 = Vector2(7.5, 5.0)) -> ShaderMaterial:
	var key: String = "wood_planks_%s" % str(half_extents)
	if _cache.has(key):
		return _cache[key]
	var sh: Shader = load("res://assets/shaders/wood_planks.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("room_half_extents", half_extents)
	_cache[key] = mat
	return mat


static func brick_wall(baseboard_height: float = 0.85, brick_a: Color = Color(0.24, 0.13, 0.095), brick_b: Color = Color(0.17, 0.095, 0.075)) -> ShaderMaterial:
	var key: String = "brick_wall_%.2f_%s" % [baseboard_height, brick_a.to_html()]
	if _cache.has(key):
		return _cache[key]
	var sh: Shader = load("res://assets/shaders/brick_wall.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("baseboard_height", baseboard_height)
	mat.set_shader_parameter("brick_a", brick_a)
	mat.set_shader_parameter("brick_b", brick_b)
	_cache[key] = mat
	return mat


static func brushed_brass() -> ShaderMaterial:
	if _cache.has("brushed_brass"):
		return _cache["brushed_brass"]
	var sh: Shader = load("res://assets/shaders/brushed_metal.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("metal_base", Color(0.82, 0.63, 0.22))
	mat.set_shader_parameter("patina_col", Color(0.32, 0.36, 0.24))
	mat.set_shader_parameter("metallic_val", 0.88)
	mat.set_shader_parameter("rough_min", 0.25)
	mat.set_shader_parameter("rough_max", 0.50)
	mat.set_shader_parameter("patina_amount", 0.14)
	_cache["brushed_brass"] = mat
	return mat


static func oxidized_copper() -> ShaderMaterial:
	if _cache.has("oxidized_copper"):
		return _cache["oxidized_copper"]
	var sh: Shader = load("res://assets/shaders/brushed_metal.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("metal_base", Color(0.70, 0.38, 0.22))
	mat.set_shader_parameter("patina_col", Color(0.22, 0.45, 0.38))
	mat.set_shader_parameter("metallic_val", 0.85)
	mat.set_shader_parameter("rough_min", 0.28)
	mat.set_shader_parameter("rough_max", 0.55)
	mat.set_shader_parameter("patina_amount", 0.26)
	_cache["oxidized_copper"] = mat
	return mat


static func forged_iron() -> StandardMaterial3D:
	if _cache.has("forged_iron"):
		return _cache["forged_iron"]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.20, 0.18, 0.17)
	mat.metallic = 0.85
	mat.roughness = 0.46
	mat.roughness_texture = _make_noise_texture(101, 0.08, false)
	mat.normal_enabled = true
	mat.normal_texture = _make_noise_texture(102, 0.11, true, 5.5)
	mat.normal_scale = 0.65
	_cache["forged_iron"] = mat
	return mat


static func textured_wood(tint: Color = Color(0.34, 0.22, 0.13), rough: float = 0.76) -> StandardMaterial3D:
	var key: String = "wood_pbr_%s" % tint.to_html()
	if _cache.has(key):
		return _cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = 0.04
	mat.roughness = rough
	mat.roughness_texture = _make_noise_texture(201, 0.05, false)
	mat.normal_enabled = true
	mat.normal_texture = _make_noise_texture(202, 0.09, true, 4.0)
	mat.normal_scale = 0.55
	_cache[key] = mat
	return mat


static func leather_pbr(tint: Color = Color(0.32, 0.14, 0.09)) -> StandardMaterial3D:
	var key: String = "leather_%s" % tint.to_html()
	if _cache.has(key):
		return _cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = 0.02
	mat.roughness = 0.62
	mat.normal_enabled = true
	mat.normal_texture = _make_noise_texture(301, 0.16, true, 3.5)
	mat.normal_scale = 0.45
	_cache[key] = mat
	return mat


static func parchment_pbr() -> StandardMaterial3D:
	if _cache.has("parchment_pbr"):
		return _cache["parchment_pbr"]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.89, 0.83, 0.70)
	mat.roughness = 0.88
	mat.normal_enabled = true
	mat.normal_texture = _make_noise_texture(309, 0.18, true, 2.0)
	mat.normal_scale = 0.25
	_cache["parchment_pbr"] = mat
	return mat


static func crimson_valve_metal() -> StandardMaterial3D:
	if _cache.has("crimson_valve"):
		return _cache["crimson_valve"]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.68, 0.19, 0.14)
	mat.metallic = 0.72
	mat.roughness = 0.36
	mat.normal_enabled = true
	mat.normal_texture = _make_noise_texture(405, 0.12, true, 3.2)
	mat.normal_scale = 0.4
	_cache["crimson_valve"] = mat
	return mat


static func glowing_glass(col: Color, energy: float = 2.6, alpha: float = 0.86) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 0.99 else BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	mat.roughness = 0.14
	mat.metallic = 0.08
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	return mat


static func cobblestone() -> ShaderMaterial:
	if _cache.has("cobblestone"):
		return _cache["cobblestone"]
	var sh: Shader = load("res://assets/shaders/cobblestone.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	_cache["cobblestone"] = mat
	return mat


static func void_chalk_floor() -> ShaderMaterial:
	if _cache.has("void_chalk_floor"):
		return _cache["void_chalk_floor"]
	var sh: Shader = load("res://assets/shaders/void_chalk_floor.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	_cache["void_chalk_floor"] = mat
	return mat


static func circuit_ring(col: Color = Color(0.25, 0.85, 0.72), speed: float = 0.85, intensity: float = 1.9) -> ShaderMaterial:
	var sh: Shader = load("res://assets/shaders/circuit_ring.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("ring_color", col)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("intensity", intensity)
	return mat


static func hologram_grid(grid_col: Color = Color(0.25, 0.85, 0.72, 0.85), density: float = 10.0) -> ShaderMaterial:
	var sh: Shader = load("res://assets/shaders/hologram_grid.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("grid_color", grid_col)
	mat.set_shader_parameter("grid_density", density)
	return mat


static func wind_foliage(
	base_col: Color = Color(0.12, 0.38, 0.20),
	tip_col: Color = Color(0.42, 0.78, 0.30),
	sway_amt: float = 0.28
) -> ShaderMaterial:
	var key: String = "wind_foliage_%s_%s_%.2f" % [base_col.to_html(), tip_col.to_html(), sway_amt]
	if _cache.has(key):
		return _cache[key]
	var sh: Shader = load("res://assets/shaders/biome/wind_foliage.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("color_base", base_col)
	mat.set_shader_parameter("color_tip", tip_col)
	mat.set_shader_parameter("sway_amount", sway_amt)
	_cache[key] = mat
	return mat


static func god_ray_shaft(col: Color = Color(1.0, 0.89, 0.60), op: float = 0.34) -> ShaderMaterial:
	var sh: Shader = load("res://assets/shaders/biome/god_ray_shaft.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("ray_color", col)
	mat.set_shader_parameter("opacity", op)
	return mat


static func energy_crystal_tile(
	stone_col: Color = Color(0.14, 0.16, 0.19),
	rune_col: Color = Color(0.247, 0.749, 0.624),
	tile_scale: float = 0.75
) -> ShaderMaterial:
	var key: String = "energy_tile_%s_%s_%.2f" % [stone_col.to_html(), rune_col.to_html(), tile_scale]
	if _cache.has(key):
		return _cache[key]
	var sh: Shader = load("res://assets/shaders/biome/energy_crystal_tile.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("stone_base", stone_col)
	mat.set_shader_parameter("stone_bevel", stone_col.lightened(0.14))
	mat.set_shader_parameter("rune_color", rune_col)
	mat.set_shader_parameter("tile_scale", tile_scale)
	_cache[key] = mat
	return mat


static func neon_wet_surface(rain_ripples: float = 0.65) -> ShaderMaterial:
	var key: String = "neon_wet_%.2f" % rain_ripples
	if _cache.has(key):
		return _cache[key]
	var sh: Shader = load("res://assets/shaders/biome/neon_wet_surface.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("rain_ripple_strength", rain_ripples)
	_cache[key] = mat
	return mat


static func painterly_bevel_stone(
	stone_a: Color = Color(0.28, 0.30, 0.32),
	stone_b: Color = Color(0.20, 0.22, 0.25),
	top_col: Color = Color(0.22, 0.50, 0.24),
	top_amt: float = 0.0,
	scale_val: float = 0.85
) -> ShaderMaterial:
	var key: String = "bevel_stone_%s_%s_%.2f_%.2f" % [stone_a.to_html(), top_col.to_html(), top_amt, scale_val]
	if _cache.has(key):
		return _cache[key]
	var sh: Shader = load("res://assets/shaders/biome/painterly_bevel_stone.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("stone_color_a", stone_a)
	mat.set_shader_parameter("stone_color_b", stone_b)
	mat.set_shader_parameter("top_cover_color", top_col)
	mat.set_shader_parameter("top_cover_amount", top_amt)
	mat.set_shader_parameter("block_scale", scale_val)
	_cache[key] = mat
	return mat


static func coastal_ocean(pier_edge_z: float = 5.4) -> ShaderMaterial:
	var sh: Shader = load("res://assets/shaders/biome/coastal_ocean.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("pier_edge_z", pier_edge_z)
	return mat


static func forest_moss_ground() -> ShaderMaterial:
	if _cache.has("forest_moss_ground"):
		return _cache["forest_moss_ground"]
	var sh: Shader = load("res://assets/shaders/biome/forest_moss_ground.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	_cache["forest_moss_ground"] = mat
	return mat


static func alpine_contour_snow() -> ShaderMaterial:
	if _cache.has("alpine_contour_snow"):
		return _cache["alpine_contour_snow"]
	var sh: Shader = load("res://assets/shaders/biome/alpine_contour_snow.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	_cache["alpine_contour_snow"] = mat
	return mat


static func forge_grate_floor() -> ShaderMaterial:
	var sh: Shader = load("res://assets/shaders/biome/forge_grate_floor.gdshader") as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	return mat


static func chalkboard_curriculum() -> StandardMaterial3D:
	if _cache.has("chalkboard_curriculum"):
		return _cache["chalkboard_curriculum"]

	var w: int = 512
	var h: int = 288
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	# Dusty dark-slate base with chalk smudges
	for y in h:
		for x in w:
			var n: float = Rng.random_at(777, y * w + x)
			var smudge: float = sin(float(x) * 0.025) * cos(float(y) * 0.035) * 0.03 + 0.03
			var c: Color = Color(
				0.075 + smudge + n * 0.028,
				0.125 + smudge + n * 0.032,
				0.105 + smudge + n * 0.028,
				1.0
			)
			img.set_pixel(x, y, c)

	var chalk_white: Color = Color(0.90, 0.88, 0.80, 1.0)
	var chalk_teal: Color = Color(0.42, 0.90, 0.78, 1.0)
	var chalk_amber: Color = Color(0.98, 0.80, 0.35, 1.0)
	var chalk_violet: Color = Color(0.84, 0.48, 0.96, 1.0)

	# Panel 1 (Left): Loss Curve (Train vs Validation Divergence — Overfitting!)
	_draw_line(img, 32, 238, 224, 238, chalk_white, 2) # X axis (Epochs)
	_draw_line(img, 32, 48, 32, 238, chalk_white, 2)   # Y axis (Loss)
	# Train loss dropping steadily (teal)
	var prev_t: Vector2i = Vector2i(36, 72)
	var prev_v: Vector2i = Vector2i(36, 76)
	for step in range(1, 24):
		var t: float = float(step) / 23.0
		var px: int = 36 + int(t * 182.0)
		var ty: int = int(lerpf(72.0, 222.0, 1.0 - exp(-3.0 * t)))
		# Val loss drops then curves UP (overfitting!)
		var vy: int = int(76.0 + 110.0 * (1.0 - exp(-4.2 * t)) - maxf(0.0, (t - 0.48) * 125.0))
		_draw_line(img, prev_t.x, prev_t.y, px, ty, chalk_teal, 2)
		_draw_line(img, prev_v.x, prev_v.y, px, vy, chalk_amber, 2)
		prev_t = Vector2i(px, ty)
		prev_v = Vector2i(px, vy)
	# Early-stop dashed marker line
	for dy in range(60, 236, 12):
		_draw_line(img, 124, dy, 124, dy + 6, chalk_violet, 1)

	# Connecting flow arrows between panels
	_draw_line(img, 238, 144, 274, 144, chalk_amber, 2)
	_draw_line(img, 266, 136, 274, 144, chalk_amber, 2)
	_draw_line(img, 266, 152, 274, 144, chalk_amber, 2)

	# Panel 2 (Right): 2D Scatter Plot + Decision Boundary + Cluster Rings
	_draw_line(img, 294, 238, 476, 238, chalk_white, 2)
	_draw_line(img, 294, 52, 294, 238, chalk_white, 2)
	# Diagonal decision boundary
	_draw_line(img, 304, 224, 466, 66, chalk_white, 2)
	# Class A (teal dots) & Class B (violet dots) + cluster circle
	var pts_a: Array[Vector2i] = [
		Vector2i(330, 108), Vector2i(356, 94), Vector2i(342, 132),
		Vector2i(384, 86), Vector2i(368, 118), Vector2i(324, 156),
	]
	var pts_b: Array[Vector2i] = [
		Vector2i(408, 178), Vector2i(434, 156), Vector2i(452, 188),
		Vector2i(422, 206), Vector2i(392, 212), Vector2i(448, 132),
	]
	for p: Vector2i in pts_a:
		_draw_circle(img, p.x, p.y, 5, chalk_teal)
	for p: Vector2i in pts_b:
		_draw_circle(img, p.x, p.y, 5, chalk_violet)
	# Noisy outlier ring
	_draw_ring(img, 356, 176, 8, chalk_amber)
	_draw_ring(img, 426, 182, 34, chalk_violet)

	# Chalk equation underlines at top
	_draw_line(img, 36, 26, 168, 26, chalk_white, 2)
	_draw_line(img, 298, 26, 444, 26, chalk_teal, 2)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.92
	mat.metallic = 0.0
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 0.16
	_cache["chalkboard_curriculum"] = mat
	return mat


static func woven_rug() -> StandardMaterial3D:
	if _cache.has("woven_rug"):
		return _cache["woven_rug"]

	var w: int = 256
	var h: int = 192
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var weave: float = (sin(float(x) * 1.4) * sin(float(y) * 1.4)) * 0.04
			var wear: float = Rng.random_at(555, y * w + x) * 0.06
			var bx: int = mini(x, w - 1 - x)
			var by: int = mini(y, h - 1 - y)
			var edge: int = mini(bx, by)
			var col: Color = Color(0.32, 0.12, 0.11, 1.0) # worn burgundy center
			if edge < 8:
				col = Color(0.16, 0.11, 0.08, 1.0)
			elif edge < 18:
				col = Color(0.72, 0.54, 0.19, 1.0) # brass woven border
			elif edge < 28:
				col = Color(0.12, 0.24, 0.24, 1.0) # deep teal inner band
			else:
				var dx: float = absf(float(x) - float(w) * 0.5) / (float(w) * 0.5)
				var dy: float = absf(float(y) - float(h) * 0.5) / (float(h) * 0.5)
				var diamond: float = dx + dy
				if absf(diamond - 0.52) < 0.05 or absf(diamond - 0.24) < 0.04:
					col = Color(0.78, 0.60, 0.24, 1.0)
			img.set_pixel(x, y, Color(
				clampf(col.r + weave - wear, 0.0, 1.0),
				clampf(col.g + weave - wear, 0.0, 1.0),
				clampf(col.b + weave - wear, 0.0, 1.0),
				1.0
			))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.94
	mat.metallic = 0.02
	mat.normal_enabled = true
	mat.normal_texture = _make_noise_texture(612, 0.28, true, 2.5, true, 128)
	mat.normal_scale = 0.45
	_cache["woven_rug"] = mat
	return mat


static func _draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thickness: int) -> void:
	var steps: int = maxi(abs(x1 - x0), abs(y1 - y0))
	if steps <= 0:
		return
	var w: int = img.get_width()
	var h: int = img.get_height()
	for s in steps + 1:
		var t: float = float(s) / float(steps)
		var px: int = int(roundf(lerpf(float(x0), float(x1), t)))
		var py: int = int(roundf(lerpf(float(y0), float(y1), t)))
		for ox in range(-thickness + 1, thickness):
			for oy in range(-thickness + 1, thickness):
				var nx: int = px + ox
				var ny: int = py + oy
				if nx >= 0 and nx < w and ny >= 0 and ny < h:
					img.set_pixel(nx, ny, col)


static func _draw_circle(img: Image, cx: int, cy: int, radius: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var r2: int = radius * radius
	for oy in range(-radius, radius + 1):
		for ox in range(-radius, radius + 1):
			if ox * ox + oy * oy <= r2:
				var nx: int = cx + ox
				var ny: int = cy + oy
				if nx >= 0 and nx < w and ny >= 0 and ny < h:
					img.set_pixel(nx, ny, col)


static func _draw_ring(img: Image, cx: int, cy: int, radius: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for i in 48:
		var ang: float = float(i) * TAU / 48.0
		var nx: int = cx + int(roundf(cos(ang) * float(radius)))
		var ny: int = cy + int(roundf(sin(ang) * float(radius)))
		if nx >= 0 and nx < w and ny >= 0 and ny < h:
			img.set_pixel(nx, ny, col)
