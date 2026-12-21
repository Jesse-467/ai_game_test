extends RefCounted
## 角色和敌人的战斗副本。战斗中的气血、异常与队列不能污染存档和只读角色模板。

const Attributes = preload("res://core/attributes.gd")
const Conditions = preload("res://battle/domain/conditions.gd")


static func _unit_base(ch: Dictionary, side: String) -> Dictionary:
	return {
		"id": ch.id, "name": ch.name, "role": ch.role, "side": side,
		"isBoss": ch.get("isBoss", false), "spriteStyle": ch.get("spriteStyle", "swordsman"),
		"artId": ch.get("artId", ch.id), "palette": ch.get("palette", {}), "shouts": ch.get("shouts", []),
		"immuneKnockback": ch.get("immuneKnockback", false),
		"immuneStun": ch.get("immuneStun", false), "phaseRule": ch.get("phase", {}),
		"chargeEvery": ch.get("chargeEvery", 0), "chargeSkill": ch.get("chargeSkill", ""),
		"chargeFirst": ch.get("chargeFirst", ch.get("chargeEvery", 0)),
		"chargePower": 1.0, "ai": ch.get("ai", {}),
		"statuses": {}, "shieldHp": 0, "evadeStanceRate": 0, "evadeCounterType": "sword",
		"poisonDmg": 0, "burnDmg": 0, "charging": false, "actedCount": 0, "usedCategories": {},
		"attackBonus": 0.0, "defenseScale": 1.0, "poisonScale": 1.0,
		"antidoteScale": 1.0, "critBonus": 0.0, "speedDelta": 0, "qiGainDelta": 0,
		"dmgTakenPct": 0.0, "extraReduction": 0.0, "extraQi": 0, "roundEndDamage": 0,
		"battleNotes": [], "chargeCount": 0, "frenzyCommitted": false
	}


static func player(ch: Dictionary, stats: Dictionary, neigong: Dictionary, caption: Dictionary = {}) -> Dictionary:
	var u := _unit_base(ch, "player")
	u.merge(stats)
	# 角色正式通名前，全场共用同一个称谓。保留真实编号、画像与成长来源。
	u.name = caption.get("name", ch.name)
	u.title = caption.get("title", ch.get("title", ""))
	u.neigongName = neigong.get(ch.neigong, {}).get("name", "无")
	u.row = ch.defaultPos.row
	u.col = ch.defaultPos.col
	u.maxHp = stats.hp
	u.qi = stats.startQi
	u.skills = ch.equippedSkills.duplicate()
	u.displaySkills = u.skills
	Conditions.initialize(u)
	return u


static func enemy(ch: Dictionary, tuning: Dictionary) -> Dictionary:
	var u := _unit_base(ch, "enemy")
	u.neigongName = ch.get("neigongName", _school(ch))
	u.row = ch.row
	u.col = ch.col
	u.attrs = ch.attrs.duplicate()
	u.weapons = ch.weapons.duplicate()
	u.arts = ch.arts.duplicate()
	u.hp = ch.hp
	u.maxHp = ch.hp
	Attributes.derive_combat(u, tuning.attributes)
	u.maxQi = ch.get("maxQi", 5)
	u.qi = ch.get("startQi", 1)
	u.qiRegen = ch.get("qiRegen", 0)
	u.regenPct = 0
	u.frontDmgReduce = 0
	u.critQi = 0
	u.skills = ch.skills.duplicate()
	u.displaySkills = u.skills.duplicate()
	if u.chargeSkill and u.chargeSkill not in u.skills:
		u.displaySkills.append(u.chargeSkill)
	var phase_skill: String = u.phaseRule.get("chargeSkill", "")
	if not phase_skill.is_empty() and phase_skill not in u.displaySkills:
		u.displaySkills.append(phase_skill)
	Conditions.initialize(u)
	return u


static func _school(ch: Dictionary) -> String:
	if ch.get("spriteStyle", "") == "beast":
		return "山野本能"
	if ch.name.contains("机关") or ch.name.contains("傀") or ch.name.contains("石卫"):
		return "机括驱动"
	if ch.name.contains("暗司") or ch.id in ["t2_judge", "t3_wangku"]:
		return "暗司秘法"
	if ch.id.begins_with("t") and ch.id.substr(1, 1) in ["2", "3", "4", "5", "6", "7"]:
		if ch.name.contains("黄巾") or ch.name.contains("渠帅"):
			return "太平秘法"
		return "门派武艺" if ch.get("isBoss", false) else "军阵武艺"
	return "太平秘法" if ch.get("isBoss", false) else "军阵武艺"
