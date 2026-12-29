extends "res://menus/views/widgets.gd"
## 铺中试穿与行囊试穿共用读数。选择同伴不会改人物、装备或余额，付款仍由 Market 核对。

const Inventory = preload("res://menus/domain/inventory.gd")
const Review = preload("res://menus/views/review.gd")


func fitting(page: Review, item: Dictionary, index: int, vendor := "") -> void:
	var from_shop := not vendor.is_empty()
	var origin := "铺中试穿" if from_shop else "行囊试穿"
	page.head(origin + "　·　" + Inventory.SLOTS[item.slot], item.name, host.icon_for(item.id))
	if from_shop:
		page.expense(state.silver, item.price, "文")
	var selected: Dictionary = host.member(ui.hero_id)
	if not selected.is_empty():
		_candidate(page, selected, item, index, vendor)
	for hero in state.party:
		if hero.id != ui.hero_id:
			_candidate(page, hero, item, index, vendor)


func _candidate(page: Review, hero: Dictionary, item: Dictionary, index: int, vendor: String) -> void:
	var old := _current_name(hero, item.slot)
	var describe := _trial.bind(hero.id, item, index, vendor)
	page.option(hero.name, old, host.portrait(hero), describe)


func _trial(page: Review, actor_id: String, item: Dictionary, index: int, vendor: String) -> void:
	var hero: Dictionary = host.member(actor_id)
	var old = hero.equipment.get(item.slot)
	page.line("%s　·　%s  →  %s" % [hero.name, _current_name(hero, item.slot), item.name], Ink.GOLD, 20)
	page.line(item.bonusText, Ink.JADE)
	if old == item.id:
		page.line("已穿戴同款，可另选同伴试穿。", Ink.MUTED)
		page.commit("已穿戴同款", Callable())
		return
	if old:
		page.line("换下的%s将收入行囊。" % db.EQUIPMENT[old].name, Ink.MUTED, 16)
	page.forecast(ui, hero, ui.compare.wear_changes(hero, item.slot, item.id))
	if vendor.is_empty():
		page.commit("给%s穿戴" % hero.name, ui.bag.wear.bind(actor_id, index, item.id))
	elif ui.market.limit(state, item).is_empty():
		page.commit("买下并给%s穿戴" % hero.name, ui.market.purchase.bind(vendor, item.id, actor_id))
	else:
		page.commit("暂不可购", Callable())


func exchange(page: Review, actor_id: String, owner_id: String, item: Dictionary) -> void:
	var hero: Dictionary = host.member(actor_id)
	var owner: Dictionary = host.member(owner_id)
	var old = hero.equipment.get(item.slot)
	var category: String = Inventory.SLOTS[item.slot]
	var title := "%s与%s互换%s" % [hero.name, owner.name, category] if old else "%s将%s交给%s" % [owner.name, category, hero.name]
	page.head("同伴换装　·　" + category, title, host.icon_for(item.id))
	if old == null:
		page.line("换装后，%s将不再穿戴%s。" % [owner.name, category], Ink.GOLD)
	page.line("%s　·　%s  →  %s" % [hero.name, _current_name(hero, item.slot), item.name], Ink.JADE, 20)
	page.forecast(ui, hero, ui.compare.wear_changes(hero, item.slot, item.id), false)
	page.line("%s　·　%s  →  %s" % [owner.name, item.name, _current_name(hero, item.slot)], Ink.BLUE, 20)
	page.forecast(ui, owner, ui.compare.wear_changes(owner, item.slot, old), false)
	var command: Callable = ui.bag.exchange.bind(actor_id, owner_id, item.id, old)
	page.commit("两人互换" if old else "交给" + hero.name, command)


func remove(page: Review, actor_id: String, item: Dictionary) -> void:
	var hero: Dictionary = host.member(actor_id)
	page.head(hero.name + "　·　卸下入囊", item.name, host.icon_for(item.id))
	page.line(item.bonusText, Ink.GOLD)
	page.line("卸下后空出%s一栏，同行者可从行囊中穿戴此物。" % Inventory.SLOTS[item.slot], Ink.MUTED)
	page.forecast(ui, hero, ui.compare.wear_changes(hero, item.slot, null))
	if Inventory.has_space(state):
		page.commit("卸下入囊", ui.bag.remove.bind(actor_id, item.id))
	else:
		page.commit("行囊已满", Callable())


func _current_name(hero: Dictionary, slot: String) -> String:
	return db.EQUIPMENT.get(hero.equipment.get(slot), {}).get("name", "未穿戴")
