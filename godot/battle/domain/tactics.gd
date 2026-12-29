extends RefCounted
## 战备、夜雾和剧情状态只影响本场副本。消耗与存档在剧情结算时统一处理。

const Events = preload("res://battle/domain/events.gd")
const Field = preload("res://battle/domain/field.gd")
const Modifiers = preload("res://battle/domain/modifiers.gd")
const Benefits = preload("res://core/benefits.gd")
const Conditions = preload("res://battle/domain/conditions.gd")
const DuelDeeds = preload("res://battle/domain/duel_deeds.gd")
const ALARM_NOTICE := "警锣已传进大营。稳住阵脚，击退拦路的巡哨。"
const MEDICINE_NAMES := {
	"blood_powder": "止血散", "qi_pill": "回气丸", "antidote_pill": "辟毒丹", "revival_powder": "九转还魂散"
}

var encounter_config: Dictionary
var banners: Array[Dictionary] = []
var details := PackedStringArray()
var medicines := PackedStringArray()
var used_revival := false
var alarm_raised := false
var hold_rounds := 0
var silent_rounds := 0
var defeat_target := ""
var deeds: DuelDeeds

var _field: Field
var _events: Events
var _modifiers: Modifiers
var _medicines: Dictionary
var _id: String
var _plan: Dictionary
var _dice: RandomNumberGenerator
var _number := 0
var _reinforcements := 0
var _next_id := 0
var _heroic := false
var _commander_fell := false
var _blood := false
var _start_qi := 0
var _antidote := false
var _revival := false


func _init(field: Field, events: Events, encounter: Dictionary, flags: Dictionary,
		items: Dictionary, food: Array, dice: RandomNumberGenerator) -> void:
	_field = field
	_events = events
	_id = encounter.id
	deeds = DuelDeeds.new(_id)
	_plan = encounter
	_dice = dice
	encounter_config = field.tuning.encounters.get(_id, {})
	hold_rounds = encounter.get("holdRounds", 0)
	silent_rounds = encounter.get("silentRounds", encounter_config.get("silentRounds", 0))
	# 巡哨敲过的锣不会随撤阵消失。重返本战时只交代既有军情，不重开倒数或叠加处罚。
	alarm_raised = _id == "t1_night_scout" and flags.get("FLAG_T1_ALARM_RAISED", false)
	_medicines = field.tuning.medicines
	_modifiers = Modifiers.new(field, encounter, flags, food)
	if _modifiers.enemy_suppressed(1):
		# 兵符、检视中的有效轻功与会心、初盾都应与首轮同源，不能只隐藏阵眼。
		_field.enemy_suppressed = true
		_field.refresh_formations()
	banners = _modifiers.banners
	details = _modifiers.details
	if alarm_raised:
		_plan.subtitle = ALARM_NOTICE
		banners.append({"text": "巡哨已鸣锣", "warning": true})
		details.append("巡哨先前已经报信。击退他们，仍可继续夜袭。")
	elif silent_rounds:
		banners.append({"text": "%d 回合内拦下巡哨" % silent_rounds, "warning": true})
		details.append("在第 %d 回合结束前击退巡哨，否则对方将鸣锣示警。" % silent_rounds)
	if hold_rounds:
		banners.append({"text": "坚守 %d 回合" % hold_rounds, "warning": true})
		details.append("撑过第 %d 回合，仍有一人站立即可脱险。提前退敌同样获胜。" % hold_rounds)
	if encounter.has("defeatTarget"):
		var commander := _field.by_id(encounter.defeatTarget)
		if not commander.is_empty():
			defeat_target = commander.name.get_slice("·", 1).strip_edges()
			if defeat_target.is_empty():
				defeat_target = commander.name
			banners.append({"text": "击溃" + defeat_target, "warning": true})
			details.append("我方至少一人存活并击溃主将%s，即可获胜，无须追击余部。" % defeat_target)
	if encounter.has("hazard"):
		var trap: Dictionary = encounter.hazard
		details.append("【%s】每轮末我方全体损血 %d。" % [trap.name, trap.damage])
		if trap.has("poisonChance"):
			details.append("每人另有 %s 机会中毒 %d 回合。" % [Benefits.percent(trap.poisonChance), trap.poisonTurns])
	for turn in encounter.get("reinforcementRounds", []):
		details.append("第 %d 回合敌军有增援，满阵时等候补位。" % turn)
	_blood = items.get("blood_powder", false)
	_start_qi = _medicines.qi_pill.startQi if items.get("qi_pill", false) else 0
	_antidote = items.get("antidote_pill", false)
	_revival = items.get("revival_powder", false)
	for id in MEDICINE_NAMES:
		if items.get(id, false):
			medicines.append(MEDICINE_NAMES[id])
			details.append("%s · %s" % [MEDICINE_NAMES[id], Benefits.medicine_description(id, field.tuning)])


func preview(unit: Dictionary) -> Dictionary:
	var projected := _modifiers.preview(unit, _start_qi)
	if projected.side == "player":
		_prepare(projected)
	return projected


func opening_order() -> Array:
	var roster: Array[Dictionary] = []
	for unit in _field.units.player + _field.units.enemy:
		roster.append(preview(unit))
	return _field.initiative_for(roster, _modifiers.opening_priority())


func suppresses_opening_formation() -> bool:
	return _modifiers.enemy_suppressed(1)


func suppression_remaining() -> int:
	return maxi(0, _modifiers.suppression_turns - maxi(1, _number) + 1)


func _prepare(hero: Dictionary) -> void:
	if _blood:
		hero.regenPct += _medicines.blood_powder.hpRegenPct
	if _antidote:
		hero.poisonScale = _medicines.antidote_pill.poisonMultiplier


func apply() -> void:
	for hero in _field.units.player:
		_prepare(hero)
	for note in details:
		_events.message("log", note, "gold")
	if not medicines.is_empty():
		_events.message("log", "随军药囊 · " + "、".join(medicines), "jade")
	_events.message("opening", _id)


func on_round(number: int) -> void:
	_number = number
	if number in _plan.get("reinforcementRounds", []):
		_reinforcements += 1
		_events.message("log", "营外响起脚步声，敌援军赶到了！", "red")
		fill_vacancies()
	_modifiers.apply_round(number, _start_qi)
	var song: Dictionary = _plan.get("inspiration", {})
	if not song.is_empty() and number % song.period == 0:
		for member in _field.units.player:
			if member.hp > 0:
				var buff: Dictionary = _field.skills[song.skill].attrBuff
				Conditions.assign(member, "attr_buff", buff.turns, buff)
				Conditions.rebuild(member, _field.tuning)
		_events.message("log", "古筑一响，悲歌振奋全军。", "gold")
		_events.message("sound", "zhu_rally")
		_events.message("toast", "燕赵悲歌，壮我侠心！")
	if not alarm_raised and silent_rounds > 0 and number == silent_rounds + 1:
		alarm_raised = true
		_plan.subtitle = ALARM_NOTICE
		_events.message("sound", "SFX_ALARM_GONG")
		_events.message("toast", "巡哨鸣锣，已惊动大营！")
		_events.message("log", "未能在 %d 回合内拦住巡哨，警锣惊动了大营！" % silent_rounds, "red")


func fill_vacancies() -> Array[Dictionary]:
	var added: Array[Dictionary] = []
	while _reinforcements > 0:
		var id := "%s_%d" % [_plan.reinforcement.id, _next_id + 1]
		var recruit := _field.reinforce(_plan.reinforcement, id)
		if recruit.is_empty():
			break
		_next_id += 1
		_reinforcements -= 1
		_modifiers.apply_reinforcement(recruit, _number)
		_events.message("log", "%s 赶入阵中！" % recruit.name, "red")
		_events.message("toast", "敌援入阵 · " + str(recruit.name))
		added.append(recruit)
	return added


## 环境毒雾在整轮结束时只计一次，不随任一角色的轻功、封招或出手次数改变。
func end_round() -> bool:
	var hit := false
	var total_lost := 0
	for hero in _field.units.player:
		if hero.hp <= 0 or hero.roundEndDamage <= 0:
			continue
		var amount := floori(hero.roundEndDamage * hero.antidoteScale)
		var loss := damage(hero, amount)
		total_lost += loss
		_events.reaction(hero, "mist")
		_events.float_text(hero, "雾 -%d" % loss, "purple", true)
		hit = true
	if hit:
		_events.message("log", "紫烟弥漫，毒雾侵蚀我方全体，合计损血 %d！" % total_lost,
				"purple", "毒雾 · 损血 %d" % total_lost)
	if _plan.has("hazard"):
		_hazard(_plan.hazard)
		hit = true
	if hit:
		_field.refresh_formations(true)
	return hit


func _hazard(trap: Dictionary) -> void:
	var losses := PackedStringArray()
	var total_lost := 0
	for unit in _field.units.player:
		if unit.hp <= 0:
			continue
		var loss := damage(unit, trap.damage)
		total_lost += loss
		_events.reaction(unit, "hazard")
		_events.float_text(unit, "%s -%d" % [trap.name, loss], "red", true)
		losses.append("%s -%d" % [unit.name, loss])
		if unit.hp > 0 and trap.has("poisonChance") and _dice.randf() < trap.poisonChance:
			unit.statuses.poison = trap.poisonTurns
			unit.poisonDmg = maxi(unit.poisonDmg, Benefits.poison_tick(trap.poisonArt, unit, _field.tuning))
			_events.float_text(unit, "中毒", "purple")
			_events.message("log", "%s 中毒 %d 回合" % [unit.name, trap.poisonTurns], "purple")
	_events.message("log", "【%s】%s" % [trap.name, "、".join(losses)],
			"red", "%s · 损血 %d" % [trap.name, total_lost])


static func poison_damage(u: Dictionary, key := "poison") -> int:
	var tick: int = u.poisonDmg if key == "poison" else u.payload.get(key, {}).get("tickDamage", 0)
	return floori(tick * u.antidoteScale * u.poisonScale * u.wardMultiplier)


## 直伤、反击、毒发、灼烧和碰撞共享濒死结算。全队只可回生一次，先于阵法重算。
func damage(unit: Dictionary, amount: int) -> int:
	if unit.hp <= 0 or amount <= 0:
		return 0
	# 战报记实际气血损失。还魂另记回复，避免把过量伤害或复活值混进受击数字。
	var loss := mini(unit.hp, amount)
	unit.hp -= loss
	if unit.hp == 0 and unit.side == "player" and _revival and not used_revival:
		used_revival = true
		unit.hp = maxi(1, roundi(unit.maxHp * _medicines.revival_powder.hpRatio))
		_events.float_text(unit, "还魂 +%d" % unit.hp, "jade")
		_events.message("log", "九转还魂散救回 %s，恢复 %d 点气血" % [unit.name, unit.hp], "jade")
		_events.message("sound", "heal")
	_events.message("defeated" if unit.hp == 0 else "wounded", unit.id)
	if unit.hp == 0 and unit.id == _plan.get("defeatTarget", ""):
		_commander_fell = true
	if _plan.has("heroicGoal"):
		var goal: Dictionary = _plan.heroicGoal
		if not _heroic and unit.id == goal.target and unit.hp * 100 < unit.maxHp * goal.belowPct and _number <= goal.byRound:
			_heroic = true
			_events.message("log", "吕布气血已不足一半，赤兔收势！", "gold")
	_apply_phase(unit)
	if unit.id == "zl_boss" and unit.hp > 0 and unit.hp * 100 < unit.maxHp * encounter_config.rageBelowPct:
		if not unit.statuses.has("frenzy"):
			unit.statuses.frenzy = true
			_events.message("frenzy", unit.id)
	return loss


func _apply_phase(u: Dictionary) -> void:
	var rule: Dictionary = u.phaseRule
	if u.hp <= 0 or rule.is_empty() or u.statuses.has("frenzy") or u.hp * 100 >= u.maxHp * rule.belowPct:
		return
	u.statuses.frenzy = true
	if rule.has("chargeSkill"):
		u.chargeSkill = rule.chargeSkill
		u.chargeEvery = rule.get("period", 3)
		u.chargeFirst = u.actedCount + 1
	if rule.has("grantBuff"):
		var buff: Dictionary = _field.skills[rule.grantBuff].attrBuff
		Conditions.assign(u, "attr_buff", buff.turns, buff)
		Conditions.rebuild(u, _field.tuning)
		_events.float_text(u, buff.label, "gold")
		_events.message("log", "%s 催动【%s】，持续 %d 回合。" % [u.name, _field.skills[rule.grantBuff].name, buff.turns], "gold")
	_events.message("frenzy", u.id)
	_events.message("log", "【%s】气势突变，当心下一招！" % u.name, "red")


func repelled() -> bool:
	return _heroic or _commander_fell


func finish(win: bool, held: bool) -> void:
	if not win:
		return
	if held:
		_plan.held = true
		_events.message("log", "已守满 %d 回合，众人脱险！" % hold_rounds, "gold")
	if _commander_fell:
		_plan.leaderDefeated = true
		_events.message("log", "%s战败，余部退散！" % defeat_target, "gold")
	if _heroic and not _plan.get("heroic", false):
		_plan.heroic = true
		var loot: Dictionary = _plan.heroicGoal.rewards
		_plan.rewards.exp = _plan.rewards.get("exp", 0) + loot.exp
		_plan.rewards.dropEquip = loot.dropEquip
		_events.message("log", "敢撼温侯 · 一战成名！", "gold")


static func should_charge(u: Dictionary) -> bool:
	if u.chargeEvery <= 0 or u.actedCount < u.chargeFirst:
		return false
	return (u.actedCount - u.chargeFirst) % u.chargeEvery == 0


## 仅上报实际战果。阵中撤退时即使已经满足隐藏条件，也没有可领取的战利品。
func report(round_no: int, won: bool) -> Dictionary:
	var result := {
		"id": _id, "roundCount": round_no, "alarmRaised": alarm_raised,
		"usedRevival": used_revival, "rewards": {},
	}
	if won:
		result.rewards = _plan.rewards.duplicate(true)
		deeds.tell(result)
		for field in ["held", "heroic", "leaderDefeated"]:
			if _plan.get(field, false):
				result[field] = true
	return result
