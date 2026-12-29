extends RefCounted
## 一次直击的纯运算。预览取威力上下界，交锋传实际掷点。此处不耗气、不消盾、不判生死。
const Field = preload("res://battle/domain/field.gd")
const Skills = preload("res://core/skill_math.gd")
const Conditions = preload("res://battle/domain/conditions.gd")

var absorbed: int
var blocked: int
var remaining: int


## 破盾倍率只作用于盾，未被抵消的余力再由战术层扣血。
func _init(damage: int, shield_hp: int, shield_multiplier: float) -> void:
	absorbed = mini(shield_hp, floori(damage * shield_multiplier))
	blocked = mini(damage, ceili(absorbed / shield_multiplier))
	remaining = damage - blocked


static func direct(field: Field, actor: Dictionary, target: Dictionary, skill: Dictionary,
		power: int, critical: bool) -> int:
	var tuning: Dictionary = field.tuning.damage
	var raw := Skills.offense_base(skill, actor, power, field.tuning)
	raw *= field.attack_multiplier(actor)
	if actor.shieldHp > 0:
		raw *= 1.0 + skill.get("shieldedBonus", 0.0)
	if Conditions.poisoned(target):
		raw *= 1.0 + skill.get("poisonedBonus", 0.0)
	if skill.id == actor.chargeSkill:
		raw *= actor.chargePower
	var pen: float = skill.get("armorPen", 0) + field.bonus(actor.side, "armorPen") + target.breakRate
	var defense := maxf(0, target.def * target.defenseScale * (1 - minf(tuning.penetrationCap, pen)))
	raw *= 1 - defense / (defense + tuning.defenseConstant)
	raw *= 1 - field.mitigation(target)
	raw *= 1.0 + target.dmgTakenPct
	if critical:
		raw *= tuning.critMultiplier
	return maxi(tuning.minimum, floori(raw))
