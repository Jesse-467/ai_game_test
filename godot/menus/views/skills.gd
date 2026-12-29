extends "res://menus/views/widgets.gd"
## 招位与战斗快捷键同序。翻到招式时由容器滚动，不根据行高猜测像素位置。

const Training = preload("res://menus/domain/training.gd")
const Lore = preload("res://menus/views/lore.gd")
const Benefits = preload("res://core/benefits.gd")
const SkillReview = preload("res://menus/views/skill_review.gd")
const FILTERS := {
	"all": "全部", "ready": "携带", "offense": "攻敌", "support": "援护",
	"gain": "回气", "private": "独门", "study": "可精进"
}

var _cards := {}
var _choices := SkillReview.new()


func build(hero: Dictionary, stats: Dictionary) -> void:
	_choices.setup(ui)
	var parts: Dictionary = ui.training.sections(state, hero)
	var ids: Array = parts[ui.skill_filter]
	var guide := row(tools)
	text_line(guide, "携带 %d / %d" % [hero.equippedSkills.size(), Training.MAX_EQUIPPED], 18, Ink.GOLD)
	var filters := row(tools, 8)
	for key in FILTERS:
		var label := "%s %d" % [FILTERS[key], parts[key].size()]
		button(filters, "skills_" + key, label, ui.filter_skills.bind(key), key == ui.skill_filter)
	var group := grid(list)
	for id in ids:
		_cards[id] = _move(group, hero, stats, db.SKILLS[id])
	if ids.is_empty():
		var note := "此人暂时没有这类武学，可翻到「全部」或换位同伴看看。"
		if ui.skill_filter == "study":
			note = "尚无修为足够且未满重的招式。可翻到「全部」查看所需修为。"
		body_text(list, note, 18, Ink.MUTED)
	for i in Training.MAX_EQUIPPED:
		if i >= hero.equippedSkills.size():
			button(guide, "empty_" + str(i), "%d　空位" % (i + 1), Callable())
			continue
		var id: String = hero.equippedSkills[i]
		if id not in parts.ready:
			continue
		var name: String = db.SKILLS[id].name
		var locate: Callable = ui.browse_skill.bind(id, _cards[id]) if _cards.has(id) else ui.reveal_carried.bind(id)
		var quick := button(guide, "ready_" + id, "%d　%s" % [i + 1, name], locate)
		quick.tooltip_text = "按 %d 或点此翻阅%s。按 ↓ 移至该招的操作处。" % [i + 1, name]


func set_gamepad(enabled: bool) -> void:
	if ui.training.has_recovery(host.member(ui.hero_id)):
		var hint := "选招位后按 ↓ 查看" if enabled else "点招位或按 1–4 翻阅，按 ↓ 移至该招"
		foot(hint + "。调序会改变交锋招位，招满可直接换入。精进前可查收益。")
	else:
		foot("所带招式都不能回气。交锋时可主动调息，耗一次行动，恢复 2 点真气。", Ink.GOLD)


func _move(parent: Control, hero: Dictionary, stats: Dictionary, skill: Dictionary) -> PanelContainer:
	var id: String = skill.id
	var level: int = ui.training.level(state, id)
	var slot: int = hero.equippedSkills.find(id)
	var ready := slot >= 0
	var status := "招式 %d" % (slot + 1) if ready else "未携带"
	if Training.personal(state, id):
		status = "独门　" + status
	var name := "%s　%d 重" % [skill.name, level]
	var price := SkillReview.qi_cost(skill)
	var detail := "%s　·　%s　·　%s" % [price, skill.shapeLabel, skill.scalingTag]
	var current := Lore.text(host.preview(skill, stats, level))
	var effect := current
	var reminder := _growth_note(skill, stats, level)
	if not reminder.is_empty():
		effect += "\n" + reminder
	if skill.cost > stats.maxQi:
		effect += "\n当前真气上限不足，暂时无法施展。"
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
	var full: bool = hero.equippedSkills.size() >= Training.MAX_EQUIPPED
	var arrange: Callable = ui.review_action(_choices.arrange.bind(hero.id, skill.id))
	if not ready and full:
		button(parent, "equip_" + skill.id, "换入招位", arrange)
	else:
		var command: Callable = ui.training.equip_skill.bind(hero.id, skill.id, not ready)
		var equip := button(parent, "equip_" + skill.id, "卸下" if ready else "携带上阵", ui.action(command))
		if ready and hero.equippedSkills.size() > 1:
			button(parent, "order_" + skill.id, "调序", arrange)
		elif ready:
			equip.tooltip_text = "至少保留一门外功。"
	var cost: int = ui.training.next_price(state, skill.id)
	if cost <= 0:
		text_line(parent, "五重已成", 18, Ink.GOLD, CENTER, true)
		return
	var balance: int = state.exp - cost
	var deepen := _choices.deepen.bind(hero.id, skill.id, level, reminder)
	var label := "精进　·　%d 修为" % cost if balance >= 0 else "精进　·　差 %d" % -balance
	var up := button(parent, "upgrade_" + skill.id, label, ui.review_action(deepen), balance >= 0)
	up.size_flags_stretch_ratio = 1.8
	var note := "精进后余 %d 修为" % balance if balance >= 0 else "还差 %d 修为" % -balance
	var after := Lore.text(host.preview(skill, stats, level + 1))
	var preview := before if before == after else before + "\n" + after
	if not reminder.is_empty():
		preview += "\n" + reminder
	up.tooltip_text = preview + "\n" + note
