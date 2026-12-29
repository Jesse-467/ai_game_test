extends "res://story/acts/section.gd"
## 宫变与洛阳总坛。下宫门前可收束北海旧事，入地宫后不强制完成任一路削弱。
const COUP := "FLAG_T4_COUP"
const OPEN := "FLAG_T4_HQ_OPEN"
const VAULT := "FLAG_T4_HQ_LAMP"
const WON := "FLAG_T4_PEIWUJIU_MET"
const DONE := "FLAG_T4_COMPLETED"
const HEARD := "t4_hall_confrontation"


func install() -> void:
	point("t4_palace", "FLAG_T4_COURT_DONE", COUP, "t4_approach_palace")
	point("t4_hq", COUP, OPEN, _enter)
	point("t4_gear", [OPEN, "!" + WON], "FLAG_T4_HQ_TRAPS_OFF", "t4_gear")
	point("t4_pool", [OPEN, "!" + WON], "FLAG_T4_HQ_POISON_BURNED", "t4_pool")
	point("t4_brick", OPEN, VAULT, "t4_knock")
	point("t4_vault", VAULT, "FLAG_T4_HQ_SECRET_VAULT", "t4_hoard")
	point("t4_bronze_gate", OPEN, "FLAG_T4_HALL_UNLOCKED", _open_hall)
	point("t4_pei", "FLAG_T4_HALL_UNLOCKED", WON, _confront, 4.5)
	point("t4_egress", WON, "", _escape)
	sites.verbs("t4_egress", {DONE: "入夜"})
	# 只在近身可见时提示声息。机关停转、池毒散尽或暗门开启后即撤去。
	sites.notice("t4_gear", "墨衡　脚边的铜管在震。", "", 3.0)
	sites.notice("t4_pool", "吴普　风里好重的苦气，掩住口鼻。", "", 3.0)
	sites.notice("t4_brick", "萧七　这儿不见窗，哪来的穿堂风？", "", 2.5)
	_palace_fight()
	_treasury()
	_boss()


func _palace_fight() -> void:
	ask("t4_approach_palace", "T4_S06", [
		["t4_palace", "望着宫中烟尘", "天子病重，禁军已经封了街。"],
		["shi_a_perm", "按住剑鞘·回望外城", "{advice}"],
	], [["赴嘉德殿，城门将闭", "t4_coup"], ["暂留外城，先了结旧事", ""]], {}, _plan)
	say("t4_coup", "T4_S06", [
		["t4_palace", "宫门骤起大火", "[SHAKE:H][FLASH:RED]天子驾崩！大将军何进在嘉德殿遭张让伏杀，袁绍已经破了北宫，宦官尽被屠戮！", "gong"],
		["xiao_qi", "眼神冰冷·骤现精光", "趁袁绍和十常侍拼得两败俱伤，总坛守备空虚——今晚就是潜入玄衣暗司洛阳总坛、抢出顾沉舟与《光和血书》的唯一机会！"],
	], complete.bind(COUP, "沿朱雀门旧道潜入总坛。"))


func _plan() -> Dictionary:
	var note := "若宫里有变，城门恐怕也要关了。"
	if has("FLAG_XUSHU_FREE") and not has("FLAG_T4_TAISHICI_JOINED"):
		note += "到时北海的事可就顾不上了。"
	if has("FLAG_T4_THIEF_WON") and not has("FLAG_T4_CLINIC_SOLVED"):
		note += "太医署的针谱还没合验，老医官在等咱们。"
	elif (has("FLAG_T4_CLINIC_HEARD") or has("FLAG_T4_CLINIC_DOOR")) and not has("FLAG_T4_CLINIC_SOLVED"):
		note += "太医署那头还有动静，眼下还来得及回去看看。"
	if has("FLAG_T4_PAVILION_MET") and not has("FLAG_T4_BALLAD"):
		note += "城北琴师那头，咱们也还没来得及解围。"
	return {"advice": note}


func _enter() -> void:
	flow.sound("gate_chain")
	discover(OPEN, "萧七　暗纹认得出来，门后的旧道直入总坛。里面的铜管声不大对劲。")


func _gear() -> void:
	flow.sound("SFX_CHEST_CLICK")
	discover("FLAG_T4_HQ_TRAPS_OFF", "墨衡　总闸的连发齿轮断了。飞刀再也射不出来！")


func _treasury() -> void:
	ask("t4_gear", "T4_S06", [
		["mo_heng", "循着铜管摸到总闸", "看这副连发齿轮。总坛的九宫飞刀都由它带动。"],
	], [["请墨衡拆断齿轮", _gear], ["暂且退开", ""]])
	ask("t4_pool", "T4_S06", [["wu_pu", "掩住口鼻·辨认药气", "西翼的药池正在给守卫供毒，得连池中残液一并毁去。"]],
		[["与吴普、苏清漪合力废掉药池", complete.bind("FLAG_T4_HQ_POISON_BURNED", "池中烟气尽散，守卫再也借不到毒力了。")], ["先退开", ""]])
	ask("t4_knock", "T4_S06", [
		["xiao_qi", "指尖停在一块旧砖上", "我认得这块砖。旧日进影阁，总要在这里叩门。"],
	], [["让萧七叩响暗砖", _wall], ["暂且离开", ""]])
	ask("t4_hoard", "T4_S06", [
		["xiao_qi", "揭开密库中的药匣", "宫中流出的九窍金丹。匣里还压着《九宫兵阵残录》上卷，一瓶无色冰蟾绝命散。"],
	], [["{take}", _elixir], ["合上药匣", ""]], {}, _hoard_label)


func _hoard_label() -> Dictionary:
	return {"take": "收起残录和药瓶，金丹留作行记" if has(WON) else "取出残录和药瓶，众人分服金丹"}


func _wall() -> void:
	flow.sound("gate_chain")
	discover(VAULT, "萧七　听，东边的石墙滑开了。影阁密库就在里头。")


func _elixir() -> void:
	mark("CLUE_T4_TOME")
	flow.add_item("poison_ice_toad")
	var pill := "总坛一战已毕，九窍金丹记入丹药录。" if has(WON) else "众人分服九窍金丹。"
	complete("FLAG_T4_HQ_SECRET_VAULT", "收好残录上卷与无色冰蟾绝命散。" + pill)


func _open_hall() -> void:
	flow.sound("gate_chain")
	discover("FLAG_T4_HALL_UNLOCKED", "林昭　殿中只有一人。他在烧宫禁暗档！")


func _confront() -> void:
	go("t4_pei_retry" if number(HEARD) > 0 else "t4_pei")


func _regroup() -> void:
	sites.hold("t4_pei")
	flow.save()


func _boss() -> void:
	# 听完对峙并实际进入布阵后，撤回或战败才给再战选择。两条路共用同一场战斗。
	var heard := remember.bind(HEARD, 1)
	var duel := fight("t4_boss_peiwujiu_1", WON, "t4_miasma", {
		"retry": "t4_pei", "fallback": sites.cell_for("t4_hq") + Vector2i(6, -4),
		"on_loss": heard, "on_withdraw": heard,
		"hint": "萧七　先退到外廊。裴无咎手里这把剑，须得合力应付。",
		"unresolved": {
			"FLAG_T4_HQ_TRAPS_OFF": "萧七　机关还在动。听听外廊铜管里的响声。",
			"FLAG_T4_HQ_POISON_BURNED": "萧七　先退到外廊。风里的异味是从哪儿吹来的？"
		}
	})
	ask("t4_pei_retry", "T4_S07", [
		["protagonist", "望向墨玉殿中", "裴无咎还守在沙盘前。"],
	], [["拔剑再战", duel], ["再听裴无咎所言", "t4_pei"], ["退回外廊整备", _regroup]])
	say("t4_pei", "T4_S07", [
		["t4_pei", "负手执卷·转身凝视二人", "顾沉舟的剑，清漪的青囊……还有我养出来的叛徒萧七。你们以为十常侍今天死了，大汉就得救了，暗司就覆灭了？"],
		["protagonist", "长剑直指·真气沸腾", "[SHAKE:M]裴无咎！你勾结封谞、煽动黄巾、在长社投毒囤药、在广宗构陷卢公——我师父顾沉舟究竟被你关在哪里？！"],
		["t4_pei", "冷笑拔出旧日佩剑断汉", "十常侍？哼，不过是我借来撬动腐朽皇权的一副旧皮囊罢了！他们死了正好，省得我亲手清理。", "SFX_SWORD_DRAW"],
		["t4_pei", "侧耳听向北邙山", "[SHAKE:M]你们听听城外北邙山传来的马蹄声吧——真正能把这四百年烂泥彻底碾碎的西凉虎狼，董卓，明日黎明便要踏进洛阳了！", "distant_hoof"],
		["t4_pei", "剑尖遥指林昭眉心", "至于顾沉舟……他好好活着呢。我留着他的命，就是要让他亲眼看着大汉怎么死，看看他教出来的好徒弟，手里那把可笑的游侠剑，到底能不能挡住乱世洪流！"],
		["t4_pei", "声如寒铁", "[FX:slash_arc][SHAKE:H]来吧——让我领教领教，你们这五年长进了多少！"],
	], duel, {"encounter": "t4_boss_peiwujiu_1", "prelude_ms": 540})
	say("t4_miasma", "T4_S07", [
		["t4_pei", "肩头负伤·烟雷脱手", "[FLASH:WHITE][SHAKE:H]不错，居然真能逼退我三步！只可惜天已亮了——欢迎来到董卓的洛阳！", "SFX_THUNDER"],
		["shi_a_perm", "护住林昭", "秘道已经封死，先出地宫！"],
	], _pursuit)
	say("t4_sunrise", "T4_S07", [
		["protagonist", "举目望向城北", "北邙山下的黄沙已卷到城外。那是……西凉铁骑！"],
		["mo_heng", "脚下城砖随战鼓震动", "[SHAKE:M]十万铁骑，玄甲黑旗，把整个洛阳城都围住了！", "distant_hoof"],
	], finish.bind(DONE))


func _pursuit() -> void:
	flow.save()
	if has("CLUE_T4_TOME"):
		flow.toast("《九宫兵阵残录》上卷在手，循石阶返回洛阳。")
	else:
		flow.bubble("史阿　烟要散了。走，循石阶回去！")


func _escape() -> void:
	if has(DONE):
		flow.season_prompt()
	else:
		go("t4_sunrise")


func barred(cell: Vector2i) -> String:
	if place != "luoyang":
		return ""
	if grounds.headquarters.has_point(cell) and not has(OPEN):
		return "前路被石壁挡住了。"
	if grounds.secret_library.has_point(cell) and not has(VAULT):
		return "影阁石墙严丝合缝。"
	if grounds.inner_hall.has_point(cell) and not has("FLAG_T4_HALL_UNLOCKED"):
		return "殿门紧闭。"
	return ""


func pending_matters(list: PackedStringArray) -> void:
	if has(VAULT) and not has("FLAG_T4_HQ_SECRET_VAULT"):
		list.append("总坛影阁旧库")


func guide() -> Array:
	if not has(COUP):
		if has("FLAG_T4_BEIHAI_ACCEPTED") and not has("FLAG_T4_TAISHICI_JOINED"):
			return ["t4_palace", "赴北宫门前，宜先了结北海之托"]
		return ["t4_palace", "往北宫门找守卒，探听宫中动静"]
	if not has(OPEN):
		return ["t4_hq", "与萧七寻朱雀门下的总坛入口"]
	if not has("FLAG_T4_HALL_UNLOCKED"):
		return ["", "潜入总坛，寻找师父和《光和血书》"]
	if not has(WON):
		return ["", "潜探洛阳总坛，查明墨玉大殿中的人影"]
	if has(DONE):
		return ["t4_egress", "回朱雀门外的石阶尽头，入夜听更"]
	return ["t4_egress", "循石阶离开总坛，回到朱雀门外"]
