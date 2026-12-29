extends "res://story/acts/section.gd"
## 两场隐事不进任务表。近处的声响与旧门才是入口。
const Inventory = preload("res://menus/domain/inventory.gd")
const CLINIC := "FLAG_T4_CLINIC_SOLVED"
const RECOVERED := "FLAG_T4_THIEF_WON"
const NEEDLES := "imperial_needle_case"
const TUNE := "FLAG_T4_BALLAD"
const BEFORE := ["FLAG_T4_SHIA_JOINED", "!FLAG_T4_COUP"]
const EARSHOT := 8
## 影首出手和师姐回针由镜头层发起。吴普是受袭者，碰撞时才亮光、震动和响金铁声。
const NEEDLE_CLASH := [
	{"op": "screen_flash", "color": "white", "atMs": 195},
	{"op": "camera_shake", "strength": "medium", "atMs": 195},
	{"op": "sound", "key": "SFX_CLASH", "atMs": 195},
]


func install() -> void:
	point("t4_physician", BEFORE, CLINIC, _hear_physician)
	sites.verbs("t4_physician", {RECOVERED: "合验"})
	point("t4_clinic_door", BEFORE, "FLAG_T4_CLINIC_DOOR", _push)
	point("t4_clinic_thief", ["FLAG_T4_CLINIC_DOOR", "!FLAG_T4_COUP"], RECOVERED, "t4_clinic", Rect2i(-4, -3, 8, 7))
	point("t4_blind", BEFORE, TUNE, complete.bind("FLAG_T4_PAVILION_MET", "", "t4_strings"), Rect2i(-4, -4, 9, 9))
	sites.notice("t4_clinic_door", "", "cabinet_search", EARSHOT)
	sites.notice("t4_blind", "", "guqin_distant", EARSHOT)
	_clinic()
	_strings()


## 隐事只在闻声范围内给声景字幕。不会标注地点、人物或奖品。
func status_line() -> String:
	if place != "luoyang" or has("FLAG_T4_COUP") or not has("FLAG_T4_SHIA_JOINED"):
		return ""
	if not has("FLAG_T4_CLINIC_DOOR") and position.distance_squared_to(sites.cell_for("t4_clinic_door")) <= EARSHOT * EARSHOT:
		return "门内 · 翻箱倒柜声"
	if not has(TUNE) and position.distance_squared_to(sites.cell_for("t4_blind")) <= EARSHOT * EARSHOT:
		return "风里 · 隐约有筑声"
	return ""


func _hear_physician() -> void:
	if has(RECOVERED):
		go("t4_needle_case")
		return
	if not has("FLAG_T4_CLINIC_HEARD"):
		mark("FLAG_T4_CLINIC_HEARD")
		flow.save()
	flow.bubble("老医官　药坊里好像有人在翻东西，方才后门还在吱呀作响。")


func _push() -> void:
	flow.sound("SFX_CHEST_CLICK")
	discover("FLAG_T4_CLINIC_DOOR", "苏清漪　门虚掩着。药柜那边有人！")


func _clinic() -> void:
	say("t4_clinic", "T4_SIDE_03", [
		["t4_clinic_thief", "闻声跃上药柜", "[EMOTE:!]连太医署的破针灸谱也有游侠管闲事？这卷《分筋错骨破气针》专门用来克制你们正道大侠的护体玄甲，岂能留给太医老头！"],
		["su_qingyi", "柳眉倒竖·跨步挡在吴普身前", "[EMOTE:💢][SHAKE:L]医家针灸本为救死扶伤，落进暗司手里便成了害人凶器！把典籍留下！"],
		["wu_pu", "银芒扑面·苏清漪扬针相救", "小心暗器！", "", NEEDLE_CLASH],
	], fight("t4_side_imperial_clinic", RECOVERED, "t4_needle_case", {"retry": "t4_clinic_thief"}),
		{"encounter": "t4_side_imperial_clinic"})
	ask("t4_needle_case", "T4_SIDE_03", [
		["su_qingyi", "展平染有毒香的针谱", "这些旁注全对着护体玄甲的气机。宫变在即，他们所图为何？"],
	], [["要破禁军重甲防线", "t4_doctor_thanks"], ["只为盗走古书变卖", "t4_clinic_hint"]])
	ask("t4_clinic_hint", "T4_SIDE_03", [["wu_pu", "一指旁注", "若只为卖钱，何必在每一处都写下破甲的法子？"]],
		[["再查旁注", "t4_needle_case"], ["暂时合卷，稍后再来", _pause_inquiry]])
	say("t4_doctor_thanks", "T4_SIDE_03", [
		["wu_pu", "与苏清漪对看一眼", "果然。暗司想借此在宫变前破掉禁军重甲！"],
		["t4_physician", "捧起针匣", "苏姑娘，老夫将正本《分筋错骨银针》与祖传的太医银针匣托付给你。望你用它救人。"],
	], _entrust)


func _pause_inquiry() -> void:
	flow.save()
	flow.toast("针谱已夺回。宫门封闭前，可再找老医官合验旁注。")


## 先夺回针谱，再合验旁注。若战后续演时已持有针匣，不因穿在队友身上而再领一份。
func _entrust() -> void:
	if not has(RECOVERED) or has(CLINIC):
		flow.save()
		return
	teach("dispel_needle_wind", "su_qingyi")
	if not Inventory.new(flow.db).owns(state, NEEDLES):
		give(NEEDLES)
	complete(CLINIC, "苏清漪接过太医银针匣，习得分筋错骨银针。")


func _strings() -> void:
	say("t4_strings", "T4_SIDE_04", [
		["t4_music_enemy", "黑影自枯树跃下", "[SHAKE:M]老瞎子！当年你写诗痛骂宦官祸国，躲在这破亭子里弹了十年烂筑，今日还不闭嘴？！"],
		["t4_blind", "十指猛扫铜弦·朗声高吟", "[FLASH:GOLD][SHAKE:M]风萧萧兮易水寒，壮士一去兮不复还！燕赵尚有热血流，岂畏阉竖鼠辈刀？", "guqin_distant"],
		["protagonist", "与史阿同时拔剑", "[SHAKE:M]前辈莫惊！燕赵后辈剑客在此，请前辈击筑助威！", "SFX_SWORD_DRAW"],
		["t4_music_enemy", "挥刀扑上", "[FX:slash_arc][SHAKE:H]动手！"],
	], fight("t4_side_jingke_pavilion", "FLAG_T4_PAVILION_WON", "t4_ode", {"retry": "t4_blind"}),
		{"encounter": "t4_side_jingke_pavilion"})
	say("t4_ode", "T4_SIDE_04", [
		["t4_blind", "抚过染血琴弦·含泪大笑", "好！原来这乱世里，燕赵慷慨悲歌之气还没绝！这曲能震荡士气、令整列将士战意暴涨的【燕赵悲歌阵】乐谱，老朽传给你们了——让它响彻洛阳和长安吧！"],
	], _gift)


func _gift() -> void:
	if not has(TUNE):
		Rewards.bond_all(state, 6)
	complete(TUNE, "传下燕赵悲歌阵，全队羁绊 +6。")
