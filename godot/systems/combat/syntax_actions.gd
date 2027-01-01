class_name SyntaxActions
extends RefCounted

## Active hidden syntax triggers available during Tactical Slow-Mo Cortex Mode & Workbench.
## Gives split_bersih(), early_stop(), and keys_of_regression() distinct, meaningful gameplay roles.


static func apply_active_syntax(
	robot: Dictionary,
	syntax_id: String,
	dataset_key: String,
	seed_val: int,
	syntax_by_id: Dictionary
) -> Dictionary:
	var next_robot: Dictionary = robot.duplicate(true)
	var compute: int = int(next_robot.get("compute", 0))
	if compute < CombatMath.SYNTAX_COMPUTE_COST:
		return {"ok": false, "robot": next_robot, "message": "Not enough Compute to execute syntax."}

	var unlocked: Array = next_robot.get("unlocked_syntax", [])
	var equipped: Array = next_robot.get("equipped_syntax", [])
	if not unlocked.has(syntax_id) and not equipped.has(syntax_id):
		return {"ok": false, "robot": next_robot, "message": "Syntax not unlocked yet."}

	next_robot["compute"] = compute - CombatMath.SYNTAX_COMPUTE_COST
	var cortex: Dictionary = next_robot.get("cortex", {})
	var cfg: Dictionary = cortex.get("config", {})
	var msg: String = ""

	match syntax_id:
		"syntax-split-bersih":
			# Boosts regularization cleanly and re-evaluates Cortex to suppress memorized noise.
			cfg["regularization"] = clampf(float(cfg.get("regularization", 0.1)) + 0.18, 0.0, 0.85)
			cortex["config"] = cfg
			cortex["early_stopped"] = false
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "split_bersih() cast: clean train/val split applied and regularization raised."

		"syntax-early-stop":
			# Locks optimal validation checkpoint and pulls epochs back out of overfitting zone.
			var epochs: int = int(cortex.get("epochs_trained", 0))
			if epochs > 16:
				cortex["epochs_trained"] = 16
			elif epochs == 0:
				cortex["epochs_trained"] = 8
			cortex["early_stopped"] = true
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "early_stop() cast: weights locked at the validation peak."

		"syntax-keys-of-regression":
			# Locks learning rate into a stable smooth regime and dampens cluster oscillation.
			cfg["learning_rate"] = clampf(float(cfg.get("learning_rate", 1.4)) - 0.35, 0.3, 2.5)
			cfg["model_type"] = "logistic"
			cortex["config"] = cfg
			cortex["early_stopped"] = false
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "keys_of_regression() cast: learning rate calmed and Logistic Regression active."

		"syntax-impute-guard":
			# Imputes missing values, clears outlier accuracy disruption, and raises regularization by +0.10.
			cortex["impute_shield"] = true
			cortex["outlier_disruption"] = false
			cfg["regularization"] = clampf(float(cfg.get("regularization", 0.1)) + 0.10, 0.0, 0.85)
			cortex["config"] = cfg
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "impute_guard() cast: brine noise imputed, outlier disruption cleared, regularization +0.10."

		"syntax-fit-train-only":
			# Guards split hygiene, clears mirage accuracy penalty, and raises regularization by +0.10.
			cortex["leakage_guarded"] = true
			cortex["mirage_penalty"] = false
			cfg["regularization"] = clampf(float(cfg.get("regularization", 0.1)) + 0.10, 0.0, 0.85)
			cortex["config"] = cfg
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "fit_train_only() cast: split hygiene sealed, mirage penalty cleared, regularization +0.10."

		"syntax-prune-depth":
			# Caps overgrown tree depth, clears branch overflow penalty, and raises regularization by +0.12.
			cortex["depth_pruned"] = true
			cortex["branch_overflow"] = false
			cfg["regularization"] = clampf(float(cfg.get("regularization", 0.1)) + 0.12, 0.0, 0.85)
			cortex["config"] = cfg
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "prune_depth() cast: overgrown IF/ELSE branches pruned, regularization +0.12."

		"syntax-ensemble-vote":
			# Aligns 3 voting crystals, cancels high-variance conflict, raises regularization & stabilizes LR.
			cortex["ensemble_active"] = true
			cortex["variance_conflict"] = false
			cfg["regularization"] = clampf(float(cfg.get("regularization", 0.1)) + 0.14, 0.0, 0.85)
			cfg["learning_rate"] = clampf(float(cfg.get("learning_rate", 1.4)) - 0.12, 0.3, 2.5)
			cortex["config"] = cfg
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "ensemble_vote(3) cast: three crystal perspectives aligned, variance conflict cleared."

		"syntax-momentum-step":
			# Engages rolling inertia, calms runaway LR, clears overshoot penalty.
			cortex["momentum_active"] = true
			cortex["overshoot_active"] = false
			cfg["learning_rate"] = clampf(float(cfg.get("learning_rate", 1.4)) - 0.22, 0.3, 2.5)
			cortex["config"] = cfg
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "momentum_step() cast: rolling inertia steadied canyon overshoot."

		"syntax-l2-anchor":
			# Smooths cliff weights with L2 penalty, dispels Local Minimum stall.
			cortex["l2_anchored"] = true
			cortex["gradient_stalled"] = false
			cfg["regularization"] = clampf(float(cfg.get("regularization", 0.1)) + 0.18, 0.0, 0.85)
			cortex["config"] = cfg
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "l2_anchor() cast: L2 weight decay smoothed steep cliffs, stall cleared."

		"syntax-subgroup-audit":
			# Audits Precision/Recall per subgroup, clears skewed spotlight bias penalty.
			cortex["bias_audited"] = true
			cortex["bias_penalty_active"] = false
			cfg["regularization"] = clampf(float(cfg.get("regularization", 0.1)) + 0.12, 0.0, 0.85)
			cortex["config"] = cfg
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "subgroup_audit() cast: hidden subgroup errors exposed and bias cleared."

		"syntax-backprop-chain":
			# Propagates error gradients cleanly backward to Layer 1, shattering vanishing shield.
			cortex["backprop_active"] = true
			cortex["vanishing_shield"] = false
			cfg["regularization"] = clampf(float(cfg.get("regularization", 0.1)) + 0.16, 0.0, 0.85)
			cfg["learning_rate"] = clampf(float(cfg.get("learning_rate", 1.4)) - 0.10, 0.3, 2.5)
			cortex["config"] = cfg
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			msg = "backprop_chain() cast: reverse chain rule reached Layer 1 cleanly."

		"syntax-generalize-grace":
			# Finale acceptance fragment: clears every active penalty, raises reg safely, settles LR.
			cortex["early_stopped"] = true
			cortex["outlier_disruption"] = false
			cortex["mirage_penalty"] = false
			cortex["branch_overflow"] = false
			cortex["variance_conflict"] = false
			cortex["overshoot_active"] = false
			cortex["gradient_stalled"] = false
			cortex["bias_penalty_active"] = false
			cortex["vanishing_shield"] = false
			cfg["regularization"] = clampf(float(cfg.get("regularization", 0.1)) + 0.20, 0.0, 0.85)
			cfg["learning_rate"] = clampf(float(cfg.get("learning_rate", 1.4)) - 0.15, 0.3, 2.5)
			cortex["config"] = cfg
			var mods: Dictionary = CortexTrainer.collect_syntax_modifiers(equipped, syntax_by_id)
			var eval_res: Dictionary = CortexTrainer.evaluate_cortex(cortex, dataset_key, seed_val, mods)
			cortex["metrics"] = eval_res["metrics"]
			cortex["status"] = eval_res["status"]
			var fdict: Dictionary = next_robot.get("frame", {})
			next_robot["hp"] = mini(int(fdict.get("max_hp", 70)), int(next_robot.get("hp", 70)) + 16)
			msg = "generalize_grace() cast: noise released, HP +16, mind steadied."

		_:
			return {"ok": false, "robot": robot, "message": "Unknown syntax fragment."}

	next_robot["cortex"] = cortex
	return {"ok": true, "robot": next_robot, "message": msg}
