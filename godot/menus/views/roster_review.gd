extends "res://menus/views/widgets.gd"
## 调换前用拟定顺序投影两份出阵名册。已请到的临时助阵者只计入此战的比较。

const Lineup = preload("res://menus/domain/lineup.gd")
const Team = preload("res://menus/domain/team_analysis.gd")
const Review = preload("res://menus/views/review.gd")


func arrange(page: Review, incoming: String, outgoing: String, guests: Array[String]) -> void:
	var order := Lineup.ids(state)
	var draft: Dictionary = state.duplicate()
	draft.lineup = Lineup.proposed(state, incoming, outgoing)
	var entering: Dictionary = host.member(incoming)
	var leaving: Dictionary = host.member(outgoing)
	var both := incoming in order
	var title := "%s与%s调换次序" % [entering.name, leaving.name] if both else "%s替换%s上阵" % [entering.name, leaving.name]
	page.head("同行编队", title, host.portrait(entering))
	page.line("原序　" + _names(Lineup.fighters(state)), Ink.MUTED)
	page.line("调整　" + _names(Lineup.fighters(draft)), Ink.JADE, 20)
	var before := Lineup.with_guests(state, guests, db.CHARACTER_TEMPLATES)
	var after := Lineup.with_guests(draft, guests, db.CHARACTER_TEMPLATES)
	if not guests.is_empty():
		page.line("守门时顾沉舟同阵　·　" + _names(after), Ink.GOLD)
		var actual := Lineup.with_guest_ids(draft, guests, db.CHARACTER_TEMPLATES)
		for id in draft.lineup:
			if id not in actual:
				page.line("%s在守门一战暂候。" % host.member(id).name, Ink.GOLD)
	_compare(page, before, after)
	page.line("外援优先替换阵中末席。调整名册不改变个人站位，临战仍可布阵。", Ink.MUTED, 17)
	var command := Lineup.arrange.bind(incoming, outgoing, order)
	page.commit("调换次序" if both else "确认换人", command)


func _compare(page: Review, before: Array[Dictionary], after: Array[Dictionary]) -> void:
	var config: Dictionary = db.BATTLE_TUNING.formation
	for form in db.FORMATIONS:
		if form.get("enemyOnly", false) or form.id not in state.unlockedFormations:
			continue
		var old := Team.resonance(before, host.stats, form, config)
		var current := Team.resonance(after, host.stats, form, config)
		page.line(current if old == current else old + "　→　" + current, Ink.BLUE)
		break
	var former := Team.roles(before, db.SKILLS)
	var revised := Team.roles(after, db.SKILLS)
	var added := Team.difference(revised, former)
	var lost := Team.difference(former, revised)
	if not added.is_empty():
		page.line("新添招法　" + added, Ink.JADE)
	if not lost.is_empty():
		page.line("调整后无人携带　" + lost, Ink.GOLD)


static func _names(party: Array[Dictionary]) -> String:
	var names := PackedStringArray()
	for person in party:
		names.append(person.name)
	return "　·　".join(names)
