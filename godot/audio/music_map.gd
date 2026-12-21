extends RefCounted
## 场景选择不依赖屏幕、文本内容或一次性音效。以台本段落、幕次、实际旗标和场内距离为准。
const Context = preload("res://audio/score_context.gd")
const Seasons = preload("res://core/seasons.gd")
const TRAVEL := {
	"T2": "BGM_OPEN_ROAD", "T3": "BGM_POST_ROAD", "T4": "BGM_ACADEMY",
	"T5": "BGM_NIGHT_PATROL", "T6": "BGM_MUSTER", "T7": "BGM_REUNION"
}
const ENDINGS := {
	"guhong": "BGM_END_GUHONG", "qingnang": "BGM_END_QINGNANG",
	"qunxiong": "BGM_END_QUNXIONG", "canyang": "BGM_END_CANYANG"
}
const HIDDEN := {
	"T2_SIDE_01": "BGM_BROKEN_SWORD", "T3_SIDE_02": "BGM_TAISHAN",
	"T4_SIDE_03": "BGM_IMPERIAL_CLINIC", "T4_SIDE_04": "BGM_JINGKE_PAVILION",
	"T6_SIDE_05": "BGM_TAIJI", "T6_SIDE_06": "BGM_SWORD_TOMB", "T6_SIDE_07": "BGM_HAN_VAULT"
}
const ENCOUNTERS := {
	"t1_changshan_raid": "BGM_HEROIC_CLASH", "t1_boss_zhangliang": "BGM_BOSS_ZHANGLIANG",
	"t2_changshe_road": "BGM_DUEL", "t2_grass_patrol": "BGM_WIND_FIRE_SNEAK",
	"t2_boss_bocai": "BGM_CHANGSHE_FIRE", "t2_caocao_map": "BGM_NIGHT_PATROL",
	"t2_academy_spy": "BGM_ESCAPE", "t2_xushu_street": "BGM_RESCUE",
	"t2_dianwei_pursuit": "BGM_CAVALRY", "t2_tiger_hunt": "BGM_TIGER_GORGE",
	"t2_herb_hoarder": "BGM_RESCUE", "t2_boss_yingchuan": "BGM_BOSS_YINGCHUAN",
	"t2_side_broken_sword": HIDDEN.T2_SIDE_01,
	"t3_zuofeng_convoy": "BGM_INTERCEPT", "t3_guangzong_mercy": "BGM_RESCUE",
	"t3_taihang_rear": "BGM_CAVALRY", "t3_sunjian_spar": "BGM_DUEL",
	"t3_boss_wancheng": "BGM_FORT", "t3_side_taishan_elder": HIDDEN.T3_SIDE_02,
	"t4_shia_duel": "BGM_DUEL", "t4_xiaoqi_alley": "BGM_ESCAPE",
	"t4_mojia_rival": "BGM_HEAVY_GUARD", "t4_xushu_rescue": "BGM_RESCUE",
	"t4_taishici_beihai": "BGM_INTERCEPT", "t4_boss_peiwujiu_1": "BGM_PEIWUJIU",
	"t4_side_imperial_clinic": HIDDEN.T4_SIDE_03, "t4_side_jingke_pavilion": HIDDEN.T4_SIDE_04,
	"t5_curfew_patrol": "BGM_NIGHT_PATROL", "t5_gaoshun_clash": "BGM_HEAVY_GUARD",
	"t5_zhangliao_duel": "BGM_CAVALRY", "t5_boss_lubu_hold": "BGM_RED_HARE",
	"t6_yangren_huaxiong": "BGM_FORT", "t6_yangren_gaoshun": "BGM_HEAVY_GUARD",
	"t6_luoyang_fire": "BGM_RESCUE", "t6_ganning_cameo": "BGM_DUEL",
	"t6_side_taiji_daoist": HIDDEN.T6_SIDE_05, "t6_side_sword_tomb": HIDDEN.T6_SIDE_06,
	"t6_side_han_vault": HIDDEN.T6_SIDE_07, "t7_boss_peiwujiu_final": "BGM_MEIWU_FINALE",
	"t7_tingwei_jailbreak": "BGM_ESCAPE", "t7_boss_zhueque_final": "BGM_VERMILION_GATE"
}
const PLACES := {
	"changshe_outskirts": "BGM_OPEN_ROAD", "yingchuan_academy": "BGM_ACADEMY",
	"changshe_market": "BGM_MARKET", "jiwu_valley": "BGM_OPEN_ROAD",
	"herb_valley": "BGM_OPEN_ROAD", "yingchuan_shrine": "BGM_SECRET_PATH",
	"guangzong_front": "BGM_POST_ROAD", "wancheng": "BGM_MUSTER",
	"luoyang": "BGM_MARKET", "yingchuan_court": "BGM_NIGHT_PATROL",
	"beihai": "BGM_POST_ROAD", "chenliu_bridge": "BGM_NIGHT_PATROL",
	"suanzao": "BGM_MUSTER", "yangren": "BGM_MUSTER", "luoyang_ruins": "BGM_BURNING_CAPITAL",
	"hangu": "BGM_OPEN_ROAD", "changan": "BGM_MARKET", "meiwu": "BGM_SECRET_PATH"
}


static func title(ctx: Context, prior: String) -> String:
	if not ctx.finale.is_empty():
		return ENDINGS.get(ctx.finale, "")
	if not ctx.encounter.is_empty():
		if ctx.encounter == "t2_boss_bocai" and ctx.preparation == 0:
			return "BGM_FORT"
		return ENCOUNTERS.get(ctx.encounter, "")
	if ctx.talking:
		var line := _dialogue(ctx)
		if not line.is_empty():
			return line
	return _place(ctx, prior)


static func _dialogue(ctx: Context) -> String:
	if HIDDEN.has(ctx.scene):
		return HIDDEN[ctx.scene]
	# 同一场次可以先决定护送，再接两场不同的交锋。战前拍点沿用实际遭遇选曲。
	if ctx.lead_in == "t2_boss_bocai" and not _has_fire(ctx):
		return "BGM_FORT"
	if ENCOUNTERS.has(ctx.lead_in):
		return ENCOUNTERS[ctx.lead_in]
	match ctx.scene:
		"T1_S00": return "BGM_SPRING_OMINOUS"
		"T1_S02": return "BGM_HEROIC_CLASH"
		"T1_S20": return "BGM_BOSS_ZHANGLIANG"
		"T2_S01": return "BGM_WIND_FIRE_SNEAK"
		"T2_S16", "T2_S17": return "BGM_RAIN_CONFESSION"
		"T2_S20": return "BGM_BOSS_YINGCHUAN"
		"T3_S04", "T3_S05", "T3_S06", "T3_S07": return "BGM_MERCY"
		"T3_S10", "T6_S05": return "BGM_REUNION"
		"T4_S06": return "BGM_SECRET_PATH"
	if ctx.part in ["T7_TABLE", "T7_EMBRACE", "T7_RESCUE_MASTER", "T7_LAST_WORDS", "T7_DAWN"]:
		return "BGM_REUNION"
	return ""


static func _has_fire(ctx: Context) -> bool:
	return ctx.has_flag("FLAG_T2_FIRE_WEST") or ctx.has_flag("FLAG_T2_FIRE_MIDDLE") or ctx.has_flag("FLAG_T2_FIRE_EAST")


static func _place(ctx: Context, prior: String) -> String:
	if ctx.state.is_empty() or ctx.region.is_empty():
		return ""
	var season: String = ctx.state.currentSeason
	var here: String = ctx.region.get("parentMap", ctx.region.id)
	if Seasons.is_scroll(ctx.state):
		return TRAVEL.get(season, "")
	if season == "T0":
		return ""
	if season == "T1":
		if here == "changshan_village" and not ctx.has_flag("FLAG_T1_ROAD_CLEAR"):
			return "BGM_SPRING_OMINOUS"
		return ""
	match here:
		"changshe_outskirts":
			if ctx.has_flag("FLAG_T2_ROAD_CLEAR") and not ctx.has_flag("FLAG_T2_BOCAI_DEFEATED"):
				return "BGM_WIND_FIRE_SNEAK"
		"changshe_market":
			if ctx.has_flag("FLAG_T2_PLAGUE_CURED") and not ctx.has_flag("FLAG_T2_QINGYI_TRUTH"):
				return "BGM_RAIN_CONFESSION"
		"guangzong_front":
			if ctx.has_flag("FLAG_LUZHI_CLEARED"):
				return "BGM_MERCY"
		"luoyang":
			if season == "T5":
				return "BGM_NIGHT_PATROL"
			if ctx.has_flag("FLAG_T4_HQ_OPEN") and not ctx.has_flag("FLAG_T4_COMPLETED"):
				return "BGM_SECRET_PATH"
			if ctx.has_flag("FLAG_T4_SHIA_JOINED") and not ctx.has_flag("FLAG_T4_COUP") and not ctx.has_flag("FLAG_T4_BALLAD"):
				var edge := 9.5 if prior == "BGM_YISHUI_PATH" else 8.0
				if ctx.distance_to("t4_blind") <= edge:
					return "BGM_YISHUI_PATH"
		"chenliu_bridge":
			if ctx.has_flag("FLAG_T5_LUBU_HELD"):
				return "BGM_REUNION"
		"hangu":
			if ctx.has_flag("FLAG_T6_VAULT_OPEN") and ctx.distance_to("t6_sand_table") <= 10:
				return "BGM_SECRET_PATH"
		"changan":
			if ctx.has_flag("FLAG_CHANGAN_SAVED"):
				return "BGM_REUNION"
			if ctx.has_flag("FLAG_T7_GATE_ALERT"):
				return "BGM_VERMILION_GATE"
			if ctx.has_flag("FLAG_T7_AID_CAI") and not ctx.has_flag("FLAG_T7_JAIL_DONE"):
				return "BGM_NIGHT_PATROL"
	return PLACES.get(here, "")


static func air_gain(ctx: Context, song: String) -> float:
	if song != "BGM_CHANGSHE_FIRE":
		return 1.0
	var count := ctx.preparation
	if count < 0:
		count = int(ctx.has_flag("FLAG_T2_FIRE_WEST")) + int(ctx.has_flag("FLAG_T2_FIRE_MIDDLE")) \
				+ int(ctx.has_flag("FLAG_T2_FIRE_EAST"))
	return clampf(count / 3.0, 0.35, 1.0)


## 水声和古筑短句只交给剧情触发。在听声路段持续让出空间，避免两次独立判断各自发声。
static func foreground_gain(ctx: Context) -> float:
	if not ctx.finale.is_empty() or not ctx.encounter.is_empty():
		return 1.0
	if ctx.talking:
		return 0.70
	if ctx.region.get("id", "") == "hangu":
		var bends := ["t6_bend_a", "t6_bend_b", "t6_bend_c"]
		var heard := ["FLAG_T6_BROOK_ONE", "FLAG_T6_BROOK_TWO", "FLAG_T6_BROOK_THREE"]
		for i in bends.size():
			if not ctx.has_flag(heard[i]):
				return lerpf(0.24, 1.0, smoothstep(3.0, 8.5, ctx.distance_to(bends[i])))
	return 1.0
