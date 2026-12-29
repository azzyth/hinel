class_name CortexDataset
extends RefCounted

## Generates deterministic 2D ML datasets for HINEL-0's Cortex & bosses.
## Supervised datasets inject 14% label noise strictly into train split so memorization hurts validation.

const TRAIN_NOISE: float = 0.14


static func generate_binary(seed_val: int, key: String, size: int = 80) -> Dictionary:
	var base_seed: int = Rng.combine_seed(seed_val, key)
	var samples: Array[Dictionary] = []
	var cursor: int = 0

	for _i in size:
		var label: int = 0 if Rng.random_at(base_seed, cursor) < 0.5 else 1
		cursor += 1

		var center: float = 1.1 if label == 1 else -1.1
		var x: float = center + (Rng.random_at(base_seed, cursor) - 0.5) * 2.4
		cursor += 1
		var y: float = center + (Rng.random_at(base_seed, cursor) - 0.5) * 2.4
		cursor += 1

		samples.append({
			"features": Vector2(x, y),
			"label": label,
			"noisy": false,
		})

	var cut: int = int(floor(float(size) * 0.7))
	var train: Array[Dictionary] = []
	for idx in cut:
		var s: Dictionary = samples[idx]
		var is_noisy: bool = Rng.random_at(base_seed, 9000 + idx) < TRAIN_NOISE
		if is_noisy:
			var orig_label: int = int(s["label"])
			train.append({
				"features": s["features"],
				"label": 0 if orig_label == 1 else 1,
				"noisy": true,
			})
		else:
			train.append(s)

	var validation: Array[Dictionary] = []
	for idx in range(cut, samples.size()):
		validation.append(samples[idx])

	return {
		"kind": "binary",
		"train": train,
		"validation": validation,
	}


static func generate_clusters(seed_val: int, key: String, size: int = 90, k: int = 3) -> Dictionary:
	var base_seed: int = Rng.combine_seed(seed_val, key + ":clusters")
	var centers: Array[Vector2] = [
		Vector2(-1.45, -1.10),
		Vector2(1.45, -0.85),
		Vector2(0.05, 1.45),
	]
	var samples: Array[Dictionary] = []
	var cursor: int = 0

	for i in size:
		var cluster_id: int = i % maxi(1, mini(k, centers.size()))
		var c: Vector2 = centers[cluster_id]
		var x: float = c.x + (Rng.random_at(base_seed, cursor) - 0.5) * 1.45
		cursor += 1
		var y: float = c.y + (Rng.random_at(base_seed, cursor) - 0.5) * 1.45
		cursor += 1
		samples.append({
			"features": Vector2(x, y),
			"cluster": cluster_id,
		})

	return {
		"kind": "clusters",
		"k": k,
		"true_centers": centers.slice(0, mini(k, centers.size())),
		"samples": samples,
	}
