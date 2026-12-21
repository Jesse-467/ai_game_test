extends RefCounted
## 玩家主动查看药囊之后，才核对已知配方、当前据点和已领取过的物品。
## 查阅只读现有交易资格与库存，不能预扣物品、创建商店或解锁未入队的同伴。
const Inventory = preload("res://menus/domain/inventory.gd")
const Market = preload("res://menus/domain/market.gd")
const Stock = preload("res://dining/stock.gd")

var _db: Dictionary
var _bag: Inventory


func _init(catalog: Dictionary) -> void:
	_db = catalog
	_bag = Inventory.new(catalog)


static func last_share(state: Dictionary, item: Dictionary, bag: Inventory) -> String:
	if Stock.count(state, item.id) != 1:
		return ""
	if item.id in bag.recipes(state):
		if bag.recipe_remaining(state, item.id):
			return "仅余一份。用尽后可请萧七备药。"
		return "仅余一份。萧七本时节已备过药。"
	if item.has("limitedNote"):
		return "仅余一份。" + item.limitedNote
	return ""


func last_notice(state: Dictionary, item: Dictionary) -> String:
	return last_share(state, item, _bag)


func missing(state: Dictionary, dish: Dictionary) -> String:
	var allowed: Array = dish.get("accepts", [])
	var spent := false
	for id in _bag.recipes(state):
		if not allowed.is_empty() and id not in allowed:
			continue
		if _bag.recipe_limit(state, id).is_empty():
			return "萧七可以备下【%s】。暂离后按 C，在「装备行囊」里翻到「药囊」。" % _db.ITEMS[id].name
		spent = true
	var vendor := _local_supply(state, allowed)
	if not vendor.is_empty():
		return vendor
	if spent:
		return "萧七本时节已备过药，囊中暂无相宜之物。可收起药囊，另作准备。"
	for id in allowed:
		var item: Dictionary = _db.ITEMS[id]
		if item.has("limitedNote") and state.worldFlags.get(item.get("knownFlag", ""), false):
			return "囊中暂无相宜之物。【%s】%s" % [item.name, item.limitedNote]
	return "随身药囊里没有合适的药。可暂且收手，另作准备。"


func _local_supply(state: Dictionary, allowed: Array) -> String:
	var market := Market.new(_db, _bag)
	var found: Array = state.get("exploration", {}).get(state.currentMapId, {}).get("actors", [])
	for key in _db.SHOPS:
		var shop: Dictionary = _db.SHOPS[key]
		if not shop.has("stockList") or not market.available(state, key):
			continue
		for entry in market.stock(state, key):
			if entry.type != "item" or (not allowed.is_empty() and entry.id not in allowed):
				continue
			var item := market.product(entry)
			if not item.has("effect") or market.owned(state, item):
				continue
			var where: String = shop.title if shop.npc in found else "本地铺面"
			return "囊中暂无相宜之物。%s有【%s】，每份 %d 文。" % [where, item.name, item.price]
	return ""
