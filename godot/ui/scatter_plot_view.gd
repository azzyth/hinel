class_name ScatterPlotView
extends Control

## Live interactive 2D ML visualizer rendered via _draw():
## - Supervised mode: decision boundary heatmap + noisy train points + clean validation diamonds
## - Clustering mode: K-Means 3-cluster assignments + centroids + inertia lines

const DOMAIN_MIN: float = -2.8
const DOMAIN_MAX: float = 2.8
const GRID_RES: int = 24

var mode: String = "supervised" # "supervised" | "clusters"
var dataset: Dictionary = {}
var classifier: CortexClassifier = null
var memorization: float = 0.0
var kmeans_result: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(310, 260)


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
	if size.x <= 4.0 or size.y <= 4.0:
		return

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.045, 0.055, 1.0), true)

	if mode == "supervised" and classifier != null:
		_draw_decision_boundary()
		_draw_axes()
		_draw_supervised_points()
	elif mode == "clusters":
		_draw_axes()
		_draw_cluster_points()
	else:
		_draw_axes()

	draw_rect(Rect2(Vector2.ZERO, size), SteampunkTheme.COL_BRASS_DIM, false, 2.0)


func _draw_decision_boundary() -> void:
	var cell_w: float = size.x / float(GRID_RES)
	var cell_h: float = size.y / float(GRID_RES)
	for gx in GRID_RES:
		for gy in GRID_RES:
			var fx: float = lerpf(DOMAIN_MIN, DOMAIN_MAX, (float(gx) + 0.5) / float(GRID_RES))
			var fy: float = lerpf(DOMAIN_MAX, DOMAIN_MIN, (float(gy) + 0.5) / float(GRID_RES))
			var p: float = classifier.predict_prob(Vector2(fx, fy), memorization)
			var c0: Color = Color(0.42, 0.16, 0.52, 0.34)
			var c1: Color = Color(0.14, 0.48, 0.42, 0.34)
			var fill: Color = c0.lerp(c1, clampf(p, 0.0, 1.0))
			draw_rect(Rect2(float(gx) * cell_w, float(gy) * cell_h, cell_w + 1.0, cell_h + 1.0), fill, true)


func _draw_axes() -> void:
	var mid: Vector2 = _to_screen(Vector2.ZERO)
	draw_line(Vector2(0.0, mid.y), Vector2(size.x, mid.y), Color(1.0, 1.0, 1.0, 0.14), 1.0)
	draw_line(Vector2(mid.x, 0.0), Vector2(mid.x, size.y), Color(1.0, 1.0, 1.0, 0.14), 1.0)


func _draw_supervised_points() -> void:
	var train: Array = dataset.get("train", [])
	for s_var: Variant in train:
		var s: Dictionary = s_var as Dictionary
		var pos: Vector2 = _to_screen(s["features"])
		var label: int = int(s["label"])
		var col: Color = Color(0.32, 0.90, 0.78) if label == 1 else Color(0.86, 0.45, 0.96)
		draw_circle(pos, 3.6, col)
		if bool(s.get("noisy", false)):
			draw_arc(pos, 6.2, 0.0, TAU, 12, Color(0.95, 0.30, 0.25), 1.4)

	var val: Array = dataset.get("validation", [])
	for s_var: Variant in val:
		var s: Dictionary = s_var as Dictionary
		var pos: Vector2 = _to_screen(s["features"])
		var label: int = int(s["label"])
		var col: Color = Color(1.0, 0.88, 0.45) if label == 1 else Color(0.95, 0.75, 0.98)
		var pts: PackedVector2Array = PackedVector2Array([
			pos + Vector2(0.0, -4.5),
			pos + Vector2(4.5, 0.0),
			pos + Vector2(0.0, 4.5),
			pos + Vector2(-4.5, 0.0),
		])
		draw_colored_polygon(pts, col)

	var test_pts: Array = dataset.get("test", [])
	for s_var: Variant in test_pts:
		var s: Dictionary = s_var as Dictionary
		var pos: Vector2 = _to_screen(s["features"])
		var label: int = int(s["label"])
		var col: Color = Color(0.55, 1.0, 0.92) if label == 1 else Color(1.0, 0.65, 0.88)
		var tri: PackedVector2Array = PackedVector2Array([
			pos + Vector2(0.0, -4.5),
			pos + Vector2(4.2, 3.8),
			pos + Vector2(-4.2, 3.8),
		])
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), col, 1.5, true)


func _draw_cluster_points() -> void:
	var palette: Array[Color] = [
		Color(0.32, 0.90, 0.78),
		Color(1.0, 0.82, 0.30),
		Color(0.82, 0.42, 0.96),
	]
	var samples: Array = dataset.get("samples", [])
	var assigns: PackedInt32Array = kmeans_result.get("assignments", PackedInt32Array())
	var centroids: Array = kmeans_result.get("centroids", [])

	for i in samples.size():
		var s: Dictionary = samples[i]
		var pos: Vector2 = _to_screen(s["features"])
		var cid: int = assigns[i] if i < assigns.size() else 0
		var col: Color = palette[cid % palette.size()]
		if cid < centroids.size():
			var cpos: Vector2 = _to_screen(centroids[cid])
			draw_line(pos, cpos, Color(col.r, col.g, col.b, 0.2), 1.0)
		draw_circle(pos, 3.8, col)

	for ci in centroids.size():
		var cpos: Vector2 = _to_screen(centroids[ci])
		var col: Color = palette[ci % palette.size()]
		draw_circle(cpos, 7.5, Color(0.05, 0.04, 0.05))
		draw_arc(cpos, 7.5, 0.0, TAU, 16, col, 2.5)
		draw_line(cpos + Vector2(-5.0, 0.0), cpos + Vector2(5.0, 0.0), col, 2.0)
		draw_line(cpos + Vector2(0.0, -5.0), cpos + Vector2(0.0, 5.0), col, 2.0)
