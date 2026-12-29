class_name KMeansClusterer
extends RefCounted

## Deterministic K-Means clusterer powering the Bengkel clustering lab and Shifter boss mechanics.

var centroids: Array[Vector2] = []
var assignments: PackedInt32Array = PackedInt32Array()
var inertia: float = 0.0


func fit(samples: Array[Dictionary], k: int = 3, iterations: int = 12, seed_val: int = 7) -> Dictionary:
	centroids.clear()
	assignments.clear()
	inertia = 0.0
	if samples.is_empty() or k <= 0:
		return {"centroids": centroids, "assignments": assignments, "inertia": 0.0}

	var effective_k: int = mini(k, samples.size())
	var chosen: Array[int] = []
	var cursor: int = 0
	while chosen.size() < effective_k and cursor < 256:
		var idx: int = int(floor(Rng.random_at(seed_val, cursor) * float(samples.size())))
		idx = clampi(idx, 0, samples.size() - 1)
		cursor += 1
		if not chosen.has(idx):
			chosen.append(idx)
			var pt: Vector2 = samples[idx]["features"]
			centroids.append(pt)

	assignments.resize(samples.size())
	for _iter in maxi(1, iterations):
		# Assignment step
		for i in samples.size():
			var pt: Vector2 = samples[i]["features"]
			assignments[i] = predict_cluster(pt)

		# Update step
		var sums: Array[Vector2] = []
		var counts: PackedInt32Array = PackedInt32Array()
		sums.resize(effective_k)
		counts.resize(effective_k)
		for c_idx in effective_k:
			sums[c_idx] = Vector2.ZERO
			counts[c_idx] = 0

		for i in samples.size():
			var c_id: int = assignments[i]
			var pt: Vector2 = samples[i]["features"]
			sums[c_id] += pt
			counts[c_id] += 1

		for c_idx in effective_k:
			if counts[c_idx] > 0:
				centroids[c_idx] = sums[c_idx] / float(counts[c_idx])

	inertia = 0.0
	for i in samples.size():
		var pt: Vector2 = samples[i]["features"]
		var d: float = pt.distance_to(centroids[assignments[i]])
		inertia += d * d

	return {
		"centroids": centroids.duplicate(),
		"assignments": assignments,
		"inertia": roundf(inertia * 100.0) / 100.0,
	}


func predict_cluster(point: Vector2) -> int:
	var best_idx: int = 0
	var best_dist: float = INF
	for i in centroids.size():
		var d: float = point.distance_to(centroids[i])
		if d < best_dist:
			best_dist = d
			best_idx = i
	return best_idx
