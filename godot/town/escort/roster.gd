extends RefCounted
## 只读剧情许可。序号同时是美术图集的角色槽，不随迎接顺序和离队变化。
const Grid = preload("res://world/grid.gd")
const STUDENTS := [
	"FLAG_T5_STUDENT_ONE", "FLAG_T5_STUDENT_TWO", "FLAG_T5_STUDENT_THREE"
]
const GUEST := 3
const FATHER := 4
const DAUGHTER := 5
const PRISONER := 6
const ZHOU := 7
const ELDER := 8
const CHILD := 9
const CAO := 10
const MOTHER := 11
## 新加入者依这张表的次序补到队尾，已随行者保持原来的位置。母女同时出发时母亲在前。
const ORDER := {
	"guangzong_front": [PRISONER, ZHOU, ELDER, CHILD],
	"luoyang": [0, 1, 2, FATHER, DAUGHTER, CAO],
	"chenliu_bridge": [CAO],
	"luoyang_ruins": [MOTHER, CHILD, ELDER],
	"changan": [GUEST, FATHER, DAUGHTER]
}
const CAI_IN_LUOYANG := {
	FATHER: {"id":"t4_cai_yong", "name":"蔡邕", "fallback":15, "height":1.66, "pace":147.0},
	DAUGHTER: {"id":"t4_cai_girl", "name":"蔡文姬", "fallback":4, "height":1.39, "pace":156.0}
}
const BURNING_CITY := {
	ELDER: {"id":"t6_elder", "name":"避火老妪", "fallback":2, "height":1.49, "pace":141.0},
	CHILD: {"id":"t6_little_girl", "name":"避火女童", "fallback":4, "height":1.12, "pace":155.0}
}
const ROLES := [
	{"id":"t5_student_one", "name":"太学生", "fallback":5, "height":1.68, "pace":158.0},
	{"id":"t5_student_two", "name":"受伤的学子", "fallback":14, "height":1.61, "pace":150.0},
	{"id":"t5_student_three", "name":"捧简的学生", "fallback":5, "height":1.65, "pace":164.0},
	{"id":"t7_guest", "name":"披斗篷的女子", "fallback":11, "height":1.65, "pace":161.0},
	{"id":"t7_cai_yong", "name":"蔡邕", "fallback":15, "height":1.65, "pace":147.0},
	{"id":"t7_wenji", "name":"蔡文姬", "fallback":11, "height":1.60, "pace":154.0},
	{"id":"t3_prisoner", "name":"左丰亲信", "fallback":6, "height":1.68, "pace":147.0},
	{"id":"t3_zhou", "name":"周仓", "fallback":20, "height":1.84, "pace":164.0},
	{"id":"t3_refugee_grandma", "name":"避乱老妪", "fallback":2, "height":1.49, "pace":142.0},
	{"id":"t3_refugee_child", "name":"避乱女童", "fallback":4, "height":1.12, "pace":157.0},
	{"id":"t5_cao", "name":"曹操", "fallback":5, "height":1.66, "pace":161.0},
	{"id":"t6_family", "name":"避火妇人", "fallback":1, "height":1.61, "pace":153.0}
]


## 父女两次同行沿用同一图集槽。视图里的来源和身高随当地相遇时的人物而定。
static func role(map_id: String, slot: int) -> Dictionary:
	if map_id == "luoyang" and CAI_IN_LUOYANG.has(slot):
		return CAI_IN_LUOYANG[slot]
	if map_id == "luoyang_ruins" and BURNING_CITY.has(slot):
		return BURNING_CITY[slot]
	return ROLES[slot]


static func present(map_id: String, state: Dictionary) -> int:
	var flags: Dictionary = state.get("worldFlags", {})
	var season: String = state.get("currentSeason", "")
	var mask := 0
	if map_id == "guangzong_front" and season == "T3":
		return _front(flags)
	if map_id == "luoyang" and season == "T4":
		if flags.get("FLAG_T4_CAI_ESCORT", false) and not flags.get("FLAG_T4_CAI_GALLERY", false) \
				and not flags.get("FLAG_T4_CAI_MET", false):
			return (1 << FATHER) | (1 << DAUGHTER)
		return 0
	if map_id in ["luoyang", "chenliu_bridge"] and season == "T5":
		return _flight(flags, map_id)
	if map_id == "luoyang_ruins" and season == "T6":
		if flags.get("FLAG_T6_FAMILY_ESCORT", false) and not flags.get("FLAG_T6_FAMILY_AID", false):
			mask |= (1 << MOTHER) | (1 << CHILD)
		if flags.get("FLAG_T6_ELDER_ESCORT", false) and not flags.get("FLAG_T6_ELDER_AID", false):
			mask |= 1 << ELDER
		return mask
	if map_id == "changan" and season == "T7" and not flags.get("FLAG_T7_GATE_ALERT", false):
		if flags.get("FLAG_T7_ESCORT_GUEST", false) and not flags.get("FLAG_T7_GUEST_LEFT", false):
			mask |= 1 << GUEST
		# 从灯下扶起蔡公便同行，文姬在外街，必须等牢外追兵退去。
		if flags.get("FLAG_T7_CAI_ESCORT", false) and not flags.get("FLAG_T7_JAIL_DONE", false) \
				and not flags.get("FLAG_CAIYONG_SAVED", false):
			mask |= 1 << FATHER
			if flags.get("FLAG_T7_JAIL_BROKEN", false):
				mask |= 1 << DAUGHTER
	return mask


static func _flight(flags: Dictionary, map_id: String) -> int:
	if flags.get("FLAG_T5_ESCORT_CAO", false):
		if flags.get("FLAG_T5_CAO_CROSSING", false) or flags.get("FLAG_T5_CAO_CROSSED", false) \
				or flags.get("FLAG_T5_ZHANGLIAO_DOWN", false):
			return 0
		return 1 << CAO
	var students := 0
	if map_id == "luoyang" and not flags.get("FLAG_T5_GAOSHUN_MET", false):
		for index in STUDENTS.size():
			if flags.get(STUDENTS[index], false):
				students |= 1 << index
	return students


static func _front(flags: Dictionary) -> int:
	if flags.get("FLAG_T3_PRISONER_BOUND", false) and not flags.get("FLAG_T3_PRISONER_HANDED", false) \
			and not flags.get("FLAG_LUZHI_CLEARED", false):
		return 1 << PRISONER
	if flags.get("FLAG_T3_ESCORT_ARRIVED", false) or flags.get("FLAG_YELLOW_TURBAN_MERCY", false) \
			or flags.get("FLAG_T3_GUANGZONG_DONE", false):
		return 0
	if flags.get("FLAG_T3_WANG_ROUTED", false) or flags.get("FLAG_T3_KIN_ESCORT", false):
		return (1 << ZHOU) | (1 << ELDER) | (1 << CHILD)
	return 0


## 太行山道的过石窄口与火场棚前优先纵列通过，老小与领行者间隔保持在一格内。
static func gap(slot: int) -> float:
	return Grid.TILE * (0.95 if slot in [ZHOU, ELDER, CHILD, MOTHER] else 1.12)
