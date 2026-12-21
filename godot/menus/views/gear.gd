extends "res://menus/views/widgets.gd"
## 可穿戴物品、计数行装与战备分别处理。藏丹只在取得后列入行记，效果由战斗层结算。

const Inventory = preload("res://menus/domain/inventory.gd")
const Benefits = preload("res://core/benefits.gd")
const Effects = preload("res://dining/effects.gd")
const Stock = preload("res://dining/stock.gd")
const Supplies = preload("res://dining/supplies.gd")
const BASE_FILTERS := {"all": "全部", "weapon": "兵器", "armor": "护甲", "accessory": "饰品", "supply": "药囊"}
enum ElixirState { RECORD, SEASON, ENCOUNTER, FINISHED }
const ELIXIR_LABELS := ["留存记录", "本季有效", "限定交锋", "此战已毕"]


func build(hero: Dictionary, _stats: Dictionary) -> void:
	var equipped := grid(tools, 3)
	for slot in Inventory.SLOTS:
		_slot(equipped, hero, slot)
	var rows: Array[Dictionary] = ui.bag.stacks(state)
	_add_supplies(rows)
	var elixirs := _history()
	_filters(rows, elixirs.size())
	if ui.bag_filter == "elixirs":
		_treasures(elixirs)
	else:
		_carried(hero, rows)
	_prepared()
	var help := "同伴共用行囊。悬停穿戴或卸下可比较属性。"
	if tray.get_child_count() > 0:
		help += "点下方战备查看药效与生效时机。"
	foot(help)


func _slot(parent: Control, hero: Dictionary, slot: String) -> void:
	var id = hero.equipment.get(slot)
	var item: Dictionary = db.EQUIPMENT.get(id, {})
	var color: Color = TIER_COLOR.get(item.get("tier", ""), Ink.MUTED)
	var picture: Texture2D = host.icon_for(id) if not item.is_empty() else null
	var leaf := card(parent, item.get("name", "未穿戴"), picture, color, Inventory.SLOTS[slot],
			"", "", item.get("bonusText", "在行囊中选择合适的装备。"))
	if item.is_empty():
		button(actions(leaf), "find_" + slot, "查看" + Inventory.SLOTS[slot], ui.filter_bag.bind(slot))
	else:
		var remove: Callable = ui.bag.remove.bind(hero.id, id)
		var btn := button(actions(leaf), "remove_" + slot, "卸下入囊", ui.action(remove))
		btn.tooltip_text = "卸下%s\n%s" % [item.name, ui.compare.wear(hero, slot, null)]


func _add_supplies(rows: Array[Dictionary]) -> void:
	for key in db.ITEMS:
		var count := Stock.count(state, key)
		if count > 0:
			rows.append({"item": db.ITEMS[key], "group": "supply", "quantity": count})


func _history() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in db.get("ELIXIRS", []):
		if state.worldFlags.get(item.flag, false):
			result.append(item)
	return result


func _filters(rows: Array[Dictionary], history: int) -> void:
	var counts := {"all": 0, "elixirs": history}
	for entry in rows:
		counts.all += entry.quantity
		counts[entry.group] = counts.get(entry.group, 0) + entry.quantity
	var filters := BASE_FILTERS.duplicate()
	if history > 0:
		filters.elixirs = "丹药录"
	var can_prepare := false
	for recipe in ui.bag.recipes(state):
		if ui.bag.recipe_limit(state, recipe).is_empty():
			can_prepare = true
			break
	var strip := row(tools)
	for id in filters:
		var caption := "%s  %d" % [filters[id], counts.get(id, 0)]
		if id == "supply" and can_prepare:
			caption += " · 可备"
		button(strip, "bag_" + id, caption, ui.filter_bag.bind(id), ui.bag_filter == id)


func _carried(hero: Dictionary, rows: Array[Dictionary]) -> void:
	var entries := grid(list)
	for entry in rows:
		if ui.bag_filter != "all" and ui.bag_filter != entry.group:
			continue
		if entry.group == "supply":
			_supply(entries, entry.item, entry.quantity)
		else:
			_equipment(entries, hero, entry)
	if ui.bag_filter in ["all", "supply"]:
		for id in ui.bag.recipes(state):
			_recipe(entries, db.ITEMS[id])
	if entries.get_child_count() == 0:
		body_text(list, "此处暂无物品。已穿戴的装备可从上方卸下，交由同行侠友使用。", 18, Ink.MUTED)


func _equipment(parent: Control, hero: Dictionary, entry: Dictionary) -> void:
	var item: Dictionary = entry.item
	var title: String = item.name + (" ×%d" % entry.quantity if entry.quantity > 1 else "")
	var leaf := card(parent, title, host.icon_for(item.id), TIER_COLOR.get(item.tier, Ink.TEXT),
			Inventory.SLOTS[item.slot], item.bonusText, "", item.desc)
	var current: Dictionary = db.EQUIPMENT.get(hero.equipment.get(item.slot), {})
	var caption: String = "给%s穿戴" % hero.name if current.is_empty() else "换下" + current.name
	var wear: Callable = ui.bag.wear.bind(hero.id, entry.index, item.id)
	var act := button(actions(leaf), "wear_%s_%d" % [item.id, entry.index], caption, ui.action(wear), true)
	act.tooltip_text = "%s穿戴%s\n%s" % [hero.name, item.name, ui.compare.wear(hero, item.slot, item.id)]


func _supply(parent: Control, item: Dictionary, count: int) -> void:
	var hint := "席间择用" if item.has("effect") else "随行食物"
	var description: String = item.desc
	if item.get("kind", "") == "drink":
		hint = "与友共饮"
	if item.id == "chenliu_wine" and state.worldFlags.get(db.SHOPS.chenliu_shop.closesOn, false):
		hint = "旧日珍藏"
		description = "己吾山中的酒席早已散了。那日没能开封的陈留烈酒，还留着颍川酒家的泥印。"
	var reminder := Supplies.last_share(state, item, ui.bag)
	var leaf := card(parent, item.name, host.icon_for(item.id), TIER_COLOR.get(item.tier, Ink.TEXT),
			"×%d" % count, hint, reminder, description)
	if item.has("dining"):
		button(actions(leaf), "eat_" + item.id, "取出一份", ui.supply_action(item.id))


func _recipe(parent: Control, item: Dictionary) -> void:
	var lock: String = ui.bag.recipe_limit(state, item.id)
	var leaf := card(parent, item.name, host.icon_for(item.id), Ink.GOLD,
			"秘方", "萧七随行时可备一份", "", "每个时节可请萧七备一次，囊中已有时不重复备药。")
	var craft: Callable = ui.bag.prepare.bind(item.id)
	button(actions(leaf), "prepare_" + item.id, lock if not lock.is_empty() else "请萧七备药",
			ui.action(craft) if lock.is_empty() else Callable(), lock.is_empty())


func _treasures(items: Array[Dictionary]) -> void:
	var records := grid(list)
	for item in items:
		var status := _elixir_status(item)
		var active := status in [ElixirState.SEASON, ElixirState.ENCOUNTER]
		card(records, item.name, host.icon_for(item.id), Ink.GOLD, ELIXIR_LABELS[status], item.source,
				item.get("scope", ""), item.desc, active)
	body_text(list, "此处只记曾得的丹药。战事已毕或时节已过，旧药便只留作行记。", 16, Ink.MUTED)


## 有些密库在胜战后依然能取物。持有记录不等于当前仍会受益，也不据此推断服用先后。
func _elixir_status(item: Dictionary) -> ElixirState:
	if item.get("season", "") != state.currentSeason or not item.has("scope"):
		return ElixirState.RECORD
	if not item.has("until"):
		return ElixirState.SEASON
	return ElixirState.FINISHED if state.worldFlags.get(item.until, false) else ElixirState.ENCOUNTER


func _prepared() -> void:
	var ready: Array[Dictionary] = ui.market.preparations(state)
	var pending := _pending_meals()
	if ready.is_empty() and pending.is_empty():
		return
	text_line(tray, "战备", 18, Ink.JADE)
	for item in ready:
		_readiness(item.id, "%s ×%d" % [item.name, item["count"]], item.desc)
	for effect in pending:
		_readiness(effect.id, effect.name, effect.desc, true)


func _readiness(id: String, title: String, explanation: String, active := false) -> void:
	var entry := button(tray, "prepared_" + id, title, host.toast.bind(explanation), active)
	# 让容器先满足各自标题和余量的实际字宽，短状态无需平占长药名所需空间。
	entry.clip_text = false
	entry.tooltip_text = explanation


## 存量与已经服用的效用分别展示。只读战斗同一份旗标和数值，最后一份用完后仍能查阅。
func _pending_meals() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var gifts: Dictionary = db.DINING.gifts
	for key in [Effects.WARM, Effects.ENERGY]:
		if not state.worldFlags.get(key, false) or not gifts.has(key):
			continue
		var effect: Dictionary = gifts[key]
		var note: String
		if key == Effects.WARM:
			note = "下次交锋，全队气血上限提高 %s。" % Benefits.percent(effect.maxHpPct)
		else:
			note = "下次交锋，全队开局真气 +%d，不超过真气上限。" % effect.startQiDelta
		entries.append({"id": key, "name": effect.name, "desc": note + "演武也会生效。"})
	var wine: Dictionary = db.DINING.dishes.t4_guihua_wine
	if state.worldFlags.get(wine.consumeFlag, false):
		entries.append({"id": wine.consumeFlag, "name": "神清气爽", "desc": wine.after + "未获修为时保留。"})
	return entries
