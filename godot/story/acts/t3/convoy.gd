extends "res://story/acts/section.gd"
## 风雨驿道。卢植留账、左丰秘笺都按真实持有情况参与举证，无秘笺时可用当场缴获的收买手书。
const CAGE := "FLAG_T3_CAGE_MET"
const CAPTURE := "FLAG_T3_CONVOY_WON"
const SADDLE := "CLUE_T3_SADDLE"
const BOUND := "FLAG_T3_PRISONER_BOUND"
const HANDED := "FLAG_T3_PRISONER_HANDED"
const SAVED := "FLAG_LUZHI_CLEARED"
const MISS := "FLAG_T3_CASE_MISS"


func install() -> void:
	point("t3_cage", "", CAGE, "t3_lu", Rect2i(-4, -2, 9, 6))
	point("t3_scribe", [CAGE, "FLAG_T1_LUZHI_WARNING"], "CLUE_T3_GRAIN", "t3_scribe")
	point("t3_convoy_wine", [CAGE, "!" + CAPTURE], "FLAG_T3_CONVOY_WINE_SETTLED", guarded_meal("t3_convoy_wine", "t3_cut_off"))
	point("t3_decoy", [CAGE, "!" + CAPTURE], "FLAG_T3_CONVOY_ACCOUNT", "t3_decoy")
	point("t3_rock", [CAGE, "!" + CAPTURE], "FLAG_T3_CONVOY_ROCK", "t3_rock")
	point("t3_convoy", CAGE, CAPTURE, "t3_cut_off", 4.5)
	point("t3_saddle", CAPTURE, SADDLE, "t3_saddle")
	point("t3_prisoner", [SADDLE, "!" + SAVED], BOUND, _bind_captive)
	point("t3_huangfu", BOUND, SAVED, _handover)
	_captive()
	_intercept()
	_lawsuit()


func _captive() -> void:
	say("t3_arrival", "T3_S00", [
		["zhao_yun", "披着透湿的战袍", "官道上那队钦差仪仗……槛车里可是卢公？", "thunder_rain"],
	])
	say("t3_lu", "T3_S00", [
		["dian_wei", "抄起双戟·与赵云急奔迎上", "[SHAKE:M]且让开，俺一戟砸了这破车！"],
		["t3_cage", "雨中合目缓睁·神色如常", "[SHAKE:M]子龙、典壮士，收兵！你们今日若砸了天子囚车，老夫一生清名便成了勾结江湖草莽的逆臣，更会连累广宗数万北军将士遭猜忌！"],
		["protagonist", "雨中跪地·高举保奏书与{evidence}", "卢公放心，晚辈绝不劫囚！我们在颍川查清了左丰勾结暗司构陷将军的全盘毒计，荀文若公子已联合中原名士联名保奏。"],
		["protagonist", "递出手中凭据", "趁左丰亲信的车队还未进京，截下索贿黑账与假粮册，交给刚接替董卓来广宗平叛的皇甫嵩将军上奏，就能堂堂正正替将军翻案！"],
		["t3_cage", "凝视雨中六位侠客", "{reply}"],
		["t3_cage", "隔着车栏递出一卷湿简", "老夫手绘的八门阵图，诸位代为收好。"],
	], _receive, {"captions": {"t3_cage": {"title": "北军旧帅 · 字子干"}}}, _lu_words)
	say("t3_scribe", "T3_S01", [
		["t3_scribe", "从怀中取出官封", "这是卢公春日命我封存的北军总账。押粮、出兵，一笔笔都在这儿。"],
	], complete.bind("CLUE_T3_GRAIN", "收妥北军封存粮草总账。"))


func _lu_words() -> Dictionary:
	var reply := "那便全凭诸位在驿站搜罗左丰随行铁证了！切记——不可滥杀朝廷命官，只需夺证留活口！"
	if has("FLAG_T1_LUZHI_WARNING"):
		reply = "幸好今春听了苏姑娘劝告，命书佐密存了广宗真实粮册！去驿站老书佐处取来，足以与左丰假账当面对质！"
	return {"reply": reply, "evidence": "左丰秘笺" if Evidence.owns(state, "ev_gz_zuofeng_letter") else "汇款残页"}


func _receive() -> void:
	if has("FLAG_T1_DONG_EXPOSED"):
		mark("CLUE_T3_DONG")
	complete(CAGE, "收好卢公手绘阵图。钦差车队在驿站过夜，拂晓出发。")


func _intercept() -> void:
	ask("t3_decoy", "T3_S01", [
		["mo_heng", "俯身听屋里动静", "说是运一箱公文，怎么有一真一假两只红漆箱？"],
	], [["请墨衡开锁查验", "t3_saddle_hint"], ["先不惊动押运吏", ""]])
	say("t3_saddle_hint", "T3_S01", [
		["mo_heng", "把废纸放回箱内", "好个障眼法！听那两人说，真黑账缝在蓝布马鞍夹层里。"],
	], complete.bind("FLAG_T3_CONVOY_ACCOUNT"))
	ask("t3_rock", "T3_S01", [
		["dian_wei", "朝坡下官道望去", "这块石头松得很。钦差的马车要从底下过吧？"],
	], [["请典韦推松山石，等车队经过", _rock], ["先别动它", ""]])
	say("t3_cut_off", "T3_S02", [
		["t3_envoy", "雨雾中尖声嘶喊", "[EMOTE:!][SHAKE:M]大胆反贼竟敢拦截中常侍钦差车队！京城羽林叛卫与暗司影杀，给我全杀光！"],
		["protagonist", "横剑拦路", "[FX:slash_arc]留下活口，夺证！"],
	], fight("t3_zuofeng_convoy", CAPTURE, _after, {
		"retry": "t3_convoy", "fallback": sites.cell_for("t3_scribe") + Vector2i(-5, -3),
		"hint": "墨衡　先退回驿站。等他们歇脚，咱们整好队伍再拦车。",
		"unresolved": {
			"FLAG_T3_CONVOY_ACCOUNT": "墨衡　驿站还有可疑的物件。等他们歇脚，再找机会。"
		}
	}), {"encounter": "t3_zuofeng_convoy"})
	ask("t3_saddle", "T3_S02", [["protagonist", "俯身查看鞍褥", "{hint}"]],
		[["割开蓝布夹层，取出密账", _take]], {}, _saddle_words)


func _rock() -> void:
	flow.sound("SFX_HEAVY_STOMP")
	discover("FLAG_T3_CONVOY_ROCK", "典韦　这块大石头已经撬松。车队一过坡口，瞧俺的！")


func _after() -> void:
	flow.save()
	flow.bubble("赵云　人已拿下。马鞍还在驿道上！")


func _saddle_words() -> Dictionary:
	return {"hint": "果然是账房里说的那只蓝布马鞍。" if has("FLAG_T3_CONVOY_ACCOUNT") else "这只蓝布鞍褥比寻常的厚，缝口还有新针脚。"}


func _take() -> void:
	complete(SADDLE, "取得索贿黑账、假粮册与暗司手书。捆牢左丰亲信，送往帅帐。")


func _bind_captive() -> void:
	discover(BOUND, "赵云　人已捆牢。护好账册，押他去见皇甫将军。")


func _handover() -> void:
	mark(HANDED)
	go("t3_lawsuit")


func _lawsuit() -> void:
	var first := ["ev_t3_grain", "ev_t2_plea", "ev_t3_bribe", "ev_gz_wax_pot"]
	var second := ["ev_t3_accounts", "ev_gz_wax_pot", "ev_t3_grain", "ev_t3_dong"]
	var third := ["ev_gz_backgate_note", "ev_t3_accounts", "ev_t3_bribe", "ev_gz_zuofeng_letter"]
	say("t3_lawsuit", "T3_S03", [
		["t3_huangfu", "端坐新帅帐", "董卓已因兵败被撤换。诸位既执钦差亲信而来，就请当面举证。"],
	], "t3_case_1")
	prove("t3_case_1", "T3_S03", 1, ["t3_envoy", "昂首狡辩", "卢植固垒不战，朝廷问罪，有何不妥？"],
		first, {"ev_t3_grain": "t3_reply_1", "ev_t2_plea": "t3_gentry"}, "t3_hint_1", MISS)
	say("t3_hint_1", "T3_S03", [["zhao_yun", "低语", "要证卢公清白，得看北军旧账或颍川士林的保奏。"]], "t3_case_1")
	say("t3_reply_1", "T3_S03", [
		["protagonist", "摊开北军封存粮册", "[SHAKE:L][FLASH:GOLD]卢公守广宗，官兵何日出击、粮秣如何支用，皆有据可考。岂容你一句固垒不战抹去！", "SFX_EVIDENCE_BREAK"],
	], "t3_case_2")
	say("t3_gentry", "T3_S03", [
		["protagonist", "展开联名保奏折", "[SHAKE:L][FLASH:GOLD]荀文若与颍川名士愿联名上书，为卢公作保。你说他固垒不战，可敢将此折一同呈上？", "SFX_EVIDENCE_BREAK"],
	], "t3_case_2")
	prove("t3_case_2", "T3_S03", 2, ["t3_envoy", "扭头强辩", "那三号粮仓呢？分明是卢植私吞军粮，纵火销账！"],
		second, {"ev_t3_dong": "t3_match_pot", "ev_gz_wax_pot": "t3_match_dong"}, "t3_hint_2", MISS)
	say("t3_hint_2", "T3_S03", [["mo_heng", "咬紧牙关", "三号粮仓那回，谁点的火，凭什么手艺？"]], "t3_case_2")
	for key: String in ["pot", "dong"]:
		var id := "ev_gz_wax_pot" if key == "pot" else "ev_t3_dong"
		var shown := "ev_t3_dong" if key == "pot" else "ev_gz_wax_pot"
		var question := "仅凭口供，拿什么印证？" if key == "pot" else "一只陶罐，又能证明是谁放的火？"
		prove("t3_match_" + key, "T3_S03", 2, ["t3_envoy", "冷笑", question], Evidence.after_first(second, shown),
			{id: "t3_reply_2"}, "t3_pair_" + key, MISS)
		say("t3_pair_" + key, "T3_S03", [["mo_heng", "低声", "把那日的口供与火场物证合起来。"]], "t3_match_" + key)
	say("t3_reply_2", "T3_S03", [
		["mo_heng", "指向董明供状", "[FLASH:GOLD][SHAKE:L]南宗蜜蜡罐从何处来，那叛贼如何开栅接应，董明早已画押招认！", "SFX_EVIDENCE_BREAK"],
	], "t3_case_3")
	prove("t3_case_3", "T3_S03", 3, ["t3_envoy", "脸色惨白", "左公监军清廉，何曾向北军索贿？"],
		third, {"ev_t3_accounts": "t3_letter_check"}, "t3_hint_3", MISS)
	say("t3_hint_3", "T3_S03", [["su_qingyi", "低声", "那只蓝布马鞍里，哪一册记着往来钱款？"]], "t3_case_3")
	_letter_proof(Evidence.after_first(third, "ev_t3_accounts"))


func _letter_proof(cards: Array) -> void:
	# 先前截信的玩家须出示烘出的原笺。走夜访周仓一线时，才改问随车手书。
	var original := Evidence.owns(state, "ev_gz_zuofeng_letter")
	var document := "ev_gz_zuofeng_letter" if original else "ev_t3_bribe"
	var claim := "银钱往来又如何？春日在广宗，左公何曾密奏撤换卢植？" if original else "这账上有银钱往来，难道便是暗司给的？"
	var clue := "还记得林间截下的那张白笺吗？当日须借火才能看清上面的字。" if original else "鞍褥夹层里还有一封信，看看落款和日子。"
	prove("t3_letter_check", "T3_S03", 3, ["t3_envoy", "强作镇定", claim],
		cards, {document: "t3_reply_3"}, "t3_hint_4", MISS)
	say("t3_hint_4", "T3_S03", [["su_qingyi", "低声", clue]], "t3_letter_check")
	var answer := "此笺要左丰奏撤卢公、推董卓接管北军。再对黑账，谁买通了谁，一目了然！" if original else "暗司出银，左丰构陷，连收款的日子都对得上！"
	say("t3_reply_3", "T3_S03", [
		["protagonist", "将密信与黑账并排呈上", "[FLASH:GOLD][SHAKE:M]" + answer, "SFX_EVIDENCE_BREAK"],
		["t3_huangfu", "拍案震怒·向众人深揖", "[SHAKE:H]左丰小人竟敢通敌构陷卢子干公！本将即刻以八百里加急连同荀文若与颍川士林联名奏章直呈御前，并调快马追回槛车——卢公清白，必昭天下！"],
	], _vindicated)


func _vindicated() -> void:
	if not has(SAVED):
		prize(160, 150)
		mark("CLUE_T3_EDICT")
		if "bamen" not in state.unlockedFormations:
			state.unlockedFormations.append("bamen")
	complete(SAVED, "卢植免冤，习得八门锁心阵。修为 +160，银钱 +150。")
	flow.bubble("林昭　皇甫将军的手谕，明令军中不得擅杀降卒。")


func status_line() -> String:
	return "钦差车队休整中 · 雨夜筹备" if has(CAGE) and not has(CAPTURE) else ""


func pending_matters(list: PackedStringArray) -> void:
	if has(CAGE) and has("FLAG_T1_LUZHI_WARNING") and not has("CLUE_T3_GRAIN"):
		list.append("广宗驿站封存的旧账")


func guide() -> Array:
	if not has(CAGE):
		return ["t3_cage", "赶到风雨驿道，拦下押解卢公的槛车"]
	if not has(CAPTURE):
		var prep := flow.recon_note("t3_zuofeng_convoy", "驿道已备")
		if not prep.is_empty():
			return ["", "%s，仍可夜探驿站\n沿西北古道拦住钦差车队" % prep]
		return ["", "趁夜探查驿站，备妥后沿西北古道拦住钦差车队"]
	if not has(SADDLE):
		return ["t3_saddle", "搜查钦差车队遗下的鞍具"]
	if not has(BOUND) and not has(SAVED):
		return ["t3_prisoner", "捆牢左丰亲信，连同账册交给皇甫嵩"]
	if not has(SAVED):
		return ["t3_huangfu", "押送左丰亲信到皇甫嵩帅帐，为卢公当庭举证"]
	return []
