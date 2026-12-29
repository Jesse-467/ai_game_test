extends "res://story/acts/section.gd"
## 陈留。张辽只结算一次，吕布战落败可折返桥西继续准备，不重打已胜的先锋。
const MAP := "chenliu_bridge"
const READY := "FLAG_T5_BRIDGE_READY"
const CROSSING := "FLAG_T5_CAO_CROSSING"
const CROSSED := "FLAG_T5_CAO_CROSSED"
const VANGUARD := "FLAG_T5_ZHANGLIAO_DOWN"
const HELD := "FLAG_T5_LUBU_HELD"
const BROKEN := "FLAG_T5_BRIDGE_BROKEN"
const HEROIC := "FLAG_T5_HEROIC"
const DONE := "FLAG_T5_COMPLETED"


func install() -> void:
	point("t5_campfire", "FLAG_T5_ESCORT_CAO", READY, "t5_snow", 4.5)
	point("t5_stakes", [READY, "!" + HELD], "FLAG_T5_BRIDGE_STAKES", "t5_stakes")
	point("t5_stream", [READY, "!" + HELD], "FLAG_T5_STREAM_SETTLED", guarded_meal("t5_stream", _pursued))
	point("t5_cellar", [READY, "!" + HELD], "FLAG_T5_CELLAR_OPEN", "t5_boards")
	point("t5_pill", ["FLAG_T5_CELLAR_OPEN", "!" + HELD], "FLAG_T5_BRIDGE_ELIXIR", "t5_pill")
	point("t5_zhangliao", READY, VANGUARD, _pursued, 4.5)
	point("t5_lubu", VANGUARD, HELD, "t5_hold_again", 4.5)
	point("t5_fuse", HELD, BROKEN, "t5_rope")
	gathering("t5_feast", "t5_banquet_wine", BROKEN, DONE, "t5_feast", false, flow.season_prompt)
	sites.verbs("t5_feast", {DONE: "启程"})
	sites.notice("t5_stakes", "墨衡　雪里露出半截旧木桩，还挺结实。", "", 2.5)
	sites.notice("t5_stream", "赵云　这一带的蹄印，全朝着水边。", "", 3.0)
	sites.notice("t5_cellar", "林昭　脚下这块木板，踩上去声音不对。", "SFX_TWIG_SNAP", 2.0)
	_prepare()
	_chase()
	_torch()
	_next()


func _prepare() -> void:
	say("t5_snow", "T5_S04", [
		["{planner}", "回望山间漫天火把", "吕布赤兔马快如闪电，不出半个时辰必追至桥头！硬扛天下第一猛将无异以卵击石——大家快趁大雪遮眼，在桥西官道布下死局拖住他！", "distant_hoof"],
	], complete.bind(READY), {}, _strategist)
	ask("t5_stakes", "T5_S04", [
		["mo_heng", "拨开窄道积雪", "这条路窄，正好拦住他们的马。"],
	], [["同墨衡立拒马桩、布铁蒺藜", _stakes], ["先去别处看看", ""]])
	ask("t5_boards", "T5_S04", [
		["protagonist", "拂去积雪·叩响木板", "底下是空的。"],
	], [["砸开木板，查探地窖", _cellar], ["暂且离开", ""]])
	ask("t5_pill", "T5_S04", [
		["su_qingyi", "揭开药罐封泥", "军需官留下的虎骨续命丹。"],
	], [["与众人分服", _medicine], ["先放回原处", ""]])


func _strategist() -> Dictionary:
	return {"planner": "xu_shu" if has("FLAG_XUSHU_FREE") else "shi_a_perm"}


func _stakes() -> void:
	flow.sound("SFX_HEAVY_STOMP")
	discover("FLAG_T5_BRIDGE_STAKES", "墨衡　拒马桩立稳了，铁蒺藜也铺好了。追来的骑兵快不起来！")


func _pursued() -> void:
	# 溪边失手也先送孟德过桥。布阵撤回或败退时保留已经送过桥的结果。
	if has(VANGUARD):
		go("t5_lubu")
	elif has(CROSSED):
		go("t5_zhangliao")
	else:
		mark(CROSSING)
		go("t5_cao_cross")


func _crossed_safely() -> void:
	flags.erase(CROSSING)
	mark(CROSSED)
	go("t5_zhangliao")


func _cellar() -> void:
	flow.sound("SFX_WOOD_BREAK")
	discover("FLAG_T5_CELLAR_OPEN", "林昭　西边露出地窖入口了，进去看看！")


func _medicine() -> void:
	discover("FLAG_T5_BRIDGE_ELIXIR", "苏清漪　大家都服下虎骨续命丹了。这药能在守桥时护住心脉。")


func _chase() -> void:
	say("t5_cao_cross", "T5_S05", [
		["t5_greeting", "{farewell}", "大恩不言谢！曹某在陈留备好烈酒等诸位凯旋！"],
	], _crossed_safely, {"prelude_ms": 680}, _farewell)
	say("t5_zhangliao", "T5_S05", [
		["t5_general", "撕开雪幕·钩镰长戟横挥", "[SHAKE:M][FX:spear_thrust@adversary]奉温侯军令！交出刺客曹操，饶尔等不死！"],
	], fight("t5_zhangliao_duel", VANGUARD, "t5_lubu", {
		"retry": "t5_zhangliao", "waiting": "赵云　孟德兄已先行。等大伙儿备妥了，到桥头截住张辽。",
	}),
		{"encounter": "t5_zhangliao_duel", "prelude_ms": 340})
	# 初战紧接张辽，溪边告警也立即接敌。仅撤回布阵或败退后亲自重返桥头才询问。
	var defend := fight("t5_boss_lubu_hold", HELD, _evacuate, {
		"retry": "t5_lubu", "fallback": sites.cell_for("t5_campfire"), "on_win": _honour,
		"hint": "墨衡　先退回桥西。别跟吕布拼力气，守住桥头就好。",
		"waiting": "赵云　张辽不会再来了。待会儿到桥头，专心对付吕布。",
		"unresolved": {
			"FLAG_T5_BRIDGE_STAKES": "墨衡　桥西道窄，想办法拦住他们的马！",
			"FLAG_T5_BRIDGE_ELIXIR": "墨衡　先退回桥西。雪下埋着不少旧物，先弄清哪样能派上用场。"
		}
	})
	say("t5_lubu", "T5_S05", [
		["zhao_yun", "银枪压住敌戟·骤然抬头", "好快的马！"],
		["t5_lord", "{charge}·方天画戟横指", "[FLASH:RED][SHAKE:H]文远退下。区区几个江湖蝼蚁，也敢挡我吕奉先的赤兔马？——今天，连曹操带你们，全给我碎尸桥下！", "SFX_HEAVY_STOMP"],
		["{planner}", "冷汗滑落·沉声喝令", "此人武力冠绝天下，万不可与他死拼！诸位——墨衡与典韦死守阵前，苏姑娘与吴普护住大家气血。只要{where}撑住他三回合，趁隙炸断桥索，孟德兄便能彻底脱险！"],
	], defend, {"encounter": "t5_boss_lubu_hold", "prelude_ms": 620}, _pursuit_words)
	ask("t5_hold_again", "T5_S05", [
		["zhao_yun", "银枪横在桥头", "张辽已退。守住三回合，便能掩护孟德兄脱身！"],
	], [["迎战吕布", defend], ["再听守桥之策", "t5_lubu"], ["退回桥西整备", _regroup]])


func _regroup() -> void:
	sites.hold("t5_lubu")
	flow.save()


## 伏兵也可能被饮马溪边的动静引来。与骑乘镜头共用桥面范围，不在溪旁称已经过桥。
func _near_bridge() -> bool:
	var deck: Rect2i = grounds.deck
	var point := Vector2(state.playerPos.x, state.playerPos.y)
	return Grid.bounds(deck).grow(2.0 * Grid.TILE).has_point(point)


func _farewell() -> Dictionary:
	return {"farewell": "策马过桥·遥遥拱手" if _near_bridge() else "策马先行·遥遥拱手"}


func _pursuit_words() -> Dictionary:
	var words := _strategist()
	var at_bridge := _near_bridge()
	words.charge = "赤兔跃上桥头" if at_bridge else "赤兔踏雪疾驰而来"
	words.where = "在桥头" if at_bridge else "在这里"
	return words


func _honour(encounter: Dictionary) -> void:
	if encounter.get("heroic", false):
		mark(HEROIC)


func _evacuate() -> void:
	flow.save()
	flow.bubble("墨衡　赶紧过桥！火绳就在东岸，等人齐了再拉。")


func _torch() -> void:
	ask("t5_rope", "T5_S05", [
		["mo_heng", "攥紧东岸火绳", "{held}大伙儿都到了！"],
	], [["猛拉火绳，断绝归路", "t5_explosion"], ["暂缓引燃", ""]], {}, _result)
	say("t5_explosion", "T5_S05", [
		["mo_heng", "桥拱崩裂·乱石截断马蹄", "[SHAKE:H][FLASH:WHITE]桥断了！走，去陈留！"],
	], _crossed, {"prelude_ms": 510})


func _result() -> Dictionary:
	return {"held": "好家伙，连吕布也给咱们逼退了！" if has(HEROIC) else "追骑已被挡住，孟德兄脱险了！"}


func _crossed() -> void:
	complete(BROKEN, "敢撼温侯！追骑已断，赴东营与孟德会合。" if has(HEROIC) else "追骑已断，赶往陈留义军大营。")


func _next() -> void:
	say("t5_feast", "T5_S06", [
		["t5_greeting", "迎出辕门·举起酒碗", "林少侠，子龙兄，诸位！曹某说过，要在陈留备好烈酒，等你们凯旋！"],
		["protagonist", "与{friends}围炉论英雄", "从洛阳追到陈留，世上肯为百姓出头的英雄，又有几人？"],
		["t5_greeting", "挥毫写下讨董檄文", "[SHAKE:M]孟德今日散尽家财，发檄九州，邀天下英雄共讨董贼！"],
	], _proclamation, {"captions": {"t5_greeting": {"title": "陈留义军 · 字孟德"}}}, _companions)


func _companions() -> Dictionary:
	return {"friends": "孟德、子龙、元直" if has("FLAG_XUSHU_FREE") else "孟德、子龙"}


func _proclamation() -> void:
	finish(DONE)


func barred(cell: Vector2i) -> String:
	if place != MAP:
		return ""
	if has(BROKEN) and not grounds.east_bank.has_point(cell) and grounds.east_bank.has_point(position):
		return "墨衡　桥拱已塌，往东便是陈留。"
	if grounds.defence.has_point(cell) and not has(HELD):
		if has(CROSSED):
			return "赵云　孟德兄已过桥，先挡下这拨追骑！"
		return "赵云　先让孟德兄过桥，追骑由我们挡住！"
	if grounds.cellar.has_point(cell) and not has("FLAG_T5_CELLAR_OPEN"):
		return "驿亭这头已被旧砖封住。"
	return ""


func guide() -> Array:
	if not has(READY):
		return ["t5_campfire", "护送曹操到陈留桥西官道，查看雪中火光"]
	if not has(VANGUARD):
		if has(CROSSED):
			return ["t5_zhangliao", "孟德已先行，回桥头击退张辽"]
		return ["", "雪夜桥西 · 先行筹备，或直接在桥头断后"]
	if not has(HELD):
		return ["t5_lubu", "张辽已退，可在桥西整备后再战吕布"]
	if not has(BROKEN):
		return ["t5_fuse", "撤至桥东，亲手拉动墨衡留下的火绳"]
	if has(DONE):
		return ["t5_feast", "回桥东陈留义军大营，向曹操辞行前往酸枣"]
	return ["t5_feast", "去陈留义军大营，与曹操会合"]
