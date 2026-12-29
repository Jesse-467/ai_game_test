extends "res://story/acts/section.gd"
## 旧约重续、暗巷两处血云与鸿都车马。洛阳黑市与两件隐事独立于宫变进度。
const ShiReturn = preload("res://story/shi_return.gd")
const MASTER := "FLAG_T4_WANGYUE_TAUGHT"
const SHI := "FLAG_T4_SHIA_JOINED"
const XIAO := "FLAG_T4_XIAOQI_JOINED"
const ESCORT := "FLAG_T4_CAI_ESCORT"
const GALLERY := "FLAG_T4_CAI_GALLERY"
const CAI := "FLAG_T4_CAI_MET"
const RIVAL := "FLAG_T4_MOHENG_AWAKENED"
const RIVAL_MET := "t4_rival_seen"
const URGENT := "FLAG_T4_COURT_NEWS"


func install() -> void:
	_school()
	_alley()
	_confucian()
	_rival()


func _school() -> void:
	point("t4_supplier", "", "", flow.menu.bind("shop", "luoyang_shop"))
	point("t4_wang_yue", "", "", _meet_wang)
	sites.verbs("t4_wang_yue", {MASTER: "问候"})
	point("t4_shi_a", MASTER, SHI, "t4_duel")
	point("t4_guihua_wine", "", "FLAG_T4_GUIHUA_WINE_SETTLED", meal.bind("t4_guihua_wine", _wine))
	point("t4_hejin_guest", "!FLAG_T4_COUP", "", _court_news)
	say("t4_arrival", "T4_S00", [
		["protagonist", "收起盖有剑印的急函", "隐姓埋名五年，王越师伯终于来信了。"],
		["su_qingyi", "望向洛阳宫阙", "天子病危，十常侍与大将军何进杀机四伏。藏了五年的玄衣暗司，也终于露面了。"],
	], _trained)
	say("t4_sword_school", "T4_S00", [
		["t4_tutor", "白发如雪·一指青锋", "当年身上那股急劲儿，可曾磨平？来，照我指的关窍运气，转剑。"],
		["protagonist", "剑随意转·蓦然收锋", "[FLASH:GOLD]这便是奇经第三重！多谢师伯指点。", "SFX_EVIDENCE_BREAK"],
		["t4_tutor", "抚须大笑", "{token}"],
		["shi_a_perm", "红衣黑袍·抱剑冷睨", "五年不见，你身上少了些稚气，多了几分沙场铁血。师父说你这五年破黄巾、救卢公、走中原——敢不敢上试剑台，让我亲自验验你如今配不配跟我并肩杀进暗司总坛？"],
	], _taught, {}, _introduction)
	ask("t4_duel", "T4_S00", [
		["shi_a_perm", "擦剑·略挑眉峰", "涿郡雪夜你我并肩，是师命。今日这三尺试剑台上，只问剑法。", "SFX_SWORD_DRAW"],
	], [["上台，领教师兄剑法", fight("t4_shia_duel", SHI, "t4_duel_won", {"on_win": _shi})], ["先整备行装", ""]],
		{"encounter": "t4_shia_duel"})
	say("t4_duel_won", "T4_S00", [
		["shi_a_perm", "收剑入鞘·嘴角微扬", "这一剑……勉强配得上燕赵二字。行了，师父准我随你同行，洛阳欠你那顿酒，待救出顾师叔再补！"],
	], complete.bind("FLAG_T4_SHIA_PROMISE", "史阿正式同行，传授孤鸿裂空斩与剑圣残影步。"))


func _trained() -> void:
	if not has("FLAG_T4_FIVE_YEARS"):
		training("long_training")
	complete("FLAG_T4_FIVE_YEARS", "五年磨剑，同伴们的根基、兵器与奇艺皆有精进。")


func _introduction() -> Dictionary:
	var token := "念着那桩旧事，你师兄一早就在试剑台等你了。"
	if has("FLAG_LUZHI_CLEARED"):
		token = "卢子干公如今已复起为尚书，前日还专程托老夫转交一枚尚书台密印给你们，说当年广宗救命翻案之恩铭记在心！"
	return {"token": token}


func _taught() -> void:
	if has("FLAG_LUZHI_CLEARED"):
		mark("CLUE_T4_SECRET_SEAL")
	complete(MASTER, "得王越点拨，可在经脉中修习第三重。")


func _meet_wang() -> void:
	if not has(MASTER):
		go("t4_sword_school")
	elif not has(SHI):
		flow.bubble("王越　史阿在台上，去吧。")
	elif has("FLAG_T4_PEIWUJIU_MET"):
		flow.bubble("王越　知道你师父尚在人间，便还有相见之日。")
	else:
		flow.bubble("王越　顾师弟的下落，还得从京城暗司的踪迹查起。")


func _shi(_encounter: Dictionary) -> void:
	recruit("shi_a_perm", ["wangyue_cross", "shadow_sword_step"])
	ShiReturn.restore(state, flow.db)


func _wine(result: Dictionary) -> void:
	if result.get("action") == "consume":
		if has("FLAG_T4_COUP"):
			flow.bubble("酒肆学子　宫门外的火光，一直到这儿还看得见。")
		else:
			flow.bubble("酒肆学子　听说大将军何进与十常侍又起争执。宫里怕是不太平。")


func _court_news() -> void:
	discover("CLUE_T4_HEJIN_HEARD", "何府门客　天子病重，大将军与十常侍剑拔弩张。宫门那一带，少去为好。")


func _alley() -> void:
	point("t4_blood_cloud", SHI, "CLUE_T4_MARK_ONE", discover.bind("CLUE_T4_MARK_ONE", "史阿　血云，暗司清剿叛徒的记号。墙角还有新血。"))
	point("t4_charm", "CLUE_T4_MARK_ONE", "CLUE_T4_MARK_TWO", discover.bind("CLUE_T4_MARK_TWO", "苏清漪　符角染过毒，血迹往石巷深处去了。"))
	sites.notice("t4_blood_cloud", "史阿　慢着，看墙角。")
	sites.notice("t4_charm", "苏清漪　地上有张符纸，别用手碰。")
	point("t4_xiao_qi", "CLUE_T4_MARK_TWO", XIAO, _reach_alley, 4.0)
	say("t4_alley", "T4_S01", [
		["xiao_qi", "肩头渗血·双匕横拦", "阁主好大的排场，我叛出暗司不过半月，就派了四个金印影杀来送我上路？"],
		["t4_hunter", "森然拔刃", "[SHAKE:L]知道顾沉舟关押地点的叛徒，必须死！"],
		["protagonist", "瞳孔剧缩·长剑横挡身前", "[SHAKE:M][FX:slash_arc]你说什么？！这位姑娘知道我师父顾沉舟的下落？——各位，保住她，把这四个暗司走狗全留下！", "SFX_SWORD_DRAW"],
	], fight("t4_xiaoqi_alley", "FLAG_T4_SHADOWS_DOWN", "t4_bandage", {
		"guests": ["xiao_qi"], "retry": "t4_xiao_qi",
	}), {"encounter": "t4_xiaoqi_alley", "prelude_ms": 360,
		"captions": {"xiao_qi": {"name": "负伤的女子", "title": "暗巷双匕客"}}})
	ask("t4_bandage", "T4_S01", [
		["su_qingyi", "停在匕首锋外·摊开掌心", "你肩头的血还没止。"],
	], [["递过青囊，请师姐替她敷药", "t4_together"]])
	say("t4_together", "T4_S01", [
		["xiao_qi", "缓缓收起匕首", "别自作多情，我跟你们同行不是信你们这些正道大侠——暗司要杀我，你们要找顾沉舟和裴无咎。互相利用罢了。"],
		["xiao_qi", "露出发间铁簪", "这是我的【玄铁试毒簪】，以后查毒下毒归我管。"],
		["shi_a_perm", "低头看了眼袖口", "几年不见，你出剑倒比涿郡雪夜快了三分……勉强够格替我挡左翼。"],
		["su_qingyi", "掩嘴轻笑", "史阿师兄，你刚才明明为了替师弟挡箭，自己袖口都被划破了呢。"],
		["shi_a_perm", "背过身去", "……闭嘴，那是风吹的。"],
	], _join)


func _reach_alley() -> void:
	# 散敌与结伴分开落笔。若胜后尚未敷药，只接回伤者这一段。
	go("t4_bandage" if has("FLAG_T4_SHADOWS_DOWN") else "t4_alley")


func _join() -> void:
	recruit("xiao_qi", ["ice_toad_snipe", "venom_bloom"])
	complete(XIAO, "萧七携玄铁试毒簪同行，传下无色冰蟾绝命散的方子。")


func _confucian() -> void:
	point("t4_cai_yong", [XIAO, "!" + CAI], ESCORT, "t4_chariot", Rect2i(-3, -2, 7, 6))
	point("t4_stela_gallery", ESCORT, CAI, _arrive_gallery)
	point("t4_letter", CAI, URGENT, "t4_letter")
	ask("t4_chariot", "T4_S02", [
		["t4_rider", "长鞭一扬", "[EMOTE:!]中常侍的车驾，快让开！", "distant_hoof"],
		["t4_cai_girl", "抱琴护着父亲", "阿父，当心！"],
	], [["横身拦住车马，护住蔡氏父女", "t4_halt"]], {"prelude_ms": 510})
	say("t4_halt", "T4_S02", [
		["protagonist", "横身拦车·护住父女", "当心，退到石经廊下！"],
	], complete.bind(ESCORT, "护送蔡公父女到东边的石经长廊。"), {"prelude_ms": 640})
	say("t4_music", "T4_S02", [
		["t4_cai_yong", "拾起校订石经的竹简", "承蒙少侠相护，蔡邕与小女才免遭车马践踏。手边这卷焦尾琴谱是孤本，便赠与诸位。"],
		["t4_cai_girl", "抚过焦尾琴弦", "多谢少侠。"],
	], _score)
	say("t4_letter", "T4_S03", [
		["t4_letter", "急递郭嘉血书", "徐庶为昔日恩友复仇，白日挥剑被捕。郡里原定明日午时三刻押赴颍川菜市口问斩！"],
		["su_qingyi", "攥紧书信", "元直……就是五年前与我们一道去城西农舍的白衣徐福。"],
		["protagonist", "收起急信", "连夜换马，赶赴颍川！"],
	], complete.bind(URGENT, "郭嘉急信在手，星夜赶赴颍川。"))


func _arrive_gallery() -> void:
	mark(GALLERY)
	go("t4_music")


func _score() -> void:
	if not has(CAI):
		for member in state.party:
			member.attrs["int"] += 2
	complete(CAI, "获蔡公孤本焦尾琴谱，全队悟性 +2。")


func _rival() -> void:
	point("t4_gongshu", SHI, RIVAL, "t4_rival", 3.5)
	var met := remember.bind(RIVAL_MET, 1)
	say("t4_rival", "T4_S02", [
		["mo_heng", "一把攥住摊前的机括", "[EMOTE:💢]逆棘轮、黄蜜蜡……公输戾！北宗长老死在你手里，{accusation}"],
		["t4_gongshu", "翻掌扣动机簧", "机关能杀人，谁肯出价便替谁做。师弟，这么多年，你还是舍不下那两个字？"],
		["mo_heng", "玄盾一振", "[SHAKE:H][FLASH:GOLD]墨者非攻，造械为护民！这两个字，老子一辈子也舍不下！", "SFX_HEAVY_STOMP"],
	], fight("t4_mojia_rival", RIVAL, "t4_feigong", {
		"retry": "t4_gongshu", "on_loss": met, "on_withdraw": met,
	}), {"encounter": "t4_mojia_rival"}, _accusation)
	say("t4_feigong", "T4_S02", [
		["mo_heng", "拆下南宗铜轴·抚过盾面", "这副机括也能改成护人的东西。往后有老子站在这儿，谁也别想越过这面盾！"],
	], _dome)


func _accusation() -> Dictionary:
	if has("FLAG_T4_COUP"):
		return {"accusation": "当年替十常侍造猛火罐的果然也是你！"}
	return {"accusation": "你还敢替十常侍造猛火罐？"}


func _dome() -> void:
	teach("feigong_dome", "mo_heng")
	complete("FLAG_T4_DOME_LEARNED", "墨衡解开心结，领悟非攻天罗盾。")


func guide() -> Array:
	if not has(MASTER):
		return ["t4_wang_yue", "往王越武馆拜见师伯"]
	if not has(SHI):
		return ["t4_shi_a", "赴试剑台，与史阿论剑"]
	if not has("CLUE_T4_MARK_ONE"):
		return ["t4_blood_cloud", "到朱雀市西巷探查暗司行踪"]
	if not has("CLUE_T4_MARK_TWO"):
		return ["t4_charm", "循墙角血痕深入暗巷"]
	if not has(XIAO):
		if has("FLAG_T4_SHADOWS_DOWN"):
			return ["t4_xiao_qi", "回暗巷尽头，替负伤的女子敷药"]
		return ["t4_xiao_qi", "循着血迹，赶往西市背巷尽头"]
	if not has(CAI):
		if has(ESCORT):
			return ["t4_stela_gallery", "护着蔡公父女走到鸿都门石经长廊"]
		return ["t4_cai_yong", "沿朱雀大街往鸿都门方向走"]
	if not has(URGENT):
		return ["t4_letter", "去朱雀街接颍川书院急信"]
	return []


func pending_matters(list: PackedStringArray) -> void:
	# 机巧摊是走近遭遇，不在舆图的手动交互名册里。
	if not has(RIVAL) and number(RIVAL_MET) > 0:
		list.append("洛阳西市机巧摊")
