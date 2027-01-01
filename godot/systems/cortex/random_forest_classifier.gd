class_name RandomForestClassifier
extends CortexClassifier

## Deterministic 5-tree Random Forest Ensemble (Bagging + feature/threshold diversity).
## Averages predictions across bootstrapped DecisionTreeClassifiers to cut variance sharply
## while preserving clean non-linear decision regions.

const TREE_COUNT: int = 5

var _trees: Array[DecisionTreeClassifier] = []


func model_id() -> String:
	return "random_forest"


func fit(samples: Array[Dictionary], epochs: int = 8, learning_rate: float = 1.0, regularization: float = 0.1) -> void:
	_trees.clear()
	if samples.is_empty():
		return

	var n: int = samples.size()
	for t_idx: int in TREE_COUNT:
		var boot: Array[Dictionary] = []
		var boot_seed: int = 4109 + t_idx * 977
		for i: int in n:
			var pick: int = int(floor(Rng.random_at(boot_seed, i) * float(n))) % n
			boot.append(samples[pick])
		var tree: DecisionTreeClassifier = DecisionTreeClassifier.new()
		var jitter: float = (float(t_idx) - 2.0) * 0.06
		tree.configure_ensemble_variant(t_idx % 2, jitter)
		tree.fit(boot, epochs, learning_rate, regularization)
		_trees.append(tree)


func predict_prob(features: Vector2, memorization: float) -> float:
	if _trees.is_empty():
		return 0.5
	var sum_p: float = 0.0
	for tree: DecisionTreeClassifier in _trees:
		sum_p += tree.predict_prob(features, memorization)
	return clampf(sum_p / float(_trees.size()), 0.01, 0.99)
