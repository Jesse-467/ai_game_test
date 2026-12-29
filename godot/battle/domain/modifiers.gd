extends RefCounted
## 遭遇表按 WorldFlags 选分支。每个分支可分别影响两方，再与饮食带来的同型修正合并。
## 开局值只结算一次；持续修正每轮从中性值重算。临时修正无法写回人物或存档。

const Field = preload("res://battle/domain/field.gd")
const Benefits = preload("res://core/benefits.gd")
const Conditions = preload("res://battle/domain/conditions.gd")
const FIELDS := {
	"StartQiSet": "startQiSet", "StartQiDelta": "startQiDelta", "QiGainDelta": "qiGainDelta",
	"SpeedDelta": "speedDelta", "DmgDealPct": "dmgDealPct", "AtkPct": "dmgDealPct",
	"DmgTakenPct": "dmgTakenPct", "FirstStrike": "firstStrike", "Status": "status",
	"DisableFormationTurns": "disableFormationTurns", "QiRegenDelta": "qiRegenDelta",
	"ChargeSkill": "chargeSkill", "FirstChargeTurn": "firstChargeTurn",
	"ChargePowerMultiplier": "chargePowerMultiplier", "RoundEndHpLoss": "roundEndHpLoss",
	"PoisonMultiplier": "poisonMultiplier", "DmgReducePct": "dmgReducePct",
	"DefenseMultiplier": "defenseMultiplier"
}
const STATUS_LABELS := {
	"anti_poison": "抗毒护体", "exposed": "阵脚大乱",
	"drowsy_poison": "迷神散气", "reckless": "轻敌失措",
	"sleepy": "昏沉", "qi_loss": "散气"
}

var banners: Array[Dictionary] = []
var details := PackedStringArray()
var suppression_turns := 0
var _effects: Array[Dictionary] = []
var _field: Field


func _init(field: Field, encounter: Dictionary, flags: Dictionary, food: Array) -> void:
	_field = field
	var gates: Variant = encounter.get("preBattleModifiers", [])
	if gates is Dictionary:
		gates = [gates]
	for gate in gates:
		var key := "ifTrue" if flags.get(gate.flagKey, false) else "ifFalse"
		if gate.has("neutralFlag") and flags.get(gate.neutralFlag, false):
			key = "ifNeutral"
		# 未曾接触西桌暗察直接莽撞出门，全程落入敌方蓄谋已久的锋矢绝杀埋伏（无探索红利，常规练度近乎无法硬闯）。
		if encounter.id == "t0_ambush" and key == "ifFalse" and not flags.get("FLAG_T0_WINE_SETTLED", false):
			_load_branch({
				"bannerTitle": "正门遇伏 · 仓促迎敌",
				"bannerDesc": "未经暗察直闯门外伏兵！暗桩抢占先手、每轮真气奔涌，全程攻势凶猛且守御如铁。",
				"enemyFirstStrike": true,
				"enemyStartQiDelta": 3,
				"enemyQiRegenDelta": 1,
				"enemyAtkPct": 0.65,
				"enemyDmgReducePct": 0.45,
				"allySpeedDelta": -10
			})
			continue
		_load_branch(gate[key], key != "ifTrue")
	if encounter.id == "t1_zhoucang_spar" and not flags.get("FLAG_T0_SPARED_PEASANT", false):
		var c: Dictionary = field.tuning.encounters.t1_zhoucang_spar
		_add({"target": "enemy", "name": "怒火攻心", "unitIds": ["z_boss"],
			"dmgDealPct": c.angryAttackBonus, "critBonus": c.angryCritBonus}, true)
	if encounter.has("reconTitle"):
		banners.append({"text": encounter.reconTitle, "warning": encounter.reconCount < encounter.reconTotal})
		details.append(encounter.reconTitle)
		for dispatch in encounter.dispatches:
			details.append(dispatch)
	for entry in encounter.get("fieldEffects", []):
		_add(entry, false)
	# 投毒被识破时，警报战的首轮优先权覆盖伪饮时抢到的先手。
	for entry in food:
		_add(entry, true)


func _load_branch(branch: Dictionary, warning := true) -> void:
	banners.append({"text": branch.bannerTitle, "warning": warning})
	for prefix in ["ally", "enemy"]:
		var effect := {}
		for suffix in FIELDS:
			var key: String = prefix + suffix
			if branch.has(key):
				effect[FIELDS[suffix]] = branch[key]
		if effect.is_empty():
			continue
		effect.target = "player" if prefix == "ally" else "enemy"
		effect.name = STATUS_LABELS.get(effect.get("status", ""), branch.bannerTitle)
		effect.durationTurns = branch.get("durationTurns", 0)
		_add(effect, false)
	if branch.has("bannerDesc"):
		details.append(branch.bannerDesc)


func _add(entry: Dictionary, show_title: bool) -> void:
	_effects.append(entry)
	if entry.target == "enemy":
		suppression_turns = maxi(suppression_turns, entry.get("disableFormationTurns", 0))
	if show_title:
		# 同一味药可能落在敌我任一侧。按受益方上色，不能从名称里寻找“毒”字。
		var harmful: bool = entry.get("status", "") in ["severe_poison", "ice_toad", "sleepy", "qi_loss"]
		banners.append({"text": entry.name, "warning": (entry.target == "player") == harmful})
	var who := "我方" if entry.target == "player" else "敌方"
	if entry.has("unitIds"):
		var names := PackedStringArray()
		for id in entry.unitIds:
			var u := _field.by_id(id)
			if not u.is_empty():
				names.append(u.name)
		who = "、".join(names)
	details.append("%s · %s" % [who, describe(entry)])


func enemy_suppressed(number: int) -> bool:
	return number > 0 and number <= suppression_turns


## 布阵时用独立副本预览开场，换阵后重新投影。反复检视不会叠加气血与真气。
func preview(unit: Dictionary, extra_start_qi: int) -> Dictionary:
	var sheet := unit.duplicate()
	sheet.statuses = unit.statuses.duplicate()
	sheet.payload = unit.payload.duplicate(true)
	sheet.battleNotes = []
	_apply_to(sheet, 1, _start_bonus(unit.side, extra_start_qi, enemy_suppressed(1)))
	return sheet


func _start_bonus(side: String, extra: int, disabled: bool) -> int:
	if side == "enemy" and disabled:
		return 0
	return int(_field.bonus(side, "startQi")) + (extra if side == "player" else 0)


## 布阵预览与第一轮均按先后顺序取最后生效的先手，包括席间失手后的警报。
func opening_priority() -> String:
	var side := ""
	for entry in _effects:
		if entry.get("firstStrike", false):
			side = entry.target
	return side


func apply_round(number: int, extra_start_qi: int) -> void:
	_field.priority_side = opening_priority() if number == 1 else ""
	var disabled := enemy_suppressed(number)
	if disabled != _field.enemy_suppressed:
		_field.enemy_suppressed = disabled
		_field.refresh_formations()
	for side in _field.units:
		var bonus := _start_bonus(side, extra_start_qi, disabled)
		for u in _field.units[side]:
			_apply_to(u, number, bonus)


func apply_reinforcement(unit: Dictionary, number: int) -> void:
	_apply_to(unit, number, 0)


func _apply_to(u: Dictionary, number: int, bonus: int) -> void:
	_reset(u)
	var fixed_qi: Variant = null
	var additions := {}
	var anchor_lost := false
	if number == 1 and not (u.side == "enemy" and enemy_suppressed(number)):
		u.shieldHp += int(_field.bonus(u.side, "startShield"))
	for effect in _effects:
		if effect.target != u.side or (effect.has("unitIds") and u.id not in effect.unitIds):
			continue
		var duration: int = effect.get("durationTurns", 0)
		if duration > 0 and number > duration:
			continue
		if number == 1:
			bonus += int(effect.get("startQiDelta", 0))
			if effect.has("startQiSet"):
				fixed_qi = effect.startQiSet
			_opening(u, effect)
		var status: String = effect.get("status", "")
		if status in Conditions.TOXINS:
			if number == 1:
				Conditions.assign(u, status, duration, effect)
			# 这些毒效可净化。之后由人物的异常计时维护，不能在每轮重新挂上。
			continue
		if not status.is_empty() and duration > 0:
			u.statuses[effect.status] = duration + 1 - number
		u.attackBonus += effect.get("dmgDealPct", 0.0)
		u.dmgTakenPct += effect.get("dmgTakenPct", 0.0)
		u.extraReduction += effect.get("dmgReducePct", 0.0)
		u.critBonus += effect.get("critBonus", 0.0)
		u.speedDelta += effect.get("speedDelta", 0)
		u.qiGainDelta += effect.get("qiGainDelta", 0)
		u.extraQi += effect.get("qiRegenDelta", 0)
		u.moraleRegen += effect.get("regenPct", 0.0)
		u.roundEndDamage += effect.get("roundEndHpLoss", 0)
		u.defenseScale *= effect.get("defenseMultiplier", 1.0)
		u.antidoteScale *= effect.get("poisonMultiplier", 1.0)
		anchor_lost = anchor_lost or effect.get("suppressAnchor", false)
		for key in effect.get("stats", {}):
			additions[key] = additions.get(key, 0) + effect.stats[key]
		var note := describe(effect, u)
		if not note.is_empty():
			u.battleNotes.append(note)
	if number == 1:
		u.qi = clampi(int(fixed_qi) if fixed_qi != null else u.qi + bonus, 0, u.maxQi)
	Conditions.start_round(u, additions, anchor_lost, _field.tuning)


static func _reset(u: Dictionary) -> void:
	u.battleNotes.clear()
	for status in STATUS_LABELS:
		u.statuses.erase(status)
	u.attackBonus = 0.0
	u.dmgTakenPct = 0.0
	u.extraReduction = 0.0
	u.critBonus = 0.0
	u.speedDelta = 0
	u.qiGainDelta = 0
	u.extraQi = 0
	u.moraleRegen = 0.0
	u.roundEndDamage = 0
	u.defenseScale = 1.0
	u.antidoteScale = 1.0


func _opening(u: Dictionary, effect: Dictionary) -> void:
	var stats: Dictionary = effect.get("stats", {})
	if stats.has("hp") or stats.has("con"):
		var delta := floori(stats.get("hp", 0) + stats.get("con", 0) * _field.tuning.attributes.hpPerCon)
		u.maxHp += delta
		u.hp += delta
	if effect.has("maxHpPct"):
		var difference := maxi(1, floori(u.maxHp * (1.0 + effect.maxHpPct))) - int(u.maxHp)
		u.maxHp += difference
		u.hp = maxi(1, u.hp + difference)
	u.shieldHp += int(effect.get("startShield", 0))
	if effect.get("clearShield", false):
		u.shieldHp = 0
	if effect.has("burnDamage"):
		u.statuses.burn = effect.durationTurns
		u.burnDmg = effect.burnDamage
	if effect.has("hpLossPct") or effect.has("hpLoss"):
		var loss := int(effect.get("hpLoss", 0)) + floori(u.maxHp * effect.get("hpLossPct", 0.0))
		u.hp = maxi(1, u.hp - loss)
	if effect.has("stunTurns"):
		u.statuses.stun = effect.stunTurns
	if effect.has("chargeSkill") and u.chargeSkill == effect.chargeSkill:
		u.chargeFirst = effect.firstChargeTurn
		u.chargePower = effect.chargePowerMultiplier


static func describe(effect: Dictionary, unit: Dictionary = {}) -> String:
	var parts := PackedStringArray()
	if effect.get("durationTurns", 0) > 0:
		parts.append("前 %d 轮" % effect.durationTurns)
	if effect.get("firstStrike", false):
		parts.append("首轮先手")
	if effect.has("disableFormationTurns"):
		parts.append("前 %d 轮阵法失效" % effect.disableFormationTurns)
	if effect.has("startQiSet"):
		parts.append("开局 %d 气" % effect.startQiSet)
	var flats := {"startQiDelta": "起手", "speedDelta": "轻功", "qiGainDelta": "回气",
		"qiRegenDelta": "每轮回气", "startShield": "开局护盾"}
	for key in flats:
		if effect.get(key, 0) != 0:
			parts.append("%s%+d" % [flats[key], effect[key]])
	var percentages := {
		"dmgDealPct": "伤害", "dmgTakenPct": "受击", "maxHpPct": "气血上限",
		"critBonus": "会心", "dmgReducePct": "减伤", "regenPct": "每轮回血"
	}
	for key in percentages:
		if effect.get(key, 0) != 0:
			var sign := "+" if effect[key] > 0 else ""
			parts.append("%s%s%s" % [percentages[key], sign, Benefits.percent(effect[key])])
	if effect.has("defenseMultiplier"):
		parts.append("外防降低 " + Benefits.percent(1.0 - effect.defenseMultiplier))
	var labels := {"str": "臂力", "con": "体质", "agi": "身法", "nei": "内力", "int": "悟性",
		"medical": "医术", "hp": "气血上限"}
	for key in effect.get("stats", {}):
		parts.append("%s%+d" % [labels.get(key, "根基"), effect.stats[key]])
	if effect.has("hpLossPct"):
		parts.append("开局损血 " + Benefits.percent(effect.hpLossPct))
	if effect.has("hpLoss"):
		parts.append("开局损血 %d" % effect.hpLoss)
	if effect.get("clearShield", false):
		parts.append("清除初盾")
	if effect.get("suppressAnchor", false):
		parts.append("可被震退")
	if effect.has("burnDamage"):
		parts.append("每轮灼伤 %d" % effect.burnDamage)
	if effect.has("tickDamage"):
		parts.append("每轮毒伤 %d" % effect.tickDamage)
	if effect.has("healMultiplier"):
		parts.append("疗效降至 " + Benefits.percent(effect.healMultiplier))
	if effect.has("stunTurns"):
		parts.append("封招 %d 回合" % effect.stunTurns)
	if effect.has("roundEndHpLoss"):
		parts.append("轮末毒雾扣血 %d" % effect.roundEndHpLoss)
	if effect.has("poisonMultiplier"):
		parts.append("毒伤降低 " + Benefits.percent(1.0 - effect.poisonMultiplier))
	if effect.has("firstChargeTurn") and (unit.is_empty() or unit.chargeSkill == effect.chargeSkill):
		var mult: float = effect.chargePowerMultiplier
		if mult >= 1.0:
			parts.append("第 %d 轮蓄力，雷伤提高 +%s" % [effect.firstChargeTurn, Benefits.percent(mult - 1.0)])
		else:
			parts.append("第 %d 轮蓄力，雷伤降低 %s" % [effect.firstChargeTurn, Benefits.percent(1.0 - mult)])
	return "" if parts.is_empty() else "%s · %s" % [effect.name, "，".join(parts)]
