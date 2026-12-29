extends RefCounted
## 选招时只读的阵间短评。气血条按格保存本击上下界对应的增减量，命中后立即丢弃。
## 不读取敌方选招，不掷随机数。不承诺闪避、会心、反震、碰撞或驱散后的追加收益。
const Aim = preload("res://battle/view/target_aim.gd")
const Readout = preload("res://battle/view/skill_readout.gd")
const Rules = preload("res://battle/rules.gd")
const Field = preload("res://battle/domain/field.gd")
const Aid = preload("res://battle/domain/aid.gd")
const Conditions = preload("res://battle/domain/conditions.gd")
const Impact = preload("res://battle/domain/impact.gd")
const Skills = preload("res://core/skill_math.gd")
const Benefits = preload("res://core/benefits.gd")

var title := ""
var scope := ""
var effect := ""
var note := ""
var warning := false
var ready := false
var friendly := false
var hp := {}
var _aim: Aim
var _field: Field
var _actor: Dictionary
var _skill: Dictionary
var _level: int


func _init(rules: Rules, aim: Aim) -> void:
	_aim = aim
	_field = rules.field
	_actor = rules.active
	_skill = aim.skill
	_level = rules.level(_actor, _skill.id)
	friendly = _skill.targetSide == "ally"
	ready = aim.ready()
	if not ready:
		_waiting()
		return
	title = _aim.target.name
	if _aim.all:
		title = "我方全体" if friendly else "对方全体"
	var after := clampi(_actor.qi - _skill.cost + Field.recovery(_actor, _skill.get("qiGain", 0)), 0, _actor.maxQi)
	scope = "影响 %d 人   ·   起手余气 %d" % [aim.people.size(), after]
	var span := Skills.power(_skill, _level)
	if friendly:
		_support(span)
	elif _skill.scaling.mode == "tactical_dispel":
		effect = "全敌破甲 " + Benefits.percent(_skill.applyStatus.ratio)
		var count := _boon_count()
		note = "可驱散 %d 人增益" % count if count else "暂无可驱散的增益"
	else:
		_strike(span)


func _waiting() -> void:
	scope = Readout.shape_text(_skill)
	var restriction := _aim.restriction()
	if not restriction.is_empty():
		title = _aim.blocked.get("name", "无法出招")
		effect = restriction
		note = "请改选菱形标记处"
		warning = true
		return
	title = "选一名同伴" if friendly else "选择对手"
	effect = "可选 %d 人" % _aim.legal.size()
	note = "指向人物可看效果"


static func _range(low: int, high: int) -> String:
	return str(low) if low == high else "%d–%d" % [low, high]


func _support(span: Array) -> void:
	var unit := _aim.target
	var config := _field.tuning
	var buff: Dictionary = _skill.get("applyBuff", {})
	if buff.get("type") == "shield":
		note = "护体 %s · %d 轮" % [Benefits.percent(buff.get("reduction", config.damage.shieldReduction)), buff.turns]
	match _skill.scaling.mode:
		"medical":
			_heal(span)
		"dual_shield", "mech_shield":
			var low := Benefits.shield_amount(_skill, _actor, span[0])
			var high := Benefits.shield_amount(_skill, _actor, span[1])
			var source := "自身盾" if _skill.get("shieldSelfOnly", false) else "每人盾"
			effect = "%s +%s" % [source, _range(low, high)]
		"reflect_stance":
			var rate := Benefits.reflection(_skill.reflect, unit, _level, config)
			effect = "反震 " + Benefits.percent(rate)
			if _aim.people.size() > 1:
				note = "同列各依自身体质"
		"evade_stance", "spear_counter":
			var rate := Benefits.stance_rate(_skill, unit, _level, config)
			effect = "反击架势 " + Benefits.percent(rate)
			if note.is_empty():
				note = "持续 %d 轮" % config.counter.stanceTurns
		"ally_buff":
			var previous := 0
			for person in _aim.people:
				previous += int(Conditions.active(person, "attr_buff"))
			effect = "%s · %d 轮" % [_skill.attrBuff.label, _skill.attrBuff.turns]
			warning = previous > 0
			note = "将替换 %d 人原有振奋" % previous if warning else "同类振奋不可叠加"


func _heal(span: Array) -> void:
	var secondary: String = _skill.scaling.get("secondary", "nei")
	var low := Benefits.heal(_actor, span[0], _field.tuning, secondary)
	var high := Benefits.heal(_actor, span[1], _field.tuning, secondary)
	var total := Vector2i.ZERO
	var cleanse := 0
	for person in _aim.people:
		var amount := Vector2i(Aid.recoverable_hp(person, low), Aid.recoverable_hp(person, high))
		hp[Field.coord(person)] = amount
		total += amount
		cleanse += int(Conditions.can_relieve(person, _skill, false))
	if total.y == 0:
		effect = "气血已满"
		warning = cleanse == 0 and not _skill.has("applyBuff")
	else:
		effect = "合计回血 " + _range(total.x, total.y)
	if cleanse > 0:
		note = "可为 %d 人化解异常" % cleanse
	elif note.is_empty():
		note = "可获抗毒护体" if _skill.has("applyBuff") else "暂无可解异常"


func _strike(span: Array) -> void:
	var multiplier: float = _skill.get("shieldDamage", 1.0)
	var mirrors := 0
	var shields := Vector2i.ZERO
	for person in _aim.people:
		var low := Impact.new(Impact.direct(_field, _actor, person, _skill, span[0], false), person.shieldHp, multiplier)
		var high := Impact.new(Impact.direct(_field, _actor, person, _skill, span[1], false), person.shieldHp, multiplier)
		hp[Field.coord(person)] = Vector2i(-mini(person.hp, low.remaining), -mini(person.hp, high.remaining))
		if person == _aim.target:
			shields = Vector2i(low.absorbed, high.absorbed)
		mirrors += int(person.reflectRate > 0)
	var loss: Vector2i = -hp[_aim.point]
	effect = "平击损血 " + _range(loss.x, loss.y)
	if loss.y == 0:
		effect = "平击耗盾 " + _range(shields.x, shields.y)
	_risk(mirrors, shields)


func _risk(mirrors: int, shields: Vector2i) -> void:
	var target := _aim.target
	var status: String = _skill.get("applyStatus", {}).get("type", "")
	if mirrors > 0:
		warning = true
		note = "先受反震，再判破法" if _skill.has("dispel") else "当心 %d 人反震" % mirrors
	elif status == "stun":
		warning = target.immuneStun
		note = "免疫封招，仅致迟缓" if warning else ("命中可断蓄力" if target.charging else "命中可封招")
	elif _skill.get("knockback", 0) > 0:
		_knockback(target)
	elif _skill.has("dispel"):
		var count := _boon_count()
		warning = count == 0
		note = "暂无可驱散的增益" if warning else "可破 %d 人增益" % count
	elif Conditions.active(target, "evade"):
		warning = true
		note = "击空将遭反击"
	elif target.charging:
		warning = true
		note = "对方正在蓄力"
	elif shields.y > 0:
		note = "现有护盾 %d" % target.shieldHp
	else:
		note = "对方闪避 " + Benefits.percent(Field.dodge_rate(target))


func _boon_count() -> int:
	var count := 0
	for person in _aim.people:
		count += int(Conditions.has_boon(person))
	return count


func _knockback(target: Dictionary) -> void:
	if target.immuneKnockback or target.col >= 2:
		note = "岿然不动，无法震退" if target.immuneKnockback else "已在末排，无法震退"
		warning = true
		return
	var other := _field.occupant(target.side, _aim.point + Vector2i.RIGHT)
	if other.is_empty():
		note = "命中可震退一步"
	else:
		note = "撞击仅伤前者" if other.immuneKnockback else "碰撞可伤前后两人"
