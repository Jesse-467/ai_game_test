extends RefCounted
## 敌方一次决策的候选招式。只缩减棋盘允许的落点，不从站位表另开落点权限。

const Field = preload("res://battle/domain/field.gd")
const Resolution = preload("res://battle/domain/resolution.gd")
const BUFF_ORDER := [["reflect"], ["shield"], ["evade", "spear_counter"], ["attr_buff"]]

var skill: Dictionary
var conditions: Dictionary
var mode: String
var score: int
var side: String
var points: Array
var buff_rank := -1
var _field: Field


func _init(field: Field, unit: Dictionary, data: Dictionary) -> void:
	_field = field
	skill = data
	mode = data.scaling.mode
	score = unit.ai.get("skillPriority", {}).get(skill.id, skill.cost)
	conditions = unit.ai.get("skillConditions", {}).get(skill.id, {})
	side = Field.target_side(unit, skill)
	points = field.available_targets(unit, skill)
	_filter_policy()
	if needs_buff():
		_filter_dispellable()
	if side == unit.side:
		_filter_defense(unit)
	var avoid: String = conditions.get("skipIfAllyHas", "")
	if side == unit.side and not avoid.is_empty():
		points = _without(avoid)


func needs_buff() -> bool:
	return mode in ["dispel_strike", "tactical_dispel"] or conditions.get("requireTargetHasBuff", false)


## 定时技能也必须遵守驱散前提。只留下最高优先级正面状态的合法主目标。
func _filter_dispellable() -> void:
	for rank in range(BUFF_ORDER.size()):
		var eligible := []
		for point: Vector2i in points:
			if _covers_buff(point, BUFF_ORDER[rank]):
				eligible.append(point)
		if not eligible.is_empty():
			points = eligible
			buff_rank = rank
			return
	points = []


func _covers_buff(point: Vector2i, group: Array) -> bool:
	# 纵扫仍以同排最前者为中心。只要实际覆盖到的同列敌人带增益，就可以发动。
	for cell in Field.affected(skill, point):
		var foe := target(cell)
		if foe.is_empty():
			continue
		for tag in group:
			if has_status(foe, tag) and foe.payload.get(tag, {}).get("dispellable", true):
				return true
	return false


func _filter_defense(unit: Dictionary) -> void:
	if mode == "ally_buff":
		points = _without("attr_buff")
	elif mode == "shield" or mode in Resolution.SHIELDS:
		if unit.shieldHp > _field.tuning.turns.skipShieldAbove or has_status(unit, "shield"):
			points = []
	elif mode == "reflect_stance" and has_status(unit, "reflect"):
		points = []
	elif mode in Resolution.STANCES and has_status(unit, "evade"):
		points = []


func _filter_policy() -> void:
	if points.is_empty() or conditions.get("targetPolicy", "") != "rearmost":
		return
	var last := 0
	for pt: Vector2i in points:
		last = maxi(last, pt.x)
	points = points.filter(func(pt): return pt.x == last)


static func has_status(unit: Dictionary, id: String) -> bool:
	var value: Variant = unit.statuses.get(id, 0)
	if value is Dictionary:
		return not value.is_empty() and value.get("turns", 1) > 0
	if value is bool:
		return value
	return value != null and value > 0


func target(pt: Vector2i) -> Dictionary:
	return _field.occupant(side, pt)


func _without(status: String) -> Array:
	return points.filter(func(pt): return not has_status(target(pt), status))


func prefer_fresh_targets() -> void:
	var status: String = conditions.get("preferNoStatus", "")
	if status.is_empty():
		return
	var fresh := _without(status)
	if fresh.is_empty():
		score -= _field.tuning.turns.statusPenalty
	else:
		points = fresh


func at(point: Vector2i) -> Dictionary:
	return {"skill": skill.id, "point": point}


func attack_point(unit: Dictionary, dice: RandomNumberGenerator) -> Vector2i:
	var id: String = conditions.get("preferTarget", unit.ai.get("preferTarget", ""))
	if not id.is_empty():
		var person := _field.by_id(id)
		if not person.is_empty() and person.side == side and person.hp > 0 and Field.coord(person) in points:
			return Field.coord(person)
	return points[dice.randi_range(0, points.size() - 1)]
