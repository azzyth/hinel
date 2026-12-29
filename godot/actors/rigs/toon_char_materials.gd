class_name ToonCharMaterials
extends RefCounted

## Material, stylized planar-faceted mesh, and anime face texture factory for HINEL v1.10
## cel-shaded 3D characters and bosses.

const TOON_SHADER_PATH: String = "res://assets/shaders/stylized_toon_char.gdshader"
const OUTLINE_SHADER_PATH: String = "res://assets/shaders/stylized_toon_outline.gdshader"

const DEFAULT_SHADOW_TINT: Color = Color(0.169, 0.118, 0.200) # #2B1E33 cold purple core shadow
const DEFAULT_OUTLINE_COLOR: Color = Color(0.094, 0.063, 0.078) # #181014 dark ink hull
const DEFAULT_RIM_COLOR: Color = Color(0.95, 0.85, 0.65)

static var _toon_shader: Shader = null
static var _outline_shader: Shader = null
static var _cached_head_mesh: ArrayMesh = null


static func _get_toon_shader() -> Shader:
	if _toon_shader == null:
		_toon_shader = load(TOON_SHADER_PATH) as Shader
	return _toon_shader


static func _get_outline_shader() -> Shader:
	if _outline_shader == null:
		_outline_shader = load(OUTLINE_SHADER_PATH) as Shader
	return _outline_shader


static func make_toon_material(
	albedo: Color,
	shadow_tint: Color = DEFAULT_SHADOW_TINT,
	rim_col: Color = DEFAULT_RIM_COLOR,
	outline_width: float = 0.015,
	vertex_boil: float = 0.0,
	albedo_tex: Texture2D = null,
	emission_col: Color = Color.BLACK,
	emission_energy: float = 0.0
) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _get_toon_shader()
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("shadow_tint", shadow_tint)
	mat.set_shader_parameter("rim_color", rim_col)
	mat.set_shader_parameter("vertex_boil", vertex_boil)
	mat.set_shader_parameter("use_albedo_tex", albedo_tex != null)
	if albedo_tex != null:
		mat.set_shader_parameter("albedo_tex", albedo_tex)
	mat.set_shader_parameter("emission_color", emission_col)
	mat.set_shader_parameter("emission_energy", emission_energy)
	mat.set_shader_parameter("flash_mix", 0.0)
	mat.set_shader_parameter("flash_color", Color.WHITE)

	if outline_width > 0.0:
		var outline: ShaderMaterial = ShaderMaterial.new()
		outline.shader = _get_outline_shader()
		outline.set_shader_parameter("outline_width", outline_width)
		outline.set_shader_parameter("outline_color", DEFAULT_OUTLINE_COLOR)
		outline.set_shader_parameter("vertex_boil", vertex_boil)
		outline.set_shader_parameter("flash_mix", 0.0)
		outline.set_shader_parameter("flash_color", Color.WHITE)
		mat.next_pass = outline

	return mat


static func apply_toon_recursive(node: Node, vertex_boil: float = 0.0, outline_width: float = 0.015) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			if mi.material_override != null:
				mi.material_override = _convert_material_to_toon(mi.material_override, vertex_boil, outline_width)
			else:
				var surface_count: int = mi.mesh.get_surface_count()
				for s: int in surface_count:
					var existing: Material = mi.get_active_material(s)
					var converted: ShaderMaterial = _convert_material_to_toon(existing, vertex_boil, outline_width)
					mi.set_surface_override_material(s, converted)

	for child: Node in node.get_children():
		apply_toon_recursive(child, vertex_boil, outline_width)


static func _convert_material_to_toon(existing: Material, vertex_boil: float, outline_width: float) -> ShaderMaterial:
	var albedo: Color = Color(0.82, 0.76, 0.70)
	var albedo_tex: Texture2D = null
	var emission_col: Color = Color.BLACK
	var emission_energy: float = 0.0

	if existing is BaseMaterial3D:
		var bm: BaseMaterial3D = existing as BaseMaterial3D
		albedo = bm.albedo_color
		albedo_tex = bm.albedo_texture
		if bm.emission_enabled:
			emission_col = bm.emission
			emission_energy = bm.emission_energy_multiplier
	elif existing is ShaderMaterial:
		var sm: ShaderMaterial = existing as ShaderMaterial
		if sm.shader == _get_toon_shader():
			var dup: ShaderMaterial = sm.duplicate() as ShaderMaterial
			dup.set_shader_parameter("vertex_boil", vertex_boil)
			if outline_width > 0.0:
				var out_mat: ShaderMaterial = ShaderMaterial.new()
				out_mat.shader = _get_outline_shader()
				out_mat.set_shader_parameter("outline_width", outline_width)
				out_mat.set_shader_parameter("outline_color", DEFAULT_OUTLINE_COLOR)
				out_mat.set_shader_parameter("vertex_boil", vertex_boil)
				dup.next_pass = out_mat
			else:
				dup.next_pass = null
			return dup
		var col_param: Variant = sm.get_shader_parameter("albedo_color")
		if col_param is Color:
			albedo = col_param as Color
		else:
			var base_param: Variant = sm.get_shader_parameter("base_color")
			if base_param is Color:
				albedo = base_param as Color

	return make_toon_material(
		albedo,
		DEFAULT_SHADOW_TINT,
		DEFAULT_RIM_COLOR,
		outline_width,
		vertex_boil,
		albedo_tex,
		emission_col,
		emission_energy
	)


## Builds a crisp planar-faceted low-poly stylized anime head (NO smooth sphere!).
## Dimensions: ~0.256m wide (X), ~0.310m tall (Y: -0.145 chin to +0.165 crown), ~0.280m deep (Z).
## Front faces toward +Z with clean planar front-projected UVs (0..1) on the front facial planes
## and neutral skin-corner UVs on the side/back cranium so face textures never mirror onto the back.
static func make_faceted_head_mesh() -> ArrayMesh:
	if _cached_head_mesh != null:
		return _cached_head_mesh

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var chin: Vector3 = Vector3(0.0, -0.145, 0.095)
	var crown: Vector3 = Vector3(0.0, 0.165, -0.008)
	var center: Vector3 = Vector3(0.0, 0.005, 0.005)

	# 4 articulated 8-vertex horizontal rings (front -> left -> back -> right)
	# Order around ring (counter-clockwise from top/+Y):
	# 0: front-center (+Z), 1: front-left (+X,+Z), 2: side-left (+X), 3: back-left (+X,-Z),
	# 4: back-center (-Z), 5: back-right (-X,-Z), 6: side-right (-X), 7: front-right (-X,+Z)
	var ring_jaw: Array[Vector3] = [
		Vector3(0.0, -0.100, 0.122),
		Vector3(0.068, -0.094, 0.092),
		Vector3(0.108, -0.064, 0.010),
		Vector3(0.086, -0.084, -0.080),
		Vector3(0.0, -0.094, -0.106),
		Vector3(-0.086, -0.084, -0.080),
		Vector3(-0.108, -0.064, 0.010),
		Vector3(-0.068, -0.094, 0.092),
	]
	var ring_cheek: Array[Vector3] = [
		Vector3(0.0, -0.026, 0.148), # crisp anime nose ridge tip
		Vector3(0.084, -0.020, 0.112),
		Vector3(0.128, -0.010, 0.012),
		Vector3(0.108, -0.015, -0.094),
		Vector3(0.0, -0.020, -0.126),
		Vector3(-0.108, -0.015, -0.094),
		Vector3(-0.128, -0.010, 0.012),
		Vector3(-0.084, -0.020, 0.112),
	]
	var ring_brow: Array[Vector3] = [
		Vector3(0.0, 0.048, 0.132), # glabella / brow center
		Vector3(0.085, 0.052, 0.114),
		Vector3(0.128, 0.055, 0.010),
		Vector3(0.112, 0.052, -0.098),
		Vector3(0.0, 0.050, -0.132),
		Vector3(-0.112, 0.052, -0.098),
		Vector3(-0.128, 0.055, 0.010),
		Vector3(-0.085, 0.052, 0.114),
	]
	var ring_forehead: Array[Vector3] = [
		Vector3(0.0, 0.122, 0.106),
		Vector3(0.072, 0.125, 0.086),
		Vector3(0.102, 0.128, 0.005),
		Vector3(0.090, 0.122, -0.082),
		Vector3(0.0, 0.118, -0.108),
		Vector3(-0.090, 0.122, -0.082),
		Vector3(-0.102, 0.128, 0.005),
		Vector3(-0.072, 0.125, 0.086),
	]

	var rings: Array = [ring_jaw, ring_cheek, ring_brow, ring_forehead]

	# Bottom cap: tapered V-chin to ring_jaw
	for i: int in 8:
		var ni: int = (i + 1) % 8
		_add_head_tri(st, chin, ring_jaw[ni], ring_jaw[i], center)

	# Middle bands between rings
	for r: int in rings.size() - 1:
		var lower: Array = rings[r]
		var upper: Array = rings[r + 1]
		for i: int in 8:
			var ni: int = (i + 1) % 8
			var a: Vector3 = lower[i]
			var b: Vector3 = lower[ni]
			var c: Vector3 = upper[ni]
			var d: Vector3 = upper[i]
			_add_head_tri(st, a, b, c, center)
			_add_head_tri(st, a, c, d, center)

	# Top cap: ring_forehead to crown
	for i: int in 8:
		var ni: int = (i + 1) % 8
		_add_head_tri(st, ring_forehead[i], ring_forehead[ni], crown, center)

	st.generate_normals()
	_cached_head_mesh = st.commit()
	return _cached_head_mesh


static func _head_front_uv(v: Vector3) -> Vector2:
	var u: float = clampf(0.5 + v.x / 0.21, 0.04, 0.96)
	var vv: float = clampf(0.52 - v.y / 0.29, 0.04, 0.96)
	return Vector2(u, vv)


static func _add_head_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center: Vector3) -> void:
	var is_front: bool = (a.z >= 0.075 and b.z >= 0.075 and c.z >= 0.075)
	var uv_a: Vector2 = _head_front_uv(a) if is_front else Vector2(0.02, 0.02)
	var uv_b: Vector2 = _head_front_uv(b) if is_front else Vector2(0.02, 0.02)
	var uv_c: Vector2 = _head_front_uv(c) if is_front else Vector2(0.02, 0.02)
	_add_tri_outward(st, a, b, c, uv_a, uv_b, uv_c, center)


## Builds a sharp 4-sided faceted low-poly anime hair wedge/spike.
## Root sits at (0, 0, 0) and tapers to a dynamic slightly curved tip at (0, length, depth * 0.08).
static func make_hair_spike_mesh(length: float, width: float, depth: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var l: float = maxf(0.02, length)
	var hw: float = maxf(0.01, width) * 0.5
	var hd: float = maxf(0.01, depth) * 0.5
	var center: Vector3 = Vector3(0.0, l * 0.42, hd * 0.10)

	var base_pts: Array[Vector3] = [
		Vector3(0.0, 0.0, hd),
		Vector3(hw, 0.0, 0.0),
		Vector3(0.0, 0.0, -hd),
		Vector3(-hw, 0.0, 0.0),
	]
	var mid_pts: Array[Vector3] = [
		Vector3(0.0, l * 0.42, hd * 1.18),
		Vector3(hw * 1.12, l * 0.40, hd * 0.22),
		Vector3(0.0, l * 0.44, -hd * 0.85),
		Vector3(-hw * 1.12, l * 0.40, hd * 0.22),
	]
	var tip: Vector3 = Vector3(0.0, l, hd * 0.16)
	var base_center: Vector3 = Vector3(0.0, 0.0, 0.0)

	# Base cap
	for i: int in 4:
		var ni: int = (i + 1) % 4
		_add_tri_outward(st, base_center, base_pts[ni], base_pts[i], Vector2(0.5, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0), center)

	# Lower flared facets
	for i: int in 4:
		var ni: int = (i + 1) % 4
		_add_tri_outward(st, base_pts[i], base_pts[ni], mid_pts[ni], Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 0.45), center)
		_add_tri_outward(st, base_pts[i], mid_pts[ni], mid_pts[i], Vector2(0.0, 0.0), Vector2(1.0, 0.45), Vector2(0.0, 0.45), center)

	# Upper tapered tip facets
	for i: int in 4:
		var ni: int = (i + 1) % 4
		_add_tri_outward(st, mid_pts[i], mid_pts[ni], tip, Vector2(0.0, 0.45), Vector2(1.0, 0.45), Vector2(0.5, 1.0), center)

	st.generate_normals()
	return st.commit()


static func _add_tri_outward(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	uv_a: Vector2,
	uv_b: Vector2,
	uv_c: Vector2,
	center: Vector3
) -> void:
	# Godot 4 front faces use clockwise winding: Plane(a, b, c).normal = (c - a).cross(b - a)
	var tri_center: Vector3 = (a + b + c) / 3.0
	var normal_cw: Vector3 = (c - a).cross(b - a)
	var outward: Vector3 = tri_center - center
	st.set_smooth_group(-1)
	if normal_cw.dot(outward) >= 0.0:
		st.set_uv(uv_a)
		st.add_vertex(a)
		st.set_uv(uv_b)
		st.add_vertex(b)
		st.set_uv(uv_c)
		st.add_vertex(c)
	else:
		st.set_uv(uv_a)
		st.add_vertex(a)
		st.set_uv(uv_c)
		st.add_vertex(c)
		st.set_uv(uv_b)
		st.add_vertex(b)


## Generates a crisp 256x256 stylized anime face texture designed for make_faceted_head_mesh().
## Supports 6 expressions ("neutral", "smile", "sad", "worried", "determined", "surprised"),
## animated talking mouth openness (0.0..1.0), and eye blinking.
## Top-left corner stays pure skin tone so side/back cranium faces remain clean.
static func make_anime_face_texture(
	eye_left: Color,
	eye_right: Color,
	skin: Color,
	brow_col: Color,
	glow_right: bool = false,
	expression: String = "neutral",
	mouth_open: float = 0.0,
	blink: bool = false
) -> ImageTexture:
	var w: int = 256
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(skin)

	var expr: String = expression.to_lower()
	var ink: Color = Color(0.094, 0.063, 0.078, 1.0)
	var skin_shade: Color = skin.darkened(0.15)
	var blush_strength: float = 0.34 if expr == "smile" else (0.24 if expr == "surprised" else 0.16)
	var cheek_blush: Color = skin.lerp(Color(0.90, 0.44, 0.44, 1.0), blush_strength)

	# Warm cheek tint & subtle brow cel shadow
	_fill_ellipse(img, 58, 150, 22, 10, cheek_blush)
	_fill_ellipse(img, 198, 150, 22, 10, cheek_blush)
	if expr == "worried" or expr == "sad":
		_fill_rect(img, 42, 86, 172, 12, skin.darkened(0.10))
	else:
		_fill_rect(img, 46, 92, 164, 7, skin_shade)

	# Draw left & right expressive anime eyes
	_draw_anime_eye_expr(img, 82, 124, eye_left, ink, false, -1, expr, blink)
	_draw_anime_eye_expr(img, 174, 124, eye_right, ink, glow_right, 1, expr, blink)

	# Expressive eyebrows shaped by emotion
	match expr:
		"smile":
			_draw_curve_line(img, 52, 86, 80, 76, 106, 84, brow_col, 3)
			_draw_curve_line(img, 150, 84, 176, 76, 204, 86, brow_col, 3)
		"sad":
			_draw_thick_line(img, 52, 94, 106, 78, brow_col, 3)
			_draw_thick_line(img, 150, 78, 204, 94, brow_col, 3)
		"worried":
			_draw_curve_line(img, 50, 92, 80, 84, 106, 76, brow_col, 3)
			_draw_curve_line(img, 150, 76, 176, 84, 206, 92, brow_col, 3)
			# Small anime worry crease at glabella
			_draw_thick_line(img, 120, 82, 120, 94, skin.darkened(0.24), 1)
			_draw_thick_line(img, 136, 82, 136, 94, skin.darkened(0.24), 1)
		"determined":
			_draw_thick_line(img, 50, 78, 108, 96, brow_col, 4)
			_draw_thick_line(img, 148, 96, 206, 78, brow_col, 4)
		"surprised":
			_draw_curve_line(img, 52, 76, 80, 62, 106, 72, brow_col, 3)
			_draw_curve_line(img, 150, 72, 176, 62, 204, 76, brow_col, 3)
		_:
			_draw_thick_line(img, 54, 88, 106, 92, brow_col, 3)
			_draw_thick_line(img, 150, 92, 202, 88, brow_col, 3)

	# Crisp stylized nose shadow mark
	_draw_thick_line(img, 126, 148, 130, 162, skin.darkened(0.26), 2)
	_draw_thick_line(img, 124, 162, 132, 162, skin.darkened(0.22), 2)

	# Expressive animated mouth (closed / half / full talking)
	_draw_anime_mouth_expr(img, 128, 192, expr, mouth_open, ink, skin_shade)

	# Guarantee clean skin corner at (0..14, 0..14) for side/back UVs
	_fill_rect(img, 0, 0, 16, 16, skin)

	return ImageTexture.create_from_image(img)


static func _draw_anime_eye_expr(
	img: Image,
	cx: int,
	cy: int,
	iris_col: Color,
	ink: Color,
	glowing: bool,
	side_sign: int,
	expr: String,
	blink: bool
) -> void:
	if glowing:
		var halo: Color = iris_col.lightened(0.16)
		var ry: int = 8 if blink else (26 if expr == "surprised" else (16 if expr == "determined" else 22))
		_fill_ellipse(img, cx, cy, 28, maxi(8, ry + 3), Color(0.14, 0.08, 0.16, 1.0))
		_fill_ellipse(img, cx, cy, 22, maxi(5, ry), halo.darkened(0.22))
		_fill_ellipse(img, cx, cy, 16, maxi(4, ry - 4), iris_col.lightened(0.32))
		_fill_ellipse(img, cx, cy, 9, maxi(3, ry / 2), Color(0.98, 0.90, 1.0, 1.0))
		_draw_thick_line(img, cx - 30, cy, cx + 30, cy, iris_col.lightened(0.45), 2)
		_fill_rect(img, cx - 4, cy - 4, 8, 8, Color(1.0, 0.98, 1.0, 1.0))
		return

	if blink:
		if expr == "smile":
			# Cheerful happy closed crescent ^ ^
			_draw_curve_line(img, cx - 22, cy + 4, cx, cy - 12, cx + 22, cy + 4, ink, 4)
			_draw_thick_line(img, cx + side_sign * 20, cy + 2, cx + side_sign * 26, cy - 4, ink, 2)
		elif expr == "sad" or expr == "worried":
			# Gentle downward closed eyelid
			_draw_curve_line(img, cx - 22, cy - 2, cx, cy + 8, cx + 22, cy - 2, ink, 3)
		else:
			# Clean horizontal blink arc
			_draw_curve_line(img, cx - 22, cy + 2, cx, cy + 7, cx + 22, cy + 2, ink, 4)
			_draw_thick_line(img, cx + side_sign * 20, cy + 2, cx + side_sign * 26, cy - 2, ink, 2)
		return

	var sclera_rx: int = 22
	var sclera_ry: int = 18
	var iris_rx: int = 14
	var iris_ry: int = 16
	var pupil_r: int = 6
	var upper_drop: int = 0

	match expr:
		"smile":
			sclera_ry = 16
			iris_ry = 15
		"sad":
			sclera_ry = 17
			iris_ry = 15
			upper_drop = 3
		"worried":
			sclera_ry = 19
			iris_rx = 11
			iris_ry = 13
			pupil_r = 5
		"determined":
			sclera_ry = 14
			iris_ry = 13
			upper_drop = 6
		"surprised":
			sclera_rx = 24
			sclera_ry = 22
			iris_rx = 11
			iris_ry = 12
			pupil_r = 4

	# Crisp sclera
	_fill_ellipse(img, cx, cy + 2, sclera_rx, sclera_ry, Color(0.97, 0.96, 0.94, 1.0))
	# Upper sclera cel shadow under lashes
	_fill_rect(img, cx - sclera_rx + 2, cy - sclera_ry + 2, (sclera_rx - 2) * 2, 8 + upper_drop, Color(0.80, 0.80, 0.86, 1.0))

	# Two-tone cel iris
	var iy: int = cy + 2 + (2 if expr == "sad" else 0)
	_fill_ellipse(img, cx, iy, iris_rx, iris_ry, iris_col.darkened(0.28))
	_fill_ellipse(img, cx, iy + 4, maxi(4, iris_rx - 2), maxi(4, iris_ry - 5), iris_col.lightened(0.16))

	# Deep dark pupil
	_fill_ellipse(img, cx, iy, pupil_r, pupil_r + 1, ink)

	# Bold upper lash arc customized per emotion
	var lash_y: int = cy - sclera_ry + 2 + upper_drop
	if expr == "determined":
		var inner_y: int = lash_y + 7
		var outer_y: int = lash_y - 3
		if side_sign < 0:
			_draw_thick_line(img, cx - 24, outer_y, cx + 24, inner_y, ink, 4)
		else:
			_draw_thick_line(img, cx - 24, inner_y, cx + 24, outer_y, ink, 4)
	elif expr == "sad":
		var inner_y: int = lash_y - 4
		var outer_y: int = lash_y + 6
		if side_sign < 0:
			_draw_thick_line(img, cx - 24, outer_y, cx + 24, inner_y, ink, 4)
		else:
			_draw_thick_line(img, cx - 24, inner_y, cx + 24, outer_y, ink, 4)
	else:
		_draw_curve_line(img, cx - 24, lash_y + 6, cx, lash_y - 2, cx + 24, lash_y + 6, ink, 4)
		_draw_thick_line(img, cx + side_sign * 22, lash_y + 5, cx + side_sign * 30, lash_y - 1, ink, 2)

	# Lower lid accent (slightly upturned lower cheek on smile)
	if expr == "smile":
		_draw_curve_line(img, cx - 18, cy + sclera_ry, cx, cy + sclera_ry - 5, cx + 18, cy + sclera_ry, ink.lightened(0.22), 2)
	else:
		_draw_thick_line(img, cx - 14, cy + sclera_ry + 2, cx + 14, cy + sclera_ry + 2, ink.lightened(0.20), 2)

	# Crisp anime catchlights (extra watery highlight on sad!)
	_fill_rect(img, cx - 8, iy - 8, 7, 7, Color(1.0, 1.0, 1.0, 1.0))
	_fill_rect(img, cx + 4, iy + 5, 4, 4, Color(0.96, 0.98, 1.0, 1.0))
	if expr == "sad":
		_fill_ellipse(img, cx - 4, cy + sclera_ry - 2, 7, 3, Color(0.86, 0.95, 1.0, 1.0))


static func _draw_anime_mouth_expr(
	img: Image,
	cx: int,
	cy: int,
	expr: String,
	mouth_open: float,
	ink: Color,
	skin_shade: Color
) -> void:
	var mouth_line: Color = Color(0.28, 0.14, 0.14, 1.0)
	var mouth_inside: Color = Color(0.36, 0.12, 0.16, 1.0)
	var tongue_col: Color = Color(0.76, 0.34, 0.36, 1.0)
	var open_amt: float = clampf(mouth_open, 0.0, 1.0)

	if expr == "surprised" and open_amt < 0.35:
		open_amt = 0.65

	if open_amt >= 0.25:
		var rx: int = 12 if expr == "surprised" else (18 if expr == "smile" else 15)
		var ry: int = int(roundf(lerpf(6.0, 14.0, open_amt)))
		if expr == "surprised":
			ry = maxi(ry, 12)
		var my: int = cy + 2
		_fill_ellipse(img, cx, my, rx, ry, mouth_inside)
		if ry >= 8:
			_fill_ellipse(img, cx, my + ry / 2, maxi(4, rx - 5), maxi(3, ry / 2), tongue_col)
		# Crisp upper teeth/lip border
		if expr == "smile":
			_fill_rect(img, cx - rx + 4, my - ry + 2, (rx - 4) * 2, 4, Color(0.97, 0.96, 0.93, 1.0))
			_draw_curve_line(img, cx - rx - 2, my - ry + 1, cx, my - ry + 4, cx + rx + 2, my - ry + 1, ink, 2)
		else:
			_draw_curve_line(img, cx - rx, my - ry + 2, cx, my - ry, cx + rx, my - ry + 2, ink, 2)
		_draw_curve_line(img, cx - rx + 2, my + ry - 1, cx, my + ry + 2, cx + rx - 2, my + ry - 1, ink, 2)
		return

	match expr:
		"smile":
			_draw_curve_line(img, cx - 22, cy - 4, cx, cy + 10, cx + 22, cy - 4, mouth_line, 3)
			_draw_thick_line(img, cx - 10, cy + 12, cx + 10, cy + 12, skin_shade, 1)
		"sad":
			_draw_curve_line(img, cx - 18, cy + 7, cx, cy - 4, cx + 18, cy + 7, mouth_line, 3)
		"worried":
			_draw_curve_line(img, cx - 18, cy + 4, cx - 6, cy - 3, cx + 6, cy + 4, mouth_line, 2)
			_draw_curve_line(img, cx + 6, cy + 4, cx + 12, cy + 1, cx + 18, cy + 5, mouth_line, 2)
		"determined":
			_draw_thick_line(img, cx - 19, cy + 2, cx + 19, cy - 2, mouth_line, 3)
			_draw_thick_line(img, cx - 12, cy + 7, cx + 12, cy + 6, skin_shade, 1)
		_:
			_draw_thick_line(img, cx - 18, cy + 1, cx + 18, cy, mouth_line, 2)
			_draw_thick_line(img, cx - 11, cy + 5, cx + 11, cy + 5, skin_shade, 1)


static func _draw_curve_line(
	img: Image,
	x0: int,
	y0: int,
	x1: int,
	y1: int,
	x2: int,
	y2: int,
	col: Color,
	radius: int
) -> void:
	var steps: int = 28
	var prev_x: int = x0
	var prev_y: int = y0
	for s: int in range(1, steps + 1):
		var t: float = float(s) / float(steps)
		var inv: float = 1.0 - t
		var px: int = int(roundf(inv * inv * float(x0) + 2.0 * inv * t * float(x1) + t * t * float(x2)))
		var py: int = int(roundf(inv * inv * float(y0) + 2.0 * inv * t * float(y1) + t * t * float(y2)))
		_draw_thick_line(img, prev_x, prev_y, px, py, col, radius)
		prev_x = px
		prev_y = py


## Expressive porcelain mask texture for Syntax (supports all 6 dialogue expressions + talking + blink).
static func make_syntax_mask_texture_expr(
	expression: String = "neutral",
	mouth_open: float = 0.0,
	blink: bool = false
) -> ImageTexture:
	var w: int = 256
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var expr: String = expression.to_lower()
	var porcelain: Color = Color(0.95, 0.92, 0.86, 1.0)
	var ink: Color = Color(0.094, 0.063, 0.078, 1.0)
	var violet: Color = Color(0.84, 0.34, 1.0, 1.0)
	var crack: Color = Color(0.24, 0.12, 0.30, 1.0)
	img.fill(porcelain)

	# Eye sockets per expression
	for side_i: int in 2:
		var cx: int = 82 if side_i == 0 else 174
		var sx: int = -1 if side_i == 0 else 1
		var cy: int = 112
		if blink:
			_draw_thick_line(img, cx - 24, cy, cx + 24, cy, ink, 4)
			_draw_thick_line(img, cx - 14, cy, cx + 14, cy, violet, 2)
		else:
			var rx: int = 26 if expr != "surprised" else 30
			var ry: int = 12 if expr == "determined" else (26 if expr == "surprised" else 20)
			_fill_ellipse(img, cx, cy, rx, ry, ink)
			if expr == "smile":
				# Narrow ecstatic upturned slit
				_fill_ellipse(img, cx, cy + 12, rx, 12, porcelain)
			elif expr == "determined":
				_draw_thick_line(img, cx - 26, cy - sx * 10 - 6, cx + 26, cy + sx * 10 - 6, porcelain, 7)
			elif expr == "sad":
				_draw_thick_line(img, cx - 26, cy + sx * 8 - 8, cx + 26, cy - sx * 8 - 8, porcelain, 7)
				# Dark violet weeping crack trails under eye sockets
				_draw_thick_line(img, cx, cy + 18, cx + sx * 4, cy + 52, violet.darkened(0.25), 2)
			var iris_r: int = 11 if expr == "surprised" else 8
			_fill_ellipse(img, cx, cy, iris_r, iris_r, violet)
			_fill_ellipse(img, cx, cy, 4, 4, Color.WHITE)

	# Carved porcelain mouth
	var open_amt: float = clampf(mouth_open, 0.0, 1.0)
	if expr == "surprised" and open_amt < 0.5:
		open_amt = 0.75
	if open_amt >= 0.25:
		var ry: int = int(roundf(lerpf(10.0, 26.0, open_amt)))
		_fill_ellipse(img, 128, 186, 48, ry, ink)
		_fill_ellipse(img, 128, 186, 36, maxi(4, ry - 7), violet.darkened(0.35))
		for tx: int in range(90, 167, 14):
			_draw_thick_line(img, tx, 186 - ry, tx, 186 + ry, porcelain, 2)
	else:
		for mx: int in range(64, 193):
			var u: float = (float(mx) - 128.0) / 64.0
			var my: int = 190
			match expr:
				"smile":
					my = int(roundf(198.0 - (u * u) * 34.0))
				"sad":
					my = int(roundf(174.0 + (u * u) * 26.0))
				"worried":
					my = int(roundf(184.0 + sin(u * PI * 2.0) * 8.0))
				"determined":
					my = int(roundf(188.0 - (u * u) * 14.0))
				_:
					my = int(roundf(192.0 - (u * u) * 28.0))
			_draw_thick_line(img, mx, my, mx, my, ink, 3)
			if mx % 16 == 0:
				_draw_thick_line(img, mx, my - 9, mx, my + 9, ink, 2)

	# Hairline porcelain cracks
	_draw_thick_line(img, 48, 32, 84, 84, crack, 2)
	_draw_thick_line(img, 84, 84, 68, 104, crack, 2)
	_draw_thick_line(img, 192, 136, 228, 176, crack, 2)
	_draw_thick_line(img, 128, 28, 122, 68, crack, 2)
	_fill_rect(img, 0, 0, 16, 16, porcelain)
	return ImageTexture.create_from_image(img)


## Expressive neural skull texture for Shifter (teal cluster-node eyes + geometric mouth lattice).
static func make_shifter_skull_texture_expr(
	expression: String = "neutral",
	mouth_open: float = 0.0,
	blink: bool = false
) -> ImageTexture:
	var w: int = 256
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var expr: String = expression.to_lower()
	var bone: Color = Color(0.20, 0.14, 0.28, 1.0)
	var dark: Color = Color(0.07, 0.04, 0.11, 1.0)
	var teal: Color = Color(0.24, 0.94, 0.82, 1.0)
	var bright: Color = Color(0.86, 1.0, 0.98, 1.0)
	var brass: Color = Color(0.82, 0.64, 0.28, 1.0)
	img.fill(bone)

	# Brass neural circuit lines on forehead & cheeks
	_draw_thick_line(img, 128, 32, 128, 86, brass, 2)
	_draw_thick_line(img, 128, 66, 82, 92, brass, 2)
	_draw_thick_line(img, 128, 66, 174, 92, brass, 2)
	_fill_ellipse(img, 128, 56, 10, 10, teal)

	for side_i: int in 2:
		var cx: int = 82 if side_i == 0 else 174
		var sx: int = -1 if side_i == 0 else 1
		var cy: int = 122
		_fill_ellipse(img, cx, cy, 26, 22, dark)
		if blink:
			_draw_thick_line(img, cx - 20, cy, cx + 20, cy, teal, 3)
		else:
			match expr:
				"smile":
					_draw_curve_line(img, cx - 18, cy + 4, cx, cy - 12, cx + 18, cy + 4, teal, 4)
					_draw_curve_line(img, cx - 12, cy + 2, cx, cy - 8, cx + 12, cy + 2, bright, 2)
				"sad":
					_draw_thick_line(img, cx - 18, cy + sx * 6, cx + 18, cy - sx * 6, teal, 4)
					_fill_ellipse(img, cx, cy + 6, 6, 8, teal.darkened(0.2))
				"worried":
					_fill_ellipse(img, cx, cy, 12, 10, Color(0.92, 0.64, 0.28, 1.0))
					_fill_ellipse(img, cx, cy, 5, 5, bright)
				"determined":
					_draw_thick_line(img, cx - 20, cy - sx * 8, cx + 20, cy + sx * 8, teal, 5)
					_draw_thick_line(img, cx - 12, cy - sx * 4, cx + 12, cy + sx * 4, bright, 2)
				"surprised":
					_fill_ellipse(img, cx, cy, 18, 18, teal)
					_fill_ellipse(img, cx, cy, 9, 9, bright)
				_:
					_fill_ellipse(img, cx, cy, 13, 10, teal)
					_fill_ellipse(img, cx, cy, 6, 5, bright)

	# Skeletal neural jaw grid
	var open_h: int = int(roundf(lerpf(6.0, 22.0, clampf(mouth_open, 0.0, 1.0))))
	if expr == "surprised":
		open_h = maxi(open_h, 18)
	_fill_rect(img, 84, 184 - open_h / 2, 88, maxi(8, open_h), dark)
	for gx: int in range(92, 165, 14):
		_draw_thick_line(img, gx, 184 - open_h / 2, gx, 184 + open_h / 2, teal if mouth_open > 0.25 else brass, 2)
	_fill_rect(img, 0, 0, 16, 16, bone)
	return ImageTexture.create_from_image(img)


static func _fill_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y: int in range(maxi(0, y0), mini(h, y0 + rh)):
		for x: int in range(maxi(0, x0), mini(w, x0 + rw)):
			img.set_pixel(x, y, col)


static func _fill_ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var frx: float = maxf(1.0, float(rx))
	var fry: float = maxf(1.0, float(ry))
	for y: int in range(maxi(0, cy - ry), mini(h, cy + ry + 1)):
		var dy: float = float(y - cy) / fry
		for x: int in range(maxi(0, cx - rx), mini(w, cx + rx + 1)):
			var dx: float = float(x - cx) / frx
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, col)


static func _draw_thick_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, radius: int) -> void:
	var steps: int = maxi(absi(x1 - x0), absi(y1 - y0))
	if steps <= 0:
		_fill_rect(img, x0 - radius, y0 - radius, radius * 2 + 1, radius * 2 + 1, col)
		return
	var w: int = img.get_width()
	var h: int = img.get_height()
	for s: int in steps + 1:
		var t: float = float(s) / float(steps)
		var px: int = int(roundf(lerpf(float(x0), float(x1), t)))
		var py: int = int(roundf(lerpf(float(y0), float(y1), t)))
		for oy: int in range(-radius, radius + 1):
			for ox: int in range(-radius, radius + 1):
				var nx: int = px + ox
				var ny: int = py + oy
				if nx >= 0 and nx < w and ny >= 0 and ny < h:
					img.set_pixel(nx, ny, col)
