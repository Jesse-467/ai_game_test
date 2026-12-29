extends "res://story/acts/section.gd"
## 正殿、前廊、西偏厅与密库不共用一条强制路线。破局只影响胜负条件，不决定能否开战。
const MAP := "yingchuan_shrine"
const FOUND := "FLAG_T2_SHRINE_FOUND"
const OPEN := "FLAG_T2_SHRINE_OPEN"
const LAMP := "FLAG_T2_SHRINE_LAMP"
const WON := "FLAG_T2_JUDGE_DEFEATED"
const GATE := "FLAG_T2_GATE_RAISED"
const DECODED := "FLAG_T2_DECODED"
const DONE := "FLAG_T2_YINGCHUAN_CLEARED"
const BARREL := "ev_t2_bronze_dispatch"
const TOUCHED := "FLAG_T2_TOUCHED_DISPATCH"
const JUDGE := "t2_boss_yingchuan"


func install() -> void:
	_council()
	_entrance()
	_workshop()
	_archive()
	_cipher()
	_farewell()


func _council() -> void:
	ask("t2_conclave", "T2_S18", [
		["t2_xun_yu", "对看蜡封、残页和密账", "火油、密账、瘟疫断药——玄衣暗司在颍川经营了至少十年，竟连官府耳目都瞒过了。"],
		["t2_guo_jia", "轻晃酒葫芦·抬扇", "林少侠，既然藏得下如山般的草药与猛火油，又绝不会被官府差役巡查——你猜城郊哪处地方，官府十年来连脚都不敢踏进去半步？"],
	], [["城西十年前因党锢满门抄斩、烧毁的荒废大族宗祠", "t2_shrine_right"], ["城中太守衙门地牢", "t2_shrine_wrong"]])
	say("t2_shrine_wrong", "T2_S18", [
		["t2_xun_yu", "摇头", "太守虽庸碌却非暗司死士，容不下百名刺客进出。"],
	], "t2_conclave")
	say("t2_shrine_right", "T2_S18", [
		["t2_guo_jia", "拍扇大笑", "[FLASH:GOLD][SHAKE:L]妙极！官府最忌讳的冤魂凶宅，恰是暗司最稳妥的灯下黑巢穴！", "SFX_EVIDENCE_BREAK"],
	], _find_shrine)


func _find_shrine() -> void:
	if not has(FOUND):
		improve("attrs", "int", 3)
		prize(35)
	complete(FOUND, "悟性 +3，修为 +35。可在行囊中从六人里选五人出阵。")


func _entrance() -> void:
	point("t2_tablet", "", "CLUE_T2_RUBBING", discover.bind("CLUE_T2_RUBBING", "林昭　残碑上还能辨出建宁年间的字样。十年前，那场党锢血案……"))
	point("t2_crane", "", OPEN, "t2_crane")
	point("t2_dart_tiles", OPEN, "FLAG_T2_SHRINE_DARTS_OFF", flow.bubble.bind("墨衡　砖缝里藏着暗孔，有几块砖倒是叫人踩得干干净净。"))
	point("t2_dart_latch", OPEN, "FLAG_T2_SHRINE_DARTS_OFF", "t2_dart_trace")
	point("t2_iron_gate", "CLUE_T2_DISPATCH", GATE, _lift)
	ask("t2_dart_trace", "T2_S19", [
		["mo_heng", "抹去石壁摩擦处的积灰", "是根青铜暗栓，连着砖下的毒箭槽。"],
	], [["请墨衡卡死暗栓", _latch], ["不动暗栓，留心脚下的青砖", ""]])
	ask("t2_crane", "T2_S19", [["mo_heng", "轻拂仙鹤香炉", "祠里到处都是灰，唯独这炉子干净。看，铜座上有一段磨得发亮的弧。"]],
		[["左旋三寸", "t2_beak"], ["试着抬起炉身", _wrong], ["稍后再查", ""]])
	ask("t2_beak", "T2_S19", [["mo_heng", "转动铜座细听", "底下似乎有东西扣住了。鹤喙松动，鹤翼却是钉死的。"]],
		[["拉起鹤翼", _wrong], ["下压鹤喙", _descend]])
	say("t2_steps", "T2_S19", [
		["mo_heng", "俯身听石墙后的回声", "[SHAKE:M]石阶露出来了！脚下留神，前廊的青砖有些古怪。", "SFX_CHEST_CLICK"],
	])


func _wrong() -> void:
	flow.save()
	flow.bubble("墨衡　别使蛮力！看看铜座和仙鹤上的磨痕。")


func _descend() -> void:
	mark(OPEN)
	go("t2_steps")


func _latch() -> void:
	improve("arts", "mechanism", 4, "mo_heng")
	flow.sound("SFX_CHEST_CLICK")
	discover("FLAG_T2_SHRINE_DARTS_OFF", "墨衡　卡死了！前廊和正厅的毒箭槽都不会再动。")
	flow.toast("墨衡机关 +4。")


func _workshop() -> void:
	point("t2_apprentices", OPEN, "FLAG_T2_APPRENTICES", "t2_guards", 3.0)
	point("t2_furnace", "FLAG_T2_APPRENTICES", "FLAG_T2_SHRINE_FURNACE_BROKEN", "t2_furnace")
	point("t2_shrine_lamp", OPEN, LAMP, "t2_lamp")
	point("t2_shrine_case", LAMP, "CLUE_T2_SHRINE_CASE", _case)
	point("t2_shrine_cabinet", LAMP, "FLAG_T2_SHRINE_SECRET_ELIXIR", "t2_draught")
	point("t2_shrine_tea", [OPEN, "!" + WON], "FLAG_T2_SHRINE_TEA_SETTLED", guarded_meal("t2_shrine_tea", _tea_alarm))
	ask("t2_guards", "T2_S19", [["mo_heng", "隔门望向炉火", "打盹的两个是南宗学徒。得先让他们发不出声。"]],
		[["借炉火声掩护，绕到背后制住二人", complete.bind("FLAG_T2_APPRENTICES")],
		["与典韦一左一右抢上，击倒二人", complete.bind("FLAG_T2_APPRENTICES")]])
	ask("t2_furnace", "T2_S19", [["mo_heng", "循铜管看向火炉", "[EMOTE:!]这炉子在给前厅两尊杀戮铁傀蓄能！"]],
		[["扳断水闸，淬裂炉芯", _quench], ["拆下传力铜轴", _quench], ["暂且离开", ""]])
	ask("t2_lamp", "T2_S19", [["protagonist", "拂去蛛网", "灯油早已烧干了，底座却向左偏着。"]],
		[["旋正壁灯", complete.bind(LAMP, "墙后传来轻响，露出一条窄缝。")], ["松开手", ""]])
	ask("t2_draught", "T2_S19", [["wu_pu", "与苏清漪细辨瓶签", "玄阳壮骨丹、冰心通神丸……竟是暗司重金炼制的顶级秘药。"]],
		[["众人分服两味秘药（本季有效）", "t2_tonic"], ["暂不取用", ""]])
	say("t2_tonic", "T2_S19", [
		["dian_wei", "与赵云同试臂力", "好家伙，浑身使不完的劲！"],
		["su_qingyi", "与吴普相视点头", "四肢百骸暖意周流，提气也更轻快了。"],
	], complete.bind("FLAG_T2_SHRINE_SECRET_ELIXIR", "两味秘药已服下，本季交锋有效。药效可在行囊的丹药录中查看。"))


func _case() -> void:
	give("crossbow_string")
	Medicines.grant(state, "revival_powder")
	complete("CLUE_T2_SHRINE_CASE", "密匣里藏有玄铁连弩弦与九转还魂散一份。")


func _quench() -> void:
	flow.sound("SFX_HEAVY_STOMP")
	var words := "铁傀再也动不了了。" if has(WON) else "铁傀的护盾撑不住了。"
	discover("FLAG_T2_SHRINE_FURNACE_BROKEN", "墨衡　听，两声齿轮卡死的动静！" + words)


func _archive() -> void:
	point("t2_roster", OPEN, "CLUE_T2_ROSTER", "t2_roll")
	point("t2_red_ink", OPEN, "CLUE_T2_RED_INK", "t2_vermilion")
	point("t2_dispatch", ["CLUE_T2_ROSTER", "CLUE_T2_RED_INK"], "CLUE_T2_DISPATCH", _seize)
	sites.verbs("t2_dispatch", {WON: "拾取", TOUCHED: "再战"})
	say("t2_roll", "T2_S19", [
		["protagonist", "翻开建宁党锢抄没名册", "羽林郎将裴无咎，替党人直言，满门三十二口一夜惨遭屠戮……满朝清流竟噤若寒蝉，无人敢言！"],
	], complete.bind("CLUE_T2_ROSTER", "建宁党锢抄没名册已收入证物袋。"))
	say("t2_vermilion", "T2_S19", [
		["narrator", "阁主亲笔朱批", "汉室腐朽入骨，顾沉舟妄想以一剑救世，愚不可及！唯有借太平之火、瘟疫之乱、阉宦之贪，将这四百年朽木烧成白地，方能以铁血重铸新序！凡阻道者，无论清流旧友，一律诛之！——无咎"],
		["protagonist", "呼吸骤紧", "裴无咎……师父当年并肩守卫宫禁的羽林同袍！他不是为了钱财替十常侍当狗，他是想把整个大汉亲手烧干净！"],
	], complete.bind("CLUE_T2_RED_INK", "收好裴无咎的朱批手书。"))
	say("t2_seize", "T2_S19", [
		["protagonist", "伸手取下火漆信筒", "「十万火急，发往广宗」……"],
		["mo_heng", "铁闸轰然砸落·暗格火把齐亮", "[SHAKE:H][FLASH:RED]小心！铁闸落锁，有人来了！", "gate_chain"],
	], "t2_judge")
	var duel := _judge_duel()
	ask("t2_judge_again", "T2_S20", [
		["protagonist", "望向案头火漆急筒", "判官还守在这里，须得先破他的七星阵。"],
	], [["拔剑再战", duel], ["重听判官所言", "t2_judge"], ["再探秘窟", ""]])
	say("t2_judge", "T2_S20", [
		["t2_judge", "铜面下传出金属般的冷笑", "顾沉舟那老顽固养出来的两条小狼，居然真把长社火油、万盛药行和书院暗桩全掀了？可惜——阁主早已算准你们会摸进这座旧祠堂！"],
		["mo_heng", "盯紧两尊玄铁机关傀", "{machines}"],
		["su_qingyi", "指尖银芒大盛·眉宇澄澈", "十年前党锢害我全家、今日又在长社投毒断药！不管你们阁主有什么苦衷，拿天下百姓当柴薪的人——绝不姑息！"],
		["t2_judge", "双刺交叉·七处血红阵眼齐亮", "[SHAKE:H][FLASH:RED][FX:slash_arc]废话少说！南宗铁傀{stance}，毒刺绕后——结【七星绝杀阵】，把顾沉舟的徒弟永远留在地底下！"],
	], duel, {"encounter": JUDGE, "prelude_ms": 440}, _boss_words)


func _judge_duel() -> Callable:
	return fight(JUDGE, WON, _after_judge, {
		"fallback": sites.cell_for("t2_dart_tiles") + Vector2i.DOWN,
		"hint": "墨衡　先撤到前廊，站稳了再进正厅。",
		"unresolved": {
			"FLAG_T2_SHRINE_DARTS_OFF": "墨衡　前廊青砖上的小孔和那些箭槽，像是连在一处的。",
			"FLAG_T2_SHRINE_FURNACE_BROKEN": "墨衡　铁傀每动一步，西面就传来一阵闷响。去瞧瞧。",
			"FLAG_T2_SHRINE_LAMP": "墨衡　这祠里年深日久，有些地方却没沾上灰。再细看看。"
		}
	})


func _boss_words() -> Dictionary:
	var line := "呸！南宗那帮无耻叛徒，居然把守城机关改成了杀人铁傀！典韦、子龙，前排两个铁块头推不动，拿重戟破甲劈开他们！"
	if has("FLAG_T2_SHRINE_FURNACE_BROKEN"):
		line = "听那齿轮声！锻炉一断，前排两个铁块头脚下也松了，趁现在破阵！"
	return {"machines": line, "stance": "稳住阵脚" if has("FLAG_T2_SHRINE_FURNACE_BROKEN") else "【岿然不动】"}


func _seize() -> void:
	if has(WON):
		_take_dispatch()
	elif has(TOUCHED):
		go("t2_judge_again")
	else:
		mark(TOUCHED)
		go("t2_seize")


func _tea_alarm() -> void:
	# 即便曾从正案前撤退，这次交战也始于茶案。战后须回正案自行取筒。
	flags.erase(TOUCHED)
	go("t2_judge")


func _after_judge() -> void:
	flow.add_item("poison_five_venom")
	flow.toast("从判官身上收得五毒蚀骨露一份。")
	if has(TOUCHED):
		_take_dispatch()
	else:
		flow.save()
		if has("CLUE_T2_ROSTER") and has("CLUE_T2_RED_INK"):
			flow.bubble("墨衡　判官已倒，快回档案室取那只青铜信筒。")
		else:
			flow.bubble("墨衡　判官已倒，案头的几处卷宗还得瞧仔细了。")


func _take_dispatch() -> void:
	complete("CLUE_T2_DISPATCH", "收得发往广宗的火漆青铜急筒。先去前廊打开铁闸。")


func _lift() -> void:
	flow.sound("SFX_HEAVY_STOMP")
	discover(GATE, "墨衡　绞盘松了！回宗祠院里，拿我的密尺对一对竹片。")


func _cipher() -> void:
	ask("t2_wax", "T2_S21", [["protagonist", "拆去筒口火漆", "筒里是一束加密竹片，字句全对不上。"]],
		[["取出墨衡的九宫密尺", "t2_ruler"]])
	ask("t2_ruler", "T2_S21", [["mo_heng", "将密尺交给林昭", "竹片上的刻痕和密尺上的九宫纹，合在一处方能读。"]],
		[["将九宫纹对齐竹片刻痕，逐行读出密令", "t2_command"]])
	say("t2_command", "T2_S21", [
		["narrator", "广宗密令", "左丰已携伪证返抵洛阳，灵帝大怒——即刻降旨免去卢植北中郎将职，以槛车押解赴京下廷尉大牢论斩！朝廷改派西凉董卓星夜入冀接管北军！"],
		["narrator", "密令下半", "令广宗潜伏暗桩：张角病入膏肓，城破在即；待数万黄巾老弱降卒出降之日，暗中鼓动官军酷吏尽数坑杀！务必令天下血仇再无转圜之余地！"],
		["zhao_yun", "银枪顿裂青石·双目赤红", "[SHAKE:M]卢公一生清廉忠勇，竟要被阉宦构陷戴枷问斩？！还有广宗那数万被逼造反的老弱降卒——{neighbors}他们竟想全部坑杀？！", "SFX_HEAVY_STOMP"],
		["dian_wei", "双戟碰出火星", "狗娘养的阉宦和暗司！林兄弟，还等个屁！咱们这就杀回广宗，砸了那狗屁囚车、把卢公和百姓全救出来！"],
		["protagonist", "攥紧破译竹片·神色冷静", "砸囚车会害卢公背上谋反恶名，{letter}再加上皇甫嵩将军的声望，就能堂堂正正替卢公翻案！至于广宗城下的老弱降卒——无论官军酷吏怎么阻拦，这一趟我们非救不可！"],
	], complete.bind(DECODED), {}, _facts)


func _facts() -> Dictionary:
	return {
		"neighbors": "周仓大哥和那么多无辜庄稼汉，" if has("FLAG_T1_ZHOUCANG_TRUST") else "",
		"letter": "我们手里有左丰索贿与诬告的铁证，" if Evidence.owns(state, "ev_gz_zuofeng_letter") else "我们手中有暗司汇款残页，只要再搜到左丰的假账，",
	}


func _farewell() -> void:
	point("t2_north_gate", DECODED, "", _at_gate)
	sites.verbs("t2_north_gate", {DONE: "启程"})
	say("t2_parting", "T2_S22", [
		["t2_xun_yu", "递出保奏折与符节", "卢子干公乃天下儒林泰斗，彧已联合中原名士共保其清白！此符可助诸位一路换马疾驰，早日赶回广宗！"],
		["t2_guo_jia", "塞给林昭一只青色锦囊", "左丰小人易破，唯广宗城破后那场‘杀降风波’牵动朝廷法度，最是凶险。遇事不决时打开此囊，或可护你们杀出一条仁义生路。"],
		["xu_fu_t2", "青衫负卷·拱手长揖", "林兄、苏姑娘，徐福已听从肺腑之言拜入书院折节苦读！今日恕难同行，待他日洛阳风云际会，元直定以胸中九宫兵阵，再与诸位生死并肩！"],
	], _leave, {"captions": {"xu_fu_t2": {"title": "颍川学子 · 字元直"}}})


func _at_gate() -> void:
	if has(DONE):
		flow.season_prompt()
	else:
		go("t2_parting")


func _leave() -> void:
	if not has(DONE):
		prize(150)
		flow.toast("收好联名保奏书、通行符节与郭嘉的锦囊，修为 +150。", true)
	finish(DONE)


func can_open(item: String) -> bool:
	return item == BARREL and place == MAP and has(GATE) and not has(DECODED) and grounds.temple_court.has_point(position)


func status_line() -> String:
	return "宗祠前院 · 可拆急筒" if can_open(BARREL) else ""


func open_item(_item: String) -> void:
	go("t2_wax")


func barred(cell: Vector2i) -> String:
	if place != MAP:
		return ""
	if cell.y < grounds.temple_court.position.y and not has(OPEN):
		return "墨衡　石阶被封住了，看看殿里的陈设。"
	if grounds.vault.has_point(cell) and not has(LAMP):
		return "林昭　北墙没有通路。"
	if grounds.tiles.has_point(cell) and not grounds.safe_path.has_point(cell) and not has("FLAG_T2_SHRINE_DARTS_OFF"):
		return "墨衡　脚下有暗孔！小心看砖上的痕迹。"
	if has(WON) and not has(GATE) and cell.y >= grounds.tiles.end.y:
		return "墨衡　铁闸还没打开，绞盘在前廊。"
	return ""


func pending_matters(list: PackedStringArray) -> void:
	if has(LAMP) and (not has("CLUE_T2_SHRINE_CASE") or not has("FLAG_T2_SHRINE_SECRET_ELIXIR")):
		list.append("宗祠北面暗室")
	if has("FLAG_T2_APPRENTICES") and not has("FLAG_T2_SHRINE_FURNACE_BROKEN"):
		list.append("西偏厅炉火")


func guide() -> Array:
	if not has("CLUE_T2_OIL"):
		return ["", "回长社郊野，查探东营帐后遗下的物件", "changshe_outskirts"]
	if not has(FOUND):
		return ["t2_guo_jia", "携三件铁证回颍川书院，与荀彧、郭嘉会商"]
	if not has(OPEN):
		return ["", "查探城西宗祠，追查十年前的血案", MAP]
	var preparations := "" if has(WON) else flow.recon_note(JUDGE, "秘窟已备")
	var prefix := preparations + "\n" if not preparations.is_empty() else ""
	if has(TOUCHED) and not has(WON):
		return ["t2_dispatch", prefix + "整备后回档案室正案，夺取火漆急筒"]
	if not has("CLUE_T2_ROSTER") or not has("CLUE_T2_RED_INK"):
		var search := "探查秘窟，翻阅档案室案头的卷宗"
		if has("CLUE_T2_ROSTER"):
			search = "西案已查，再去东案看看"
		elif has("CLUE_T2_RED_INK"):
			search = "东案已查，再去西案看看"
		return ["", prefix + search]
	if not has("CLUE_T2_DISPATCH"):
		return ["t2_dispatch", prefix + "查看档案室正案上的青铜信筒"]
	if not has(GATE):
		return ["t2_iron_gate", "回前廊，打开铁闸"]
	if not has(DECODED):
		return ["", "回宗祠院中，在证物袋内拆开火漆青铜急筒"]
	if has(DONE):
		return ["t2_north_gate", "可回颍川书院北门启程，北返广宗"]
	return ["t2_north_gate", "于颍川北门与故人辞行，星夜北返广宗"]
