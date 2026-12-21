@tool
extends RefCounted
## 角色专属兵器。主将和同装束的士卒共用常规图集，异形武器及持弓时再查本表。
const ARMS := "heroic_arms"
const BOWS := "bows_and_lances"
const BASE := {"t2_qiyue": 0, "t7_fanchou": 4, "t3_hanzhong": 8, "t6_huben_spirit": 12}
const ARCHERS := {"t6_ganning": 0, "t5_rider_1": 4, "t5_rider_2": 4}
const REST := {"t7_fanchou": 12, "t2_qiyue": 14}


static func standing(sheets, key: String, gesture: bool) -> Texture2D:
	var phase := 1 if gesture else 0
	if key in BASE:
		return sheets.tile(ARMS, int(BASE[key]) + phase)
	if key == "yellow_lance":
		return sheets.tile(BOWS, 8 + phase)
	return null


static func pose(sheets, key: String, phase: int) -> Texture2D:
	if phase < 2:
		if key in BASE:
			return sheets.tile(ARMS, int(BASE[key]) + 2 + phase)
		if key == "yellow_lance":
			return sheets.tile(BOWS, 10 + phase)
	elif key in REST:
		return sheets.tile(BOWS, int(REST[key]) + phase - 2)
	return null


static func skill(sheets, person: String, skill_id: String, phase: int) -> Texture2D:
	if skill_id != "twin_volley" or not person in ARCHERS or phase not in [0, 1]:
		return null
	# 拉弓与离弦分别落在蓄势和箭矢起飞拍。人物配刀仍用于其他攻击。
	return sheets.tile(BOWS, int(ARCHERS[person]) + (1 if phase == 0 else 3))
