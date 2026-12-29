extends "res://story/acts/section.gd"
## 长社官道与草营。上风口可以直取中军，油桶蜡封留有战后补查机会。
const MAP := "changshe_outskirts"
const ROAD := "FLAG_T2_ROAD_CLEAR"
const VICTORY := "FLAG_T2_BOCAI_DEFEATED"
const PATROL := "FLAG_T2_PATROL_CLEARED"
const FIRE := ["FLAG_T2_FIRE_WEST", "FLAG_T2_FIRE_MIDDLE", "FLAG_T2_FIRE_EAST"]


func install() -> void:
	_road()
	_camp()
	_commission()


func _road() -> void:
	point("t2_cart", "", "CLUE_T2_CART", _search_cart)
	point("t2_messenger", "CLUE_T2_CART", ROAD, "t2_road", Rect2i(-4, -3, 9, 7))
	say("t2_arrival", "T2_S00", [
		["protagonist", "握住刻有颍川二字的腰牌", "麦子都黄了。远处黑压压的一片，全是黄巾营寨。"],
		["zhao_yun", "按枪远眺", "长社城下黄巾依着半人高的干草连营十里，官军被困在城内动弹不得！"],
		["mo_heng", "指向官道尘烟", "喂！前头有几个汉军骑兵被一队黄巾游骑咬死了，看旗号是皇甫嵩派出来的信使！"],
	])
	say("t2_road", "T2_S00", [
		["t2_messenger", "拖着伤腿撑住断枪", "[EMOTE:!]军报……无论如何也得送出去！"],
		["protagonist", "拔剑冲过路障", "[SHAKE:M][FX:slash_arc]子龙，护住信使！", "SFX_SWORD_DRAW"],
	], fight("t2_changshe_road", ROAD, "t2_meet_cao", {"retry": "t2_messenger"}), {"encounter": "t2_changshe_road"})
	say("t2_meet_cao", "T2_S00", [
		["cao_cao_t2", "勒马大笑·目光如鹰", "好俊的阵脚！白袍银枪、重甲机弩，四个江湖游侠竟把波才的游骑杀得片甲不留！某乃骑都尉曹操，字孟德——敢问诸位壮士高姓大名？", "distant_hoof"],
		["protagonist", "抱拳还礼", "燕赵林昭，与同伴自广宗卢植将军处南下赴颍川公干，路见官军信使遇险特来相助！"],
		["cao_cao_t2", "闻卢植二字·翻身下马", "卢子干公荐来的豪杰，必非庸才！你们看今夜东南风越刮越急，波才那个草包偏把十万大军全扎在枯草丛里！"],
		["cao_cao_t2", "指向长社城头", "皇甫将军已在城里备好火把，唯缺一支身手利落的奇兵摸进草营上风口同时放火——诸位，可敢与曹某共赴这场冲天大火？！"],
		["protagonist", "收剑抬眼", "我等自上风口潜进去。曹将军，东门相见！"],
	])


func _camp() -> void:
	# 信使脱险后沿官道东北侧空地退守。两场共用风口，主战多进一格。
	var windward := sites.cell_for("t2_messenger") + Vector2i(6, -5)
	for i in 3:
		var hay: String = ["t2_fire_west", "t2_fire_middle", "t2_fire_east"][i]
		if i == 2:
			point(hay, [ROAD, "!" + VICTORY], FIRE[i], "t2_oil_curtain")
		else:
			point(hay, [ROAD, "!" + VICTORY], FIRE[i], _ignite.bind(i))
			# 前两处会直接点燃。油桶仍由掀帘后亲自决定，靠近时不泄露内藏之物。
			sites.verbs(hay, {ROAD: "点火"})
		sites.notice(hay, "", "grass_rustle")
	ask("t2_oil_curtain", "T2_S01", [
		["protagonist", "掀起帐后的草帘", "两只青铜油桶……这蜡封上的云纹，广宗粮仓也有！"],
	], [["刮下蜡封，点燃这片枯草", _ignite.bind(2)], ["放下草帘，先别惊动他们", ""]])
	point("t2_supply_box", ROAD, "CLUE_T2_SUPPLIES", _supplies)
	point("t2_grass_vat", [ROAD, "!" + VICTORY, "!" + PATROL], "FLAG_T2_GRASS_VAT_SETTLED", guarded_meal("t2_grass_vat", "t2_patrol"))
	point("t2_bocai", ROAD, VICTORY, "t2_bocai", 4.5)
	point("t2_oil_seal", VICTORY, "CLUE_T2_OIL", _recover_seal)
	say("t2_patrol", "T2_S01", [
		["road_scout", "举起火把", "[SHAKE:M]什么人藏在草里？追！"],
	], fight("t2_grass_patrol", PATROL, "", {
		"fallback": windward, "on_withdraw": sites.hold_patrol,
		"waiting": "墨衡　且伏低身子，等那两盏火把转过去再走。"
	}),
		{"encounter": "t2_grass_patrol"})
	say("t2_bocai", "T2_S02", [
		["cao_cao_t2", "北面马蹄如雷·提剑纵马", "[SHAKE:H][FLASH:GOLD]{charge}", "SFX_HEAVY_STOMP"],
		["zhao_yun", "挺枪开路", "[FX:spear_thrust][SHAKE:M]城门开了！皇甫将军杀出来了！"],
	], fight("t2_boss_bocai", VICTORY, "t2_bocai_after", {
		"guests": ["cao_cao_t2"], "retry": "t2_bocai", "fallback": windward + Vector2i.RIGHT, "on_win": _end_patrol,
		"hint": "曹操　先退到上风口！大火已乱了敌营，整好队列再战。",
		"unresolved": {
			FIRE[0]: "曹操　先退到上风口！看这东南风，营里的枯草可比刀剑好使。",
			FIRE[1]: "曹操　风正紧。营中传来马嘶声，那头草深得很。",
			FIRE[2]: "曹操　风还未歇。沿营帐背风处走，再看看草垛。"
		}
	}), {"encounter": "t2_boss_bocai", "prelude_ms": 470}, _charge)
	say("t2_bocai_after", "T2_S02", [
		["cao_cao_t2", "收剑回望长社", "贼阵已破！此间交给某收拾。天明后若有闲暇，不妨来汉营坐坐。"],
		["protagonist", "收妥卢植荐书", "天一亮，咱们便能往颍川书院求见荀文若了。"],
	])


func _commission() -> void:
	point("t2_cao_cao", VICTORY, "", _cao)
	sites.verbs("t2_cao_cao", {"FLAG_T2_CAOCAO_BOND": "叙谈", "CLUE_T2_MAP": "交还", "FLAG_T2_MAP_REQUEST": "问讯"})
	point("t2_dry_well", "FLAG_T2_MAP_REQUEST", "CLUE_T2_WELL", discover.bind("CLUE_T2_WELL", "林昭　井沿上有新鲜泥手印，井壁的凹洞里藏着只油布筒。"))
	point("t2_fugitives", "CLUE_T2_WELL", "CLUE_T2_MAP", "t2_map_ambush", 4.0)
	ask("t2_map_request", "T2_S03", [
		["cao_cao_t2", "批阅军报·先笑后皱眉", "昨晚有一小股精明得不像流民的黄巾溃兵，竟趁乱潜进偏帐抢走了一卷《颍川郡县布防图》往西南枯井逃了！军中大队正忙着追剿波才，林少侠可愿替曹某截回此图？"],
	], [["此事交给我们", complete.bind("FLAG_T2_MAP_REQUEST", "去西南荒野寻一口枯井。")], ["待我整备，再来相助", ""]])
	say("t2_map_ambush", "T2_S03", [
		["t2_brigand", "跃出井壁暗洞", "[EMOTE:!@adversary][SHAKE:M]他看见布防图了！"],
		["protagonist", "剑芒挑开黑衣", "这身手可不像溃兵！[FX:slash_arc]"],
	], fight("t2_caocao_map", "CLUE_T2_MAP", _recovered_map, {"retry": "t2_fugitives"}), {"encounter": "t2_caocao_map"})
	say("t2_map_return", "T2_S03", [
		["cao_cao_t2", "细抚图角·若有所思", "这些溃兵身手竟像京城死士……天下之乱，恐不止一个张角啊。"],
		["cao_cao_t2", "拍了拍林昭肩膀", "这卷曹某手注的《孟德行军注》赠予少侠，他日洛阳若再相逢，必当把酒论英雄！"],
	], _return_map)


func _search_cart() -> void:
	flow.add_item("army_ration", 2)
	discover("CLUE_T2_CART", "墨衡　车板上插满了箭，油布都烧焦了。前头还有人在抵挡！")
	flow.toast("拾得行军干粮两份。")


func _ignite(index: int) -> void:
	if has(FIRE[index]) or has(VICTORY):
		flow.save()
		return
	mark(FIRE[index])
	if index == 2:
		mark("CLUE_T2_OIL")
		flow.toast("从青铜油桶上刮下暗司火油蜡封。", true)
	flow.save()
	flow.sound("SFX_FIRE_CRACKLE")
	flow.bubble([
		"墨衡　接好火折子！好大的东南风！",
		"赵云　油布一挑，连马群也冲散了他们的营寨！",
		"林昭　好猛的火势！东营都烧起来了！",
	][index])


func _end_patrol(_encounter: Dictionary) -> void:
	# 全程绕过巡哨时，留在草营水缸里的反制效果不能带到别的战场。
	state.foodEffects.erase("t2_grass_vat")


func _recover_seal() -> void:
	discover("CLUE_T2_OIL", "林昭　桶上还有封蜡。黑底云纹……这正是广宗那一处留下的印记。")


func _supplies() -> void:
	flow.add_item("army_ration", 2)
	prize(0, 35)
	complete("CLUE_T2_SUPPLIES", "拾得北军干粮两份、银钱三十五文。")


func _charge() -> Dictionary:
	var burning := has(FIRE[0]) or has(FIRE[1]) or has(FIRE[2])
	return {"charge": "趁火破敌，随曹某直取波才大旗！" if burning else "贼军已察觉了！随曹某直取波才大旗！"}


func _cao() -> void:
	if has("FLAG_T2_CAOCAO_BOND"):
		flow.bubble("曹操　颍川才俊，往日亦多闻之。少侠一路保重！")
	elif has("CLUE_T2_MAP"):
		go("t2_map_return")
	elif has("CLUE_T2_WELL"):
		flow.bubble("曹操　既见井边有人埋伏，小心行事，取回布防图要紧。")
	elif has("FLAG_T2_MAP_REQUEST"):
		flow.bubble("曹操　溃兵往西南枯井去了。")
	else:
		go("t2_map_request")


func _recovered_map() -> void:
	flow.save()
	flow.toast("夺回布防图，可回汉营交给曹操。")


func _return_map() -> void:
	if not has("FLAG_T2_CAOCAO_BOND"):
		prize(55)
		Rewards.learn_neigong(state, "mengde_march")
		teach("buff_gallop_qi")
	complete("FLAG_T2_CAOCAO_BOND", "获《孟德行军注》，习得疾风助威诀，修为 +55。")


func spotted() -> bool:
	if place != MAP or not has(ROAD) or has(VICTORY) or has(PATROL) or sites.patrol_held():
		return false
	go("t2_patrol")
	return true


func barred(cell: Vector2i) -> String:
	if place == MAP and not has(ROAD) and grounds.road_limit.has_point(cell):
		return "墨衡　先救下被围的汉军信使！"
	return ""


func guide() -> Array:
	if not has("CLUE_T2_CART"):
		return ["t2_cart", "长社官道 · 查看中箭的运粮车"]
	if not has(ROAD):
		return ["t2_messenger", "沿官道向东驰援汉军信使"]
	if not has(VICTORY):
		if has(FIRE[0]) and has(FIRE[1]) and has(FIRE[2]):
			return ["", "三处火起 · 赶往东门与曹操夹击波才"]
		return ["", "夜潜草营，借风寻连片枯草\n也可直取东门，与曹操夹击波才"]
	return []


func side_guide() -> Array:
	if has("FLAG_T2_QINGYI_TRUTH") and not has("CLUE_T2_OIL"):
		return []
	if place == MAP and has("FLAG_T2_MAP_REQUEST") and not has("FLAG_T2_CAOCAO_BOND"):
		if has("CLUE_T2_MAP"):
			return ["t2_cao_cao", "回汉营将布防图交还曹操"]
		if has("CLUE_T2_WELL"):
			return ["t2_fugitives", "回西南荒井旁，追查抢图人的下落"]
		return ["t2_dry_well", "在长社西南荒野寻找枯井"]
	return []


func pending_matters(list: PackedStringArray) -> void:
	if has("FLAG_T2_CAOCAO_BOND"):
		return
	if has("CLUE_T2_MAP"):
		list.append("回长社汉营向曹操还图")
	elif has("FLAG_T2_MAP_REQUEST"):
		list.append("在长社寻找曹操遗失的布防图")
	else:
		list.append("曹操的长社汉营之邀")
