class_name ShopSystem
extends RefCounted

## Working Distrik Kuningan Scrap Shop (resolves v0.10 unobtainable item-compute-cell gap).

const SHOP_STOCK: Array[Dictionary] = [
	{"item_id": "item-repair-kit", "price": 15},
	{"item_id": "item-compute-cell", "price": 12},
]


static func buy_item(player: Dictionary, item_id: String, items_by_id: Dictionary) -> Dictionary:
	var next_player: Dictionary = player.duplicate(true)
	var entry: Dictionary = {}
	for row: Dictionary in SHOP_STOCK:
		if str(row["item_id"]) == item_id:
			entry = row
			break
	if entry.is_empty() or not items_by_id.has(item_id):
		return {"ok": false, "player": next_player, "message": "Item is not sold here."}

	var price: int = int(entry["price"])
	var scrap: int = int(next_player.get("scrap", 0))
	if scrap < price:
		return {"ok": false, "player": next_player, "message": "Not enough Scrap (%d needed)." % price}

	next_player["scrap"] = scrap - price
	var inv: Dictionary = next_player.get("inventory", {})
	inv[item_id] = int(inv.get(item_id, 0)) + 1
	next_player["inventory"] = inv
	var item_name: String = str(items_by_id[item_id].get("name", item_id))
	return {"ok": true, "player": next_player, "message": "Purchased %s." % item_name}
