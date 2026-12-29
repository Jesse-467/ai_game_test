extends RefCounted
## 一次饮食交互。查验和结算彼此独立，只有玩家作最终选择后才更改战前结果。
## 交互中途收起面板不会替玩家饮用，也不会损失银钱或物品。

const Checks = preload("res://dining/checks.gd")
const Limits = preload("res://core/limits.gd")
const Effects = preload("res://dining/effects.gd")
const Stock = preload("res://dining/stock.gd")
const Supplies = preload("res://dining/supplies.gd")
const Outlets = preload("res://menus/domain/outlets.gd")
const NO_SIGN := "未察觉异样。"
const ORDINARY := ["consume", "inspect_poison", "apply_poison"]
const DOUBTFUL := ["refuse", "consume", "apply_poison"]
const REVEALED := ["feign", "refuse", "apply_poison"]
const PORRIDGE := ["overturn", "refuse", "cancel"]

var site: String
var dish: Dictionary
var team: Dictionary
var inspected := false
var finding := Checks.Finding.CLEAR
var inspected_power := 0
var remembered := false
var learned_now := 0
var note := ""
var supply_note := ""
var supplies: Supplies
var shared := false

var _db: Dictionary
var _state: Dictionary
var _project: Callable
var _closed := false
var _region: String
var _season: String


func _init(id: String, state: Dictionary, catalog: Dictionary, project: Callable) -> void:
	site = id
	_state = state
	_region = state.get("currentMapId", "")
	_season = state.get("currentSeason", "")
	_db = catalog
	_project = project
	dish = _db.DINING.dishes.get(id, {})
	supplies = Supplies.new(_db)
	team = Checks.party(_state, _db, _project)
	# 已经辨出的毒物重新入席仍然记得，首次查验前不暴露任何迹象。
	var challenge: Dictionary = dish.get("challenge", {})
	if not challenge.is_empty() and state.worldFlags.get(challenge.known, false):
		inspect()


func on_site(state: Dictionary) -> bool:
	return is_same(_state, state) and _region == state.get("currentMapId", "") \
			and _season == state.get("currentSeason", "")


func available() -> bool:
	if _closed or dish.is_empty() or not on_site(_state):
		return false
	if _state.worldFlags.get(dish.get("settled", ""), false):
		return false
	if dish.has("vendor") and (not Outlets.available(_state, _db, dish.vendor) or offer().is_empty()):
		return false
	return not dish.has("stock") or Stock.count(_state, dish.stock) > 0


func offer() -> Dictionary:
	for entry in _db.SHOPS.get(dish.get("vendor", ""), {}).get("items", []):
		if entry.get("dining", "") != site or entry.get("price", -1) < 0:
			continue
		if entry.has("seasons") and _season not in entry.seasons:
			continue
		return entry
	return {}


## 桌面按钮和最后一步结算都依赖当下已见的结果，旧按钮不能绕过识破后的选项。
func actions() -> Array:
	match finding:
		Checks.Finding.REVEALED:
			return PORRIDGE if dish.challenge.has("overturnFlag") else REVEALED
		Checks.Finding.DOUBTFUL:
			return DOUBTFUL
		_:
			return ORDINARY


## 三令顺序不变。可不饮而叙的宴席另有一项，搁盏会赴宴，暂离则把决定留在桌上。
func options() -> Array:
	var commands := actions()
	return commands + ["talk"] if dish.get("talkOnly", false) else commands


func selection() -> Array[Dictionary]:
	var held: Array[Dictionary] = []
	for id in _db.ITEMS:
		if _db.ITEMS[id].has("effect") and Stock.count(_state, id) > 0:
			held.append(_db.ITEMS[id])
	return held


func can_counter() -> bool:
	return not dish.get("encounters", {}).is_empty() or dish.has("counterFlag")


func accepts(item_id: String) -> bool:
	return not dish.has("accepts") or item_id in dish.accepts


func warning() -> String:
	var challenge: Dictionary = dish.get("challenge", {})
	if challenge.is_empty() or finding != Checks.Finding.REVEALED:
		return ""
	if challenge.has("warning"):
		return challenge.warning
	if site == "t0_poison_wine":
		# 只在确实验出毒物后提示，轮数随实际伏击表走。
		var effect: Dictionary = _db.ENCOUNTERS.t0_ambush.preBattleModifiers.ifFalse
		var turns := int(effect.get("durationTurns", 0))
		var duration := "前 %d 轮" % turns if turns > 0 else "全程"
		return "若真喝下，交手时%s会陷入【%s】，起手真气尽失，身法迟滞，受击更重。" % [duration, challenge.stateName]
	return "饮下会陷入【%s】。" % challenge.stateName


## 返回是否有新增造诣。未察觉与清白饮食的反馈和后续指令完全相同。
func inspect() -> bool:
	if not available():
		return false
	var challenge: Dictionary = dish.get("challenge", {})
	var rules: Dictionary = _db.DINING.checks
	inspected = true
	inspected_power = team.power
	learned_now = 0
	finding = Checks.finding(inspected_power, challenge.get("concealment", 0), rules.suspicion)
	note = NO_SIGN
	if challenge.is_empty():
		note = dish.get("inspectionLine", NO_SIGN)
		return false
	remembered = _state.worldFlags.get(challenge.known, false)
	if remembered:
		finding = Checks.Finding.REVEALED
	if finding == Checks.Finding.DOUBTFUL:
		note = "似有古怪，一时难辨。要婉拒这一盏吗？"
	if finding != Checks.Finding.REVEALED:
		return false
	var expert := _member(team.expert)
	if expert.is_empty():
		return false
	note = "%s辨出【%s】。%s" % [expert.name, challenge.name, warning()]
	if remembered:
		return false
	var previous := int(expert.arts.get("poison", 0))
	expert.arts.poison = mini(Limits.TRAINING, previous + int(rules.recognitionGain))
	_state.worldFlags[challenge.known] = true
	learned_now = int(expert.arts.poison) - previous
	if learned_now > 0:
		note += "　毒术 +%d" % learned_now
	team = Checks.party(_state, _db, _project)
	return true


func decide(action: String, item_id: String = "", hero_id: String = "") -> Dictionary:
	if _closed:
		return {}
	if action == "cancel":
		return _result("cancel")
	if not available() or action not in options():
		return {}
	match action:
		"talk":
			return _result("talk", "你搁下酒盏，留在席间叙话。")
		"consume":
			return _eat()
		"feign":
			if finding != Checks.Finding.REVEALED or dish.challenge.has("overturnFlag"):
				return {}
			if site == Effects.WEST:
				_west(true, false, false)
				return _result("feign", "你佯作饮尽。布商信以为真，转身出门去了。")
			return _result("feign", "你以袖掩口，搁下空盏，未曾沾唇。")
		"refuse":
			if finding == Checks.Finding.CLEAR:
				return {}
			if site == Effects.WEST:
				_west(false, true, false)
				return _result("refuse", "你辞谢这杯酒。布商收起酒盏，向门外递了个眼色。")
			if dish.challenge.has("overturnFlag"):
				return _result("refuse", "你放下了自己的碗。粥棚前的队伍仍在往前挪。")
			return _result("refuse", "你摆摆手，把碗盏放回原处。")
		"overturn":
			if finding == Checks.Finding.REVEALED and dish.challenge.has("overturnFlag"):
				_state.worldFlags[dish.challenge.overturnFlag] = true
				return _result("overturn", "你掀翻粥锅，拦下了正要领粥的乡亲。")
		"apply_poison":
			return _counter(item_id, hero_id)
	return {}


## 不成立的操作只更新提示。保留查验时的所见和专属应答，不能让失败原因覆盖它们。
func _decline(message: String) -> Dictionary:
	supply_note = message
	return {}


func _eat() -> Dictionary:
	if site == Effects.WEST:
		_west(false, false, false)
		return _result("consume", "酒过喉间，脚步渐沉。布商悄然离席。")
	if dish.has("vendor"):
		return _order()
	if dish.has("stock"):
		if _state.worldFlags.get(dish.get("gift", ""), false):
			return _decline("同样的效用仍在，先把这一份收好。")
		if not Stock.spend(_state, dish.stock):
			return _result("cancel", "行囊中已无此物。")
	if dish.has("share") and Stock.count(_state, dish.share) >= 2:
		shared = Stock.spend(_state, dish.share, 2)
	if dish.has("gift"):
		_state.worldFlags[dish.gift] = true
	if dish.has("consumeFlag"):
		_state.worldFlags[dish.consumeFlag] = true
	if site == "t1_millet":
		_state.worldFlags.FLAG_T1_VILLAGE_GOODWILL = true
	if site == Effects.VAT:
		_state.worldFlags.FLAG_T1_CAMP_WATER_POISONED = false
	var receipt: String = dish.get("after", "")
	if shared:
		receipt += "　共饮陈留烈酒两坛。"
	return _result("consume", receipt)


func _order() -> Dictionary:
	var price_tag := offer()
	if price_tag.is_empty():
		return _result("cancel", "此酒眼下无货。")
	if _state.silver < price_tag.price:
		return _decline("银钱不足，还差 %d 文。" % (price_tag.price - _state.silver))
	if price_tag.expGain > Limits.QUANTITY - _state.exp:
		return _decline("修为已满，先去精进武学吧。")
	_state.silver -= price_tag.price
	_state.exp += price_tag.expGain
	return _result("consume", "付出 %d 文，余 %d 文。酒意微醺，修为 +%d。" % [
			price_tag.price, _state.silver, price_tag.expGain])


func _counter(item_id: String, hero_id: String) -> Dictionary:
	if not can_counter():
		return _decline("此处无人与你争斗。已收好药囊，物品未减。")
	if not _db.ITEMS.get(item_id, {}).has("effect"):
		return _decline("请重新选择随身物品。")
	if not accepts(item_id):
		return _decline("此物在这里派不上用场，已收回药囊。")
	var actor := _specialist(hero_id)
	if actor.is_empty() or _member(hero_id).is_empty():
		return _decline("这位同伴已离开，请另选一人。")
	var item: Dictionary = _db.ITEMS[item_id]
	var score := Checks.skill_score(actor, item, _db.DINING.checks)
	var alert := score < Checks.opposition(dish, _db)
	if not Stock.spend(_state, item_id):
		return _decline("药囊中已无此物。")
	if not dish.get("encounters", {}).is_empty():
		_stage_effect(item_id, actor.poison, alert)
	if dish.has("counterFlag"):
		_state.worldFlags[dish.counterFlag] = not alert
	if site == Effects.WEST:
		# 未先验明时，成功反制也只能避饮及施加物品效果，不能额外取得佯饮先手。
		var feigned := not alert and finding == Checks.Finding.REVEALED
		_west(feigned, not feigned, not alert)
	elif site == Effects.VAT:
		_state.worldFlags.FLAG_T1_CAMP_WATER_POISONED = not alert
		_state.worldFlags.erase(Effects.SCOUT_DONE)
	return _report(item, alert)


func _stage_effect(id: String, score: int, alert: bool) -> void:
	var pending: Dictionary = _state.get("foodEffects", {})
	pending[site] = {"item": id, "poison": clampi(score, 0, Limits.TRAINING), "alert": alert}
	_state.foodEffects = pending


func _report(item: Dictionary, alert: bool) -> Dictionary:
	var remaining := Stock.count(_state, item.id)
	var message := "【%s】用去一份，余 %d 份。" % [item.name, remaining]
	if alert:
		message += dish.get("alertNotice", "计策被识破！敌军将抢得先机。")
	elif dish.get("encounters", {}).is_empty():
		message += dish.get("counterNotice", "守卫已无心顾及旁人。")
	else:
		message += "计成。交锋时%s将陷入【%s】%d 轮。" % [
				_recipients(), item.effect.name, item.effect.durationTurns]
	var result := _result("apply_poison", message, alert)
	result.item_id = item.id
	result.remaining = remaining
	result.status = "" if alert else item.effect.status
	return result


## 计成后只交代受影响的人数。水缸等跨战物件不预告后续战事、身份或人数。
func _recipients() -> String:
	var encounters: Dictionary = dish.get("encounters", {})
	if encounters.size() == 1:
		var targets: Array = encounters.values().front()
		if not targets.is_empty():
			return "取用的 %d 人" % targets.size()
	return "取用者"


func _west(spotted: bool, refused: bool, countered: bool) -> void:
	_state.worldFlags.FLAG_T0_SPOTTED_POISON = spotted
	_state.worldFlags.FLAG_T0_REFUSED_WINE = refused
	_state.worldFlags.FLAG_T0_COUNTER_POISONED = countered


func _result(action: String, message: String = "", alert: bool = false) -> Dictionary:
	_closed = true
	var cancel := action == "cancel"
	# 主人看见了验茶的举动。即使放下未饮，读档后仍应接续那句应答。
	var observed: String = dish.get("inspectFlag", "")
	var new_observation: bool = inspected and not observed.is_empty() and not _state.worldFlags.get(observed, false)
	if new_observation:
		_state.worldFlags[observed] = true
	if not cancel and dish.has("settled"):
		var exposure: String = dish.get("challenge", {}).get("exposure", "")
		if action == "consume" and not exposure.is_empty():
			_stage_effect(exposure, 0, false)
		elif action != "apply_poison":
			_state.get("foodEffects", {}).erase(site)
		_state.worldFlags[dish.settled] = true
	return {"action": action, "alert": alert, "cancel": cancel, "notice": message,
			"inspected": inspected, "new_observation": new_observation, "shared": shared, "site": site}


func _member(id: String) -> Dictionary:
	for hero in _state.party:
		if hero.id == id:
			return hero
	return {}


func _specialist(id: String) -> Dictionary:
	for actor in team.crew:
		if actor.id == id:
			return actor
	return {}
