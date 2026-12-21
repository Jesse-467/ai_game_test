extends RefCounted
## 六档敌方决策。只选择意图，不在这里扣气、改动目标或推进行动队列。

const Field = preload("res://battle/domain/field.gd")
const Option = preload("res://battle/domain/enemy_option.gd")
const Timing = preload("res://battle/domain/enemy_timing.gd")
const Support = preload("res://battle/domain/enemy_support.gd")

var _timing: Timing
var _support: Support
var _last_by_cost: Dictionary = {}


func _init(field: Field, skills: Dictionary) -> void:
	_timing = Timing.new(field, skills)
	_support = Support.new(field, skills)


func committed(u: Dictionary, id: String) -> void:
	_timing.committed(u, id)


func choose(u: Dictionary, dice: RandomNumberGenerator) -> Dictionary:
	if u.side != "enemy" or u.hp <= 0 or Option.has_status(u, "stun"):
		return {}
	# P0 蓄力和定时必杀先于治疗。已蓄力又暂时无法释放时不以调息覆盖蓄力。
	var fixed := _timing.fixed_move(u)
	if not fixed.is_empty() or u.charging:
		return fixed
	var options := _timing.available(u)
	# P1 急救、P2 驱散、P3 防反与增益只在符合战术条件时出手。
	var support := _support.choose(u, options)
	if not support.is_empty():
		return support
	# P4 主攻，P5 同分轮换与回气。空招表不会生造攻击，也不会替玩家决定。
	var attack := _offense(u, options)
	if not attack:
		return {"rest": true}
	return attack.at(attack.attack_point(u, dice))


func _offense(u: Dictionary, available: Array[Option]) -> Option:
	var attacks: Array[Option] = []
	var can_spend := false
	var most_gain := 0
	for option in available:
		if not Support.is_attack(option):
			continue
		if option.skill.cost > 0:
			can_spend = true
		else:
			most_gain = maxi(most_gain, Field.recovery(u, option.skill.get("qiGain", 0)))
		option.prefer_fresh_targets()
		attacks.append(option)
	# 铁傀仅在失盾时优先选用能补盾的攻击，不会将该招误判为普通护体。
	if u.ai.get("profile", "") == "reflect_bulwark" and u.shieldHp <= 0:
		for option in attacks:
			if option.skill.get("onHitShield", 0) > 0:
				return option
	var best: Array[Option] = []
	for option in attacks:
		if not can_spend and Field.recovery(u, option.skill.get("qiGain", 0)) < most_gain:
			continue
		if best.is_empty() or option.score > best[0].score:
			best = [option]
		elif option.score == best[0].score:
			best.append(option)
	if best.is_empty():
		return null
	return _rotate(u, best)


## 显式分数相同才轮换。没有权重时分数等于耗气，保留各档独立的表序游标。
func _rotate(u: Dictionary, options: Array[Option]) -> Option:
	var memory: Dictionary = _last_by_cost.get(u.id, {})
	var score := options[0].score
	var last: String = memory.get(score, "")
	var chosen := options[0]
	for index in range(options.size()):
		if options[index].skill.id == last:
			chosen = options[(index + 1) % options.size()]
			break
	memory[score] = chosen.skill.id
	_last_by_cost[u.id] = memory
	return chosen
