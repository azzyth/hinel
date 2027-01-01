class_name DecisionTreeClassifier
extends CortexClassifier

## Deterministic 2D CART Decision Tree using Gini impurity splits and regularization-driven pruning.
## Solves non-linear axis-aligned patterns (like Chapter 3 XOR Canopy) where linear classifiers fail,
## while visibly demonstrating how low regularization leads to deep overfitted branches.

var _root: Dictionary = {}
var _max_depth: int = 4
var _min_leaf: int = 3
var _feature_bias: int = 0
var _threshold_jitter: float = 0.0


func model_id() -> String:
	return "decision_tree"


func configure_ensemble_variant(feature_bias: int, threshold_jitter: float) -> void:
	_feature_bias = feature_bias
	_threshold_jitter = threshold_jitter


func fit(samples: Array[Dictionary], epochs: int = 8, _learning_rate: float = 1.0, regularization: float = 0.1) -> void:
	_root = {}
	if samples.is_empty():
		return

	# Higher regularization prunes depth & raises minimum leaf count; more epochs allow deeper splits.
	var reg: float = clampf(regularization, 0.0, 0.9)
	var epoch_depth: int = clampi(1 + int(epochs / 6), 1, 6)
	var reg_cap: int = clampi(int(roundf(lerpf(6.0, 2.0, reg))), 2, 6)
	_max_depth = mini(epoch_depth, reg_cap)
	_min_leaf = 2 if reg < 0.25 else (4 if reg < 0.55 else 6)
	_root = _build_node(samples, 0)


func predict_prob(features: Vector2, _memorization: float) -> float:
	if _root.is_empty():
		return 0.5
	var node: Dictionary = _root
	while not bool(node.get("leaf", true)):
		var axis: int = int(node.get("axis", 0))
		var thresh: float = float(node.get("threshold", 0.0))
		var val: float = features.x if axis == 0 else features.y
		node = (node["left"] as Dictionary) if val <= thresh else (node["right"] as Dictionary)
	return clampf(float(node.get("prob", 0.5)), 0.01, 0.99)


func _build_node(samples: Array[Dictionary], depth: int) -> Dictionary:
	var n: int = samples.size()
	if n == 0:
		return {"leaf": true, "prob": 0.5}

	var pos_count: int = 0
	for s: Dictionary in samples:
		if int(s["label"]) == 1:
			pos_count += 1
	var p1: float = float(pos_count) / float(n)
	if depth >= _max_depth or n < _min_leaf * 2 or pos_count == 0 or pos_count == n:
		return {"leaf": true, "prob": p1}

	var best_gini: float = INF
	var best_axis: int = -1
	var best_thresh: float = 0.0
	var best_left: Array[Dictionary] = []
	var best_right: Array[Dictionary] = []

	var axes: Array[int] = [0, 1]
	if _feature_bias == 1:
		axes = [1, 0]

	for axis: int in axes:
		var vals: Array[float] = []
		for s: Dictionary in samples:
			var pt: Vector2 = s["features"]
			vals.append(pt.x if axis == 0 else pt.y)
		vals.sort()

		# Sample up to 12 evenly spaced candidate split thresholds for fast deterministic CART fits
		var step: int = maxi(1, int(vals.size() / 12))
		var idx: int = step
		while idx < vals.size() - 1:
			var thresh: float = 0.5 * (vals[idx - 1] + vals[idx]) + _threshold_jitter
			var left_arr: Array[Dictionary] = []
			var right_arr: Array[Dictionary] = []
			var l_pos: int = 0
			var r_pos: int = 0
			for s: Dictionary in samples:
				var pt: Vector2 = s["features"]
				var v: float = pt.x if axis == 0 else pt.y
				if v <= thresh:
					left_arr.append(s)
					if int(s["label"]) == 1:
						l_pos += 1
				else:
					right_arr.append(s)
					if int(s["label"]) == 1:
						r_pos += 1

			if left_arr.size() >= _min_leaf and right_arr.size() >= _min_leaf:
				var g_left: float = _gini(l_pos, left_arr.size())
				var g_right: float = _gini(r_pos, right_arr.size())
				var weighted: float = (float(left_arr.size()) * g_left + float(right_arr.size()) * g_right) / float(n)
				if weighted < best_gini - 0.0005:
					best_gini = weighted
					best_axis = axis
					best_thresh = thresh
					best_left = left_arr
					best_right = right_arr
			idx += step

	if best_axis < 0:
		return {"leaf": true, "prob": p1}

	return {
		"leaf": false,
		"axis": best_axis,
		"threshold": best_thresh,
		"left": _build_node(best_left, depth + 1),
		"right": _build_node(best_right, depth + 1),
	}


static func _gini(pos_count: int, total: int) -> float:
	if total <= 0:
		return 0.0
	var p: float = float(pos_count) / float(total)
	return 1.0 - (p * p + (1.0 - p) * (1.0 - p))
