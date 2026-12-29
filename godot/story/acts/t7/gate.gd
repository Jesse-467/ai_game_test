extends "res://story/acts/section.gd"
## 终局只根据真实选择与已完成的改命列出可走的路，长安胜利和同伴誓约不并入六项。
const Legacy = preload("res://core/legacy.gd")
const Changan = preload("res://story/acts/t7/changan.gd")
const Meiwu = preload("res://story/acts/t7/meiwu.gd")
const READY := "FLAG_T7_GATE_ALERT"
const SAVED := "FLAG_CHANGAN_SAVED"
const FIRST := "FLAG_T7_STAKES_FIRST"
const FIRE := "FLAG_T7_GATE_STAKES"
const FORM := "FLAG_T7_GATE_FORMATION"
const AID := "FLAG_T7_MASTER_AID"
const MASTER := "gu_chenzhou"
const WISHES := {
	"guhong": "创孤鸿阁，护佑九州百姓",
	"qunxiong": "留身乱世，静观曹刘孙争霸",
	"canyang": "独自西行，再寻这把剑的答案",
	"qingnang": "厌倦庙堂血火，与师姐携师归隐",
}
const COSTS := [
	"FLAG_T0_PEASANT_DETAINED", "FLAG_T3_LIMITED_RESCUE", "FLAG_T4_COURT_DECLINED",
	"FLAG_T6_DENIED_AID", "FLAG_T6_SILENT", "FLAG_T7_CAI_DECLINED",
]


func install() -> void:
	point("t7_gate_call", "FLAG_T7_JAIL_DONE", READY, _before_siege, 4.0)
	point("t7_stakes", [READY, "!" + SAVED, "!" + FIRE], FIRST, _first_row)
	point("t7_stakes_second", [FIRST, "!" + SAVED], FIRE, _stake)
	point("t7_form", [READY, "FLAG_XUSHU_FREE", "!" + SAVED], FORM, "t7_defenders")
	point("t7_master_aid", [READY, "!" + SAVED], "", "t7_mentor")
	sites.verbs("t7_master_aid", {AID: "换阵"})
	sites.notice("t7_stakes", "墨衡　门洞前还有几辆车能挪动。", "", 3.0)
	sites.notice("t7_form", "徐庶　沙盘上，城门与城楼正好相望。", "", 3.0)
	point("t7_gate_final", READY, SAVED, "t7_final", Rect2i(-4, -4, 9, 8))
	point("t7_epilogue", SAVED, "", _resolve)
	_siege()
	_defence()
	_endings()


## 接防会关闭远行和西门送客。未曾遇见的隐事不出现在提醒里。
func _unfinished() -> PackedStringArray:
	var matters := PackedStringArray()
	if has(Changan.ESCORT) and not has(Changan.RELEASED):
		matters.append("西坊女子还没送到西门")
	if number(Meiwu.WAITING) > 0 and not has(Meiwu.WORKERS):
		matters.append("郿坞的巧匠还被缚在私库")
	return matters


func _before_siege() -> void:
	go("t7_call" if _unfinished().is_empty() else "t7_priorities")


func _priorities() -> Dictionary:
	return {"matters": "，".join(_unfinished())}


func _delay_call() -> void:
	sites.hold("t7_gate_call")
	flow.save()


func _siege() -> void:
	ask("t7_priorities", "T7_S05", [
		["protagonist", "望向朱雀门", "{matters}。一旦接防，便不能回头了。"],
	], [["先退回城中，安顿妥当再来", _delay_call], ["不再回头，赶赴朱雀门", "t7_call"]], {}, _priorities)
	say("t7_call", "T7_S05", [
		["t7_gate_call", "从城南奔来", "[EMOTE:!][SHAKE:H]王司徒不肯赦免凉州旧部，李傕、郭汜已经纠合十万铁骑杀回来了！", "beacon"],
		["shi_a_perm", "握紧剑柄", "王允殉国，吕布弃城东逃。{prediction}"],
		["t7_boy", "被人潮推到门洞边", "娘！娘——"],
		["t7_gu", "持剑站上城头", "往后退！给妇孺让开门洞。昭儿，今日师父也陪你们守这一城。"],
		["protagonist", "横剑挡住蜂拥人潮", "[SHAKE:M]守住朱雀门，先让乡亲们过去！"],
	], _arrival, {}, _news)
	say("t7_reply", "T7_S05", [
		["t7_gao", "玄黑大旗逆流而来·单膝按刀", "[SHAKE:M]温侯已出城东去，某本该随行。然阳人一战不杀伤卒之恩，高顺未敢忘——凉州乱兵屠戮长安百姓，陷阵营不耻与之为伍！", "distant_hoof"],
		["t7_gao", "嗓音沙哑·震彻云霄", "[SHAKE:H][FLASH:GOLD]今日，高顺借三百死士，陪林少侠守这朱雀门三炷香！"],
		["t7_ironguard", "玄甲长刀顿地·齐声高喝", "[SHAKE:M]陷阵营护民出城！", "SFX_HEAVY_STOMP"],
	], _ranks, {"prelude_ms": 820})


func _news() -> Dictionary:
	var warning := "出主意让他们回师的，正是茶楼里那位贾文和！" if has("FLAG_T7_JIAXU_HEARD") else "听说是西凉谋士贾诩献的策。十日之间，长安已成死地。"
	return {"prediction": warning}


func _has_promise() -> bool:
	return has("FLAG_T5_GAOSHUN_MET") and has("FLAG_T6_GAOSHUN_MERCY")


func _arrival() -> void:
	if _has_promise():
		go("t7_reply")
	else:
		_ranks()


func _ranks() -> void:
	if _has_promise():
		recruit("gao_shun_ally", ["xianzhen_unbroken"])
		mark("FLAG_GAOSHUN_BOND")
		flow.toast("高顺率陷阵营折返，可在编队中请他上阵。", true)
	complete(READY, "先布城防、整备阵容。若要师父助阵，去城头与他商议。")


func _defence() -> void:
	ask("t7_defenders", "T7_S06", [
		["xu_shu", "在沙盘上点出城门与城楼", "若在城头布下九宫八卦守城阵，便能护住门下的同伴。"],
	], [["请元直登城布阵", _formation], ["先整备队伍", ""]])
	ask("t7_mentor", "T7_S06", [
		["t7_gu", "轻按剑鞘", "昭儿，是要师父守着城头，还是同你去门下迎敌？"],
	], [["请师父同阵{reserve}", _assist.bind(true)], ["请师父留守城头，按原队列迎战", _assist.bind(false)],
		["先不更动", ""]], {}, _mentor_plan)
	ask("t7_final", "T7_S06", [
		["t7_gate_final", "凉州军破城锤直逼门洞", "[SHAKE:H]撞开城门！随我踏平长安！", "distant_hoof"],
		["protagonist", "{defence}", "[FLASH:GOLD][SHAKE:M]不退半步！"],
	], [["迎战樊稠，死守门洞{company}", fight("t7_boss_zhueque_final", SAVED, "t7_dawn", {
		"guests": _assistants, "retry": "t7_gate_final", "fallback": sites.cell_for("t7_gate_call") + Vector2i.UP * 3,
		"hint": "墨衡　城门还能再撑一会儿，快重整阵势！"
	})], ["退回门内重新整备", _retire]], {"encounter": "t7_boss_zhueque_final", "prelude_ms": 560}, _defence_plan)
	say("t7_dawn", "T7_S06", [
		["su_qingyi", "夕阳下回望城门", "最后一批百姓都进了秦岭山道……师弟，我们守住了。"],
		["protagonist", "挑落先锋旗·收剑回望城头孤灯", "这盏灯，还亮着。"],
	], _resolve, {"prelude_ms": 810})


func _first_row() -> void:
	flow.sound("SFX_HEAVY_STOMP")
	discover(FIRST, "墨衡　头一排就位了！往南再摆一排，才能拦住冲锋。")


func _stake() -> void:
	flow.sound("SFX_HEAVY_STOMP")
	discover(FIRE, "墨衡　两排玄铁拒马车都架稳了！凉州骑兵冲不进门洞。")


func _formation() -> void:
	flow.sound("SFX_FORMATION_ON")
	discover(FORM, "徐庶　城头九宫守阵已成，诸位且放心迎敌！")


func _mentor_plan() -> Dictionary:
	var name := flow.guest_reserve(MASTER)
	return {"reserve": "" if name.is_empty() else "（%s暂歇）" % name}


## 与师父商议后仍可改队。临战重新询问出阵名单，不沿用先前的末席姓名。
func _defence_plan() -> Dictionary:
	var defences := PackedStringArray()
	if has(FIRE):
		defences.append("拒马两排已成")
	elif has(FIRST):
		defences.append("拒马仅布一排")
	if has(FORM):
		defences.append("元直守阵")
	var company := ""
	if has(AID):
		var name := flow.guest_reserve(MASTER)
		company = "（师父助阵）" if name.is_empty() else "（师父助阵，%s暂歇）" % name
	return {"defence": "众人并肩横列朱雀门前" if defences.is_empty() else " · ".join(defences), "company": company}


func _assist(join: bool) -> void:
	flags[AID] = join
	flow.save()
	flow.toast("顾沉舟愿亲自助阵。" if join else "顾沉舟留守城头，众人依原队列出阵。")


func _assistants() -> Array:
	return [MASTER] if has(AID) else []


func _retire() -> void:
	sites.hold("t7_gate_final")
	flow.save()


func _endings() -> void:
	# 选定心愿只进入落笔前的问句。可重选、暂留或读档，确认前不写终局与传承。
	for id: String in WISHES:
		var confirm := "t7_confirm_" + id
		ask(confirm, "T7_S07", [
			["narrator", "朱雀门 · 孤灯下", "「%s。」\n一旦落笔，九年行程便在此封卷。" % WISHES[id]],
		], [["就此落笔，定下去向", _choose.bind(id)], ["容我再想想", _resolve]])
		if id == "qingnang":
			continue
		var options := [[WISHES[id], confirm]]
		if has("FLAG_T2_QINGYI_TRUTH"):
			options.append([WISHES.qingnang, "t7_confirm_qingnang"])
		options.append(["再看一眼城头的灯", _stay])
		ask("t7_path_" + id, "T7_S07", [
			["t7_gu", "望向城头一抹残阳", "九年风雨，走到了这一步。昭儿，往后的路，你想怎么走？"],
		], options)


func _stay() -> void:
	flow.save()
	flow.toast("想好去向后，回到朱雀门孤灯旁与师父商议。")


func _resolve() -> void:
	if not has(SAVED) or not has("FLAG_T7_MASTER_RESCUED"):
		flow.save()
		return
	var count := Legacy.fulfilled(flags).size()
	remember("destinies", count)
	var allowed := _allowed_endings(count)
	if allowed.guhong:
		go("t7_path_guhong")
	elif allowed.canyang:
		go("t7_path_canyang")
	else:
		go("t7_path_qunxiong")


## 灯前展示与落卷共用同一组条件。青囊归隐是额外心愿，不挤占主选项。
func _allowed_endings(count: int) -> Dictionary:
	var cold := 0
	for key in COSTS:
		cold += int(has(key))
	var canyang := count <= 1 and cold >= 2
	return {
		"guhong": count >= 4,
		"qingnang": has("FLAG_T2_QINGYI_TRUTH"),
		"qunxiong": count <= 3 and not canyang,
		"canyang": canyang,
	}


func _choose(id: String) -> void:
	if not has(SAVED) or not has("FLAG_T7_MASTER_RESCUED"):
		flow.save()
		return
	var allowed := _allowed_endings(Legacy.fulfilled(flags).size())
	if not allowed.get(id, false):
		_resolve()
		return
	mark("FLAG_T7_COMPLETED")
	flow.ending(id)


func guide() -> Array:
	if not has(READY):
		if place == "changan" and number(Meiwu.WAITING) > 0 and not has(Meiwu.WORKERS):
			return ["t7_gate_call", "赶赴朱雀门，或先回郿坞解救巧匠"]
		return ["t7_gate_call", "赶往朱雀门，探明城中急变"]
	if not has(SAVED):
		if has(FIRST) and not has(FIRE):
			return ["", "拒马车架好了一排，可继续布防或到南门迎敌"]
		if has(FIRE) and (has(FORM) or not has("FLAG_XUSHU_FREE")):
			if has(AID):
				return ["", "城防已备，与师父同赴南门迎敌"]
			return ["", "城防已备，可与师父商量出阵，到南门迎敌"]
		return ["", "可继续布防，或到南城门外抵挡凉州骑兵"]
	return ["t7_epilogue", "回到朱雀门前的孤灯旁，与师父商议去向"]
