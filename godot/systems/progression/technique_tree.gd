class_name TechniqueTree
extends RefCounted

## Insight-powered technique & syntax research tree (makes player.insight spendable
## and makes tech-kalibrasi & syntax-early-stop genuinely reachable!).

const RESEARCH_NODES: Array[Dictionary] = [
	{
		"id": "research-kalibrasi",
		"kind": "technique",
		"target_id": "tech-kalibrasi",
		"cost_insight": 1,
		"label": "Calibration Drive (+2 Power)",
		"description": "Tightens HINEL-0's brass pistons so every clean hit deals extra damage.",
	},
	{
		"id": "research-early-stop",
		"kind": "syntax",
		"target_id": "syntax-early-stop",
		"cost_insight": 2,
		"label": "early_stop() Active Syntax",
		"description": "Freezes weights at peak validation accuracy before noise spoils them.",
	},
	{
		"id": "research-cross-val",
		"kind": "technique",
		"target_id": "tech-cross-val",
		"cost_insight": 3,
		"label": "K-Fold Sanity Check (+5% Validation)",
		"description": "Tests predictions across folds to lift accuracy on unseen enemy variants.",
	},
]


static func can_purchase(node_id: String, player: Dictionary, robot: Dictionary) -> Dictionary:
	var node: Dictionary = {}
	for n: Dictionary in RESEARCH_NODES:
		if str(n["id"]) == node_id:
			node = n
			break
	if node.is_empty():
		return {"ok": false, "reason": "Unknown research node."}

	var target_id: String = str(node["target_id"])
	var kind: String = str(node["kind"])
	if kind == "technique" and (robot.get("unlocked_techniques", []) as Array).has(target_id):
		return {"ok": false, "reason": "Already researched."}
	if kind == "syntax" and (robot.get("unlocked_syntax", []) as Array).has(target_id):
		return {"ok": false, "reason": "Already researched."}

	var cost: int = int(node["cost_insight"])
	if int(player.get("insight", 0)) < cost:
		return {"ok": false, "reason": "Need %d Insight." % cost}

	return {"ok": true, "node": node}


static func purchase(node_id: String, player: Dictionary, robot: Dictionary) -> Dictionary:
	var check: Dictionary = can_purchase(node_id, player, robot)
	if not bool(check.get("ok", false)):
		return {"ok": false, "player": player, "robot": robot, "message": str(check.get("reason", "Cannot purchase."))}

	var node: Dictionary = check["node"]
	var next_player: Dictionary = player.duplicate(true)
	var next_robot: Dictionary = robot.duplicate(true)
	next_player["insight"] = int(next_player.get("insight", 0)) - int(node["cost_insight"])

	var target_id: String = str(node["target_id"])
	if str(node["kind"]) == "technique":
		var techs: Array = next_robot.get("unlocked_techniques", [])
		techs.append(target_id)
		next_robot["unlocked_techniques"] = techs
	else:
		var u_syn: Array = next_robot.get("unlocked_syntax", [])
		var e_syn: Array = next_robot.get("equipped_syntax", [])
		u_syn.append(target_id)
		if not e_syn.has(target_id):
			e_syn.append(target_id)
		next_robot["unlocked_syntax"] = u_syn
		next_robot["equipped_syntax"] = e_syn

	return {
		"ok": true,
		"player": next_player,
		"robot": next_robot,
		"message": "Researched %s!" % str(node["label"]),
	}
