extends RefCounted
## 行脚图只展示已经得知的去处。剧情过场由宿主落在下一幕入口，玩家自选的行程才看此表。
## 有过足迹的地区即使临时封路亦可回看。过时节的旧现场保留档案，不再重演。

const ROUTES := {
	"T2": {
		"changshe_outskirts": "",
		"yingchuan_academy": "FLAG_T2_BOCAI_DEFEATED",
		"changshe_market": "FLAG_T2_ACADEMY_SOLVED",
		"jiwu_valley": "FLAG_T2_ACADEMY_SOLVED",
		"herb_valley": "FLAG_T2_HERB_REQUEST",
		"yingchuan_shrine": "FLAG_T2_SHRINE_FOUND",
	},
	"T3": {"guangzong_front": "", "wancheng": "FLAG_T3_GUANGZONG_DONE"},
	"T4": {"luoyang": "", "yingchuan_court": "FLAG_T4_COURT_NEWS", "beihai": "FLAG_XUSHU_FREE"},
	"T5": {"luoyang": "", "chenliu_bridge": "FLAG_T5_ESCORT_CAO"},
	"T6": {"suanzao": "", "yangren": "FLAG_T6_ALLIANCE_DONE",
		"luoyang_ruins": "FLAG_T6_YANGREN_DONE", "hangu": "FLAG_T6_RUINS_DONE"},
	"T7": {"changan": "", "meiwu": "FLAG_T7_BANQUET_DONE"},
}
# 锁定点、解封点及告知玩家的缘由。前置与目的地互不循环。
const LOCKS := {
	"yingchuan_academy": [["FLAG_T2_ACADEMY_ALERT", "FLAG_T2_ACADEMY_SOLVED", "书院四门落锁，先查清窃书案。"]],
	"changshe_market": [
		["FLAG_T2_STREET_CLEAR", "FLAG_T2_PAVILION", "那位白衣少年还在东门外凉亭等你。"],
		["FLAG_T2_PAVILION", "FLAG_T2_XUSHU_AWAKENED", "徐福还在等你同访农家。"],
		["FLAG_T2_MEDICINE_LOADED", "FLAG_T2_MEDICINE_RETURN", "车上的药材还没送到疫棚。"],
		["FLAG_T2_HERB_LOCK", "FLAG_T2_MEDICINE_RETURN", "药行之事尚未了结，疫棚的乡亲还等着药。"],
		["FLAG_T2_PLAGUE_CURED", "FLAG_T2_QINGYI_TRUTH", "雨下得正急，先去看看师姐。"],
	],
	"jiwu_valley": [["FLAG_T2_TRAPS_STARTED", "FLAG_T2_PURSUIT_WON", "山道已被追兵堵住。"]],
	"yingchuan_shrine": [
		["FLAG_T2_SHRINE_OPEN", "CLUE_T2_DISPATCH", "宗祠深处还藏着暗司的秘密。"],
		["CLUE_T2_DISPATCH", "FLAG_T2_DECODED", "先查清铜筒中的急令。"],
	],
	"yingchuan_court": [["FLAG_T4_EXECUTION_DOWN", "FLAG_T4_COURT_DONE", "先解开徐庶的镣铐。"]],
	"chenliu_bridge": [["FLAG_T5_BRIDGE_READY", "FLAG_T5_BRIDGE_BROKEN", "西凉追骑未断，不能弃桥。"]],
	"luoyang_ruins": [
		["FLAG_T6_FAMILY_ESCORT", "FLAG_T6_FAMILY_AID", "先护送母女到青囊医棚。"],
		["FLAG_T6_ELDER_ESCORT", "FLAG_T6_ELDER_AID", "老人还没安置下来，先送她进棚。"],
	],
	"meiwu": [["FLAG_T7_MEIWU_ENTERED", "FLAG_T7_MASTER_RESCUED", "师父尚在坞中。"]],
	"changan": [
		["FLAG_T7_AID_CAI", "FLAG_T7_JAIL_DONE", "蔡公父女尚未出城。"],
		["FLAG_T7_GATE_ALERT", "FLAG_T7_COMPLETED", "凉州铁骑兵临城下，朱雀门不可失守。"],
	],
}


static func visible(state: Dictionary, target_id: String) -> bool:
	if state.currentSeason not in ROUTES:
		return true
	if target_id == state.currentMapId or state.get("exploration", {}).has(target_id):
		return true
	var places: Dictionary = ROUTES[state.currentSeason]
	if not places.has(target_id):
		return false
	var gate: String = places[target_id]
	return gate.is_empty() or state.worldFlags.get(gate, false)


static func restricted_reason(state: Dictionary, target_id: String) -> String:
	if state.currentSeason not in ROUTES or target_id == state.currentMapId:
		return ""
	if target_id not in ROUTES[state.currentSeason]:
		return "山河路远，今朝另有去处。"
	if not visible(state, target_id):
		return "此地音讯尚未传来。"
	var flags: Dictionary = state.worldFlags
	if state.currentSeason == "T4" and flags.get("FLAG_T4_COUP", false):
		return "宫变已起，洛阳城门紧闭。"
	if state.currentSeason == "T5" and flags.get("FLAG_T5_BRIDGE_BROKEN", false):
		return "官道石桥已断，回洛阳的路不通了。"
	for gate in LOCKS.get(state.currentMapId, []):
		if flags.get(gate[0], false) and not flags.get(gate[1], false):
			return gate[2]
	# 只约束已经接下的送行。早先已在郿坞的行程仍能回城，城门告急后不追问旧事。
	if state.currentSeason == "T7" and state.currentMapId == "changan" and target_id == "meiwu" \
			and flags.get("FLAG_T7_ESCORT_GUEST", false) and not flags.get("FLAG_T7_GUEST_LEFT", false) \
			and not flags.get("FLAG_T7_GATE_ALERT", false):
		return "已应下西坊女子的请求，先送她到西门。"
	return ""
