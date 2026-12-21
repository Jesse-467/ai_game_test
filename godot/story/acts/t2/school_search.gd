extends "res://story/acts/section.gd"
## 藏书阁现场。局部勘查只记所见，证物必须凑齐实际的组成部分再收入证物袋。
const ALERT := "FLAG_T2_ACADEMY_ALERT"
const UNMASKED := "FLAG_T2_ACCUSED"
const WITNESSES := ["CLUE_T2_AMU", "CLUE_T2_ZHOU", "CLUE_T2_CHEN"]
const QUESTION := ["t2_examine_amu", "t2_examine_zhou", "t2_examine_chen"]
const PAVING := "CLUE_T2_NO_PRINT"
const BRASS := "CLUE_T2_BRASS"
const BASKET := "CLUE_T2_BASKET"
const PILLOW := "CLUE_T2_PILLOW"
const CORD := "CLUE_T2_CORD"


func install() -> void:
	_window()
	_room()
	_witnesses()


func _window() -> void:
	point("t2_window", ALERT, "CLUE_T2_WINDOW", "t2_window_check")
	sites.verbs("t2_window", {PAVING: "复查", BRASS: "复查"})
	point("t2_recess", ALERT, "CLUE_T2_MUSK", "t2_scent")
	ask("t2_window_check", "T2_S05", [
		["protagonist", "站在敞开的木窗前", "{seen}"],
	], [
		["探身看窗下的青石板", _inspect.bind(PAVING)],
		["请墨衡细查窗闩铜扣", _inspect.bind(BRASS)],
		["先去别处看看", ""],
	], {}, _seen)
	say("t2_catch", "T2_S05", [
		["mo_heng", "掀起窗闩铜扣", "窗外青石板干干净净，连个泥脚印都没有。倒是这铜扣上有新划痕，还是从屋里悄悄拨开的！"],
	], complete.bind("CLUE_T2_WINDOW", "记下内拨窗闩痕。"))
	say("t2_scent", "T2_S05", [
		["su_qingyi", "俯身嗅辨暗格", "书院只用寻常芸草防虫，这缝隙里却有极细的南方龙脑麝香末。常年佩带避毒香囊的杀手，身上才有这种气味。{match_cloth}"],
	], complete.bind("CLUE_T2_MUSK", "收起暗格麝香末。"), {}, _compare_cloth)


func _seen() -> Dictionary:
	if has(PAVING):
		return {"seen": "青石上没有泥印。再看看这扇窗。"}
	if has(BRASS):
		return {"seen": "铜扣上有道新痕，若有人从这儿翻出去……"}
	return {"seen": "这扇窗大开着。有人从这里出去过么？"}


func _inspect(key: String) -> void:
	mark(key)
	if has(PAVING) and has(BRASS):
		go("t2_catch")
		return
	flow.save()
	if key == PAVING:
		flow.bubble("林昭　窗下的青石板上，竟连半个泥印也没有。")
	else:
		flow.bubble("墨衡　铜扣上的划痕还新，瞧这方向，是从屋里拨开的。")


func _room() -> void:
	point("t2_basket", [ALERT, "!CLUE_T2_CLOTH"], BASKET, _basket)
	point("t2_pillow", [BASKET, "!CLUE_T2_CLOTH"], PILLOW, _collect.bind(PILLOW))
	point("t2_cord", [BASKET, "!CLUE_T2_CLOTH"], CORD, _collect.bind(CORD))
	say("t2_bedding", "T2_S05", [
		["protagonist", "把布角和半截细绳放在一处", "阿木枕头底下藏着块磨破的青布包袱角。屋角还有半截浸过松油的细绳！"],
		["su_qingyi", "捻起布角", "{scent}"],
	], complete.bind("CLUE_T2_CLOTH", "收好布角和松油绳。"), {}, _scent)


func _basket() -> void:
	discover(BASKET, "林昭　晒书的竹匾就在这里。后头那间是书童的住处，进去看看。")


func _collect(key: String) -> void:
	mark(key)
	if has(PILLOW) and has(CORD):
		go("t2_bedding")
		return
	flow.save()
	if key == PILLOW:
		flow.bubble("林昭　阿木的枕下压着一小块青布，是磨破的包袱角。")
	else:
		flow.bubble("林昭　墙角留了半截细绳，浸过松油。")


func _compare_cloth() -> Dictionary:
	var found := has(PILLOW) or has("CLUE_T2_CLOTH")
	return {"match_cloth": "和方才那块青布上的香气一样。" if found else ""}


func _scent() -> Dictionary:
	return {"scent": "这香味与暗格里的龙脑麝香分毫不差。" if has("CLUE_T2_MUSK") else "这布角上沾着一股不寻常的香味。先收着。"}


func _witnesses() -> void:
	for i in WITNESSES.size():
		var id: String = ["t2_amu", "t2_zhou_sheng", "t2_chen_bo"][i]
		point(id, ALERT, UNMASKED, QUESTION[i])
		sites.verbs(id, {WITNESSES[i]: "复问"})
	ask("t2_examine_amu", "T2_S05", [
		["t2_amu", "目光躲闪·紧攥扫帚", "小的只扫一楼院子……"],
	], [["留意阿木攥扫帚的右手", "t2_watch_hand"], ["暂不追问", ""]])
	say("t2_watch_hand", "T2_S05", [
		["protagonist", "留意虎口与袖口", "右手虎口生着硬茧。袖里那一截玄铁，倒像是只哨子。"],
	], _note.bind(0))
	say("t2_examine_zhou", "T2_S05", [
		["t2_zhou_sheng", "放下手中的书卷", "午后我一直与同窗在堂下校书，几位同窗都能作证。"],
	], _note.bind(1))
	ask("t2_examine_chen", "T2_S05", [
		["t2_chen_bo", "守在门旁", "老汉一直守着院门，午后不曾放生人进去。"],
	], [["翻看今日值守名录", "t2_duty_book"], ["待会儿再来", ""]])
	say("t2_duty_book", "T2_S05", [
		["protagonist", "逐一核对名录", "陈伯守门，书童阿木洒扫，还有个前来借书的寒士周生。"],
	], _note.bind(2))


func _note(index: int) -> void:
	mark(WITNESSES[index])
	if not has("CLUE_T2_HAND") and has(WITNESSES[0]) and has(WITNESSES[1]) and has(WITNESSES[2]):
		complete("CLUE_T2_HAND", "核清三人证词，记下书童的手茧与铁哨。")
	else:
		flow.save()
