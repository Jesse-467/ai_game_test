extends RefCounted
## P0 时间表与所有档位共用的气量、冷却、施法者状态检查。
## actedCount 每轮进入行动时推进一次（含封招）。只有实际起手才登记冷却。

const Field = preload("res://battle/domain/field.gd")
const Tactics = preload("res://battle/domain/tactics.gd")
const Option = preload("res://battle/domain/enemy_option.gd")

var _field: Field
var _skills: Dictionary
var _last_cast := {}


func _init(field: Field, skills: Dictionary) -> void:
	_field = field
	_skills = skills


func committed(u: Dictionary, id: String) -> void:
	var history: Dictionary = _last_cast.get(u.id, {})
	history[id] = u.actedCount
	_last_cast[u.id] = history


func _option(u: Dictionary, id: String) -> Option:
	if not _skills.has(id) or (id != u.chargeSkill and id not in u.skills):
		return null
	var skill: Dictionary = _skills[id]
	if u.qi < skill.cost:
		return null
	return _legal(u, skill)


func _legal(u: Dictionary, skill: Dictionary) -> Option:
	var id: String = skill.id
	var gates: Dictionary = u.ai.get("skillConditions", {}).get(id, {})
	var last: Dictionary = _last_cast.get(u.id, {})
	if last.has(id) and u.actedCount - last[id] < gates.get("cooldown", 0):
		return null
	if gates.has("skipIfSelfHas") and Option.has_status(u, gates.skipIfSelfHas):
		return null
	if gates.has("selfHpBelowPct") and u.hp * 100 >= u.maxHp * gates.selfHpBelowPct:
		return null
	var option := Option.new(_field, u, skill)
	return null if option.points.is_empty() else option


## 优先释放已经蓄好的大招。怒火仅可补一次空档，不能把已推迟的首次蓄力提前。
func fixed_move(u: Dictionary) -> Dictionary:
	var scheduled: String = u.ai.get("scheduledSkill", "")
	var due := _until_scheduled(u) == 0
	var due_charge: bool = due and scheduled == u.chargeSkill and u.actedCount >= u.chargeFirst
	if u.chargeSkill and (u.charging or Tactics.should_charge(u) or due_charge or _frenzy_due(u)):
		var charged := _option(u, u.chargeSkill)
		if charged:
			if u.charging:
				var release := charged.at(charged.points[0])
				release.release = true
				return release
			return {"charge": true, "skill": charged.skill.id}
	if not u.charging and due and scheduled != u.chargeSkill:
		var fixed := _option(u, scheduled)
		if fixed:
			return fixed.at(fixed.points[0])
	return {}


static func _frenzy_due(u: Dictionary) -> bool:
	if u.frenzyCommitted or not u.statuses.get("frenzy", false):
		return false
	if u.phaseRule.get("prepare", false):
		return true
	if u.actedCount < u.chargeFirst:
		return false
	return u.ai.get("skillConditions", {}).get(u.chargeSkill, {}).get("chargeOnFrenzy", false)


static func _until_scheduled(u: Dictionary) -> int:
	if u.ai.get("everyRounds", 0) > 0:
		return posmod(-u.actedCount, u.ai.everyRounds)
	if u.ai.has("atRound"):
		return u.ai.atRound - u.actedCount
	return -1


static func _until_charge(u: Dictionary) -> int:
	if not u.chargeSkill or u.chargeEvery <= 0:
		return -1
	if u.actedCount < u.chargeFirst:
		return u.chargeFirst - u.actedCount
	return posmod(u.chargeFirst - u.actedCount, u.chargeEvery)


func available(u: Dictionary) -> Array[Option]:
	var options: Array[Option] = []
	var scheduled: String = u.ai.get("scheduledSkill", "")
	for id in u.skills:
		if id == u.chargeSkill or id == scheduled:
			continue
		var option := _option(u, id)
		if not option:
			continue
		if _reserve_qi(u, option.skill, scheduled, _until_scheduled(u)):
			continue
		if _reserve_qi(u, option.skill, u.chargeSkill, _until_charge(u)):
			continue
		if _waiting_for_attack(u, option):
			continue
		options.append(option)
	return options


## 某些防御技与普攻回气形成固定循环。只在显式配置的招式已经出过后，
## 才为下一记主攻留出窗口。调息、普攻和封招不算作那一记主攻。
func _waiting_for_attack(u: Dictionary, option: Option) -> bool:
	var follow: String = option.conditions.get("requireSkillBeforeRepeat", "")
	if follow.is_empty() or option.skill.cost <= 0 or follow not in u.skills or not _skills.has(follow):
		return false
	var history: Dictionary = _last_cast.get(u.id, {})
	if history.get(option.skill.id, -1) <= history.get(follow, -1):
		return false
	if follow == u.chargeSkill or follow == u.ai.get("scheduledSkill", ""):
		return false
	var attack: Dictionary = _skills[follow]
	if attack.targetSide != "enemy" or attack.cost > u.maxQi:
		return false
	# 保留条件不提供施放权限。对招没有合法落点、处于冷却或只可驱散时不扣留当前技。
	var next := _legal(u, attack)
	if not next or next.needs_buff():
		return false
	return attack.cost <= u.qi or _can_save(u)


func _can_save(u: Dictionary) -> bool:
	if Field.recovery(u, u.qiRegen + u.extraQi + _field.bonus(u.side, "qiRegen")) > 0:
		return true
	var has_free_attack := false
	for id in u.skills:
		var basic: Dictionary = _skills[id]
		if basic.cost > 0 or basic.targetSide != "enemy" or id == u.ai.get("scheduledSkill", ""):
			continue
		if Field.recovery(u, basic.get("qiGain", 0)) > 0:
			return true
		has_free_attack = true
	# 纯耗气招式可按 P5 调息。若只剩不回气的免费招，不能进入永远攒不满的等待。
	return not has_free_attack


func _reserve_qi(u: Dictionary, skill: Dictionary, fixed: String, until: int) -> bool:
	if skill.cost <= 0 or until <= 0 or not _skills.has(fixed):
		return false
	var gain := 0
	for id in u.skills:
		var basic: Dictionary = _skills[id]
		if basic.cost == 0:
			gain = maxi(gain, Field.recovery(u, basic.get("qiGain", 0)))
	var passive := Field.recovery(u, u.qiRegen + u.extraQi + _field.bonus(u.side, "qiRegen"))
	return u.qi - skill.cost + (until - 1) * gain + until * passive < _skills[fixed].cost
