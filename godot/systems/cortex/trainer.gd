class_name CortexTrainer
extends RefCounted

## Pure Cortex training pipeline shared by BOTH the Bengkel ML Workbench AND Tactical Slow-Mo Combat.
## Resolves the v0.10 web gap where workshop training ignored equipped syntax modifiers.


const MODEL_LABELS: Dictionary = {
	"prototype": "Prototype (Centroid+1NN)",
	"logistic": "Logistic Regression",
	"decision_tree": "Decision Tree (CART)",
	"random_forest": "Random Forest (5 Trees)",
	"mini_mlp": "Mini MLP (2->8->1 NN)",
}

const OPTIMIZER_LABELS: Dictionary = {
	"sgd": "SGD",
	"momentum": "Momentum",
	"adam": "Adam",
}


static func make_classifier(model_type: String, optimizer_mode: String = "sgd") -> CortexClassifier:
	match model_type:
		"logistic":
			var lg: LogisticClassifier = LogisticClassifier.new()
			lg.optimizer_mode = optimizer_mode
			return lg
		"decision_tree":
			return DecisionTreeClassifier.new()
		"random_forest":
			return RandomForestClassifier.new()
		"mini_mlp":
			var mlp: MiniMlpClassifier = MiniMlpClassifier.new()
			mlp.optimizer_mode = optimizer_mode
			return mlp
		_:
			return PrototypeClassifier.new()


static func get_model_label(model_type: String) -> String:
	return str(MODEL_LABELS.get(model_type, model_type))


static func get_optimizer_label(optimizer_mode: String) -> String:
	return str(OPTIMIZER_LABELS.get(optimizer_mode, optimizer_mode.to_upper()))


static func get_recommended_model(dataset_key: String) -> Dictionary:
	var pat: String = CortexDataset.pattern_for_key(dataset_key)
	match pat:
		"noisy_harbor":
			return {
				"pattern": pat,
				"pattern_label": "Noisy Harbor (Imbalanced + Outliers)",
				"recommended": ["logistic", "random_forest"],
				"hint": "Clean spikes + regularize; Logistic or Random Forest holds steady.",
			}
		"xor_canopy":
			return {
				"pattern": pat,
				"pattern_label": "XOR Canopy (4-Quadrant Non-Linear)",
				"recommended": ["decision_tree", "random_forest", "mini_mlp"],
				"hint": "Linear lines cap near ~50%; switch to Decision Tree, Random Forest, or Mini MLP!",
			}
		"curved_basin":
			return {
				"pattern": pat,
				"pattern_label": "Curved Basin (Twin Crescents)",
				"recommended": ["random_forest", "mini_mlp"],
				"hint": "Curved slopes favor Random Forest or Mini MLP with Momentum/Adam.",
			}
		"skewed_forge":
			return {
				"pattern": pat,
				"pattern_label": "Skewed Forge (Concentric Manifold)",
				"recommended": ["mini_mlp", "random_forest"],
				"hint": "Radial rings require nonlinear layers: Mini MLP or Random Forest shines.",
			}
		_:
			return {
				"pattern": "binary",
				"pattern_label": "Linear Blobs (14% Train Noise)",
				"recommended": ["logistic", "prototype"],
				"hint": "Linearly separable: Logistic Regression generalizes cleanly with L2.",
			}


static func collect_syntax_modifiers(equipped_syntax: Array, syntax_by_id: Dictionary) -> Dictionary:
	var reg_bonus: float = 0.0
	var lr_bonus: float = 0.0
	for sid_var: Variant in equipped_syntax:
		var sid: String = str(sid_var)
		if not syntax_by_id.has(sid):
			continue
		var sdef: Dictionary = syntax_by_id[sid]
		var eff: Dictionary = sdef.get("effect", {})
		reg_bonus += float(eff.get("regularizationBonus", eff.get("regularization_bonus", 0.0)))
		lr_bonus += float(eff.get("learningRateBonus", eff.get("learning_rate_bonus", 0.0)))
	return {
		"regularization_bonus": reg_bonus,
		"learning_rate_bonus": lr_bonus,
	}


static func memorization_for(epochs: int, config: Dictionary, dataset_size: int, reg_bonus: float = 0.0) -> float:
	var reg: float = clampf(float(config.get("regularization", 0.1)) + reg_bonus, 0.0, 0.9)
	var lr: float = float(config.get("learning_rate", 1.4))
	var raw: float = (float(epochs) * lr) / float(maxi(dataset_size, 1))
	return clampf(raw, 0.0, 1.0) * (1.0 - reg)


static func evaluate_cortex(cortex: Dictionary, dataset_key: String, seed_val: int, modifiers: Dictionary = {}) -> Dictionary:
	var cfg: Dictionary = cortex.get("config", {}).duplicate(true)
	var lr_bonus: float = float(modifiers.get("learning_rate_bonus", 0.0))
	var reg_bonus: float = float(modifiers.get("regularization_bonus", 0.0))
	var eff_lr: float = maxf(0.1, float(cfg.get("learning_rate", 1.4)) + lr_bonus)
	var eff_reg: float = clampf(float(cfg.get("regularization", 0.1)) + reg_bonus, 0.0, 0.9)
	cfg["learning_rate"] = eff_lr

	var dataset: Dictionary = CortexDataset.generate_for_key(seed_val, dataset_key)
	var model_type: String = str(cfg.get("model_type", "prototype"))
	var opt_mode: String = str(cfg.get("optimizer_mode", "sgd"))
	var classifier: CortexClassifier = make_classifier(model_type, opt_mode)
	var epochs: int = int(cortex.get("epochs_trained", 0))
	var train_arr: Array[Dictionary] = dataset["train"]
	classifier.fit(train_arr, maxi(1, epochs), eff_lr, eff_reg)

	var mem: float = memorization_for(epochs, cfg, train_arr.size(), reg_bonus)
	var metrics: Dictionary = CortexMetrics.compute(dataset, classifier, mem)
	return {
		"dataset": dataset,
		"classifier": classifier,
		"memorization": mem,
		"metrics": metrics,
		"status": CortexMetrics.classify_status(epochs, metrics),
	}


static func train_cortex(cortex: Dictionary, dataset_key: String, seed_val: int, modifiers: Dictionary = {}) -> Dictionary:
	var next: Dictionary = cortex.duplicate(true)
	var cfg: Dictionary = next.get("config", {})
	var epochs_per: int = int(cfg.get("epochs_per_train", 8))

	# If early_stop() is active, lock current validation weights instead of overfitting further.
	if bool(next.get("early_stopped", false)) and int(next.get("epochs_trained", 0)) > 0:
		var kept: Dictionary = evaluate_cortex(next, dataset_key, seed_val, modifiers)
		next["metrics"] = kept["metrics"]
		next["status"] = kept["status"]
		return next

	next["epochs_trained"] = int(next.get("epochs_trained", 0)) + epochs_per
	var eval_res: Dictionary = evaluate_cortex(next, dataset_key, seed_val, modifiers)
	next["metrics"] = eval_res["metrics"]
	next["status"] = eval_res["status"]
	var val_acc: float = float(eval_res["metrics"].get("validation_accuracy", 0.0))
	next["best_validation"] = maxf(float(next.get("best_validation", 0.0)), val_acc)
	return next


static func clear_combat_modifiers(cortex: Dictionary) -> void:
	cortex.erase("impute_shield")
	cortex.erase("outlier_disruption")
	cortex.erase("leakage_guarded")
	cortex.erase("mirage_penalty")


static func reset_epochs(cortex: Dictionary) -> Dictionary:
	var next: Dictionary = cortex.duplicate(true)
	next["epochs_trained"] = 0
	next["early_stopped"] = false
	next["metrics"] = CortexState.create_initial_cortex()["metrics"]
	next["status"] = "untrained"
	clear_combat_modifiers(next)
	return next
