extends RefCounted
## 每次出招只掷一次威力。临时状态按目标单独生效，整次结算完成后才刷新阵眼。

const Events = preload("res://battle/domain/events.gd")
const Field = preload("res://battle/domain/field.gd")
const Tactics = preload("res://battle/domain/tactics.gd")
const Skills = preload("res://core/skill_math.gd")
const Conditions = preload("res://battle/domain/conditions.gd")
const Aid = preload("res://battle/domain/aid.gd")
const HitEffects = preload("res://battle/domain/hit_effects.gd")
const STANCES = Aid.STANCES
const SHIELDS = Aid.SHIELDS

var _field: Field
var _events: Events
var _dice: RandomNumberGenerator
var _scale: Callable
var _tactics: Tactics
var _damage: Dictionary
var _counter: Dictionary
var _aid: Aid
var _effects: HitEffects
var active: Dictionary


func _init(field: Field, events: Events, dice: RandomNumberGenerator, scale: Callable, tactics: Tactics) -> void:
	_field = field
	_events = events
	_dice = dice
	_scale = scale
	_tactics = tactics
	_damage = field.tuning.damage
	_counter = field.tuning.counter
	_aid = Aid.new(field, events)
	_effects = HitEffects.new(field, events, tactics, _aid, dice)


func resolve(caster: Dictionary, sk: Dictionary, lv: int, point: Vector2i) -> void:
	active = caster
	_tactics.deeds.before_action(caster, _field)
	var bounds: Array = _scale.call(sk, lv)
	var base := _dice.randi_range(bounds[0], bounds[1])
	var points := Field.affected(sk, point)
	var hit := false
	if sk.targetSide == "ally":
		_aid.resolve(active, sk, lv, points, base)
	elif sk.scaling.mode == "tactical_dispel":
		_disrupt(sk, lv, points)
	else:
		hit = _attack(sk, lv, points, base)
	_aid.after(active, sk, lv, hit)
	_field.refresh_formations(true)
	_tactics.deeds.after_action(_field)


func _disrupt(skill: Dictionary, level: int, points: Array) -> void:
	var side := Field.target_side(active, skill)
	for pt in points:
		var target := _field.occupant(side, pt)
		if target.is_empty():
			continue
		_effects.dispel(active, target, skill, level)
		_effects.inflict(active, target, skill.applyStatus)
		_events.float_text(target, "破甲", "red")
	_events.message("log", "%s【%s】卸去敌方全体护体与增益，敌阵破甲。" % [active.name, skill.name], "gold")


func _attack(sk: Dictionary, level: int, points: Array, base: int) -> bool:
	var side := Field.target_side(active, sk)
	var victims := PackedStringArray()
	var total := 0
	for pt in points:
		var target := _field.occupant(side, pt)
		if target.is_empty():
			continue
		if _dice.randf() < Field.dodge_rate(target):
			_dodge(target, sk)
			continue
		total += _hit(target, sk, level, base)
		victims.append(target.name)
	if not victims.is_empty():
		_events.message("log", "%s【%s】威力 %d，命中 %s，损血 %d" % [active.name, sk.name, base, "、".join(victims), total])
	return not victims.is_empty()


func _dodge(target: Dictionary, sk: Dictionary) -> void:
	_events.reaction(target, "evade")
	_events.float_text(target, "闪避", "blue")
	_events.message("log", "%s 身法轻灵，避开 %s 的【%s】" % [target.name, active.name, sk.name], "blue")
	if not Conditions.active(target, "evade") or active.hp <= 0:
		return
	var spear: bool = target.evadeCounterType == "spear"
	var weapon: int = target.weapons.get("spear" if spear else "sword", 0)
	if not weapon:
		weapon = 20 if spear else 15
	var base: float = _counter.spearPower if spear else _counter.swordPower
	var raw: float = base * (_damage.weaponBase + target.attrs.agi / float(_counter.agilityDivisor)
		+ weapon / float(_damage.weaponDivisor))
	var response: Dictionary = target.payload.evade.skill
	if response.get("counterCrit", false):
		raw *= _damage.critMultiplier
	var defense: float = active.def * active.defenseScale
	var damage := maxi(_counter.minimum, floori(raw * (1 - defense / (defense + _damage.defenseConstant))))
	damage = _tactics.damage(active, damage)
	_events.reaction(active, "return_spear" if spear else "return_sword")
	if spear:
		_events.message("counter", target.id)
	var gained := mini(target.maxQi - target.qi, Field.recovery(target, _counter.qiGain))
	target.qi += gained
	_events.float_text(active, "%s -%d" % ["回马枪" if spear else "反击", damage], "blue", true)
	_events.message("log", "%s【%s】反击 %s，造成 %d 伤害，真气 +%d" % [
		target.name, response.name, active.name, damage, gained], "blue")


func _direct_damage(target: Dictionary, sk: Dictionary, power: int, critical: bool) -> int:
	var raw := Skills.offense_base(sk, active, power, _field.tuning)
	raw *= _field.attack_multiplier(active)
	if active.shieldHp > 0:
		raw *= 1.0 + sk.get("shieldedBonus", 0.0)
	if Conditions.poisoned(target):
		raw *= 1.0 + sk.get("poisonedBonus", 0.0)
	if sk.id == active.chargeSkill:
		raw *= active.chargePower
	var pen: float = sk.get("armorPen", 0) + _field.bonus(active.side, "armorPen") + target.breakRate
	var defense := maxf(0, target.def * target.defenseScale * (1 - minf(_damage.penetrationCap, pen)))
	raw *= 1 - defense / (defense + _damage.defenseConstant)
	raw *= 1 - _field.mitigation(target)
	raw *= 1.0 + target.dmgTakenPct
	if critical:
		raw *= _damage.critMultiplier
		_aid.restore_qi(active, active.critQi + sk.get("onCritQi", 0))
	return maxi(_damage.minimum, floori(raw))


## 破盾倍率只作用于盾。消耗的盾折回原始威力后，再把未被吸收的部分扣入气血。
func _impact(target: Dictionary, damage: int, shield_multiplier: float) -> int:
	var absorbed := mini(target.shieldHp, floori(damage * shield_multiplier))
	target.shieldHp -= absorbed
	var blocked := mini(damage, ceili(absorbed / shield_multiplier))
	if absorbed:
		_events.message("log", "%s 消耗护盾 %d，抵消 %d 点伤害" % [target.name, absorbed, blocked], "gold")
	return _tactics.damage(target, damage - blocked)


func _hit(target: Dictionary, sk: Dictionary, level: int, power: int) -> int:
	var attr: Dictionary = _field.tuning.attributes
	var chance := clampf(_field.critical_rate(active) + sk.get("critBonus", 0.0), attr.critMin, attr.critMax)
	var critical := _dice.randf() < chance
	var full := _direct_damage(target, sk, power, critical)
	var shield_before: int = target.shieldHp
	var damage := _impact(target, full, sk.get("shieldDamage", 1.0))
	# 原命中仍受本次反震，无论随后是否成功驱散。太虚的追加伤害不再触发反震。
	_effects.reflect(active, target, full)
	var stripped := _effects.dispel(active, target, sk, level)
	if stripped > 0 and sk.dispel.has("bonusPerBuff"):
		damage += _impact(target, floori(full * sk.dispel.bonusPerBuff * stripped), 1.0)
	if sk.has("onHitShield") and active.hp > 0:
		active.shieldHp += sk.onHitShield
		_events.recovery(active, "shield", sk.onHitShield)
		_events.reaction(active, "shield_gain")
		_events.float_text(active, "盾 +%d" % sk.onHitShield, "gold")
		_events.message("log", "%s 命中补盾 %d" % [active.name, sk.onHitShield], "gold")
	if target.hp > 0 and sk.has("applyStatus"):
		_effects.inflict(active, target, sk.applyStatus)
	if target.hp > 0 and sk.get("knockback", 0) and target.col < 2:
		_effects.knockback(target, full)
	if target.hp <= 0 and sk.has("onKillQi"):
		_aid.restore_qi(active, sk.onKillQi)
	var absorbed: int = shield_before - target.shieldHp
	var label := ("暴击 " if critical else "") + "-%d" % damage
	if absorbed > 0:
		label = "耗盾 %d" % absorbed + (" -%d" % damage if damage else "")
	_events.float_text(target, label, "gold" if critical or not damage else "red", damage > 0)
	_events.impact(active, target, sk, damage, absorbed)
	return damage
