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

		_:
			return {"ok": false, "robot": robot, "message": "Unknown syntax fragment."}

	next_robot["cortex"] = cortex
	return {"ok": true, "robot": next_robot, "message": msg}
