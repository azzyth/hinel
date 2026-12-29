class_name ConditionEval
extends RefCounted

## Evaluates recursive story/world conditions against flags and inventory dictionaries.


static func evaluate(condition: Dictionary, flags: Dictionary, inventory: Dictionary) -> bool:
	if condition.is_empty():
		return true

	var kind: String = str(condition.get("kind", ""))
	match kind:
		"flag":
			var key: String = str(condition.get("key", ""))
			if not flags.has(key):
				return false
			if condition.has("equals"):
				return flags[key] == condition["equals"]
			return bool(flags[key])

		"gte":
			var key: String = str(condition.get("key", ""))
			if not flags.has(key):
				return false
			var val: Variant = flags[key]
			if typeof(val) == TYPE_INT or typeof(val) == TYPE_FLOAT:
				return float(val) >= float(condition.get("value", 0))
			return false

		"hasItem", "has_item":
			var item_id: String = str(condition.get("itemId", condition.get("item_id", "")))
			var needed: int = int(condition.get("count", 1))
			var owned: int = int(inventory.get(item_id, 0))
			return owned >= needed

		"not":
			var sub: Dictionary = condition.get("condition", {})
			return not evaluate(sub, flags, inventory)

		"all":
			var list: Array = condition.get("conditions", [])
			for entry: Variant in list:
				if entry is Dictionary:
					if not evaluate(entry as Dictionary, flags, inventory):
						return false
				else:
					return false
			return true

		"any":
			var list: Array = condition.get("conditions", [])
			for entry: Variant in list:
				if entry is Dictionary and evaluate(entry as Dictionary, flags, inventory):
					return true
			return false

		_:
			return false
