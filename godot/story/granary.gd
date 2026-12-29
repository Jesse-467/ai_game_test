extends RefCounted
## 广宗巡营、火场和董明公堂。受命后封存相关前置对话，四处勘查允许任意先后。

const Flow = preload("res://story/story_flow.gd")
const Rewards = preload("res://story/rewards.gd")
const Lines = preload("res://story/content/granary.gd")
const Trials = preload("res://story/content/trials.gd")
const EvidenceTrial = preload("res://story/evidence_trial.gd")
const MO := "mo_joined"
const DEFEND := "granary_defence"
# 只列三处主证。董明靴底的蜡渣属于额外观察，不占搜查进度。
const CORE_CLUES := {
	"t1_fire_pot": ["CLUE_GZ_FIRE_POT", "焦罐机括", "仓前灰烬"],
	"t1_cook": ["CLUE_GZ_COOK", "老孙证词", "西侧灶台"],
	"t1_wax_note": ["CLUE_GZ_WAX_NOTE", "后栅密条", "仓后木栅"],
}

var _flow: Flow
var _trial: EvidenceTrial


func _init(flow: Flow) -> void:
	_flow = flow
	_trial = EvidenceTrial.new(flow, Trials.GRANARY, _judgement)


func interact(id: String) -> void:
	match id:
		"yellow_gate_clerk":
			_flow.talk(Lines.GATE, _flow.discover.bind("FLAG_T1_CAMP_GATE", "林昭　先看校场、工坊，再去中军帐。"))
		"t1_luzhi":
			_meet_lu()
		"t1_drill":
			_flow.offer(Lines.DRILL, [_flow.fight.bind("t1_camp_drill", _won_drill)])
		"t1_quiver":
			_quiver()
		"t1_wrench":
			_flow.talk(Lines.WRENCH, _give_tool)
		"t1_moheng", "t1_dongming":
			_workshop()
		"t1_fire_pot":
			var detail := "这和墨兄方才演示的手艺正相反。" if _flow.has_flag("CLUE_MOHENG_CRAFT_KNOWN") else ""
			_flow.talk(Lines.POT, _take.bind(id), {"craft": detail})
		"t1_cook":
			_flow.talk(Lines.COOK, _take.bind(id))
		"t1_wax_note":
			_flow.talk(Lines.NOTE, _take.bind(id))


func _won_drill(encounter: Dictionary, growth: Array) -> void:
	var first := not _flow.has_flag("FLAG_T1_DRILL_WON")
	if first:
		var hero := _flow.member("protagonist")
		hero.arts.formation += 2
	_flow.mark("FLAG_T1_DRILL_WON")
	_flow.victory(encounter, growth)
	if first:
		_flow.toast("教头相赠【北军破甲心得】，林昭阵法 +2。")


func _quiver() -> void:
	if _flow.has_flag("CLUE_GZ_QUIVER"):
		return
	var response := "这箭身上的木纹，和常山缴来的毒箭如出一辙。" if _flow.has_flag("CLUE_CS_BROKEN_ARROW") else "这箭筒虽旧，箭杆上的木纹倒还清楚。"
	_flow.discover("CLUE_GZ_QUIVER", "林昭　" + response)
	_flow.toast("从废箭筒里拾得【铁箭矢材料】。")


func _give_tool() -> void:
	_flow.mark("CLUE_MOHENG_CRAFT_KNOWN")
	_flow.save()
	_flow.toast("记下北宗顺时针三齿铜簧，墨衡好感 +5。")


func _workshop() -> void:
	if not _flow.has_flag("FLAG_T1_GRANARY_FIRE"):
		if _flow.has_flag("CLUE_MOHENG_CRAFT_KNOWN"):
			_flow.bubble("墨衡　北宗用三齿铜簧配松脂！啧，记住了就别挡着老子修弩。")
		else:
			_flow.talk(Lines.MO_CRAFT, _flow.discover.bind("FLAG_T1_WRENCH_REQUEST", "墨衡　扳手就在西边。"))
	elif not _flow.has_flag("FLAG_T1_INVESTIGATING"):
		_flow.talk(Lines.FIRE, _open_inquiry)
	elif _flow.has_flag("FLAG_T1_DONG_EXPOSED"):
		_defend()
	else:
		var missing := outstanding(_flow.state.worldFlags)
		var action := "证物齐备，当众指认真凶！" if missing.is_empty() else "核对手中的证物（%s）" % progress(missing)
		var prompt: Dictionary = Lines.ACCUSE.duplicate()
		if _flow.has_flag("CLUE_GZ_BOOT"):
			prompt.choices = Lines.ACCUSE.choices.duplicate()
			prompt.choices[1] = "【复核】回想董明靴沿的蜡渣"
		_flow.offer(prompt, [_accuse, _observe], {"accusation": action})


func _meet_lu() -> void:
	if _flow.has_flag("FLAG_T1_LUZHI_WARNING"):
		_flow.bubble("卢植　我坐镇中军，你们速往西营三号粮仓！")
	elif not _flow.has_flag("FLAG_T1_HEALED_ELDER"):
		_flow.discover("FLAG_T1_LU_NEEDS_ARROW", "赵云　先回常山查看周伯的箭伤。有了铁证，才能向卢公禀报。")
	else:
		_flow.talk(Lines.LU, _warn_lu)


func _warn_lu() -> void:
	if _flow.has_flag("FLAG_T1_LUZHI_WARNING"):
		return
	var state := _flow.state
	state.t1Stage = 1
	_flow.mark("FLAG_T1_LUZHI_WARNING")
	_flow.mark("FLAG_T1_GRANARY_FIRE")
	_flow.save()
	_flow.toast("急赴西营三号粮仓，查明火情！")


func _open_inquiry() -> void:
	_flow.mark("FLAG_T1_INVESTIGATING")
	_flow.save()
	_flow.toast("查验焦罐、盘问伙夫、绕到仓后。证物齐备后与董明对质。")


func _take(id: String) -> void:
	var clue: Array = CORE_CLUES[id]
	if _flow.has_flag(clue[0]):
		return
	_flow.mark(clue[0])
	_flow.save()
	var missing := outstanding(_flow.state.worldFlags)
	var next := "可与董明对质。" if missing.is_empty() else "已收入证物袋。"
	_flow.toast("西仓 %s　%s · %s" % [progress(missing), clue[1], next])


static func outstanding(flags: Dictionary) -> PackedStringArray:
	var missing := PackedStringArray()
	for id in CORE_CLUES:
		if not flags.get(CORE_CLUES[id][0], false):
			missing.append(id)
	return missing


static func progress(missing: PackedStringArray) -> String:
	return "%d/%d" % [CORE_CLUES.size() - missing.size(), CORE_CLUES.size()]


func _observe() -> void:
	if _flow.has_flag("CLUE_GZ_BOOT"):
		_flow.bubble("林昭　左靴沿上那几粒黄蜡，已记在证物袋里。")
		return
	_flow.discover("CLUE_GZ_BOOT", "林昭　他左脚战靴边缘还沾着几粒没蹭干净的黄色中原蜜蜡渣！")


func _accuse() -> void:
	var missing := outstanding(_flow.state.worldFlags)
	if not missing.is_empty():
		var places := PackedStringArray()
		for id in missing:
			places.append(CORE_CLUES[id][2])
		_flow.toast("西仓 %s　还须察看%s。" % [progress(missing), "、".join(places)])
		return
	_trial.start()


func _judgement(perfect: bool) -> void:
	if _flow.has_flag("FLAG_T1_DONG_EXPOSED"):
		return
	var state := _flow.state
	var hero := _flow.member("protagonist")
	if _flow.has_flag("CLUE_GZ_BOOT"):
		hero.attrs["int"] += 2
		_flow.toast("靴上残蜡与证言相合，林昭悟性 +2。")
	if perfect:
		_flow.mark("FLAG_T1_GRANARY_PERFECT")
		hero.attrs["int"] += 2
		state.exp += 40
		_flow.toast("【舌战完胜】三问无误，修为 +40，林昭悟性 +2！", true)
	_flow.mark("FLAG_T1_DONG_EXPOSED")
	_flow.save(DEFEND)
	_defend()


func _defend() -> void:
	_flow.talk(Lines.BATTLE, _start_defence)


func _can_defend() -> bool:
	return _flow.state.currentMapId == "guangzong_camp" and _flow.has_flag("FLAG_T1_DONG_EXPOSED") \
		and not _flow.has_flag("FLAG_T1_MOHENG_JOINED")


func _start_defence() -> void:
	if not _can_defend():
		return
	if _flow.pending == DEFEND:
		# 判词与首战共用一份进度，主动撤回则另存现场，重进不再复判。
		_flow.state.erase("pendingStory")
	_flow.fight("t1_camp_supply", _won_supply, ["mo_heng"])


func _won_supply(encounter: Dictionary, growth: Array) -> void:
	_flow.recruit("mo_heng", ["basic_blade", "iron_bulwark", "mechanism_bolt", "mojia_aegis"])
	if _flow.has_flag("CLUE_MOHENG_CRAFT_KNOWN"):
		Rewards.bond(_flow.member("mo_heng"), 5)
	_flow.mark("FLAG_T1_MOHENG_JOINED")
	_flow.victory(encounter, growth, MO)
	resume_pending()


func resume_pending() -> bool:
	if _flow.pending == DEFEND and _can_defend():
		_defend()
		return true
	if _flow.pending == MO:
		_flow.aftermath(Lines.MO_JOIN, "墨衡同行，四人合练【奇门八卦阵】。南营与东南林地还有动静。", true)
		return true
	return _trial.resume_pending()
