class_name CortexClassifier
extends RefCounted

## Interface base for all interchangeable supervised models in HINEL-0's Cortex.


func fit(_samples: Array[Dictionary], _epochs: int = 8, _learning_rate: float = 1.0, _regularization: float = 0.1) -> void:
	pass


func predict_prob(_features: Vector2, _memorization: float) -> float:
	return 0.5


func predict(features: Vector2, memorization: float) -> int:
	return 1 if predict_prob(features, memorization) >= 0.5 else 0


func model_id() -> String:
	return "base"
