extends RefCounted
## 计数物品与唯一穿戴装备分开保管，交易和剧情掉落都使用此入口。
## 上界与存档的物品份数一致。限购次数与随行战备均有独立的业务规则。
const Limits = preload("res://core/limits.gd")


static func count(state: Dictionary, id: String) -> int:
	return int(state.get("items", {}).get(id, 0))


static func grant(state: Dictionary, id: String, amount: int = 1) -> bool:
	var held := count(state, id)
	if amount < 1 or amount > Limits.QUANTITY - held:
		return false
	var items: Dictionary = state.get("items", {})
	items[id] = held + amount
	state.items = items
	return true


static func spend(state: Dictionary, id: String, amount: int = 1) -> bool:
	var available := count(state, id)
	if amount <= 0 or available < amount:
		return false
	if available == amount:
		state.items.erase(id)
	else:
		state.items[id] = available - amount
	return true
