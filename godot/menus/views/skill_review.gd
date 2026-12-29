extends "res://menus/views/widgets.gd"
## 惠及哪些人、是否失去回气手段，都在落笔前展示。招位试排只操作独立副本。

const Review = preload("res://menus/views/review.gd")
const Training = preload("res://menus/domain/training.gd")
const Lore = preload("res://menus/views/lore.gd")


func deepen(page: Review, actor_id: String, id: String, level: int, reminder: String) -> void:
	var hero: Dictionary = host.member(actor_id)
	var stats: Dictionary = host.stats(hero)
	var skill: Dictionary = db.SKILLS[id]
	var private_move := Training.personal(state, id)
	var scope: String = hero.name + "独门" if private_move else "同门共享重数"
	page.head("精进外功　·　" + scope, skill.name, host.icon_for(id))
	var cost: int = ui.training.next_price(state, id)
	page.expense(state.exp, cost, "修为")
	page.line(hero.name + "　·　" + Lore.text(skill.desc), Ink.TEXT)
	var now := Lore.text(host.preview(skill, stats, level))
	var after := Lore.text(host.preview(skill, stats, level + 1))
	page.line("现有　" + now, Ink.MUTED)
	page.line("精进　" + after, Ink.JADE, 20)
	page.line(reminder, Ink.GOLD)
	if not private_move:
		var names := PackedStringArray()
		for person in state.party:
			if id in person.equippedSkills:
				names.append(person.name)
		if names.is_empty():
			page.line("眼下无人携带此招，习成后仍须亲自装入招位。", Ink.MUTED)
		else:
			page.line("正在携带　" + "、".join(names), Ink.BLUE)
	elif id not in hero.equippedSkills:
		page.line("此招尚未携带。精进后不改变招位。", Ink.MUTED)
	page.commit("精进至 %d 重" % (level + 1), ui.training.deepen.bind(actor_id, id, level))


func arrange(page: Review, actor_id: String, id: String) -> void:
	var hero: Dictionary = host.member(actor_id)
	var skill: Dictionary = db.SKILLS[id]
	var slots: Array = hero.equippedSkills.duplicate()
	var verb := "调换顺序" if id in slots else "换入招位"
	page.head("%s　·　%s" % [hero.name, verb], skill.name, host.icon_for(id))
	for slot in slots.size():
		if id == slots[slot]:
			continue
		var old: Dictionary = db.SKILLS[slots[slot]]
		var note := "%s　·　%s" % [qi_cost(old), Lore.text(old.shapeLabel)]
		page.option(old.name, note, host.icon_for(old.id), _positions.bind(actor_id, id, slots, slot), slot + 1)


func _positions(page: Review, actor_id: String, id: String, slots: Array, slot: int) -> void:
	var next := Training.arranged(slots, id, slot)
	if next.is_empty():
		return
	var old: Dictionary = db.SKILLS[slots[slot]]
	var incoming: Dictionary = db.SKILLS[id]
	var note := "换下【%s】　·　%s" % [old.name, qi_cost(old)]
	var action := "换入第 %d 招位" % (slot + 1)
	if id in slots:
		note = "【%s】移至第 %d 招位" % [old.name, slots.find(id) + 1]
		action = "对调两招"
	page.line(note, Ink.GOLD, 20)
	page.line("【%s】%s　·　%s" % [incoming.name, qi_cost(incoming), Lore.text(incoming.shapeLabel)], Ink.JADE)
	page.line(Lore.text(incoming.desc), Ink.MUTED)
	var order := PackedStringArray()
	for i in next.size():
		order.append("%d　%s" % [i + 1, db.SKILLS[next[i]].name])
	page.line("换招后\n" + "　　".join(order), Ink.TEXT)
	if not ui.training.recovers_qi(next):
		page.line("换招后没有回气招式。调息需单独行动一次，回复 2 气。", Ink.GOLD)
	page.commit(action, ui.training.arrange.bind(actor_id, id, slot, slots))


static func qi_cost(skill: Dictionary) -> String:
	if skill.cost > 0:
		return "耗气 %d" % skill.cost
	return "回气 +%d" % skill.qiGain if skill.qiGain > 0 else "不耗气"
