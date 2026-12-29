extends "res://menus/views/widgets.gd"
## 可穿戴物品、计数行装与战备分别处理。藏丹只在取得后列入行记，效果由战斗层结算。

const Inventory = preload("res://menus/domain/inventory.gd")
const Benefits = preload("res://core/benefits.gd")
const Effects = preload("res://dining/effects.gd")
const Stock = preload("res://dining/stock.gd")
const Supplies = preload("res://dining/supplies.gd")
const GearReview = preload("res://menus/views/gear_review.gd")
const Review = preload("res://menus/views/review.gd")
const WORN_SLOT = preload("res://menus/scenes/WornSlot.tscn")
const BASE_FILTERS := {"all": "全部", "weapon": "兵器", "armor": "护甲", "accessory": "饰品", "supply": "药囊"}
enum ElixirState { RECORD, SEASON, ENCOUNTER, FINISHED }
const ELIXIR_LABELS := ["留存记录", "本季有效", "限定交锋", "此战已毕"]

var _fitting := GearReview.new()


func build(hero: Dictionary, _stats: Dictionary) -> void:
	_fitting.setup(ui)
	var equipped := grid(tools, 3)
	for slot in Inventory.SLOTS:
		_slot(equipped, hero, slot)
	var rows: Array[Dictionary] = ui.bag.stacks(state)
	_add_supplies(rows)
	var elixirs := _history()
	var companions: Array[Dictionary] = ui.bag.carried_by_others(state, hero.id)
	_filters(rows, elixirs.size(), companions.size())
	if ui.bag_filter == "elixirs":
		_treasures(elixirs)
	elif ui.bag_filter == "companions":
		_shared(hero, companions)
	else:
		_carried(hero, rows)
	_prepared()
	var help := "试穿时可改选同伴，确认后才换装。"
	if ui.bag_filter == "companions":
		help = "此处列出同伴身上的装备。互换前可对照双方得失。"
	if tray.get_child_count() > 0:
		help += "点下方战备查看药效与生效时机。"
	foot(help)


func _slot(parent: Control, hero: Dictionary, slot: String) -> void:
	var id = hero.equipment.get(slot)
	var item: Dictionary = db.EQUIPMENT.get(id, {})
	var color: Color = TIER_COLOR.get(item.get("tier", ""), Ink.MUTED)
	var picture: Texture2D = host.icon_for(id) if not item.is_empty() else null
	var leaf: PanelContainer = WORN_SLOT.instantiate()
	leaf.add_theme_stylebox_override("panel", Ink.box(Color("1c3d475c"), Color(color, 0.38), 1, 12))
	parent.add_child(leaf)
	image(leaf, "Icon", picture)
	write(leaf, "Part", Inventory.SLOTS[slot], Ink.MUTED)
	write(leaf, "Gear", item.get("name", "未穿戴"), color)
	var area := actions(leaf)
	var browse := button(area, "find_" + slot, "挑选" + Inventory.SLOTS[slot], ui.filter_bag.bind(slot))
	if not item.is_empty():
		browse.tooltip_text = "%s\n%s" % [item.name, item.bonusText]
		var remove: Callable = ui.review_action(_fitting.remove.bind(hero.id, item))
		var btn := button(area, "remove_" + slot, "卸下入囊", remove)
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


func _filters(rows: Array[Dictionary], history: int, companions: int) -> void:
	var counts := {"all": 0, "elixirs": history, "companions": companions}
	for entry in rows:
		counts.all += entry.quantity
		counts[entry.group] = counts.get(entry.group, 0) + entry.quantity
	var filters := BASE_FILTERS.duplicate()
	if state.party.size() > 1 or ui.bag_filter == "companions":
		filters.companions = "同伴"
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
			caption = "药囊 · 可备"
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
		var note := "此处暂无物品。若要借用同伴身上的装备，可翻到「同伴」一栏。"
		if ui.bag_filter == "supply":
			note = "药囊暂无余物。已备好的战备药另列于卷底。"
		body_text(list, note, 18, Ink.MUTED)


func _equipment(parent: Control, hero: Dictionary, entry: Dictionary) -> void:
	var item: Dictionary = entry.item
	var title: String = item.name + (" ×%d" % entry.quantity if entry.quantity > 1 else "")
	var leaf := card(parent, title, host.icon_for(item.id), TIER_COLOR.get(item.tier, Ink.TEXT),
			Inventory.SLOTS[item.slot], item.bonusText, "", item.desc)
	var current: Dictionary = db.EQUIPMENT.get(hero.equipment.get(item.slot), {})
	var caption: String = "给%s穿戴" % hero.name if current.is_empty() else "换下" + current.name
	var area := actions(leaf)
	var trial: Callable = ui.review_action(_fitting.fitting.bind(item, entry.index))
	button(area, "try_" + item.id, "试穿", trial)
	var same: bool = hero.equipment.get(item.slot) == item.id
	var wear: Callable = ui.bag.wear.bind(hero.id, entry.index, item.id)
	var act := button(area, "wear_%s_%d" % [item.id, entry.index], "已穿同款" if same else caption,
			Callable() if same else ui.action(wear), not same)
	act.size_flags_stretch_ratio = 1.7
	act.tooltip_text = "%s穿戴%s\n%s" % [hero.name, item.name, ui.compare.wear(hero, item.slot, item.id)]


func _shared(hero: Dictionary, entries: Array[Dictionary]) -> void:
	if entries.is_empty():
		body_text(list, "其他同伴眼下没有穿戴装备。", 18, Ink.MUTED)
		return
	var group := grid(list)
	for entry in entries:
		var item: Dictionary = entry.item
		var owner: Dictionary = host.member(entry.owner)
		var old = hero.equipment.get(item.slot)
		var same: bool = old == item.id
		var who := "%s　·　%s" % [owner.name, Inventory.SLOTS[item.slot]]
		var leaf := card(group, item.name, host.icon_for(item.id), TIER_COLOR.get(item.tier, Ink.TEXT),
				who, item.bonusText, "", item.desc)
		var label := "与%s互换" % owner.name if old else "交给%s" % hero.name
		var exchange: Callable = ui.review_action(_fitting.exchange.bind(hero.id, owner.id, item))
		button(actions(leaf), "trade_%s_%s" % [owner.id, item.slot], "已穿同款" if same else label,
				Callable() if same else exchange, not same)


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
	var current: Array[Dictionary] = []
	var previous: Array[Dictionary] = []
	for item in items:
		if _elixir_status(item) in [ElixirState.SEASON, ElixirState.ENCOUNTER]:
			current.append(item)
		else:
			previous.append(item)
	_elixir_rows(current, true)
	_elixir_rows(previous, false)
	body_text(list, "此处只记曾得的丹药。战事已毕或时节已过，旧药便只留作行记。", 16, Ink.MUTED)


func _elixir_rows(items: Array[Dictionary], active: bool) -> void:
	if items.is_empty():
		return
	text_line(list, "药力未尽" if active else "往日所得", 20, Ink.JADE if active else Ink.MUTED)
	var records := grid(list)
	for item in items:
		var tag: String = ELIXIR_LABELS[_elixir_status(item)]
		card(records, item.name, host.icon_for(item.id), Ink.GOLD, tag, item.source,
				item.get("scope", ""), item.desc, active)


## 有些密库在胜战后依然能取物。持有记录不等于当前仍会受益，也不据此推断服用先后。
func _elixir_status(item: Dictionary) -> ElixirState:
	if item.get("season", "") != state.currentSeason or not item.has("scope"):
		return ElixirState.RECORD
	if not item.has("until"):
		return ElixirState.SEASON
	return ElixirState.FINISHED if state.worldFlags.get(item.until, false) else ElixirState.ENCOUNTER


func _prepared() -> void:
	var entries: Array[Dictionary] = ui.market.preparations(state)
	entries.append_array(_pending_meals())
	if entries.is_empty():
		return
	text_line(tray, "战备", 18, Ink.JADE)
	for item in entries:
		var meal: bool = not item.has("count")
		var title: String = item.name if meal else "%s ×%d" % [item.name, item["count"]]
		var inspect: Callable = ui.review_action(_readiness.bind(entries, item.id))
		var entry := button(tray, "prepared_" + item.id, title, inspect, meal)
		entry.clip_text = false
		entry.tooltip_text = item.desc


func _readiness(page: Review, entries: Array[Dictionary], selected: String) -> void:
	page.head("装备行囊　·　全队共用", "战备与饮食", null)
	page.read_only()
	for item in entries:
		var note := "饮食余效"
		var art: Texture2D
		if item.has("count"):
			art = host.icon_for(item.id)
			note = "已备一份"
			if item["count"] > 1:
				note += "　另备 %d 份" % (item["count"] - 1)
		page.option(item.name, note, art, _effect.bind(item), 0, item.id == selected)


func _effect(page: Review, item: Dictionary) -> void:
	page.line(item.name, Ink.GOLD, 22)
	page.line(item.desc, Ink.TEXT, 19)
	if item.has("count"):
		var reserve := int(item["count"]) - 1
		if reserve > 0:
			page.line("本场备一份，用后还有 %d 份会依次补上。" % reserve, Ink.JADE)
		if item.id == "revival_powder":
			page.line("一次交锋至多救回一人。若无人倒下，这一份仍会留下。", Ink.BLUE)
		else:
			page.line("所备药物可一同生效。燕赵演武也会用药，布阵时撤回可保留。", Ink.BLUE)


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
