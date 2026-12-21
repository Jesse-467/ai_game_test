extends RefCounted
## 临时调度表。anchor 在地图上取真实互动点，xy 为相对中心的正北逻辑像素。
## 演员列为 剧中键、横偏、纵偏、可选贴图键、高度、朝向、是否潜伏。
## anchor 缺席时（例如从战后存档续读）以玩家脚下为基准重新排位。

const Road = preload("res://direction/shots/road.gd")
const Vignettes = preload("res://direction/shots/vignettes.gd")
const Engagements = preload("res://direction/engagements.gd")
const ROLES := {
	"protagonist": "player", "team": "player", "t0_horse_thief": "horse_thief_1",
	"t1_zhaoyun": "zhao_yun", "t1_moheng": "mo_heng", "t1_guanyu": "gy_1",
	"t1_zhangliang": "zl_boss", "t1_zhoucang": "z_boss", "t1_dongming": "s_dongming",
	"xuanfu_boss": "e_boss_xuanfu", "young_peasant": "e_scout_2",
	"road_scout": "road_scout_2", "dark_envoy": "t1_priest", "t1_drill": "drill_3",
	"ambush_scout": "e_scout_1",
	"t7_master": "gu_chenzhou", "t7_master_aid": "gu_chenzhou"
}
const SCENES := {
	"T0_S01": "letter",
	"T0_S02.HORSE": "t0_horse_thief", "T0_S02.CHEST": "chest",
	"T0_S03.DAOIST": "t0_daoist_duel",
	"T0_S04.AMBUSH": "t0_ambush", "T0_S04.AMBUSH_EXPOSED": "t0_ambush",
	"T0_S04.AMBUSH_REJECTED": "t0_ambush", "T0_S04.AMBUSH_DIRECT": "t0_ambush", "T0_S04.PEASANT": "arrival",
	"T0_S05.SHI_ARRIVAL": "arrival", "T0_S06.XUANFU": "t0_boss",
	"T1_S00.SCOUTS": "t1_road_scouts", "T1_S01": "village_gate",
	"T1_S02.BRIDGE": "t1_changshan_raid",
	"T1_S05.TEMPLE": "t1_changshan_bandits", "T1_S05.THREAT": "t1_changshan_bandits",
	"T1_S05.CONFESSION": "t1_changshan_bandits",
	"T1_S07.GUAN": "t1_guanyu_spar", "T1_S08.GATE": "camp_gate",
	"T1_S08.DRILL": "t1_camp_drill", "T1_S09.LU": "general",
	"T1_S10.FIRE": "t1_camp_supply", "T1_S11": "t1_camp_supply", "T1_S12.BATTLE": "t1_camp_supply",
	"T1_S15.COURIER": "t1_zuofeng_escort", "T1_S16": "t1_zhoucang_spar",
	"T1_S18.ALERT": "general", "T1_S20.BOSS": "t1_boss_zhangliang",
	"T1_S21": "priest", "T1_S22.DAWN": "general"
}
const MOMENTS := [
	"T2_SWORD_PRIZE", "T3_WALL_PRIZE", "T4_ODE", "T4_DOCTOR_THANKS", "T6_SOUL_PRIZE", "T6_TAI_PRIZE", "T6_BANNER"
]
const BANQUET := "T7_TABLE"
const HEARING := "T3_S03"
const ARCHIVE := "T2_S05"
const SEAL := "T6_S04"
const PLACES := {
	"letter": {
		"anchor": "su_qingyi",
		"cast": [["player", -36, 32, "protagonist", 71], ["su_qingyi", 33, -15]]
	},
	"chest": {
		"anchor": "chest_sword", "hide_anchor": false,
		"cast": [["player", -40, 29, "protagonist", 71], ["su_qingyi", 55, 0]]
	},
	"t0_horse_thief": {
		"anchor": "t0_horse_thief",
		"cast": [
			["player", -93, 25, "protagonist", 71], ["su_qingyi", -142, -14],
			["horse_thief_1", 62, 26], ["horse_thief_2", 105, -35],
			["steed", 25, -38, "animal/white_horse", 106, -1]
		],
		"marks": {"clash": Vector2(3, 14)}
	},
	"t0_daoist_duel": {
		"anchor": "daoist_wanderer",
		"cast": [["player", -57, 16, "protagonist", 71], ["su_qingyi", -96, -20], ["daoist_wanderer", 56, -2]],
		"marks": {"ring_a": Vector2(-3, 22), "ring_b": Vector2(102, -23)}
	},
	"t0_ambush": {
		"anchor": "ambush_scout", "anchor_mark": "captain",
		"cast": [
			["player", -29, 25, "protagonist", 71], ["su_qingyi", -81, -8],
			["e_scout_1", 238, -109, "ambush_scout", 74, -1, true],
			["e_bandit_1", -217, -112, "e_bandit_1", 69, 1, true],
			["e_scout_2", 187, 156, "e_scout_2", 68, -1, true]
		],
		"marks": {"captain": Vector2(98, -16), "left": Vector2(-116, -71), "right": Vector2(40, 97)}
	},
	"arrival": {
		"anchor": "player",
		"cast": [
			["player", -45, 14, "protagonist", 71], ["su_qingyi", -101, -20],
			["e_scout_2", 39, 29], ["shi_a", 158, -141, "shi_a", 72, -1, true]
		],
		"marks": {"landing": Vector2(90, -38)}
	},
	"t0_boss": {
		"anchor": "xuanfu_boss",
		"cast": [
			["player", -102, 20, "protagonist", 71], ["su_qingyi", -160, -7],
			["shi_a", -107, -72], ["e_boss_xuanfu", 129, -12, "e_boss_xuanfu", 82],
			["e_guard_front", 77, 16], ["e_elite_top", 133, -81], ["e_elite_bot", 153, 60],
			["rock", -18, 18, "prop/market/13", 54, 1]
		],
		"marks": {"zhen": Vector2(55, -9), "bolt": Vector2(-18, 18)}
	},
	"t1_road_scouts": {
		"anchor": "t1_child",
		"cast": [
			["player", -141, -46, "protagonist", 71], ["su_qingyi", -183, -16],
			["t1_child", 108, 45, "t1_child", 55], ["road_scout_2", 196, 31],
			["road_scout_1", 250, 6], ["road_scout_3", 257, 84]
		],
		"marks": {
			"fall": Vector2(-47, 11), "guard": Vector2(1, 29), "help": Vector2(-96, 25),
			"lead": Vector2(85, 45), "upper": Vector2(136, -19), "lower": Vector2(149, 86)
		}
	},
	"village_gate": {
		"anchor": "t1_tiezhu",
		"cast": [
			["player", -82, -14, "protagonist", 71], ["su_qingyi", -127, 8],
			["t1_tiezhu", 48, 30], ["villager_a", 91, 5, "extra/3", 57],
			["villager_b", 114, 53, "extra/10", 60], ["villager_c", 141, 24, "extra/6", 55]
		],
		"marks": {"gate": Vector2(9, 16)}
	},
	"t1_changshan_raid": {
		"anchor": "t1_zhaoyun", "bridge": true,
		"cast": [
			["player", -177, -100, "protagonist", 71], ["su_qingyi", -214, -67],
			["zhao_yun", 0, 4, "zhao_yun", 73, 1], ["xiaohu", -49, 24, "young_soldier", 58, -1],
			["c_3", 121, 61, "c_3", 77], ["c_4", 160, 45], ["c_1", 88, -1], ["c_2", 55, 91]
		],
		"marks": {
			"retreat": Vector2(-125, -41), "hero_guard": Vector2(30, -36),
			"sister_guard": Vector2(-8, 61), "parry": Vector2(40, 8), "advance": Vector2(60, 50)
		}
	},
	"t1_changshan_bandits": {
		"anchor": "t1_seed_thief",
		"cast": [
			["player", -71, 8, "protagonist", 71], ["su_qingyi", -131, -8],
			["zhao_yun", -60, -63], ["zhang_mazi", 70, 16], ["cs_thief_1", 138, -52], ["cs_thief_2", 124, 72],
			["pack", 77, -41, "animal/donkey", 89, -1]
		]
	},
	"t1_guanyu_spar": {
		"anchor": "t1_guanyu",
		"cast": [
			["player", -68, 1, "protagonist", 71], ["su_qingyi", -120, 42], ["zhao_yun", -132, -47],
			["gy_1", 66, -17, "gy_1", 81], ["zf_1", 111, 52, "zf_1", 80], ["t1_liubei", 131, -58]
		]
	},
	"camp_gate": {
		"anchor": "yellow_gate_clerk",
		"cast": [
			["player", -104, 8, "protagonist", 71], ["su_qingyi", -142, -41], ["zhao_yun", -48, 56],
			["yellow_gate_clerk", 85, -15], ["eunuch_guard", 34, 40]
		]
	},
	"general": {
		"anchor": "t1_luzhi",
		"cast": [
			["player", -64, 11, "protagonist", 71], ["su_qingyi", -112, -43], ["zhao_yun", -118, 56],
			["t1_luzhi", 73, -20], ["mo_heng", -164, -3, "mo_heng", 72, 1, true],
			["report_scout", 210, 120, "report_scout", 64, -1, true]
		],
		"marks": {"report": Vector2(73, 75)}
	},
	"t1_camp_drill": {
		"anchor": "t1_drill",
		"cast": [
			["player", -66, 2, "protagonist", 71], ["zhao_yun", -111, -35], ["su_qingyi", -133, 27],
			["drill_1", 34, 37], ["drill_2", 127, -44], ["drill_3", 80, -3, "t1_drill"]
		]
	},
	"t1_camp_supply": {
		"anchor": "t1_dongming",
		"cast": [
			["player", -94, 19, "protagonist", 71], ["su_qingyi", -155, 44], ["zhao_yun", -136, -47],
			["mo_heng", -35, -50, "mo_heng", 74], ["s_dongming", 74, 11],
			["s_1", 217, -68, "s_1", 86, -1, true], ["s_2", 140, -90, "s_2", 68, -1, true],
			["s_3", 190, 43, "s_3", 68, -1, true]
		],
		"marks": {"rail": Vector2(136, -26), "shield": Vector2(62, -11), "defend": Vector2(-18, 30)}
	},
	"t1_zuofeng_escort": {
		"anchor": "t1_courier",
		"cast": [
			["player", -86, 3, "protagonist", 71], ["su_qingyi", -143, 22], ["zhao_yun", -127, -49],
			["mo_heng", -79, 83], ["t1_courier", 116, 8],
			["escort_guard_1", 198, -105, "escort_guard_1", 70, -1, true],
			["escort_guard_2", 233, 90, "escort_guard_2", 70, -1, true],
			["escort_dart", 174, 61]
		],
		"marks": {"guard_top": Vector2(43, -52), "guard_base": Vector2(44, 55), "parry": Vector2(-38, 0)}
	},
	"t1_zhoucang_spar": {
		"anchor": "t1_zhoucang",
		"cast": [
			["player", -116, -18, "protagonist", 71], ["su_qingyi", -161, 34], ["zhao_yun", -179, -66],
			["mo_heng", -67, 42], ["z_boss", 61, 12, "t1_zhoucang", 84, 1],
			["mother", 125, -11, "extra/1", 65, 1], ["elder", 127, 58, "extra/5", 62, 1],
			["refugee", 170, 3, "extra/12", 54, 1]
		],
		"marks": {"exit": Vector2(328, -80), "path": Vector2(350, 46)}
	},
	"t1_night_scout": {
		"anchor": "patrol", "cast": [
			["player", -57, 6, "protagonist", 71], ["night_watch_1", 62, -13], ["night_watch_2", 107, 40]
		]
	},
	"t1_boss_zhangliang": {
		"anchor": "t1_zhangliang",
		"cast": [
			["player", -100, 10, "protagonist", 71], ["su_qingyi", -162, 50], ["zhao_yun", -109, -70],
			["mo_heng", -49, 70], ["zl_boss", 117, -17, "zl_boss", 88],
			["zl_front", 49, -66, "zl_front", 83], ["zl_mid_front", 55, 75],
			["zl_center", 153, -85], ["zl_bot_back", 161, 52]
		],
		"marks": {"bolt": Vector2(-5, 8), "standard": Vector2(200, -4)}
	},
	"priest": {
		"anchor": "t1_priest",
		"cast": [["player", -57, 19, "protagonist", 71], ["su_qingyi", -110, -7], ["mo_heng", -64, -68],
			["zhao_yun", -151, 65], ["t1_priest", 61, -1]]
	},
	"arena_test": {"anchor":"player", "cast":[["player", -55, 7, "protagonist", 71], ["a_4", 60, -10]]}
}


static func has_stage(code: String) -> bool:
	return PLACES.has(code) or Engagements.has(code)


## 战前演出优先。举证期间问句、答辩与失误提示共用审讯现场。
static func company_for(step: Dictionary, flags: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	if not String(step.get("encounter_id", "")).is_empty():
		return ids
	var inquiry := _inquiry(step)
	if inquiry == ARCHIVE:
		ids.assign(Vignettes.ARCHIVE)
		return ids
	if inquiry == SEAL:
		return Vignettes.cast_for("T6_REPLY_3", flags)
	if inquiry == HEARING:
		ids.assign(Vignettes.INQUEST)
		ids.append_array(["zhao_yun", "su_qingyi"])
		return ids
	var part: String = step.get("scene_part", "")
	# 同名 CLAIM 的问话者随案场而变。仅对证言拍布席，不能提前带出举证后的来人。
	if part.begins_with("CLAIM_"):
		match step.get("scene_id", ""):
			"T4_S03":
				ids.assign(Vignettes.REVIEW)
				return ids
			"T6_S00":
				ids.assign(Vignettes.FREIGHT)
				return ids
	if part in [Road.CHARIOT, Road.HALT]:
		ids.assign(["player", "t4_cai_yong", "t4_cai_girl"])
		return ids
	if part in [Road.LANYARD, Road.BLAST]:
		ids.assign(["player", "mo_heng"])
		return ids
	if part == Road.CROSS:
		ids.append("player")
		return ids
	if part == BANQUET:
		for key: String in step.get("stage_cast", {}):
			ids.append("player" if key == "protagonist" else key)
		return ids
	return Vignettes.cast_for(part, flags)


static func key_for(step: Dictionary, company: Array[String]) -> String:
	var scene: String = step.get("scene_id", "")
	var part: String = step.get("scene_part", "")
	if SCENES.has(scene + "." + part):
		return SCENES[scene + "." + part]
	if SCENES.has(scene):
		return SCENES[scene]
	if not company.is_empty():
		if part in [Road.LANYARD, Road.BLAST]:
			return Road.LANYARD
		if part in [Road.HALT, Road.CHARIOT]:
			return Road.CHARIOT
		var inquiry := _inquiry(step)
		return part if inquiry.is_empty() else inquiry
	if part in MOMENTS:
		return "moment_" + part
	return step.get("encounter_id", "")


## 同场举证的物件变化只换特写。离开书院问答后仍允许转入调查或追捕。
static func _inquiry(step: Dictionary) -> String:
	var scene: String = step.get("scene_id", "")
	if scene in [HEARING, SEAL]:
		return scene
	var part: String = step.get("scene_part", "")
	if scene == ARCHIVE:
		for prefix in ["CLAIM_", "T2_ARCHIVE_ANSWER", "T2_ARCH_HINT", "T2_RETRY_"]:
			if part.begins_with(prefix):
				return ARCHIVE
	return ""
