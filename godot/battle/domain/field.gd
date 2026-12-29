extends RefCounted
## 双方逻辑棋盘。零列始终靠前，行号从上到下。左右镜像由绘制层处理。

const Units = preload("res://battle/domain/units.gd")
const Events = preload("res://battle/domain/events.gd")
const FormationMath = preload("res://core/formation_math.gd")
const ROW_ORDER = [[0, 1, 2], [1, 0, 2], [2, 1, 0]]

var units := {"player": [], "enemy": []}
var unlocked: Array
var formations := {"player": {}, "enemy": {}}
var broken := {"player": false, "enemy": false}
var preview_id := ""
var priority_side := ""
var enemy_suppressed := false
var tuning: Dictionary
var skills: Dictionary
var _catalog: Array
var _enemy_formation: Variant
var _enemy_slots: Array
var _enemy_bonuses: Dictionary
var _events: Events


func _init(catalog: Dictionary, encounter: Dictionary, party: Array, formation_ids: Array,
		derive: Callable, events: Events) -> void:
	_events = events
	tuning = catalog.BATTLE_TUNING
	skills = catalog.SKILLS
	_catalog = catalog.FORMATIONS
	# 显式 null 为散阵。旧演武数据缺省时仍沿用阵法表优先级。
	_enemy_formation = encounter.get("enemyFormation", "auto")
	_enemy_slots = encounter.get("enemySlots", [])
	_enemy_bonuses = encounter.get("bonusOverride", {})
	unlocked = []
	for id in formation_ids:
		var candidate := formation_by_id(id)
		if not candidate.is_empty() and not candidate.get("enemyOnly", false) and id not in unlocked:
			unlocked.append(id)
	_seat_party(party, catalog, derive, encounter.get("captions", {}))
	for template in encounter.enemies:
		units.enemy.append(Units.enemy(template, tuning))
	if units.player.size() < 3 and "liangyi" in unlocked:
		preview_id = "liangyi"
	else:
		for id in unlocked:
			if id != "liangyi":
				preview_id = id
				break
		if preview_id.is_empty() and not unlocked.is_empty():
			preview_id = unlocked[0]
	refresh_formations()
	if units.player.size() == 5 and not formations.player.is_empty():
		preview_id = formations.player.id


## 换入候阵同伴或临时助战时，两个有效的个人站位可能重复。
## 优先保护手动调整过的站位，再分配其余默认位置。最后才替冲突者找同列近位。
## 不改变出战名单的先后次序，自动补位也不写回永久站位。
func _seat_party(party: Array, catalog: Dictionary, derive: Callable, captions: Dictionary) -> void:
	var changed := []
	var standard := []
	var templates: Dictionary = catalog.CHARACTER_TEMPLATES
	for ch in party.slice(0, 5):
		var unit := Units.player(ch, derive.call(ch), catalog.NEIGONG, captions.get(ch.id, {}))
		units.player.append(unit)
		var original: Dictionary = templates.get(ch.id, {}).get("defaultPos", {})
		if not original.is_empty() and inside(coord(unit)) and coord(unit) != coord(original):
			changed.append(unit)
		else:
			standard.append(unit)
	var occupied := {}
	var waiting := []
	for unit in changed + standard:
		var point := coord(unit)
		if occupied.has(point) or not inside(point):
			waiting.append(unit)
		else:
			occupied[point] = true
	for unit in waiting:
		var desired := coord(unit).clamp(Vector2i.ZERO, Vector2i(2, 2))
		var free := _first_open(occupied, ROW_ORDER[desired.x], ROW_ORDER[desired.y])
		_move(unit, free)
		occupied[free] = true


static func coord(unit: Dictionary) -> Vector2i:
	return Vector2i(unit.col, unit.row)


## 散气只削减本应获得的回气。手动调息另走独立指令，固定恢复两点。
static func recovery(unit: Dictionary, nominal: int) -> int:
	return maxi(0, nominal + unit.qiGainDelta) if nominal > 0 else 0


static func inside(pt: Vector2i) -> bool:
	return pt.x >= 0 and pt.x < 3 and pt.y >= 0 and pt.y < 3


static func _move(unit: Dictionary, pt: Vector2i) -> void:
	unit.col = pt.x
	unit.row = pt.y


static func target_side(caster: Dictionary, skill: Dictionary) -> String:
	if skill.targetSide == "ally":
		return caster.side
	return "enemy" if caster.side == "player" else "player"


func occupant(side: String, pt: Vector2i) -> Dictionary:
	for unit in units[side]:
		if unit.hp > 0 and coord(unit) == pt:
			return unit
	return {}


func by_id(id: String) -> Dictionary:
	for side in units:
		for unit in units[side]:
			if unit.id == id:
				return unit
	return {}


func available_targets(caster: Dictionary, skill: Dictionary) -> Array:
	if skill.shape == "ally_self" or skill.get("targetPolicy") == "caster":
		return [coord(caster)]
	var side := target_side(caster, skill)
	if skill.targetSide == "ally" or skill.shape in ["snipe_back", "enemy_all"]:
		var legal := []
		var least := 2147483647
		for u in units[side]:
			if u.hp > 0:
				legal.append(coord(u))
				least = mini(least, u.hp)
		if skill.get("targetPolicy") == "lowest_hp":
			return legal.filter(func(point): return occupant(side, point).hp == least)
		if not legal.is_empty() and skill.get("targetPolicy") == "rearmost":
			legal.sort_custom(func(a, b): return a.x > b.x)
			var last_col: int = legal[0].x
			return legal.filter(func(point): return point.x == last_col)
		return legal
	for row in ROW_ORDER[caster.row]:
		for col in range(3):
			var point := Vector2i(col, row)
			if not occupant(side, point).is_empty():
				return [point]
	return []


static func affected(skill: Dictionary, pt: Vector2i) -> Array:
	match skill.shape:
		"ally_all", "enemy_all":
			var all := []
			for row in range(3):
				for col in range(3):
					all.append(Vector2i(col, row))
			return all
		"pierce_row":
			return [Vector2i(0, pt.y), Vector2i(1, pt.y), Vector2i(2, pt.y)]
		"sweep_col", "ally_col":
			return [Vector2i(pt.x, 0), Vector2i(pt.x, 1), Vector2i(pt.x, 2)]
		"t_shape", "cross":
			var points := [pt, pt + Vector2i.UP, pt + Vector2i.DOWN]
			if skill.shape == "cross":
				points.append(pt + Vector2i.LEFT)
			points.append(pt + Vector2i.RIGHT)
			return points.filter(inside)
		_:
			return [pt]


func formation_by_id(id: String) -> Dictionary:
	for form in _catalog:
		if form.id == id:
			return form
	return {}


func preview_formation() -> Dictionary:
	return formation_by_id(preview_id) if not preview_id.is_empty() else formations.player


func filled_slots(side: String, form: Dictionary) -> int:
	var filled := 0
	for slot in form.get("slots", []):
		if not occupant(side, coord(slot)).is_empty():
			filled += 1
	return filled


func detect_formation(side: String) -> Dictionary:
	if side == "enemy" and (enemy_suppressed or _enemy_formation == null):
		return {}
	# 五人阵先于与其共享阵眼的三人阵。剧情敌军只采用本场指定的阵图。
	for form in _catalog:
		if side == "player" and (form.id not in unlocked or form.get("enemyOnly", false)):
			continue
		if side == "enemy" and _enemy_formation == "auto" and form.get("enemyOnly", false):
			continue
		if side == "enemy" and _enemy_formation != "auto" and form.id != _enemy_formation:
			continue
		var seats: Array = _enemy_slots if side == "enemy" and not _enemy_slots.is_empty() else form.slots
		if filled_slots(side, {"slots": seats}) != seats.size():
			continue
		var art := 0
		for u in units[side]:
			if u.hp > 0:
				art = maxi(art, u.arts.get("formation", 0))
		var active_form: Dictionary
		if side == "enemy" and not _enemy_bonuses.is_empty():
			# 草营火势表直接规定最后的阵法减伤与初始盾，不能再次放大。
			active_form = form.duplicate(true)
			active_form.resonanceArt = art
			active_form.bonuses = _enemy_bonuses.duplicate()
			active_form.resonancePct = 100
		else:
			active_form = FormationMath.amplify(form, art, tuning.formation)
		if side == "enemy" and not _enemy_slots.is_empty():
			active_form.slots = seats.duplicate(true)
		return active_form
	return {}


func refresh_formations(announce := false) -> void:
	for side in ["enemy", "player"]:
		var prev: Dictionary = formations[side]
		var current := detect_formation(side)
		formations[side] = current
		if not current.is_empty():
			broken[side] = false
			if announce and not prev.is_empty() and prev.id != current.id:
				var camp := "敌方" if side == "enemy" else "我方"
				_events.message("log", "%s【%s】阵眼失守，余部改结【%s】。" % [camp, prev.name, current.name],
					"gold", "%s转入%s" % [camp, current.name])
		elif announce and not prev.is_empty():
			broken[side] = true
			var who := "敌方" if side == "enemy" else "我方"
			var tone := "gold" if side == "enemy" else "red"
			_events.message("sound", "arrayBreak")
			_events.formation_loss(side, prev.id)
			_events.message("break", "%s【%s】瓦解" % [who, prev.name], tone)
			_events.message("log", "%s【%s】阵眼失守，阵法已破！" % [who, prev.name], tone)


func _first_open(used: Dictionary, columns: Array, rows := [0, 1, 2]) -> Vector2i:
	for col in columns:
		for row in rows:
			var pt := Vector2i(col, row)
			if not used.has(pt):
				return pt
	return Vector2i(-1, -1)


## 五人选三才时，若把最后两人全塞进中列就会误成八门。保留表序判阵，
## 只在分配阵外队员时，优先避开能意外补齐更高优先级阵法的位置。
func _extra_slot(used: Dictionary, wanted: String) -> Vector2i:
	var columns := [1, 2, 0]
	if units.player.size() == 5:
		for col in columns:
			for row in 3:
				var point := Vector2i(col, row)
				if not used.has(point) and not _supersedes(used, point, wanted):
					return point
	return _first_open(used, columns)


func _supersedes(used: Dictionary, point: Vector2i, wanted: String) -> bool:
	for f in _catalog:
		if f.id == wanted:
			break
		if f.id in unlocked and f.slots.all(func(s): return coord(s) == point or used.has(coord(s))):
			return true
	return false


## 增援只接替空缺。倒下的旧单位可在演出队列里收势，不会再被挑作目标。
func reinforce(template: Dictionary, id: String) -> Dictionary:
	var occupied := {}
	var fallen: Dictionary = {}
	for unit in units.enemy:
		if unit.hp > 0:
			occupied[coord(unit)] = true
		elif fallen.is_empty():
			fallen = unit
	if occupied.size() >= 5:
		return {}
	var u := Units.enemy(template, tuning)
	u.id = id
	if occupied.has(coord(u)):
		_move(u, _first_open(occupied, [0, 1, 2]))
	if not fallen.is_empty():
		units.enemy.erase(fallen)
	units.enemy.append(u)
	refresh_formations()
	return u


func move_player(unit: Dictionary, dest: Vector2i) -> bool:
	if not inside(dest) or unit not in units.player or coord(unit) == dest:
		return false
	var other := occupant("player", dest)
	if not other.is_empty():
		_move(other, coord(unit))
		_events.remember(other)
	_move(unit, dest)
	_events.remember(unit)
	var previous_id: String = formations.player.get("id", "")
	refresh_formations()
	if not formations.player.is_empty() and formations.player.id != previous_id:
		_events.message("sound", "arrayActivate")
		_events.message("toast", "阵法激活 · %s  共鸣 %d%%" % [formations.player.name, formations.player.resonancePct])
	else:
		_events.message("sound", "click")
	return true


## 布阵历史中的一次换位可能牵涉五人。先查齐整套格位，再一次性落子判阵。
## 不广播中间状态，也不重复发放落位事件。
func restore_deployment(seats: Dictionary, diagram: String) -> bool:
	if seats.size() != units.player.size() or (not diagram.is_empty() and diagram not in unlocked):
		return false
	var occupied := {}
	for unit in units.player:
		var point: Vector2i = seats.get(unit.id, Vector2i(-1, -1))
		if not inside(point) or occupied.has(point):
			return false
		occupied[point] = true
	for unit in units.player:
		_move(unit, seats[unit.id])
	preview_id = diagram
	refresh_formations()
	return true


func auto_align() -> bool:
	var form := preview_formation()
	if form.is_empty():
		for f in _catalog:
			if f.id in unlocked and f.slots.size() <= units.player.size():
				form = f
				break
	if form.is_empty():
		return false
	if units.player.size() < form.slots.size():
		_events.message("toast", "【%s】须有 %d 名侠客。眼下仅 %d 人，可先用两仪剑阵。" % [form.name, form.slots.size(), units.player.size()])
		return false
	var slots: Array = form.slots.duplicate()
	slots.sort_custom(func(a, b): return a.row < b.row if a.col == b.col else a.col < b.col)
	var ranked: Array = units.player.duplicate()
	ranked.sort_custom(func(a, b):
		if a.attrs.con == b.attrs.con:
			return units.player.find(a) < units.player.find(b)
		return a.attrs.con > b.attrs.con
	)
	var used := {}
	for i in range(ranked.size()):
		var point := coord(slots[i]) if i < slots.size() else _extra_slot(used, form.id)
		# 未移动者保留原队伍站位。重复入阵不能把临时补位写回名册或截断重做。
		if coord(ranked[i]) != point:
			_move(ranked[i], point)
			_events.remember(ranked[i])
		used[point] = true
	refresh_formations()
	_events.message("sound", "arrayActivate")
	_events.message("toast", "众侠就位 · %s" % formations.player.name)
	return true


func bonus(side: String, key: String):
	return formations[side].get("bonuses", {}).get(key, 0)


func speed(unit: Dictionary) -> int:
	return roundi(unit.spd + unit.speedDelta + bonus(unit.side, "speedFlat"))


func critical_rate(unit: Dictionary) -> float:
	var config: Dictionary = tuning.attributes
	return clampf(unit.critRate + unit.critBonus + bonus(unit.side, "critRate"), config.critMin, config.critMax)


## 数值展示和实战共用当前阵效及临时状态。招式自身的会心、穿透等另在命中时读取。
func attack_multiplier(unit: Dictionary) -> float:
	return 1.0 + bonus(unit.side, "atkPct") + unit.attackBonus


func mitigation(unit: Dictionary) -> float:
	var reduction: float = bonus(unit.side, "dmgReduce") + unit.extraReduction + unit.protection
	if unit.col == 0:
		reduction += unit.frontDmgReduce
	return minf(tuning.damage.reductionCap, reduction)


static func dodge_rate(unit: Dictionary) -> float:
	if unit.statuses.get("evade", 0) > 0:
		return maxf(unit.dodgeRate, unit.evadeStanceRate)
	return unit.dodgeRate


func initiative() -> Array:
	return initiative_for(units.player + units.enemy, priority_side)


## 布阵传首轮投影，实战传实际单位。仅对存活者的新列表排序，不重排棋盘与队员名册。
func initiative_for(roster: Array, priority: String) -> Array:
	var alive: Array = roster.filter(func(u): return u.hp > 0)
	alive.sort_custom(func(a, b):
		if not priority.is_empty() and a.side != b.side:
			return a.side == priority
		if speed(a) == speed(b):
			return roster.find(a) < roster.find(b)
		return speed(a) > speed(b)
	)
	return alive
