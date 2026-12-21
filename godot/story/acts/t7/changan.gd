extends "res://story/acts/section.gd"
## 赴宴者按真实名册组装。离队和未招募者不占座、不发言、不出现在同席回忆里。
const PLOT := "CLUE_T7_SCHEME"
const BANQUET := "FLAG_T7_BANQUET_DONE"
const JIA := "FLAG_T7_JIAXU_HEARD"
const INSPECTED := "FLAG_T7_JIAXU_TEA_INSPECTED"
const SERVED := "FLAG_T7_JIAXU_TEA_SETTLED"
const ESCORT := "FLAG_T7_ESCORT_GUEST"
const RELEASED := "FLAG_T7_GUEST_LEFT"
const WORDS := {
	"protagonist": ["举起酒碗", "从涿郡那场雪走到长安，九年了。明日要去的地方，是我等了九年的地方。今日先敬诸位。"],
	"su_qingyi": ["轻轻碰碗", "长社雨夜，你说生死与共。师弟，明日咱们一起接师父回家。"],
	"zhao_yun": ["将枪靠在席旁", "常山旧誓，子龙一日也不曾忘。明日左翼交给我。"],
	"mo_heng": ["把护腕扣紧", "你们只管往前走。天底下还没哪道铁门，能把老子兄弟拦住。"],
	"dian_wei": ["端起大碗", "从己吾山里出来，俺就没后悔过。林兄弟，明儿还叫俺打头阵！"],
	"wu_pu": ["收妥针匣", "师父叫我随诸位多救些人。明日少一个人回来，吴普都没法向他交代。"],
	"zhou_cang": ["低头看着掌心", "太行山里那么多父老还记着你们。俺这把刀，也得好好送你们回来。"],
	"shi_a_perm": ["从容斟满", "洛阳欠你的那顿酒，等顾师叔坐到席上，才算还清。"],
	"xiao_qi": ["将匕首搁到一旁", "我说过只是互相利用。明天……别有人敢把我一个人丢在那底下。"],
	"xu_shu": ["整正衣冠", "昔日只知匹夫一剑，今日愿以胸中兵阵，护诸位周全。"],
	"taishi_ci": ["起身抱拳", "子义受人一诺，必践其言。再远的暗箭，也过不了我这一关。"],
}


func install() -> void:
	point("t7_supplier", "", "", flow.menu.bind("shop", "changan_shop"))
	point("t7_wang_yun", "", PLOT, "t7_plan")
	point("t7_jiaxu_tea", "!FLAG_T7_DONG_DEAD", JIA, _tea)
	gathering("t7_farewell_wine", "t7_farewell_wine", PLOT, BANQUET, "t7_table")
	say("t7_arrival", "T7_S00", [
		["protagonist", "抬头望向长安城", "自董卓挟天子西迁，转眼已经两年。师父就在长安城外的郿坞。"],
		["xiao_qi", "看向司徒府方向", "王允那边也有动静。动身之前，先摸清城里的虚实。"],
	])
	say("t7_plan", "T7_S00", [
		["t7_wang_yun", "压低声音", "董卓自封太师，郿坞里金银堆积，粮草足用三十年。司徒正设连环之计，要借吕布的画戟除掉他！"],
		["xiao_qi", "披紧斗篷", "府中一乱，正好趁隙进郿坞。今晚在朱雀坊客栈长桌旁见。"],
	], complete.bind(PLOT))
	say("t7_wary", "T7_S00", [
		["t7_jia", "看了眼手中清茶·含笑", "这盏茶倒是清清白白。少侠久行江湖，始终不肯松一分戒心。"],
	], "t7_jia")
	say("t7_jia", "T7_S00", [
		["t7_jia", "隔着热气冷眼看街", "王允只知诛董，却不知董卓死后十万凉州悍卒无处容身必生大变——诸位侠士若真重苍生，过两日记得盯紧南城朱雀门！"],
	], complete.bind(JIA))
	_escort()
	_supper()


func _escort() -> void:
	point("t7_guest", [PLOT, "!FLAG_T7_DONG_DEAD"], ESCORT, "t7_guest")
	point("t7_guest_exit", [ESCORT, "!FLAG_T7_GATE_ALERT"], RELEASED, "t7_guest_exit")
	ask("t7_guest", "T7_S00", [
		["t7_guest", "听见巷口脚步·收紧斗篷", "司徒的计策已定，我留在长安，只怕再也走不了了。诸位可否护送我一程？"],
	], [["先陪她走到西门，再出城远行", complete.bind(ESCORT, "护送女子到西门小径。")], ["暂且告辞", ""]])
	ask("t7_guest_exit", "T7_S00", [
		["t7_guest", "在西门下回望高墙", "过了前头那道门，余下的路，我自个儿就能走。"],
	], [["护她出了西门再回城", complete.bind(RELEASED, "斗篷一角消失在城外行旅间。")]])


func _tea() -> void:
	if has(INSPECTED):
		go("t7_wary")
	elif has(SERVED):
		go("t7_jia")
	else:
		meal("t7_jiaxu_tea", _read_tea)


func _read_tea(result: Dictionary) -> void:
	if result.get("inspected", false):
		go("t7_wary")
	elif not result.get("cancel", false):
		go("t7_jia")


func _supper() -> void:
	var lines := []
	for id in WORDS:
		if flow.member(id).is_empty():
			continue
		var verse: Array = WORDS[id]
		var line: String = verse[1]
		if id == "su_qingyi" and not has("FLAG_T2_SHARED_OATH"):
			line = "长社雨夜，你说咱们亲手替那些孩子开了门。师弟，明日咱们去替师父开门。"
		lines.append([id, verse[0], line])
	say("t7_table", "T7_S00", lines, complete.bind(BANQUET, "酒过三巡，众人相约夜赴郿坞。"))


func recover() -> bool:
	# 验茶后即便搁盏不饮，贾诩也看见了。续演先补上这句，再接朱雀门的提醒。
	if (has(INSPECTED) or has(SERVED)) and sites.visible("t7_jiaxu_tea"):
		_tea()
		return true
	return false


func guide() -> Array:
	if not has(PLOT):
		return ["t7_wang_yun", "到司徒府外探听城中消息"]
	var in_prison := has("FLAG_T7_AID_CAI") and not has("FLAG_T7_JAIL_DONE")
	if place == "changan" and has(ESCORT) and not has(RELEASED) and not has("FLAG_T7_GATE_ALERT") and not in_prison:
		return ["t7_guest_exit", "护送西坊的女子到长安西门"]
	if not has(BANQUET):
		return ["t7_farewell_wine", "回朱雀坊客栈，与同行伙伴共坐长桌"]
	return []
