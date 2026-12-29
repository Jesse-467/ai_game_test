extends RefCounted
## 东营夜袭。三项准备各自独立。战斗结果、举证结果、搜身和复命分开落盘。

const Flow = preload("res://story/story_flow.gd")
const Rewards = preload("res://story/rewards.gd")
const Preparations = preload("res://story/preparations.gd")
const Lines = preload("res://story/content/siege.gd")
const Trials = preload("res://story/content/trials.gd")
const Leads = preload("res://story/leads.gd")
const Evidence = preload("res://story/evidence.gd")
const EvidenceTrial = preload("res://story/evidence_trial.gd")
const TACTICS := {
	"t1_lamp": ["FLAG_T1_SABOTAGE_LAMP", "墨衡　哼，粗陋引雷丝，扯断！", "灯灭，敌军不再额外回气。张梁第三轮起蓄雷，最早第四轮出招，雷伤减去四分之一。"],
	"t1_incense": ["FLAG_T1_SABOTAGE_INCENSE", "苏清漪　撒入雄黄紫苏散，毒雾散了！", "烟消雾尽，毒炉不再伤人。前两轮全队中毒所受伤害减半。"],
	"t1_banner": ["FLAG_T1_SABOTAGE_FLAG", "赵云　银枪断旗，乱他军心！", "黄天狂热已散。敌军前两轮外防降低 15%，我方开局真气 +1。"],
}
const SITES := {"t1_lamp": "西坡雷灯", "t1_incense": "风口毒炉", "t1_banner": "东崖帅旗"}
const ORDER := "night_orders"
const RIDGE := "fog_ridge"
const SCOUT := "night_scout_contact"
const ARREST := "priest_arrest"
const EXTRA := "priest_extra"
const DYING := "priest_unmasked"
const SEARCH := "iron_token_search"
const MATCHED := "iron_token_matched"
const REPORT := "lu_debriefing"
const BOSS_ID := "t1_boss_zhangliang"
const PATROL_ID := "t1_night_scout"
const ALARM := "FLAG_T1_ALARM_RAISED"

var _flow: Flow
var _trial: EvidenceTrial


func _init(flow: Flow) -> void:
	_flow = flow
	_trial = EvidenceTrial.new(flow, Trials.PRIEST, _unmask)


func interact(id: String) -> void:
	if TACTICS.has(id):
		_sabotage(TACTICS[id])
		return
	match id:
		"t1_luzhi":
			_report_to_lu()
		"t1_reserve":
			Preparations.grant(_flow.state, "revival_powder")
			_flow.mark("CLUE_GZ_REVIVAL")
			_flow.save()
			_flow.toast("拾得【九转还魂散】，可令首位倒下的同伴回生。无人倒下便可留作日后之用。")
		"t1_water_vat":
			_flow.dine(id, _at_vat)
		"t1_zhangliang":
			_flow.encounter_intro(Lines.BOSS, _flow.fight.bind(BOSS_ID, _won_boss, [], [], _lost_boss))
		"t1_priest":
			_flow.save(ARREST)
			resume_pending()
		"t1_body":
			_flow.mark("CLUE_GZ_IRON_TOKEN")
			_flow.save(SEARCH)
			resume_pending()


func _report_to_lu() -> void:
	if _flow.has_flag("FLAG_T1_ZHANGLIANG_DEFEATED"):
		_flow.offer(Lines.EPILOGUE, [_flow.season_prompt])
	elif _can_report():
		_flow.save(REPORT)
		resume_pending()
	elif _flow.has_flag("FLAG_T1_BOSS_WON"):
		_flow.toast("还有线索留在东营残旗旁，请先查验密使遗物。")
	elif _flow.has_flag("FLAG_T1_NIGHT_ALERT"):
		var remaining := "、".join(standing(_flow.state.worldFlags))
		_flow.toast("三处已破，速到东营前哨迎战张梁！" if remaining.is_empty() else
			"东北林脊尚有%s。可先破敌势，也可直接迎战张梁。" % remaining)
	elif not _can_march():
		_flow.offer(Lines.INTEL, [_seek.bind(true), _seek.bind(false)])
	else:
		var watch := "今夜须提防张梁偷营。" if _flow.has_flag("FLAG_T1_ZHOUCANG_TRUST") else "东营夜雾渐浓，营外风声紧得很。"
		_flow.offer(Lines.PREPARE, [_mobilize], {"watch": watch})


func _seek(courier: bool) -> void:
	var state := _flow.state
	state.worldFlags.FLAG_T1_SEEK_COURIER = courier
	state.storyLead = Leads.COURIER if courier else Leads.FOREST
	_flow.save()


## 续演沿用与接令时相同的出征条件，单有待续段名不能绕过粮仓或军情。
func _can_march() -> bool:
	return _flow.state.currentMapId == "guangzong_camp" and _flow.has_flag("FLAG_T1_MOHENG_JOINED") \
		and not _flow.has_flag("FLAG_T1_NIGHT_ALERT") and Evidence.can_present(_flow.state, Trials.PRIEST)


func _mobilize() -> void:
	if not _flow.pending.is_empty() or not _can_march():
		return
	_flow.save(ORDER)
	resume_pending()


func _enter_ridge() -> void:
	if _flow.pending != ORDER or not _can_march():
		return
	_flow.mark("FLAG_T1_NIGHT_ALERT")
	_flow.relocate(Vector2i(78, 27))
	_flow.save(RIDGE)
	resume_pending()


func _sabotage(tactic: Array) -> void:
	if _flow.has_flag(tactic[0]):
		return
	_flow.mark(tactic[0])
	_flow.bubble(tactic[1])
	_flow.toast(tactic[2])
	if standing(_flow.state.worldFlags).is_empty() and not _flow.has_flag("FLAG_T1_FOG_MASTERY"):
		var state := _flow.state
		state.exp += 60
		Rewards.formation_all(state, 3)
		_flow.mark("FLAG_T1_FOG_MASTERY")
		_flow.toast("【夜雾奇兵】三处皆破，修为 +60，全队阵法 +3！", true)
	_flow.save()


func _at_vat(result: Dictionary) -> void:
	if result.get("alert", false):
		detected()
	elif not result.get("cancel", false):
		_flow.refresh()


func _patrol_active() -> bool:
	return _flow.state.currentMapId == "guangzong_camp" and _flow.has_flag("FLAG_T1_NIGHT_ALERT") \
		and not _flow.has_flag("FLAG_T1_BOSS_WON") and not _flow.has_flag("FLAG_T1_PATROL_CLEARED")


func detected() -> bool:
	if not _patrol_active() or _flow.in_battle or not _flow.pending.is_empty():
		return false
	_flow.mark("FLAG_T1_PATROL_SEEN")
	_flow.save(SCOUT)
	return resume_pending()


func _challenge_scout() -> void:
	# 盘中保留已遭遇的瞬间，直到胜、败或明确撤阵写下下一份快照。
	_flow.state.erase("pendingStory")
	if _flow.has_flag(ALARM):
		_flow.toast("营中已听到警锣，先击退拦路的巡哨！")
	else:
		_flow.toast("暗哨发现了你！两回合内击退他们，以免惊动大营。")
	_flow.fight(PATROL_ID, _won_scout, [], [], _lost_scout, _withdraw_scout)


## 锣声既已传出，败退、主动撤回或下一次速胜都不能抹去。保存由各自的战果出口处理。
func _alarm_sounded(encounter: Dictionary) -> bool:
	if not _flow.has_flag(ALARM) and encounter.get("alarmRaised", false):
		_flow.mark(ALARM)
	return _flow.has_flag(ALARM)


func _withdraw_scout(encounter: Dictionary) -> void:
	var alerted := _alarm_sounded(encounter)
	# defer_encounter 将巡哨重入格、警报和常驻阵位合成一次保存。
	_flow.defer_encounter(PATROL_ID)
	_flow.toast("警锣已响。避开巡哨的火光再走。" if alerted else "先在原地等火把转开，再挪步。")


func _won_scout(encounter: Dictionary, growth: Array) -> void:
	_flow.mark("FLAG_T1_PATROL_CLEARED")
	if _alarm_sounded(encounter):
		_flow.toast("营中警锣已响。巡哨已退，山脊暂时安全。")
	else:
		_flow.toast("赶在报警前击退哨兵，山脊暂时安全。")
	_flow.victory(encounter, growth)


func _lost_scout(encounter: Dictionary) -> void:
	var alerted := _alarm_sounded(encounter)
	_flow.relocate(Vector2i(78, 27))
	_flow.save()
	_flow.bubble("墨衡　已经惊动营里了！绕开火把，再寻机会。" if alerted else "墨衡　回到坡上了。等巡哨转身再走。")


## 地图任务、营中复问与败退提点共用同一份剩余目标。
static func standing(flags: Dictionary) -> PackedStringArray:
	var names := PackedStringArray()
	for site in TACTICS:
		if not flags.get(TACTICS[site][0], false):
			names.append(SITES[site])
	return names


func _lost_boss(_encounter: Dictionary) -> void:
	_flow.relocate(Vector2i(78, 27))
	_flow.save()
	var remaining := "、".join(standing(_flow.state.worldFlags))
	if remaining.is_empty():
		_flow.bubble("墨衡　三处都破了。咱先整备药囊，站稳阵眼再冲！")
	else:
		_flow.bubble("墨衡　别傻乎乎正面撞五座阵眼！趁雾色先把%s拆掉再冲！" % remaining)


func _won_boss(encounter: Dictionary, growth: Array) -> void:
	# 修为、银钱与实战成长当场结算。招式、内功、饰品在归营复命时交付。
	var loot: Dictionary = encounter.rewards
	var battle_loot := {"exp": loot.exp, "silver": loot.silver}
	_flow.mark("FLAG_T1_BOSS_WON")
	_flow.victory({"rewards": battle_loot}, growth, ARREST)
	resume_pending()


func _unmask(perfect: bool) -> void:
	if _flow.has_flag("FLAG_T1_PRIEST_EXPOSED"):
		return
	if perfect:
		_flow.mark("FLAG_T1_PRIEST_PERFECT")
		var state := _flow.state
		var hero := _flow.member("protagonist")
		state.exp += 50
		hero.attrs["int"] += 3
		_flow.toast("【三证合拢】三问无误，修为 +50，林昭悟性 +3！", true)
	_flow.mark("FLAG_T1_PRIEST_EXPOSED")
	_flow.save(EXTRA if _flow.has_flag("CLUE_CS_BLACK_CLOAK") else DYING)
	resume_pending()


func _extra_question(ask: bool) -> void:
	if _flow.pending != EXTRA:
		return
	# 明确拒问与尚未选择必须可区分，否则重进时会再问一次。
	var flags: Dictionary = _flow.state.worldFlags
	flags.FLAG_T1_ASKED_CLOAK = ask
	_flow.save(DYING)
	resume_pending()


func _dying() -> void:
	var lines: Array = []
	if _flow.has_flag("FLAG_T1_ASKED_CLOAK"):
		lines.append(Lines.QUESTION)
	lines.append_array(Lines.DYING)
	_flow.talk({"id": "T1_S21", "part": "DYING", "lines": lines}, _search_body)


func _search_body() -> void:
	_flow.discover("FLAG_T1_PRIEST_DEAD", "苏清漪　他咬碎了毒囊……师弟，快搜搜他身上那块腰牌！")


func _match_token() -> void:
	if _flow.pending == SEARCH:
		_flow.save(MATCHED)
		resume_pending()


func _can_report() -> bool:
	return _flow.state.currentMapId == "guangzong_camp" and _flow.has_flag("FLAG_T1_BOSS_WON") \
		and _flow.has_flag("FLAG_T1_TOKEN_JOINED") and not _flow.has_flag("FLAG_T1_ZHANGLIANG_DEFEATED")


func _finish() -> void:
	if _flow.pending != REPORT or not _can_report():
		return
	var state := _flow.state
	state.t1Stage = 2
	_flow.mark("FLAG_T1_ZHANGLIANG_DEFEATED")
	_flow.claim_delayed_prize(BOSS_ID)
	_flow.save()
	_flow.toast("获卢植荐书、《太学浩然诀》《百草青囊针》与墨家机括戒！", true)
	_flow.season_prompt()


func recover_required() -> bool:
	if _flow.state.currentMapId != "guangzong_camp":
		return false
	if _flow.alarm_waiting(PATROL_ID):
		return detected()
	if not _flow.has_flag("FLAG_T1_BOSS_WON") or _flow.has_flag("FLAG_T1_PRIEST_DEAD"):
		return false
	if not _flow.has_flag("FLAG_T1_PRIEST_EXPOSED"):
		_flow.save(ARREST)
	elif _flow.has_flag("CLUE_CS_BLACK_CLOAK") and not _flow.state.worldFlags.has("FLAG_T1_ASKED_CLOAK"):
		_flow.save(EXTRA)
	else:
		_flow.save(DYING)
	return resume_pending()


func resume_pending() -> bool:
	match _flow.pending:
		ORDER when _can_march():
			_flow.talk(Lines.ALERT, _enter_ridge)
		RIDGE:
			_flow.talk(Lines.RIDGE, _flow.finish_scene.bind(RIDGE))
		SCOUT when _patrol_active() and _flow.has_flag("FLAG_T1_PATROL_SEEN"):
			_challenge_scout()
		ARREST:
			_flow.offer(Lines.ARREST, [_trial.start])
		EXTRA:
			_flow.offer(Lines.CLOAK, [_extra_question.bind(true), _extra_question.bind(false)])
		DYING:
			_dying()
		SEARCH:
			_flow.offer(Lines.SEARCH, [_match_token])
		MATCHED:
			_flow.talk(Lines.TOKEN, _flow.discover.bind("FLAG_T1_TOKEN_JOINED", "林昭　回帅帐，向卢公复命。"))
		REPORT when _can_report():
			_flow.talk(Lines.DAWN, _finish)
		_:
			return _trial.resume_pending()
	return true
