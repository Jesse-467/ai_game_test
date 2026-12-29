extends RefCounted
## 剧情物件的出现条件与角标。主动交互与区域事件使用相同的可见性规则。

const Flow = preload("res://story/story_flow.gd")
const Siege = preload("res://story/siege.gd")
const Inn = preload("res://story/inn.gd")
const Thresholds = preload("res://core/thresholds.gd")
const COURTYARDS := {
	"yantai_academy": ["academy_tutor", "academy_books"],
	"jisheng_hall": ["jisheng_doctor"],
	"zhuo_office": ["zhuo_clerk", "zhuo_notice"],
}

# [出现前置，完成后隐藏]。空字符串表示无此限制。
const VILLAGE := {
	"t1_cart": ["", "CLUE_CS_CART"],
	"t1_child": ["CLUE_CS_CART", "FLAG_T1_ROAD_CLEAR"],
	"t1_tiezhu": ["FLAG_T1_ROAD_CLEAR", "FLAG_T1_GATE_OPEN"],
	"t1_zhaoyun": ["FLAG_T1_GATE_OPEN", "FLAG_T1_BRIDGE_SAVED"],
	"t1_zhao_leave": ["FLAG_T1_CS_NIGHT_DONE", "FLAG_T1_ZHAOYUN_JOINED"],
	"t1_injured_elder": ["FLAG_T1_CS_NIGHT_DONE", ""],
	"t1_millet": ["FLAG_T1_CS_NIGHT_DONE", ""],
	"t1_arrow": ["FLAG_T1_CS_NIGHT_DONE", "CLUE_CS_BROKEN_ARROW"],
	"t1_perilla": ["FLAG_T1_CS_NIGHT_DONE", "CLUE_CS_PERILLA"],
	"t1_spear_page": ["FLAG_T1_CS_NIGHT_DONE", "CLUE_CS_SPEAR_PAGE"],
	"chest_waterwheel": ["FLAG_T1_CS_NIGHT_DONE", "CLUE_CS_WEDGE"],
	"t1_footprint": ["CLUE_CS_WEDGE", "CLUE_CS_FOOTPRINT"],
	"t1_thread": ["CLUE_CS_FOOTPRINT", "CLUE_CS_THREAD"],
	"t1_wheat": ["CLUE_CS_THREAD", "CLUE_CS_WHEAT"],
	"t1_seed_thief": ["CLUE_CS_WHEAT", "CLUE_CS_BLACK_CLOAK"],
	"t1_aqing_home": ["FLAG_T1_SIBLINGS_HOME", ""],
	"t1_atie_home": ["FLAG_T1_SIBLINGS_HOME", ""],
	"sign_worldmap_cs": ["FLAG_T1_ZHAOYUN_JOINED", ""],
}
const SOUTH := {
	"t1_quack": ["", "FLAG_T1_QUACK_DONE"],
	"t1_stove": ["FLAG_T1_TEND_WOUNDED", "FLAG_T1_QUACK_DONE"],
	"t1_aqing": ["", "FLAG_T1_SEARCH_BROTHER"],
	"t1_rag": ["FLAG_T1_SEARCH_BROTHER", "CLUE_GZ_CLOTH"],
	"t1_smoke": ["CLUE_GZ_CLOTH", "CLUE_GZ_SMOKE"],
	"t1_atie": ["CLUE_GZ_SMOKE", "FLAG_T1_FOUND_ATIE"],
	"t1_hearth": ["FLAG_T1_FOUND_ATIE", "FLAG_T1_SIBLINGS_DONE"],
	"t1_hidden_bag": ["", "CLUE_GZ_ANCIENT_FORM"],
	"t1_postman": ["", "CLUE_GZ_SECRET_LETTER"],
	"t1_courier": ["FLAG_T1_COURIER_RUMOR", "CLUE_GZ_SECRET_LETTER"],
	"t1_shadow": ["", "FLAG_T1_ZHOU_SPOTTED"],
	"t1_zhoucang": ["FLAG_T1_ZHOU_SPOTTED", ""],
	"t1_campfire": ["", ""],
}

var _flow: Flow


func _init(flow: Flow) -> void:
	_flow = flow


func _has(flag: String) -> bool:
	return _flow.has_flag(flag)


func _window(pair: Array) -> bool:
	return (pair[0] == "" or _has(pair[0])) and (pair[1] == "" or not _has(pair[1]))


func visible(id: String) -> bool:
	var state := _flow.state
	if COURTYARDS.has(state.currentMapId):
		return id in COURTYARDS[state.currentMapId] and Thresholds.may_cross(state)
	match id:
		"innkeeper", "inn_merchant", "daoist_wanderer":
			return true
		"chest_sword":
			return not state.openedChests.get("chest_sword", false)
		"sign_worldmap":
			return state.currentSeason == "T1" or state.t0Stage == 4
	if state.currentSeason == "T0":
		return _winter(id, int(state.t0Stage))
	if VILLAGE.has(id):
		return _window(VILLAGE[id])
	if not _has("FLAG_T1_ZHAOYUN_JOINED"):
		return false
	if id in ["t1_liubei", "t1_guanyu", "sign_worldmap_gz"]:
		return true
	if not _has("FLAG_T1_CAMP_GATE"):
		return id == "yellow_gate_clerk"
	if SOUTH.has(id):
		return _has("FLAG_T1_MOHENG_JOINED") and _window(SOUTH[id])
	if _granary(id):
		return true
	return _night(id)


func _winter(id: String, stage: int) -> bool:
	match id:
		"su_qingyi":
			return true
		"t0_hot_tea":
			return not _has("FLAG_T0_TEA_SETTLED")
		"t0_poison_wine":
			return stage == 1 and not _has("FLAG_T0_WINE_SETTLED")
		"t0_bridle":
			return _has("FLAG_T0_HORSE_SEARCH") and not _has("CLUE_T0_BRIDLE")
		"t0_hoof":
			return _has("CLUE_T0_BRIDLE") and not _has("CLUE_T0_HOOF")
		"t0_horse_thief":
			return _has("CLUE_T0_HOOF") and not _has("FLAG_T0_HORSE_FOUND")
		"ambush_scout":
			return stage == 1 and _flow.pending != "peasant_decision"
		"t0_ash":
			return stage == 3 and not _has("CLUE_T0_ASH")
		"t0_black_arrow":
			return stage == 3 and _has("CLUE_T0_ASH") and not _has("CLUE_T0_BLACK_ARROW")
		"xuanfu_boss":
			return stage == 3 and _has("CLUE_T0_BLACK_ARROW") and not _has("FLAG_T0_XUANFU_DOWN")
		"t0_blood_scroll":
			return stage == 3 and _has("FLAG_T0_XUANFU_DOWN")
	return false


func _granary(id: String) -> bool:
	var fire := _has("FLAG_T1_GRANARY_FIRE") and not _has("FLAG_T1_MOHENG_JOINED")
	match id:
		"t1_luzhi", "camp_quartermaster", "t1_medic", "t1_pot", "t1_drill", "t1_shadow_vendor":
			return true
		"t1_quiver":
			return not _has("CLUE_GZ_QUIVER")
		"t1_wrench":
			return _has("FLAG_T1_WRENCH_REQUEST") and not _has("CLUE_MOHENG_CRAFT_KNOWN") and not fire and not _has("FLAG_T1_MOHENG_JOINED")
		"t1_moheng":
			return not _has("FLAG_T1_MOHENG_JOINED")
		"t1_dongming":
			return fire
		"t1_fire_pot":
			return fire and _has("FLAG_T1_INVESTIGATING") and not _has("CLUE_GZ_FIRE_POT")
		"t1_cook":
			return fire and _has("FLAG_T1_INVESTIGATING") and not _has("CLUE_GZ_COOK")
		"t1_wax_note":
			return fire and _has("FLAG_T1_INVESTIGATING") and not _has("CLUE_GZ_WAX_NOTE")
	return false


func _night(id: String) -> bool:
	if not _has("FLAG_T1_NIGHT_ALERT"):
		return false
	if _has("FLAG_T1_BOSS_WON"):
		if id == "t1_priest":
			return not _has("FLAG_T1_PRIEST_DEAD")
		return id == "t1_body" and _has("FLAG_T1_PRIEST_DEAD") and not _has("FLAG_T1_TOKEN_JOINED")
	if Siege.TACTICS.has(id):
		return not _has(Siege.TACTICS[id][0])
	if id == "t1_reserve":
		return not _has("CLUE_GZ_REVIVAL")
	if id == "t1_water_vat":
		return not _has("FLAG_T1_VAT_SETTLED") and not _has("FLAG_T1_PATROL_CLEARED")
	return id == "t1_zhangliang"


func badge(id: String, fallback: String) -> String:
	match id:
		"su_qingyi":
			if _flow.state.t0Stage == 4:
				return "启程"
			return "读信" if _flow.state.t0Stage == 0 else "同行"
		"innkeeper":
			if _flow.state.currentSeason == "T0" and _flow.state.t0Stage >= 3 and not _has("FLAG_T0_HORSE_RETURNED"):
				if not _has("FLAG_T0_HORSE_SEARCH"):
					return "委托"
				return "交还" if _has("FLAG_T0_HORSE_FOUND") else "寻马"
		"chest_sword":
			if Inn.latch_step(_flow.state) > 0:
				return "续解"
		"daoist_wanderer":
			return "高人" if _has("FLAG_T0_WON_DAOIST_DUEL") else "奇遇"
		"t1_injured_elder":
			return "感恩" if _has("FLAG_T1_HEALED_ELDER") else "医术"
		"t1_campfire":
			return "饮食" if _has("FLAG_T1_CAMPFIRE") else "夜话"
		"t1_guanyu", "t1_liubei":
			return "豪杰" if _has("FLAG_T1_LIUBEI_SPAR") else "切磋"
		"t1_dongming":
			if not _has("FLAG_T1_INVESTIGATING"):
				return "诡火"
			return "御敌" if _has("FLAG_T1_DONG_EXPOSED") else "对质"
		"t1_moheng":
			return "救援" if _has("FLAG_T1_GRANARY_FIRE") else "工坊"
		"t1_zhoucang":
			if _has("FLAG_T1_ZHOUCANG_TRUST"):
				return "知己"
			return "切磋" if _has("FLAG_T0_SPARED_PEASANT") else "对峙"
		"t1_luzhi":
			if _has("FLAG_T1_ZHANGLIANG_DEFEATED"):
				return "辞行"
			if _has("FLAG_T1_TOKEN_JOINED"):
				return "复命"
	return fallback
