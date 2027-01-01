class_name MiniMlpClassifier
extends CortexClassifier

## Deterministic 2-Layer Neural Network (2 -> 8 ReLU hidden -> 1 Sigmoid output)
## trained via full-batch backpropagation with L2 weight decay and selectable
## SGD, Momentum, or Adam optimizer modes. Carves smooth non-linear boundaries (XOR, rings, crescents).

const HIDDEN_SIZE: int = 8

var optimizer_mode: String = "sgd" # "sgd" | "momentum" | "adam"
var _w1: Array[Vector2] = []
var _b1: PackedFloat32Array = PackedFloat32Array()
var _w2: PackedFloat32Array = PackedFloat32Array()
var _b2: float = 0.0
var _trained: bool = false


func model_id() -> String:
	return "mini_mlp"


func fit(samples: Array[Dictionary], epochs: int = 8, learning_rate: float = 1.0, regularization: float = 0.1) -> void:
	_w1.clear()
	_b1.resize(HIDDEN_SIZE)
	_w2.resize(HIDDEN_SIZE)
	_b2 = 0.0
	_trained = false

	# Deterministic He-like fan-in initialization around the unit circle so every quadrant starts covered
	for h: int in HIDDEN_SIZE:
		var ang: float = float(h) * (TAU / float(HIDDEN_SIZE)) + 0.35
		_w1.append(Vector2(cos(ang) * 0.95, sin(ang) * 0.95))
		_b1[h] = -0.35 if (h % 2 == 0) else 0.35
		_w2[h] = 0.55 if (h % 2 == 0) else -0.55

	if samples.is_empty():
		return

	var n: float = float(samples.size())
	var lr: float = clampf(learning_rate * (0.055 if optimizer_mode == "adam" else 0.18), 0.015, 0.55)
	var l2: float = clampf(regularization * 0.08, 0.0, 0.12)
	var total_steps: int = clampi(epochs * 3, 12, 160)

	# Optimizer state buffers (first & second moments)
	var m_w1: Array[Vector2] = []
	var v_w1: Array[Vector2] = []
	var m_b1: PackedFloat32Array = PackedFloat32Array()
	var v_b1: PackedFloat32Array = PackedFloat32Array()
	var m_w2: PackedFloat32Array = PackedFloat32Array()
	var v_w2: PackedFloat32Array = PackedFloat32Array()
	m_b1.resize(HIDDEN_SIZE)
	v_b1.resize(HIDDEN_SIZE)
	m_w2.resize(HIDDEN_SIZE)
	v_w2.resize(HIDDEN_SIZE)
	for _h: int in HIDDEN_SIZE:
		m_w1.append(Vector2.ZERO)
		v_w1.append(Vector2.ZERO)
	var m_b2: float = 0.0
	var v_b2: float = 0.0

	var beta1: float = 0.85 if optimizer_mode == "momentum" else 0.9
	var beta2: float = 0.999
	var eps: float = 1e-6

	for step: int in total_steps:
		var gw1: Array[Vector2] = []
		var gb1: PackedFloat32Array = PackedFloat32Array()
		var gw2: PackedFloat32Array = PackedFloat32Array()
		gb1.resize(HIDDEN_SIZE)
		gw2.resize(HIDDEN_SIZE)
		for _h: int in HIDDEN_SIZE:
			gw1.append(Vector2.ZERO)
		var gb2: float = 0.0

		for s: Dictionary in samples:
			var pt: Vector2 = s["features"]
			var y: float = float(int(s["label"]))

			# Forward pass: Hidden ReLU -> Output Sigmoid
			var a1: PackedFloat32Array = PackedFloat32Array()
			a1.resize(HIDDEN_SIZE)
			var z2: float = _b2
			for h: int in HIDDEN_SIZE:
				var z1: float = _w1[h].dot(pt) + _b1[h]
				var act: float = z1 if z1 > 0.0 else 0.05 * z1 # LeakyReLU avoids dead neurons
				a1[h] = act
				z2 += _w2[h] * act
			var p: float = 1.0 / (1.0 + exp(-clampf(z2, -18.0, 18.0)))
			var dz2: float = p - y

			# Backward pass (chain rule through hidden layer)
			gb2 += dz2
			for h: int in HIDDEN_SIZE:
				gw2[h] += dz2 * a1[h]
				var z1: float = _w1[h].dot(pt) + _b1[h]
				var d_act: float = 1.0 if z1 > 0.0 else 0.05
				var dz1: float = dz2 * _w2[h] * d_act
				gw1[h] += pt * dz1
				gb1[h] += dz1

		var inv_n: float = 1.0 / n
		var t_step: float = float(step + 1)
		var b1_corr: float = 1.0 - pow(beta1, t_step)
		var b2_corr: float = 1.0 - pow(beta2, t_step)

		for h: int in HIDDEN_SIZE:
			var g1: Vector2 = gw1[h] * inv_n + _w1[h] * l2
			var gb_h: float = gb1[h] * inv_n
			var g2: float = gw2[h] * inv_n + _w2[h] * l2
			if optimizer_mode == "adam":
				m_w1[h] = m_w1[h] * beta1 + g1 * (1.0 - beta1)
				v_w1[h] = v_w1[h] * beta2 + Vector2(g1.x * g1.x, g1.y * g1.y) * (1.0 - beta2)
				var mh1: Vector2 = m_w1[h] / maxf(eps, b1_corr)
				var vh1: Vector2 = v_w1[h] / maxf(eps, b2_corr)
				_w1[h] -= Vector2(lr * mh1.x / (sqrt(vh1.x) + eps), lr * mh1.y / (sqrt(vh1.y) + eps))

				m_b1[h] = m_b1[h] * beta1 + gb_h * (1.0 - beta1)
				v_b1[h] = v_b1[h] * beta2 + (gb_h * gb_h) * (1.0 - beta2)
				_b1[h] -= lr * (m_b1[h] / maxf(eps, b1_corr)) / (sqrt(v_b1[h] / maxf(eps, b2_corr)) + eps)

				m_w2[h] = m_w2[h] * beta1 + g2 * (1.0 - beta1)
				v_w2[h] = v_w2[h] * beta2 + (g2 * g2) * (1.0 - beta2)
				_w2[h] -= lr * (m_w2[h] / maxf(eps, b1_corr)) / (sqrt(v_w2[h] / maxf(eps, b2_corr)) + eps)
			elif optimizer_mode == "momentum":
				m_w1[h] = m_w1[h] * beta1 + g1
				_w1[h] -= lr * m_w1[h]
				m_b1[h] = m_b1[h] * beta1 + gb_h
				_b1[h] -= lr * m_b1[h]
				m_w2[h] = m_w2[h] * beta1 + g2
				_w2[h] -= lr * m_w2[h]
			else:
				_w1[h] -= lr * g1
				_b1[h] -= lr * gb_h
				_w2[h] -= lr * g2

		var g_b2: float = gb2 * inv_n
		if optimizer_mode == "adam":
			m_b2 = m_b2 * beta1 + g_b2 * (1.0 - beta1)
			v_b2 = v_b2 * beta2 + (g_b2 * g_b2) * (1.0 - beta2)
			_b2 -= lr * (m_b2 / maxf(eps, b1_corr)) / (sqrt(v_b2 / maxf(eps, b2_corr)) + eps)
		elif optimizer_mode == "momentum":
			m_b2 = m_b2 * beta1 + g_b2
			_b2 -= lr * m_b2
		else:
			_b2 -= lr * g_b2

	_trained = true


func predict_prob(features: Vector2, _memorization: float) -> float:
	if not _trained:
		return 0.5
	var z2: float = _b2
	for h: int in HIDDEN_SIZE:
		var z1: float = _w1[h].dot(features) + _b1[h]
		var act: float = z1 if z1 > 0.0 else 0.05 * z1
		z2 += _w2[h] * act
	return clampf(1.0 / (1.0 + exp(-clampf(z2, -18.0, 18.0))), 0.01, 0.99)
