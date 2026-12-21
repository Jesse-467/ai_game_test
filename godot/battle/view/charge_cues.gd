extends RefCounted
## T0_S06 的战场对白。只读当前战斗副本和习得列表，不能代替玩家选择招式或改变行动顺序。

const Rules = preload("res://battle/rules.gd")
const ACUPOINT := "acupoint_strike"


static func xuanfu_warning(rules: Rules, known: Array, cost: int) -> Dictionary:
	if rules.encounter.id != "t0_boss" or rules.active.id != "e_boss_xuanfu":
		return {}
	var sister: Dictionary = {}
	var helper: Dictionary = {}
	for unit in rules.units.player:
		if unit.hp <= 0:
			continue
		if unit.id == "su_qingyi":
			sister = unit
		elif _can_interrupt(unit, cost):
			helper = unit
	if sister.is_empty():
		return {}
	var line := "师弟，五雷将落，快护住阵眼！"
	if _can_interrupt(sister, cost):
		line = "师弟，趁他蓄势，我的寒霜点穴指能破咒！"
	elif not helper.is_empty():
		var address := "师弟" if helper.id == "protagonist" else "史师兄"
		line = "%s，趁他蓄势，快用寒霜点穴指封穴！" % address
	elif ACUPOINT in sister.skills:
		if sister.statuses.get("stun", 0) > 0:
			line = "我穴道受制，使不得点穴指，护住阵眼！"
		else:
			line = "点穴能破五雷咒，可我真气不济！"
	elif ACUPOINT in known:
		line = "寒霜点穴指能断法，眼下先护住阵眼！"
	return {"unit": sister, "text": line}


static func _can_interrupt(unit: Dictionary, cost: int) -> bool:
	return ACUPOINT in unit.skills and unit.qi >= cost and unit.statuses.get("stun", 0) <= 0
