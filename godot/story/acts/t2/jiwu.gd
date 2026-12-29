extends "res://story/acts/section.gd"
## 城西农舍与己吾山谷。喝酒、机关和两处虎迹各有实体，倒计时只在自由行走时推进。
const MARKET := "changshe_market"
const HILLS := "jiwu_valley"
const STREET := "FLAG_T2_STREET_CLEAR"
const FARM := "FLAG_T2_FARM_OPEN"
const AWAKENED := "FLAG_T2_XUSHU_AWAKENED"
const MONEY := "CLUE_T2_REMITTANCE"
const START := "FLAG_T2_TRAPS_STARTED"
const ESCAPE := "FLAG_T2_PURSUIT_WON"
const REFORM := "FLAG_T2_PURSUIT_DEFERRED"
const JOINED := "FLAG_T2_DIANWEI_JOINED"
const TIMER := "jiwu_ms"
const MAX_MS := 30000
const FARE := 30
const LOG_READY := "FLAG_T2_TRAP_LOG"
const ROPE_READY := "FLAG_T2_TRAP_ROPE"
var _fraction := 0.0


func install() -> void:
	_street()
	_farm()
	_encampment()
	_defenses()
	_hunt()


func _street() -> void:
	point("t2_wine_vendor", "", "", _seller)
	sites.verbs("t2_wine_vendor", {START: "闲谈", "FLAG_T2_CHENLIU_WINE": "闲谈"})
	point("t2_supplier", "", "", flow.menu.bind("shop", "yingchuan_shop"))
	point("t2_storyteller", "", "", flow.bubble.bind("说书老翁　陈留猛士典韦，白日为友报仇，斩了富春长李永，提着一双铁戟杀出了闹市！"))
	point("t2_buyer", "", "FLAG_T2_MEDICINE_RETURN", flow.bubble.bind("买药乡亲　一剂普通的柴胡汤竟涨到五百文，这是要逼死老百姓啊！"))
	sites.notice("t2_buyer", "买药乡亲　五百文？昨日来买还不是这个价钱！", "", 2.5)
	point("t2_xu_fu", "", STREET, "t2_well_fight", Rect2i(-4, -3, 9, 8))
	point("t2_pavilion", STREET, "FLAG_T2_PAVILION", "t2_talk_xu", 3.5)
	say("t2_well_fight", "T2_S07", [
		["t2_father", "被王家恶奴一鞭抽倒", "求求你们，留下俺闺女和这头耕牛！债我们一定还！"],
		["xu_fu_t2", "从茶楼跃下·剑光削断长鞭", "[SHAKE:M][FX:slash_arc]光天化日强抢民女耕牛，颍川城里莫非没王法了？今日小爷替你们松松筋骨！", "SFX_SWORD_DRAW"],
		["t2_officer", "街角铜锣骤响", "[EMOTE:!@guard]快抓刺客！谁帮这白衣小子一起拿下！", "SFX_ALARM_GONG"],
		["protagonist", "与赵云交换眼神·跨步拔剑", "[SHAKE:M]这位小兄弟见义勇为，我们岂能坐视恶捕拿人？杀出东门再说！"],
	], fight("t2_xushu_street", STREET, _street_clear, {"guests": ["xu_fu_t2"], "retry": "t2_xu_fu"}),
		{"encounter": "t2_xushu_street", "prelude_ms": 350,
		"captions": {"xu_fu_t2": {"name": "白衣少年", "title": "持剑游侠"}}})
	say("t2_talk_xu", "T2_S08", [
		["xu_fu_t2", "畅快擦剑大笑", "哈哈！多谢几位兄台仗义相助！在下颍川徐福！方才那一剑多痛快——这世道贪官恶霸横行，等朝廷慢吞吞发公文早就饿死人了，一剑宰了才干净！"],
		["su_qingyi", "神色毫无笑意", "徐公子真觉得，咱们拍拍屁股走了，刚才那户老农就能安稳过日子了？"],
		["xu_fu_t2", "微微一怔", "我替他们夺回了耕牛和女儿，难道还不好？"],
		["su_qingyi", "望向城西炊烟低沉的土墙", "百闻不如一见。天还没黑，咱们悄悄回城西那户农家瞧一眼吧。"],
	], complete.bind("FLAG_T2_PAVILION"))


func _street_clear() -> void:
	flow.save()
	flow.bubble("白衣少年　东门外有座凉亭，咱们过去说话！")


func _seller() -> void:
	if has(START):
		flow.bubble("酒肆东家　己吾那头出了乱子，山道上可还太平？")
	elif has("FLAG_T2_CHENLIU_WINE"):
		flow.bubble("酒肆东家　那两坛都是陈留老窖。遇上投缘的朋友，再一起开坛！")
	else:
		flow.menu("shop", "chenliu_shop")


func _farm() -> void:
	point("t2_farmhouse", ["FLAG_T2_PAVILION", "!" + AWAKENED], FARM, _push_door)
	point("t2_farm_barrow", [FARM, "!" + AWAKENED], "CLUE_T2_FARM_BARROW", _visit.bind(true))
	point("t2_farm_couple", FARM, AWAKENED, _visit.bind(false))
	ask("t2_farm", "T2_S08", [
		["t2_father", "老夫妻跪在独轮车旁", "小恩公快走吧！求您别再来了！王员外刚带人放了狠话——抓不到您，今晚就勾结县兵来烧俺全村、拿俺全家下大狱抵命！咱连耕牛都不敢要了，只能连夜逃荒保命啊……"],
		["xu_fu_t2", "握剑的手猛然一颤·白衣染尘", "[SHAKE:L]……怎么会这样？我明明……我明明是替你们出头、替你们讨公道啊……"],
		["su_qingyi", "扶起农妇·字字如钟", "徐公子，一剑杀贪官固然痛快。可当官府派兵屠村泄愤时，公子的一把剑，能护住城西这百十口老小吗？"],
	], [
		["写信托荀彧庇护，赠三十文盘缠（现有 {purse} 文）", _shelter],
		["劝徐福莫忘初心，凡事还须慎思", "t2_reflection"],
		["暂缓决定，稍后再来", ""],
	], {}, _purse)
	say("t2_protection", "T2_S08", [
		["protagonist", "递上亲笔信与盘缠", "老丈莫慌！拿着这封信与盘缠去城北颍川书院找荀文若公子，书院庄园里王员外绝不敢动你们一根毫毛！"],
		["xu_fu_t2", "望着老夫妻离去·抱拳长揖", "林兄既有剑胆，又有筹谋大局之心！徐福今日方知，匹夫一怒血溅五步，救不了天下苍生……待风波稍息，我便折节收剑，去书院苦读经史兵法！"],
	], _awaken.bind(true))
	say("t2_reflection", "T2_S08", [
		["protagonist", "轻按徐福肩头", "侠义没有错，只是乱世如网，光靠孤勇砍不断整张网。"],
		["xu_fu_t2", "沉默良久·收剑入鞘", "……多谢林兄。待风波稍息，我便去书院苦读。"],
	], _awaken.bind(false))


func _push_door() -> void:
	discover(FARM, "苏清漪　师弟，轻些。老两口都在屋里。")


func _visit(barrow: bool) -> void:
	# 木车贴着桌边。即使点中透过屋门看见的车把，仍须先把脚迈过门槛。
	if not grounds.farm_floor.has_point(position):
		flow.bubble("苏清漪　先进去看看。")
	elif barrow:
		discover("CLUE_T2_FARM_BARROW", "林昭　锅碗瓢盆胡乱塞了一车。老两口要往哪里去？")
	else:
		go("t2_farm")


func _purse() -> Dictionary:
	return {"purse": str(state.silver)}


func _shelter() -> void:
	if state.silver < FARE:
		flow.save()
		flow.toast("盘缠还差 %d 文，可去演武场筹措，或回农舍另作打算。" % (FARE - state.silver))
		return
	go("t2_protection")


func _awaken(shelter: bool) -> void:
	if shelter:
		mark("FLAG_T2_FARM_SHELTER")
		prize(50, -FARE)
		Rewards.bond_all(state, 5)
	else:
		prize(35)
	complete(AWAKENED, "乡亲有了着落。全队羁绊 +5，修为 +50。" if shelter else "徐福立志苦读，修为 +35。")


func _encampment() -> void:
	point("t2_wanted", "", "CLUE_T2_NOTICE", "t2_notice")
	point("t2_bodies", "CLUE_T2_NOTICE", MONEY, "t2_valley")
	point("t2_dianwei", [MONEY, AWAKENED], "FLAG_T2_WINE_OFFER", "t2_meet_dian", 3.5)
	point("t2_dianwei_wine", "FLAG_T2_WINE_OFFER", START, "t2_offer_wine")
	say("t2_notice", "T2_S09", [
		["protagonist", "细读海捕告示", "陈留典韦，为友报仇，白日斩杀富春长李永，逃入己吾山林……悬赏千金。"],
		["protagonist", "拂开榜边尘土", "这道刻痕极浅。暗司云纹！他们也在追典韦。"],
	], complete.bind("CLUE_T2_NOTICE"))
	ask("t2_valley", "T2_S09", [
		["mo_heng", "按了按黑衣探子的胸骨", "好家伙！整个胸膛连肋骨带铁甲被一股怪力一记硬生生砸扁了——怕不是得有七八十斤的重兵器！"],
	], [["翻查两名探子的衣襟", "t2_pages_found"]])
	say("t2_pages_found", "T2_S09", [
		["protagonist", "摸出带血的半页秘档", "一笔银钱送往广宗，一个军官，还有……左丰！"],
		["protagonist", "收好两枚腰牌", "暗司想顺手灭口典韦、再把密档副本带回分舵，反被典韦一戟锤死了两个！{plan}"],
	], complete.bind(MONEY, "收好暗司汇款残页。"), {}, _after_search)
	say("t2_meet_dian", "T2_S10", [
		["dian_wei", "抄起铁戟·咧嘴露白牙", "[EMOTE:!]嘿，又来领千金赏钱的？先说好，俺这双铁戟可不长眼！"],
		["protagonist", "抛出两枚暗司腰牌", "我们不是官府鹰犬，是来宰刚才偷袭你那伙黑衣刺客的。{offer}"],
	], _first_drink, {}, _wine_words)
	ask("t2_offer_wine", "T2_S10", [
		["dian_wei", "拍了拍石墩", "林兄弟，坐！"],
	], [
		["同典壮士饮一杯", _drink],
		["这回不饮，听听山下动静", "t2_gong"],
		["先放下酒碗，稍后再会", ""],
	])
	say("t2_arm_wrestle", "T2_S10", [
		["mo_heng", "手腕被按在石桌上", "[SHAKE:L]哎哎，慢着！这双胳膊里莫不是藏着两架绞盘？"],
		["dian_wei", "拍着大腿哈哈大笑", "痛快！你们这帮江湖朋友对俺胃口！"],
	], "t2_gong")
	say("t2_toast", "T2_S10", [
		["dian_wei", "举起酒碗·朗声笑道", "痛快！你们这帮江湖朋友对俺胃口！"],
	], "t2_gong")


func _after_search() -> Dictionary:
	if has(AWAKENED):
		return {"plan": "顺着溪声往里走，典韦就在前面！"}
	return {"plan": "追兵怕是还在附近。咱们先回长社街市备齐行装，再来寻他。"}


func _wine_words() -> Dictionary:
	return {"offer": "先喝两碗好酒！" if Stock.count(state, "chenliu_wine") > 0 else ""}


func _first_drink() -> void:
	mark("FLAG_T2_WINE_OFFER")
	_drink()


func _drink() -> void:
	meal("t2_dianwei_wine", _after_wine)


func _after_wine(result: Dictionary) -> void:
	if result.get("cancel", false):
		go("t2_offer_wine")
	elif has("FLAG_T2_DIANWEI_TOAST"):
		go("t2_arm_wrestle" if result.get("shared", false) else "t2_toast")
	else:
		go("t2_gong")


func recover() -> bool:
	if place == HILLS and has("FLAG_T2_DIANWEI_WINE_SETTLED") and not has(START):
		_after_wine({"shared": has("FLAG_T2_CHENLIU_WINE")})
		return true
	return false


func _defenses() -> void:
	point("t2_log", START, ESCAPE, _trap.bind(true))
	point("t2_rope", START, ESCAPE, _trap.bind(false))
	sites.verbs("t2_log", {LOG_READY: "已备"})
	sites.verbs("t2_rope", {ROPE_READY: "已备"})
	point("t2_pursuit", START, ESCAPE, "t2_pursuit", 4.0)
	say("t2_gong", "T2_S10", [
		["mo_heng", "山下锣声犬吠齐起·搓手坏笑", "[EMOTE:!]硬拼多累！林昭、赵云，趁他们还没爬上窄道，跟我去坡口架两个小玩意儿招待他们！", "SFX_ALARM_GONG"],
	], _prepare)
	say("t2_pursuit", "T2_S10", [
		["t2_pursuit", "挥刀冲进窄道", "[SHAKE:M][FX:slash_arc]典韦受死！"],
		["protagonist", "盯紧领头的快手", "{command}"],
		["dian_wei", "两柄铁戟横扫而出", "[FLASH:GOLD][SHAKE:H]哈哈！俺倒要看看，谁能拿俺换那千金！"],
	], fight("t2_dianwei_pursuit", ESCAPE, "t2_hunter", {
		"guests": ["dian_wei"], "retry": "t2_pursuit", "fallback": sites.cell_for("t2_dianwei") + Vector2i.DOWN,
		"on_win": _clear_timer, "on_withdraw": _regroup.bind(false), "on_loss": _regroup.bind(true),
		"hint": "墨衡　滚木、绊索都备好了，咱们守住窄道再战！",
		"unresolved": {
			LOG_READY: "墨衡　山道这么窄，硬拼干啥？先看看坡口能用的物件。",
			ROPE_READY: "墨衡　拿住山坡还不够，还得想办法拦住他们的马。"
		},
		"waiting": "典韦　追兵就在酒棚南面那条窄道上，待你整备好了，咱们一同迎敌！"
	}), {"encounter": "t2_dianwei_pursuit"}, _ambush_words)


func _ambush_words() -> Dictionary:
	var log_ready := has(LOG_READY)
	var rope_ready := has(ROPE_READY)
	var command := "子龙，与我护住窄道！"
	if log_ready and rope_ready:
		command = "[SHAKE:H]斩绳！滚木下来了，前排也叫铁索绊住了！"
	elif log_ready:
		command = "[SHAKE:M]斩绳！放滚木！"
	elif rope_ready:
		command = "[SHAKE:M]绊马索起！"
	return {"command": command}


func _prepare() -> void:
	flow.sound("dog_bark")
	mark(START)
	_restart_timer()
	flow.save()


func _restart_timer() -> void:
	_fraction = 0.0
	remember(TIMER, MAX_MS)


## 只在首次追及时主动拦截。退战不倒拨布置时间，败退才让玩家重整机关。
## 两者都必须亲自走回窄道，不因巡回或读档而立刻重开布阵。
func _regroup(defeated: bool) -> void:
	mark(REFORM)
	if defeated:
		_restart_timer()


func _clear_timer(_encounter: Dictionary) -> void:
	flags.erase(REFORM)
	state.get("storyData", {}).erase(TIMER)


func _trap(log_frame: bool) -> void:
	var key := LOG_READY if log_frame else ROPE_READY
	if has(key):
		flow.bubble("机关已经扣好。")
	elif number(TIMER) <= 0:
		flow.bubble("墨衡　追兵已经冲上来，来不及再布机关了！")
	else:
		discover(key, "墨衡　滚木架的楔子拆下来了，拉绳留给你！" if log_frame else "林昭　铁索已经扣紧，枯草一盖就看不出来了。")
		if has(LOG_READY) and has(ROPE_READY):
			flow.toast("两处机关就绪，可往酒棚南面的窄道迎敌。")


func observe(_cell: Vector2i, delta: float) -> bool:
	if place != HILLS or not has(START) or has(ESCAPE) or number(TIMER) <= 0:
		return false
	_fraction += delta * 1000.0
	var elapsed := floori(_fraction)
	_fraction -= elapsed
	remember(TIMER, maxi(0, number(TIMER) - elapsed))
	if number(TIMER) > 0:
		return false
	if has(REFORM):
		flow.save()
		flow.bubble("典韦　他们把窄道堵死了，准备好了就一同打出去！")
		return false
	go("t2_pursuit")
	return true


func status_line() -> String:
	if place == HILLS and has(START) and not has(ESCAPE) and number(TIMER) > 0:
		var armed := int(has(LOG_READY)) + int(has(ROPE_READY))
		return "机关 %d/2　追兵 %d 息" % [armed, ceili(number(TIMER) / 1000.0)]
	return ""


func _hunt() -> void:
	point("t2_paw", ESCAPE, "CLUE_T2_PAW", discover.bind("CLUE_T2_PAW", "赵云　体长至少九尺，绝非凡虎！"))
	point("t2_fur", "CLUE_T2_PAW", "CLUE_T2_FUR", discover.bind("CLUE_T2_FUR", "苏清漪　大家备好护体真气与解伤药，前头瀑布口便是虎穴！"))
	sites.notice("t2_paw", "赵云　泥里的印子，好大！")
	sites.notice("t2_fur", "苏清漪　树皮上还挂着血。")
	point("t2_tiger", "CLUE_T2_FUR", JOINED, "t2_tiger", 4.5)
	say("t2_hunter", "T2_S11", [
		["t2_hunter", "沿山路急奔而来", "典壮士！涧口那头咬死三个猎户的吊睛白额大虫又拦在出山小道上了，俺们全村都不敢下山打柴啦！"],
		["dian_wei", "扛起双铁戟", "俺吃乡亲们半个月干粮，早答应宰了这畜生！林兄弟、赵兄弟，走，陪俺去涧口会会这山大王！"],
	])
	say("t2_tiger", "T2_S11", [
		["zhao_yun", "虎啸震落山石", "[EMOTE:!][SHAKE:H]当心峭壁！"],
		["dian_wei", "狂笑迎上·双戟交叉架住虎爪", "[FLASH:GOLD][SHAKE:H][FX:slash_arc]好大一头吊睛白额虎！"],
	], fight("t2_tiger_hunt", JOINED, "t2_join_dian", {
		"guests": ["dian_wei"], "retry": "t2_tiger", "on_win": _recruit_dian,
	}), {"encounter": "t2_tiger_hunt", "prelude_ms": 620})
	say("t2_join_dian", "T2_S12", [
		["dian_wei", "坐上青石·一拍胸脯", "林兄弟、赵兄弟，还有爱鼓捣机关的墨老哥和心善的苏姑娘！俺典韦长这么大，杀过贪官、斗过猛虎，却从没跟这么讲义气、这么对脾气的一帮人并肩干过仗！"],
		["dian_wei", "目光炽热", "这己吾山俺也待腻了——往后你指哪儿，俺这双八十斤大铁戟就替你砸哪儿，别的不图，管够好酒大肉就行！"],
		["protagonist", "大笑握住典韦的手", "好！求之不得！从今日起，前排铁壁交给你与墨大哥、子龙兄，咱们五人九宫大阵——正式成军！"],
		["su_qingyi", "忽然迎风抬头", "这股焦苦的药烟味……快回长社！"],
	], _travel_home)


func _recruit_dian(_encounter: Dictionary) -> void:
	recruit("dian_wei", ["elai_shatter", "halberd_cyclone", "iron_guardian", "reflect_iron_bell"])
	if has("FLAG_T2_DIANWEI_TOAST"):
		Rewards.bond(flow.member("dian_wei"), 10)


func _travel_home() -> void:
	flow.save()
	var note := "典韦执双戟同行，传授《虎贲金钟功》。"
	if has("FLAG_T2_DIANWEI_TOAST"):
		note += "酒棚结交另添羁绊 +10。"
	flow.toast(note, true)


func guide() -> Array:
	if not has(STREET):
		return ["t2_xu_fu", "往长社街市补给，看看井台前出了什么事"]
	if not has("FLAG_T2_PAVILION"):
		return ["t2_pavilion", "沿城外小路到东门凉亭与白衣剑客会合"]
	if not has(FARM) and not has(AWAKENED):
		return ["t2_farmhouse", "随徐福回访城西老农一家"]
	if not has(AWAKENED):
		return ["t2_farm_couple", "进屋，问问老农家里的情形"]
	if not has("CLUE_T2_NOTICE"):
		return ["t2_wanted", "北上陈留己吾，查看山林路口的海捕告示"]
	if not has(MONEY):
		return ["t2_bodies", "沿溪谷深入，寻找黑衣探子的踪迹"]
	if not has("FLAG_T2_WINE_OFFER"):
		return ["t2_dianwei", "往溪畔猎户酒棚寻典韦"]
	if not has(START):
		return ["t2_dianwei_wine", "回溪畔酒棚，看看典韦递来的酒碗"]
	if not has(ESCAPE):
		if number(TIMER) <= 0 or (has(LOG_READY) and has(ROPE_READY)):
			return ["t2_pursuit", "到酒棚南面的窄道，迎击山下追兵"]
		return ["", "趁追兵未至在坡口设伏\n也可直赴酒棚南面的窄道迎敌"]
	if not has("CLUE_T2_PAW"):
		return ["t2_paw", "循峡谷小道寻找猛虎踪迹"]
	if not has("CLUE_T2_FUR"):
		return ["t2_fur", "循着爪印，在峡谷深处查找虎踪"]
	if not has(JOINED):
		return ["t2_tiger", "穿过石缝，到悬崖涧口助典韦逐虎"]
	return []
