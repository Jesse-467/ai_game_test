extends "res://menus/views/folio.gd"
## 商铺仅陈列 Market.stock 返回的当季货品，价格、持有和重复购买在付款时再次核对。

const Inventory = preload("res://menus/domain/inventory.gd")
const Stock = preload("res://dining/stock.gd")
const Review = preload("res://menus/views/review.gd")
const GearReview = preload("res://menus/views/gear_review.gd")
const GREETINGS := {
	"inn_shop": "客官，旅途风紧，添件衣裳再动身。想悟剑，也可尝尝咱燕赵的烧刀子。",
	"jisheng_shop": "一份止血散，够同行的人用一场。已有的就留在身边，用过了再来。",
	"camp_shop": "北军精铠能护周全。少侠若通阵法，不妨再读读卢将军的兵法注疏。",
	"medic_shop": "一份药够全队用一场，三样可以一起备。若在布阵时撤回，药仍留在囊中。",
	"shadow_shop": "一手交钱，一手交货。用与不用，少侠自己拿主意。",
	"chenliu_shop": "酒是陈留来的。少侠若遇着投缘的朋友，何妨与他共饮一坛？",
	"yingchuan_shop": "往己吾去的人，清早就来添置行装。少侠也看看，路上总有用得着的。",
	"luoyang_shop": "如今铺子关门早，缺什么趁天亮备齐。牌上写着价，一文也不多收。",
	"changan_shop": "过关中一路风尘，旧甲要补，随身药囊也该添一添。"
}
const APOTHECARIES := ["medic_shop", "jisheng_shop"]
const SHELVES := {"all": "全店", "available": "可购", "gear": "装备", "remedy": "药物", "other": "杂货"}

var _fitting := GearReview.new()
var _bag_button: Button
var _bag_label := ""
var _has_equipment := false


func build() -> void:
	_fitting.setup(ui)
	var shop: Dictionary = db.SHOPS[ui.shop_id]
	frame(shop.title, "市", Regions.display_name(db.MAPS[state.currentMapId], state), true)
	_vendor(shop)
	var groups: Dictionary = ui.market.shelves(state, ui.shop_id)
	_has_equipment = not groups.gear.is_empty()
	var flat: bool = groups.all.size() <= 3
	if not flat or ui.shop_filter != "all":
		_filters(groups)
	var offers: Array = groups[ui.shop_filter]
	var shelf := grid(list, 1 if flat else 2)
	for product in offers:
		_product(shelf, product)
	if offers.is_empty():
		body_text(list, "这一栏眼下没有合适的货品。翻回「全店」可看标价、余量和已备物品。", 18, Ink.MUTED)
	if ui.shop_id in APOTHECARIES and groups.all.size() == 1:
		_receipt()
	if ui.shop_id == "shadow_shop":
		_carried()
	if ui.shop_id == "chenliu_shop":
		_wine()
	seal_page()


func set_gamepad(enabled: bool) -> void:
	super.set_gamepad(enabled)
	_bag_button.text = _bag_label + ("　X" if enabled else "　C")
	var hint := "按 X 整理行囊，按 B 回铺。" if enabled else "按 C 整理行囊，按 Esc 回到店中。"
	var tip := "买前可让同伴试穿，旧物自动回囊。" if _has_equipment else "点选货品可先看花费，确认后才付款。"
	foot(tip + hint)


func _filters(groups: Dictionary) -> void:
	var strip := row(tools)
	for key in SHELVES:
		if groups[key].is_empty() and key not in ["all", "available", ui.shop_filter]:
			continue
		var caption := "%s　%d" % [SHELVES[key], groups[key].size()]
		button(strip, "stock_" + key, caption, ui.filter_shop.bind(key), key == ui.shop_filter)


func _vendor(vendor: Dictionary) -> void:
	var info: Dictionary = db.MAPS[state.currentMapId]
	var npc: Dictionary = {}
	for entry in info.npcs:
		if entry.id == vendor.npc:
			npc = entry
			break
	var art := Ink.art(landscape(), true)
	art.custom_minimum_size.y = 112
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.modulate = Color("b2c2c7ad")
	side.add_child(art)
	if not npc.is_empty():
		var face := Ink.art(host.portrait(npc))
		face.custom_minimum_size = Vector2(126, 126)
		side.add_child(face)
	var seller := Ink.title(npc.get("name", "掌柜"), 29, Ink.GOLD, CENTER)
	side.add_child(seller)
	body_text(side, GREETINGS.get(ui.shop_id, "客官，请慢慢挑。"), 18)
	_bag_label = "整理行囊"
	var detail := "行囊中可穿戴　%d 件" % state.inventory.size()
	if ui.shop_id in APOTHECARIES:
		var ready: int = ui.market.preparations(state).size()
		detail = "已备药品　%d 种" % ready
		if ready > 0:
			_bag_label = "查看备药"
	elif ui.shop_id == "shadow_shop":
		_bag_label = "查看药囊"
		detail = "席间择用，每次一份"
	text_line(side, detail, 17, Ink.JADE, CENTER)
	_bag_button = button(side, "shop_bag", _bag_label, ui.view_bag)


func _product(parent: Control, item: Dictionary) -> void:
	var held: bool = ui.market.owned(state, item)
	var equipment := item.has("slot")
	var tint: Color = TIER_COLOR.get(item.get("tier", ""), Ink.JADE)
	var tag: String = Inventory.SLOTS[item.slot] if equipment else _category(item)
	var extra := "" if item.get("amount", 1) == 1 else " ×%d" % item.amount
	var leaf := card(parent, item.name + extra, host.icon_for(item.id), tint, tag,
			_terms(item), "", ui.market.description(item), held)
	var area := actions(leaf)
	var affordable: bool = state.silver >= item.price
	text_line(area, "%d 文" % item.price, 19, Ink.GOLD if affordable or held else Ink.RED)
	var action: Callable = ui.review_action(_order.bind(ui.shop_id, item))
	if item.has("dining"):
		action = ui.order_action(item.dining)
	if equipment and not held:
		var trial: Callable = ui.review_action(_fitting.fitting.bind(item, -1, ui.shop_id))
		button(area, "trial_" + item.id, "试穿", trial)
	var caption := _purchase_label(item, held)
	var buy := button(area, "buy_" + item.id, caption, Callable() if held else action, not held and affordable)
	if equipment and not held:
		buy.tooltip_text = "只收入行囊。若想买下后直接换装，先点试穿。"
	elif item.has("preparation"):
		buy.tooltip_text = "开战自动服用，布阵时撤回保留。"


func _category(item: Dictionary) -> String:
	if item.has("preparation"):
		return "战备"
	if item.has("dining") or item.get("kind") == "drink":
		return "酒食"
	return "奇艺" if item.has("effect") else "研读"


func _terms(item: Dictionary) -> String:
	if item.has("slot"):
		return item.bonusText
	if item.has("preparation"):
		var count: int = ui.market.doses(state, item)
		if count == 0:
			return "开战时全队生效  ·  每种限备一份"
		return "已备一份" if count == 1 else "已备一份  ·  备用 %d 份" % (count - 1)
	if item.get("type") == "item":
		var limit: int = ui.market.remaining(state, item)
		var held := "行囊已有 %d 份" % Stock.count(state, item.id)
		return held if limit < 0 else held + "　·　店中余 %d 份" % limit
	return "斟酒后，确认饮下才付款" if item.has("dining") else "购入即读，可重复购置"


func _purchase_label(item: Dictionary, held: bool) -> String:
	if held:
		if item.has("preparation"):
			return "已备好"
		if item.has("slot"):
			var who: String = ui.bag.wearer(state, item.id)
			return "已在行囊中" if who.is_empty() else who + "已穿戴"
		return "售罄"
	if item.has("dining"):
		return "请斟一盏"
	if state.silver < item.price:
		return "还差 %d 文" % (item.price - state.silver)
	if item.has("preparation"):
		return "购入备战"
	if item.get("type") == "item":
		return "购入两坛" if item.get("amount", 1) == 2 else "购入一份"
	return "购入行囊" if item.has("slot") else "购入并研读"


func _order(page: Review, vendor: String, item: Dictionary) -> void:
	var extra := "" if item.get("amount", 1) == 1 else " ×%d" % item.amount
	page.head(db.SHOPS[vendor].title, item.name + extra, host.icon_for(item.id))
	page.expense(state.silver, item.price, "文")
	page.line(_terms(item), Ink.JADE, 20)
	page.line(ui.market.description(item))
	var refusal: String = ui.market.limit(state, item)
	if not refusal.is_empty():
		page.line(refusal, Ink.RED)
		page.commit("暂不可购", Callable())
		return
	if item.has("slot"):
		page.line("买来先收入行囊。若想直接换装，返回后选「试穿」。", Ink.BLUE)
	elif item.has("preparation"):
		page.line("不同药物可以同场生效。燕赵演武也会用去战备，布阵时撤回可保留。", Ink.BLUE)
	elif item.get("type") == "item":
		var count := Stock.count(state, item.id)
		page.line("随身数量　%d  →  %d" % [count, count + item.get("amount", 1)], Ink.BLUE)
	elif item.has("expGain"):
		page.line("全队修为　%d  →  %d" % [state.exp, state.exp + item.expGain], Ink.BLUE)
	page.commit(_purchase_label(item, false), ui.market.purchase.bind(vendor, item.id))


func _receipt() -> void:
	text_line(list, "随行药簿", 22, Ink.GOLD)
	var party := grid(list, mini(3, maxi(1, state.party.size())))
	for hero in state.party:
		var info := "气血上限　%d" % host.stats(hero).hp
		card(party, hero.name, host.portrait(hero), Ink.TEXT, "", info, "", "")
	body_text(list, "全队共用一份药，开战时自动生效。另有备用时，交锋结束后会自动补齐。", 17, Ink.MUTED)


func _carried() -> void:
	text_line(list, "随身药囊", 22, Ink.GOLD)
	var entries := grid(list)
	for item in db.ITEMS.values():
		if not item.has("effect"):
			continue
		var count := Stock.count(state, item.id)
		if count == 0 and item.id not in ["poison_sleep_powder", "poison_weak_qi"]:
			continue
		card(entries, item.name, host.icon_for(item.id), TIER_COLOR[item.tier], "余 %d 份" % count,
				"", "", item.desc)


func _wine() -> void:
	var count := Stock.count(state, "chenliu_wine")
	var text := "随身还带着 %d 坛。" % count if count > 0 else "一份有两坛，可携出酒肆。"
	body_text(list, text + " 与朋友共饮时再开封。", 18, Ink.JADE)
