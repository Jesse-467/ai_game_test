extends "res://story/acts/section.gd"
## 郿坞夜潜。三路准备与解救囚工各占一个现场，玄铁石门只在玩家推开后才允通行。
const ENTERED := "FLAG_T7_MEIWU_ENTERED"
const VAULT := "FLAG_T7_VAULT_OPEN"
const DOOR := "FLAG_T7_CELL_OPEN"
const WON := "FLAG_T7_PEI_DEFEATED"
const FREE := "FLAG_T7_MASTER_RESCUED"
const ELIXIR := "FLAG_T7_MEIWU_SECRET_ELIXIR"
const WORKERS := "FLAG_T7_WORKERS_FREE"
const WAITING := "t7_workers_waiting"
const HEARD := "t7_cell_confrontation"


func install() -> void:
	point("t7_map", "", ENTERED, "t7_darkness")
	point("t7_crossbows", [ENTERED, "!" + WON], "FLAG_T7_MEIWU_TRAPS_OFF", "t7_crossbow")
	point("t7_meiwu_wine", [ENTERED, "!" + WON], "FLAG_T7_MEIWU_WINE_SETTLED", guarded_meal("t7_meiwu_wine", "t7_pei"))
	point("t7_lamp", ENTERED, VAULT, "t7_lamp")
	point("t7_elixir", VAULT, ELIXIR, "t7_vault")
	point("t7_workers", VAULT, WORKERS, "t7_workers")
	point("t7_cell_gate", ENTERED, DOOR, "t7_celldoor")
	point("t7_pei", DOOR, WON, _confront, 4.5)
	point("t7_master", [WON, DOOR], FREE, "t7_rescue_master")
	sites.notice("t7_crossbows", "墨衡　听，铜轮转得一声比一声紧。", "", 3.0)
	sites.notice("t7_lamp", "萧七　石台上落了灰，灯座边却干干净净。", "", 2.5)
	sites.notice("t7_workers", "林昭　那边有人在拍墙！", "", 3.5)
	_explore()
	_showdown()
	_release()


func _explore() -> void:
	say("t7_darkness", "T7_S01", [
		["xiao_qi", "借着暗光展开密图", "图上最深的那间囚室，便是关押顾沉舟的地方。隔了这么些年，地宫的机关未必还和图上一样。"],
	], complete.bind(ENTERED))
	ask("t7_crossbow", "T7_S01", [
		["mo_heng", "沿着九重铜轮一层层看过", "九重连弩，九层都咬着同一根总轴。若是把轴拔错，满廊的飞弩就全朝咱们来了。"],
	], [["交由墨衡细查总枢", "t7_stop_bolts"], ["暂且不动", ""]])
	ask("t7_stop_bolts", "T7_S01", [
		["mo_heng", "捏住机关·额头见汗", "九层都停了。林昭，帮我顶住铜闸！"],
	], [["顶住铜闸，卸下总枢", _disable]])
	ask("t7_lamp", "T7_S01", [
		["protagonist", "察看金铜麒麟灯", "这灯座能转动。"],
	], [["旋动麒麟座", _lamp], ["不动它", ""]])
	ask("t7_vault", "T7_S01", [
		["wu_pu", "拭去瓶上尘土", "董卓的私库里，竟藏有太清还阳丹。"],
	], [["{take}", _take_elixir], ["先放回原处", ""]], {}, _elixir_label)
	ask("t7_workers", "T7_S01", [
		["t7_workers", "绳缚双腕", "我们十几个人是给掳来修暗牢的。工都完了，他们还是不许人走。"],
	], [["解开绳索，放众人离坞", _free_workers], ["暂且退开", _wait_workers]])


func _elixir_label() -> Dictionary:
	return {"take": "收好药瓶，留作行记" if has(WON) else "与同伴分服太清还阳丹"}


func _take_elixir() -> void:
	complete(ELIXIR, "郿坞一战已毕，太清还阳丹记入丹药录。" if has(WON) else "众人分服太清还阳丹，气息充盈。")


func _wait_workers() -> void:
	remember(WAITING, 1)
	flow.save()


func _free_workers() -> void:
	state.get("storyData", {}).erase(WAITING)
	complete(WORKERS, "十余名巧匠已沿来路离开。")


func _disable() -> void:
	flow.sound("gate_chain")
	discover("FLAG_T7_MEIWU_TRAPS_OFF", "墨衡　九重暗弩都停稳了。")


func _lamp() -> void:
	flow.sound("gate_chain")
	discover(VAULT, "萧七　麒麟座转开了。北面还有一间藏室！")


func _confront() -> void:
	go("t7_pei_retry" if number(HEARD) > 0 else "t7_pei")


func _heard_in_cell() -> void:
	# 酒库提前接敌时还没见到师父，不能代替开门后的首次对峙。
	if has(DOOR):
		remember(HEARD, 1)


func _regroup() -> void:
	sites.hold("t7_pei")
	flow.save()


func _showdown() -> void:
	ask("t7_celldoor", "T7_S02", [
		["su_qingyi", "按住铁门·手指微微发颤", "师弟，门缝里有灯火。"],
	], [["合力推开最后一道玄铁石门", _unbar], ["再整备片刻", ""]])
	# 水牢中栈桥沿入口中轴，位于核图处与石门之间。
	var entrance := sites.cell_for("t7_map")
	var door := sites.cell_for("t7_cell_gate")
	var crossing := Vector2i(entrance.x, (entrance.y + door.y) >> 1)
	var duel := fight("t7_boss_peiwujiu_final", WON, "t7_last_words", {
		"retry": "t7_pei", "fallback": crossing,
		"on_loss": _heard_in_cell, "on_withdraw": _heard_in_cell,
		"hint": "墨衡　先退到水牢栈桥。稳住阵脚，咱们再合力对付他！",
		"waiting": "萧七　亲卫已惊动。先避开酒库，再往深牢里去。",
		"unresolved": {
			"FLAG_T7_MEIWU_TRAPS_OFF": "墨衡　先退到栈桥。廊中弩声不断，四处还藏着机括。"
		}
	})
	ask("t7_pei_retry", "T7_S02", [
		["su_qingyi", "按住剑柄望向石台", "师父就在那儿，裴无咎仍守在阶前。"],
	], [["上前迎战", duel], ["再听裴无咎所言", "t7_pei"], ["退回廊中整备", _regroup]])
	say("t7_pei", "T7_S02", [
		["su_qingyi", "{sight}", "[EMOTE:!]{cry}"],
		["t7_pei", "断汉出鞘·拦住去路", "九年了，从涿郡雪夜到长社{camp}、从洛阳废墟到长安郿坞——{deeds}可你看这大汉天下，可曾因为你们的仁义少死一个人？", "SFX_SWORD_DRAW"],
		["t7_pei", "眼中燃着十年不熄的火焰", "[SHAKE:M]董卓明日就会死在吕布戟下，可随后天下群雄并起，战火还要烧一百年！唯有彻底砸碎旧秩序、以最冷酷的铁血驾驭乱世，才是我唯一找得到的答案！"],
		["protagonist", "与苏清漪并肩举剑", "裴无咎，你恨这世道吞了你满门三十二口，可你亲手放毒、囤药、杀降、煽火，早已变成了你当年最痛恨的吃人恶鬼！"],
		["protagonist", "声如春雷", "[SHAKE:H][FLASH:GOLD][FX:slash_arc]我救不了这四百年将倾的大汉江山——但我救下的每一个常山乡亲、长社灾民{people}，都真真切切活下来了！这就是我与师父的剑道！"],
	], duel, {"encounter": "t7_boss_peiwujiu_final", "prelude_ms": 630}, _past)
	say("t7_last_words", "T7_S02", [
		["t7_pei", "断汉崩断·倒在石阶上", "[FLASH:WHITE][SHAKE:H]……沉舟，原来你教出来的孩子……比当年的你我，走得更远……", "SFX_CLASH"],
		["mo_heng", "提起铁锤", "{rescue}"],
	], "", {}, _past)


func _unbar() -> void:
	flow.sound("gate_chain")
	complete(DOOR, "囚室石门已开。")


func _past() -> Dictionary:
	var deeds := PackedStringArray()
	var fire := has("FLAG_T2_FIRE_EAST") or has("FLAG_T2_FIRE_MIDDLE") or has("FLAG_T2_FIRE_WEST")
	if has("FLAG_LUZHI_CLEARED"):
		deeds.append("救了卢植")
	if has("FLAG_YELLOW_TURBAN_MERCY"):
		deeds.append("救了降卒")
	if has("FLAG_SUNJIAN_WARNED"):
		deeds.append("救了孙坚")
	return {"deeds": "你们" + "、".join(deeds) + "，" if not deeds.is_empty() else "",
		"camp": "火海" if fire else "草营",
		"people": "、广宗老弱" if has("FLAG_YELLOW_TURBAN_MERCY") else "",
		"sight": "看见石台上的白发囚徒" if has(DOOR) else "听见铁门后的锁链声",
		"cry": "师父！" if has(DOOR) else "惊动守卫了……裴无咎亲自来了！",
		"rescue": "铁链还没解开。快，来扶住顾前辈！" if has(DOOR) else "裴无咎已倒，快去打开囚室石门！"}


func _release() -> void:
	ask("t7_rescue_master", "T7_S02", [
		["protagonist", "跪在石台旁", "师父……我们来迟了。"],
	], [["扶住师父，请墨衡劈开铁链", "t7_embrace"]])
	say("t7_embrace", "T7_S02", [
		["su_qingyi", "与林昭扑进师父怀里·泣不成声", "师父……", "gate_chain"],
		["t7_gu", "轻抚两个徒弟的鬓角", "清漪，昭儿，好孩子。师父等到了。"],
		["t7_gu", "{scroll}", "昭儿，且看。这是师父毕生的剑意，也是你这九年一步一步走出来的剑道。"],
		["protagonist", "剑芒照亮囚室", "[FLASH:GOLD]孤鸿照九州……", "SFX_EVIDENCE_BREAK"],
	], _reunited, {}, _scroll)


func _scroll() -> Dictionary:
	return {"scroll": "接过林昭携来的九宫兵阵残录上卷" if has("CLUE_T4_TOME") else "口授九宫兵阵残录"}


func _reunited() -> void:
	teach("guhong_jiuzhou", "protagonist")
	var carried: bool = "guhong_jiuzhou" in flow.member("protagonist").equippedSkills
	var skill := "孤鸿照九州已入招栏。" if carried else "林昭已悟孤鸿照九州，可在武学中换上。"
	complete(FREE, skill + "师徒重逢，可回长安。")


func barred(cell: Vector2i) -> String:
	if place != "meiwu":
		return ""
	if cell.y < grounds.threshold.position.y and not has(ENTERED):
		return "萧七　地宫岔路太多，先看看旧图。"
	if grounds.vault.has_point(cell) and not has(VAULT):
		return "北面的石墙挡住了去路。"
	if grounds.chamber.has_point(cell) and not has(DOOR):
		return "前方还有玄铁石门。"
	return ""


func side_guide() -> Array:
	if place == "meiwu" and has(FREE) and number(WAITING) > 0 and not has(WORKERS):
		return ["", "私库偏室的巧匠仍等着解缚"]
	return []


func guide() -> Array:
	if not has(ENTERED):
		return ["t7_map", "前往郿坞，在暗牢入口核对旧图"]
	if not has(DOOR):
		if has(WON):
			return ["t7_cell_gate", "裴无咎已败，推开玄铁石门救出师父"]
		return ["", "夜探郿坞，寻找深处的玄铁石门"]
	if not has(WON):
		return ["t7_pei", "进入囚室，了结九年宿怨"]
	if not has(FREE):
		return ["t7_master", "走上石台，亲手解救师父"]
	return []
