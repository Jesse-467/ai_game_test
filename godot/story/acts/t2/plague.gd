extends "res://story/acts/section.gd"
## 药行搜证、药谷辨草与雨夜照料。查井和水帘后的机缘均由玩家自行发现。
const MARKET := "changshe_market"
const VALLEY := "herb_valley"
const OUTBREAK := "FLAG_T2_HUA_MET"
const LOCK := "FLAG_T2_HERB_LOCK"
const WON := "FLAG_T2_HERB_WON"
const LOADED := "FLAG_T2_MEDICINE_LOADED"
const DELIVERED := "FLAG_T2_MEDICINE_RETURN"
const HERBS := "FLAG_T2_HERB_REQUEST"
const CURED := "FLAG_T2_PLAGUE_CURED"
const TRUTH := "FLAG_T2_QINGYI_TRUTH"
const SWORD_MET := "FLAG_T2_QIYUE_MET"
const LESSON := "FLAG_T2_SWORD_LESSON"
const DECOY := "milky"
const NOTE := "herb_note_"
const SWORD_PRIZE := "t2_sword_prize"
const SWORD_DISPEL := "t2_sword_prize_dispel"
const LESSON_GIFT := "这枚我早年佩戴的明镜破法玉归你了，再传你两句破法真诀！"
const LESSON_PRAISE := "好一记干净利落的散灵破势！没硬拿蛮力撞我的反震壁，懂得先破气机再递杀招——"
const GRASSES := [
	["violet", "CLUE_T2_VIOLET", "溪石旁的紫叶草", "叶背暗紫，揉碎清香微苦。", "紫背天葵"],
	["blue", "CLUE_T2_BLUE", "寒潭边的幽蓝苔草", "根浸在冷水中，断叶泛着青蓝的汁液。", "寒溪青黛"],
	["milky", "CLUE_T2_MILKY", "岩缝中的蒲草", "形似石菖蒲，茎节却模糊。折断时渗出乳白腥臭的黏汁。", "鬼见愁"],
	["clear", "CLUE_T2_SWEET", "瀑布石隙的蒲草", "九节分明，香气清冽扑鼻。", "九节石菖蒲"],
]


func install() -> void:
	_shelter()
	_warehouse()
	_valley()
	_stela()
	_rain()


func _shelter() -> void:
	point("t2_hua_tuo", "FLAG_T2_DIANWEI_JOINED", CURED, _physician)
	sites.verbs("t2_hua_tuo", {DELIVERED: "问药", LOADED: "交药"})
	point("t2_black_well", ["FLAG_T2_DIANWEI_JOINED", "!" + CURED], "CLUE_T2_POISON_WELL", "t2_well_water")
	ask("t2_well_water", "T2_S13", [
		["protagonist", "俯看井里", "井水怎么成了这种颜色？还透着一股臭味。"],
	], [["打上一桶井水，请师姐查验", "t2_dark_needle"], ["先去看望病患", ""]])
	say("t2_dark_needle", "T2_S13", [
		["su_qingyi", "收针细看", "银针都黑了。井里的阴毒和暗司所用同源，果然不是天灾！"],
	], complete.bind("CLUE_T2_POISON_WELL"))
	say("t2_plague", "T2_S13", [
		["wu_pu", "将药碗递给病患·低声", "师父，棚外又来了十几口人家。"],
		["t2_hua_tuo", "挽袖拭去额汗", "几位少侠来得正好！此次长社大疫绝非寻常暑疫——城外三口官井被人暗投阴毒，可偏生城南所有大药行昨夜竟突然齐刷刷关门断药！"],
		["t2_hua_tuo", "神色严峻", "再无柴胡、黄连压制，三日内这座城至少死伤过半！"],
		["su_qingyi", "望着棚中幼童·指尖微颤", "封井断药……跟当年一模一样……师弟，城南最大的万盛药行平时囤药最厚，今晚咱们去查个明白！"],
	], complete.bind(OUTBREAK))
	say("t2_herbs", "T2_S15", [
		["t2_hua_tuo", "迎住药车·大喜", "有这几车药，棚里的人总算能熬过今晚了！只是井中阴毒霸道，还得现采紫背天葵、寒溪青黛、九节石菖蒲三味奇草，才能拔除毒根。"],
		["wu_pu", "背起药篓", "长社郊外便是百草谷，吴普愿带诸位进山。山间形似之物甚多，得细看叶脉、闻一闻气味，再瞧茎节与汁液。"],
	], complete.bind(HERBS))


func _physician() -> void:
	if not has(OUTBREAK):
		go("t2_plague")
	elif not has(LOADED) and not has(DELIVERED):
		flow.bubble("华佗　万盛药行在城南，几位此去小心。")
	elif not has(HERBS):
		mark(DELIVERED)
		go("t2_herbs")
	elif _herbs_ready():
		flow.bubble("华佗　诸位辛苦了！请将辨好的三味奇草投入大药锅。")
	else:
		flow.bubble("华佗　" + _needed_herbs())


func _warehouse() -> void:
	point("t2_herb_lock", OUTBREAK, LOCK, "t2_lock")
	point("t2_herb_soup", [LOCK, "!" + WON], "FLAG_T2_HERB_SOUP_SETTLED", guarded_meal("t2_herb_soup", _raise_guards))
	point("t2_doorman", [LOCK, "!" + WON, "!FLAG_T2_HERB_SOUP_POISONED"], "FLAG_T2_HERB_EXPOSED",
		flow.bubble.bind("墨衡　他正打盹，借廊柱挡一挡，轻些走。"))
	point("t2_warehouse", LOCK, "CLUE_T2_HOARD", "t2_hoard")
	point("t2_ledger", LOCK, "CLUE_T2_LEDGER", "t2_ledger")
	point("t2_medicine_cart", [WON, "CLUE_T2_HOARD", "CLUE_T2_LEDGER", "!" + DELIVERED],
		LOADED, "t2_load_cart")
	point("t2_drug_master", "FLAG_T2_HERB_EXPOSED", WON, "t2_herb_battle", 4.5)
	ask("t2_lock", "T2_S14", [
		["mo_heng", "凑近铜芯暗锁", "前门封得紧，后巷这扇门倒能试试。"],
	], [["请墨衡解开铜芯暗锁", _unlock], ["暂且离开", ""]])
	say("t2_hoard", "T2_S14", [
		["dian_wei", "划开麻袋·虎目冒火", "[SHAKE:M]狗娘养的！外头百姓一条条等死，这儿倒堆得发霉！"],
		["su_qingyi", "看向满库药材", "柴胡、黄连、金银花……一样都不缺。"],
	], _search.bind("CLUE_T2_HOARD"))
	say("t2_ledger", "T2_S14", [
		["protagonist", "掀起暗扣·抽出底册", "十倍银钱收购全城药材，落款是玄衣暗司的黑底云纹！"],
		["mo_heng", "指向账页一角", "这儿还有一行小字，「疫起民乱，豫州官军自顾不暇」。"],
	], _search.bind("CLUE_T2_LEDGER"))
	say("t2_herb_battle", "T2_S14", [
		["t2_drug_master", "火把骤亮·踹门堵路", "[EMOTE:💢][SHAKE:H]好大的胆子敢闯暗司药库！一个别放跑，全埋后院！", "SFX_HEAVY_STOMP"],
		["dian_wei", "双戟横拦", "[FX:slash_arc]好啊，正要找你算账！"],
	], fight("t2_herb_hoarder", WON, _after_guards, {
		"retry": "t2_drug_master", "fallback": sites.cell_for("t2_herb_soup") + Vector2i(1, -1),
		"on_win": _stash, "hint": "苏清漪　先借后廊掩护，稳住阵脚。"
	}), {"encounter": "t2_herb_hoarder"})
	ask("t2_load_cart", "T2_S14", [
		["zhao_yun", "收起银枪", "掌柜与监工已绑好交官。典兄，同我开库装车！"],
	], [["与赵云、典韦撬开库门，将药材装车", "t2_drug_restored"], ["先看看库里还有什么", ""]])
	say("t2_drug_restored", "T2_S14", [
		["dian_wei", "推起药车", "一袋也别给他们留下，全送往长社疫棚！"],
	], complete.bind(LOADED, "药材装好了。推回疫棚交给华佗。"))


func _unlock() -> void:
	improve("arts", "mechanism", 3, "mo_heng")
	flow.sound("SFX_CHEST_CLICK")
	complete(LOCK, "铜锁应声而开。墨衡机关 +3。")


func _raise_guards() -> void:
	mark("FLAG_T2_HERB_EXPOSED")
	go("t2_herb_battle")


func _after_guards() -> void:
	flow.save()
	if has("CLUE_T2_HOARD") and has("CLUE_T2_LEDGER"):
		flow.bubble("赵云　药材都在南库，快去装车！")
	elif has("CLUE_T2_HOARD"):
		flow.bubble("墨衡　药材找到了，账房里的底册还得查清。")
	elif has("CLUE_T2_LEDGER"):
		flow.bubble("苏清漪　密账在手，快到南库核一核药材。")
	else:
		flow.bubble("苏清漪　监工已伏，库房和账房还得亲自查清。")


func _search(clue: String) -> void:
	mark(clue)
	if has("CLUE_T2_HOARD") and has("CLUE_T2_LEDGER"):
		if has(WON):
			_after_guards()
		else:
			_raise_guards()
	else:
		flow.save()
		flow.bubble("苏清漪　再查查药库。" if clue == "CLUE_T2_LEDGER" else "墨衡　账房里也许还藏着东西。")


func _stash(_encounter: Dictionary) -> void:
	flow.add_item("poison_five_venom")
	flow.toast("收缴五毒蚀骨露一份。")


func _valley() -> void:
	for i in GRASSES.size():
		var row: Array = GRASSES[i]
		var key: String = "t2_herb_" + row[0]
		var leaf: String = "t2_fieldbook_" + row[0]
		point(key, HERBS, row[1], key)
		ask(key, "T2_S15", [["protagonist", row[2], row[3]]], [
			["采摘", _identify.bind(i, true)], ["弃置不采", _identify.bind(i, false)],
			["翻开采药札，比对药方与形貌", leaf],
			["只记下形貌，先去别处看看", _record_plant.bind(i)],
		])
		say(leaf, "T2_S15", [["narrator", "采药札", "{notes}"]], key, {}, _notes.bind(i))
	point("t2_cauldron", HERBS, CURED, _cook)
	point("t2_moss_box", "", "CLUE_T2_MORTAR", _open_box)
	ask("t2_cauldron", "T2_S15", [
		["wu_pu", "核对竹篓", "紫背天葵、寒溪青黛、九节石菖蒲，三味都齐了。"],
	], [["亲手将三味奇草投入大药锅", "t2_healer"], ["再看一看", ""]])
	say("t2_healer", "T2_S15", [
		["su_qingyi", "次日晨起·轻轻放下药碗", "热退了……连那几个最小的孩子也睡稳了。"],
		["t2_hua_tuo", "含笑抚须·双眸如星", "难得乱世之中，仍有诸位这般既敢挥剑破贼、又肯弯腰救民的少年侠士！老夫身无长物，便将毕生所悟《五禽戏》运气心法倾囊相授，再亲手以金针助诸位贯通奇经八脉第二重关窍！"],
		["t2_hua_tuo", "金针落定·回身嘱托", "[FLASH:GOLD]吴普，你随我学医十年，该去更广阔的乱世走走了。暗司以邪毒祸乱天下，你随林少侠与苏姑娘同行，替为师多救些人！", "SFX_EVIDENCE_BREAK"],
		["wu_pu", "郑重长揖", "弟子谨记。"],
	], _cure)


## 临时草札仅保留亲见记录。原方可回看，未辨明的草丛只载形貌，无真名或地点预告。
func _notes(index: int) -> Dictionary:
	var formula := PackedStringArray()
	var observed := PackedStringArray()
	for plant in GRASSES:
		if plant[0] != DECOY:
			formula.append(plant[4])
		if has(plant[1]):
			var disposition := "已弃" if plant[0] == DECOY else "入篓"
			observed.append("%s　%s · %s" % [plant[2], plant[4], disposition])
		elif number(NOTE + plant[0]) > 0 and plant[0] != GRASSES[index][0]:
			observed.append("%s　%s" % [plant[2], plant[3]])
	var page := PackedStringArray(["华佗嘱采　" + "、".join(formula), "眼前所见　" + GRASSES[index][3]])
	page.append_array(observed)
	return {"notes": "\n".join(page)}


func _record_plant(index: int) -> void:
	var plant: Array = GRASSES[index]
	if not has(plant[1]):
		remember(NOTE + plant[0], 1)
	flow.save()
	flow.toast("已将%s的形貌记在采药札上，可在别处比对。" % plant[2])


func _identify(index: int, take: bool) -> void:
	var plant: Array = GRASSES[index]
	var note: String = NOTE + plant[0]
	if take == (plant[0] != DECOY):
		state.get("storyData", {}).erase(note)
	else:
		remember(note, 1)
	if plant[0] == DECOY:
		if take:
			flow.save()
			flow.bubble("吴普　且慢！此草茎节不清，白汁腥臭，哪里是菖蒲？再仔细辨认。")
		else:
			discover(plant[1], "吴普　少侠好眼力！此乃剧毒鬼见愁，千万不可混入药锅！")
	elif take:
		complete(plant[1], "辨得【%s】，收入药篓。" % plant[4])
	else:
		flow.save()
		flow.bubble("吴普　且记下此处，拿不准时再来瞧瞧。")
	if _herbs_ready():
		flow.toast("四处草丛已辨清，三味药齐了。回长社疫棚煎药。")


func _herbs_ready() -> bool:
	for plant in GRASSES:
		if not has(plant[1]):
			return false
	return true


## 只复述华佗已经开过的药名。植物的所在、长相与真伪仍须入谷亲自分辨。
func _needed_herbs() -> String:
	var missing := PackedStringArray()
	for plant in GRASSES:
		if plant[0] != DECOY and not has(plant[1]):
			missing.append(plant[4])
	if missing.is_empty():
		return "药篓虽已满，谷里仍有一处草丛没辨清。须防形似之物混入。"
	return "还缺%s。须进谷细辨。" % "、".join(missing)


func _cook() -> void:
	if _herbs_ready():
		go("t2_cauldron")
	else:
		flow.bubble("吴普　" + _needed_herbs())


func _open_box() -> void:
	Medicines.grant(state, "revival_powder")
	complete("CLUE_T2_MORTAR", "得青玉捣药杵、九转续命丹一份。药囊内记作【九转还魂散】。")


func _cure() -> void:
	if not has(CURED):
		training("hua_tuo")
		# 入队同步传授本门内功 wuqin_guide，下列另为外功与招式。
		recruit("wu_pu", ["wuqin_vitality", "qingnang_upright", "buff_steady_mind"])
		mark("FLAG_T2_WUPU_JOINED")
	complete(CURED, "华佗助五人贯通奇经第二重。吴普同行，传授《五禽导引功》。")
	flow.toast("夜雨忽至。师姐还没回来，去东侧药棚看看。")


func _stela() -> void:
	point("t2_qi_yue", "", LESSON, _challenge, 4.0)
	sites.notice("t2_qi_yue", "", "sword_distant", 13.0)
	var duel := fight("t2_side_broken_sword", LESSON, SWORD_PRIZE,
		{"retry": "t2_qi_yue", "victory_lines": {"brokeQiYueMirror": SWORD_DISPEL}})
	ask("t2_sword_again", "T2_SIDE_01", [
		["protagonist", "望向碑亭", "重剑在手，前辈还在等我破招。"],
	], [["提剑再试", duel], ["重听前辈指点", "t2_sword_teacher"], ["暂退整备", _step_back]])
	say("t2_sword_teacher", "T2_SIDE_01", [
		["t2_iron_sword", "缓缓转身·空荡右袖随风飘动", "[EMOTE:!][SHAKE:L]{valley}……咦，你腰间剑气里竟带着几分颍川书院《散灵破势》的影子？", "SFX_SWORD_DRAW"],
		["protagonist", "抱拳肃然", "晚辈林昭，偶然闯入惊扰前辈清修。方才听闻水帘外有剑鸣如钟，特来拜见。"],
		["t2_iron_sword", "左手重剑重重一顿", "[SHAKE:M][FLASH:WHITE]光学会两招破势皮毛就敢闯乱世？昔年我在西域护商，便是靠一身铁钟反震与重剑硬吃三百马贼！"],
		["t2_iron_sword", "青金光起·重剑横劈", "[SHAKE:H][FX:slash_arc]今日两具木傀助阵——你若破不开我这层金钟反震，趁早回山躲清净去！"],
	], duel, {"encounter": "t2_side_broken_sword", "prelude_ms": 470}, _valley_news)
	for id: String in [SWORD_PRIZE, SWORD_DISPEL]:
		var words := LESSON_PRAISE + LESSON_GIFT if id == SWORD_DISPEL else LESSON_GIFT
		say(id, "T2_SIDE_01", [
			["t2_iron_sword", "抚剑长叹大笑", words],
		], _refine, {"part": "T2_SWORD_PRIZE"})


func _challenge() -> void:
	if has(SWORD_MET):
		go("t2_sword_again")
	else:
		complete(SWORD_MET, "", "t2_sword_teacher")


func _step_back() -> void:
	sites.hold("t2_qi_yue")
	flow.save()


func _valley_news() -> Dictionary:
	return {"valley": "谷外的草药采完了，还有人钻到这水帘后头来？" if has(CURED) else "百草谷外疫火连天，竟还有闲人钻到这水帘后头来？"}


func _refine() -> void:
	var levels: Dictionary = state.skillLevels
	var prior := int(levels.get("dispel_break_qi", 1))
	levels.dispel_break_qi = maxi(2, prior)
	flow.save()
	flow.toast("齐岳传下破法真诀，散灵破势剑已通第二重。" if prior < 2 else "齐岳传下破法真诀，赠明镜破法玉。", true)


func _rain() -> void:
	point("t2_east_shed", CURED, "FLAG_T2_QINGYI_FAINT", "t2_east_shed", 3.5)
	point("t2_towel", "FLAG_T2_QINGYI_FAINT", "FLAG_T2_TOWEL", _cool)
	point("t2_scrap", "FLAG_T2_TOWEL", TRUTH, "t2_last_letter")
	sites.notice("t2_scrap", "林昭　这纸边已经起毛了……")
	say("t2_east_shed", "T2_S16", [
		["protagonist", "冒雨跑进煎药棚", "师姐！脸都烧红了，你还守在药炉边上？", "thunder_rain"],
		["su_qingyi", "循声回身·直直栽进林昭怀中", "师弟……"],
		["protagonist", "背起师姐", "旁边柴房里有干草席，先去避雨。"],
	], complete.bind("FLAG_T2_QINGYI_FAINT", "去西北侧柴房照料师姐。"))
	say("t2_last_letter", "T2_S16", [
		["protagonist", "从草席旁拾起半张发黄残纸", "{memory}"],
		["narrator", "残纸上的亲笔", "清漪亲启：羽林旧事牵连太深，此去洛阳九死一生。若吾不归，切莫令昭儿入洛趟此浑水，携彼归隐燕赵足矣。"],
	], _confess, {}, _memory)
	ask("t2_confess", "T2_S17", [
		["su_qingyi", "声音沙哑轻颤", "……还是被你看见了。对不起，师弟……从涿郡客栈那一晚起，我就一直在瞒着你。"],
		["protagonist", "将残纸折好放回她掌心", "师姐，白天在疫棚看见那些发烧的孩子，你手抖得连药勺都差点端不稳……还有刚才进万盛药行，你说‘封井断药，跟当年一模一样’。这些年，你心里到底藏着什么？"],
		["su_qingyi", "指尖攥住衣角·眼眶通红", "十年前党锢大狱……我爹不过是太学里替忠臣说了两句公道话的小官，全家便被抄没流放豫州。那年夏天发大疫，官府怕染病直接封了流民村、不许进出一贴草药……"],
		["su_qingyi", "垂下长睫·泪水无声滑落", "我才八岁，眼睁睁看着爹娘和弟弟在我怀里一口口咳血断气，喊破喉咙也没人开门……"],
		["su_qingyi", "死死抓紧林昭衣袖", "直到师父路过，把我从死人堆里背回燕赵山门。这么多年我拼了命学医，就是怕身边再有人死在我眼前……师父临走前把这半张字条塞给我，说他回不来的话绝不能让你进洛阳送死。"],
		["su_qingyi", "泪水夺眶而出", "师弟，我一路上总想岔开话头、总想劝你别查太深，不是我不信你的剑……我只是，真的再也承受不起失去最后一个亲人了……"],
	], [["握住师姐的手，与她并肩立誓", _comfort.bind(true)], ["拭去她的眼泪，说起今日获救的百姓", _comfort.bind(false)]])
	say("t2_steady", "T2_S17", [
		["protagonist", "{gesture}", "{answer}"],
		["su_qingyi", "凝视林昭良久·破涕为笑", "……傻师弟，什么时候变得这么会说话了。好——不再瞒你，也不再拦你！不管前面是颍川宗祠、还是虎狼盘踞的洛阳城，师姐陪你并肩走到头！"],
	], _truth, {}, _comfort_words)


func _cool() -> void:
	discover("FLAG_T2_TOWEL", "林昭　冷巾敷好了，外袍也盖好了。咦，师姐袖口滑落的是什么？")


func _memory() -> Dictionary:
	var memory := "这纸边都起了毛……是师父的字！"
	if has("FLAG_T0_HIDDEN_NOTE"):
		memory = "这不是在涿郡客栈开机簧箱时，师姐匆匆收起的半张残纸么？"
	return {"memory": memory}


func _confess() -> void:
	mark("CLUE_T2_LAST_WORDS")
	go("t2_confess")


func _comfort(oath: bool) -> void:
	mark("FLAG_T2_SHARED_OATH" if oath else "FLAG_T2_SHARED_HEALING")
	go("t2_steady")


func _comfort_words() -> Dictionary:
	if has("FLAG_T2_SHARED_OATH"):
		return {"gesture": "反手握住师姐冰凉的手", "answer": "师姐，你从来不用一个人把这些害怕全吞进肚子里。从今往后，我不再是躲在你身后要你护着的小师弟——我们平起平坐、生死与共。师父我们要一起救回来，你也绝不会再孤单一人！"}
	return {"gesture": "替她拭去眼泪", "answer": "十年前没人替你开门，可今天在长社，你我亲手砸开了黑心药行、救活了满城百姓！只要咱们还握着剑与银针，就不会再让那样的悲剧重演！"}


func _truth() -> void:
	teach("qingnang_salvation", "su_qingyi")
	complete(TRUTH, "生死知己，苏清漪悟得青囊渡厄诀。")


func barred(cell: Vector2i) -> String:
	if place != MARKET:
		return ""
	if grounds.apothecary.has_point(cell) and not has(LOCK):
		if not has(OUTBREAK):
			return "院门紧锁，里头无人应声。"
		return "药行大门紧闭，绕到后巷瞧瞧。"
	if grounds.dozing_keeper.has_point(cell) and sites.visible("t2_doorman"):
		return "柱边有人打盹，绕过他再走。"
	return ""


func pending_matters(list: PackedStringArray) -> void:
	if has(SWORD_MET) and not has(LESSON):
		list.append("药谷论剑")


func guide() -> Array:
	if not has(OUTBREAK):
		return ["t2_hua_tuo", "回长社街市，查问焦苦的药烟从何而来"]
	if not has(LOCK):
		return ["t2_herb_lock", "夜探城南万盛药行，寻找后院入口"]
	if not has("CLUE_T2_HOARD") and not has("CLUE_T2_LEDGER"):
		return ["", "探查万盛药行，查明城中断药的缘故"]
	if not has("CLUE_T2_HOARD"):
		return ["t2_warehouse", "到药行南库核对账上的药材"]
	if not has("CLUE_T2_LEDGER"):
		return ["t2_ledger", "到药行账房搜查总账底册"]
	if not has(WON):
		return ["t2_drug_master", "拦下堵门的掌柜与暗司监工"]
	if not has(LOADED) and not has(DELIVERED):
		return ["t2_medicine_cart", "回万盛南库，与赵云、典韦一起装车"]
	if not has(HERBS):
		return ["t2_hua_tuo", "推车回长社疫棚，将药材交给华佗"]
	if not _herbs_ready():
		var examined := 0
		var gathered := 0
		for plant in GRASSES:
			if has(plant[1]):
				examined += 1
				gathered += int(plant[0] != DECOY)
		return ["", "百草谷 · 已辨 %d/4　已采 %d/3\n察看草丛时可翻阅采药札" % [examined, gathered], VALLEY]
	if not has(CURED):
		return ["t2_cauldron", "回长社疫棚，亲手煎药"]
	if not has("FLAG_T2_QINGYI_FAINT"):
		return ["t2_east_shed", "冒雨去东侧药棚找苏清漪"]
	if not has("FLAG_T2_TOWEL"):
		return ["t2_towel", "到柴房替师姐敷上冷巾"]
	if not has(TRUTH):
		return ["t2_scrap", "拾起草席旁滑落的半张残纸"]
	return []
