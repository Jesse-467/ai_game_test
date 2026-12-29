extends "res://story/acts/section.gd"
## 颍川法场。举证借势、茶寮和四架连弩互不依赖。龙虎丹另藏在捕快房，不等同于拆弩。
const NEWS := "FLAG_T4_COURT_NEWS"
const REACHED := "FLAG_T4_COURT_REACHED"
const WON := "FLAG_T4_EXECUTION_DOWN"
const DONE := "FLAG_T4_COURT_DONE"
const SAVED := "FLAG_XUSHU_FREE"
const TRAPS_OFF := "FLAG_T4_XUSHU_TRAPS_OFF"
const BOLTS := {
	"t4_bolt_w": "FLAG_T4_BOLT_W",
	"t4_bolt_e": "FLAG_T4_BOLT_E",
	"t4_bolt_n": "FLAG_T4_BOLT_N",
	"t4_bolt_s": "FLAG_T4_BOLT_S",
}


func install() -> void:
	point("t4_court_watch", NEWS, REACHED, "t4_sentence", 3.5)
	point("t4_prison_view", [REACHED, "!" + WON, "!" + DONE], "CLUE_T4_PRISON", _visit)
	point("t4_intercede", [REACHED, "!" + WON, "!" + DONE], "FLAG_T4_XUSHU_POLITICAL", "t4_review")
	point("t4_court_tea", [REACHED, "!" + WON, "!" + DONE], "FLAG_T4_COURT_TEA_SETTLED", guarded_meal("t4_court_tea", "t4_rescue"))
	_crossbows()
	point("t4_armor", REACHED, "FLAG_T4_LONGHU_ELIXIR", _hidden_case)
	point("t4_execution", [REACHED, "!" + DONE], WON, "t4_choose", Rect2i(-3, -2, 7, 5))
	point("t4_chain", WON, DONE, "t4_chain")
	_prepare()
	_verdict()


func _prepare() -> void:
	say("t4_sentence", "T4_S03", [
		["t4_guo", "夜里等在城门", "{delay}元直的老母就在城外，等着他回来。"],
		["xiao_qi", "压低声音", "监斩官衣领里有金印影杀的花纹。这场问斩，还有人在背后看着。"],
		["protagonist", "看向远处的斩台", "趁夜走一趟。待天光一亮，去菜市口。"],
	], complete.bind(REACHED), {}, _delay)
	prove("t4_review", "T4_S03", 1,
		["t4_intercede", "翻开案卷", "郡守已下令调兵。阁下凭什么要求复核？"],
		["ev_t4_seal", "ev_t4_urgent", "ev_t2_plea", "ev_t4_trace"],
		{"ev_t4_seal":"t4_seal_review", "ev_t2_plea":"t4_gentry_review"}, "t4_review_hint")
	ask("t4_review_hint", "T4_S03", [["su_qingyi", "低声", "要让郡守听进话，须借尚书台或颍川名士的威望。"]],
		[["再呈凭据", "t4_review"], ["暂别长史，稍后再来", ""]])
	say("t4_seal_review", "T4_S03", [
		["protagonist", "呈上卢植转交的密印", "尚书台有印为凭。既有疑情，还请郡守复核案卷。"],
		["t4_intercede", "慌忙起身", "[EMOTE:!][FLASH:GOLD]既是尚书台的文书，正规郡兵就不必调去法场了！", "SFX_EVIDENCE_BREAK"],
	], complete.bind("FLAG_T4_XUSHU_POLITICAL", "郡府已收到复核文书，郡兵不再增援。"))
	say("t4_gentry_review", "T4_S03", [
		["protagonist", "取出旧日保奏书", "这封联名保奏书是荀文若亲笔。当年卢公一案已昭雪，今日颍川学子蒙难，清议亦不能无声。"],
		["t4_advisor", "递交文书", "[FLASH:GOLD]请重核旧案。诉状未明，何劳调动郡兵？", "SFX_EVIDENCE_BREAK"],
	], complete.bind("FLAG_T4_XUSHU_POLITICAL", "荀彧出面担保，郡兵不再增援。"))


func _delay() -> Dictionary:
	return {"delay": "我已替他涂粉易容，拖延了一日刑期。" if has("FLAG_T2_XUSHU_AWAKENED") else "时间不多了。"}


func _visit() -> void:
	var words := "林昭　铁枷之下，果然是元直。"
	if has("FLAG_T2_XUSHU_AWAKENED"):
		words += "脸上还留着郭奉孝替他易容的脂粉。"
	discover("CLUE_T4_PRISON", words)


func _crossbows() -> void:
	# 四处位置都可作为首次发现。认出机关后，其余三架在现场直接拆弩。
	var known := {}
	for flag in BOLTS.values():
		known[flag] = "拆弩"
	for site: String in BOLTS:
		point(site, [REACHED, "!" + WON, "!" + DONE], BOLTS[site], _inspect_bolt.bind(site))
		sites.verbs(site, known)
		ask(site, "T4_S03", [
			["mo_heng", "俯身察看台下的铜扣", "底下扣着连弩的机簧。暗司在法场藏了弩！"],
		], [["请墨衡拆掉这架暗弩", _bolt.bind(site)], ["先别碰它", ""]])


func _disarmed() -> int:
	var total := 0
	for site in BOLTS:
		total += int(has(BOLTS[site]))
	return total


func _inspect_bolt(site: String) -> void:
	if _disarmed() == 0:
		go(site)
	else:
		_bolt(site)


func _bolt(site: String) -> void:
	mark(BOLTS[site])
	var total := _disarmed()
	flow.sound("SFX_CHEST_CLICK")
	if total == BOLTS.size():
		discover(TRAPS_OFF, "墨衡　最后一架也拆了。高台暗弩再也射不出箭！")
	else:
		flow.save()
		var left := BOLTS.size() - total
		flow.bubble("墨衡　还有 %d 架连着机簧，登台时当心！" % left)


func _hidden_case() -> void:
	give("black_iron_vest")
	complete("FLAG_T4_LONGHU_ELIXIR", "取得玄铁软甲，分服龙虎丹。本季交锋全队臂力、体质各 +4，气血上限 +35。")


func _verdict() -> void:
	ask("t4_choose", "T4_S04", [
		["su_qingyi", "望着囚衣染尘的旧友", "五年前在城西土屋里，他收剑时那副神情，我还记得。"],
		["protagonist", "{watch}", "监斩的果然是暗司。要救元直，便须动剑了。"],
	], [["出手救徐庶", "t4_rescue"], ["先退回巷中筹备", _wait], ["顾全同行者，不劫法场", "t4_forbear"]], {}, _watch)
	ask("t4_forbear", "T4_S04", [
		["su_qingyi", "攥住袖口", "若现在走，今后便无法与元直同行了。师弟，你可想清楚了？"],
	], [["回身救人", "t4_rescue"], ["收剑离去", _leave], ["暂退巷中，容我再想想", _wait]])
	say("t4_rescue", "T4_S04", [
		["su_qingyi", "鬼头刀高举·银针打飞钢刀", "[SHAKE:M][FX:arrow_volley]元直，低头！"],
		["shi_a_perm", "与林昭、赵云、典韦跃上高台", "[FX:slash_arc]闪开！", "SFX_SWORD_DRAW"],
		["t4_execution", "狞笑掀开官袍", "[SHAKE:H][EMOTE:💢]果然把林昭钓来了！结阵杀光他们！"],
	], fight("t4_xushu_rescue", WON, _break_shackles, {
		"retry": "t4_execution", "fallback": sites.cell_for("t4_court_watch") + Vector2i.UP * 6,
		"hint": "萧七　先撤到暗巷整备，元直还在等咱们。",
		"waiting": "萧七　茶寮的动静惊了监斩官。整备妥当，再往高台去。",
		"unresolved": {
			"FLAG_T4_XUSHU_POLITICAL": "萧七　郡府能调的兵太多，得想想谁能让郡守收回成命。",
			"FLAG_T4_XUSHU_TRAPS_OFF": "萧七　先退到暗巷。高台下还有机簧轻响。"
		}
	}), {"encounter": "t4_xushu_rescue", "prelude_ms": 440})
	ask("t4_chain", "T4_S04", [["protagonist", "俯身接住徐庶", "元直，撑着些！"]],
		[["砸开铁链，扶徐庶下台", "t4_xu_vow"]])
	say("t4_xu_vow", "T4_S04", [
		["xu_shu", "摘下木簪·向远处老母一拜", "从前徐福只信手里三尺青锋，以为杀一贪官便能快意江湖；直到今日险些连累老母与诸位挚友性命，才彻悟苏姑娘五年前那句话……"],
		["xu_shu", "眼眶微红·向林昭与苏清漪长揖", "如今徐庶胸中已藏九宫兵阵，从今往后，这把剑只为谋定全局、多救百倍苍生而拔！请林兄收留！"],
	], _join)


## 只提已着手的事，登台前不揭穿未查明的机关和茶寮。
func _watch() -> Dictionary:
	var notes := PackedStringArray()
	if has("FLAG_T4_XUSHU_POLITICAL"):
		notes.append("郡兵撤援")
	if has("FLAG_T4_XUSHU_POISONED"):
		notes.append("茶中已投药")
	if has(TRAPS_OFF):
		notes.append("暗弩已停")
	elif _disarmed() > 0:
		notes.append("暗弩仍在")
	return {"watch": "指尖抵住剑格" if notes.is_empty() else " · ".join(notes)}


func _wait() -> void:
	sites.hold("t4_execution")
	flow.save()
	flow.bubble("林昭　先退下高台。待会儿从巷里折回来。")


func _leave() -> void:
	mark("FLAG_T4_COURT_DECLINED")
	state.foodEffects.erase("t4_court_tea")
	complete(DONE, "离开颍川，回洛阳见故人。")


func _break_shackles() -> void:
	flow.save()
	flow.bubble("苏清漪　铁链还在，快扶元直下台！")


func _join() -> void:
	recruit("xu_shu", ["bazhen_sword", "yuanzhi_stratagem"])
	mark(SAVED)
	complete(DONE, "徐庶归队，传授八阵归元剑与元直奇谋。北海有使者捎来消息。")


func guide() -> Array:
	if not has(REACHED):
		return ["t4_court_watch", "星夜赶往颍川郡城，向郭嘉问明案情"]
	if not has(WON) and not has(DONE):
		if place == "yingchuan_court":
			var count := _disarmed()
			if count > 0 and not has(TRAPS_OFF):
				return ["", "暗弩已拆 %d/%d，登台前仍可探查" % [count, BOLTS.size()]]
		return ["", "夜探法场四周，赶在午时行刑前到菜市口高台", "yingchuan_court"]
	if has(WON) and not has(DONE):
		return ["t4_chain", "亲手砸开镣铐，扶徐庶离开法场"]
	return []
