extends RefCounted
## 常山。先接应乡勇，赵云守桥后为乡里暂留，辞乡才开放其他据点。

const Flow = preload("res://story/story_flow.gd")
const Rewards = preload("res://story/rewards.gd")
const Lines = preload("res://story/content/village.gd")
const Cases = preload("res://story/village_cases.gd")

const SCOUTS := "road_victory"
const GATE := "gate_challenge"
const TOKEN := "gate_token"
const OBSERVE := "gate_observe"
const NIGHT := "bridge_night"
const MORNING := "bridge_morning"
const FAREWELL := "zhao_farewell"
const OATHS := [
	["FLAG_T1_ZHAO_DEFEND", 8],
	["FLAG_T1_ZHAO_LEADER", 6],
	["FLAG_T1_ZHAO_TRUTH", 5],
]

var _flow: Flow
var _cases: Cases


func _init(flow: Flow) -> void:
	_flow = flow
	_cases = Cases.new(flow)


func interact(id: String) -> void:
	match id:
		"t1_millet":
			_flow.dine(id)
		"t1_cart":
			_flow.discover("CLUE_CS_CART", "林昭　连官道驿亭都被烧了。车轮上有新鲜刀痕。")
			_flow.toast("拾得止血草 ×2、残破布告《太平道甲子檄文》。")
		"t1_child":
			_flow.encounter_intro(Lines.SCOUTS, _flow.fight.bind("t1_road_scouts", _won_scouts))
		"t1_tiezhu":
			_flow.save(GATE)
			resume_pending()
		"t1_zhaoyun":
			_flow.encounter_intro(Lines.BRIDGE, _flow.fight.bind("t1_changshan_raid", _won_bridge, ["zhao_yun"]))
		"t1_zhao_leave":
			var note := "" if _flow.has_flag("FLAG_T1_HEALED_ELDER") else "周伯的箭伤未愈，最好先去祠堂看看。"
			_flow.offer(Lines.LEAVE, [_leave], {"unfinished": note})
		"t1_spear_page":
			_flow.mark("CLUE_CS_SPEAR_PAGE")
			if not _flow.has_flag("FLAG_T1_ZHAOYUN_JOINED"):
				_flow.toast("槐根下寻得【常山基础枪诀残页】，赵云辞乡时会细读。")
			_read_manual()
			_flow.save()
		"t1_aqing_home":
			_flow.bubble("阿青　周伯借给我们两亩田。等秋后收了麦，给你们烙饼吃！")
		"t1_atie_home":
			_flow.bubble("阿铁　这儿没人逼俺扛云梯了。能跟妹妹安稳种地，真好。")
		_:
			_cases.interact(id)


func _won_scouts(encounter: Dictionary, growth: Array) -> void:
	_flow.mark("FLAG_T1_ROAD_CLEAR")
	_flow.victory(encounter, growth, SCOUTS)
	resume_pending()


func _show_token(shown: bool) -> void:
	if _flow.pending != GATE:
		return
	_flow.save(TOKEN if shown else OBSERVE)
	resume_pending()


func _gate_reply(shown: bool) -> void:
	var response := "原来是小豆子的木牌！" if shown else "这……有理！"
	_flow.talk(Lines.GATE_OPEN, _pass_gate.bind(shown), {"response": response, "branch": "token" if shown else "observe"})


func _pass_gate(shown: bool) -> void:
	if _flow.pending not in [TOKEN, OBSERVE]:
		return
	if shown:
		_flow.mark("FLAG_T1_TOKEN_SHOWN")
	else:
		_flow.mark("FLAG_T1_GATE_OBSERVED")
	_flow.discover("FLAG_T1_GATE_OPEN", "铁柱　东桥就在前头，快去帮子龙哥！")


func _won_bridge(encounter: Dictionary, growth: Array) -> void:
	# 临时同行者也应获得本场实战成长。正式辞乡前限制远行，并保留村口会面点。
	_flow.recruit("zhao_yun", ["basic_spear", "changshan_spear", "dragon_counter"])
	_flow.mark("FLAG_T1_BRIDGE_SAVED")
	_flow.victory(encounter, growth, NIGHT)
	resume_pending()


func _night() -> void:
	var memory := Lines.MERCY_MEMORY if _flow.has_flag("FLAG_T0_SPARED_PEASANT") else Lines.DETAIN_MEMORY
	var replies := []
	for option in OATHS:
		replies.append(_oath.bind(option[0], option[1]))
	_flow.offer(Lines.NIGHT, replies, {"memory": memory})


func _oath(key: String, amount: int) -> void:
	if _flow.pending != NIGHT:
		return
	_flow.mark(key)
	Rewards.bond(_flow.member("zhao_yun"), amount)
	_flow.save(MORNING)
	_flow.toast("祠堂夜话，赵云羁绊 +%d。" % amount)
	resume_pending()


func _morning() -> void:
	if _flow.pending != MORNING:
		return
	_flow.mark("FLAG_T1_CS_NIGHT_DONE")
	_flow.relocate(Vector2i(23, 23))
	_flow.save()
	_flow.toast("天已大亮。可施医救周伯、查看东岸水车，整备后与西村口赵云辞乡。")


func _read_manual() -> void:
	if not _flow.has_flag("FLAG_T1_ZHAOYUN_JOINED") or not _flow.has_flag("CLUE_CS_SPEAR_PAGE"):
		return
	if _flow.has_flag("FLAG_T1_SPEAR_STUDIED"):
		return
	_flow.mark("FLAG_T1_SPEAR_STUDIED")
	var state := _flow.state
	var zhao := _flow.member("zhao_yun")
	zhao.weapons.spear += 3
	state.exp += 25
	_flow.toast("赵云研读枪诀残页，枪戟 +3，修为 +25。", true)


func _leave() -> void:
	if not _flow.has_flag("FLAG_T1_ZHAOYUN_JOINED"):
		_flow.save(FAREWELL)
		resume_pending()


func _depart() -> void:
	if _flow.pending != FAREWELL:
		return
	_flow.mark("FLAG_T1_ZHAOYUN_JOINED")
	_read_manual()
	_flow.save()
	_flow.toast("【赵云】正式同行。行脚图现可往返广宗大营与涿郡。", true)
	_flow.menu("map")


func recover_required() -> bool:
	if not _flow.has_flag("FLAG_T1_BRIDGE_SAVED") or _flow.has_flag("FLAG_T1_CS_NIGHT_DONE"):
		return false
	for oath in OATHS:
		if _flow.has_flag(oath[0]):
			_flow.save(MORNING)
			return resume_pending()
	_flow.save(NIGHT)
	return resume_pending()


func resume_pending() -> bool:
	match _flow.pending:
		SCOUTS:
			_flow.aftermath(Lines.PATROL_TOKEN, "获得【真定巡夜木牌】。沿官道向东，去西村口见铁柱。")
		GATE:
			_flow.offer(Lines.GATE, [_show_token.bind(true), _show_token.bind(false)])
		TOKEN, OBSERVE:
			_gate_reply(_flow.pending == TOKEN)
		NIGHT:
			_night()
		MORNING:
			_flow.talk(Lines.MORNING, _morning)
		FAREWELL:
			var healed := _flow.has_flag("FLAG_T1_HEALED_ELDER")
			_flow.talk(Lines.FAREWELL, _depart, {
				"elder": "t1_injured_elder" if healed else "t1_tiezhu",
				"village": "常山乡亲已无大碍，" if healed else "桥头有乡勇守着，周伯的箭伤还须尽早回来照看。",
			})
		_:
			return _cases.resume_pending()
	return true
