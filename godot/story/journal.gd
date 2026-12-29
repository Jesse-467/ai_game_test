extends RefCounted
## 任务文字和目标共用一套优先级。跨区时仍返回真实实体标识，路线由玩家自行探索。
const Flow = preload("res://story/story_flow.gd")
const Leads = preload("res://story/leads.gd")
const MapRules = preload("res://story/map_rules.gd")
const Inn = preload("res://story/inn.gd")
const Granary = preload("res://story/granary.gd")
const Siege = preload("res://story/siege.gd")
const TASKS := {
	"su_qingyi": "与苏清漪商议密信",
	"t0_bridle": "后院寻马，先查客栈西侧马厩",
	"t0_hoof": "从西厩向北找新鲜蹄印",
	"t0_horse_thief": "沿雪地马蹄印向西北堵住偷马贼",
	"innkeeper": "回客栈，把青骢马交还老赵掌柜",
	"t0_ash": "同史阿向东追踪潮湿符灰",
	"t0_black_arrow": "沿符灰向东，留心路旁的雪松",
	"xuanfu_boss": "与史阿循箭踪往东门外松林探查",
	"t0_blood_scroll": "亲手翻查雪地中的染血黄帛",
	"t1_cart": "沿常山官道往东，翻查路边倾覆的难民木车",
	"t1_child": "车轮上有新鲜刀痕，沿官道向东探查",
	"t1_tiezhu": "沿街赶往村西木栅，留意拦路的乡勇",
	"t1_zhaoyun": "穿过村街，急赴清溪木桥支援赵云",
	"t1_arrow": "毒箭案 · 从清溪桥头的焦木桩拔出残箭",
	"t1_perilla": "毒箭案 · 去村西青囊庐旁采紫苏",
	"t1_injured_elder": "去村西祠堂查清周伯的箭伤",
	"t1_zhao_leave": "可访村中各处，或与赵云在西村口辞乡",
	"t1_footprint": "追踪 1/3 · 从水车向东南查探溪岸泥地",
	"t1_thread": "追踪 2/3 · 循脚印去东坡桃林",
	"t1_wheat": "追踪 3/3 · 从竹篱向东南查探土路",
	"t1_seed_thief": "沿麦粒追到东南荒庙，接近拴柱的瘦骡",
	"yellow_gate_clerk": "赴广宗北军大营，探明辕门争执",
	"t1_wrench": "把工坊西边的玄铁扳手递给墨衡",
	"t1_luzhi": "可先逛工坊、校场，再到中军帅帐见卢植",
	"t1_dongming": "到西营三号粮仓查明诡火",
	"t1_fire_pot": "勘查火场的焦黑陶罐",
	"t1_cook": "寻找躲在西边灶台后的伙夫老孙",
	"t1_wax_note": "绕到粮仓北面，查看后墙木栅",
	"t1_stove": "将止血草放入伤兵营药炉，帮助师姐义诊",
	"t1_rag": "寻兄 · 在西南溪沟的芦苇里查找痕迹",
	"t1_smoke": "寻兄 · 往西南山坳探查微弱炊烟",
	"t1_atie": "寻兄 · 推开荒坡废窑的木门",
	"t1_hearth": "把黄巾旧号衣扔进窑里的灶膛",
	"t1_postman": "问东门驿卒，或去东南林地打探军情",
	"t1_courier": "沿东门驿道向东南，截住锦衣小厮",
	"t1_shadow": "在东南林地寻找传来粗嗓门的树影",
	"t1_zhoucang": "接近月夜林地中的黄巾义士【周仓】",
	"t1_priest": "在东营残旗前审问大祭酒",
	"t1_body": "到广宗东营残旗旁，查验密使衣襟中的腰牌",
}
var _flow: Flow
var _lead: String:
	get:
		return _flow.state.get("storyLead", "")


func _init(flow: Flow) -> void:
	_flow = flow


func _has(flag: String) -> bool:
	return _flow.has_flag(flag)


func objective() -> String:
	var state := _flow.state
	if state.currentSeason == "T0":
		return _winter(int(state.t0Stage))
	if not _has("CLUE_CS_CART"):
		return "t1_cart"
	if not _has("FLAG_T1_ROAD_CLEAR"):
		return "t1_child"
	if not _has("FLAG_T1_GATE_OPEN"):
		return "t1_tiezhu"
	if not _has("FLAG_T1_BRIDGE_SAVED"):
		return "t1_zhaoyun"
	# 东营凯旋并不等于已经交差。回村补办春麦案时也要知道还有腰牌须送回帅帐。
	if _has("FLAG_T1_BOSS_WON") and not _has("FLAG_T1_ZHANGLIANG_DEFEATED"):
		if not _has("FLAG_T1_PRIEST_DEAD"):
			return "t1_priest"
		return "t1_luzhi" if _has("FLAG_T1_TOKEN_JOINED") else "t1_body"
	if state.currentMapId == "changshan_village":
		var local := _village_tasks()
		if not local.is_empty():
			return local
	if not _has("FLAG_T1_CAMP_GATE"):
		return "yellow_gate_clerk"
	if not _has("FLAG_T1_MOHENG_JOINED"):
		return _granary()
	# 复命后仍可回头查营外诸案，不能让已完结的主线盖住新接的追踪。
	if not _has("FLAG_T1_NIGHT_ALERT") or _has("FLAG_T1_ZHANGLIANG_DEFEATED"):
		return _outskirts()
	if state.get("retryTrigger", "") == "t1_zhangliang":
		return "t1_zhangliang"
	return "t1_zhangliang" if tactics() > 0 else "t1_lamp"


func _winter(stage: int) -> String:
	if stage == 0:
		return "su_qingyi"
	if stage <= 2:
		if _flow.state.get("retryTrigger", "") == "ambush_scout":
			return "ambush_scout"
		return "ambush_scout" if _has("FLAG_T0_WINE_SETTLED") else "t0_poison_wine"
	if stage == 3 and _flow.state.get("retryTrigger", "") == "xuanfu_boss":
		return "xuanfu_boss"
	# 东道追查会清除最后一条线索。暂留后仍按已接的委托，找回实际查到的那一步。
	var horse_pending := stage == 4 and _has("FLAG_T0_HORSE_SEARCH")
	if (_lead == Leads.HORSE or horse_pending) and not _has("FLAG_T0_HORSE_RETURNED"):
		if not _has("CLUE_T0_BRIDLE"):
			return "t0_bridle"
		if not _has("CLUE_T0_HOOF"):
			return "t0_hoof"
		return "innkeeper" if _has("FLAG_T0_HORSE_FOUND") else "t0_horse_thief"
	if stage == 4:
		return "su_qingyi"
	if not _has("CLUE_T0_ASH"):
		return "t0_ash"
	if not _has("CLUE_T0_BLACK_ARROW"):
		return "t0_black_arrow"
	return "t0_blood_scroll" if _has("FLAG_T0_XUANFU_DOWN") else "xuanfu_boss"


func _village_tasks() -> String:
	var treating := not _has("FLAG_T1_HEALED_ELDER") and (_lead == Leads.ARROW or (
		_lead != Leads.WHEAT and _has("FLAG_T1_LU_NEEDS_ARROW")
	))
	if not treating and _has("CLUE_CS_WEDGE") and not _has("CLUE_CS_BLACK_CLOAK"):
		if not _has("CLUE_CS_FOOTPRINT"):
			return "t1_footprint"
		if not _has("CLUE_CS_THREAD"):
			return "t1_thread"
		return "t1_seed_thief" if _has("CLUE_CS_WHEAT") else "t1_wheat"
	if not _has("FLAG_T1_HEALED_ELDER"):
		if _has("FLAG_T1_ELDER_CASE"):
			if not _has("CLUE_CS_BROKEN_ARROW"):
				return "t1_arrow"
			if not _has("CLUE_CS_PERILLA"):
				return "t1_perilla"
		return "t1_injured_elder"
	if not _has("FLAG_T1_ZHAOYUN_JOINED"):
		return "t1_zhao_leave"
	return ""


func _granary() -> String:
	if not _has("FLAG_T1_LUZHI_WARNING"):
		if _lead != Leads.WRENCH and _has("FLAG_T1_LU_NEEDS_ARROW") and not _has("FLAG_T1_HEALED_ELDER"):
			return "t1_injured_elder"
		if _has("FLAG_T1_WRENCH_REQUEST") and not _has("CLUE_MOHENG_CRAFT_KNOWN"):
			return "t1_wrench"
		return "t1_luzhi"
	if _has("FLAG_T1_INVESTIGATING"):
		var missing := Granary.outstanding(_flow.state.worldFlags)
		if not missing.is_empty():
			return missing[0]
	return "t1_dongming"


func _outskirts() -> String:
	if _lead == Leads.COURIER and not _has("CLUE_GZ_SECRET_LETTER"):
		return _courier()
	if _lead == Leads.FOREST and not _has("FLAG_T1_ZHOUCANG_TRUST"):
		return _forest()
	if _lead != Leads.SIBLINGS and _has("FLAG_T1_TEND_WOUNDED") and not _has("FLAG_T1_QUACK_DONE"):
		return "t1_stove"
	if _has("FLAG_T1_SEARCH_BROTHER") and not _has("FLAG_T1_SIBLINGS_DONE"):
		if not _has("CLUE_GZ_CLOTH"):
			return "t1_rag"
		if not _has("CLUE_GZ_SMOKE"):
			return "t1_smoke"
		return "t1_hearth" if _has("FLAG_T1_FOUND_ATIE") else "t1_atie"
	if _has("FLAG_T1_ZHANGLIANG_DEFEATED"):
		if _has("FLAG_T1_COURIER_RUMOR") and not _has("CLUE_GZ_SECRET_LETTER"):
			return _courier()
		if _has("FLAG_T1_FOREST_TRAIL") and not _has("FLAG_T1_ZHOUCANG_TRUST"):
			return _forest()
	if _has("CLUE_GZ_SECRET_LETTER") or _has("FLAG_T1_ZHOUCANG_TRUST"):
		return "t1_luzhi"
	return _courier() if _flow.state.worldFlags.get("FLAG_T1_SEEK_COURIER", true) else _forest()


func _forest() -> String:
	return "t1_zhoucang" if _has("FLAG_T1_ZHOU_SPOTTED") else "t1_shadow"


func _courier() -> String:
	return "t1_courier" if _has("FLAG_T1_COURIER_RUMOR") else "t1_postman"


func tactics() -> int:
	return Siege.TACTICS.size() - Siege.standing(_flow.state.worldFlags).size()


func unfinished() -> PackedStringArray:
	var remaining := PackedStringArray()
	if not _flow.state.openedChests.get("chest_sword", false):
		var step := Inn.latch_step(_flow.state)
		remaining.append("师门机簧箱" if step == 0 else "机簧箱已解 %d/%d" % [step, Inn.LOCKS.size()])
	if not _has("FLAG_T0_WON_DAOIST_DUEL") and _flow.seen("zhuojun_inn", "daoist_wanderer"):
		remaining.append("客栈青衣道人")
	if _flow.state.currentSeason == "T0":
		if _has("FLAG_T0_HORSE_SEARCH") and not _has("FLAG_T0_HORSE_RETURNED"):
			remaining.append("回客栈还马" if _has("FLAG_T0_HORSE_FOUND") else "雪夜寻马")
		return remaining
	var matters := {
		"FLAG_T1_ZHAOYUN_JOINED": "赵云辞乡", "FLAG_T1_HEALED_ELDER": "周伯箭伤",
		"CLUE_CS_BLACK_CLOAK": "春麦失踪" if _has("CLUE_CS_WEDGE") else "常山水车",
		"FLAG_T1_LIUBEI_SPAR": _zhuo_visit(),
		"FLAG_T1_DRILL_WON": "校场练兵", "FLAG_T1_MOHENG_JOINED": "墨衡同行",
		"CLUE_GZ_SECRET_LETTER": "林间截信" if _has("FLAG_T1_COURIER_RUMOR") else "东门驿道",
		"FLAG_T1_ZHOUCANG_TRUST": "月夜周仓" if _has("FLAG_T1_ZHOU_SPOTTED") else "林间人声",
		"FLAG_T1_CAMPFIRE": "四人围炉",
	}
	# 未见过的暗格、尚未听过的委托不在启程时揭晓。已经见面则按实际交接进度提醒。
	if _flow.seen("changshan_village", "t1_spear_page") or _has("CLUE_CS_SPEAR_PAGE"):
		matters.FLAG_T1_SPEAR_STUDIED = "老槐树下的旧匣"
	if _has("FLAG_T1_QUACK_EXPOSED"):
		matters.FLAG_T1_QUACK_DONE = "伤兵营煎药" if _has("FLAG_T1_TEND_WOUNDED") else "张半仙的去处"
	elif _has("FLAG_T1_MEDIC_WARNING") or _flow.seen("guangzong_camp", "t1_quack"):
		matters.FLAG_T1_QUACK_DONE = "伤兵营见闻"
	if _has("FLAG_T1_SEARCH_BROTHER"):
		matters.FLAG_T1_SIBLINGS_DONE = "废窑焚衣" if _has("FLAG_T1_FOUND_ATIE") else "荒坡寻兄"
	elif _flow.seen("guangzong_camp", "t1_aqing"):
		matters.FLAG_T1_SIBLINGS_DONE = "阿青的托付"
	for flag in matters:
		if not _has(flag):
			remaining.append(matters[flag])
	return remaining


func _zhuo_visit() -> String:
	if _has("FLAG_T1_LIUBEI_MEETING"):
		return "涿郡论武"
	if _flow.seen("zhuojun_inn", "t1_liubei") or _flow.seen("zhuojun_inn", "t1_guanyu"):
		return "涿郡义勇"
	return "涿郡街市见闻" if _has("FLAG_T1_ZHUO_VISITED") else "涿郡故地"


func quest() -> String:
	var id := objective()
	var text := _instruction(id)
	if _flow.state.currentSeason == "T0":
		if _flow.state.t0Stage == 4 and id != "su_qingyi":
			text += "\n启程可回客栈找苏清漪"
		elif _flow.state.t0Stage == 3 and _lead == Leads.HORSE and id != "xuanfu_boss":
			text += "\n东门外尚有黄帛待查" if _has("FLAG_T0_XUANFU_DOWN") else "\n另可与史阿往东追查"
		return text
	var region := "changshan_village" if MapRules.VILLAGE.has(id) else "guangzong_camp"
	var other := _spring_alternative(id)
	if not other.is_empty():
		text += "\n" + other
	return _flow.regional_hint(region, text)


## 只报仍能交互的实物。布商离桌后，未动的茶盏与未开的箱子仍可查看。
func _inn_choices() -> String:
	var stops := PackedStringArray()
	if not _flow.state.openedChests.get("chest_sword", false):
		stops.append("机簧箱" if Inn.latch_step(_flow.state) == 0 else "未解完的机簧箱")
	if not _has("FLAG_T0_TEA_SETTLED"):
		stops.append("柜台热茶")
	if not _has("FLAG_T0_WINE_SETTLED"):
		stops.append("西桌布商")
	if stops.is_empty():
		return "从客栈正门出去，留心官道的脚步声"
	return "店内可访 · %s\n或从客栈正门出店" % "、".join(stops)


func _ridge() -> String:
	var sites := Siege.standing(_flow.state.worldFlags)
	if sites.is_empty():
		return "三处已破 · 沿林脊向南，到东营前哨迎战张梁"
	var total := Siege.TACTICS.size()
	var next := "继续拆阵" if _has("FLAG_T1_PATROL_CLEARED") else "避开火把拆阵"
	return "破阵 %d/%d · 尚有%s\n%s，或下坡迎战张梁" % [
		total - sites.size(), total, "、".join(sites), next,
	]


## 只在当前追查有另一条可走的路时补一句。火场、夜袭与战后复命各有不可跳过的前置。
func _spring_alternative(id: String) -> String:
	if id == "t1_luzhi" or _flow.state.get("retryTrigger", "") == id:
		return ""
	if _has("FLAG_T1_CS_NIGHT_DONE") and not _has("FLAG_T1_ZHAOYUN_JOINED") and id != "t1_zhao_leave":
		return "也可先到西村口与赵云辞乡"
	if _has("FLAG_T1_ZHANGLIANG_DEFEATED"):
		return "启程可回广宗向卢植辞行"
	if id == "t1_wrench":
		if _has("FLAG_T1_LU_NEEDS_ARROW") and not _has("FLAG_T1_HEALED_ELDER"):
			return "另须回常山查清周伯的箭伤"
		return "正事可到中军帅帐见卢植"
	if _has("FLAG_T1_MOHENG_JOINED") and not _has("FLAG_T1_NIGHT_ALERT"):
		if _has("CLUE_GZ_SECRET_LETTER") or _has("FLAG_T1_ZHOUCANG_TRUST"):
			return "军情在手，可向卢植请战"
		if id in ["t1_stove", "t1_rag", "t1_smoke", "t1_atie", "t1_hearth"]:
			if not _flow.state.worldFlags.has("FLAG_T1_SEEK_COURIER"):
				return "另可去中军帐问明军情"
			return "另可从东门驿道追查军情" if _has("FLAG_T1_SEEK_COURIER") else "另可去东南林地打探军情"
	return ""


func _instruction(id: String) -> String:
	if _flow.state.get("retryTrigger", "") == id:
		if id == "ambush_scout":
			return "先退回醉雪客栈，整备后再从正门出去"
		if id == "t1_zhoucang":
			return "暂离林间空地，待整备好再来见周仓"
		return "暂退整备 · 先走远几步，回到此处再战"
	if id == "su_qingyi" and _flow.state.t0Stage == 4:
		return "回醉雪客栈找苏清漪，商议启程前往常山"
	if id in ["t0_poison_wine", "ambush_scout"]:
		return _inn_choices()
	if Granary.CORE_CLUES.has(id):
		var missing := Granary.outstanding(_flow.state.worldFlags)
		return "西仓 %s · %s" % [Granary.progress(missing), TASKS[id]]
	if id == "t1_dongming" and _has("FLAG_T1_INVESTIGATING"):
		return "守住三号仓，迎战纵火工兵" if _has("FLAG_T1_DONG_EXPOSED") else "三证齐全，去与董明当面对质"
	if id == "t1_injured_elder" and _flow.state.currentMapId != "changshan_village":
		return "回常山真定村，到祠堂查明周伯的箭伤"
	if id in ["t1_lamp", "t1_zhangliang"]:
		return _ridge()
	if id == "t1_shadow" and _has("FLAG_T1_FOREST_TRAIL"):
		return "循林间低语，沿树影向东潜近"
	if id == "t1_hearth" and _has("FLAG_T1_TRAVEL_MONEY"):
		return "在废窑灶膛焚衣，备三十文送兄妹上路"
	if id == "t1_luzhi":
		if _has("FLAG_T1_ZHANGLIANG_DEFEATED"):
			return "广宗已解围 · 可继续探访三地，或向卢植辞行南下颍川"
		if _has("FLAG_T1_TOKEN_JOINED"):
			return "天已破晓。携颍川腰牌回广宗中军帐，向卢植复命"
		if _has("FLAG_T1_MOHENG_JOINED"):
			if _has("FLAG_T1_CAMPFIRE"):
				return "军情已明，整备后到中军帅帐向卢植请战"
			return "可在西营围炉夜话，整备后向卢植请战"
	return TASKS.get(id, "")
