extends RefCounted
## 一卷台本和它的现场行为。注册时只描述入口，所有状态写入均发生于玩家动作或战果回调。
const Flow = preload("res://story/story_flow.gd")
const Pages = preload("res://story/acts/pages.gd")
const Locations = preload("res://story/acts/locations.gd")
const Rewards = preload("res://story/rewards.gd")
const Evidence = preload("res://story/evidence.gd")
const Medicines = preload("res://story/preparations.gd")
const Stock = preload("res://dining/stock.gd")
const Grid = preload("res://world/grid.gd")

var flow: Flow
var pages: Pages
var sites: Locations
var _alarms := {}
var _tables := {}
var state: Dictionary:
	get: return flow.state
var flags: Dictionary:
	get: return flow.state.worldFlags
var place: String:
	get: return flow.state.currentMapId
var grounds: Dictionary:
	get: return flow.db.MAPS[place].grounds
var position: Vector2i:
	get:
		var p: Dictionary = flow.state.playerPos
		return Grid.cell(Vector2(p.x, p.y))


func _init(story: Flow, sequence: Pages, locations: Locations) -> void:
	flow = story
	pages = sequence
	sites = locations


func dispose() -> void:
	_alarms.clear()
	_tables.clear()
	flow = null
	pages = null
	sites = null


func install() -> void:
	pass


func point(id: String, need: Variant, done: String, target: Variant, reach: Variant = 0.0) -> void:
	sites.register(id, need, done, target, reach)


func _scene(code: String, id: String, lines: Array, options: Dictionary) -> Dictionary:
	var scene := {"id": id, "part": code.to_upper(), "lines": lines}
	scene.merge(options, true)
	return scene


func say(code: String, id: String, lines: Array, next: Variant = "", options: Dictionary = {},
		words: Variant = {}) -> void:
	pages.register(code, _scene(code, id, lines, options), next, [], words)


func ask(code: String, id: String, lines: Array, choices: Array, options: Dictionary = {},
		words: Variant = {}) -> void:
	var scene := _scene(code, id, lines, options)
	scene.choices = choices.map(func(choice: Array) -> String: return choice[0])
	pages.register(code, scene, "", choices, words)


func prove(code: String, id: String, turn: int, claim: Array, cards: Array, answers: Dictionary,
		hint: String, miss: String = "") -> void:
	var scene := _scene(code, id, [claim], {"part": "CLAIM_%d" % turn, "stage_key": "%s.%s" % [id, code]})
	pages.register_proof(code, scene, cards, answers, miss, hint)


func go(target: Variant) -> void:
	pages.follow(target)


func has(key: String) -> bool:
	return flow.has_flag(key)


func mark(key: String) -> void:
	if not key.is_empty():
		flow.mark(key)


func complete(key: String, notice: String = "", next: Variant = "") -> void:
	mark(key)
	go(next)
	if not notice.is_empty():
		flow.toast(notice)


func discover(key: String, message: String) -> void:
	flow.discover(key, message)


func number(key: String) -> int:
	return int(state.get("storyData", {}).get(key, 0))


func remember(key: String, value: int) -> void:
	if not state.has("storyData"):
		state.storyData = {}
	state.storyData[key] = value


func prize(exp: int, silver: int = 0) -> void:
	state.exp += exp
	state.silver += silver


func improve(group: String, key: String, gain: int, id: String = "protagonist") -> void:
	var actor := flow.member(id)
	if not actor.is_empty():
		actor[group][key] = int(actor[group].get(key, 0)) + gain


func training(lesson: String) -> void:
	for actor in state.party:
		var records: Array = actor.get("milestones", [])
		if lesson not in records:
			records.append(lesson)
			actor.milestones = records


func recruit(id: String, skills: Array) -> void:
	flow.recruit(id, skills)


func teach(skill: String, actor_id: String = "") -> void:
	Rewards.learn(state, skill, actor_id)


func give(gear: String) -> void:
	state.inventory.append(gear)


func inspect_stat(actor: String, category: String, key: String) -> int:
	return int(flow.stats(actor).get(category, {}).get(key, 0))


func meal(id: String, done: Callable = Callable()) -> void:
	# 部分宴席紧接台词。饮食面板会自行保存决定，先消费进入时的对话标记。
	if not flow.pending.is_empty():
		flow.save()
	flow.dine(id, done)


## 宴席只读饮食域已写下的决定。剧情酒席可以不饮而叙，拼酒则要明确喝下才算共饮。
## 席间写档后、下段台本落盘前如有中断，读档只补接相应对白，不再次扣物。
func gathering(id: String, dish: String, need: Variant, done: String, scene: String,
		must_drink: bool = false, after: Callable = Callable()) -> void:
	_tables[id] = {
		"dish": dish, "settled": flow.db.DINING.dishes[dish].settled, "done": done,
		"scene": scene, "must_drink": must_drink, "after": after,
	}
	point(id, need, "" if after.is_valid() else done, _table.bind(id))


func _table(id: String) -> void:
	var event: Dictionary = _tables[id]
	if has(event.done):
		if event.after.is_valid():
			event.after.call()
	elif has(event.settled):
		go(event.scene)
	else:
		meal(event.dish, _served.bind(id))


func _served(result: Dictionary, id: String) -> void:
	if result.get("cancel", false) or not _tables.has(id) or not sites.visible(id):
		return
	if not flow.pending.is_empty() or flow.in_battle:
		return
	var event: Dictionary = _tables[id]
	if not has(event.settled) or has(event.done) or (event.must_drink and result.get("action") != "consume"):
		return
	go(event.scene)


func recover_meal() -> bool:
	for id in _tables:
		var event: Dictionary = _tables[id]
		if sites.visible(id) and has(event.settled) and not has(event.done):
			go(event.scene)
			return true
	return false


## 反制失败时立即切入拦截演出。剧情仍须逐项处理调查、开门与营救，
## 这场提前发生的战斗不能替玩家取得尚未触碰的物件。
func guarded_meal(id: String, alarm: Variant) -> Callable:
	_alarms[id] = alarm
	return meal.bind(id, _meal_result.bind(id))


func _meal_result(result: Dictionary, id: String) -> void:
	if result.get("alert", false):
		_raise_alarm(id)


func _raise_alarm(id: String) -> void:
	var seen := "FLAG_" + id.to_upper() + "_ALARM_SEEN"
	if not _alarms.has(id) or has(seen) or not sites.local(id):
		return
	mark(seen)
	if id not in ["t2_grass_vat", "t7_jail_wine"]:
		flow.sound("SFX_ALERT")
	go(_alarms[id])


func recover_alarm() -> bool:
	for id in _alarms:
		if not sites.local(id) or has("FLAG_" + id.to_upper() + "_ALARM_SEEN"):
			continue
		if state.get("foodEffects", {}).get(id, {}).get("alert", false):
			_raise_alarm(id)
			return true
	return false


func finish(key: String) -> void:
	complete(key)
	flow.season_prompt()


## 战前台本只持有一个开战动作。胜、败和主动撤回分开处理，落败仍可重新寻找破局条件。
func fight(encounter: String, victory_flag: String, next: Variant = "", config: Dictionary = {}) -> Callable:
	return _start.bind(encounter, victory_flag, next, config)


func _start(id: String, victory_flag: String, next: Variant, config: Dictionary) -> void:
	if has(victory_flag) or flow.in_battle:
		return
	state.erase("pendingStory")
	var guests = config.get("guests", [])
	var party: Array = guests.call() if guests is Callable else guests
	flow.fight(id, _won.bind(victory_flag, next, config), party, [],
		_lost.bind(config, false), _lost.bind(config, true))


func _won(encounter: Dictionary, growth: Array, victory_flag: String, next: Variant, config: Dictionary) -> void:
	if has(victory_flag):
		return
	if config.has("on_win"):
		config.on_win.call(encounter)
	mark(victory_flag)
	flow.apply_victory(encounter, growth)
	# 师长的点评只依据本场已经确认的招式效果。与奖励同存的是下一段对白名，
	# 不把战斗报告、招式记录或额外评判写进后续行程。
	var replies: Dictionary = config.get("victory_lines", {})
	for fact in replies:
		if encounter.get(fact, false):
			go(replies[fact])
			return
	go(next)


func _lost(_encounter: Dictionary, config: Dictionary, withdrew: bool) -> void:
	var must_leave := false
	var callback := "on_withdraw" if withdrew else "on_loss"
	if config.has(callback):
		config[callback].call()
	if not withdrew and config.has("fallback"):
		flow.relocate(config.fallback)
	elif config.has("retry"):
		must_leave = sites.hold(config.retry)
	flow.save()
	if not withdrew and config.has("hint"):
		flow.bubble(_retreat_text(config))
	elif must_leave:
		flow.toast("先退开几步，整备好再回来。")
	elif config.has("waiting"):
		flow.bubble(config.waiting)


## 已经停转的机关或取空的藏匣不能再指给玩家。未处理的线索只提一件，全部办妥后改说整备。
func _retreat_text(config: Dictionary) -> String:
	var unresolved: Dictionary = config.get("unresolved", {})
	for key in unresolved:
		if not has(key):
			return unresolved[key]
	return config.hint


## 下面是各卷按需覆盖的地图和行囊入口。所有问句都从实有条件导出，不写回状态。
func guide() -> Array:
	return []


## 同地已接的委托可作当前追查，但不能掩盖正事或本幕辞行处。
func side_guide() -> Array:
	return []


func pending_matters(_list: PackedStringArray) -> void:
	pass


func barred(_cell: Vector2i) -> String:
	return ""


func observe(_cell: Vector2i, _delta: float) -> bool:
	return false


func status_line() -> String:
	return ""


func spotted() -> bool:
	return false


func can_open(_item: String) -> bool:
	return false


func open_item(_item: String) -> void:
	pass


func recover() -> bool:
	return false
