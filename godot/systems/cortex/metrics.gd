class_name CortexMetrics
extends RefCounted

## Real confusion-matrix ML metrics and Cortex generalization status classifier.


static func round2(value: float) -> float:
	return roundf(value * 100.0) / 100.0


static func build_confusion(samples: Array[Dictionary], classifier: CortexClassifier, memorization: float) -> Dictionary:
	var tp: int = 0
	var fp: int = 0
	var tn: int = 0
	var fn: int = 0

	for sample: Dictionary in samples:
		var pt: Vector2 = sample["features"]
		var label: int = int(sample["label"])
		var predicted: int = classifier.predict(pt, memorization)
		if label == 1 and predicted == 1:
			tp += 1
		elif label == 0 and predicted == 1:
			fp += 1
		elif label == 0 and predicted == 0:
			tn += 1
		else:
			fn += 1

	return {"tp": tp, "fp": fp, "tn": tn, "fn": fn}


static func accuracy_of(matrix: Dictionary) -> float:
	var tp: int = int(matrix.get("tp", 0))
	var fp: int = int(matrix.get("fp", 0))
	var tn: int = int(matrix.get("tn", 0))
	var fn: int = int(matrix.get("fn", 0))
	var total: int = tp + fp + tn + fn
	return 0.0 if total == 0 else float(tp + tn) / float(total)


static func precision_of(matrix: Dictionary) -> float:
	var tp: int = int(matrix.get("tp", 0))
	var fp: int = int(matrix.get("fp", 0))
	var denom: int = tp + fp
	return 0.0 if denom == 0 else float(tp) / float(denom)


static func recall_of(matrix: Dictionary) -> float:
	var tp: int = int(matrix.get("tp", 0))
	var fn: int = int(matrix.get("fn", 0))
	var denom: int = tp + fn
	return 0.0 if denom == 0 else float(tp) / float(denom)


static func f1_of(precision: float, recall: float) -> float:
	if precision + recall <= 0.0:
		return 0.0
	return (2.0 * precision * recall) / (precision + recall)


static func compute(dataset: Dictionary, classifier: CortexClassifier, memorization: float) -> Dictionary:
	var train_samples: Array[Dictionary] = dataset["train"]
	var val_samples: Array[Dictionary] = dataset["validation"]

	var train_m: Dictionary = build_confusion(train_samples, classifier, memorization)
	var val_m: Dictionary = build_confusion(val_samples, classifier, memorization)

	var train_acc: float = accuracy_of(train_m)
	var val_acc: float = accuracy_of(val_m)
	var prec: float = precision_of(val_m)
	var rec: float = recall_of(val_m)

	return {
		"train_accuracy": round2(train_acc),
		"validation_accuracy": round2(val_acc),
		"precision": round2(prec),
		"recall": round2(rec),
		"f1": round2(f1_of(prec, rec)),
		"generalization_gap": round2(train_acc - val_acc),
		"confusion_val": val_m,
	}


static func classify_status(epochs_trained: int, metrics: Dictionary) -> String:
	if epochs_trained <= 0:
		return "untrained"
	var train_acc: float = float(metrics.get("train_accuracy", 0.0))
	var val_acc: float = float(metrics.get("validation_accuracy", 0.0))
	var gap: float = float(metrics.get("generalization_gap", 0.0))
	if train_acc < 0.7 and val_acc < 0.7:
		return "underfit"
	if gap >= 0.1:
		return "overfit"
	return "balanced"
