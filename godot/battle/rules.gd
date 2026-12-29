extends RefCounted
## 一场战斗的状态机。外层传入数据和推导函数，无场景树、文件或宿主引用。
## 布阵 ｜ 轮次结算 → 敌方思考或等候玩家 → 起手 → 伤害结算 → 收势 ｜ 胜负。

const Field = preload("res://battle/domain/field.gd")
const Events = preload("res://battle/domain/events.gd")
const Turns = preload("res://battle/domain/turns.gd")
const Resolution = preload("res://battle/domain/resolution.gd")
const Tactics = preload("res://battle/domain/tactics.gd")
const Plan = preload("res://battle/domain/encounter_plan.gd")
const WINDUP_MS := 460
const RECOVERY_MS := 860
const CATEGORIES = {
	"sword": "剑法", "blade": "刀法", "spear": "枪戟", "fist": "拳掌",
	"dart": "暗器", "medical": "医术", "mechanism": "机关", "poison": "毒术", "formation": "阵法"
}

var encounter: Dictionary
var field: Field
var tactics: Tactics
var events := Events.new()
var units: Dictionary:
	get: return field.units
var phase := "prep"
var round_no := 0
var order: Array = []
var _round_order: Array = []
var active: Dictionary = {}
var selected := ""
var resting := false
var victory := false
var wait_ms := 0

var _skills: Dictionary
var _levels: Dictionary
var _turns: Turns
var _resolution: Resolution
var _cast_point: Vector2i
var _dice := RandomNumberGenerator.new()
var _closed_round := 0


func _init(catalog: Dictionary, encounter_id: String, party: Array, formation_ids: Array,
		skill_levels: Dictionary, derive: Callable, scale: Callable, flags: Dictionary,
		preparations: Dictionary, food: Array) -> void:
	encounter = Plan.prepare(catalog.ENCOUNTERS[encounter_id], flags, catalog.BATTLE_TUNING)
	_skills = catalog.SKILLS
	_levels = skill_levels.duplicate()
	_dice.randomize()
	field = Field.new(catalog, encounter, party, formation_ids, derive, events)
	tactics = Tactics.new(field, events, encounter, flags, preparations, food, _dice)
	_turns = Turns.new(field, events, _skills, tactics)
	_resolution = Resolution.new(field, events, _dice, scale, tactics)


func available_targets(caster: Dictionary, skill: Dictionary) -> Array:
	return field.available_targets(caster, skill)


## 出招后 selected 仍供动作和特效读取，只有等待己方确认时才占用选人操作。
func aiming() -> bool:
	return phase == "player" and not selected.is_empty()


func can_inspect() -> bool:
	return phase != "result" and not aiming()


## 本轮次序在轮初锁定。回合中破阵只改变实时面板与下一轮排队，阵亡者从头像栏移除。
func round_order() -> Array:
	return _round_order.filter(func(u): return u.hp > 0)


func preview(id: String) -> void:
	if phase == "prep" and id in field.unlocked:
		field.preview_id = "" if field.preview_id == id else id
		events.message("sound", "click")


func auto_align() -> bool:
	return phase == "prep" and field.auto_align()


func move_player(unit: Dictionary, dest: Vector2i) -> bool:
	return phase == "prep" and field.move_player(unit, dest)


func level(caster: Dictionary, skill_id: String) -> int:
	return _levels.get(skill_id, 1) if caster.side == "player" else 1


func _set_phase(new_phase: String, ms := 0) -> void:
	phase = new_phase
	wait_ms = ms


func begin() -> void:
	if phase != "prep":
		return
	field.preview_id = ""
	events.message("sound", "arrayActivate")
	tactics.apply()
	_next_turn()


## 每次只结算一个时间点。玩家选招和战前布阵均不会随时间自动推进。
func advance() -> void:
	match phase:
		"enemy":
			_enemy_turn()
		"windup":
			_resolution.resolve(active, _skills[selected], level(active, selected), _cast_point)
			_set_phase("cooldown", RECOVERY_MS)
		"cooldown":
			_next_turn()


func _check_end() -> bool:
	var allies: bool = units.player.any(func(u): return u.hp > 0)
	var foes: bool = units.enemy.any(func(u): return u.hp > 0)
	var held := allies and tactics.hold_rounds > 0 and _closed_round >= tactics.hold_rounds
	# 等完整一招（含反击、反震与回生）结算后再看荣誉退敌，敌我俱倒仍按败退。
	if allies and foes and not held and not tactics.repelled():
		return false
	victory = allies and (held or not foes or tactics.repelled())
	tactics.finish(victory, held)
	_set_phase("result")
	if victory:
		events.message("sound", "victory")
	return true


func _next_turn() -> void:
	resting = false
	# 队尾已阵亡的旧单位不占行动权。只剩空位时，增援从下一轮参与正常轻功排序。
	while not order.is_empty() and order[0].hp <= 0:
		order.pop_front()
	for recruit in tactics.fill_vacancies():
		if not order.is_empty():
			_round_order.append(recruit)
			order.append(recruit)
	if _check_end():
		return
	selected = ""
	if order.is_empty():
		if _closed_round < round_no:
			_closed_round = round_no
			if tactics.end_round():
				_set_phase("cooldown", 520)
				return
			if _check_end():
				return
		round_no += 1
		tactics.on_round(round_no)
		_round_order = field.initiative()
		order = _round_order.duplicate()
		if round_no == 1:
			var foe: String = "阵法暂封" if field.enemy_suppressed else field.formations.enemy.get("name", "散阵")
			events.message("log", "正式交锋 · %s 对 %s" % [field.formations.player.get("name", "散阵"), foe], "gold")
		events.message("log", "第 %d 回合" % round_no, "round")
	active = order.pop_front()
	var skipped_ms := _turns.tick(active)
	if skipped_ms or tactics.repelled():
		# 毒发、灼伤可能致命或触发荣誉退敌。先留出受击表现，再判战果，绝不再发招。
		var delay := RECOVERY_MS if active.hp <= 0 else maxi(skipped_ms, WINDUP_MS)
		_set_phase("cooldown", delay)
		return
	if active.side == "enemy":
		_set_phase("enemy", 500)
		return
	# 轮到己方时保留空选。点击格子只检视该角色，出招须先明确选中一招。
	_set_phase("player")


func has_affordable_skill() -> bool:
	if phase != "player":
		return false
	for id in active.skills:
		if _skills.has(id) and active.qi >= _skills[id].cost:
			return true
	return false


func cancel_selection() -> bool:
	if phase != "player" or selected.is_empty():
		return false
	selected = ""
	return true


func rest() -> bool:
	if phase != "player" or active.side != "player":
		return false
	_take_rest()
	return true


func rest_gain() -> int:
	return Turns.rest_gain(active) if phase == "player" else 0


func _take_rest() -> void:
	selected = ""
	resting = true
	_turns.rest(active)
	_set_phase("cooldown", 520)


func _enemy_turn() -> void:
	var u := active
	var move := _turns.enemy_move(u, _dice)
	if move.is_empty():
		_set_phase("cooldown", 1)
		return
	if move.get("charge", false):
		u.chargeCount += 1
		u.charging = true
		if u.statuses.get("frenzy", false):
			if not u.frenzyCommitted and u.phaseRule.has("chargeSkill"):
				# 新阶段周期从实际首蓄算起。毒发过线或身中封穴时也不会错开整轮。
				u.chargeFirst = u.actedCount
			u.frenzyCommitted = true
		var name: String = _skills[u.chargeSkill].name
		var shout: String = "%s 蓄力【%s】" % [u.name, name]
		events.message("charge", shout, "red", "蓄力 · " + name)
		events.message("log", shout + "，点穴封招可将其打断！", "red")
		_set_phase("cooldown", 680)
		return
	if move.get("rest", false):
		_take_rest()
		return
	if move.get("release", false):
		u.charging = false
		if u.statuses.get("frenzy", false):
			u.frenzyCommitted = true
	_start_cast(move.skill, move.point)


func select(id: String) -> bool:
	if phase != "player" or id not in active.skills or not _skills.has(id):
		return false
	if selected == id:
		return cancel_selection()
	if active.qi < _skills[id].cost:
		return false
	selected = id
	return true


func cast(side: String, point: Vector2i) -> bool:
	if phase != "player" or selected.is_empty():
		return false
	var skill: Dictionary = _skills[selected]
	if active.qi < skill.cost or selected not in active.skills:
		return false
	if Field.target_side(active, skill) != side:
		events.message("toast", "请选择我方同伴" if skill.targetSide == "ally" else "请选择对方人物")
		return false
	if point not in available_targets(active, skill):
		events.message("toast", "此招无法触及，换一个目标试试。")
		return false
	_start_cast(selected, point)
	return true


func _start_cast(id: String, point: Vector2i) -> void:
	var sk: Dictionary = _skills[id]
	selected = id
	_cast_point = point
	active.qi = clampi(active.qi - sk.cost + Field.recovery(active, sk.get("qiGain", 0)), 0, active.maxQi)
	if active.side == "player":
		var category: String = sk.get("weaponType", "sword")
		active.usedCategories[category] = active.usedCategories.get(category, 0) + 1
	else:
		_turns.enemy_committed(active, id)
	events.cast(sk, point, Field.affected(sk, point))
	_set_phase("windup", WINDUP_MS)


func growth_report() -> Array:
	var report := []
	if victory:
		for u in units.player:
			var best := ""
			var most := 0
			for key in u.usedCategories:
				if u.usedCategories[key] > most:
					best = key
					most = u.usedCategories[key]
			if most:
				report.append({"charId": u.id, "charName": u.name, "cat": best, "label": CATEGORIES.get(best, best)})
	return report
