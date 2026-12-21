extends "res://menus/views/widgets.gd"
## 招位与战斗快捷键同序。翻到招式时由容器滚动，不根据行高猜测像素位置。

const Training = preload("res://menus/domain/training.gd")
const Lore = preload("res://menus/views/lore.gd")
const Benefits = preload("res://core/benefits.gd")

var _cards := {}


func build(hero: Dictionary, stats: Dictionary) -> void:
	var ids: Array[String] = ui.training.repertoire(state, hero.id)
	var guide := row(tools)
	text_line(guide, "携带 %d / %d" % [hero.equippedSkills.size(), Training.MAX_EQUIPPED], 18, Ink.GOLD)
	var group := grid(list)
	for id in ids:
		_cards[id] = _move(group, hero, stats, db.SKILLS[id])
	for i in Training.MAX_EQUIPPED:
		if i >= hero.equippedSkills.size():
			button(guide, "empty_" + str(i), "%d　空位" % (i + 1), Callable())
			continue
		var id: String = hero.equippedSkills[i]
		if not _cards.has(id):
			continue
		var name: String = db.SKILLS[id].name
		var quick := button(guide, "ready_" + id, "%d　%s" % [i + 1, name], ui.browse_skill.bind(id, _cards[id]))
		quick.tooltip_text = "按 %d 或点此翻阅%s。按 ↓ 移至该招的操作处。" % [i + 1, name]
	if ui.training.has_recovery(hero):
		foot("点招位或按 1–4 翻阅，按 ↓ 移至该招。传授的招式共享重数，独门绝技只列在本人册中。")
	else:
		foot("按 1–4 翻阅武学。所带招式都耗气，交锋时可按 R 调息，耗一次行动，恢复 2 点真气。", Ink.GOLD)


func _move(parent: Control, hero: Dictionary, stats: Dictionary, skill: Dictionary) -> PanelContainer:
	var id: String = skill.id
	var level: int = ui.training.level(state, id)
	var slot: int = hero.equippedSkills.find(id)
	var ready := slot >= 0
	var status := "招式 %d" % (slot + 1) if ready else "未携带"
	if Training.personal(state, id):
		status = "独门　" + status
	var name := "%s　%d 重" % [skill.name, level]
	var price := "回气 +%d" % skill.qiGain if skill.cost == 0 else "耗气 %d" % skill.cost
	var detail := "%s　·　%s　·　%s" % [price, skill.shapeLabel, skill.scalingTag]
	var current := Lore.text(host.preview(skill, stats, level))
	var effect := current
	var reminder := _growth_note(skill, stats, level)
	if not reminder.is_empty():
		effect += "\n" + reminder
	var leaf := card(parent, name, host.icon_for(id), TIER_COLOR.get(skill.tier, Ink.TEXT),
			status, Lore.text(detail), effect, Lore.text(skill.desc), ready)
	_actions(actions(leaf), hero, skill, ready, level, stats, current, reminder)
	return leaf


## 允许所有我方武学照表精进。固定效用及个人当前已经触及的上限，须在扣除修为前可读。
func _growth_note(skill: Dictionary, stats: Dictionary, level: int) -> String:
	var mode: String = skill.scaling.mode
	if mode in ["ally_buff", "tactical_dispel"]:
		return "功效与持续回合不随重数改变。"
	if mode in ["dual_shield", "mech_shield"] and skill.powerRange.max() == 0:
		return "护盾取决于施招者的本领，精进不增加此招功效。"
	if level >= db.SKILL_MAX_LEVEL:
		return ""
	var rules: Dictionary = db.BATTLE_TUNING
	if mode == "reflect_stance":
		var rate := Benefits.reflection(skill.reflect, stats, level, rules)
		if is_equal_approx(rate, Benefits.reflection(skill.reflect, stats, level + 1, rules)):
			return "依此人体质，精进一重不再增加反震。"
	if mode in ["evade_stance", "spear_counter"]:
		var rate := Benefits.stance_rate(skill, stats, level, rules)
		if is_equal_approx(rate, Benefits.stance_rate(skill, stats, level + 1, rules)):
			return "依此人当前造诣，精进一重不改变反击率。"
	if mode == "dispel_strike":
		var rate := Benefits.dispel_chance(skill.dispel, stats, level, rules)
		if is_equal_approx(rate, Benefits.dispel_chance(skill.dispel, stats, level + 1, rules)):
			return "精进一重仍可增威，当前破法几率不变。"
	return ""


func _actions(parent: Control, hero: Dictionary, skill: Dictionary, ready: bool, level: int,
		stats: Dictionary, before: String, reminder: String) -> void:
	var command: Callable = ui.training.equip_skill.bind(hero.id, skill.id, not ready)
	var equip := button(parent, "equip_" + skill.id, "卸下招式" if ready else "携带上阵", ui.action(command))
	if not ready and hero.equippedSkills.size() >= Training.MAX_EQUIPPED:
		equip.tooltip_text = "四招已齐，请先卸下一门。"
	elif ready and hero.equippedSkills.size() == 1:
		equip.tooltip_text = "至少保留一门外功。"
	var cost: int = ui.training.next_price(state, skill.id)
	if cost <= 0:
		text_line(parent, "五重已成", 18, Ink.GOLD, CENTER, true)
		return
	var deepen: Callable = ui.training.deepen.bind(hero.id, skill.id, level)
	var label := "精进至 %d 重　·　%d 修为" % [level + 1, cost]
	var up := button(parent, "upgrade_" + skill.id, label, ui.action(deepen), state.exp >= cost)
	up.size_flags_stretch_ratio = 1.55
	var balance: int = state.exp - cost
	var note := "精进后余 %d 修为" % balance if balance >= 0 else "还差 %d 修为" % -balance
	var after := Lore.text(host.preview(skill, stats, level + 1))
	var preview := before if before == after else before + "\n" + after
	if not reminder.is_empty():
		preview += "\n" + reminder
	up.tooltip_text = preview + "\n" + note
