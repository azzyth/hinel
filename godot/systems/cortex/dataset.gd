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

	# Clean sealed Test holdout (20 points) for 3-way Train / Validation / Test evaluation
	var test_arr: Array[Dictionary] = []
	for t_i in 20:
		var t_lbl: int = 0 if Rng.random_at(base_seed, 14000 + t_i * 3) < 0.5 else 1
		var t_center: float = 1.1 if t_lbl == 1 else -1.1
		var tx: float = t_center + (Rng.random_at(base_seed, 14001 + t_i * 3) - 0.5) * 2.4
		var ty: float = t_center + (Rng.random_at(base_seed, 14002 + t_i * 3) - 0.5) * 2.4
		test_arr.append({"features": Vector2(tx, ty), "label": t_lbl, "noisy": false})

	return {
		"kind": "binary",
		"pattern": "binary",
		"train": train,
		"validation": validation,
		"test": test_arr,
	}


static func pattern_for_key(key: String) -> String:
	var k: String = key.to_lower()
	if k.contains("sludge") or k.contains("leakage") or k.contains("salt-briar") or k.contains("pelabuhan"):
		return "noisy_harbor"
	if k.contains("briar") or k.contains("splinter") or k.contains("hutan") or k.contains("xor"):
		return "xor_canopy"
	if k.contains("gust") or k.contains("overshoot") or k.contains("vanishing") or k.contains("puncak") or k.contains("curved"):
		return "curved_basin"
	if k.contains("cinder") or k.contains("phantom") or k.contains("furnace") or k.contains("benteng") or k.contains("negafront") or k.contains("pusat") or k.contains("memory-echo"):
		return "skewed_forge"
	return "binary"


static func generate_for_key(seed_val: int, key: String, size: int = 80) -> Dictionary:
	var pat: String = pattern_for_key(key)
	if pat == "binary":
		return generate_binary(seed_val, key, size)

	var base_seed: int = Rng.combine_seed(seed_val, key + ":" + pat)
	var total: int = size + 20
	var all_pts: Array[Dictionary] = []
	for i: int in total:
		var r1: float = Rng.random_at(base_seed, i * 4)
		var r2: float = Rng.random_at(base_seed, i * 4 + 1)
		var r3: float = Rng.random_at(base_seed, i * 4 + 2)
		var pt: Vector2 = Vector2.ZERO
		var label: int = 0

		match pat:
			"noisy_harbor":
				# Class-imbalanced harbor crates (~32% positive) with scale skew + extreme outlier spikes in train
				label = 1 if r1 < 0.34 else 0
				var cx: float = 1.05 if label == 1 else -0.85
				var cy: float = 0.75 if label == 1 else -0.80
				pt = Vector2(cx + (r2 - 0.5) * 2.1, cy + (r3 - 0.5) * 2.2)
			"xor_canopy":
				# 4-quadrant XOR canopy splits (impossible for a single straight line; ideal for Decision Tree / Forest!)
				var q: int = i % 4
				var qx: float = 1.25 if (q == 0 or q == 3) else -1.25
				var qy: float = 1.25 if (q == 0 or q == 2) else -1.25
				label = 1 if (q == 0 or q == 1) else 0
				pt = Vector2(qx + (r2 - 0.5) * 1.45, qy + (r3 - 0.5) * 1.45)
			"curved_basin":
				# Interlocking twin crescents along a mountain ridge (rewards smooth non-linear + momentum/Adam)
				label = 0 if (i % 2 == 0) else 1
				var ang: float = r2 * PI
				if label == 0:
					pt = Vector2(cos(ang) * 1.55 - 0.45, sin(ang) * 1.45 - 0.25) + Vector2((r1 - 0.5) * 0.45, (r3 - 0.5) * 0.45)
				else:
					pt = Vector2(0.55 - cos(ang) * 1.55, 0.35 - sin(ang) * 1.45) + Vector2((r1 - 0.5) * 0.45, (r3 - 0.5) * 0.45)
			"skewed_forge":
				# Concentric forge core vs outer iron ring (non-linear radial manifold; shines with Mini MLP!)
				label = 1 if (r1 < 0.44) else 0
				var theta: float = r2 * TAU
				var rad: float = (0.35 + r3 * 0.72) if label == 1 else (1.58 + r3 * 0.75)
				pt = Vector2(cos(theta) * rad, sin(theta) * rad)

		all_pts.append({"features": pt, "label": label, "noisy": false})

	var cut: int = int(floor(float(size) * 0.7))
	var train: Array[Dictionary] = []
	for idx: int in cut:
		var s: Dictionary = (all_pts[idx] as Dictionary).duplicate(true)
		var is_noisy: bool = Rng.random_at(base_seed, 9000 + idx) < (0.16 if pat == "noisy_harbor" else 0.10)
		if is_noisy:
			s["label"] = 0 if int(s["label"]) == 1 else 1
			s["noisy"] = true
			if pat == "noisy_harbor" and idx % 7 == 0:
				s["features"] = Vector2(2.45, -2.35)
		train.append(s)

	var validation: Array[Dictionary] = []
	for idx: int in range(cut, size):
		validation.append(all_pts[idx])

	var test_arr: Array[Dictionary] = []
	for idx: int in range(size, all_pts.size()):
		test_arr.append(all_pts[idx])

	return {
		"kind": "binary",
		"pattern": pat,
		"train": train,
		"validation": validation,
		"test": test_arr,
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
