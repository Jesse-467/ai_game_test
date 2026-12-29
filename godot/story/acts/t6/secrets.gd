extends "res://story/acts/section.gd"
## 洛阳剑冢与函谷两处隐事。未曾发现不提示，亲历过的踪迹只在辞行时回顾。
const BROOK := ["t6_bend_a", "t6_bend_b", "t6_bend_c"]
const TURNS := ["FLAG_T6_BROOK_ONE", "FLAG_T6_BROOK_TWO", "FLAG_T6_BROOK_THREE"]
const EARSHOT := 7
const NEAR_STREAM := 3
const TOMB := "FLAG_T6_TOMB_OPEN"
const VAULT := "FLAG_T6_VAULT_OPEN"
const INSPECTED := "FLAG_T6_FORT_INSPECTED"
const GEAR_REQUIRED := 52
const TAI_PRIZE := "t6_tai_prize"
const TAI_DISPEL := "t6_tai_prize_dispel"
const TAI_GIFT := "这门可护整列队友、反震回气的乾坤借力大法，望你们用来护持苍生，莫滥施杀戮！"
const TAI_PRAISE := "懂得先以破法散我乾坤、再借阵法破我中枢，孺子可教！"
## 试招者由在队情况决定。对手空手借力，回震与枪尖、戟锋接触的时点一致。
const RETURN_FORCE := [
	{"op": "screen_flash", "color": "white", "atMs": 175},
	{"op": "camera_shake", "strength": "medium", "atMs": 175},
	{"op": "sound", "key": "SFX_HEAVY_STOMP", "atMs": 175},
	{"op": "hitstop", "durationMs": 100, "atMs": 175},
]


func install() -> void:
	_tomb()
	_hermit()
	_vault()


func _tomb() -> void:
	point("t6_iron_lid", "FLAG_T6_FIRE_SAVED", TOMB, "t6_lid")
	point("t6_sword_soul", TOMB, "FLAG_T6_SWORD_SOUL", "t6_spirit", Rect2i(-4, -4, 9, 9))
	ask("t6_lid", "T6_SIDE_06", [
		["protagonist", "拂去地面焦灰", "这么大一块黑铁盖板……火把屋梁烧塌，才露出下面的缝。"],
	], [["合力掀起盖板", _lift], ["暂时放下", ""]])
	say("t6_spirit", "T6_SIDE_06", [
		["t6_spirit", "断剑齐鸣·石粉落下", "[FLASH:GOLD][SHAKE:M]帝都化灰，剑道蒙尘……后来持剑者，汝手中之剑，是斩权贵浮华，还是斩世间虚妄？", "SFX_SWORD_DRAW"],
		["protagonist", "昂首拔剑·字字铿锵", "[SHAKE:M]连年烽烟，我见尽世间虚伪阵法与权谋屏障——今日之剑，只为斩破一切虚妄铁壁，护眼前黎民！",
			"", [{"op": "camera_zoom", "scale": 1.12, "durationMs": 337}]],
		["t6_spirit", "双剑影冲天而起", "[SHAKE:H][FX:slash_arc]善！接我这一式专斩天下万法虚妄的【太虚无极斩】！"],
	], fight("t6_side_sword_tomb", "FLAG_T6_SWORD_SOUL", "t6_soul_prize", {"retry": "t6_sword_soul"}),
		{"encounter": "t6_side_sword_tomb", "prelude_ms": 580})
	say("t6_soul_prize", "T6_SIDE_06", [
		["protagonist", "金芒没入剑锋·缓缓收剑", "[FLASH:GOLD]旧剑虽断，剑意未绝。晚辈谨记。"],
	], _sword, {"prelude_ms": 680})


func _lift() -> void:
	flow.sound("gate_chain")
	var arm := "典韦、周仓一齐发力，铁板下露出一段石阶。" if has("FLAG_T3_ZHOUCANG_JOINED") else "典韦双臂发力，铁板下露出一段石阶。"
	discover(TOMB, arm)


func _sword() -> void:
	if not has("FLAG_T6_SWORD_GIFT"):
		improve("weapons", "sword", 6)
	complete("FLAG_T6_SWORD_GIFT", "林昭悟得太虚无极斩，剑法 +6。")


func _hermit() -> void:
	for i in TURNS.size():
		var prerequisite: String = TURNS[i - 1] if i > 0 else ""
		point(BROOK[i], prerequisite, TURNS[i], _turn.bind(i), 1.65)
		sites.notice(BROOK[i], "", "brook_distant", EARSHOT)
	point("t6_xuanzhen", TURNS[2], "FLAG_T6_TAIJI", "t6_taiji", 4.0)
	say("t6_taiji", "T6_SIDE_05", [
		["{guest}", "望着老道扫叶的脚步", "前辈步步合乎天地玄机，晚辈冒昧，想向前辈请教一招。"],
		["t6_zhang", "袖袍如云画圆", "{motion}", "", RETURN_FORCE],
		["{guest}", "骇然后退两步", "[EMOTE:!]好诡异的柔和劲力！我方才只使了五分力，却像全数打回了自己胸口！"],
		["t6_zhang", "捋须温笑", "刚极易折，孤盾难久。老道观你们眉宇间杀伐太重，此去关中长安面对虎狼十万，光靠硬拼血肉岂能长久？"],
		["t6_zhang", "双掌轻推·阴阳鱼金光护体", "[SHAKE:H][FLASH:GOLD]两位道童，随贫道演一遍【乾坤借力大法】——诸位小友若能在反震乾坤之中破局胜出，此金阶绝学便赠与有缘人！"],
	], fight("t6_side_taiji_daoist", "FLAG_T6_TAIJI", TAI_PRIZE,
		{"retry": "t6_xuanzhen", "victory_lines": {"brokeXuanzhenFormation": TAI_DISPEL}}),
		{"encounter": "t6_side_taiji_daoist", "prelude_ms": 380}, _guest)
	for id: String in [TAI_PRIZE, TAI_DISPEL]:
		var words := TAI_PRAISE + TAI_GIFT if id == TAI_DISPEL else TAI_GIFT
		say(id, "T6_SIDE_05", [
			["t6_zhang", "欣慰颔首", words],
		], "", {"part": "T6_TAI_PRIZE"})


func _turn(i: int) -> void:
	flow.sound("brook_distant")
	discover(TURNS[i], [
		"林昭　竹影太密。仔细听，溪声似乎绕过了这道弯。",
		"墨衡　石阶背面也是湿的，水声就在竹林深处。",
		"苏清漪　雾散了。前头石坪上有人在扫落叶。",
	][i])


func _guest() -> Dictionary:
	if has("FLAG_ZHAOYUN_OATH"):
		return {"guest": "zhao_yun", "motion": "好一记虚枪。且看老道如何奉还！"}
	return {"guest": "dian_wei", "motion": "好一双铁戟。且看老道如何奉还！"}


## 循溪隐事没有指路点。水声远近也以短句呈现，静音时仍可靠步行辨别。
func status_line() -> String:
	if place != "hangu" or has(TURNS[-1]):
		return ""
	for i in TURNS.size():
		if has(TURNS[i]):
			continue
		var distance := position.distance_squared_to(sites.cell_for(BROOK[i]))
		if distance <= NEAR_STREAM * NEAR_STREAM:
			return "石阶旁 · 水声清晰"
		if distance <= EARSHOT * EARSHOT:
			return "竹林间 · 隐约有溪声"
		break
	return ""


func _vault() -> void:
	point("t6_bronze_gate", "", VAULT, _mechanism)
	point("t6_sand_table", VAULT, "FLAG_T6_HAN_VAULT_WON", "t6_han", Rect2i(-4, -4, 9, 9))
	say("t6_han", "T6_SIDE_07", [
		["mo_heng", "四壁铜灯自燃·五具漆甲兵傀起身", "[FLASH:GOLD][SHAKE:M]五具兵傀自己结成锋矢阵了！", "beacon"],
		["{speaker}", "眼底狂喜", "[EMOTE:💡]这是失传百年的西汉军阵禁典——【九州虎贲令】！{call}，只要正面破掉这五尊古阵兵傀的虎贲神威，这卷绝世阵令便归我们所有！"],
		["t6_guard", "令旗一挥·长戟前指", "[FX:spear_thrust][SHAKE:H]虎贲听令！"],
	], fight("t6_side_han_vault", "FLAG_T6_HAN_VAULT_WON", "t6_banner", {"retry": "t6_sand_table"}),
		{"encounter": "t6_side_han_vault", "prelude_ms": 460}, _speaker)
	ask("t6_banner", "T6_SIDE_07", [
		["mo_heng", "五具兵傀躬身·石案弹出金丝玉匣", "匣里是九州虎贲令，还有《汉初古军阵全图》！"],
	], [["与众人展开阵图，共参阵法", _formation]], {"prelude_ms": 790})


func _mechanism() -> void:
	var ability := inspect_stat("mo_heng", "arts", "mechanism")
	if ability < GEAR_REQUIRED:
		if not has(INSPECTED):
			mark(INSPECTED)
			flow.save()
		flow.bubble("墨衡　青铜门枢精巧得很，待我再琢磨琢磨。")
		flow.toast("墨衡 · 机关 %d/%d，尚差 %d 点。可调整装备后再试。" % [ability, GEAR_REQUIRED, GEAR_REQUIRED - ability])
		return
	flow.sound("gate_chain")
	discover(VAULT, "墨衡　开了！废堡底下藏着一间石室。")


func _speaker() -> Dictionary:
	if has("FLAG_XUSHU_FREE"):
		return {"speaker": "xu_shu", "call": "林兄、墨兄"}
	return {"speaker": "shi_a_perm", "call": "师弟、墨兄"}


func _formation() -> void:
	if not has("FLAG_T6_BANNER_READ"):
		Rewards.formation_all(state, 6)
	complete("FLAG_T6_BANNER_READ", "共参汉初古军阵全图，全队阵法 +6。")


func pending_matters(list: PackedStringArray) -> void:
	if has(TOMB) and not has("FLAG_T6_SWORD_SOUL"):
		list.append("洛阳西郊地窖")
	if has(TURNS[0]) and not has("FLAG_T6_TAIJI"):
		list.append("函谷竹林的溪声")
	if has(VAULT) and not has("FLAG_T6_HAN_VAULT_WON"):
		list.append("函谷废堡石室")
	elif not has(VAULT) and has(INSPECTED) and inspect_stat("mo_heng", "arts", "mechanism") >= GEAR_REQUIRED:
		list.append("函谷废堡铜门")


func barred(cell: Vector2i) -> String:
	if place == "luoyang_ruins" and not has(TOMB) and grounds.sword_tomb.has_point(cell):
		return "碎石堆里无处落脚。"
	if place == "hangu":
		if not has(VAULT) and grounds.old_fort.has_point(cell):
			return "旧垒断墙挡住了去路。"
		if not has(TURNS[-1]) and grounds.bamboo.has_point(cell):
			return "青雾锁山，竹影间不辨去路。"
	return ""
