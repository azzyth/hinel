class_name ScatterPlotView
extends Control

## Live interactive 2D ML oscilloscope visualizer rendered via _draw():
## - Supervised mode: decision boundary heatmap + contour line + train/val/test markers
## - Clustering mode: K-Means 3-cluster assignments + crosshairs + inertia spokes
## Styled as a retro steampunk CRT monitor with scanlines, axis ticks, and corner reticles.

const DOMAIN_MIN: float = -2.8
const DOMAIN_MAX: float = 2.8
const GRID_RES: int = 28

var mode: String = "supervised" # "supervised" | "clusters"
var dataset: Dictionary = {}
var classifier: CortexClassifier = null
var memorization: float = 0.0
var kmeans_result: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(360, 290)
	clip_contents = true


func update_supervised(ds: Dictionary, clf: CortexClassifier, mem: float) -> void:
	mode = "supervised"
	dataset = ds
	classifier = clf
	memorization = mem
	queue_redraw()


func update_clusters(ds: Dictionary, km_res: Dictionary) -> void:
	mode = "clusters"
	dataset = ds
	kmeans_result = km_res
	queue_redraw()


func _to_screen(pt: Vector2) -> Vector2:
	var nx: float = (pt.x - DOMAIN_MIN) / (DOMAIN_MAX - DOMAIN_MIN)
	var ny: float = 1.0 - (pt.y - DOMAIN_MIN) / (DOMAIN_MAX - DOMAIN_MIN)
	return Vector2(nx * size.x, ny * size.y)


func _draw() -> void:
	if size.x <= 8.0 or size.y <= 8.0:
		return

	# Deep phosphor CRT glass background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.032, 0.044, 0.050, 1.0), true)

	if mode == "supervised" and classifier != null:
		_draw_decision_boundary()
		_draw_axes()
		_draw_supervised_points()
	elif mode == "clusters":
		_draw_axes()
		_draw_cluster_points()
	else:
		_draw_axes()

	_draw_crt_overlay()


func _draw_decision_boundary() -> void:
	var cell_w: float = size.x / float(GRID_RES)
	var cell_h: float = size.y / float(GRID_RES)
	var c0: Color = Color(0.39, 0.14, 0.50, 0.44)
	var cmid: Color = Color(0.05, 0.06, 0.08, 0.20)
	var c1: Color = Color(0.09, 0.48, 0.40, 0.44)
	for gx in GRID_RES:
		for gy in GRID_RES:
			var fx: float = lerpf(DOMAIN_MIN, DOMAIN_MAX, (float(gx) + 0.5) / float(GRID_RES))
			var fy: float = lerpf(DOMAIN_MAX, DOMAIN_MIN, (float(gy) + 0.5) / float(GRID_RES))
			var p: float = clampf(classifier.predict_prob(Vector2(fx, fy), memorization), 0.0, 1.0)
			var fill: Color = c0.lerp(cmid, p * 2.0) if p < 0.5 else cmid.lerp(c1, (p - 0.5) * 2.0)
			var r: Rect2 = Rect2(float(gx) * cell_w, float(gy) * cell_h, cell_w + 1.0, cell_h + 1.0)
			draw_rect(r, fill, true)
			# Subtle 0.5 decision boundary pixel band highlight
			if absf(p - 0.5) < 0.055:
				draw_rect(r, Color(1.0, 0.85, 0.36, 0.22), true)


func _draw_axes() -> void:
	# Subtle oscilloscope grid lines
	var grid_col: Color = Color(0.247, 0.78, 0.64, 0.075)
	for v in [-2.0, -1.0, 1.0, 2.0]:
		var px: float = _to_screen(Vector2(v, 0.0)).x
		var py: float = _to_screen(Vector2(0.0, v)).y
		draw_line(Vector2(px, 0.0), Vector2(px, size.y), grid_col, 1.0)
		draw_line(Vector2(0.0, py), Vector2(size.x, py), grid_col, 1.0)

	# Primary center crosshairs
	var mid: Vector2 = _to_screen(Vector2.ZERO)
	var axis_col: Color = Color(0.247, 0.78, 0.64, 0.28)
	draw_line(Vector2(0.0, mid.y), Vector2(size.x, mid.y), axis_col, 1.2)
	draw_line(Vector2(mid.x, 0.0), Vector2(mid.x, size.y), axis_col, 1.2)

	# Small calibration ticks along center axes
	for v in [-2.0, -1.0, 1.0, 2.0]:
		var p_x: Vector2 = _to_screen(Vector2(v, 0.0))
		var p_y: Vector2 = _to_screen(Vector2(0.0, v))
		draw_line(p_x + Vector2(0.0, -4.0), p_x + Vector2(0.0, 4.0), Color(0.84, 0.67, 0.18, 0.42), 1.5)
		draw_line(p_y + Vector2(-4.0, 0.0), p_y + Vector2(4.0, 0.0), Color(0.84, 0.67, 0.18, 0.42), 1.5)


func _draw_supervised_points() -> void:
	var outline: Color = Color(0.03, 0.025, 0.035, 0.92)

	var train: Array = dataset.get("train", [])
	for s_var: Variant in train:
		var s: Dictionary = s_var as Dictionary
		var pos: Vector2 = _to_screen(s["features"])
		var label: int = int(s["label"])
		var col: Color = Color(0.32, 0.94, 0.80) if label == 1 else Color(0.88, 0.46, 0.98)
		draw_circle(pos, 4.8, outline)
		draw_circle(pos, 3.6, col)
		if bool(s.get("noisy", false)):
			draw_arc(pos, 7.2, 0.0, TAU, 12, Color(0.98, 0.30, 0.28, 0.95), 1.8)

	var val: Array = dataset.get("validation", [])
	for s_var: Variant in val:
		var s: Dictionary = s_var as Dictionary
		var pos: Vector2 = _to_screen(s["features"])
		var label: int = int(s["label"])
		var col: Color = Color(1.0, 0.86, 0.36) if label == 1 else Color(0.96, 0.72, 1.0)
		var outer: PackedVector2Array = PackedVector2Array([
			pos + Vector2(0.0, -6.0),
			pos + Vector2(6.0, 0.0),
			pos + Vector2(0.0, 6.0),
			pos + Vector2(-6.0, 0.0),
		])
		var inner: PackedVector2Array = PackedVector2Array([
			pos + Vector2(0.0, -4.4),
			pos + Vector2(4.4, 0.0),
			pos + Vector2(0.0, 4.4),
			pos + Vector2(-4.4, 0.0),
		])
		draw_colored_polygon(outer, outline)
		draw_colored_polygon(inner, col)

	var test_pts: Array = dataset.get("test", [])
	for s_var: Variant in test_pts:
		var s: Dictionary = s_var as Dictionary
		var pos: Vector2 = _to_screen(s["features"])
		var label: int = int(s["label"])
		var col: Color = Color(0.55, 1.0, 0.92) if label == 1 else Color(1.0, 0.62, 0.88)
		var tri: PackedVector2Array = PackedVector2Array([
			pos + Vector2(0.0, -5.2),
			pos + Vector2(4.8, 4.2),
			pos + Vector2(-4.8, 4.2),
		])
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), outline, 3.0, false)
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), col, 1.6, false)


func _draw_cluster_points() -> void:
	var palette: Array[Color] = [
		Color(0.32, 0.94, 0.80),
		Color(1.0, 0.84, 0.32),
		Color(0.86, 0.46, 0.98),
	]
	var samples: Array = dataset.get("samples", [])
	var assigns: PackedInt32Array = kmeans_result.get("assignments", PackedInt32Array())
	var centroids: Array = kmeans_result.get("centroids", [])
	var outline: Color = Color(0.03, 0.025, 0.035, 0.92)

	for i in samples.size():
		var s: Dictionary = samples[i]
		var pos: Vector2 = _to_screen(s["features"])
		var cid: int = assigns[i] if i < assigns.size() else 0
		var col: Color = palette[cid % palette.size()]
		if cid < centroids.size():
			var cpos: Vector2 = _to_screen(centroids[cid])
			draw_line(pos, cpos, Color(col.r, col.g, col.b, 0.22), 1.0)
		draw_circle(pos, 4.8, outline)
		draw_circle(pos, 3.7, col)

	var font: Font = SteampunkTheme.get_display_font()
	for ci in centroids.size():
		var cpos: Vector2 = _to_screen(centroids[ci])
		var col: Color = palette[ci % palette.size()]
		draw_circle(cpos, 10.0, Color(col.r, col.g, col.b, 0.20))
		draw_circle(cpos, 7.8, Color(0.04, 0.035, 0.04))
		draw_arc(cpos, 7.8, 0.0, TAU, 16, col, 2.2)
		draw_line(cpos + Vector2(-5.5, 0.0), cpos + Vector2(5.5, 0.0), col, 2.0)
		draw_line(cpos + Vector2(0.0, -5.5), cpos + Vector2(0.0, 5.5), col, 2.0)
		var lpos: Vector2 = cpos + Vector2(12.0, -10.0)
		var badge: Rect2 = Rect2(lpos + Vector2(-3.0, -10.0), Vector2(22.0, 14.0))
		draw_rect(badge, Color(0.03, 0.04, 0.05, 0.90), true)
		draw_rect(badge, col, false, 1.0)
		draw_string(font, lpos, "C%d" % (ci + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)


func _draw_crt_overlay() -> void:
	# Subtle retro horizontal scanlines
	var y: float = 0.0
	var scan_col: Color = Color(0.0, 0.0, 0.0, 0.11)
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), scan_col, 1.0)
		y += 3.0

	# Edge phosphor vignette frame
	var edge: Color = Color(0.0, 0.0, 0.0, 0.34)
	draw_rect(Rect2(0.0, 0.0, size.x, 8.0), edge, true)
	draw_rect(Rect2(0.0, size.y - 8.0, size.x, 8.0), edge, true)
	draw_rect(Rect2(0.0, 0.0, 8.0, size.y), edge, true)
	draw_rect(Rect2(size.x - 8.0, 0.0, 8.0, size.y), edge, true)

	# Crisp corner targeting reticles
	var rcol: Color = Color(0.247, 0.78, 0.64, 0.72)
	var b: float = 12.0
	var pad: float = 6.0
	# Top-left
	draw_line(Vector2(pad, pad), Vector2(pad + b, pad), rcol, 2.0)
	draw_line(Vector2(pad, pad), Vector2(pad, pad + b), rcol, 2.0)
	# Top-right
	draw_line(Vector2(size.x - pad, pad), Vector2(size.x - pad - b, pad), rcol, 2.0)
	draw_line(Vector2(size.x - pad, pad), Vector2(size.x - pad, pad + b), rcol, 2.0)
	# Bottom-left
	draw_line(Vector2(pad, size.y - pad), Vector2(pad + b, size.y - pad), rcol, 2.0)
	draw_line(Vector2(pad, size.y - pad), Vector2(pad, size.y - pad - b), rcol, 2.0)
	# Bottom-right
	draw_line(Vector2(size.x - pad, size.y - pad), Vector2(size.x - pad - b, size.y - pad), rcol, 2.0)
	draw_line(Vector2(size.x - pad, size.y - pad), Vector2(size.x - pad, size.y - pad - b), rcol, 2.0)

	# Outer recessed inner bezel line
	draw_rect(Rect2(Vector2.ZERO, size), SteampunkTheme.COL_BRASS_DIM, false, 2.0)
