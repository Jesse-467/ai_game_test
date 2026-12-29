extends "res://story/acts/section.gd"
## 宛城。自愿论武与实际攻城互相独立，友军可随玩家调整第五战位。
const SUN := "FLAG_T3_SUN_MET"
const BOND := "FLAG_T3_SUNJIAN_BOND"
const WON := "FLAG_T3_WANCHENG_WON"
const DONE := "FLAG_T3_COMPLETED"
const TOAST := "FLAG_T3_COMRADES_TOAST"


func install() -> void:
	_company()
	_tiger()
	_moat()
	_finale()


func _company() -> void:
	gathering("t3_comrades_wine", "t3_comrades_wine", "FLAG_T3_ZHOUCANG_JOINED", TOAST, "t3_wrestle", true)
	say("t3_wrestle", "T3_S08", [
		["zhou_cang", "把刀倚在石桌边", "典大哥，俺这口大刀八十斤，你这两杆铁戟也八十斤——咱俩喝完这坛烈酒，掰手腕谁赢谁站{when}的前排阵眼！"],
		["dian_wei", "捋起双袖大笑", "哈哈哈！好！不过先说好，输了可不许跟墨衡那小子告状说咱喝空了军粮酒！"],
		["mo_heng", "一只凳子震翻在脚边", "[EMOTE:💢][SHAKE:L]你俩再喝空军粮酒，{reminder}谁站老子前排？！"],
	], _cheers, {}, _toast_words)


func _toast_words() -> Dictionary:
	if has(WON):
		return {"when": "下一仗", "reminder": "下回打仗"}
	return {"when": "明天", "reminder": "明早攻城"}


func _cheers() -> void:
	if not has(TOAST):
		for id in ["dian_wei", "zhou_cang"]:
			Rewards.bond(flow.member(id), 10)
	complete(TOAST, "南阳烈酒酣，典韦与周仓羁绊各 +10。")


func _tiger() -> void:
	point("t3_sun_jian", "", "", _meet)
	sites.verbs("t3_sun_jian", {BOND: "叙谈", SUN: "切磋"})
	say("t3_sun", "T3_S08", [
		["sun_jian_t3", "裹着赤帻·放下古锭刀", "痛快！某平生最敬重不怕死的真豪杰！明日攻打宛城，城头除了黄巾渠帅韩忠，还有几个鬼鬼祟祟放毒火的黑衣道人！"],
	], _first)
	ask("t3_spar", "T3_S08", [
		["sun_jian_t3", "拍案长笑", "[SHAKE:M]{invitation}"],
	], [["请孙将军赐教", fight("t3_sunjian_spar", BOND, "t3_sun_gift")], ["暂且辞过", ""]],
		{"encounter": "t3_sunjian_spar"}, _invitation)
	say("t3_sun_gift", "T3_S08", [
		["sun_jian_t3", "古锭刀横收", "好身手！这式猛虎烈焰斩便赠给诸位。往后江东子弟见了你们，便是见了某的朋友！"],
	])


func _meet() -> void:
	if not has(SUN):
		go("t3_sun")
	elif not has(BOND):
		go("t3_spar")
	elif not has(WON):
		flow.bubble("孙坚　拂晓闻鼓而进，某在城下待诸位！")
	else:
		flow.bubble("孙坚　今后若有机会并肩杀敌，某定不落人后！")


func _invitation() -> Dictionary:
	return {"invitation": "诸位若敢随某率先登城，先来跟某这柄古锭刀过过招如何？！" if not has(WON) else "城已破，某这柄古锭刀，还等着诸位来领教！"}


func _first() -> void:
	mark(SUN)
	go("t3_spar")


func _moat() -> void:
	point("t3_old_tile", "", "CLUE_T3_TOKEN", _token)
	point("t3_oil_pipe", [SUN, "!" + WON], "FLAG_T3_WANCHENG_OIL_OFF", "t3_pipe")
	point("t3_smoke_vessel", [SUN, "!" + WON], "CLUE_T3_SMOKE_CLEARED", "t3_vessel")
	point("t3_arrow_pile", [SUN, "!" + WON], "FLAG_T3_WANCHENG_ARROWS_BURNED", "t3_arrows")
	point("t3_han_zhong", SUN, WON, "t3_scale", Rect2i(-4, -3, 9, 8))
	ask("t3_pipe", "T3_S09", [
		["mo_heng", "顺着铜管向上看", "一头连着油槽，一头通向城头。"],
	], [["请墨衡拆断滚油铜管", _cut_pipe], ["暂不动手", ""]])
	ask("t3_vessel", "T3_S09", [
		["wu_pu", "俯身查验陶罐", "暗沟里还藏着毒烟罐。"],
	], [["请吴普与师姐中和毒烟", _clear_smoke], ["先绕开", ""]])
	ask("t3_arrows", "T3_S09", [
		["zhao_yun", "压低声音", "城头弓手的箭都垛在这里。"],
	], [["趁夜烧掉箭垛", _arrows], ["收起火折子", ""]])
	ask("t3_scale", "T3_S09", [
		["sun_jian_t3", "左手攀云梯·右手举刀", "[SHAKE:M]江东孙文台在此！林兄弟、赵兄弟，随某撕开这帮贼子的阵脚！"],
	], [
		["与孙坚同阵攻城{reserve}", _climb.bind(true)],
		["由孙坚策应，照原先的队形攻城", _climb.bind(false)],
		["先退回壕边整备", _withdraw],
	], {}, _seat_change)
	say("t3_breach", "T3_S09", [
		["t3_han_zhong", "城上鼓声如雷", "[SHAKE:H]守住女墙！放箭！"],
		["zhao_yun", "银枪破空·挑开箭矢", "[FX:spear_thrust][FLASH:WHITE]林兄，随我上！"],
	], fight("t3_boss_wancheng", WON, _conquer, {
		"guests": _guests, "retry": "t3_han_zhong", "fallback": sites.cell_for("t3_sun_jian") + Vector2i(-8, -6),
		"hint": "墨衡　城防已乱，咱们先整队，再跟孙将军上城！",
		"unresolved": {
			"FLAG_T3_WANCHENG_OIL_OFF": "墨衡　城头滚油源源不断，去外濠查查来处。",
			"FLAG_T3_WANCHENG_ARROWS_BURNED": "墨衡　箭雨太密！趁天黑到东墙外看看。"
		}
	}), {"encounter": "t3_boss_wancheng"})


func _seat_change() -> Dictionary:
	var reserve := flow.guest_reserve("sun_jian_t3")
	return {"reserve": "（%s暂歇）" % reserve if not reserve.is_empty() else ""}


func _token() -> void:
	give("nanyang_token")
	Medicines.grant(state, "revival_powder")
	complete("CLUE_T3_TOKEN", "废屋砖下得南阳赤铜符、九转还魂散一份。")


func _cut_pipe() -> void:
	flow.sound("SFX_CHEST_CLICK")
	discover("FLAG_T3_WANCHENG_OIL_OFF", "墨衡　铜管断了！城头的滚油泼不下来了。")


func _clear_smoke() -> void:
	discover("CLUE_T3_SMOKE_CLEARED", "苏清漪　毒烟散了，沿着外濠走便是。")


func _arrows() -> void:
	flow.sound("SFX_FIRE_CRACKLE")
	discover("FLAG_T3_WANCHENG_ARROWS_BURNED", "赵云　城楼箭垛已经烧起来了！")


func _climb(sun: bool) -> void:
	flags.FLAG_T3_SUN_IN_RANKS = sun
	go("t3_breach")


func _guests() -> Array:
	return ["sun_jian_t3"] if has("FLAG_T3_SUN_IN_RANKS") else []


func _withdraw() -> void:
	sites.hold("t3_han_zhong")
	flow.save()


func _conquer() -> void:
	flow.save()
	flow.bubble("墨衡　妖师的衣襟里好像还藏着封没烧完的信。")


func _finale() -> void:
	point("t3_burnt_letter", WON, "CLUE_T3_BURNT", "t3_ashes")
	point("t3_wall", "CLUE_T3_BURNT", "", _wall)
	sites.verbs("t3_wall", {DONE: "启程"})
	say("t3_ashes", "T3_S09", [
		["narrator", "暗司妖师怀中的焦黑残信", "黄巾大势已尽，九州诸侯州牧改制在即。阁主已撤回全部外围分舵，总坛全线收缩入洛阳皇城深处——静候灵帝龙驭上宾，改天换日！"],
	], complete.bind("CLUE_T3_BURNT"))
	say("t3_vow", "T3_S10", [
		["protagonist", "夕阳下手按长剑·西北望洛阳", "如今强闯洛阳皇城无异以卵击石，史阿师兄与王越师伯在京中亦有布局。暗司在等洛阳大变，我们也须借这几年走遍山川、打磨绝学与阵法，把身板练硬、把网撒开！"],
		["zhao_yun", "提起亮银枪", "子龙愿随诸位游历燕赵，磨砺枪法！"],
		["mo_heng", "转动指间的铜簧", "老子的守城机关，还能再改几回。"],
		["dian_wei", "重重一拍胸膛", "{brothers}"],
		["su_qingyi", "收好针囊", "我与吴普行医九州，能多救一人，便多救一人。"],
	], _promise, {}, _party_words)


func _party_words() -> Dictionary:
	return {"brothers": "俺和周仓守着兄弟们！" if has("FLAG_T3_ZHOUCANG_JOINED") else "俺这双铁戟守着诸位兄弟！"}


func _wall() -> void:
	if has(DONE):
		flow.season_prompt()
	else:
		go("t3_vow")


func _promise() -> void:
	if not has(DONE):
		prize(220)
		flow.toast("宛城落日，众人立下五年之约。修为 +220。", true)
	finish(DONE)


func guide() -> Array:
	if not has(SUN):
		if has("FLAG_T3_LIMITED_RESCUE"):
			return ["t3_sun_jian", "南下宛城，往城外汉军营中探听军情"]
		return ["t3_sun_jian", "南下宛城，往江东营中拜会孙坚"]
	if not has(WON):
		var prep := flow.recon_note("t3_boss_wancheng", "已破城防")
		if not prep.is_empty():
			return ["", "%s\n可再探外濠，或与孙坚攀城" % prep, "wancheng"]
		return ["", "夜探宛城外濠，拂晓与孙坚攀城", "wancheng"]
	if not has("CLUE_T3_BURNT"):
		return ["t3_burnt_letter", "搜查城头妖师的衣襟"]
	if has(DONE):
		return ["t3_wall", "五年之约已立，回宛城夕照城楼集合启程"]
	return ["t3_wall", "登临宛城城楼，与众人商议去向"]


func pending_matters(list: PackedStringArray) -> void:
	if not has(BOND):
		list.append("古锭刀试锋")
	if has("FLAG_T3_ZHOUCANG_JOINED") and not has(TOAST):
		list.append("南营同袍共饮")
