extends RefCounted
## Common power and live preview calculations for martial arts and combat.
const Benefits = preload("res://core/benefits.gd")
const Attributes = preload("res://core/attributes.gd")

static func power(skill: Dictionary, level: int) -> Array:
	var multiplier := 1.0 + (clampi(level, 1, 5) - 1) * 0.12
	var endpoints: Array = skill.get("powerRange", [85, 98])
	return [roundi(endpoints[0] * multiplier), roundi(endpoints[1] * multiplier)]


## 伤害基数供实战、预览和战术估算共用。尚未计入阵法、护甲、临时状态与会心。
static func offense_base(skill: Dictionary, unit: Dictionary, rolled: int, tuning: Dictionary) -> float:
	var scale: Dictionary = skill.scaling
	var config: Dictionary = tuning.damage
	if scale.mode == "composite":
		var ratio: float = scale.base
		for key in scale.divisors:
			ratio += Attributes.rating(unit, key) / float(scale.divisors[key])
		return rolled * ratio
	if scale.mode in ["mechanism", "poison"]:
		var start: float = config.mechanismBase if scale.mode == "mechanism" else config.poisonBase
		var art: float = unit.arts[scale.mode] / float(config.artDivisor)
		return rolled * (start + art + unit.attrs["int"] / float(config.intDivisor))
	var attr: int = unit.attrs[scale.get("altAttr", "str")]
	var rank: int = unit.weapons.get(scale.get("weaponKey", skill.weaponType), 0)
	return rolled * (config.weaponBase + attr / float(config.attributeDivisor) + rank / float(config.weaponDivisor))


static func preview(skill: Dictionary, unit: Dictionary, level: int, tuning: Dictionary) -> String:
	if not skill.has("scaling") or not unit.has("attrs"):
		return ""
	var lv := clampi(level, 1, 5)
	var span := power(skill, lv)
	var mid := roundi((span[0] + span[1]) * 0.5)
	var a: Dictionary = unit.attrs
	var scale: Dictionary = skill.scaling
	match scale.mode:
		"weapon", "mechanism", "poison", "composite":
			var low := floori(offense_base(skill, unit, span[0], tuning))
			var high := floori(offense_base(skill, unit, span[1], tuning))
			return "%d重 · 威力 %d~%d · 基础伤害 %d~%d" % [lv, span[0], span[1], low, high]
		"reflect_stance":
			return "%d重 · 反震 %s · 体质 %d" % [lv, Benefits.percent(Benefits.reflection(skill.reflect, unit, lv, tuning)), a.con]
		"dispel_strike":
			return "%d重 · 威力 %d~%d · 破法 %s" % [lv, span[0], span[1], Benefits.percent(Benefits.dispel_chance(skill.dispel, unit, lv, tuning))]
		"tactical_dispel":
			return "必定破解 · 敌方全体"
		"ally_buff":
			return "%s · 持续 %d 回合" % [skill.attrBuff.label, skill.attrBuff.turns]
		"dual_shield":
			var shield := Benefits.shield_amount(skill, unit, mid)
			return "%d重收益：护盾 ≈ %d（体质%d+臂力%d）" % [lv, shield, a.con, a.str]
		"mech_shield":
			var mech: int = unit.get("arts", {}).get("mechanism", 0)
			var shield := Benefits.shield_amount(skill, unit, mid)
			var extent := "全队" if skill.shape == "ally_all" else "整列"
			return "%d重收益：%s护盾 ≈ %d（体质%d+机关%d）" % [lv, extent, shield, a.con, mech]
		"evade_stance":
			var pct := roundi(Benefits.stance_rate(skill, unit, lv, tuning) * 100)
			return "%d重收益：闪避反击率 %d%%（身法%d↑ / 臂力%d↓）" % [lv, pct, a.agi, a.str]
		"spear_counter":
			var spear: int = unit.get("weapons", {}).get("spear", 0)
			var pct := roundi(Benefits.stance_rate(skill, unit, lv, tuning) * 100)
			return "%d重收益：回马反枪率 %d%%（身法%d+枪戟%d）" % [lv, pct, a.agi, spear]
		"medical":
			var med: int = unit.get("arts", {}).get("medical", 0)
			var heal := Benefits.heal(unit, mid, tuning, scale.get("secondary", "nei"))
			return "%d重医术%d：预计单人回血 ≈ %d" % [lv, med, heal]
	return "%d重 · 威力 %d~%d" % [lv, span[0], span[1]]
