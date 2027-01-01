class_name MlCombatSkills
extends RefCounted

## Pure deterministic registry & rules for HINEL's active Machine Learning combat arts,
## 3-hit stepped combo chain, Threshold Shift stances (Balanced / Precision / Recall / F1 Overdrive),
## and Early Stop precision parry math.

const THRESHOLD_MODES: Array[String] = ["balanced", "precision", "recall"]

const THRESHOLD_META: Dictionary = {
	"balanced": {
		"label": "BALANCED [F1]",
		"short": "F1",
		"color": Color(0.247, 0.78, 0.64),
		"damage_mult": 1.0,
		"acc_bonus": 0.0,
		"glyph": "F1",
	},
	"precision": {
		"label": "PRECISION [SNIPER]",
		"short": "PREC",
		"color": Color(0.45, 0.96, 0.88),
		"damage_mult": 1.32,
		"acc_bonus": -0.05, # rewards high Val accuracy; punishes low/overfit shots
		"glyph": "TP/PP",
	},
	"recall": {
		"label": "RECALL [SWEEP]",
		"short": "RECALL",
		"color": Color(1.0, 0.80, 0.30),
		"damage_mult": 0.90,
		"acc_bonus": 0.10, # wide sweep catches threats & reduces miss risk
		"glyph": "TP/P",
	},
}

const COMBO_STEPS: Array[Dictionary] = [
	{
		"id": "prototype_strike",
		"name": "Prototype Strike",
		"action": "strike_1",
		"damage_mult": 0.92,
		"glyph": "1-NN",
		"color": Color(1.0, 0.84, 0.34),
		"cadence_burst": 0.0,
	},
	{
		"id": "train_val_partition",
		"name": "Train/Val Partition",
		"action": "strike_2",
		"damage_mult": 1.12,
		"glyph": "70/30",
		"color": Color(0.32, 0.94, 0.82),
		"cadence_burst": 0.14,
	},
	{
		"id": "gradient_bolt",
		"name": "Gradient Bolt",
		"action": "strike_3",
		"damage_mult": 1.42,
		"glyph": "dL/dW",
		"color": Color(0.98, 0.68, 0.24),
		"cadence_burst": 0.24,
	},
]

const SKILLS: Array[Dictionary] = [
	# Page 1: Core Data & Geometry Arts (available early for immediate tactical depth)
	{
		"id": "train_val_partition",
		"name": "Train/Val Slash",
		"short": "PARTITION",
		"cost": 1,
		"cooldown": 2.4,
		"page": 0,
		"glyph": "70/30",
		"color": Color(0.28, 0.94, 0.82),
		"damage_mult": 1.15,
		"vfx": "partition_slash",
		"sfx": "skill_cast",
		"desc": "Calibration arc dividing threat waves; boosts next validation lock +12% and trims nearby telegraphs.",
		"unlock_syntax": "",
	},
	{
		"id": "feature_forge",
		"name": "Feature Forge",
		"short": "FEAT FORGE",
		"cost": 2,
		"cooldown": 4.2,
		"page": 0,
		"glyph": "PHI(X)",
		"color": Color(0.76, 0.44, 1.0),
		"damage_mult": 1.25,
		"vfx": "feature_prism",
		"sfx": "skill_cast",
		"desc": "Prismatic projection exposing hidden weakpoints (+35% damage on next strike).",
		"unlock_syntax": "",
	},
	{
		"id": "kmeans_pulse",
		"name": "K-Means Pulse",
		"short": "K-MEANS",
		"cost": 2,
		"cooldown": 4.8,
		"page": 0,
		"glyph": "k=3 Σ",
		"color": Color(0.32, 0.92, 0.86),
		"damage_mult": 1.30,
		"vfx": "kmeans_pulse",
		"sfx": "kmeans_pulse",
		"desc": "Unsupervised 3-centroid shockwave with inertia spokes; reveals clusters & staggers boss.",
		"unlock_syntax": "",
	},
	{
		"id": "early_stop_stance",
		"name": "Early Stop Parry",
		"short": "EARLY STOP",
		"cost": 1,
		"cooldown": 3.5,
		"page": 0,
		"glyph": "STOP*",
		"color": Color(0.42, 0.98, 0.84),
		"damage_mult": 0.0,
		"vfx": "early_stop_dome",
		"sfx": "parry_clang",
		"desc": "Locks validation peak and opens a wide 1.1s counter-parry window (+2 CMP on counter).",
		"unlock_syntax": "",
	},
	# Page 2: Hygiene, Trees & Ensemble Arts
	{
		"id": "impute_guard",
		"name": "Impute Guard",
		"short": "IMPUTE",
		"cost": 1,
		"cooldown": 3.2,
		"page": 1,
		"glyph": "NaN->u",
		"color": Color(0.28, 0.94, 0.82),
		"damage_mult": 0.95,
		"vfx": "partition_slash",
		"sfx": "skill_cast",
		"desc": "Sweeps NaN & outlier disruption, unveils veiled shards, and raises regularization.",
		"unlock_syntax": "syntax-impute-guard",
	},
	{
		"id": "fit_train_only",
		"name": "Fit Train Only",
		"short": "FIT TRAIN",
		"cost": 1,
		"cooldown": 3.8,
		"page": 1,
		"glyph": "FIT()",
		"color": Color(0.32, 0.96, 0.88),
		"damage_mult": 1.18,
		"vfx": "feature_prism",
		"sfx": "skill_cast",
		"desc": "Shatters Data Leakage mirages, halts Backflow shard pull, and locks clean split hygiene.",
		"unlock_syntax": "syntax-fit-train-only",
	},
	{
		"id": "gini_split",
		"name": "Gini Split Lance",
		"short": "GINI SPLIT",
		"cost": 2,
		"cooldown": 3.6,
		"page": 1,
		"glyph": "H(X)",
		"color": Color(0.42, 0.96, 0.56),
		"damage_mult": 1.48,
		"vfx": "gini_lance",
		"sfx": "combo_finisher",
		"desc": "Sharp binary-partition lance splitting high-variance guards & pruning overgrown branches.",
		"unlock_syntax": "syntax-prune-depth",
	},
	{
		"id": "ensemble_vote",
		"name": "Ensemble Vote x3",
		"short": "VOTE x3",
		"cost": 2,
		"cooldown": 5.2,
		"page": 1,
		"glyph": "RF[3]",
		"color": Color(0.38, 0.98, 0.80),
		"damage_mult": 1.65,
		"vfx": "ensemble_clones",
		"sfx": "ensemble_chord",
		"desc": "Splits HINEL-0 into 3 Random Forest shadow clones firing synchronized majority-vote beams.",
		"unlock_syntax": "syntax-ensemble-vote",
	},
	# Page 3: Optimization & Deep Endgame Arts
	{
		"id": "momentum_step",
		"name": "Momentum Step",
		"short": "MOMENTUM",
		"cost": 1,
		"cooldown": 2.8,
		"page": 2,
		"glyph": "Bv+dL",
		"color": Color(1.0, 0.82, 0.32),
		"damage_mult": 1.28,
		"vfx": "momentum_surge",
		"sfx": "dash",
		"desc": "Inertia dash-burst breaking local minimum traps and striking with velocity shock.",
		"unlock_syntax": "syntax-momentum-step",
	},
	{
		"id": "l2_anchor",
		"name": "L2 Anchor Pylon",
		"short": "L2 ANCHOR",
		"cost": 2,
		"cooldown": 6.0,
		"page": 2,
		"glyph": "L2*W^2",
		"color": Color(0.54, 0.84, 1.0),
		"damage_mult": 1.05,
		"vfx": "l2_anchor",
		"sfx": "impact_boom",
		"desc": "Plants a brass-teal weight-decay pylon stabilizing Val accuracy (+14%) & damping damage.",
		"unlock_syntax": "syntax-l2-anchor",
	},
	{
		"id": "backprop_chain",
		"name": "Backprop Chain",
		"short": "BACKPROP",
		"cost": 2,
		"cooldown": 5.5,
		"page": 2,
		"glyph": "dL/dW",
		"color": Color(1.0, 0.74, 0.24),
		"damage_mult": 1.80,
		"vfx": "backprop_chain",
		"sfx": "backprop_chain",
		"desc": "3-stage reverse chain-rule lightning (L3 -> L2 -> L1) plus Skip-Connection dash reset.",
		"unlock_syntax": "syntax-backprop-chain",
	},
	{
		"id": "generalize_grace",
		"name": "Generalize Grace",
		"short": "GRACE",
		"cost": 2,
		"cooldown": 6.0,
		"page": 2,
		"glyph": "GRACE",
		"color": Color(0.45, 0.98, 0.86),
		"damage_mult": 1.20,
		"vfx": "grace_dome",
		"sfx": "victory",
		"desc": "Restores +16 HP, purges all burnout debuffs, and answers The Great Frontal with peace.",
		"unlock_syntax": "syntax-generalize-grace",
	},
]


static func get_skill_def(skill_id: String) -> Dictionary:
	for s: Dictionary in SKILLS:
		if str(s.get("id", "")) == skill_id:
			return s
	return {}


static func is_skill_unlocked(skill_def: Dictionary, robot: Dictionary, dev_mode: bool = false) -> bool:
	if dev_mode:
		return true
	var req_syn: String = str(skill_def.get("unlock_syntax", ""))
	if req_syn.is_empty():
		return true
	var unlocked: Array = robot.get("unlocked_syntax", []) as Array
	var equipped: Array = robot.get("equipped_syntax", []) as Array
	if unlocked.has(req_syn) or equipped.has(req_syn):
		return true
	# Also allow unlocking page 2/3 arts through corresponding skill tree models
	var skills: Array = robot.get("unlocked_skills", []) as Array
	var sid: String = str(skill_def.get("id", ""))
	if sid == "gini_split" and skills.has("class-tree"):
		return true
	if sid == "ensemble_vote" and skills.has("class-rf"):
		return true
	if sid == "momentum_step" and skills.has("opt-momentum"):
		return true
	if sid == "l2_anchor" and skills.has("opt-l2"):
		return true
	if sid == "backprop_chain" and skills.has("deep-mlp"):
		return true
	return false


static func get_unlocked_skills(robot: Dictionary, dev_mode: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in SKILLS:
		if is_skill_unlocked(s, robot, dev_mode):
			out.append(s)
	return out


static func get_hotbar_page(robot: Dictionary, page_index: int, dev_mode: bool = false) -> Dictionary:
	var unlocked: Array[Dictionary] = get_unlocked_skills(robot, dev_mode)
	var total_pages: int = maxi(1, int(ceil(float(unlocked.size()) / 4.0)))
	var clamped_page: int = posmod(page_index, total_pages)
	var start_idx: int = clamped_page * 4
	var slots: Array[Dictionary] = []
	for i in 4:
		var idx: int = start_idx + i
		if idx < unlocked.size():
			slots.append(unlocked[idx])
	return {
		"page": clamped_page,
		"total_pages": total_pages,
		"slots": slots,
	}


static func next_threshold_mode(current_mode: String) -> String:
	var idx: int = THRESHOLD_MODES.find(current_mode)
	if idx < 0:
		return THRESHOLD_MODES[0]
	return THRESHOLD_MODES[(idx + 1) % THRESHOLD_MODES.size()]


static func compute_combo_multiplier(combo_step: int, threshold_mode: String, f1_overdrive: bool, lr_val: float, weakpoint_active: bool) -> float:
	var step_def: Dictionary = COMBO_STEPS[clampi(combo_step, 0, COMBO_STEPS.size() - 1)]
	var mult: float = float(step_def.get("damage_mult", 1.0))
	var tmeta: Dictionary = THRESHOLD_META.get(threshold_mode, THRESHOLD_META["balanced"]) as Dictionary
	mult *= float(tmeta.get("damage_mult", 1.0))
	if combo_step == 2:
		# Gradient Bolt thrust scales cleanly with active Learning Rate (sweet spot ~0.9 - 1.5)
		var lr_scale: float = clampf(0.88 + lr_val * 0.16, 0.90, 1.24)
		mult *= lr_scale
	if f1_overdrive:
		mult *= 1.22
	if weakpoint_active:
		mult *= 1.35
	return mult
