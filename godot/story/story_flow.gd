extends RefCounted
## 剧情与宿主间唯一的流程适配层。场景看不到节点、窗口、磁盘与输入系统。
## 存档可能在标题页被整份替换，因此绝不能缓存旧 state 的引用。

const Book = preload("res://story/dialogue_book.gd")
const Rewards = preload("res://story/rewards.gd")
const Evidence = preload("res://story/evidence.gd")
const Leads = preload("res://story/leads.gd")
const PatrolPause = preload("res://story/patrol_pause.gd")
const Regions = preload("res://core/region_catalog.gd")
const Preparations = preload("res://story/preparations.gd")
const Recon = preload("res://core/recon_progress.gd")
const DiningEffects = preload("res://dining/effects.gd")
const Stock = preload("res://dining/stock.gd")
const Lineup = preload("res://menus/domain/lineup.gd")
const ALERTS := {"t0_ambush": DiningEffects.WEST, "t1_night_scout": DiningEffects.VAT}
const ALERT_DEFERRED := "FLAG_DINING_ALARM_DEFERRED"

signal interrupted(encounter_id: String, withdrew: bool)

var patrol := PatrolPause.new()
var state: Dictionary:
	get:
		return _port.state
var db: Dictionary:
	get:
		return _port.db
var pending: String:
	get:
		return String(state.get("pendingStory", ""))
var in_battle: bool:
	get:
		return _in_battle

var _port
var _book: Book
var _in_battle := false
var _ticket := 0
var _deployed: Array = []
var _entry_seats := {}
var _heard_intros := {}


func _init(port) -> void:
	_port = port
	_book = Book.new(port.db)
	Evidence.begin_session(state)


func dispose() -> void:
	_in_battle = false
	_ticket += 1
	_deployed.clear()
	_entry_seats.clear()
	_heard_intros.clear()
	_book = null
	_port = null


func has_flag(key: String) -> bool:
	return bool(state.worldFlags.get(key, false))


## 只问已被舆图记下的实见对象。角色列表与同一地区是否走访过是两件事。
func seen(map_id: String, actor_id: String) -> bool:
	return actor_id in state.get("exploration", {}).get(map_id, {}).get("actors", [])


func mark(key: String) -> void:
	var flags: Dictionary = state.worldFlags
	flags[key] = true
	Evidence.record(state, key)
	Leads.note(state, key)


func discover(key: String, message: String) -> void:
	mark(key)
	save()
	bubble(message)


func claim_delayed_prize(id: String) -> void:
	var loot: Dictionary = _port.db.ENCOUNTERS[id].rewards.duplicate()
	loot.erase("exp")
	loot.erase("silver")
	Rewards.grant(state, _port.db, loot)


func member(member_id: String) -> Dictionary:
	return _port.member(member_id)


func stats(member_id: String) -> Dictionary:
	var actor := member(member_id)
	return {} if actor.is_empty() else _port.stats(actor)


func region_name(map_id: String) -> String:
	return Regions.display_name(db.MAPS[map_id], state)


## 异地任务只提示行脚图上的地名。当地的物件、走法和落脚格仍须亲自查找。
func regional_hint(map_id: String, hint: String) -> String:
	if map_id.is_empty() or map_id == state.currentMapId or not db.MAPS.has(map_id):
		return hint
	return "M 行脚图　%s\n%s" % [region_name(map_id), hint]


func medicine(member_id: String) -> int:
	var person := member(member_id)
	return int(_port.stats(person).arts.medical) if not person.is_empty() else 30


func recruit(member_id: String, skills: Array) -> void:
	Rewards.recruit(state, _port.db, member_id, skills)


func talk(scene: Dictionary, done: Callable = Callable(), values: Dictionary = {}) -> void:
	_port.dialogue(_book.steps(scene, values), done)


## 仅供台词固定、无选项的强制接敌段使用。初见完整演出，同次行程重试只重放
## 末句与其原拍号的拔刀动作。换一份行程或重读始终有机会重听。
func encounter_intro(scene: Dictionary, done: Callable) -> void:
	var key: String = scene.encounter
	var first := int(scene.lines.size()) - 1 if _heard_intros.has(key) else 0
	_heard_intros[key] = true
	_port.dialogue(_book.steps(scene, {}, first), done)


func offer(scene: Dictionary, actions: Array, values: Dictionary = {}) -> void:
	_port.dialogue(_book.choice_steps(scene, actions, values))


func reoffer(scene: Dictionary, actions: Array, values: Dictionary = {}) -> void:
	_port.dialogue(_book.choice_steps(scene, actions, values, true))


func present(scene: Dictionary, candidates: Array, select: Callable) -> void:
	var steps := _book.steps(scene)
	var last: Dictionary = steps.back()
	for id in candidates:
		if not Evidence.owns(state, id):
			continue
		var card := Evidence.card(id)
		last.choices.append({
			"label": card.name, "evidence_id": id, "icon_id": card.icon_id, "desc": card.desc,
			"source": card.source, "action": select.bind(id),
		})
	_port.dialogue(steps)


func bubble(text: String) -> void:
	_port.bubble(text)


func refresh() -> void:
	_port.refresh()


func relocate(cell: Vector2i) -> void:
	_port.relocate(cell)


func menu(kind: String, shop_id: String = "") -> void:
	_port.open_menu(kind, shop_id)


func dine(id: String, callback: Callable = Callable()) -> void:
	_port.dine(id, callback if callback.is_valid() else _leave_table)


func _leave_table(_result: Dictionary) -> void:
	pass


func add_item(id: String, count: int = 1) -> void:
	Stock.grant(state, id, count)


func sound(key: String) -> void:
	_port.sound(key)


func ending(ending_id: String) -> void:
	_port.ending(ending_id)


func click() -> void:
	_port.sound("click")


func toast(text: String, celebrate: bool = false) -> void:
	if celebrate:
		_port.sound("levelUp")
	_port.toast(text)


func season_prompt() -> void:
	_port.season_prompt()


func intermission(era: String, title: String, body: String, done: Callable) -> void:
	_port.intermission(era, title, body, done)


func travel(map_id: String, scene: String = "") -> void:
	if not scene.is_empty():
		var current := state
		current.pendingStory = scene
	_port.travel(map_id)


## 奖励、招募、进度和待续台本共用一次落盘，避免读到已领赏却仍能触发旧战斗的状态。
func save(next_scene: String = "") -> void:
	var current := state
	if next_scene.is_empty():
		current.erase("pendingStory")
	else:
		current.pendingStory = next_scene
	_port.refresh()
	_port.save_game(true)


func finish_scene(scene_id: String) -> bool:
	if scene_id.is_empty() or pending != scene_id:
		return false
	save()
	return true


## 进入本段前奖励已经入档。读档只重放对白，结束时消费待续标识。
func aftermath(scene: Dictionary, message: String, celebrate: bool = false, values: Dictionary = {}) -> void:
	talk(scene, _after_dialogue.bind(pending, message, celebrate), values)


func _after_dialogue(scene_id: String, message: String, celebrate: bool) -> void:
	if finish_scene(scene_id) and not message.is_empty():
		toast(message, celebrate)


func finish_chapter(scene_id: String) -> void:
	if finish_scene(scene_id):
		season_prompt()


func victory(encounter: Dictionary, growth: Array, next_scene: String = "") -> void:
	apply_victory(encounter, growth)
	save(next_scene)


## 剧情通常还须在同一笔存档里记录新队友、关卡与下一幕，不在此处单独落盘。
func apply_victory(encounter: Dictionary, growth: Array) -> void:
	Rewards.victory(state, _port.db, encounter, growth, _deployed)


## 饮食先扣物，再交还剧情。若在这两步之间离开游戏，重进时仍应当场应敌。
## 已由玩家撤回布阵的例外，等重新跨入敌人警戒范围再战。
func alarm_waiting(encounter_id: String) -> bool:
	if not ALERTS.has(encounter_id) or has_flag(ALERT_DEFERRED):
		return false
	var effects: Dictionary = state.get("foodEffects", {})
	return effects.get(ALERTS[encounter_id], {}).get("alert", false)


func defer_encounter(encounter_id: String, seats_changed := false) -> void:
	var alarm := alarm_waiting(encounter_id)
	var moving_watch := encounter_id == "t1_night_scout"
	if moving_watch:
		patrol.hold(state)
	if alarm:
		mark(ALERT_DEFERRED)
	interrupted.emit(encounter_id, true)
	if seats_changed or alarm or moving_watch or state.has("retryTrigger"):
		save()


## 手动邀战和演武也允许布阵。只比较常驻队员的入场位置，不带回助战模板或战中位移。
func _company_seats() -> Dictionary:
	var seats := {}
	for person in state.party:
		var cell: Dictionary = person.defaultPos
		seats[person.id] = Vector2i(cell.col, cell.row)
	return seats


## 邀一位援手前，先按战场同一项编队规则告诉玩家谁会暂歇。不动队伍与站位。
func guest_reserve(id: String) -> String:
	var invited := Lineup.with_guest_ids(state, [id], db.CHARACTER_TEMPLATES)
	for actor in Lineup.fighters(state):
		if actor.id not in invited:
			return actor.name
	return ""


## 只有已知整套计划时才显示总数。未曾听说的机关不点名，也不以空栏暗示藏处。
func recon_note(encounter_id: String, label: String, known_total := false) -> String:
	var progress := Recon.summarize(db.ENCOUNTERS[encounter_id], state.worldFlags)
	if progress.total == 0 or (not known_total and progress.count == 0):
		return ""
	if known_total:
		return "%s %d/%d" % [label, progress.count, progress.total]
	return "%s %d 项" % [label, progress.count]


## 临时助阵只克隆来客，原队员保留对本人站位配置的引用。
func fight(encounter_id: String, won: Callable, guests: Array = [], pool: Array = [],
		lost: Callable = Callable(), withdrew: Callable = Callable()) -> void:
	if _in_battle or not pending.is_empty():
		return
	var party := Lineup.with_guests(state, guests, _port.db.CHARACTER_TEMPLATES)
	_deployed = party.map(func(person: Dictionary) -> String: return person.id)
	_entry_seats = {} if withdrew.is_valid() else _company_seats()
	var formations: Array = state.unlockedFormations if pool.is_empty() else pool
	_ticket += 1
	_in_battle = true
	var callback := _settle.bind(_ticket, encounter_id, won, lost, withdrew)
	_port.fight(encounter_id, party, formations.duplicate(), callback)


## 确认页重复触发、旧战斗回调迟到、战前撤退、战败都不能发放奖励。
func _settle(
	win: bool, encounter: Dictionary, retreat: bool, growth: Array,
	ticket: int, encounter_id: String, won: Callable, lost: Callable, withdrew: Callable
) -> void:
	if not _in_battle or ticket != _ticket:
		return
	_in_battle = false
	if encounter.get("id") != encounter_id:
		return
	if retreat:
		if withdrew.is_valid():
			withdrew.call(encounter)
		else:
			defer_encounter(encounter_id, _entry_seats != _company_seats())
		return
	if not win:
		interrupted.emit(encounter_id, false)
	_settle_supplies(encounter_id, encounter, win)
	if win:
		# 桂花酒留给首次实际授予修为的胜仗。零修为的切磋只发其本有的奖赏。
		if has_flag("FLAG_T4_CLEAR_MIND") and int(encounter.get("rewards", {}).get("exp", 0)) > 0:
			encounter = encounter.duplicate(true)
			var prize: Dictionary = encounter.get("rewards", {})
			prize.exp = Rewards.battle_exp(state, prize)
			encounter.rewards = prize
			state.worldFlags.erase("FLAG_T4_CLEAR_MIND")
		won.call(encounter, growth)
	elif lost.is_valid():
		# 有撤回演出的场次由章节将药耗、复位、待续片段一次入档。
		lost.call(encounter)
	else:
		save()


func _settle_supplies(encounter_id: String, encounter: Dictionary, win: bool) -> void:
	# 先认定实际迎战者。陈留溪边失手时，警报可能由张辽承接，而有效准备留给吕布。
	var reopen := _spent_dining_flags(encounter_id) if not win else PackedStringArray()
	var keep := not win and Preparations.keep_after_loss(db, encounter_id)
	DiningEffects.settle(state, encounter_id, db, keep)
	for flag in reopen:
		state.worldFlags.erase(flag)
	if ALERTS.has(encounter_id) or encounter_id == "t1_boss_zhangliang":
		state.worldFlags.erase(ALERT_DEFERRED)
	if not keep:
		Preparations.consume(state, encounter)


## 战前反制按一战消费。战败允许重做本次准备，但不退回已用的药，也不重复奖励识破造诣。
## 粥锅已掀、前门拒饮等持续性事件没有后续单战配置，由原章节保留各自处理。
func _spent_dining_flags(encounter_id: String) -> PackedStringArray:
	var reopen := PackedStringArray()
	var dishes: Dictionary = db.get("DINING", {}).get("dishes", {})
	for id in dishes:
		if id in [DiningEffects.WEST, DiningEffects.VAT]:
			continue
		var record: Dictionary = dishes[id]
		if not DiningEffects.applies(state, id, record, encounter_id):
			continue
		reopen.append("FLAG_" + id.to_upper() + "_ALARM_SEEN")
		for field in ["settled", "counterFlag", "consumeFlag"]:
			if record.has(field):
				reopen.append(record[field])
	return reopen
