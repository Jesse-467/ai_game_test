extends RefCounted
## 商铺目录决定价格和库存，战备药说明与战斗共用数值。

const Outcome = preload("res://menus/domain/outcome.gd")
const Party = preload("res://menus/domain/party.gd")
const Inventory = preload("res://menus/domain/inventory.gd")
const Preparations = preload("res://story/preparations.gd")
const Benefits = preload("res://core/benefits.gd")
const Limits = preload("res://core/limits.gd")
const Stock = preload("res://dining/stock.gd")
const Outlets = preload("res://menus/domain/outlets.gd")

var _db: Dictionary
var _bag: Inventory
var _medicines: Dictionary = {}


func _init(catalog: Dictionary, bag: Inventory) -> void:
	_db = catalog
	_bag = bag
	# 军医药棚保留战备药的唯一商品定义。其他药铺只按标识引用，不另录售价。
	for item in _db.SHOPS.get("medic_shop", {}).get("items", []):
		if item.has("preparation"):
			_medicines[item.id] = item


func available(state: Dictionary, shop_id: String) -> bool:
	return Outlets.available(state, _db, shop_id)


## 陈列和实际结账用同一份时节目录，旧页上的按钮也不能购买尚未上架的药。
func stock(state: Dictionary, shop_id: String) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	if not available(state, shop_id):
		return offers
	var shop: Dictionary = _db.SHOPS.get(shop_id, {})
	var shared: Array = _db.get("SUPPLY_LISTS", {}).get(shop.get("stockList", ""), [])
	for entry in shared + shop.get("items", []):
		if entry.has("seasons") and state.currentSeason not in entry.seasons:
			continue
		if entry.type == "preparation":
			if _medicines.has(entry.id):
				offers.append(_medicines[entry.id])
		else:
			offers.append(entry)
	return offers


func product(entry: Dictionary) -> Dictionary:
	if entry.type == "consumable":
		return entry
	if entry.type == "item":
		var item: Dictionary = _db.ITEMS.get(entry.id, {}).duplicate()
		if not item.is_empty():
			item.saleFlags = entry.get("saleFlags", [])
			item.amount = entry.get("amount", 1)
		return item
	return _db.EQUIPMENT.get(entry.id, {})


## 只对当时、当地的在售目录分栏。「可购」要求物品、钱和容量同时符合结账规则。
func shelves(state: Dictionary, shop_id: String) -> Dictionary:
	var result := {"all": [], "available": [], "gear": [], "remedy": [], "other": []}
	for entry in stock(state, shop_id):
		var item := product(entry)
		if item.is_empty() or item.get("price", -1) < 0:
			continue
		result.all.append(item)
		if limit(state, item).is_empty():
			result.available.append(item)
		if item.has("slot"):
			result.gear.append(item)
		elif item.has("preparation") or item.has("effect"):
			result.remedy.append(item)
		else:
			result.other.append(item)
	return result


func description(item: Dictionary) -> String:
	if item.has("preparation"):
		return Benefits.medicine_description(item.preparation, _db.BATTLE_TUNING)
	return item.desc


func owned(state: Dictionary, item: Dictionary) -> bool:
	if item.get("type") == "item":
		return remaining(state, item) == 0
	if item.has("preparation"):
		return state.get("preparations", {}).get(item.preparation, false)
	return item.get("type", "equip") == "equip" and _bag.owns(state, item.id)


## 限售由商户交易记录判定，剧情掉落与用掉的物品不改变已购份数。
func remaining(state: Dictionary, item: Dictionary) -> int:
	var flags: Array = item.get("saleFlags", [])
	if flags.is_empty():
		return -1
	var available := flags.size()
	for flag in flags:
		if state.worldFlags.get(flag, false):
			available -= 1
	return available


func preparations(state: Dictionary) -> Array[Dictionary]:
	var ready: Array[Dictionary] = []
	for item in _medicines.values():
		if owned(state, item):
			var copy: Dictionary = item.duplicate()
			copy.desc = description(item)
			copy["count"] = doses(state, item)
			ready.append(copy)
	if state.get("preparations", {}).get("revival_powder", false):
		ready.append({
			"id": "revival_powder", "name": "九转还魂散",
			"count": 1 + Preparations.reserve_count(state, "revival_powder"),
			"desc": Benefits.medicine_description("revival_powder", _db.BATTLE_TUNING)
		})
	return ready


func doses(state: Dictionary, item: Dictionary) -> int:
	if not item.has("preparation") or not owned(state, item):
		return 0
	return 1 + Preparations.reserve_count(state, item.preparation)


## 查价与付款共用这一份拒绝原因。货郎斟酒仍在席间确认后由饮食服务独立结账。
func limit(state: Dictionary, item: Dictionary) -> String:
	if owned(state, item):
		return "此物已售罄。" if item.get("type") == "item" else "队中已持有【%s】。" % item.name
	if state.silver < item.price:
		return "银钱不足，尚差 %d 文。" % (item.price - state.silver)
	if item.has("slot") and not Inventory.has_space(state):
		return "行囊已满，这件装备先替你留着。"
	if item.get("type") == "item" and item.get("amount", 1) > Limits.QUANTITY - Stock.count(state, item.id):
		return "行囊中的【%s】已放满。" % item.name
	if item.get("expGain", 0) > Limits.QUANTITY - state.exp:
		return "修为已满，先去精进武学吧。"
	if item.has("artBonus"):
		var hero := Party.find(state, "protagonist")
		if hero.is_empty():
			return "此卷须林昭亲自研读。"
		for key in item.artBonus:
			if item.artBonus[key] > Limits.TRAINING - hero.arts.get(key, 0):
				return "此卷已读不出新意，留待他人吧。"
	return ""


func purchase(state: Dictionary, shop_id: String, id: String, actor_id := "") -> Outcome:
	for entry in stock(state, shop_id):
		if entry.id != id:
			continue
		var item := product(entry)
		if item.is_empty() or item.get("price", -1) < 0:
			return Outcome.new()
		if not actor_id.is_empty() and entry.type != "equip":
			return Outcome.new()
		if item.has("dining"):
			# 饮食由三令面板决定是否付款，不能绕过选择直接结账。
			return Outcome.new()
		var refusal := limit(state, item)
		if not refusal.is_empty():
			return Outcome.new(false, refusal)
		if item.has("preparation"):
			return _prepare(state, item)
		if entry.type == "item":
			return _buy_supply(state, item)
		if entry.type == "consumable":
			return _use(state, item)
		if entry.type == "equip":
			if not _bag.receive(state, id, actor_id):
				return Outcome.new()
			state.silver -= item.price
			var receipt := "购得【%s】，已收入行囊。" % item.name
			if not actor_id.is_empty():
				receipt = "购得【%s】，%s已穿戴。" % [item.name, Party.find(state, actor_id).name]
			return Outcome.new(true, receipt, "arrayActivate")
	return Outcome.new()


func _buy_supply(state: Dictionary, item: Dictionary) -> Outcome:
	if not Stock.grant(state, item.id, item.amount):
		return Outcome.new(false, "行囊中的【%s】已放满。" % item.name)
	for flag in item.saleFlags:
		if not state.worldFlags.get(flag, false):
			state.worldFlags[flag] = true
			break
	state.silver -= item.price
	return Outcome.new(true, "购得【%s】×%d，已收入行囊。" % [item.name, item.amount], "arrayActivate")


func _prepare(state: Dictionary, item: Dictionary) -> Outcome:
	state.silver -= item.price
	Preparations.grant(state, item.preparation)
	return Outcome.new(true, "已备好【%s】，下场开战自动服用。" % item.name, "arrayActivate")


func _use(state: Dictionary, item: Dictionary) -> Outcome:
	var hero := Party.find(state, "protagonist")
	var bonuses: Dictionary = item.get("artBonus", {})
	state.silver -= item.price
	state.exp += item.get("expGain", 0)
	for key in bonuses:
		hero.arts[key] = hero.arts.get(key, 0) + bonuses[key]
	var notice := "已用【%s】　修为 +%d" % [item.name, item.get("expGain", 0)]
	if bonuses.has("formation"):
		notice += "　%s阵法 +%d" % [hero.name, bonuses.formation]
	return Outcome.new(true, notice, "levelUp")
