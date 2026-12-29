extends RefCounted
## 营外四条独立事件。物件点到为止，只在决定、盘问与战斗时接管对话。

const Flow = preload("res://story/story_flow.gd")
const Rewards = preload("res://story/rewards.gd")
const Preparations = preload("res://story/preparations.gd")
const Lines = preload("res://story/content/outskirts.gd")

const IDS := [
	"t1_quack", "t1_stove", "t1_aqing", "t1_rag", "t1_smoke", "t1_atie", "t1_hearth",
	"t1_postman", "t1_courier", "t1_hidden_bag", "t1_zhoucang", "t1_campfire",
]
const WATER := "quack_water"
const RETRY_WATER := "quack_water_retry"
const PATIENT := "quack_patient"
const LETTER := "courier_letter"
const HEAT := "courier_heat"
const ZHOU := "zhou_aftermath"
const TRAVEL_FARE := 30

var _flow: Flow
var _met_siblings := false


func _init(flow: Flow) -> void:
	_flow = flow


func interact(id: String) -> void:
	match id:
		"t1_quack":
			if _flow.has_flag("FLAG_T1_QUACK_EXPOSED"):
				_flow.reoffer(Lines.PATIENT, [_request_herbs, _punish])
			else:
				_flow.save(WATER)
				resume_pending()
		"t1_stove":
			_flow.offer(Lines.STOVE, [_free_clinic])
		"t1_aqing":
			_flow.offer(Lines.AQING, [_flow.discover.bind("FLAG_T1_SEARCH_BROTHER", "赵云　先去西南溪沟里看看。")])
		"t1_rag":
			_flow.discover("CLUE_GZ_CLOTH", "赵云　有人一瘸一拐往坡上树丛里爬去了。")
		"t1_smoke":
			_flow.discover("CLUE_GZ_SMOKE", "林昭　荒坡废砖窑里竟然有灶烟，进去瞧瞧！")
		"t1_atie":
			_discuss_shelter(_met_siblings)
		"t1_hearth":
			_confirm_fire()
		"t1_postman":
			_flow.mark("FLAG_T1_SEEK_COURIER")
			_flow.discover("FLAG_T1_COURIER_RUMOR", "北军驿卒　三名穿京城锦衣的小厮避开驿站，抄东南树林小路南下了！")
		"t1_courier":
			_flow.talk(Lines.COURIER, _flow.fight.bind("t1_zuofeng_escort", _won_escort))
		"t1_hidden_bag":
			_find_pack()
		"t1_zhoucang":
			_meet_zhou()
		"t1_campfire":
			if _flow.has_flag("FLAG_T1_CAMPFIRE"):
				_flow.dine(id)
				return
			_flow.talk(Lines.FIRELIGHT, _campfire, {"wish": _wish()})


func _wish() -> String:
	if _flow.has_flag("FLAG_T1_BOSS_WON"):
		return "敬诸位夜破奇门、护住广宗百姓！"
	if _flow.has_flag("FLAG_T1_ZHOUCANG_TRUST") or _flow.has_flag("FLAG_T1_NIGHT_ALERT"):
		return "敬咱们今晚共破张梁妖阵，直指中原颍川！"
	return "愿咱们四人护住广宗百姓，早日查明暗司的下落！"


func _wrong_water() -> void:
	if _flow.pending not in [WATER, RETRY_WATER]:
		return
	_flow.save(RETRY_WATER)
	_flow.toast("苏清漪　不对，你看碗沿发烫，远比拉肚子要命得多！")
	resume_pending()


func _expose() -> void:
	if _flow.pending not in [WATER, RETRY_WATER]:
		return
	_flow.mark("FLAG_T1_QUACK_EXPOSED")
	_flow.save(PATIENT)
	resume_pending()


func _request_herbs() -> void:
	if not _flow.has_flag("CLUE_CS_CART"):
		_flow.save()
		_flow.toast("还缺两把止血草。常山村西的官道上有一辆翻倒的难民车。")
		return
	_flow.discover("FLAG_T1_TEND_WOUNDED", "苏清漪　药炉就在东南角，劳烦师弟帮我煎药。")


func _free_clinic() -> void:
	if _flow.has_flag("FLAG_T1_QUACK_DONE") or not _flow.has_flag("CLUE_CS_CART"):
		return
	var su := _flow.member("su_qingyi")
	su.arts.medical += 4
	Rewards.bond(su, 6)
	var state := _flow.state
	state.exp += 50
	state.inventory.append("jade_detox")
	_flow.mark("FLAG_T1_FREE_CLINIC")
	_flow.mark("FLAG_T1_QUACK_DONE")
	_flow.save()
	_flow.toast("消耗止血草 ×2，众伤兵赠辟毒暖玉佩。修为 +50，苏清漪医术 +4、羁绊 +6。", true)


func _punish() -> void:
	if _flow.has_flag("FLAG_T1_QUACK_DONE"):
		return
	var state := _flow.state
	state.silver += 60
	state.exp += 35
	_flow.mark("FLAG_T1_QUACK_DETAINED")
	_flow.mark("FLAG_T1_QUACK_DONE")
	_flow.save()
	_flow.toast("将张半仙押送军法处，得银钱 +60、修为 +35。")


## 商议只定意向，烧衣才交钱。回头商量不抹去兄妹已经重逢的事实。
func _discuss_shelter(again: bool) -> void:
	_met_siblings = true
	var options: Dictionary = Lines.ATIE.duplicate()
	var choices: Array = Lines.ATIE.choices.duplicate()
	choices[0] += "（现有 %d 文）" % _flow.state.silver
	if _flow.has_flag("FLAG_T1_FOUND_ATIE"):
		choices.append("仍照先前商量的办")
	elif _flow.state.silver < TRAVEL_FARE:
		choices.append("稍候，我先去筹措盘缠")
	options.choices = choices
	var actions := [_promise.bind(true), _promise.bind(false)]
	if again:
		_flow.reoffer(options, actions)
	else:
		_flow.offer(options, actions)


func _promise(assist: bool) -> void:
	if _flow.has_flag("FLAG_T1_SIBLINGS_DONE"):
		return
	if assist and _flow.state.silver < TRAVEL_FARE:
		_flow.toast("盘缠还差 %d 文，可先去演武场筹措。" % (TRAVEL_FARE - _flow.state.silver))
		_discuss_shelter(true)
		return
	var flags: Dictionary = _flow.state.worldFlags
	flags.FLAG_T1_TRAVEL_MONEY = assist
	_flow.discover("FLAG_T1_FOUND_ATIE", "阿青　窑里灶膛还热着，劳烦大侠替哥哥烧掉旧衣！")


func _confirm_fire() -> void:
	var scene: Dictionary = Lines.HEARTH.duplicate()
	var choice := "将号衣投入灶膛，送兄妹离营"
	if _flow.has_flag("FLAG_T1_TRAVEL_MONEY"):
		choice = "烧去号衣，赠 %d 文送兄妹去常山（现有 %d 文）" % [TRAVEL_FARE, _flow.state.silver]
	scene.choices = [choice, "再同阿铁商量", "暂缓焚衣"]
	_flow.offer(scene, [_burn_uniform, _discuss_shelter.bind(true)])


func _burn_uniform() -> void:
	if not _flow.has_flag("FLAG_T1_FOUND_ATIE") or _flow.has_flag("FLAG_T1_SIBLINGS_DONE"):
		return
	var state := _flow.state
	if _flow.has_flag("FLAG_T1_TRAVEL_MONEY"):
		if state.silver < TRAVEL_FARE:
			_flow.toast("盘缠仍差 %d 文。号衣尚未入火，可另作打算。" % (TRAVEL_FARE - state.silver))
			_discuss_shelter(true)
			return
		state.silver -= TRAVEL_FARE
		state.exp += 60
		Rewards.bond_all(state, 5)
		_flow.mark("FLAG_T1_SIBLINGS_HOME")
		_flow.toast("赠盘缠三十文，兄妹前往常山安家。修为 +60，全队羁绊 +5。")
	else:
		state.exp += 35
		_flow.mark("FLAG_T1_SIBLINGS_SENT_AWAY")
		_flow.toast("号衣化作灰烬，兄妹叩谢离去。修为 +35。")
	_flow.mark("FLAG_T1_SIBLINGS_DONE")
	_flow.save()


func _find_pack() -> void:
	if _flow.has_flag("CLUE_GZ_ANCIENT_FORM"):
		return
	Preparations.grant(_flow.state, "qi_pill", 2)
	Rewards.formation_all(_flow.state, 2)
	_flow.mark("CLUE_GZ_ANCIENT_FORM")
	_flow.save()
	_flow.toast("旧兵囊藏有行军回气丹两份，研读【古阵残页·生门篇】，全队阵法 +2。", true)


func _won_escort(encounter: Dictionary, growth: Array) -> void:
	_flow.add_item("poison_weak_qi")
	_flow.victory(encounter, growth, LETTER)
	_flow.toast("从暗卫身上收得【软筋散气粉】一份。")
	resume_pending()


func _heat() -> void:
	if _flow.pending == LETTER:
		_flow.save(HEAT)
		resume_pending()


func _read_letter() -> void:
	if _flow.pending != HEAT:
		return
	var state := _flow.state
	state.exp += 55
	_flow.mark("CLUE_GZ_SECRET_LETTER")
	_flow.save()
	_flow.toast("获【左丰诬告秘笺】，修为 +55。", true)


func _meet_zhou() -> void:
	if _flow.has_flag("FLAG_T1_ZHOUCANG_TRUST"):
		_flow.bubble("周仓　若广宗战局落定后百姓有难，咱们还在这片林子碰头！")
		return
	if _flow.has_flag("FLAG_T1_ZHOU_RESCUED_CIVILIANS"):
		_zhou_challenge()
	else:
		_flow.talk(Lines.ZHOU_RESCUE, _zhou_challenge)


func _zhou_challenge() -> void:
	if not _flow.has_flag("FLAG_T1_ZHOU_RESCUED_CIVILIANS"):
		_flow.mark("FLAG_T1_ZHOU_RESCUED_CIVILIANS")
		_flow.save()
	if _flow.has_flag("FLAG_T0_SPARED_PEASANT"):
		var actions := [_answer_zhou.bind(true), _answer_zhou.bind(false)]
		if _flow.has_flag("FLAG_T1_ZHOU_INVITED"):
			_flow.reoffer(Lines.FRIENDLY, actions)
		else:
			_flow.offer(Lines.FRIENDLY, actions)
	else:
		_flow.talk(Lines.HOSTILE, _fight_zhou)


func _fight_zhou() -> void:
	_flow.fight("t1_zhoucang_spar", _won_zhou, [], [], _lost_zhou)


func _answer_zhou(accepted: bool) -> void:
	if not _flow.has_flag("FLAG_T1_ZHOU_INVITED"):
		_flow.mark("FLAG_T1_ZHOU_INVITED")
		if accepted:
			_flow.save()
	if accepted:
		_fight_zhou()
		return
	_flow.defer_encounter("t1_zhoucang_spar")
	_flow.bubble("周仓　成，林兄弟整备好了，再进林子来找俺！")


func _lost_zhou(_encounter: Dictionary) -> void:
	_flow.save()
	if not _flow.has_flag("FLAG_T0_SPARED_PEASANT"):
		_flow.bubble("周仓　哼！今日俺不杀你，回去好好想想二牛那四十棍！")


func _won_zhou(encounter: Dictionary, growth: Array) -> void:
	_flow.mark("FLAG_T1_ZHOUCANG_TRUST")
	_flow.victory(encounter, growth, ZHOU)
	resume_pending()


func _report() -> void:
	var lines: Array = []
	if not _flow.has_flag("FLAG_T0_SPARED_PEASANT"):
		lines.append_array(Lines.RECONCILE)
	if _flow.has_flag("FLAG_T1_BOSS_WON"):
		lines.append(Lines.LATE_REPORT)
	elif _flow.has_flag("FLAG_T1_NIGHT_ALERT"):
		lines.append(Lines.RAID_REPORT)
	else:
		lines.append(Lines.REPORT)
	_flow.aftermath({"id": "T1_S16", "part": "ZHOU_REPORT", "lines": lines}, "周仓引你为知己，传授【裂山破军斩】。军情已收入证物袋。")


func _campfire() -> void:
	if not _flow.has_flag("FLAG_T1_CAMPFIRE"):
		Rewards.bond_all(_flow.state, 8)
		_flow.mark("FLAG_T1_CAMPFIRE")
		_flow.save()
		_flow.toast("围炉夜话，四人同心。全队羁绊 +8！", true)
	_flow.dine("t1_campfire")


func resume_pending() -> bool:
	match _flow.pending:
		WATER:
			_flow.offer(Lines.WATER, [_expose, _wrong_water])
		RETRY_WATER:
			_flow.reoffer(Lines.WATER, [_expose, _wrong_water])
		PATIENT:
			_flow.offer(Lines.PATIENT, [_request_herbs, _punish, _flow.finish_scene.bind(PATIENT)])
		LETTER:
			_flow.offer(Lines.HIDDEN_LETTER, [_heat])
		HEAT:
			_flow.talk(Lines.SECRET, _read_letter)
		ZHOU:
			_report()
		_:
			return false
	return true
