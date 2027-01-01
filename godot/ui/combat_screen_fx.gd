class_name CombatScreenFxUI
extends Control

## 2D Comic-Book Combat Screen FX Layer:
## - 1-2 frame Ink-Black / Gold / Teal Impact Frames (respects GameState.reduce_flash)
## - Chromatic Aberration Edge Hits (overfit bounce, leakage shatter, backprop pierce)
## - 2D Drawn Line-Work Speed Lines, Ink Slash Vectors & Floating Math Glyphs (∇L, Σ, F1, ∂L/∂w)

const CHROMATIC_SHADER: String = "res://assets/shaders/combat_chromatic_hit.gdshader"

var _post_rect: ColorRect = null
var _post_mat: ShaderMaterial = null
var _aberration_timer: float = 0.0
var _aberration_dur: float = 0.16
var _aberration_peak: float = 0.014

var _impact_timer: float = 0.0
var _impact_dur: float = 0.055
var _impact_peak: float = 0.78

var _bursts: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_post_rect = ColorRect.new()
	_post_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_rect.visible = false
	var sh: Shader = load(CHROMATIC_SHADER) as Shader
	if sh != null:
		_post_mat = ShaderMaterial.new()
		_post_mat.shader = sh
		_post_rect.material = _post_mat
	add_child(_post_rect)


func trigger_impact_frame(accent: Color = Color(0.247, 0.78, 0.64), duration: float = 0.065) -> void:
	var reduce: bool = GameState != null and GameState.reduce_flash
	_impact_dur = maxf(0.03, duration)
	_impact_timer = _impact_dur
	_impact_peak = 0.24 if reduce else 0.72
	if _post_mat != null:
		_post_mat.set_shader_parameter("impact_accent", accent)
		_post_mat.set_shader_parameter("impact_mix", _impact_peak)
	if _post_rect != null:
		_post_rect.visible = true
	queue_redraw()


func trigger_chromatic_hit(strength: float = 0.016, duration: float = 0.18) -> void:
	var reduce: bool = GameState != null and GameState.reduce_flash
	_aberration_peak = clampf(strength * (0.35 if reduce else 1.0), 0.002, 0.032)
	_aberration_dur = maxf(0.05, duration)
	_aberration_timer = _aberration_dur
	if _post_mat != null:
		_post_mat.set_shader_parameter("aberration_strength", _aberration_peak)
	if _post_rect != null:
		_post_rect.visible = true


func trigger_comic_burst(glyph: String, accent: Color, screen_pos: Vector2 = Vector2(-1.0, -1.0), heavy: bool = false) -> void:
	var center: Vector2 = screen_pos
	if center.x < 0.0 or center.y < 0.0:
		center = size * Vector2(0.50, 0.44)
	_bursts.append({
		"glyph": glyph,
		"color": accent,
		"pos": center,
		"heavy": heavy,
		"elapsed": 0.0,
		"duration": 0.36 if heavy else 0.24,
		"seed": abs(hash(glyph)) + _bursts.size() * 31,
	})
	queue_redraw()


func _process(delta: float) -> void:
	var dirty_shader: bool = false
	if _impact_timer > 0.0:
		_impact_timer = maxf(0.0, _impact_timer - delta)
		dirty_shader = true
	if _aberration_timer > 0.0:
		_aberration_timer = maxf(0.0, _aberration_timer - delta)
		dirty_shader = true

	if dirty_shader and _post_mat != null:
		var imp_v: float = (_impact_timer / maxf(0.01, _impact_dur)) * _impact_peak if _impact_timer > 0.0 else 0.0
		var ab_v: float = (_aberration_timer / maxf(0.01, _aberration_dur)) * _aberration_peak if _aberration_timer > 0.0 else 0.0
		_post_mat.set_shader_parameter("impact_mix", imp_v)
		_post_mat.set_shader_parameter("aberration_strength", ab_v)
		if _post_rect != null:
			_post_rect.visible = (imp_v > 0.002 or ab_v > 0.0005)

	if not _bursts.is_empty():
		for i in range(_bursts.size() - 1, -1, -1):
			var b: Dictionary = _bursts[i]
			b["elapsed"] = float(b["elapsed"]) + delta
			if float(b["elapsed"]) >= float(b["duration"]):
				_bursts.remove_at(i)
		queue_redraw()


func _draw() -> void:
	if _bursts.is_empty() or size.x < 10.0:
		return
	var disp_font: Font = SteampunkTheme.get_display_font()
	for b: Dictionary in _bursts:
		var u: float = clampf(float(b["elapsed"]) / maxf(0.01, float(b["duration"])), 0.0, 1.0)
		var alpha: float = 1.0 - u * u
		var col: Color = b["color"] as Color
		var pos: Vector2 = b["pos"] as Vector2
		var heavy: bool = bool(b["heavy"])
		var bseed: int = int(b["seed"])
		var ink: Color = Color(0.04, 0.03, 0.05, alpha * 0.92)
		var stroke: Color = Color(col.r, col.g, col.b, alpha * 0.92)

		# Hand-drawn comic speed-lines radiating around action climax
		var ray_count: int = 16 if heavy else 8
		var inner_r: float = lerpf(42.0, 128.0 if heavy else 86.0, u)
		var outer_r: float = inner_r + (96.0 if heavy else 54.0)
		for ri in ray_count:
			var ang: float = (TAU / float(ray_count)) * float(ri) + float(bseed % 7) * 0.17
			var p0: Vector2 = pos + Vector2(cos(ang), sin(ang)) * inner_r
			var p1: Vector2 = pos + Vector2(cos(ang), sin(ang)) * outer_r
			draw_line(p0, p1, ink, 4.0 if heavy else 2.6)
			draw_line(p0, p1, stroke, 2.0 if heavy else 1.4)

		# Crossed ink slash vector for heavy skills/parry
		if heavy and u < 0.65:
			var s_len: float = 155.0 * (0.7 + u * 0.6)
			var d1: Vector2 = Vector2(cos(-0.42), sin(-0.42)) * s_len
			draw_line(pos - d1, pos + d1, ink, 7.0)
			draw_line(pos - d1, pos + d1, Color(1.0, 0.94, 0.72, alpha), 3.0)

		# Math glyph callout stamp (∇L, k=3 Σ, ∂L/∂w, STOP*, etc.)
		var glyph: String = str(b["glyph"])
		if not glyph.is_empty():
			var fsz: int = 24 if heavy else 16
			var gpos: Vector2 = pos + Vector2(-float(glyph.length() * fsz) * 0.30, -24.0 - u * 36.0)
			draw_string(disp_font, gpos + Vector2(3.0, 3.0), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, ink)
			draw_string(disp_font, gpos, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, stroke)
