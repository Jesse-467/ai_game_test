extends "res://story/acts/section.gd"
## 酸枣民粮可以追查，也可直接赴孙坚军前。阳人重逢后，由玩家决定是否救治伤卒。
const BANQUET := "FLAG_T6_HEARD_LORDS"
const RAGE := "FLAG_T6_CAO_RETURNED"
const GRAIN := "FLAG_T6_GRAIN_RESTORED"
const DELIVERED := "FLAG_T6_GRAIN_DELIVERED"
const SENT := "FLAG_T6_ALLIANCE_DONE"
const MET := "FLAG_T6_SUN_MET"
const WON := "FLAG_T6_HUAXIONG_DOWN"
const BREAK := "FLAG_T6_GAOSHUN_DOWN"
const MERCY := "FLAG_T6_GAOSHUN_MERCY"
const NEXT := "FLAG_T6_YANGREN_DONE"


func install() -> void:
	_lords()
	_books()
	_night()
	_huaxiong()
	_gao()


func _lords() -> void:
	gathering("t6_lords", "t6_feast_wine", "", BANQUET, "t6_listen")
	point("t6_cao", BANQUET, RAGE, "t6_cao", 3.5)
	point("t6_dispatch", RAGE, SENT, "t6_depart_yangren")
	say("t6_arrival", "T6_S00", [
		["protagonist", "遥望连绵旗帜", "关东诸侯会盟酸枣，营帐连绵三十里……为何听得见丝竹，却听不见兵马调动？"],
	])
	say("t6_listen", "T6_S00", [
		["t6_yuan_shao", "按住酒盏", "诸军未齐，暂且按兵。"],
		["t6_zhang_miao", "回身催人斟酒", "盟主既有此意，陈留人马也不宜先动。"],
		["zhao_yun", "冷眼看向帐外", "豫州军还在等粮，孟德兄却早已孤军西去。"],
	], complete.bind(BANQUET))
	say("t6_cao", "T6_S00", [
		["cao_cao_t2", "满身尘土·拍案而起", "[SHAKE:M]诸公日日置酒高会，还有谁记得咱们会盟是为了什么？！曹某在汴水险些丧命，孙文台又独自杀往阳人，等得到诸公一兵一卒吗？！"],
		["protagonist", "接过前线军报", "袁术扣住军粮，长沙军中已断了粮道。咱们去阳人！"],
	], complete.bind(RAGE), {"captions": {"cao_cao_t2": {"title": "自汴水归营 · 字孟德"}}})
	ask("t6_depart_yangren", "T6_S00", [["protagonist", "按住马缰", "{provisions}"]],
		[["动身驰援孙坚", complete.bind(SENT, "行脚图可往阳人军前。")], ["再看看营中动静", ""]], {}, _provisions)


func _provisions() -> Dictionary:
	return {"provisions": "赈粮车已齐，连夜押往阳人！" if has(GRAIN) else "孙将军孤军在外。后营还停着几辆赈粮车，去向不明。"}


func _books() -> void:
	point("t6_grain", "!" + MET, "CLUE_T6_CART", discover.bind("CLUE_T6_CART", "林昭　封签上分明写着阳人！粮车怎么停在后营？"))
	point("t6_ledger", "!" + MET, "CLUE_T6_LEDGER", discover.bind("CLUE_T6_LEDGER", "墨衡　出营的粮食竟都上了卖粮私账！这可不像送去前线的价钱。"))
	point("t6_merchant", ["CLUE_T6_CART", "CLUE_T6_LEDGER", "!" + MET], GRAIN, "t6_accuse")
	prove("t6_accuse", "T6_S00", 1, ["t6_merchant", "拢袖", "这些粮是我家里收的，何曾动过军粮？"],
		["ev_t6_ledger", "ev_t6_freight", "ev_t3_accounts"], {"ev_t6_freight":"t6_profit"}, "t6_sign_hint")
	say("t6_sign_hint", "T6_S00", [["zhao_yun", "低声", "粮袋原先要送到哪里？"]], "t6_accuse")
	prove("t6_profit", "T6_S00", 2, ["t6_merchant", "眼神闪躲", "纵是赈粮，也是临时寄放。我几时卖过？"],
		["ev_t6_ledger", "ev_t6_freight", "ev_t3_accounts"], {"ev_t6_ledger":"t6_recover_grain"}, "t6_cost_hint")
	say("t6_cost_hint", "T6_S00", [["mo_heng", "压低声音", "哪件东西记了成交的价钱？"]], "t6_profit")
	say("t6_recover_grain", "T6_S00", [
		["protagonist", "高举私账", "[FLASH:GOLD][SHAKE:L]万石粮草，车车都有去向。今天便要你照账吐出来，送往阳人！", "SFX_EVIDENCE_BREAK"],
	], complete.bind(GRAIN, "追回万石赈粮。护送粮车到阳人，交给孙坚。"))


func _night() -> void:
	point("t6_sun", SENT, MET, _meet_sun)
	sites.verbs("t6_sun", {GRAIN: "交粮"})
	point("t6_dupes", [MET, "!" + WON], "FLAG_T6_DECOY_BURNED", "t6_false_banner")
	sites.verbs("t6_dupes", {"CLUE_T6_DISCORD": "焚旗"})
	point("t6_stakes", [MET, "!" + WON], "FLAG_T6_YANGREN_STAKES", "t6_barricade")
	point("t6_well", [MET, "!" + WON], "FLAG_T6_WELL_SETTLED", guarded_meal("t6_well", "t6_alarm"))
	point("t6_store", [MET, "!" + WON], "FLAG_T6_STORE_OPEN", _reveal)
	point("t6_ginseng", ["FLAG_T6_STORE_OPEN", "!" + WON], "FLAG_T6_YANGREN_ELIXIR", "t6_ginseng")
	ask("t6_deliver_grain", "T6_S01", [
		["protagonist", "将粮车带到长沙军前", "后营追回的万石粮草，全在这里。"],
	], [["将粮车与交割书交给孙坚", complete.bind(DELIVERED, "", "t6_wentai")]])
	say("t6_wentai", "T6_S01", [
		["sun_jian_t3", "握拳相迎", "{welcome}{aid}"],
		["protagonist", "指向西凉旗阵", "胡轸与吕布失和，营里的号令未必是一条心。趁夜进营看看，待破晓再战华雄！"],
	], complete.bind(MET), {}, _friends)
	ask("t6_false_banner", "T6_S01", [
		["protagonist", "辨认营旗", "这边是胡轸的旗，那边传的却是吕布的号令。两军果然不和。"],
	], [["趁夜焚去疑兵旗", _burn], ["记下两军不和，先不惊动他们", complete.bind("CLUE_T6_DISCORD")]])
	ask("t6_barricade", "T6_S01", [
		["mo_heng", "查看鹿角", "西凉的骑兵有这道拒马护着。"],
	], [["与墨衡拆去鹿角", _remove], ["先绕开", ""]])
	ask("t6_ginseng", "T6_S01", [
		["su_qingyi", "辨认瓶上封泥", "是西凉军的血参丸。"],
	], [["与众人分服", _medic], ["把药瓶放回去", ""]])


func _meet_sun() -> void:
	go("t6_deliver_grain" if has(GRAIN) and not has(DELIVERED) else "t6_wentai")


func _friends() -> Dictionary:
	return {
		"welcome": "宛城试锋的燕赵故人到了！" if has("FLAG_T3_SUNJIAN_BOND") else "宛城一别，今日又同诸位并肩！",
		"aid": "袁术扣粮，某几乎无以为继。你们连夜押来的军粮，救了全军！" if has(DELIVERED) else "袁术猜忌，前线军粮至今不见。敌军就在眼前，唯有一战！",
	}


## 疑兵旗出自卷首节奏链。战斗分册只计算鹿角、先锋井、血参丸三处。
func _burn() -> void:
	mark("CLUE_T6_DISCORD")
	flow.sound("SFX_FIRE_CRACKLE")
	discover("FLAG_T6_DECOY_BURNED", "林昭　疑兵旗烧尽了，走！")


func _remove() -> void:
	flow.sound("SFX_CHEST_CLICK")
	discover("FLAG_T6_YANGREN_STAKES", "墨衡　鹿角已经拆开，骑兵再没法凭这道拒马据守。")


func _reveal() -> void:
	discover("FLAG_T6_STORE_OPEN", "墨衡　这面墙后是空的。残垒里还藏了间暗仓。")


func _medic() -> void:
	discover("FLAG_T6_YANGREN_ELIXIR", "苏清漪　西凉血参丸。大家分服，守住气力。")


func _huaxiong() -> void:
	point("t6_huaxiong", MET, WON, "t6_assault", 4.5)
	ask("t6_alarm", "T6_S01", [
		["sun_jian_t3", "营井边喊声骤起·横刀接应", "敌骑已经过来了！林兄弟，如何接战？"],
	], [["与孙坚一同上阵", _attack.bind(true)], ["按原阵接敌，请孙坚策应", _attack.bind(false)]])
	ask("t6_assault", "T6_S01", [
		["sun_jian_t3", "天色破晓·古锭刀直指华雄", "[SHAKE:M]林兄弟、赵兄弟，今日随某共斩此獠，叫酸枣那帮酒囊饭袋开开眼！"],
	], [
		["与孙坚一同上阵", _attack.bind(true)],
		["依原先的阵容迎战，请孙坚策应", _attack.bind(false)],
		["暂退整备", _withdraw],
	])
	say("t6_battle", "T6_S01", [
		["t6_huaxiong", "重骑齐出", "[FX:slash_arc][SHAKE:H]挡住长沙军！"],
	], fight("t6_yangren_huaxiong", WON, "t6_holdout", {
		"guests": _aid, "retry": "t6_huaxiong", "fallback": Vector2i(49, 36),
		"hint": "墨衡　先退到营外，整好队伍，再冲他们的前阵。",
		"unresolved": {
			"FLAG_T6_YANGREN_STAKES": "墨衡　前阵有鹿角护着，硬冲可不成。先退到营外！",
			"FLAG_T6_YANGREN_ELIXIR": "墨衡　这一带都是西凉军的旧营垒，或许有可用之物。"
		}
	}), {"encounter": "t6_yangren_huaxiong"})
	say("t6_holdout", "T6_S02", [
		["sun_jian_t3", "刀锋一转", "华雄已斩！西凉军溃了！"],
		["zhao_yun", "遥指溃兵后方", "唯有一支黑甲步卒护着数百名伤兵，寸步不退。是高顺的陷阵营！"],
	])


func _attack(join: bool) -> void:
	flags.FLAG_T6_SUN_IN_RANKS = join
	go("t6_battle")


func _aid() -> Array:
	return ["sun_jian_t3"] if has("FLAG_T6_SUN_IN_RANKS") else []


func _withdraw() -> void:
	sites.hold("t6_huaxiong")
	flow.save()


func _gao() -> void:
	point("t6_gaoshun", WON, BREAK, "t6_stand", 4.0)
	point("t6_wounded", "FLAG_T6_OFFER_AID", NEXT, "t6_wrap")
	say("t6_stand", "T6_S02", [
		["t6_gao", "刀背一横·黑甲结阵", "[SHAKE:M]我军伤卒尚未撤出，陷阵营一步不退！"],
		["protagonist", "拔剑相向", "[FX:slash_arc]高将军，今日再领教一回！"],
	], fight("t6_yangren_gaoshun", BREAK, "t6_mercy", {"retry": "t6_gaoshun"}), {"encounter": "t6_yangren_gaoshun"})
	ask("t6_mercy", "T6_S02", [
		["t6_gao", "拄刀单膝跪地·闭目", "败军之将，速速取某首级，放过身后伤兵！"],
	], [["收剑，随苏清漪与吴普救治伤卒", complete.bind("FLAG_T6_OFFER_AID", "走到负伤步卒身边，帮忙包扎。")],
		["依军令交由盟军处置，即刻赶往洛阳", _leave]])
	ask("t6_wrap", "T6_S02", [
		["wu_pu", "打开青囊", "师姐照顾另一边，这几位交给我们。"],
	], [["取出绷布，帮伤卒止血包扎", "t6_promise"]])
	say("t6_promise", "T6_S02", [
		["protagonist", "收剑回鞘·清朗沉稳", "洛阳城外将军一刀斩骄兵护百姓，今日阳人将军舍命护伤卒——高将军是真汉子，我等岂会趁人之危屠戮伤兵？带弟兄们走吧！"],
		["t6_gao", "睁眼凝视良久·抱拳深揖", "……高顺一生唯忠于义。今日不杀伤卒之恩，某刻骨铭心——来日若天下大乱、苍生倒悬，高顺必还此诺！"],
	], _promise)


func _leave() -> void:
	mark("FLAG_T6_DENIED_AID")
	complete(NEXT, "西凉兵已退，洛阳方向却是漫天黑烟。")


func _promise() -> void:
	mark(MERCY)
	complete(NEXT, "高顺率伤卒离开。西边传来洛阳起火的急报。")


func guide() -> Array:
	if not has(BANQUET):
		return ["t6_lords", "走进酸枣盟帐，探听诸侯议事"]
	if not has(RAGE):
		return ["t6_cao", "迎接汴水归来的曹操"]
	if sites.visible("t6_merchant"):
		var onward := "赴阳人见孙坚" if has(SENT) else "去东南辕门整队"
		return ["t6_merchant", "可向后营粮商查问赈粮去向，或" + onward]
	if not has(SENT):
		if has(GRAIN):
			return ["t6_dispatch", "赈粮已追回，去东南辕门整队南下"]
		if has("CLUE_T6_CART"):
			return ["t6_dispatch", "可继续追查粮车去向，或去东南辕门整队"]
		return ["t6_dispatch", "可探查后营的军粮去向，或去东南辕门整队"]
	if not has(MET):
		if has(GRAIN):
			return ["t6_sun", "护送赈粮到阳人，交给长沙军中孙坚"]
		if has("CLUE_T6_CART") or has("CLUE_T6_LEDGER"):
			return ["t6_sun", "赴阳人见孙坚前，仍可回酸枣后营追查赈粮"]
		return ["t6_sun", "赶赴阳人，往长沙军中会合"]
	if not has(WON):
		return ["", "夜探阳人西凉先锋营，备妥后向北迎战华雄", "yangren"]
	if not has(BREAK):
		return ["t6_gaoshun", "到战场东北迎战断后的陷阵营"]
	if not has(NEXT):
		return ["t6_wounded", "与苏清漪、吴普救治西凉伤卒"]
	return []
