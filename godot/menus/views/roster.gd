extends "res://menus/views/widgets.gd"
## 点选任意在队角色，再点另一组的同伴即可互换。不占用修为，也不改变个人站位偏好。

const Lineup = preload("res://menus/domain/lineup.gd")
const FormationNotes = preload("res://menus/views/formation_notes.gd")


func build(hero: Dictionary, _stats: Dictionary) -> void:
	var order := Lineup.ids(state)
	var defenders := _gate_party()
	var waiting: int = state.party.size() - order.size()
	var lead := row(tools)
	text_line(lead, "出阵名册", 21, Ink.GOLD)
	var total := "%d / %d" % [order.size(), Lineup.LIMIT]
	if waiting > 0:
		total += "　·　候阵 %d 人" % waiting
	text_line(lead, _assistance(order, defenders), 17, Ink.GOLD, CENTER, true)
	text_line(lead, total, 18, Ink.JADE, RIGHT)
	var roster := grid(list)
	for id in order:
		_member(roster, hero, host.member(id), true, order)
	if waiting > 0:
		text_line(list, "候阵同伴　·　%d 人" % waiting, 21, Ink.GOLD)
		var bench := grid(list)
		for person in state.party:
			if person.id not in order:
				_member(bench, hero, person, false, order)
		foot("先在左册选人，再到右册换人。向下翻到候阵同伴，临时助阵只影响当场交锋。")
	else:
		foot("同行者均已出阵。队伍超过五人时，可随时在此轮换。")
	var book := FormationNotes.new()
	book.setup(ui, sheet)
	var notes := book.build(defenders if not defenders.is_empty() else Lineup.fighters(state))
	if notes != null:
		var jump := button(lead, "formation_notes", "已习阵图", _browse.bind(notes))
		jump.size_flags_horizontal = Control.SIZE_SHRINK_END
		jump.custom_minimum_size.x = 124
		jump.tooltip_text = "翻到阵图册，查阅阵眼与共鸣。回到编队可按 Home。"


func _browse(notes: Control) -> void:
	if not is_instance_valid(notes) or not notes.is_visible_in_tree():
		return
	var roll: ScrollContainer = sheet.get_node("%Scroll")
	# 位置随队员和行高变化。只滚动本册，不改变编队、已选人物或战斗阵形。
	roll.scroll_vertical = roundi(notes.position.y)
	host.sound("click")


## 城门援手是开战前已在地图上选定的决定。沿用战斗组队规则，避免换人后仍显示原来的末席。
func _gate_party() -> Array[Dictionary]:
	var flags: Dictionary = state.worldFlags
	if state.currentMapId != "changan" or not flags.get("FLAG_T7_GATE_ALERT", false) \
			or not flags.get("FLAG_T7_MASTER_AID", false) or flags.get("FLAG_CHANGAN_SAVED", false):
		return []
	return Lineup.with_guests(state, ["gu_chenzhou"], db.CHARACTER_TEMPLATES)


func _assistance(order: Array[String], defenders: Array[Dictionary]) -> String:
	if defenders.is_empty():
		return ""
	var entered := {}
	for person in defenders:
		entered[person.id] = true
	for id in order:
		if not entered.has(id):
			return "守门一战　·　顾沉舟暂替%s" % host.member(id).name
	return "守门一战　·　顾沉舟同阵"


func _member(parent: Control, selected: Dictionary, actor: Dictionary, active: bool, order: Array[String]) -> void:
	var stats: Dictionary = host.stats(actor)
	var mark := "出阵 %d" % (order.find(actor.id) + 1) if active else "候阵"
	var detail := "气血 %d　真气 %d / %d　轻功 %d" % [stats.hp, stats.startQi, stats.maxQi, stats.spd]
	var moves := PackedStringArray()
	for id in actor.equippedSkills:
		moves.append(db.SKILLS[id].name)
	var chosen: bool = actor.id == selected.id
	var leaf := card(parent, actor.name, host.portrait(actor), Ink.GOLD if active else Ink.TEXT,
			mark, actor.role, detail, "　".join(moves), chosen)
	var area := actions(leaf)
	if chosen:
		button(area, "selected_" + actor.id, "正查看此人", Callable())
	elif active == (selected.id in order):
		button(area, "roster_" + actor.id, "查看" + actor.name, ui.select_hero.bind(actor.id))
	else:
		var incoming: Dictionary = selected if active else actor
		var outgoing: Dictionary = actor if active else selected
		var caption := "%s 上阵　·　换下 %s" % [incoming.name, outgoing.name]
		var change := Lineup.replace.bind(incoming.id, outgoing.id)
		button(area, "replace_" + actor.id, caption, ui.action(change), true)
