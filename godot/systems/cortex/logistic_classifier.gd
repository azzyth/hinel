class_name LogisticClassifier
extends CortexClassifier

## Deterministic full-batch Logistic Regression trained via Gradient Descent with L2 regularization.
## Demonstrates smooth linear decision boundaries, learning-rate oscillation, and L2 shrinkage.

var weights: Vector2 = Vector2(0.1, 0.1)
var bias: float = 0.0
var optimizer_mode: String = "sgd" # "sgd" | "momentum" | "adam"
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
	var step_lr: float = clampf(learning_rate * (0.12 if optimizer_mode == "adam" else 0.25), 0.02, 1.5)
	var l2: float = clampf(regularization, 0.0, 0.95)
	var total_steps: int = clampi(epochs, 1, 120)

	var m_w: Vector2 = Vector2.ZERO
	var v_w: Vector2 = Vector2.ZERO
	var m_b: float = 0.0
	var v_b: float = 0.0
	var beta1: float = 0.85 if optimizer_mode == "momentum" else 0.9
	var beta2: float = 0.999
	var eps: float = 1e-6

	for step in total_steps:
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
		var grad_w: Vector2 = (gw / n) + l2 * weights
		var grad_b: float = gb / n
		if optimizer_mode == "adam":
			var t_s: float = float(step + 1)
			var b1c: float = maxf(eps, 1.0 - pow(beta1, t_s))
			var b2c: float = maxf(eps, 1.0 - pow(beta2, t_s))
			m_w = m_w * beta1 + grad_w * (1.0 - beta1)
			v_w = v_w * beta2 + Vector2(grad_w.x * grad_w.x, grad_w.y * grad_w.y) * (1.0 - beta2)
			var mwh: Vector2 = m_w / b1c
			var vwh: Vector2 = v_w / b2c
			weights -= Vector2(step_lr * mwh.x / (sqrt(vwh.x) + eps), step_lr * mwh.y / (sqrt(vwh.y) + eps))
			m_b = m_b * beta1 + grad_b * (1.0 - beta1)
			v_b = v_b * beta2 + (grad_b * grad_b) * (1.0 - beta2)
			bias -= step_lr * (m_b / b1c) / (sqrt(v_b / b2c) + eps)
		elif optimizer_mode == "momentum":
			m_w = m_w * beta1 + grad_w
			m_b = m_b * beta1 + grad_b
			weights -= step_lr * m_w
			bias -= step_lr * m_b
		else:
			weights -= step_lr * grad_w
			bias -= step_lr * grad_b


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
