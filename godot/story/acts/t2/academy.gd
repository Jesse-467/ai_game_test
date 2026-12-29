extends "res://story/acts/section.gd"
## 藏书阁。先逐处勘验和盘问，在庭上由玩家按顺序提交证物，第二问接受两证任一先后。
const Search = preload("res://story/acts/t2/school_search.gd")
const ALERT := "FLAG_T2_ACADEMY_ALERT"
const UNMASKED := "FLAG_T2_ACCUSED"
const WON := "FLAG_T2_SPY_DEFEATED"
const SOLVED := "FLAG_T2_ACADEMY_SOLVED"
const MISTAKE := "FLAG_T2_ARCHIVE_MISS"
const CHESS := "FLAG_T2_CHESS_SOLVED"
const CHESS_SEEN := "FLAG_T2_CHESS_SEEN"
const CARDS := ["ev_t2_cloth", "ev_t2_hand", "ev_t2_musk", "ev_t2_window"]


func install() -> void:
	_arrival()
	_stone_table()
	_trial()
	_fight()


func _arrival() -> void:
	for id in ["t2_xun_yu", "t2_guo_jia"]:
		point(id, "", "", _advisers.bind(id))
		sites.verbs(id, {
			"FLAG_T2_SHRINE_FOUND": "叙谈", "FLAG_T2_QINGYI_TRUTH": "会商",
			SOLVED: "叙谈", ALERT: "问案",
		})
	point("t2_scholar", "", "", _scholar)
	sites.notice("t2_scholar", "学子　长社捷报到了！快去告诉夫子。", "", 2.5, ALERT)
	say("t2_academy", "T2_S04", [
		["t2_xun_yu", "展开荐书与腰牌·微蹙双眉", "卢公亲笔所托，彧不敢怠慢。只是这枚黑底云纹铁牌……十年前党锢大狱时，抓捕我颍川清流名士的神秘黑衣人，腰间便佩着此纹！"],
		["t2_guo_jia", "倚廊柱摇晃酒葫芦", "文若兄，别光盯着铁牌看——人家既然敢把腰牌留在广宗，说明这颍川城里正有他们急着销毁的旧东西。"],
		["t2_steward", "跌撞跑来", "[EMOTE:!][SHAKE:M]不好了荀公子！藏书阁顶楼遭贼了！记着十年前党锢惨案牵涉名录的《建宁秘档》不见了，贼人还没逃出书院！", "SFX_ALARM_GONG"],
		["t2_guo_jia", "折扇轻敲掌心·笑意狡黠", "哈，说曹操曹操到！林少侠，书院四门已落锁——不如你我联手，把这只藏在墨香里的老鼠揪出来？"],
	], complete.bind(ALERT, "当值的只有书童阿木、周生与守门的陈伯。"))


func _scholar() -> void:
	if has(ALERT) and not has(WON):
		flow.bubble("学子　周生自打过了午时就在堂下与我们校书，哪曾上过阁楼？")
	else:
		flow.bubble("学子　长社虽解了围，党锢旧事，父辈至今也不肯在灯下细说。")


func _stone_table() -> void:
	point("t2_chess", "", CHESS, _chess)
	ask("t2_chess", "T2_S04", [
		["protagonist", "拂去棋枰上的竹叶", "这一局，原来还有一着可走。"],
	], [["拈子落下", "t2_chess_move"], ["先不动这盘棋", ""]])
	say("t2_chess_short", "T2_S04", [
		["protagonist", "指尖停在棋枰上方", "还有一着看不透，留待日后再来。"],
	])
	say("t2_chess_move", "T2_S04", [
		["protagonist", "石上落子·凝神再看", "一子落定，方才受困的几处便能彼此照应了。行军布阵，亦有此理。"],
	], _finish_chess)


func _chess() -> void:
	mark(CHESS_SEEN)
	go("t2_chess" if inspect_stat("protagonist", "attrs", "int") >= 22 else "t2_chess_short")


func _finish_chess() -> void:
	if has(CHESS):
		flow.save()
		return
	improve("arts", "formation", 2)
	flow.add_item("taixue_powder", 2)
	complete(CHESS, "悟透竹下残局，阵法 +2，得太学养气散两份。")


func _advisers(id: String) -> void:
	var speaker := "荀彧　" if id == "t2_xun_yu" else "郭嘉　"
	if has(SOLVED):
		if has("FLAG_T2_QINGYI_TRUTH") and not has("FLAG_T2_SHRINE_FOUND"):
			if Evidence.owns(state, "ev_t2_oil") and Evidence.owns(state, "ev_t2_money") and Evidence.owns(state, "ev_t2_ledger"):
				go("t2_conclave")
			else:
				flow.bubble(speaker + "长社草营还有遗物未查清。东营那些油桶是从何处来的？")
		else:
			flow.bubble(speaker + "诸位远行，务请珍重。")
	elif not has(ALERT):
		go("t2_academy")
	elif has(UNMASKED):
		if not has(WON):
			flow.bubble(speaker + "当心，阿木的接应还在阁前！")
		elif not has("CLUE_T2_BOOK"):
			flow.bubble(speaker + "那根松油绳，是不是还拴在井桶上？")
		else:
			flow.bubble(speaker + "秘档虽已追回，书童身上或许还留着什么。")
	elif Evidence.owns(state, "ev_t2_hand") and has("CLUE_T2_WINDOW") and has("CLUE_T2_MUSK") and has("CLUE_T2_CLOTH"):
		go("t2_archive_1")
	else:
		flow.bubble(speaker + _inquiry()[1])


func _trial() -> void:
	prove("t2_archive_1", "T2_S05", 1, ["t2_amu", "哭喊", "小的亲眼看见个黑影从二楼窗户翻墙逃了！"],
		CARDS, {"ev_t2_window": "t2_archive_answer1"}, "t2_arch_hint1", MISTAKE)
	say("t2_arch_hint1", "T2_S05", [["mo_heng", "摇头", "别急着说人。先弄明白，是谁从哪一头开的窗？"]], "t2_archive_1")
	say("t2_archive_answer1", "T2_S05", [
		["t2_guo_jia", "拍扇笑道", "[SHAKE:L][FLASH:GOLD]好眼力！窗外寸泥不沾，窗闩却是屋里拨开的——贼根本没走，还在院里！", "SFX_EVIDENCE_BREAK"],
	], "t2_archive_2")
	var claim := ["t2_amu", "咬死不认", "小的只扫一楼院子，从未上过二楼暗格！"]
	prove("t2_archive_2", "T2_S05", 2, claim, CARDS,
		{"ev_t2_musk": "t2_match_cloth", "ev_t2_cloth": "t2_match_musk"}, "t2_arch_hint2", MISTAKE)
	say("t2_arch_hint2", "T2_S05", [["su_qingyi", "低声", "还须拿出两件东西，证明暗格里和阿木的住处留下的是同一种气味。"]], "t2_archive_2")
	for key: String in ["cloth", "musk"]:
		var second := "ev_t2_" + key
		var shown := "ev_t2_musk" if key == "cloth" else "ev_t2_cloth"
		var prompt := "暗格有香气又怎样？如何能证明小的来过？" if key == "cloth" else "小的包袱上有香气，与楼上何干？"
		prove("t2_match_" + key, "T2_S05", 2, ["t2_amu", "冷笑", prompt], Evidence.after_first(CARDS, shown),
			{second: "t2_archive_answer2"}, "t2_retry_" + key, MISTAKE)
		say("t2_retry_" + key, "T2_S05", [["su_qingyi", "轻声", "仔细比较两处留下的香味。"]], "t2_match_" + key)
	say("t2_archive_answer2", "T2_S05", [
		["su_qingyi", "冷声", "[SHAKE:L][FLASH:GOLD]普通书院只用芸草防虫，唯独你枕下布角沾着专避五毒的南方龙脑麝香，跟二楼暗格分毫不差！", "SFX_EVIDENCE_BREAK"],
	], "t2_archive_3")
	prove("t2_archive_3", "T2_S05", 3, ["t2_amu", "发抖", "那香粉是我娘留给我的！"], CARDS,
		{"ev_t2_hand": "t2_archive_answer3"}, "t2_arch_hint3", MISTAKE)
	say("t2_arch_hint3", "T2_S05", [["t2_guo_jia", "一指阿木", "方才问他话的时候，他藏起了什么？"]], "t2_archive_3")
	say("t2_archive_answer3", "T2_S05", [
		["protagonist", "指向阿木右手虎口与袖中铁哨", "[SHAKE:M][FLASH:GOLD]庄稼汉磨的是手掌老茧，你右手虎口却是常年反握短匕的杀手茧——而且你偷走的《建宁秘档》早就被你用松油绳吊在后墙古井水桶里等着夜里同伙来取了吧！", "SFX_EVIDENCE_BREAK"],
	], _accuse)


func _accuse() -> void:
	if not has(MISTAKE) and not has("FLAG_T2_ARCHIVE_PERFECT"):
		mark("FLAG_T2_ARCHIVE_PERFECT")
		improve("attrs", "int", 3)
		prize(45)
		flow.toast("郭嘉击节称赏。悟性 +3，修为 +45！", true)
	mark(UNMASKED)
	go("t2_amu_fight")


func _fight() -> void:
	point("t2_spy", UNMASKED, WON, "t2_amu_fight", 4.0)
	point("t2_book_well", WON, "CLUE_T2_BOOK", "t2_book")
	point("t2_spy_body", "CLUE_T2_BOOK", SOLVED, "t2_tag")
	say("t2_amu_fight", "T2_S06", [
		["t2_spy", "褪去憨厚·吹响骨哨", "[EMOTE:💢][SHAKE:H]好毒的眼力！难怪阁主说绝不能让顾沉舟的徒弟活过今夏！", "SFX_WHISTLE"],
		["protagonist", "抬剑", "墙上有接应！拦住他们！[FX:slash_arc]"],
	], fight("t2_academy_spy", WON, _after_fight, {"retry": "t2_spy"}), {"encounter": "t2_academy_spy"})
	say("t2_book", "T2_S06", [
		["t2_xun_yu", "展开染尘的秘档", "十年前党锢抄没的数家清流遗孤与羽林军失踪名单全在此册——其中竟有一人名叫‘裴无咎’，昔年与顾沉舟前辈同为羽林郎将，满门惨死后却销声匿迹！"],
	], complete.bind("CLUE_T2_BOOK"))
	say("t2_tag", "T2_S06", [
		["protagonist", "搜出半张油纸字条", "若书院事泄，携副本速赴陈留己吾山林交予分舵接应，顺手截杀白日杀官之猛士典韦以绝后患！"],
		["protagonist", "神情肃然", "裴无咎……师父昔日同袍！眼下事不宜迟，我们先去颍川街市备齐补给，再直奔陈留己吾山林救下猛士典韦、追查密档副本！"],
	], _close_case)


func _close_case() -> void:
	teach("dispel_break_qi", "protagonist")
	complete(SOLVED, "书院四门重开，荀彧、郭嘉相赠《散灵破势剑》。")


func _after_fight() -> void:
	flow.save()
	flow.bubble("郭嘉　后墙那口古井，把水桶提上来瞧瞧。")


func pending_matters(list: PackedStringArray) -> void:
	if has(CHESS_SEEN) and not has(CHESS):
		list.append("书院石桌残局")


## 缺口只按玩家查看的部位与已知的三名当值者提示，庭审的答案和顺序不在这里展示。
func _inquiry() -> Array:
	if has(Search.BASKET) and not has("CLUE_T2_CLOTH"):
		if has(Search.CORD) or has(Search.PILLOW):
			return ["", "杂役房已有一处发现，再查另一处"]
		return ["", "查访晒书竹匾后头的杂役房"]
	if (has(Search.BRASS) or has(Search.PAVING)) and not has("CLUE_T2_WINDOW"):
		return ["t2_window", "藏书阁的木窗还有一处未查"]
	var in_archive := not has("CLUE_T2_WINDOW") or not has("CLUE_T2_MUSK")
	if in_archive and not has("CLUE_T2_CLOTH"):
		return ["", "勘查藏书阁内外与杂役房"]
	if in_archive:
		return ["", "回藏书阁，细看尚未查过的地方"]
	if not has("CLUE_T2_CLOTH"):
		return ["", "去后院，查访杂役房一带"]
	var pending := Search.unasked(flags)
	if not pending.is_empty():
		var names := PackedStringArray()
		for id in pending:
			names.append(Search.WITNESSES[id][2])
		return [pending[0], "还须问过%s" % "、".join(names)]
	return ["t2_guo_jia", "证物齐备，与荀彧、郭嘉当庭举证"]


func guide() -> Array:
	if not has(ALERT):
		return ["t2_xun_yu", "持卢公荐书，往颍川书院拜会荀彧"]
	if not has(UNMASKED):
		var next := _inquiry()
		return [next[0], "%s\n%s" % [Search.progress(flags), next[1]]]
	if not has(WON):
		return ["t2_spy", "藏书阁前截住暗司刺客"]
	if not has("CLUE_T2_BOOK"):
		return ["t2_book_well", "亲手提起书院后墙的古井水桶"]
	if not has(SOLVED):
		return ["t2_spy_body", "检查书童衣襟，追索秘档副本"]
	return []
