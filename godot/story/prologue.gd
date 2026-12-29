extends RefCounted
## 序章主线。决定与回复分成两个可恢复的片段，读档时绝不重发已结算的奖励。

const Flow = preload("res://story/story_flow.gd")
const Rewards = preload("res://story/rewards.gd")
const ShiReturn = preload("res://story/shi_return.gd")
const InnPlan = preload("res://world/regions/inn_plan.gd")
const Lines = preload("res://story/content/prologue.gd")
const Spring = preload("res://story/content/village.gd")

enum Stage { LETTER = 0, AMBUSH = 1, MEET_SHI = 2, TRACK = 3, DONE = 4 }
const LETTER := "letter_decision"
const ANSWER := "letter_answer"
const PEASANT := "peasant_decision"
const RECOVERY := "inn_recovery"
const RESPONSE := "shi_arrival"
const END := "blood_scroll"
const SCROLL := "spring_scroll"
const ROAD := "spring_road"

var _flow: Flow
var _stage: int:
	get:
		return int(_flow.state.t0Stage)


func _init(flow: Flow) -> void:
	_flow = flow


func begin() -> void:
	if _flow.state.currentSeason != "T0" or _stage != Stage.LETTER:
		return
	if _flow.pending.is_empty():
		_flow.save(LETTER)
	resume_pending()


func interact(id: String) -> void:
	match id:
		"su_qingyi":
			if _stage == Stage.LETTER:
				begin()
			elif _stage == Stage.DONE:
				_flow.offer(Lines.DEPART, [_flow.season_prompt])
			else:
				_flow.talk(Lines.SU_ADVICE)
		"ambush_scout":
			_ambush()
		"t0_poison_wine":
			_flow.talk(Lines.WINE, _flow.dine.bind("t0_poison_wine", _at_west_table))
		"t0_ash":
			_flow.discover("CLUE_T0_ASH", "苏清漪　刚撒下不到一炷香，带着冰蟾五毒的腥味！")
		"t0_black_arrow":
			_flow.discover("CLUE_T0_BLACK_ARROW", "史阿　洛阳中常侍封谞府上的特制黑羽箭！洛阳伏击顾师叔现场留下的就是这种箭——师叔现场未见尸身，极可能还活着！")
		"xuanfu_boss":
			_flow.talk(Lines.XUANFU, _flow.fight.bind("t0_boss", _won_xuanfu))
		"t0_blood_scroll":
			_flow.save(END)
			resume_pending()


func _choose_letter(vowed: bool) -> void:
	if _stage != Stage.LETTER or _flow.pending != LETTER:
		return
	var flags: Dictionary = _flow.state.worldFlags
	flags.FLAG_T0_VOWED_TO_FIND_MASTER = vowed
	flags.FLAG_T0_ASKED_LAST_WORDS = not vowed
	if vowed:
		Rewards.bond(_flow.member("su_qingyi"), 3)
	_flow.save(ANSWER)
	resume_pending()


func _accept_letter() -> void:
	if _stage != Stage.LETTER or _flow.pending != ANSWER:
		return
	var state := _flow.state
	state.t0Stage = Stage.AMBUSH
	_flow.save()
	if _flow.has_flag("FLAG_T0_VOWED_TO_FIND_MASTER"):
		_flow.toast("同门一诺，苏清漪羁绊 +3。")
	_flow.toast("老赵掌柜在柜台备了驱寒热茶。可先逛逛客栈，看看师父留下的机簧箱。")


func _at_west_table(result: Dictionary) -> void:
	if result.get("cancel", false):
		return
	if _flow.has_flag("FLAG_T0_SPOTTED_POISON"):
		_flow.mark("FLAG_T0_SPOTTED_POISON")
		_flow.save()
	if result.get("alert", false):
		_ambush()
	elif _flow.has_flag("FLAG_T0_WINE_SETTLED"):
		_flow.refresh()


func _ambush() -> void:
	var scene := Lines.AMBUSH
	if _flow.has_flag("FLAG_T0_SPOTTED_POISON"):
		scene = Lines.AMBUSH_EXPOSED
	elif _flow.has_flag("FLAG_T0_REFUSED_WINE") or _flow.has_flag("FLAG_T0_COUNTER_POISONED"):
		scene = Lines.AMBUSH_REJECTED
	elif not _flow.has_flag("FLAG_T0_WINE_SETTLED"):
		scene = Lines.AMBUSH_DIRECT
	_flow.talk(scene, _start_ambush)


func _start_ambush() -> void:
	_flow.fight("t0_ambush", _won_ambush, [], [], _lost_ambush)


func _lost_ambush(_encounter: Dictionary) -> void:
	var flags: Dictionary = _flow.state.worldFlags
	var settled := _flow.has_flag("FLAG_T0_WINE_SETTLED")
	var drank := settled and not _flow.has_flag("FLAG_T0_SPOTTED_POISON") \
		and not _flow.has_flag("FLAG_T0_REFUSED_WINE") and not _flow.has_flag("FLAG_T0_COUNTER_POISONED")
	flags.erase("FLAG_T0_WINE_SETTLED")
	flags.erase("FLAG_T0_SPOTTED_POISON")
	flags.erase("FLAG_T0_REFUSED_WINE")
	flags.erase("FLAG_T0_COUNTER_POISONED")
	_flow.relocate(InnPlan.FRONT.get_center() + Vector2i.UP)
	if drank:
		_flow.save(RECOVERY)
		resume_pending()
	else:
		_flow.save()
		if not settled:
			_flow.bubble("苏清漪　门外脚步声果然有蹊跷。先回店里打听打听。")
		elif not _flow.state.openedChests.get("chest_sword", false):
			_flow.bubble("苏清漪　先回店里歇一歇。师父留下的机簧箱还没开呢。")
		else:
			_flow.toast("退回醉雪客栈。西桌仍有酒，可另作打算。")


func _won_ambush(encounter: Dictionary, growth: Array) -> void:
	_flow.add_item("poison_sleep_powder")
	_flow.victory(encounter, growth, PEASANT)
	_flow.toast("从暗桩身上收得【蒙汗迷神散】一份。")
	resume_pending()


func _decide_peasant(spared: bool) -> void:
	if _stage != Stage.AMBUSH or _flow.pending != PEASANT:
		return
	var state := _flow.state
	state.worldFlags.FLAG_T0_SPARED_PEASANT = spared
	state.worldFlags.FLAG_T0_PEASANT_DETAINED = not spared
	state.t0Stage = Stage.MEET_SHI
	if spared:
		state.exp += 30
		Rewards.bond(_flow.member("su_qingyi"), 5)
	else:
		state.silver += 55
	_flow.save(RESPONSE)
	resume_pending()


func _invite_shi() -> void:
	if _stage != Stage.MEET_SHI or _flow.pending != RESPONSE:
		return
	var state := _flow.state
	_flow.recruit("shi_a", ["wangyue_cross"])
	state.t0Stage = Stage.TRACK
	state.erase("storyLead")
	_flow.save()
	if _flow.has_flag("FLAG_T0_SPARED_PEASANT"):
		_flow.toast("仁心放走流民，修为 +30，苏清漪羁绊 +5。")
	else:
		_flow.toast("获官府悬赏银钱 +55。")
	_flow.toast("史阿临时助战入队！向东追踪雪地里的符灰。", true)


func _won_xuanfu(encounter: Dictionary, growth: Array) -> void:
	_flow.mark("FLAG_T0_XUANFU_DOWN")
	_flow.victory(encounter, growth)
	_flow.bubble("林昭　雪地里落了一卷黄帛，上头有血迹！")


func _finish_winter() -> void:
	if _flow.pending != END:
		return
	var state := _flow.state
	_flow.mark("FLAG_T0_HELPED_SHIA")
	state.t0Stage = Stage.DONE
	_flow.finish_chapter(END)


func transition() -> void:
	if _stage != Stage.DONE or _flow.state.currentSeason != "T0" or not _flow.pending.is_empty():
		return
	var state := _flow.state
	ShiReturn.remember(state, _flow.db)
	Rewards.depart(state, "shi_a")
	state.erase("storyLead")
	state.erase("retryTrigger")
	state.currentSeason = "T1"
	state.t1Stage = 0
	_flow.save(SCROLL)
	resume_pending()


func _ride_south() -> void:
	if _flow.pending == SCROLL:
		_flow.travel("changshan_village", ROAD)
		resume_pending()


## 仅当没有可用的待续片段时，从不可自由活动的阶段找回下一步。
## 补演只读已经确认的选择，不重复授予羁绊或战利品。
func recover_required() -> bool:
	if _flow.state.currentSeason == "T1":
		if _flow.state.currentMapId != "zhuojun_inn" or _flow.has_flag("FLAG_T1_ZHAOYUN_JOINED"):
			return false
		_flow.save(SCROLL)
	elif _stage == Stage.LETTER:
		var answered := _flow.has_flag("FLAG_T0_VOWED_TO_FIND_MASTER") or _flow.has_flag("FLAG_T0_ASKED_LAST_WORDS")
		_flow.save(ANSWER if answered else LETTER)
	elif _stage == Stage.MEET_SHI:
		_flow.save(RESPONSE)
	elif _stage == Stage.AMBUSH and _flow.alarm_waiting("t0_ambush"):
		_ambush()
		return true
	else:
		return false
	return resume_pending()


func resume_pending() -> bool:
	match _flow.pending:
		LETTER when _stage == Stage.LETTER:
			_flow.offer(Lines.LETTER, [_choose_letter.bind(true), _choose_letter.bind(false)])
		ANSWER when _stage == Stage.LETTER:
			var reply := Lines.VOW if _flow.has_flag("FLAG_T0_VOWED_TO_FIND_MASTER") else Lines.SECRET
			_flow.talk({"id": "T0_S01", "part": "LETTER_REPLY", "lines": [reply, Lines.FOOTSTEPS]}, _accept_letter)
		PEASANT when _stage == Stage.AMBUSH:
			_flow.offer(Lines.PEASANT, [_decide_peasant.bind(true), _decide_peasant.bind(false)])
		RECOVERY when _stage == Stage.AMBUSH:
			_flow.talk(Lines.AMBUSH_RECOVERY, _flow.finish_scene.bind(RECOVERY))
		RESPONSE when _stage == Stage.MEET_SHI:
			var outcome := Lines.MERCY if _flow.has_flag("FLAG_T0_SPARED_PEASANT") else Lines.DETAIN
			_flow.talk({"id": "T0_S05", "part": "SHI_ARRIVAL", "lines": [outcome, Lines.SHI]}, _invite_shi)
		END when _stage == Stage.TRACK:
			_flow.talk(Lines.BLOOD_SCROLL, _finish_winter)
		SCROLL when _flow.state.currentSeason == "T1":
			_flow.intermission(Spring.SCROLL_ERA, Spring.SCROLL_TITLE, Spring.SCROLL_TEXT, _ride_south)
		ROAD when _flow.state.currentSeason == "T1":
			_flow.talk(Spring.ROAD, _flow.finish_scene.bind(ROAD))
		_:
			return false
	return true
