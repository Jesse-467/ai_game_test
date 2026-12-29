extends "res://story/acts/section.gd"
## 广宗城破与太行山道。拆囊、三道筹备和是否护全营由玩家分别决定。
const FALL := "FLAG_T3_CITY_FALL"
const BAG := "FLAG_T3_BAG_OPEN"
const ROUTED := "FLAG_T3_WANG_ROUTED"
const KIN := "FLAG_T3_KIN_ESCORT"
const ARRIVED := "FLAG_T3_ESCORT_ARRIVED"
const MERCY := "FLAG_YELLOW_TURBAN_MERCY"
const LEFT := "FLAG_T3_GUANGZONG_DONE"
const JOINED := "FLAG_T3_ZHOUCANG_JOINED"
const TOKEN := "ev_t2_guojia_bag"
const ELDER_MET := "FLAG_T3_YUEPAN_MET"
const LESSON := "FLAG_T3_TAISHAN_LESSON"
const DEFENCE := "t3_guangzong_mercy"
const STONE_IMPACT := [{"op": "hitstop", "atMs": 32, "durationMs": 90}]
const MOUNTAIN_STANCE := [
	{"op": "camera_zoom", "scale": 1.12, "durationMs": 300},
	{"op": "actor_attack_fx", "actor": "adversary", "target": "center", "effect": "slash_arc", "color": "gold", "atMs": 285},
	{"op": "camera_shake", "strength": "heavy", "atMs": 323},
]


func install() -> void:
	_refugees()
	_prepare()
	_decision()
	_taihang()
	_tablet()


func _refugees() -> void:
	point("t3_surrender", "FLAG_LUZHI_CLEARED", FALL, "t3_fall", 4.0)
	say("t3_fall", "T3_S04", [
		["zhao_yun", "望向满地残破黄布", "广宗城已破。张角早已病逝，张梁也死在乱军之中。城西跪着的，是放下兵器的冀州乡亲。"],
		["t3_wang_ku", "拔剑狞笑", "[SHAKE:M]奉京城密旨——黄巾余孽罪不容诛，无论老弱妇孺，今晚亥时三刻一律赶入西谷坑杀以儆效尤！"],
		["t3_zhou", "断刀拄地·护住身后妇孺", "[SHAKE:H]放你娘的屁！张角大贤良师早死了，俺们放下兵器投降只求一口活命饭！这些全是被逼得没活路的冀州老小，你们要杀，先从俺周仓尸体上踏过去！"],
		["protagonist", "强按怒火·手触怀中锦囊", "郭奉孝临别时交代过，遇上杀降之险，便拆开此囊。"],
	], complete.bind(FALL, "在证物袋中找出郭嘉相赠的青色锦囊。"))
	ask("t3_unseal", "T3_S05", [
		["protagonist", "取出青色锦囊", "这枚绳结，还是在颍川北门系下的。"],
	], [["亲手解开绳结", "t3_advice"], ["先收回怀中", ""]])
	say("t3_advice", "T3_S05", [
		["narrator", "郭嘉手书", "硬拼数万官军乃自寻死路。皇甫嵩素重仁名，绝不会下令屠戮妇孺——下令坑杀者必是暗司收买的监军酷吏！"],
		["narrator", "手书下半", "验破毒粥，莫使周仓等人中计。潜入监军帐夺其假令，提前清开太行山暗道。三事齐备，当众揭穿假令、只诛首恶、护民入山，汉军士卒必不敢动！"],
	], complete.bind(BAG))


func can_open(item: String) -> bool:
	return item == TOKEN and place == "guangzong_front" and has(FALL) and not has(BAG)


func open_item(_item: String) -> void:
	go("t3_unseal")


func _prepare() -> void:
	var preparing := [BAG, "!" + ROUTED, "!" + KIN, "!" + LEFT]
	point("t3_porridge", preparing, "FLAG_T3_PORRIDGE_SETTLED", meal.bind("t3_porridge", _porridge))
	point("t3_eaves", preparing, "CLUE_T3_OVERHEARD", "t3_eaves")
	point("t3_order", [preparing, "CLUE_T3_OVERHEARD"], "FLAG_T3_EXPOSED_FAKE_ORDER", _steal)
	point("t3_boulder", preparing, "FLAG_T3_CLEARED_ESCAPE_PATH", "t3_clear_path")
	say("t3_eaves", "T3_S05", [
		["t3_wang_ku", "隔帐低语", "只说是皇甫将军的令。到亥时三刻，一个也别留下。"],
		["protagonist", "隐在树影中", "帐中那份文书……得设法拿到手。"],
	], complete.bind("CLUE_T3_OVERHEARD"))
	ask("t3_clear_path", "T3_S05", [
		["mo_heng", "摸过石壁", "这条旧道能接进太行山腹。典兄，助老子一臂之力！"],
	], [["与墨衡、典韦合力清开石障", _open_path], ["先回营地", ""]])


func _porridge(result: Dictionary) -> void:
	if result.get("action") == "overturn":
		flow.bubble("苏清漪　快拦住分粥的人！这锅绝不能再给乡亲们喝。")
	elif result.get("action") == "refuse":
		flow.bubble("林昭　咱们搁下了碗，领粥的队伍还在往前挪。")


func _steal() -> void:
	discover("FLAG_T3_EXPOSED_FAKE_ORDER", "林昭　密令上的大印是假的！王酷竟敢假传皇甫公军令。")


func _open_path() -> void:
	flow.sound("SFX_HEAVY_STOMP")
	discover("FLAG_T3_CLEARED_ESCAPE_PATH", "典韦　石头搬开了！老弱妇孺也能平平安安过去。")


func _decision() -> void:
	point("t3_wang_ku", [BAG, "!" + LEFT, "!" + KIN], ROUTED, "t3_wang", 3.5)
	ask("t3_wang", "T3_S06", [
		["t3_wang_ku", "火把照亮西谷", "[EMOTE:💢]亥时三刻已到，把人往西谷赶！"],
		["t3_zhou", "断刀横在胸前", "{address}身后的老人、孩子，一条命也是命啊！"],
	], [["{stand}{reserve}", "t3_hold_line"],
		["严守法度，只救周仓与王二牛的同乡", "t3_limited"],
		["先退回树影，再作准备", _later]], {}, _address)
	ask("t3_limited", "T3_S06", [
		["zhao_yun", "默然望向西谷", "若只趁夜带走百余同乡，其余降卒便无人相护了。"],
	], [
		["趁夜先带百余人走", _escort_kin], ["回身护全营老弱{reserve}", "t3_hold_line"],
		["退回林中，再作准备", _later],
	], {}, _address)
	say("t3_depart_zhou", "T3_S06", [
		["t3_zhou", "远望西谷火把·郁郁抱拳", "多谢救了俺和同乡。可那么多乡亲没能活着出来……俺得留下。诸位保重。"],
		["su_qingyi", "握紧药囊·沉默许久", "……走吧。皇甫公的信到了，南阳宛城还在苦战。"],
	], _leave_zhou)
	say("t3_hold_line", "T3_S06", [
		["protagonist", "{stance}", "[SHAKE:M]{challenge}"],
		["t3_zhou", "热泪盈眶·抄起大刀", "[SHAKE:H][FX:slash_arc]俺周仓，与你们并肩这一回！"],
	], fight(DEFENCE, ROUTED, _escort_all, {
		"guests": ["zhou_cang"], "retry": "t3_wang_ku", "fallback": sites.cell_for("t3_surrender") + Vector2i.DOWN,
		"on_loss": _reset_porridge, "hint": "苏清漪　手书上交代的事都办妥了。先回降营整备，再去拦住王酷。",
		"unresolved": {
			"FLAG_T3_SAVED_PORRIDGE": "苏清漪　先退回降营。郭先生那封手书，再想想是否有所遗漏。",
			"FLAG_T3_EXPOSED_FAKE_ORDER": "苏清漪　那道密令的来历还没查清，回降营再想想办法。",
			"FLAG_T3_CLEARED_ESCAPE_PATH": "苏清漪　乡亲们的退路还没打通，先回降营！"
		}
	}), {"encounter": DEFENCE}, _words)


func _address() -> Dictionary:
	var reserve := flow.guest_reserve("zhou_cang")
	return {
		"address": "林兄弟，" if has("FLAG_T1_ZHOUCANG_TRUST") else "诸位好汉，",
		"stand": "高举假令与手谕，护全营老弱入太行" if _has_orders() else "冒通缉之险，护全营老弱入太行",
		"reserve": "（周仓入阵，%s暂歇）" % reserve if not reserve.is_empty() else "",
	}


func _has_orders() -> bool:
	return Evidence.owns(state, "ev_t3_forgery") and Evidence.owns(state, "ev_t3_edict")


func _words() -> Dictionary:
	var challenge := "降者已经弃械，怎能滥杀无辜！今日我等只诛酷吏与暗司走狗，护这数万冀州百姓进太行山活命！"
	if has("FLAG_T3_EXPOSED_FAKE_ORDER"):
		challenge = "监军王酷私通玄衣暗司、假传屠降妖令！普通北军弟兄退后，今日我等只诛酷吏与暗司走狗，护这数万冀州百姓进太行山活命！"
	return {
		"challenge": challenge,
		"stance": "高举暗司假令与皇甫嵩手谕" if _has_orders() else "横剑挡在老弱与刀锋之间",
	}


func _later() -> void:
	sites.hold("t3_wang_ku")
	flow.save()


func _escort_kin() -> void:
	discover(KIN, "赵云　趁夜护送周仓与同乡，走北面出山的古道。")


func _escort_all() -> void:
	flow.save()
	flow.bubble("赵云　后队还有妇孺。往西走，护住太行谷口！")


func _leave_zhou() -> void:
	mark("FLAG_T3_LIMITED_RESCUE")
	complete(LEFT, "皇甫嵩军书送到，南下宛城。")


func _reset_porridge() -> void:
	if not has("FLAG_T3_SAVED_PORRIDGE"):
		flags.erase("FLAG_T3_PORRIDGE_SETTLED")


func _taihang() -> void:
	point("t3_rear", ROUTED, MERCY, _reach_pass, 4.0)
	point("t3_outlet", _can_leave, LEFT, _outlet)
	sites.verbs("t3_outlet", {KIN: "送别"})
	say("t3_rear_guard", "T3_S06", [
		["zhao_yun", "护送最后几架牛车", "后队还有妇孺没进山，追骑已到谷口！"],
		["protagonist", "拔剑转身", "[SHAKE:M]周仓，跟我断后！", "SFX_SWORD_DRAW"],
	], fight("t3_taihang_rear", MERCY, "t3_thanks", {
		"guests": ["zhou_cang"], "retry": "t3_rear",
		"on_loss": _resume_escort, "on_withdraw": _resume_escort,
		"waiting": "周仓　大伙儿的车都朝太行山道去了，快去守住谷口！"
	}),
		{"encounter": "t3_taihang_rear"})
	say("t3_thanks", "T3_S07", [
		["t3_zhang", "立于晨雾之中·拱手致敬", "诸位大侠今日仁义，我黑山十万流民永世不忘！日后九州若有难，太行山必为诸位留一条生路！"],
	], _promise)
	say("t3_sworn", "T3_S07", [
		["t3_zhou", "单膝跪地·双手捧刀", "{memory}这天下真讲仁义的，不是苍天也不是黄天，是你们这群握着剑的好汉！", "SFX_HEAVY_STOMP"],
		["t3_zhou", "眼眶发红·笑声震天", "从今往后，俺周仓这条命归你管了！前排砍人、背行李、喝酒打架，全交俺！"],
		["dian_wei", "哈哈大笑·一把拉起周仓", "好啊好啊！可算来了个能跟俺典韦拼酒掰手腕的粗豪汉子！"],
	], _join, {}, _memory)
	say("t3_fare_zhou", "T3_S07", [
		["t3_zhou", "拱手谢过", "俺得留下照看乡亲们。这条生路是诸位拿命拼出来的，俺记住了！"],
	], complete.bind("FLAG_T3_ZHOU_STAYED"))
	ask("t3_pass_warning", "T3_S07", [
		["protagonist", "回望碑林", "岳前辈还在等我接招。这一出山，再折回来怕已赶不上了。"],
	], [["继续出山，听取军情", "t3_urgent"], ["暂留山中", ""]])
	say("t3_urgent", "T3_S07", [
		["report_scout", "奉上皇甫嵩军书", "残余暗司线人已随黄巾余部南窜南阳宛城，左中郎将朱儁与江东猛虎孙坚正苦攻宛城！"],
	], complete.bind(LEFT, "离开太行，南下宛城。"))


## 两支人马只有一个出口。选择护全营就必须赶到谷口断后，不能从岔道直接离去。
func _can_leave() -> bool:
	return has(MERCY) or has(KIN)


func _reach_pass() -> void:
	mark(ARRIVED)
	go("t3_rear_guard")


func _resume_escort() -> void:
	flags.erase(ARRIVED)


func _outlet() -> void:
	if has(KIN):
		mark(ARRIVED)
		go("t3_depart_zhou")
	elif has(ELDER_MET) and not has(LESSON):
		go("t3_pass_warning")
	else:
		go("t3_urgent")


func _promise() -> void:
	mark("FLAG_T3_TAIHANG_VOW")
	go("t3_sworn" if has("FLAG_T1_ZHOUCANG_TRUST") else "t3_fare_zhou")


func _memory() -> Dictionary:
	var memory := "林兄弟！去年那桩旧账，俺今日放下了。你们竟肯顶着掉脑袋的罪名救下俺冀州几万父老乡亲——"
	if has("FLAG_T0_SPARED_PEASANT"):
		memory = "林兄弟！从去冬涿郡饶二牛一命，到今夜顶着掉脑袋的罪名救下俺冀州几万父老乡亲——"
	return {"memory": memory}


func _join() -> void:
	var knew_bell: bool = "huben_bell" in state.unlockedNeigong
	recruit("zhou_cang", ["heifeng_cleave", "iron_comrade"])
	complete(JOINED, "周仓捧刀拜服，愿与众人同行。" if knew_bell else "周仓捧刀拜服，传授《虎贲金钟功》。")


func _tablet() -> void:
	point("t3_yue_pan", [MERCY, "!" + LEFT], LESSON, _elder, Rect2i(-4, -4, 9, 9))
	sites.notice("t3_yue_pan", "", "rock_fall", 8.0)
	var duel := fight("t3_side_taishan_elder", LESSON, "t3_wall_prize", {"retry": "t3_yue_pan"})
	ask("t3_taishan_again", "T3_SIDE_02", [
		["protagonist", "向碑前老人拱手", "这一回，且试试能不能撼动前辈的守势。"],
	], [["再试一场", duel], ["重听前辈指点", "t3_taishan"], ["暂退整备", _step_back]])
	say("t3_taishan", "T3_SIDE_02", [
		["dian_wei", "瞪圆双眼·青石轰然碎裂", "[FLASH:GOLD][SHAKE:H]好家伙！俺典韦力气够大了，这老爷子居然拿肉身硬弹碎了一块千斤大石头？！", "SFX_HEAVY_STOMP", STONE_IMPACT],
		["t3_yue_pan", "拍去石粉·声如洪钟", "哈哈哈哈！老夫年轻时随窦将军北伐燕然，靠的不是蛮力，是以根骨化泰山、以己身借敌锋的守御绝艺！看你们几个娃娃刚护着几万广宗百姓逃进山来，倒有几分大汉男儿的仁义血性——"],
		["t3_yue_pan", "双脚踏地·展臂", "[SHAKE:M]想学老夫压箱底的【不动泰山壁】？拿你们手里的真本事，来撞一撞老夫这身老骨头！", "", MOUNTAIN_STANCE],
	], duel, {"encounter": "t3_side_taishan_elder", "prelude_ms": 520})
	say("t3_wall_prize", "T3_SIDE_02", [
		["t3_yue_pan", "递出刻碑拓本", "记住！反震之术最重体质根基，但切忌遇上那些阴损的破法驱散手还傻站着挨打！去吧，替老夫护好山外的百姓！"],
	], _wall_prize)


func _elder() -> void:
	if has(ELDER_MET):
		go("t3_taishan_again")
	else:
		complete(ELDER_MET, "", "t3_taishan")


func _step_back() -> void:
	sites.hold("t3_yue_pan")
	flow.save()


func _wall_prize() -> void:
	for actor in state.party:
		actor.attrs.con += 2
	complete("FLAG_T3_TAISHAN_GIFT", "领会不动泰山壁，全队体质 +2。")


func guide() -> Array:
	if not has(FALL):
		return ["t3_surrender", "广宗城破 · 去城西察看动静"]
	if not has(BAG):
		return ["", "亲手打开证物袋中的郭嘉广宗锦囊"]
	if not has(LEFT):
		if has(KIN):
			return ["t3_outlet", "趁夜护送周仓与同乡到北面出山古道"]
		if not has(ROUTED):
			var preparation := flow.recon_note(DEFENCE, "锦囊三策", true)
			if has("CLUE_T3_OVERHEARD") and not has("FLAG_T3_EXPOSED_FAKE_ORDER"):
				preparation += " · 帐中密令尚未到手"
			elif has("FLAG_T3_PORRIDGE_KNOWN") and not has("FLAG_T3_PORRIDGE_SETTLED"):
				preparation += " · 粥棚还在分粥"
			return ["", preparation + "\n在降卒营筹备，于西谷决断众人去留"]
		if not has(MERCY):
			if has("FLAG_T3_CLEARED_ESCAPE_PATH"):
				return ["t3_rear", "山道已清，断后可早一轮撤离\n赴太行谷口，护住最后一批妇孺"]
			return ["t3_rear", "到太行山道断后，护住最后一批妇孺"]
		if has(ELDER_MET) and not has(LESSON):
			return ["t3_outlet", "沿古道出山后，恐难再与岳磐切磋"]
		return ["t3_outlet", "沿太行古道出山，查看南方军情"]
	return []
