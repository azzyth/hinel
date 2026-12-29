class_name PrototypeClassifier
extends CortexClassifier

## Deterministic nearest-centroid classifier blended with 1-NN sample memorization.
## memorization = 0 -> pure generalization; memorization = 1 -> pure rote lookup.

var _centroid_0: Vector2 = Vector2(-1.0, -1.0)
var _centroid_1: Vector2 = Vector2(1.0, 1.0)
var _samples: Array[Dictionary] = []


func model_id() -> String:
	return "prototype"


func fit(samples: Array[Dictionary], _epochs: int = 8, _learning_rate: float = 1.0, _regularization: float = 0.1) -> void:
	_samples = samples
	_centroid_0 = _centroid_of(samples, 0, Vector2(-1.0, -1.0))
	_centroid_1 = _centroid_of(samples, 1, Vector2(1.0, 1.0))


func predict_prob(features: Vector2, memorization: float) -> float:
	if _samples.is_empty():
		return 0.0

	var d0: float = features.distance_to(_centroid_0)
	var d1: float = features.distance_to(_centroid_1)
	var centroid_prob: float = 1.0 / (1.0 + exp(-(d0 - d1) * 1.4))

	var nearest_label: int = 0
	var nearest_dist: float = INF
	for sample: Dictionary in _samples:
		var pt: Vector2 = sample["features"]
		var d: float = features.distance_to(pt)
		if d < nearest_dist:
			nearest_dist = d
			nearest_label = int(sample["label"])

	var mem: float = clampf(memorization, 0.0, 1.0)
	return (1.0 - mem) * centroid_prob + mem * float(nearest_label)


func _centroid_of(samples: Array[Dictionary], target_label: int, fallback: Vector2) -> Vector2:
	var acc: Vector2 = Vector2.ZERO
	var count: int = 0
	for sample: Dictionary in samples:
		if int(sample["label"]) != target_label:
			continue
		var pt: Vector2 = sample["features"]
		acc += pt
		count += 1
	if count == 0:
		return fallback
	return acc / float(count)
