class_name CortexState
extends RefCounted

## Constructors for initial HINEL-0 Cortex, Robot, and Player dictionaries.


static func create_initial_cortex() -> Dictionary:
	return {
		"config": {
			"learning_rate": 1.4,
			"regularization": 0.1,
			"epochs_per_train": 8,
			"model_type": "prototype",
			"optimizer_mode": "sgd",
		},
		"epochs_trained": 0,
		"early_stopped": false,
		"best_validation": 0.0,
		"metrics": {
			"train_accuracy": 0.0,
			"validation_accuracy": 0.0,
			"test_accuracy": 0.0,
			"precision": 0.0,
			"recall": 0.0,
			"f1": 0.0,
			"log_loss": 0.69,
			"roc_auc": 0.5,
			"generalization_gap": 0.0,
		},
		"status": "untrained",
	}


static func create_initial_robot() -> Dictionary:
	return {
		"name": "HINEL-0",
		"frame": {
			"max_hp": 70,
			"armor": 4,
			"speed": 6,
			"power": 11,
			"max_compute": 6,
		},
		"hp": 70,
		"compute": 6,
		"cortex": create_initial_cortex(),
		"unlocked_syntax": [],
		"equipped_syntax": [],
		"unlocked_techniques": [],
		"unlocked_skills": ["core-prototype"],
	}


static func create_initial_player() -> Dictionary:
	return {
		"scrap": 20,
		"insight": 1,
		"xp": 0,
		"level": 1,
		"inventory": {
			"item-repair-kit": 1,
		},
		"flags": {},
	}
