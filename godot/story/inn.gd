extends RefCounted
## 涿郡跨幕支线。春天仍能开启师门箱和切磋游方道，偷马与毒酒只在雪夜发生。

const Flow = preload("res://story/story_flow.gd")
const Rewards = preload("res://story/rewards.gd")
const Preparations = preload("res://story/preparations.gd")
const Lines = preload("res://story/content/inn.gd")

const VISITORS := [
	"innkeeper", "inn_merchant", "chest_sword", "daoist_wanderer", "t1_guanyu",
	"t1_liubei", "t0_hot_tea", "t0_bridle", "t0_hoof", "t0_horse_thief",
	"jisheng_doctor", "academy_tutor", "academy_books", "zhuo_clerk", "zhuo_notice",
]
const DAOIST := "daoist_aftermath"
const GUAN := "guan_aftermath"
const LOCKS := ["chest_lock_1", "chest_lock_2", "chest_lock_3"]
const LETTER := "chest_letter"
const LATCH := "inn_latch"

var _flow: Flow
var _daoist_met_in := ""


func _init(flow: Flow) -> void:
	_flow = flow


func interact(id: String) -> void:
	match id:
		"innkeeper":
			_innkeeper()
		"inn_merchant":
			_flow.menu("shop", "inn_shop")
		"jisheng_doctor":
			_flow.menu("shop", "jisheng_shop")
		"academy_tutor":
			var lesson := Lines.WINTER_LESSON if _flow.state.currentSeason == "T0" else Lines.SPRING_LESSON
			_flow.offer(Lines.TUTOR, [_flow.talk.bind(lesson), _flow.menu.bind("chronicle")])
		"academy_books":
			_flow.menu("chronicle")
		"zhuo_clerk":
			_flow.talk(Lines.WINTER_OFFICE if _flow.state.currentSeason == "T0" else Lines.SPRING_OFFICE)
		"zhuo_notice":
			_flow.talk(Lines.WINTER_NOTICE if _flow.state.currentSeason == "T0" else Lines.SPRING_NOTICE)
		"chest_sword":
			var step := latch_step(_flow.state)
			_flow.save(LOCKS[step])
			_lock(step)
		"daoist_wanderer":
			_meet_daoist()
		"t1_guanyu", "t1_liubei":
			_meet_guan()
		"t0_hot_tea":
			_flow.dine(id)
		"t0_bridle":
			_flow.discover("CLUE_T0_BRIDLE", "林昭　不是马自己挣脱，是刀割的！西墙外有蹄印。")
		"t0_hoof":
			_flow.discover("CLUE_T0_HOOF", "林昭　前头一匹马，后头两个人，往西北小树林去了。")
		"t0_horse_thief":
			_flow.talk(Lines.HORSE, _flow.fight.bind("t0_horse_thief", _won_horse))


## 正在拨簧时用原有续演点。只有主动放下箱子时才需额外记下已松开的簧数。
static func latch_step(state: Dictionary) -> int:
	var progress := int(state.get("storyData", {}).get(LATCH, 0))
	return progress if progress >= 0 and progress < LOCKS.size() else 0


func _lock(step: int) -> void:
	var scene: Dictionary = Lines.LOCK_STEPS[step].duplicate()
	var choices: Array = scene.choices.duplicate()
	var actions := []
	for index in choices.size():
		actions.append(_attempt.bind(step, index))
	choices.append("暂且收手，稍后再来" if step == 0 else "留住已松的机簧，稍后再来")
	actions.append(_pause_lock.bind(step))
	scene.choices = choices
	_flow.offer(scene, actions)


func _pause_lock(step: int) -> void:
	if _flow.pending != LOCKS[step]:
		return
	var state := _flow.state
	if step > 0:
		var progress: Dictionary = state.get("storyData", {})
		progress[LATCH] = step
		state.storyData = progress
	_flow.save()
	if step > 0:
		_flow.toast("已松开 %d 道机簧。再来可从第 %d 道接着解。" % [step, step + 1])


func _attempt(step: int, index: int) -> void:
	if _flow.pending != LOCKS[step]:
		return
	if index != Lines.LOCK_ANSWERS[step]:
		_flow.toast(Lines.LOCK_HINTS[step])
		_lock(step)
	elif step + 1 < Lines.LOCK_STEPS.size():
		_flow.click()
		_flow.save(LOCKS[step + 1])
		_lock(step + 1)
	else:
		_reveal_note()


func _reveal_note() -> void:
	# 最后一道锁松开时就撤去地图实体。续读只演残纸，不再开一次箱。
	var state := _flow.state
	if not state.openedChests.get("chest_sword", false):
		state.get("storyData", {}).erase(LATCH)
		state.openedChests["chest_sword"] = true
		_flow.save(LETTER)
	_flow.talk(Lines.CHEST, _finish_note)


func _finish_note() -> void:
	if _flow.pending != LETTER or _flow.has_flag("FLAG_T0_HIDDEN_NOTE"):
		return
	var state := _flow.state
	# 获物与实际办完的时节同存。旧档没有时节记录时不倒推。
	state.worldFlags.FLAG_T1_FOUND_NOTE = state.currentSeason == "T1"
	_flow.mark("FLAG_T0_HIDDEN_NOTE")
	state.exp += 50
	var hero := _flow.member("protagonist")
	hero.arts.mechanism += 4
	Rewards.learn(state, "acupoint_strike", "su_qingyi")
	_flow.save()
	_flow.toast("机关 +4，修为 +50，苏清漪领悟【寒霜点穴指】！", true)


func _innkeeper() -> void:
	if _flow.state.currentSeason == "T1":
		_flow.talk(Lines.SPRING)
	elif int(_flow.state.t0Stage) < 3:
		_flow.bubble("老赵掌柜　外头风雪紧，客官先在店里歇脚暖暖身子吧。")
	elif _flow.has_flag("FLAG_T0_HORSE_RETURNED"):
		_flow.bubble("老赵掌柜　那匹青骢马可算肯吃草了！诸位在东道小心些。")
	elif _flow.has_flag("FLAG_T0_HORSE_FOUND"):
		_flow.talk(Lines.RETURN_HORSE, _return_horse)
	elif _flow.has_flag("FLAG_T0_HORSE_SEARCH"):
		_follow_horse()
	else:
		_flow.offer(Lines.WINTER, [_flow.discover.bind("FLAG_T0_HORSE_SEARCH", "老赵掌柜　方才外头厮杀闹得凶，贼人定是趁乱牵走了青骢马——马厩就在客栈西头！")])


func _follow_horse() -> void:
	var hint := "老赵掌柜　去西厩查查马缰，西墙外或许还有蹄印。"
	if _flow.has_flag("CLUE_T0_HOOF"):
		hint = "林昭　蹄印拐向西北的小树林。趁雪没盖住，赶紧追。"
	elif _flow.has_flag("CLUE_T0_BRIDLE"):
		hint = "林昭　马缰是被人割断的。去西墙外看看，可有蹄印留下。"
	_flow.discover("FLAG_T0_HORSE_SEARCH", hint)


func _won_horse(encounter: Dictionary, growth: Array) -> void:
	_flow.mark("FLAG_T0_HORSE_FOUND")
	_flow.victory(encounter, growth)
	_flow.toast("寻回青骢马，回客栈交还老赵掌柜。")


func _return_horse() -> void:
	if _flow.has_flag("FLAG_T0_HORSE_RETURNED"):
		return
	var state := _flow.state
	state.silver += 45
	state.exp += 30
	Preparations.grant(state, "blood_powder", 2)
	_flow.mark("FLAG_T0_HORSE_RETURNED")
	_flow.save()
	_flow.toast("马归原主，银钱 +45、修为 +30，获止血散两份。", true)


func _meet_daoist() -> void:
	if _flow.has_flag("FLAG_T0_WON_DAOIST_DUEL"):
		_flow.bubble("青衣游方道　铁甲悍将岿然不动，穿透、破甲方可破局。")
	elif _daoist_met_in == _flow.state.currentSeason:
		_flow.reoffer(Lines.DAOIST, [_flow.fight.bind("t0_daoist_duel", _won_duel)])
	else:
		_daoist_met_in = _flow.state.currentSeason
		var weather := "风雪夜里" if _flow.state.currentSeason == "T0" else "春寒料峭的时节"
		_flow.offer(Lines.DAOIST, [_flow.fight.bind("t0_daoist_duel", _won_duel)], {"weather": weather})


func _won_duel(encounter: Dictionary, growth: Array) -> void:
	_flow.state.worldFlags.FLAG_T1_DAOIST_DUEL = _flow.state.currentSeason == "T1"
	_flow.mark("FLAG_T0_WON_DAOIST_DUEL")
	var hero := _flow.member("protagonist")
	hero.arts.formation += 6
	var su := _flow.member("su_qingyi")
	if not su.is_empty():
		su.arts.poison = su.arts.get("poison", 0) + 9
	_flow.victory(encounter, growth, DAOIST)
	resume_pending()


func _meet_guan() -> void:
	if _flow.has_flag("FLAG_T1_LIUBEI_SPAR"):
		_flow.bubble("关羽　刀意已授，望你行侠仗义，不负手中神兵！")
		return
	var actions := [_answer_guan.bind(true), _answer_guan.bind(false)]
	if _flow.has_flag("FLAG_T1_LIUBEI_MEETING"):
		_flow.reoffer(Lines.GUAN, actions)
	else:
		_flow.offer(Lines.GUAN, actions)


func _answer_guan(accepted: bool) -> void:
	if not _flow.has_flag("FLAG_T1_LIUBEI_MEETING"):
		_flow.mark("FLAG_T1_LIUBEI_MEETING")
		_flow.save()
	if accepted:
		_flow.fight("t1_guanyu_spar", _won_guan, [], [], _lost_guan)


func _lost_guan(_encounter: Dictionary) -> void:
	_flow.save()
	_flow.bubble("张飞　哈哈，不打紧！回去再练练，咱们的酒给你们留着！")


func _won_guan(encounter: Dictionary, growth: Array) -> void:
	_flow.mark("FLAG_T1_LIUBEI_SPAR")
	_flow.victory(encounter, growth, GUAN)
	resume_pending()


func resume_pending() -> bool:
	if _flow.pending in LOCKS and not _flow.state.openedChests.get("chest_sword", false):
		_lock(LOCKS.find(_flow.pending))
		return true
	match _flow.pending:
		LETTER when not _flow.has_flag("FLAG_T0_HIDDEN_NOTE"):
			_reveal_note()
		DAOIST when _flow.has_flag("FLAG_T0_WON_DAOIST_DUEL"):
			_flow.aftermath(Lines.DAOIST_AFTER, "林昭阵法 +6、苏清漪毒术 +9！领悟【惊鸿震退掌】【三才守阵】与【太平吐纳残篇】！")
		GUAN when _flow.has_flag("FLAG_T1_LIUBEI_SPAR"):
			_flow.aftermath(Lines.GUAN_AFTER, "传奇切磋胜出！领悟金阶绝学【春秋青龙斩】！")
		_:
			return false
	return true
