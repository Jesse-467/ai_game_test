extends "res://direction/shots/vignettes/acting.gd"
## 后六幕的非交锋群像。所有走位以同场演员为参照，脚点、遮挡和合法步幅交给舞台。
## 台词中的声画标记仍由 Metadata 执行，纸张与器物细节由对白层展示。

const Yingchuan = preload("res://direction/shots/vignettes/yingchuan.gd")
const Guangzong = preload("res://direction/shots/vignettes/guangzong.gd")
const Luoyang = preload("res://direction/shots/vignettes/luoyang.gd")
const Curfew = preload("res://direction/shots/vignettes/curfew.gd")
const Coalition = preload("res://direction/shots/vignettes/coalition.gd")
const Changan = preload("res://direction/shots/vignettes/changan.gd")

## 第一位随玩家实际脚点，第二位通常为对面人物。受助者与交谈对象可能尚未正式同行。
## 共用问句由 Layouts 按案场登记。战前和客栈饯行宴有独立镜头。
const HEALERS := [PLAYER, "t2_hua_tuo", SU, WU]
const PAIR := [PLAYER, SU]
const ACADEMY := [PLAYER, XUN, GUO, SU]
const ARCHIVE := [PLAYER, AMU, GUO, XUN, SU, MO]
const WINE := [PLAYER, DIAN, MO]
const FARM := [PLAYER, "t2_father", "t2_mother", SU, "xu_fu_t2"]
const INQUEST := [PLAYER, "t3_huangfu", "t3_envoy", MO]
const SURRENDER := [PLAYER, ZHOU, "t3_wang_ku", ZHAO]
const SCHOOL := [PLAYER, "t4_wang_yue", SHI]
const REVIEW := [PLAYER, MAGISTRATE, SU]
const FREIGHT := [PLAYER, MERCHANT, ZHAO, MO]
const QUESTIONERS := {
	"T2_S05": AMU, "T3_S03": "t3_envoy", "T4_S03": MAGISTRATE, "T6_S00": MERCHANT, "T6_S04": SUN,
}
const FIRELIGHT := [PLAYER, ZHAO]
const CAUTION := [PLAYER, SUN, SU, WU, MO]
const WOUNDED := [PLAYER, GAO, "t6_veteran", SU, WU]
const REUNITED := [PLAYER, MASTER, SU, MO]
const FAMILY := [PLAYER, MASTER, SU]
const ROLES := {
	"T2_MEET_CAO": [PLAYER, CAO, ZHAO, MO, SU],
	"T2_BOCAI_AFTER": [PLAYER, CAO],
	"T2_MAP_REQUEST": [PLAYER, CAO], "T2_MAP_RETURN": [PLAYER, CAO],
	"T2_ACADEMY": [PLAYER, XUN, GUO, SU, "t2_steward"],
	"T2_EXAMINE_AMU": [PLAYER, AMU], "T2_WATCH_HAND": [PLAYER, AMU],
	"T2_EXAMINE_ZHOU": [PLAYER, "t2_zhou_sheng"],
	"T2_EXAMINE_CHEN": [PLAYER, "t2_chen_bo"], "T2_DUTY_BOOK": [PLAYER, "t2_chen_bo"],
	"T2_ARCHIVE_ANSWER1": ARCHIVE, "T2_ARCHIVE_ANSWER2": ARCHIVE, "T2_ARCHIVE_ANSWER3": ARCHIVE,
	"T2_CONCLAVE": ACADEMY, "T2_SHRINE_RIGHT": ACADEMY, "T2_SHRINE_WRONG": ACADEMY,
	"T2_TALK_XU": [PLAYER, "xu_fu_t2", SU],
	"T2_FARM": FARM, "T2_PROTECTION": FARM, "T2_REFLECTION": FARM,
	"T2_MEET_DIAN": WINE, "T2_OFFER_WINE": WINE, "T2_TOAST": WINE, "T2_ARM_WRESTLE": WINE,
	"T2_GONG": [PLAYER, MO, DIAN, ZHAO],
	"T2_HUNTER": [PLAYER, "t2_hunter", DIAN, ZHAO],
	"T2_JOIN_DIAN": [PLAYER, DIAN, SU, ZHAO, MO],
	"T2_PLAGUE": HEALERS, "T2_HERBS": HEALERS,
	"T2_HOARD": [PLAYER, DIAN, SU], "T2_LEDGER": [PLAYER, MO],
	"T2_LOAD_CART": [PLAYER, ZHAO, DIAN], "T2_DRUG_RESTORED": [PLAYER, ZHAO, DIAN],
	"T2_HEALER": [PLAYER, "t2_hua_tuo", SU, WU, MO, ZHAO, DIAN],
	"T2_EAST_SHED": PAIR, "T2_LAST_LETTER": PAIR, "T2_CONFESS": PAIR, "T2_STEADY": PAIR,
	"T2_DRAUGHT": [PLAYER, WU, SU], "T2_TONIC": [PLAYER, DIAN, ZHAO, SU, WU],
	"T2_SEIZE": [PLAYER, MO],
	"T2_PARTING": [PLAYER, XUN, GUO, SU, "xu_fu_t2"],
	"T3_LU": [PLAYER, LU, DIAN, ZHAO, SU, MO, WU],
	"T3_SCRIBE": [PLAYER, "t3_scribe"], "T3_URGENT": [PLAYER, "report_scout"],
	"T3_LAWSUIT": INQUEST, "T3_REPLY_1": INQUEST, "T3_GENTRY": INQUEST,
	"T3_REPLY_2": INQUEST, "T3_REPLY_3": INQUEST,
	"T3_FALL": SURRENDER, "T3_WANG": SURRENDER, "T3_LIMITED": SURRENDER,
	"T3_THANKS": [PLAYER, "t3_zhang", ZHOU],
	"T3_SWORN": [PLAYER, ZHOU, DIAN],
	"T3_FARE_ZHOU": [PLAYER, ZHOU],
	"T3_DEPART_ZHOU": [PLAYER, ZHOU, SU],
	"T3_WRESTLE": [PLAYER, DIAN, ZHOU, MO],
	"T3_SUN": [PLAYER, SUN, ZHAO], "T3_SUN_GIFT": [PLAYER, SUN],
	"T3_SCALE": [PLAYER, SUN, ZHAO],
	"T3_VOW": [PLAYER, ZHAO, MO, DIAN, SU, WU],
	"T4_SWORD_SCHOOL": SCHOOL, "T4_DUEL_WON": SCHOOL,
	"T4_BANDAGE": [PLAYER, XIAO, SU], "T4_TOGETHER": [PLAYER, XIAO, SU, SHI],
	"T4_MUSIC": [PLAYER, "t4_cai_yong", "t4_cai_girl"],
	"T4_LETTER": [PLAYER, "t4_letter", SU],
	"T4_SENTENCE": [PLAYER, GUO, XIAO],
	"T4_REVIEW_HINT": REVIEW, "T4_SEAL_REVIEW": REVIEW,
	"T4_GENTRY_REVIEW": [PLAYER, MAGISTRATE, SU, XUN],
	"T4_CHOOSE": [PLAYER, SU, XU], "T4_FORBEAR": [PLAYER, SU, XU],
	"T4_CHAIN": [PLAYER, XU, SU], "T4_XU_VOW": [PLAYER, XU, SU],
	"T4_BEIHAI": [PLAYER, ARCHER], "T4_COURSE": [PLAYER, "t4_desk", ARCHER],
	"T4_POST": [PLAYER, XIAO], "T4_DISGUISE": [PLAYER, XIAO],
	"T4_SWITCH": [PLAYER, XIAO], "T4_CHECK_SEAL": [PLAYER, XIAO],
	"T4_APPROACH_PALACE": [PLAYER, "t4_palace", SHI], "T4_COUP": [PLAYER, "t4_palace", XIAO],
	"T4_FEIGONG": [PLAYER, MO], "T4_ARCHER_VOW": [PLAYER, ARCHER],
	"T4_NEEDLE_CASE": [PLAYER, SU, WU], "T4_CLINIC_HINT": [PLAYER, WU, SU],
	"T4_DOCTOR_THANKS": [PLAYER, "t4_physician", SU, WU],
	"T4_MIASMA": [PLAYER, PEI, SHI], "T4_SUNRISE": [PLAYER, MO, XIAO],
	"T5_LU": [PLAYER, LU, "t5_dong", "t4_cai_yong", "t5_household"],
	# 还剑时让母女留在林昭身后同侧，赵云仍守着两人。
	"T5_SOLDIER": [PLAYER, GAO, ZHAO, "t5_daughter", XIAO, "t5_mother"],
	"T5_MARK": [PLAYER, XIAO], "T5_CLIMB": [PLAYER, MO, XIAO],
	"T5_TALK": [PLAYER, XIAO, "t5_li_ru", PEI],
	"T5_FLEE": [PLAYER, XIAO, "t5_envoy"],
	"T5_OLD_FRIEND": [PLAYER, CAO, ZHAO],
	"T5_REUNION": [PLAYER, CAO, ZHAO],
	"T5_SNOW": [PLAYER, SHI, MO, "t5_cao"],
	"T5_FEAST": [PLAYER, CAO, ZHAO],
	"T6_LISTEN": [PLAYER, "t6_yuan_shao", "t6_zhang_miao", ZHAO],
	"T6_CAO": [PLAYER, CAO, "t6_yuan_shao", ZHAO, "t6_zhang_miao"],
	"T6_SIGN_HINT": FREIGHT, "T6_COST_HINT": FREIGHT, "T6_RECOVER_GRAIN": FREIGHT,
	"T6_DELIVER_GRAIN": [PLAYER, SUN], "T6_WENTAI": [PLAYER, SUN, ZHAO],
	"T6_ALARM": [PLAYER, SUN, ZHAO], "T6_ASSAULT": [PLAYER, SUN, ZHAO],
	"T6_HOLDOUT": [PLAYER, SUN, ZHAO],
	"T6_MERCY": WOUNDED,
	"T6_WRAP": [PLAYER, "t6_veteran", SU, WU],
	"T6_PROMISE": WOUNDED,
	"T6_RUBBLE": [PLAYER, SU, MO, WU],
	"T6_SHELTER_CHILD": [PLAYER, SU, SHELTER_CHILD, SHELTER_MOTHER],
	"T6_SHELTER_ELDER": [PLAYER, WU, SHELTER_ELDER],
	"T6_BOOKS": [PLAYER, MO],
	"T6_REFUGEES": [PLAYER, "t6_survivor", SU, ZHAO],
	"T6_JADE_SEAL": CAUTION, "T6_SOUTH": CAUTION, "T6_NO_WARNING": CAUTION,
	"T6_REPLY_1": CAUTION, "T6_REPLY_2": CAUTION, "T6_REPLY_3": CAUTION,
	"T6_FIRELIGHT": FIRELIGHT, "T6_CHOICE": FIRELIGHT,
	"T6_OATH": FIRELIGHT, "T6_FAREWELL": FIRELIGHT,
	"T6_GAN_AFTER": [PLAYER, "t6_ganning"],
	"T6_SOUL_PRIZE": [PLAYER, SWORD_SPIRIT], "T6_BANNER": [PLAYER, HAN_GUARD, MO],
	"T7_WARY": [PLAYER, "t7_jiaxu_tea"], "T7_JIA": [PLAYER, "t7_jiaxu_tea"],
	"T7_PLAN": [PLAYER, "t7_wang_yun", XIAO],
	"T7_GUEST": [PLAYER, "t7_guest"], "T7_GUEST_EXIT": [PLAYER, "t7_guest"],
	"T7_DARKNESS": [PLAYER, XIAO], "T7_CELLDOOR": PAIR,
	"T7_CROSSBOW": [PLAYER, MO], "T7_STOP_BOLTS": [PLAYER, MO],
	"T7_VAULT": [PLAYER, WU],
	"T7_WORKERS": [PLAYER, "t7_workers", XIAO],
	"T7_LAST_WORDS": [PLAYER, PEI, SU, MO],
	"T7_RESCUE_MASTER": REUNITED, "T7_EMBRACE": REUNITED,
	"T7_REVOLUTION": [PLAYER, "t7_announcer"],
	"T7_PLEA": [PLAYER, "t7_wenji", SU], "T7_AGREE": [PLAYER, "t7_wenji", SU],
	"T7_DECLINE": [PLAYER, SHI, "t7_wenji", SU],
	"T7_PRISON_CLOTHES": [PLAYER, XIAO], "T7_SUBSTITUTE": [PLAYER, XIAO],
	"T7_MANUSCRIPT": [PLAYER, "t7_cai_yong"],
	"T7_SEND": [PLAYER, "t7_wenji", "t7_cai_yong"],
	"T7_CALL": [PLAYER, "t7_gate_call", SHI, "t7_boy", MASTER],
	"T7_REPLY": [PLAYER, GAO, "t7_ironguard", MASTER],
	"T7_MENTOR": [PLAYER, MASTER], "T7_DEFENDERS": [PLAYER, XU],
	"T7_DAWN": FAMILY, "T7_PATH_GUHONG": FAMILY, "T7_PATH_QUNXIONG": FAMILY, "T7_PATH_CANYANG": FAMILY,
}


static func cast_for(part: String, flags: Dictionary) -> Array[String]:
	var company: Array[String] = []
	if not ROLES.has(part) or not _present(part, flags):
		return company
	company.assign(ROLES[part])
	if part == "T5_SNOW" and flags.get("FLAG_XUSHU_FREE", false):
		company[1] = XU
	if part == "T3_VOW" and flags.get("FLAG_T3_ZHOUCANG_JOINED", false):
		company.append(ZHOU)
	if (part in ["T5_FEAST", "T6_BOOKS"] or ROLES[part] == CAUTION) and flags.get("FLAG_XUSHU_FREE", false):
		company.append(XU)
	if part == "T6_SHELTER_CHILD" and _elder_waiting(flags):
		company.append(WU)
		company.append(SHELTER_ELDER)
	if part == "T6_REFUGEES" and flags.get("FLAG_T6_ELDER_AID", false):
		company.append(SHELTER_ELDER)
	if part == "T6_BANNER":
		company.append(XU if flags.get("FLAG_XUSHU_FREE", false) else SHI)
		company.append_array(HAN_FILES)
	# 在酒库提前交锋时，玄铁门仍关着，师父不能出现在门外。
	if part == "T7_LAST_WORDS" and flags.get("FLAG_T7_CELL_OPEN", false):
		company.append(MASTER)
	return company


static func _elder_waiting(flags: Dictionary) -> bool:
	return flags.get("FLAG_T6_ELDER_ESCORT", false) and not flags.get("FLAG_T6_ELDER_AID", false)


static func _present(part: String, flags: Dictionary) -> bool:
	match part:
		"T3_SWORN":
			return flags.get("FLAG_T1_ZHOUCANG_TRUST", false) and flags.get("FLAG_YELLOW_TURBAN_MERCY", false)
		"T3_FARE_ZHOU":
			return flags.get("FLAG_YELLOW_TURBAN_MERCY", false) and not flags.get("FLAG_T1_ZHOUCANG_TRUST", false)
		"T3_WRESTLE":
			return flags.get("FLAG_T3_ZHOUCANG_JOINED", false)
		"T4_CHAIN", "T4_XU_VOW":
			return flags.get("FLAG_T4_EXECUTION_DOWN", false)
		"T4_CHOOSE", "T4_FORBEAR":
			return flags.get("FLAG_T4_COURT_REACHED", false) and not flags.get("FLAG_T4_EXECUTION_DOWN", false)
		"T4_MIASMA":
			return flags.get("FLAG_T4_PEIWUJIU_MET", false)
		"T4_BEIHAI", "T4_COURSE", "T4_POST", "T4_DISGUISE", "T4_SWITCH", "T4_CHECK_SEAL":
			return flags.get("FLAG_XUSHU_FREE", false) and not flags.get("FLAG_T4_COUP", false)
		"T4_ARCHER_VOW":
			return flags.get("FLAG_T4_TAISHICI_JOINED", false)
		"T4_NEEDLE_CASE", "T4_CLINIC_HINT", "T4_DOCTOR_THANKS":
			return flags.get("FLAG_T4_THIEF_WON", false) and not flags.get("FLAG_T4_CLINIC_SOLVED", false)
		"T5_LU":
			return flags.get("FLAG_LUZHI_CLEARED", false)
		"T5_SNOW":
			return flags.get("FLAG_T5_ESCORT_CAO", false) and not flags.get("FLAG_T5_CAO_CROSSED", false)
		"T6_MERCY":
			return flags.get("FLAG_T6_GAOSHUN_DOWN", false)
		"T6_SHELTER_CHILD":
			return flags.get("FLAG_T6_FAMILY_ESCORT", false) and not flags.get("FLAG_T6_FAMILY_AID", false)
		"T6_SHELTER_ELDER":
			return _elder_waiting(flags)
		"T6_FIRELIGHT", "T6_CHOICE", "T6_OATH", "T6_FAREWELL":
			return not flags.get("FLAG_T6_ZHAOYUN_LEFT", false)
		"T6_GAN_AFTER":
			return flags.get("FLAG_T6_GANNING_BOND", false)
		"T6_SOUL_PRIZE":
			return flags.get("FLAG_T6_SWORD_SOUL", false) and not flags.get("FLAG_T6_SWORD_GIFT", false)
		"T6_BANNER":
			return flags.get("FLAG_T6_HAN_VAULT_WON", false) and not flags.get("FLAG_T6_BANNER_READ", false)
		"T7_GUEST_EXIT":
			return flags.get("FLAG_T7_ESCORT_GUEST", false) and not flags.get("FLAG_T7_GUEST_LEFT", false)
		"T7_RESCUE_MASTER", "T7_EMBRACE":
			return flags.get("FLAG_T7_CELL_OPEN", false) and flags.get("FLAG_T7_PEI_DEFEATED", false)
		"T7_LAST_WORDS":
			return flags.get("FLAG_T7_PEI_DEFEATED", false)
		"T7_DEFENDERS":
			return flags.get("FLAG_XUSHU_FREE", false)
		"T7_DAWN", "T7_PATH_GUHONG", "T7_PATH_QUNXIONG", "T7_PATH_CANYANG":
			return flags.get("FLAG_CHANGAN_SAVED", false) and flags.get("FLAG_T7_MASTER_RESCUED", false)
		"T7_REPLY":
			# 入队旗标在还诺对白结束才写入。此处只能按两次相识的实际结果决定是否出镜。
			return flags.get("FLAG_T5_GAOSHUN_MET", false) and flags.get("FLAG_T6_GAOSHUN_MERCY", false)
	return true


static func record(t: Timeline, step: Dictionary, flags: Dictionary, entering: bool) -> void:
	if not String(step.get("encounter_id", "")).is_empty():
		return
	if _hearing(t, step, entering):
		return
	var part := String(step.get("scene_part", ""))
	var actors := cast_for(part, flags)
	if actors.is_empty():
		return
	var beat := int(step.get("beat", 0))
	if entering and part != "T5_TALK":
		t.face(0, PLAYER, actors[1])
		for i in range(1, actors.size()):
			t.face(0, actors[i], PLAYER)
	var key := "%s.%d" % [part, beat]
	match part.left(2):
		"T2": Yingchuan.record(t, key, flags)
		"T3": Guangzong.record(t, key, actors)
		"T4": Luoyang.record(t, key)
		"T5": Curfew.record(t, key, actors)
		"T6": Coalition.record(t, key, actors, flags)
		"T7": Changan.record(t, key, actors, flags)


## 案场内的问句和误选提示共用现场，读档恰好落在第二件证物时也能重新布置。
static func _hearing(t: Timeline, step: Dictionary, entering: bool) -> bool:
	var scene := String(step.get("scene_id", ""))
	var part := String(step.get("scene_part", ""))
	if not QUESTIONERS.has(scene):
		return false
	if scene == "T3_S03" and entering:
		t.kneel(0, "t3_envoy")
	if part.begins_with("CLAIM_"):
		var witness: String = QUESTIONERS[scene]
		_exchange(t, PLAYER, witness)
		if scene == "T2_S05":
			t.face(10, GUO, AMU)
		elif scene == "T3_S03":
			t.face(10, "t3_huangfu", witness)
		elif scene == "T4_S03":
			t.kneel(0, witness, true, "crouch")
			t.face(0, SU, witness)
		elif scene == "T6_S00":
			t.face(0, MO, witness)
			t.face(0, ZHAO, witness)
		return true
	if part.begins_with("T2_ARCH_HINT") or part.begins_with("T2_RETRY_") \
			or part.begins_with("T3_HINT_") or part.begins_with("T3_PAIR_") or part.begins_with("T6_HINT_"):
		_exchange(t, PLAYER, step.id)
		return true
	return false
