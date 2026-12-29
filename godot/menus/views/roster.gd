extends "res://menus/views/widgets.gd"
## 点选任意在队角色，再点另一组的同伴即可互换。不占用修为，也不改变个人站位偏好。

const Lineup = preload("res://menus/domain/lineup.gd")
const FormationNotes = preload("res://menus/views/formation_notes.gd")
const RosterReview = preload("res://menus/views/roster_review.gd")
const Team = preload("res://menus/domain/team_analysis.gd")

var _comparison := RosterReview.new()
var _guests: Array[String] = []


func build(hero: Dictionary, _stats: Dictionary) -> void:
	_comparison.setup(ui)
	var order := Lineup.ids(state)
	if _has_mentor():
		_guests.append("gu_chenzhou")
	var defenders := Lineup.with_guests(state, _guests, db.CHARACTER_TEMPLATES)
	var waiting: int = state.party.size() - order.size()
	var lead := row(tools)
	text_line(lead, "出阵名册", 21, Ink.GOLD)
	var total := "%d / %d" % [order.size(), Lineup.LIMIT]
	var specialties := Team.roles(defenders, db.SKILLS)
	var news := _assistance(order, defenders) if not _guests.is_empty() else "、".join(specialties)
	text_line(lead, news, 17, Ink.GOLD, CENTER, true)
	text_line(lead, total, 18, Ink.JADE, RIGHT)
	var roster := grid(list)
	for id in order:
		_member(roster, hero, host.member(id), true, order)
	if waiting > 0:
		var heading := text_line(list, "候阵同伴　·　%d 人" % waiting, 21, Ink.GOLD)
		_jump(lead, "reserve_list", "候阵 %d 人" % waiting, heading)
		var bench := grid(list)
		for person in state.party:
			if person.id not in order:
				_member(bench, hero, person, false, order)
		foot("左册选人，右册可换人或调序。换人前可对照阵法共鸣和随身招法。")
	else:
		foot("同行者均已出阵。可调换出阵次序，临时助阵时末席优先让位。")
	var book := FormationNotes.new()
	book.setup(ui, sheet)
	var notes := book.build(defenders)
	if notes != null:
		var jump := _jump(lead, "formation_notes", "已习阵图", notes)
		jump.tooltip_text = "翻到阵图册，查阅阵眼与共鸣。回到编队可按 Home。"


func _jump(parent: Control, id: String, label: String, target: Control) -> Button:
	var jump := button(parent, id, label, _browse.bind(target))
	jump.size_flags_horizontal = Control.SIZE_SHRINK_END
	jump.custom_minimum_size.x = 112
	return jump


func _browse(notes: Control) -> void:
	if not is_instance_valid(notes) or not notes.is_visible_in_tree():
		return
	var roll: ScrollContainer = sheet.get_node("%Scroll")
	# 位置随队员和行高变化。只滚动本册，不改变编队、已选人物或战斗阵形。
	roll.scroll_vertical = roundi(notes.position.y)
	host.sound("click")


## 城门援手是开战前已在地图上选定的决定。沿用战斗组队规则，避免换人后仍显示原来的末席。
func _has_mentor() -> bool:
	var flags: Dictionary = state.worldFlags
	return state.currentMapId == "changan" and flags.get("FLAG_T7_GATE_ALERT", false) \
			and flags.get("FLAG_T7_MASTER_AID", false) and not flags.get("FLAG_CHANGAN_SAVED", false)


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
		button(area, "roster_moves", "调整招式", ui.switch_tab.bind("skills"))
		button(area, "roster_gear", "更换装备", ui.switch_tab.bind("equipment"))
		return
	button(area, "roster_" + actor.id, "查看" + actor.name, ui.select_hero.bind(actor.id))
	var selected_active: bool = selected.id in order
	if not active and not selected_active:
		return
	var incoming: Dictionary = selected if active else actor
	var outgoing: Dictionary = actor if active else selected
	var caption := "%s替换%s" % [incoming.name, outgoing.name]
	if active and selected_active:
		caption = "与%s调序" % selected.name
	var change := _comparison.arrange.bind(incoming.id, outgoing.id, _guests)
	button(area, "replace_" + actor.id, caption, ui.review_action(change), active != selected_active)
