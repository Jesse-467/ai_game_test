extends "res://menus/views/widgets.gd"
## 仅列已经拥有的修习与物件。选择一种来历，左值扣除该项，右值为当前常态面板。

const Review = preload("res://menus/views/review.gd")
const Inventory = preload("res://menus/domain/inventory.gd")


func present(page: Review, actor_id: String) -> void:
	var hero: Dictionary = host.member(actor_id)
	page.head("武学行囊　·　根基", hero.name + "　" + hero.title, host.portrait(hero))
	page.read_only()
	page.option("本身与现有", "五维、造诣与临敌本领", host.portrait(hero), _base.bind(hero))
	var manual: Dictionary = db.NEIGONG[hero.neigong]
	page.option("主修心法", manual.name, host.icon_for(manual.id), _manual.bind(hero, manual))
	var bond: Dictionary = hero.get("bond", {})
	if not bond.is_empty():
		page.option("同道羁绊", bond.name, null, _bond.bind(hero, bond))
	var gear := PackedStringArray()
	for slot in Inventory.SLOTS:
		var id = hero.equipment.get(slot)
		if id:
			gear.append(id)
	if not gear.is_empty():
		page.option("随身行装", "穿戴 %d 件" % gear.size(), host.icon_for(gear[0]), _gear.bind(hero, gear))
	if not hero.meridians.is_empty():
		page.option("已通经脉", "贯通 %d 穴" % hero.meridians.size(), null, _points.bind(hero))
	if not hero.get("milestones", []).is_empty():
		page.option("江湖历练", "传功与游历", null, _journey.bind(hero))


func _base(page: Review, hero: Dictionary) -> void:
	page.line("本身根基　→　现有本领", Ink.GOLD, 21)
	page.line("本身保留天赋与实战所得。右侧计入心法、羁绊、行装、经脉与历练。", Ink.MUTED, 17)
	if hero.get("immuneKnockback", false):
		page.line("岿然不动　·　通常不会被震退", Ink.JADE)
	page.forecast(ui, hero, ui.compare.contribution(hero), false)
	page.line("只列变化的数值。阵法、饮食和临场增益另计。", Ink.BLUE, 17)


func _manual(page: Review, hero: Dictionary, manual: Dictionary) -> void:
	page.line(manual.name, Ink.GOLD, 21)
	page.line(manual.desc)
	_impact(page, hero, "neigong")


func _bond(page: Review, hero: Dictionary, bond: Dictionary) -> void:
	page.line("%s　·　羁绊 %d" % [bond.name, hero.affinity], Ink.GOLD, 21)
	page.line(bond.desc)
	var missing := int(bond.threshold) - int(hero.affinity)
	if missing > 0:
		page.line("再增 %d 点羁绊即可生效。" % missing, Ink.MUTED)
	else:
		_impact(page, hero, "bond")


func _gear(page: Review, hero: Dictionary, gear: PackedStringArray) -> void:
	for id in gear:
		var item: Dictionary = db.EQUIPMENT[id]
		page.line("【%s】%s" % [item.name, item.bonusText])
	_impact(page, hero, "equipment")


func _points(page: Review, hero: Dictionary) -> void:
	for branch in db.MERIDIAN_TREE:
		for node in branch.nodes:
			if node.id in hero.meridians:
				page.line("【%s】%s" % [node.name, node.bonusText])
	_impact(page, hero, "meridians")


func _journey(page: Review, hero: Dictionary) -> void:
	for id in hero.milestones:
		if db.TRAINING_MILESTONES.has(id):
			page.line(db.TRAINING_MILESTONES[id].name, Ink.GOLD, 21)
	_impact(page, hero, "milestones")


func _impact(page: Review, hero: Dictionary, key: String) -> void:
	page.line("不计此项　→　现有本领", Ink.BLUE)
	page.forecast(ui, hero, ui.compare.contribution(hero, key))
