extends RefCounted
## 实战中的暂态属性。基础面板、战前分支、主动招式分别保存，覆盖或清除时统一重算。
## 生命、真气、实际护盾属于已发生的结算，不会随属性刷新被还原。

const Attributes = preload("res://core/attributes.gd")
const Benefits = preload("res://core/benefits.gd")
const POSITIVE := ["reflect", "shield", "evade", "attr_buff"]
const TIMED := ["poison", "burn", "break", "shield", "evade", "reflect", "attr_buff",
	"slow", "severe_poison", "ice_toad", "poison_guard"]
const TOXINS := ["severe_poison", "ice_toad"]
const CLEANSES := {
	"common": ["poison", "break", "stun", "burn"],
	"poison_armor": ["poison", "severe_poison", "ice_toad", "break"],
	"all": ["poison", "severe_poison", "ice_toad", "break", "stun", "burn", "slow"]
}
const NAMES := {
	"stun": "点穴封招", "poison": "中毒", "burn": "灼烧", "break": "破甲",
	"evade": "闪避反击", "shield": "护体减伤", "anti_poison": "抗毒护体",
	"exposed": "阵脚大乱", "drowsy_poison": "迷神散气", "reckless": "轻敌失措",
	"sleepy": "昏沉", "qi_loss": "散气", "reflect": "反震", "attr_buff": "振奋",
	"slow": "迟缓", "severe_poison": "剧毒", "ice_toad": "冰毒", "poison_guard": "百草护身"
}


static func initialize(u: Dictionary) -> void:
	u.foundation = {
		"attrs": u.attrs, "arts": u.arts, "def": u.def, "spd": u.spd,
		"critRate": u.critRate, "dodgeRate": u.dodgeRate, "anchor": u.immuneKnockback
	}
	u.fieldStats = {}
	u.payload = {}
	u.protection = 0.0
	u.breakRate = 0.0
	u.reflectRate = 0.0
	u.refundOnReflect = 0
	u.healMultiplier = 1.0
	u.wardMultiplier = 1.0


static func active(u: Dictionary, key: String) -> bool:
	return u.statuses.get(key, 0) > 0


static func poisoned(u: Dictionary) -> bool:
	return active(u, "poison") or active(u, "severe_poison") or active(u, "ice_toad")


static func label(u: Dictionary, key: String) -> String:
	return u.payload.get(key, {}).get("label", NAMES.get(key, "气机变化"))


static func assign(u: Dictionary, key: String, turns: int, data: Dictionary) -> void:
	# 同一槽只保留最新的一份。即便重复施放也不能把数值累加到基础人物上。
	u.statuses[key] = turns
	if key == "slow":
		# 轻功只在轮初重排。刚被减速却尚未出手的人，应保留效果到下一次排队。
		var slow := data.duplicate()
		slow.queued = false
		u.payload[key] = slow
	elif key in POSITIVE:
		var boon := data.duplicate()
		boon.dispellable = data.get("dispellable", true)
		u.payload[key] = boon
	else:
		u.payload[key] = data


static func start_round(u: Dictionary, additions: Dictionary, anchor_lost: bool, tuning: Dictionary) -> void:
	if active(u, "slow"):
		u.payload.slow.queued = true
	u.fieldStats = {
		"stats": additions, "anchorLost": anchor_lost, "attack": u.attackBonus,
		"crit": u.critBonus, "reduction": u.extraReduction,
		"speed": u.speedDelta, "defense": u.defenseScale
	}
	rebuild(u, tuning)


static func rebuild(u: Dictionary, tuning: Dictionary) -> void:
	var field: Dictionary = u.fieldStats
	if field.is_empty():
		return
	var effect: Dictionary = u.payload.get("attr_buff", {})
	var stats: Dictionary = effect.get("stats", {})
	var combined: Dictionary = field.stats.duplicate()
	for key in stats:
		if key in Attributes.BASE or key in Attributes.ARTS:
			combined[key] = combined.get(key, 0) + stats[key]
	Attributes.project_temporary(u, combined, tuning.attributes)
	u.attackBonus = field.attack + stats.get("dmgDealPct", 0.0)
	u.critBonus = field.crit + stats.get("critBonus", 0.0)
	u.extraReduction = field.reduction + stats.get("dmgReducePct", 0.0)
	u.speedDelta = field.speed + stats.get("speedDelta", 0) + u.payload.get("slow", {}).get("delta", 0)
	u.dodgeRate += stats.get("dodgeBonus", 0.0)
	var ice: Dictionary = u.payload.get("ice_toad", {})
	u.defenseScale = field.defense * stats.get("defenseMultiplier", 1.0) * ice.get("defenseMultiplier", 1.0)
	u.healMultiplier = ice.get("healMultiplier", 1.0)
	u.wardMultiplier = u.payload.get("poison_guard", {}).get("multiplier", 1.0)
	var guard: Dictionary = u.payload.get("shield", {})
	u.protection = guard.get("reduction", tuning.damage.shieldReduction) if active(u, "shield") else 0.0
	u.immuneKnockback = (u.foundation.anchor and not field.anchorLost) or guard.get("noKnockback", false)
	u.breakRate = u.payload.get("break", {}).get("ratio", tuning.damage.breakPenetration) if active(u, "break") else 0.0
	var mirror: Dictionary = u.payload.get("reflect", {})
	u.reflectRate = 0.0 if mirror.is_empty() else Benefits.reflection(mirror, u, mirror.level, tuning)
	u.refundOnReflect = mirror.get("qiGain", 0)
	var evade: Dictionary = u.payload.get("evade", {})
	if not evade.is_empty():
		u.evadeStanceRate = Benefits.stance_rate(evade.skill, u, evade.level, tuning)


static func remove(u: Dictionary, key: String) -> void:
	u.statuses.erase(key)
	u.payload.erase(key)
	match key:
		"burn": u.burnDmg = 0
		"poison": u.poisonDmg = 0
		"evade": u.evadeStanceRate = 0


static func tick(u: Dictionary, tuning: Dictionary) -> void:
	var changed := false
	for key in TIMED:
		if not active(u, key):
			continue
		if key == "slow" and not u.payload.slow.queued:
			continue
		u.statuses[key] -= 1
		if u.statuses[key] <= 0:
			remove(u, key)
			changed = true
	if changed:
		rebuild(u, tuning)


static func cleanse(u: Dictionary, kind: String, tuning: Dictionary) -> void:
	for key in CLEANSES.get(kind, CLEANSES.common):
		remove(u, key)
	rebuild(u, tuning)


static func can_relieve(u: Dictionary, skill: Dictionary, urgent_only: bool) -> bool:
	if not skill.get("cleanse", false):
		return false
	var kind: String = skill.get("cleanseKind", "common")
	for key in CLEANSES.get(kind, CLEANSES.common):
		if urgent_only and key not in ["stun", "poison", "severe_poison", "ice_toad"]:
			continue
		if active(u, key):
			return true
	return false


static func strip(u: Dictionary, count: int, tuning: Dictionary) -> PackedStringArray:
	var lifted := PackedStringArray()
	for key in POSITIVE:
		if lifted.size() >= count:
			break
		if not dispellable(u, key):
			continue
		lifted.append(label(u, key))
		remove(u, key)
	if not lifted.is_empty():
		rebuild(u, tuning)
	return lifted


static func dispellable(u: Dictionary, key: String) -> bool:
	return active(u, key) and u.payload.get(key, {}).get("dispellable", true)


static func has_boon(u: Dictionary) -> bool:
	for key in POSITIVE:
		if dispellable(u, key):
			return true
	return false
