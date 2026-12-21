extends "res://battle/view/entry_list.gd"
## 人物札记的只读正文。行高由实际字体和可用宽度决定，长条目可随整页滚动。
## 临时助阵者从人物表读取穿戴，普通队员从当前行囊读取。这里不改变出战人选。

const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Conditions = preload("res://battle/domain/conditions.gd")
const Field = preload("res://battle/domain/field.gd")
const Readout = preload("res://battle/view/skill_readout.gd")
const Rules = preload("res://battle/rules.gd")
const Tactics = preload("res://battle/domain/tactics.gd")
const Benefits = preload("res://core/benefits.gd")
const Preparations = preload("res://story/preparations.gd")
const SLOTS := {"weapon": "兵器", "armor": "护甲", "accessory": "饰品"}
const ATTRS := {"str": "臂力", "con": "体质", "agi": "身法", "nei": "内力", "int": "悟性"}
const MARTIAL := {"sword": "剑法", "blade": "刀法", "spear": "枪戟", "fist": "拳掌", "dart": "暗器"}
const ARTS := {"medical": "医术", "poison": "毒术", "mechanism": "机关", "formation": "阵法"}

enum Page { PERSON, SKILLS, ITEMS }

var _host
var _rules: Rules


func setup(host, rules: Rules) -> void:
	_host = host
	_rules = rules
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	size_flags_horizontal = SIZE_EXPAND_FILL


func fill(unit: Dictionary, page: int) -> void:
	reset()
	match page:
		Page.PERSON:
			_stats(unit)
		Page.SKILLS:
			_skills(unit)
		Page.ITEMS:
			_items(unit)



func _stats(unit: Dictionary) -> void:
	var field := _rules.field
	var dodge := Field.dodge_rate(unit)
	var combat := "外防 %s　轻功 %d　会心 %s　闪避 %s" % [String.num(unit.def * unit.defenseScale, 2),
			field.speed(unit), Benefits.percent(field.critical_rate(unit)), Benefits.percent(dodge)]
	_line("身手", combat, Ink.BLUE)
	var modifiers := PackedStringArray([
		"出招 " + _signed(field.attack_multiplier(unit) - 1.0),
		"减伤 " + Benefits.percent(field.mitigation(unit)),
		"受击 " + _signed(unit.dmgTakenPct)
	])
	if not is_equal_approx(unit.healMultiplier, 1.0):
		modifiers.append("受疗 " + Benefits.percent(unit.healMultiplier))
	_line("临阵", "　".join(modifiers), Ink.BLUE)
	_line("根骨", _group(ATTRS, unit.attrs))
	_line("武艺", _group(MARTIAL, unit.weapons))
	_line("奇艺", _group(ARTS, unit.arts))
	var formation: Dictionary = field.formations[unit.side]
	var name_text: String = formation.get("name", "散阵")
	if unit.side == "enemy" and _rules.field.enemy_suppressed:
		name_text = "封阵尚余 %d 回合" % _rules.tactics.suppression_remaining()
	elif field.broken[unit.side]:
		name_text = "阵法已破"
	elif formation.get("slots", []).any(func(slot): return Field.coord(slot) == Field.coord(unit)):
		name_text += "　·　坐镇阵眼"
	_line("功法", unit.neigongName + "　·　" + name_text, Ink.JADE)
	var conditions := PackedStringArray()
	if unit.shieldHp > 0:
		conditions.append("护盾 %d" % unit.shieldHp)
	if unit.immuneKnockback:
		conditions.append("岿然不动")
	if unit.immuneStun:
		conditions.append("免疫封招，点穴只致迟缓")
	if unit.charging:
		conditions.append("正蓄势施展【%s】" % _host.db.SKILLS[unit.chargeSkill].name)
	if unit.statuses.get("frenzy", false):
		conditions.append("狂暴")
	for key in Conditions.NAMES:
		var turns: int = unit.statuses.get(key, 0)
		if turns > 0:
			conditions.append("%s %d 轮" % [Conditions.label(unit, key), turns])
	_line("状态", "　".join(conditions) if not conditions.is_empty() else "如常", Ink.GOLD)
	if unit.reflectRate > 0:
		_line("反震", "受直接攻击时反震 %s，护盾吸收的部分也计入。" % Benefits.percent(unit.reflectRate), Ink.JADE)
	if unit.protection > 0:
		_line("护体", "直接受击减伤 %s" % Benefits.percent(unit.protection), Ink.GOLD)
	if unit.breakRate > 0:
		_line("破甲", "外防额外受穿透 %s" % Benefits.percent(unit.breakRate), Ink.RED)
	for poison_id in ["poison", "severe_poison", "ice_toad"]:
		if Conditions.active(unit, poison_id):
			var symptom := Conditions.label(unit, poison_id)
			_line("毒伤", "%s · 每次毒发损血 %d" % [symptom, Tactics.poison_damage(unit, poison_id)], Paint.PURPLE)
	for note in unit.battleNotes:
		_line("战况", Paint.clean(note), Ink.MUTED)


static func _group(labels: Dictionary, values: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in labels:
		parts.append("%s %d" % [labels[key], values.get(key, 0)])
	return "　".join(parts)


static func _signed(value: float) -> String:
	return ("+" if value > 0.0 else "") + Benefits.percent(value)


func _skills(unit: Dictionary) -> void:
	for id in unit.displaySkills:
		var data := Readout.new(_host, _rules, unit, _host.db.SKILLS[id])
		var title := "%s　·　%d 重" % [data.skill.name, data.level]
		var badge := "%s  %s  %s" % [data.shape, data.cost_text, data.grade]
		var brief := data.scaling + "　" + data.preview
		_card(data.icon, data.rarity, title, badge, brief, data.description)


func _items(unit: Dictionary) -> void:
	if unit.side != "player":
		_line("随身", "未见此人携带可辨认的物品。", Ink.MUTED)
		_line("护身", "护盾 %d" % unit.shieldHp if unit.shieldHp > 0 else "暂无护盾")
		_line("内功", unit.neigongName)
		return
	var hero: Dictionary = _host.member(unit.id)
	if hero.is_empty():
		hero = _host.db.CHARACTER_TEMPLATES.get(unit.id, {})
	var equipment: Dictionary = hero.get("equipment", {})
	var worn := 0
	for slot in SLOTS:
		var item: Dictionary = _host.db.EQUIPMENT.get(equipment.get(slot), {})
		if item.is_empty():
			continue
		worn += 1
		var description: String = item.desc
		if hero.name != unit.name:
			# 临时助阵者的随身物也不能在通名前透出姓名。
			description = description.replace(hero.name, unit.name)
		_card(_host.icon_for(item.id), Paint.TIERS.get(item.tier, Ink.TEXT),
				item.name, SLOTS[slot], item.bonusText, description)
	if worn == 0:
		_line("穿戴", "未佩戴装备。", Ink.MUTED)
	_medicines()
	for id in _host.state.get("items", {}):
		var count: int = _host.state.items[id]
		if count > 0 and _host.db.ITEMS.has(id):
			var item: Dictionary = _host.db.ITEMS[id]
			_card(_host.icon_for(id), Ink.BLUE, item.name, "全队共用 ×%d" % count,
					"随身行囊", item.desc)


func _medicines() -> void:
	var active: Dictionary = _host.state.get("preparations", {})
	var any := false
	for id in Tactics.MEDICINE_NAMES:
		if not active.get(id, false):
			continue
		any = true
		var state_text := "全队共用"
		var reserve := Preparations.reserve_count(_host.state, id)
		if id == "revival_powder":
			state_text += " · 已使用" if _rules.tactics.used_revival else " · 待用"
		elif reserve == 0:
			state_text += " · 一份"
		if reserve > 0:
			state_text += " · 另备 %d 份" % reserve
		var desc := Benefits.medicine_description(id, _rules.field.tuning)
		_card(_host.icon_for(id), Ink.JADE, Tactics.MEDICINE_NAMES[id], state_text, "战备药囊", desc)
	if not any:
		_line("战备", "全队尚未备药。", Ink.MUTED)


func _line(title: String, text: String, tint := Ink.TEXT) -> void:
	next().line(title, text, tint)


func _card(icon: Texture2D, tint: Color, title: String, badge: String, note: String, desc: String) -> void:
	next().card(icon, tint, title, badge, note, Paint.clean(desc))
