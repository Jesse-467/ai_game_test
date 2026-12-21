extends RefCounted
## P1–P3 专职判断。命中候选直接返回落点，未满足护体、急救或驱散条件的招式不流入输出档。

const Field = preload("res://battle/domain/field.gd")
const Resolution = preload("res://battle/domain/resolution.gd")
const Option = preload("res://battle/domain/enemy_option.gd")
const Conditions = preload("res://battle/domain/conditions.gd")
const Math = preload("res://core/skill_math.gd")

var _field: Field
var _skills: Dictionary


func _init(field: Field, skills: Dictionary) -> void:
	_field = field
	_skills = skills


func choose(u: Dictionary, candidates: Array[Option]) -> Dictionary:
	var move := _heal(u, candidates)
	if move.is_empty():
		move = _dispel(candidates)
	if move.is_empty():
		move = _protect(u, candidates)
	return move


## 专人血线覆盖通用血线。优先气血比例最低者，同血线时选惠及更多同伴的落点。
func _heal(u: Dictionary, options: Array[Option]) -> Dictionary:
	var designated: String = u.ai.get("healTarget", "")
	var defaults: Dictionary = _field.tuning.turns
	var assigned := _field.by_id(designated) if not designated.is_empty() else {}
	var healer: bool = u.ai.get("profile", "") == "master_healer"
	var limit: int = defaults.bossHealBelowPct if healer or assigned.get("isBoss", false) else defaults.healBelowPct
	limit = u.ai.get("healBelowPct", limit)
	if healer and not _urgent(u, limit):
		return {}
	var weakest := 2.0
	var benefit := 0
	var best := {}
	for option in options:
		if option.mode != "medical":
			continue
		for pt: Vector2i in option.points:
			var ally := option.target(pt)
			if not designated.is_empty() and ally.id != designated:
				continue
			var injured: bool = ally.hp * 100 < ally.maxHp * limit
			var coverage := _helped(option, pt)
			if not injured and not (Conditions.can_relieve(ally, option.skill, true) and coverage >= 2):
				continue
			var ratio: float = float(ally.hp) / ally.maxHp
			if ratio < weakest or (is_equal_approx(ratio, weakest) and coverage > benefit):
				weakest = ratio
				benefit = coverage
				best = option.at(pt)
	return best


func _urgent(u: Dictionary, threshold: int) -> bool:
	var low := 0
	for ally in _field.units[u.side]:
		if ally.hp > 0 and ally.hp * 100 < ally.maxHp * threshold:
			if ally.isBoss:
				return true
			low += 1
	return low >= 2


static func _helped(option: Option, target: Vector2i) -> int:
	var count := 0
	for pt in Field.affected(option.skill, target):
		var ally := option.target(pt)
		if not ally.is_empty() and (ally.hp < ally.maxHp or Conditions.can_relieve(ally, option.skill, true)):
			count += 1
	return count


static func _dispel(options: Array[Option]) -> Dictionary:
	var best: Option
	for option in options:
		if option.buff_rank >= 0 and (not best or option.buff_rank < best.buff_rank):
			best = option
	return best.at(best.points[0]) if best else {}


func _protect(u: Dictionary, options: Array[Option]) -> Dictionary:
	var own := Field.coord(u)
	var wall: bool = u.ai.get("profile", "") == "reflect_bulwark"
	if wall:
		for option in options:
			if option.mode == "reflect_stance" and own in option.points:
				return option.at(own)
	for option in options:
		if option.mode == "ally_buff":
			if wall:
				if own in option.points and u.shieldHp <= _field.tuning.turns.skipShieldAbove:
					return option.at(own)
				continue
			var choice := _buff_target(option)
			if not choice.is_empty():
				return choice
		if own not in option.points or option.side != u.side:
			continue
		if option.mode == "reflect_stance" or option.mode == "shield":
			return option.at(own)
		if option.mode in Resolution.SHIELDS or option.mode in Resolution.STANCES:
			return option.at(own)
	return {}


func _buff_target(option: Option) -> Dictionary:
	var best := {}
	var power := -1.0
	for pt: Vector2i in option.points:
		var ally := option.target(pt)
		if ally.isBoss:
			return option.at(pt)
		var damage := _offense(ally)
		if damage > power:
			best = option.at(pt)
			power = damage
	return best


func _offense(u: Dictionary) -> float:
	var strongest := 0.0
	for id in u.displaySkills:
		var skill: Dictionary = _skills[id]
		if skill.targetSide == "enemy" and skill.scaling.mode in ["weapon", "mechanism", "poison", "composite"]:
			var base := Math.offense_base(skill, u, skill.powerRange[1], _field.tuning)
			strongest = maxf(strongest, base)
	return strongest


static func is_attack(option: Option) -> bool:
	return option.skill.targetSide == "enemy" and option.mode != "medical" and not option.needs_buff()
