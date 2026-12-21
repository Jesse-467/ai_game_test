extends RefCounted
## 招式结算与面板预览共用这一组纯函数。调用方决定取威力区间中值还是实战掷点。
const Attributes = preload("res://core/attributes.gd")


static func heal(unit: Dictionary, power: int, tuning: Dictionary, secondary := "nei") -> int:
	var config: Dictionary = tuning.healing
	var medical: int = unit.get("arts", {}).get("medical", 0)
	var ratio: float = config.base + medical / float(config.medicalDivisor)
	return roundi(power * (ratio + Attributes.rating(unit, secondary) / float(config.neiDivisor)))


static func reflection(effect: Dictionary, unit: Dictionary, level: int, tuning: Dictionary) -> float:
	var bounds: Dictionary = tuning.reflect
	if effect.has("fixed"):
		return clampf(effect.fixed, 0.0, bounds.cap)
	var rate: float = effect.baseRate + unit.attrs.con * effect.perCon + (level - 1) * bounds.perLevel
	return clampf(rate, effect.minRate, minf(effect.maxRate, bounds.cap))


static func dispel_chance(effect: Dictionary, unit: Dictionary, level: int, tuning: Dictionary) -> float:
	if effect.get("certain", false):
		return 1.0
	var secondary := Attributes.rating(unit, effect.secondary)
	var rate: float = effect.baseRate + unit.attrs["int"] * effect.perInt + secondary * effect.perSecondary
	rate += (level - 1) * tuning.dispel.perLevel + unit.get("dispelRate", 0.0)
	return clampf(rate, effect.minRate, effect.maxRate)


static func poison_tick(poison: int, patient: Dictionary, tuning: Dictionary) -> int:
	var config: Dictionary = tuning.poison
	var raw: float = config.base + poison * config.perPoint
	return floori(raw * maxf(config.minimumRatio, 1 - patient.arts.medical / float(config.medicalDivisor)))


static func stance_rate(skill: Dictionary, unit: Dictionary, level: int, tuning: Dictionary) -> float:
	var bounds: Dictionary = tuning.counter
	var scale: Dictionary = skill.scaling
	var rate: float = scale.baseRate + unit.attrs.agi * scale.agiGain
	var extra: float = (level - 1) * bounds.ratePerLevel
	if scale.mode == "evade_stance":
		return clampf(rate - unit.attrs.str * scale.strPenalty + extra, bounds.swordMinRate, bounds.maxRate)
	var spear: int = unit.get("weapons", {}).get("spear", 0)
	return clampf(rate + spear * scale.spearGain + extra, bounds.spearMinRate, bounds.maxRate)


static func shield_amount(skill: Dictionary, unit: Dictionary, power: int) -> int:
	var scale: Dictionary = skill.scaling
	var shield: float = power + unit.attrs.con * scale.conMult
	if scale.mode == "dual_shield":
		return roundi(shield + unit.attrs.str * scale.strMult)
	var mechanism: int = unit.get("arts", {}).get("mechanism", 0)
	return roundi(shield + mechanism * scale.mechMult)


static func percent(value: float) -> String:
	var pct := snappedf(value * 100.0, 0.01)
	return ("%d%%" % int(pct)) if pct == floorf(pct) else (str(pct) + "%")


static func medicine_description(id: String, tuning: Dictionary) -> String:
	var medicines: Dictionary = tuning.medicines
	match id:
		"blood_powder":
			return "下场交锋，全队每次行动前额外回复 %s 气血。" % percent(medicines.blood_powder.hpRegenPct)
		"qi_pill":
			return "下场交锋，全队开局真气 +%d，不超过各自上限。" % medicines.qi_pill.startQi
		"antidote_pill":
			var reduction := percent(1.0 - medicines.antidote_pill.poisonMultiplier)
			return "下场交锋，全队毒发伤害减少 %s，可和散去毒雾的药效叠加。" % reduction
		"revival_powder":
			return "首位倒下的同伴恢复气血上限的 %s。若无人倒下，药仍留在囊中。" % percent(medicines.revival_powder.hpRatio)
	return ""
