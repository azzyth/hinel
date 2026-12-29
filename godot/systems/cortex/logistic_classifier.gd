class_name LogisticClassifier
extends CortexClassifier

## Deterministic full-batch Logistic Regression trained via Gradient Descent with L2 regularization.
## Demonstrates smooth linear decision boundaries, learning-rate oscillation, and L2 shrinkage.

var weights: Vector2 = Vector2(0.1, 0.1)
var bias: float = 0.0
var _samples: Array[Dictionary] = []


func model_id() -> String:
	return "logistic"


func fit(samples: Array[Dictionary], epochs: int = 8, learning_rate: float = 1.0, regularization: float = 0.1) -> void:
	_samples = samples
	weights = Vector2(0.1, 0.1)
	bias = 0.0
	if samples.is_empty():
		return

	var n: float = float(samples.size())
	var step_lr: float = clampf(learning_rate * 0.25, 0.02, 1.5)
	var l2: float = clampf(regularization, 0.0, 0.95)
	var total_steps: int = clampi(epochs, 1, 120)

	for _step in total_steps:
		var gw: Vector2 = Vector2.ZERO
		var gb: float = 0.0
		for sample: Dictionary in samples:
			var pt: Vector2 = sample["features"]
			var y: float = float(int(sample["label"]))
			var z: float = clampf(weights.dot(pt) + bias, -20.0, 20.0)
			var p: float = 1.0 / (1.0 + exp(-z))
			var err: float = p - y
			gw += pt * err
			gb += err
		weights -= step_lr * ((gw / n) + l2 * weights)
		bias -= step_lr * (gb / n)


func predict_prob(features: Vector2, memorization: float) -> float:
	if _samples.is_empty():
		return 0.0
	var z: float = clampf(weights.dot(features) + bias, -20.0, 20.0)
	var linear_prob: float = 1.0 / (1.0 + exp(-z))

	# Small memorization bleed at high overfitting so noisy samples visibly warp boundary stability.
	var mem: float = clampf(memorization * 0.65, 0.0, 0.85)
	if mem <= 0.01:
		return linear_prob

	var nearest_label: int = 0
	var nearest_dist: float = INF
	for sample: Dictionary in _samples:
		var pt: Vector2 = sample["features"]
		var d: float = features.distance_to(pt)
		if d < nearest_dist:
			nearest_dist = d
			nearest_label = int(sample["label"])
	return (1.0 - mem) * linear_prob + mem * float(nearest_label)
