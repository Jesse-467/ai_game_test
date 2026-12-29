extends "res://story/acts/section.gd"
## 廷尉狱。目睹北掖门变故并听过文姬请求后才可决断。救援必须实际调包、开三锁、突围与送行。
const DEAD := "FLAG_T7_DONG_DEAD"
const AID := "FLAG_T7_AID_CAI"
const CLOTHES := "CLUE_T7_CLOTHES"
const MASK := "FLAG_T7_DISGUISED"
const CAI := "FLAG_T7_CAI_ESCORT"
const ESCAPE := "FLAG_T7_JAIL_BROKEN"
const DONE := "FLAG_T7_JAIL_DONE"
## 各关只共用原有开门旗标。墨衡会在误触前拦住玩家，不另设暗骰、耗材或失败次数。
const LOCKS := [
	{
		"flag": "FLAG_T7_JAIL_OUTER", "name": "外牢锁",
		"observe": "门扇歪了，靠墙的门角磨出一道白痕，锁舌叫门板压得死死的。",
		"actions": ["抵着门框往下压", "托起门角，替墨衡分担重量"], "correct": 1,
		"hint": "再压就卡死了。托住磨白的那头，往上抬一点。",
		"opened": "外牢开了！往里走，脚步轻些。",
	},
	{
		"flag": "FLAG_T7_JAIL_MIDDLE", "name": "中牢锁",
		"observe": "两枚铜扣，左边的铜丝接着横闩，右边那根一直绕到梁上的小铃。帮我把闩管住。",
		"actions": ["托稳左边的铜扣", "扯动右边的铜丝"], "correct": 0,
		"hint": "别碰右边，铃一响，满牢都听见了。左边的铜扣才连着闩。",
		"opened": "中牢也开了。再往里，还有一盏灯。",
	},
	{
		"flag": "FLAG_T7_JAIL_INNER", "name": "内牢锁",
		"observe": "我试过了，单按一边，另一边就会弹起。你握住那只铜环，听我数到三。",
		"actions": ["等墨衡松开，再按另一环", "同墨衡一起按下两只铜环"], "correct": 1,
		"hint": "两边的簧片相互顶着，得一齐按下去才行。来，再试。",
		"opened": "最后一道铁锁开了！蔡公就在灯下。",
	},
]


func install() -> void:
	point("t7_palace", "FLAG_T7_MASTER_RESCUED", DEAD, _approach_palace, Rect2i(-4, -4, 9, 9))
	point("t7_wenji", [DEAD, "!" + AID], DONE, "t7_plea", 3.5)
	point("t7_jail_wine", [AID, "!" + ESCAPE], "FLAG_T7_JAIL_WINE_SETTLED", guarded_meal("t7_jail_wine", "t7_jailbreak"))
	point("t7_disguise", [AID, "!" + MASK], CLOTHES, "t7_prison_clothes")
	point("t7_substitute", CLOTHES, MASK, "t7_substitute")
	_register_locks()
	point("t7_cai_yong", LOCKS[-1].flag, CAI, "t7_manuscript")
	point("t7_warden", CAI, ESCAPE, "t7_jailbreak", 4.5)
	point("t7_west", [CAI, ESCAPE], DONE, "t7_send")
	sites.notice("t7_jail_wine", "萧七　值夜的刚摆好酒菜。", "", 2.5)
	_plea()
	_cells()


## 北掖门变故后，茶楼与西坊不再接新事。只提醒玩家已亲眼见过的来客。
func _visits() -> PackedStringArray:
	var visits := PackedStringArray()
	if not has("FLAG_T7_JIAXU_HEARD") and flow.seen("changan", "t7_jiaxu_tea"):
		visits.append("茶楼的客人")
	if not has("FLAG_T7_ESCORT_GUEST") and flow.seen("changan", "t7_guest"):
		visits.append("西坊的女子")
	return visits


func _approach_palace() -> void:
	go("t7_revolution" if _visits().is_empty() else "t7_before_revolution")


func _visit_note() -> Dictionary:
	return {"visits": "和".join(_visits())}


func _step_back() -> void:
	sites.hold("t7_palace")
	flow.save()


func _plea() -> void:
	ask("t7_before_revolution", "T7_S03", [
		["protagonist", "望见北掖门前的人潮", "宫门前人越聚越多。若再迟些，只怕见不到{visits}了。"],
	], [["继续往北掖门探听消息", "t7_revolution"], ["先退回坊间", _step_back]], {}, _visit_note)
	say("t7_revolution", "T7_S03", [
		["t7_announcer", "四月廿三·北掖门外", "[SHAKE:H]吕布奉诏诛董！董卓伏诛了！", "gong"],
		["protagonist", "望着满街欢庆的人", "连环计竟成了。先回客栈，师姐还在等我们。"],
	], complete.bind(DEAD))
	ask("t7_plea", "T7_S03", [
		["t7_wenji", "次日清晨·抱琴跪在客栈前", "林大哥！我爹在王司徒席上听闻董卓死讯，轻轻叹了一声，竟被说成怀念逆贼，押进了廷尉大牢！"],
		["t7_wenji", "满面泪痕", "明日黎明就要问斩了……求你们救救我爹！"],
		["su_qingyi", "扶起少女", "这张焦尾琴……昔年鸿都门，蔡公还把琴谱交给了我们。"],
	], [["今夜相救", "t7_agree"], ["不插手廷尉狱案", "t7_decline"]])
	ask("t7_decline", "T7_S03", [
		["shi_a_perm", "望向天色", "若等到破晓，再要救人也迟了。"],
	], [["改意相救", "t7_agree"], ["不冒劫狱之险，留下守城", _decline]])
	say("t7_agree", "T7_S03", [
		["protagonist", "{memory}", "蔡公毕生心血全在修纂《汉史》与汉儒典籍，绝非董卓党羽！王司徒容不下一声叹息，今夜我们便去廷尉大牢把蔡公请出来！"],
	], complete.bind(AID), {}, _memory)


func _memory() -> Dictionary:
	var act := "扶起蔡文姬"
	if Evidence.owns(state, "ev_t4_music") and has("CLUE_T5_LU"):
		act += "·想起赠谱与力保卢公之恩"
	return {"memory": act}


func _decline() -> void:
	mark("FLAG_T7_CAI_DECLINED")
	complete(DONE, "南城传来急促的警钟。")


func _cells() -> void:
	ask("t7_prison_clothes", "T7_S04", [
		["xiao_qi", "提起一身旧狱衣", "外牢东边有个已病故的死囚。带上这身衣裳，随我去一趟。"],
	], [["收起旧狱衣", complete.bind(CLOTHES, "去外牢东边的铺位接应萧七。")], ["再看一看", ""]])
	ask("t7_substitute", "T7_S04", [
		["xiao_qi", "在铺位旁压低声音", "把旧衣给我。李代桃僵，让王允的追兵以为蔡公已在牢中遇火身亡。"],
	], [["递过狱衣，掩护萧七易容调包", complete.bind(MASK, "萧七已布下疑阵。墨衡在外牢等你。")], ["暂且避开", ""]])
	say("t7_manuscript", "T7_S04", [
		["t7_cai_yong", "油灯下抢写《汉书》残稿", "天要亮了？再容老夫写完这一行。"],
		["protagonist", "扶起蔡邕", "蔡公，带上书稿走吧。文姬还在等您。"],
	], _leave_cell)
	say("t7_jailbreak", "T7_S04", [
		["t7_warden", "铁甲营合围拦截", "[SHAKE:M]有人劫狱！封住东门！"],
		["shi_a_perm", "长剑出鞘", "[FX:slash_arc]{order}"],
	], fight("t7_tingwei_jailbreak", ESCAPE, _escaped, {
		"retry": "t7_warden", "fallback": sites.cell_for("t7_warden") + Vector2i(5, -1),
		"hint": "史阿　校尉堵住了狱门。退到墙边，重整阵势。",
		"waiting": "史阿　校尉已经起疑，想从牢门出去还得突围。",
	}), {"encounter": "t7_tingwei_jailbreak"}, _order)
	ask("t7_send", "T7_S04", [
		["t7_wenji", "紧紧扶住父亲", "阿父，西门到了。"],
		["t7_cai_yong", "护住残稿·长揖", "一声长叹险些断送父女性命。老夫与小女何以为报？"],
	], [["送往陈留隐居", _farewell.bind(false)], ["送往江南避乱", _farewell.bind(true)]])


func _leave_cell() -> void:
	var destination := "校尉已退，护送蔡邕父女往西门乘车。" if has(ESCAPE) else "扶蔡公出牢，到门外与文姬会合。"
	complete(CAI, destination)


func _register_locks() -> void:
	var prerequisite := MASK
	for i in LOCKS.size():
		var lock: Dictionary = LOCKS[i]
		var id := "t7_lock_%d" % (i + 1)
		var help := id + "_hint"
		point(id, prerequisite, lock.flag, id)
		var open_lock := _unlock.bind(i)
		var choices := []
		for j in lock.actions.size():
			if j == lock.correct:
				choices.append([lock.actions[j], open_lock])
			else:
				choices.append([lock.actions[j], help])
		choices.append(["先松手，听听外头的动静", ""])
		ask(id, "T7_S04", [["mo_heng", lock.name, lock.observe]], choices)
		ask(help, "T7_S04", [["mo_heng", "按住你的手，低声提醒", lock.hint]], [
			[lock.actions[lock.correct], open_lock], ["先退开片刻", ""]
		])
		prerequisite = lock.flag


func _unlock(index: int) -> void:
	var lock: Dictionary = LOCKS[index]
	if not sites.visible("t7_lock_%d" % (index + 1)):
		flow.save()
		return
	flow.sound("gate_chain")
	discover(lock.flag, "墨衡　" + lock.opened)


func _order() -> Dictionary:
	return {"order": "护住蔡公，往西门走！" if has(CAI) else "铁甲营发现我们了！杀开一条进牢的路！"}


func _escaped() -> void:
	flow.save()
	flow.bubble("萧七　西门外有车，送蔡公父女离京。" if has(CAI) else "萧七　追兵已退，先想办法把蔡公救出来。")


func _farewell(south: bool) -> void:
	if has(DONE) or not has(CAI) or not has(ESCAPE):
		flow.save()
		return
	flags.FLAG_T7_CAI_TO_JIANGNAN = south
	mark("FLAG_CAIYONG_SAVED")
	prize(220)
	complete(DONE, "蔡邕父女携琴与书稿前往%s。修为 +220。" % ("江南" if south else "陈留"))


func spotted() -> bool:
	if place != "changan" or not has(AID) or has(MASK) or has(ESCAPE) or has("FLAG_T7_JAIL_POISONED"):
		return false
	if sites.patrol_held():
		return false
	flow.sound("SFX_ALERT")
	flow.relocate(sites.cell_for("t7_warden") + Vector2i.LEFT)
	sites.hold_patrol()
	flow.save()
	flow.bubble("萧七　狱衣还在。等狱卒走远，到外牢东侧找我。" if has(CLOTHES) else "萧七　狱卒换岗。先退到门外，等他们走过去。")
	return true


func barred(cell: Vector2i) -> String:
	if place != "changan" or not grounds.prison.has_point(cell):
		return ""
	if not has(AID):
		return "廷尉狱戒备森严，守卫挡住了去路。"
	for i in LOCKS.size():
		var door: Rect2i = grounds.jail_gates[i]
		if door.has_point(cell) and not has(LOCKS[i].flag):
			return "铁门还没开，先找萧七接应。" if not has(MASK) else "墨衡　来，帮我搭把手。"
	return ""


func guide() -> Array:
	if not has(DEAD):
		return ["t7_palace", "回长安北掖门，查明宫中动静"]
	if has(DONE):
		return []
	if not has(AID):
		return ["t7_wenji", "返回朱雀坊客栈"]
	if not has(MASK):
		if has(CLOTHES):
			return ["t7_substitute", "带旧狱衣到外牢东侧，与萧七会合"]
		if has(ESCAPE):
			return ["", "校尉已退，仍须去外牢接应萧七"]
		return ["", "夜探廷尉大牢，与萧七设法掩护蔡公出狱"]
	for i in LOCKS.size():
		if not has(LOCKS[i].flag):
			return ["t7_lock_%d" % (i + 1), "协助墨衡开%s · 已开 %d/%d" % [LOCKS[i].name, i, LOCKS.size()]]
	if not has(CAI):
		return ["t7_cai_yong", "到灯下扶出蔡邕"]
	if not has(ESCAPE):
		return ["t7_warden", "护送蔡公从牢门突围，与文姬会合"]
	return ["t7_west", "赶往西门，护送蔡公父女出城"]
