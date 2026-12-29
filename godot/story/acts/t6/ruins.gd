extends "res://story/acts/section.gd"
## 焦城中先救人，再辨认井畔三证。举证与长夜擦枪分别保存，离队处理同时回收装备和阵位。
const Aid = preload("res://story/acts/t6/aid.gd")
const SHELTER := "FLAG_T6_MEDICAL_HUT"
const SUPPLIED := "FLAG_T6_CLEARED_RUBBLE"
const BOOKS := "CLUE_T6_BOOKS"
const WON := "FLAG_T6_FIRE_SAVED"
const SEAL := "FLAG_T6_IMPERIAL_SEAL"
const WARNED := "FLAG_SUNJIAN_WARNED"
const DECIDED := "FLAG_T6_DECIDED"
const NEXT := "FLAG_T6_RUINS_DONE"
const TRACES := ["ev_t6_map", "ev_t6_arrow", "ev_t3_fragment", "ev_t6_yuan"]
const REQUIRED := ["ev_t6_yuan", "ev_t6_map", "ev_t6_arrow"]
const DEFERRED := "t6_temple_question"
const ERROR := "FLAG_T6_WARN_MISS"


func install() -> void:
	_rescue()
	_passage()
	_temple()
	_proof()
	_night()


func _rescue() -> void:
	point("t6_infirmary", "FLAG_T6_YANGREN_DONE", SHELTER, "t6_rubble")
	point("t6_water", SHELTER, "CLUE_T6_WATER", discover.bind("CLUE_T6_WATER", "吴普　这口井还能出水！再搬开那道压在棚前的梁。"))
	point("t6_clutter", "CLUE_T6_WATER", SUPPLIED, _move_beam)
	point("t6_books", SHELTER, BOOKS, "t6_books")
	point("t6_arsonists", [BOOKS, SUPPLIED, Aid.CHILD_SAFE, Aid.ELDER_SAFE], WON, "t6_fire", 4.0)
	ask("t6_rubble", "T6_S03", [
		["mo_heng", "捂住口鼻·看向西行人潮", "董卓挟天子西迁，连城中百姓也尽数驱往长安。洛阳烧了二百里！", "SFX_FIRE_CRACKLE"],
		["su_qingyi", "托起烧伤的幼童", "石经前还有一片空地。师弟，扶稳棚架！"],
	], [["与苏清漪立起青囊医棚", complete.bind(SHELTER, "到残井汲水、清开木梁，东观还有古籍困在火里。")]])
	ask("t6_books", "T6_S03", [
		["mo_heng", "撞开东观石室", "里头还有数十卷《汉律》《兵经》孤本！{helper}，帮把手！"],
	], [["裹好古籍，抢出东观石室", complete.bind(BOOKS, "数十卷孤本得以保全。")]], {}, _helper)
	say("t6_fire", "T6_S03", [
		["t6_arsonists", "纵马逼近医棚", "[EMOTE:💢]董相国有令，城中不许留人！连棚子一同烧了！"],
		["su_qingyi", "拔针护在妇孺身前", "[SHAKE:M]这里都是伤病百姓！"],
		["protagonist", "剑锋划破浓烟", "[FX:slash_arc][SHAKE:H]这把火，到此为止！"],
	], fight("t6_luoyang_fire", WON, "t6_refugees", {"retry": "t6_arsonists"}),
		{"encounter": "t6_luoyang_fire"})
	say("t6_refugees", "T6_S03", [
		["t6_survivor", "扶着老人走出烟尘", "多谢青囊剑侠救命！"],
		["zhao_yun", "望向太庙方向", "孙将军已先一步进了太庙，咱们过去看看。"],
	])


func _helper() -> Dictionary:
	return {"helper": "元直" if has("FLAG_XUSHU_FREE") else "林昭"}


func _move_beam() -> void:
	flow.sound("SFX_HEAVY_STOMP")
	discover(SUPPLIED, "吴普　梁已移开，水桶传过来！先送伤重的进棚。")


func _passage() -> void:
	point("t6_hidden_chain", WON, "CLUE_T6_CHAIN", "t6_chain")
	point("t6_hidden_path", "CLUE_T6_CHAIN", "CLUE_T6_PASSAGE", "t6_passage")
	say("t6_chain", "T6_S03", [
		["su_qingyi", "拂去石面灰烬", "师弟，你看。两行脚印间，还有一道细细的拖痕。"],
		["protagonist", "俯身细看", "像是脚镣拖过青石。往北宫那头去了。"],
	], complete.bind("CLUE_T6_CHAIN"))
	say("t6_passage", "T6_S03", [
		["mo_heng", "用指节叩了叩石板", "底下是空的。石板翻过来，拖痕的两头恰好对上。"],
		["xiao_qi", "辨认板底暗记", "是裴无咎转移囚徒的密道。顾沉舟当日离开洛阳，走的就是这条路。"],
	], complete.bind("CLUE_T6_PASSAGE", "记下北宫密道的暗记。"))


func _temple() -> void:
	point("t6_seal", WON, DECIDED, _sun)
	sites.verbs("t6_seal", {SEAL: "商议"})
	point("t6_yuan", WON, "CLUE_T6_YUAN", discover.bind("CLUE_T6_YUAN", "林昭　袁术克扣军粮还不够，竟与荆州牧刘表私通书信。"))
	point("t6_map", WON, "CLUE_T6_MAP", discover.bind("CLUE_T6_MAP", "墨衡　这是岘山地形图。暗司要把它交给刘表部将黄祖，图上标满了乱箭和滚石！"))
	point("t6_arrow", WON, "CLUE_T6_ARROW", discover.bind("CLUE_T6_ARROW", "苏清漪　箭簇乌黑，是暗司淬毒的铁箭。"))
	say("t6_jade_seal", "T6_S04", [
		["sun_jian_t3", "从太庙井旁起身", "方才军士打捞上来一物，竟是传国玉玺。帝都已经化灰，某打算即刻率军南归长沙。"],
		["protagonist", "看向四周散落的暗司遗物", "孙将军稍候。这里为何会有暗司的人？"],
	], _first_visit)
	ask("t6_south", "T6_S04", [
		["sun_jian_t3", "整顿赤帻", "林兄弟，南归的军马已经整好。你还有话要说？"],
	], [["{offer}", _show], ["再去太庙四周查探", ""], ["不再多言，送别孙坚", "t6_no_warning"]], {}, _intent)
	ask("t6_no_warning", "T6_S04", [
		["su_qingyi", "目送军士牵马", "他一旦离开太庙，咱们就再追不上了。"],
	], [["仍旧送行", _abstain], ["请他稍候", ""]])


func _sun() -> void:
	go("t6_south" if has(SEAL) else "t6_jade_seal")


func _first_visit() -> void:
	mark(SEAL)
	go("t6_south")


func _found() -> int:
	var count := 0
	for id in REQUIRED:
		count += int(Evidence.owns(state, id))
	return count


func _intent() -> Dictionary:
	var found := _found()
	if found < REQUIRED.size():
		return {"offer": "清点太庙遗物（%d/%d）" % [found, REQUIRED.size()]}
	if number(DEFERRED) > 1:
		return {"offer": "接续方才的话，向孙将军陈证"}
	return {"offer": "当面陈证，请孙将军暂缓南归"}


func _show() -> void:
	var missing := REQUIRED.size() - _found()
	if missing > 0:
		flow.save()
		flow.toast("还少 %d 件物证。离开井台，到四周的残垣下查查。" % missing)
		return
	var turn := clampi(number(DEFERRED), 1, REQUIRED.size())
	go("t6_trial_%d" % turn)


func _abstain() -> void:
	state.get("storyData", {}).erase(DEFERRED)
	mark("FLAG_T6_SILENT")
	complete(DECIDED, "孙坚已经率军南归。西郊营地来了急信。")


## 只有答错后主动收卷才留下当前问次。正确答案、台词和奖励仍归原来的逐问台本。
func _hint(turn: int, line: Array) -> void:
	ask("t6_hint_%d" % turn, "T6_S04", [line], [
		["重看凭据，再答此问", "t6_trial_%d" % turn],
		["收起证物，请将军稍候", _defer.bind(turn)],
	])


func _defer(turn: int) -> void:
	remember(DEFERRED, turn)
	flow.save()
	flow.bubble("林昭　待我理清头绪，再回井边作答。")


func _proof() -> void:
	prove("t6_trial_1", "T6_S04", 1, ["sun_jian_t3", "蹙眉", "袁术与某不和，可他远在后方，如何插手荆州的事？"],
		TRACES, {REQUIRED[0]:"t6_reply_1"}, "t6_hint_1", ERROR)
	_hint(1, ["su_qingyi", "低声", "先证明两人暗中有过往来。"])
	say("t6_reply_1", "T6_S04", [
		["protagonist", "展开荆州密信", "[FLASH:GOLD]袁术先扣军粮，又向刘表通气，要在将军南归途中动手！", "SFX_EVIDENCE_BREAK"],
	], "t6_trial_2")
	prove("t6_trial_2", "T6_S04", 2, ["sun_jian_t3", "按住古锭刀", "南归道路不只一条。对方要从何处下手？"],
		TRACES, {REQUIRED[1]:"t6_reply_2"}, "t6_hint_2", ERROR)
	_hint(2, ["mo_heng", "垂眼思索", "哪里有险隘，哪里藏得下伏兵？"])
	say("t6_reply_2", "T6_S04", [
		["protagonist", "摊开暗司交给黄祖的图", "[FLASH:GOLD]就在岘山。这里山道狭窄，暗箭、滚石齐下，骑兵进退两难！", "SFX_EVIDENCE_BREAK"],
	], "t6_trial_3")
	prove("t6_trial_3", "T6_S04", 3, ["sun_jian_t3", "目光一凛", "两军交锋，无非刀枪箭矢。何以认定还有暗司插手？"],
		TRACES, {REQUIRED[2]:"t6_reply_3"}, "t6_hint_3", ERROR)
	_hint(3, ["wu_pu", "抬眼", "让孙将军亲眼见见他们用的兵刃。"])
	ask("t6_reply_3", "T6_S04", [
		["su_qingyi", "亮出铁箭", "[FLASH:GOLD][SHAKE:L]箭簇上不止有毒，箭杆上还留着暗司云纹。", "SFX_EVIDENCE_BREAK"],
		["sun_jian_t3", "攥住岘山伏击图·重重一揖", "好险！若非{friends}火眼金睛拆穿暗司借刀杀人之计，某这颗头颅怕真要糊涂丢在荆州山沟里！此等救命大恩，孙文台铭记肺腑！"],
		["wu_pu", "与苏清漪取出避毒丹和软甲", "这是师父的金疮避毒丹，还有护心软甲。将军切莫单骑轻进。"],
	], [["将华佗的避毒丹与护心软甲交给孙坚", _warned]], {}, _witness)


func _witness() -> Dictionary:
	return {"friends": "林兄弟与徐元直先生" if has("FLAG_XUSHU_FREE") else "林兄弟与诸位侠士"}


func _warned() -> void:
	state.get("storyData", {}).erase(DEFERRED)
	if not has(WARNED):
		mark(WARNED)
		prize(220)
	complete(DECIDED, "孙坚收下预警，回赠古锭刀意残卷。修为 +220。")


func _night() -> void:
	gathering("t6_night", "t6_oath_wine", DECIDED, NEXT, "t6_firelight")
	say("t6_firelight", "T6_S05", [
		["protagonist", "夜深·提酒在残月下坐下", "联军一夜散尽，公孙将军这时派人送来急信……子龙，常山出了什么事？"],
		["zhao_yun", "擦拭龙胆枪·温和一笑", "林兄，从中平元年春清溪断桥相识，转眼已经六年了。当年我问你这天下还能靠谁来救，你说{memory}"],
		["zhao_yun", "凝视火堆", "可这六年看尽朝堂倾轧、酸枣诸侯自私，子龙愈发觉得，唯有觅得真正心怀苍生的明主、平定天下干戈，百姓才不必年年逃难。"],
		["zhao_yun", "手抚枪缨·目光坦荡", "公孙将军急召乡里义从归幽州，常山众弟兄都在等我回去主持大局……只是，顾师父尚被裴无咎囚于长安郿坞，子龙又怎忍心在最后一战前独自离去？"],
	], _answer, {}, _recall)
	ask("t6_choice", "T6_S05", [["protagonist", "举起酒碗", "子龙……"]],
		[["请子龙同赴长安，救师平怨", "t6_oath"], ["送子龙北归，成全他的天下宏愿", "t6_parting"]])
	ask("t6_parting", "T6_S05", [
		["protagonist", "望着北方，酒碗停在半空", "今夜一别，长安一战就要少了子龙的银枪……"],
	], [["举碗送行，与子龙就此作别", "t6_farewell"], ["放下酒碗，请子龙同赴长安", "t6_oath"]], {"part": "T6_CHOICE"})
	say("t6_oath", "T6_S05", [
		["protagonist", "举碗相邀", "长安一战近在眼前，子龙随我救出师父、平此多年宿怨，再赴天下疆场！"],
		["zhao_yun", "霍然起身·银枪一顿", "[SHAKE:M]先了长安生死旧怨，再赴九州万里疆场！我这就飞鸽传书托乡中副将暂代防务——长安郿坞，赵子龙必陪林兄杀个七进七出！", "SFX_HEAVY_STOMP"],
	], _stay)
	say("t6_farewell", "T6_S05", [
		["protagonist", "碰酒豪笑", "大丈夫志在四方，常山弟兄与幽州百姓需要赵将军！长安旧怨我们能扛，子龙放心去寻你的明主——{liubei}"],
		["zhao_yun", "眼眶微热·长揖拜别", "这册《七探蛇盘枪》是子龙平生所悟，留给林兄和诸位。天下虽广，来日定能重逢！"],
	], _go_north, {}, _liubei)


func _recall() -> Dictionary:
	if has("FLAG_T1_ZHAO_LEADER"):
		return {"memory": "‘不如随我们去广宗看看真正的王师气象’……"}
	if has("FLAG_T1_ZHAO_TRUTH"):
		return {"memory": "‘揪出幕后黑手，才算真正治本’……"}
	return {"memory": "‘能救一个村子便救一个，护住眼前百姓’……"}


func _liubei() -> Dictionary:
	if has("FLAG_T1_LIUBEI_MEETING"):
		return {"liubei": "当年涿郡客栈外那位织席贩履的刘玄德，或许正是你心里的答案！"}
	return {"liubei": "听说涿郡有位织席贩履出身的刘玄德，起兵救护乡里。子龙不妨去见一见他！"}


func _answer() -> void:
	var affection := int(flow.member("zhao_yun").get("affinity", 0))
	remember("zhao_oath_affinity", affection)
	go("t6_choice" if affection >= 75 else "t6_farewell")


func _stay() -> void:
	mark("FLAG_ZHAOYUN_OATH")
	teach("qitan_dragon_spear", "zhao_yun")
	complete(NEXT, "常山之誓，赵云领悟七探蛇盘神枪。")


func _go_north() -> void:
	flags.FLAG_ZHAOYUN_OATH = false
	mark("FLAG_T6_ZHAOYUN_LEFT")
	teach("qitan_dragon_spear")
	var held: int = state.inventory.size()
	Rewards.depart(state, "zhao_yun")
	var returned := "随身装备已收回行囊。" if state.inventory.size() > held else ""
	complete(NEXT, "赵云留下《七探蛇盘枪》，众人习得七探蛇盘神枪。" + returned)


func pending_matters(list: PackedStringArray) -> void:
	if has("CLUE_T6_CHAIN") and not has("CLUE_T6_PASSAGE"):
		list.append("洛阳北宫的拖痕")


func guide() -> Array:
	if not has(SHELTER):
		return ["t6_infirmary", "赶赴洛阳太学废墟，帮助流民"]
	if not has("CLUE_T6_WATER"):
		return ["t6_water", "往太学西边残井汲水"]
	if not has(SUPPLIED):
		return ["t6_clutter", "搬开医棚边的木梁"]
	if not has(BOOKS):
		return ["t6_books", "冲进东观石室，抢救孤本"]
	if not has(WON):
		return ["t6_arsonists", "拦截纵火的凉州军"]
	if not has(SEAL):
		return ["t6_seal", "去洛阳太庙与孙坚会合"]
	if not has(DECIDED):
		var found := _found()
		if found < REQUIRED.size():
			return ["t6_seal", "太庙遗物 %d/%d · 可继续查探或为孙坚送行" % [found, REQUIRED.size()]]
		if number(DEFERRED) > 0:
			return ["t6_seal", "回井边续答孙坚第 %d 问，或为他送行" % number(DEFERRED)]
		return ["t6_seal", "太庙井旁 · 回到孙坚身边，当面陈证或送别"]
	if not has(NEXT):
		return ["t6_night", "西郊营火边，问问赵云的心事"]
	return []
