@tool
extends RefCounted
## Semantic resource IDs decouple dialogue, battle and map data from the atlas.
const Grid = preload("res://world/grid.gd")
const Cast = preload("res://art/chapter_cast.gd")
const Armaments = preload("res://art/armaments.gd")
const Wardrobe = preload("res://art/wardrobe.gd")
const Relics = preload("res://art/story_relics.gd")
const Engagements = preload("res://direction/engagements.gd")
const ChapterIcons = preload("res://art/chapter_icons.gd")
const Escorts = preload("res://art/escort_frames.gd")
const Actions = preload("res://art/action_frames.gd")
const Atlases = preload("res://art/atlases.gd")
const FACES := {
	"academy_tutor": 11, "jisheng_doctor": 38,
	"protagonist": 0, "su_qingyi": 1, "shi_a": 2, "zhao_yun": 3, "t1_zhaoyun": 3,
	"mo_heng": 4, "t1_moheng": 4, "t1_luzhi": 5, "t1_zhoucang": 6, "z_boss": 6,
	"t1_zhangliang": 7, "zl_boss": 7, "gy_1": 8, "t1_guanyu": 8, "zf_1": 9,
	"xuanfu_boss": 10, "e_boss_xuanfu": 10, "daoist_wanderer": 11, "e_daoist": 11,
	"innkeeper": 12, "ambush_scout": 13, "e_scout_1": 13, "e_scout_2": 14, "t1_injured_elder": 15,
	"inn_merchant": 16, "camp_quartermaster": 17, "e_bandit_1": 18, "e_guard_front": 19,
	"e_monk_1": 20, "e_monk_2": 21, "e_elite_top": 22, "e_elite_bot": 13,
	"c_1": 18, "c_2": 31, "c_3": 23, "s_1": 19, "s_2": 24, "s_3": 22,
	"z_2": 31, "z_3": 26, "zl_front": 19, "zl_mid_front": 31, "zl_center": 25, "zl_bot_back": 26,
	"a_1": 27, "a_2": 28, "a_3": 29, "a_4": 30, "yellow_gate_clerk": 31,
	"horse_thief_1": 22, "horse_thief_2": 29, "t0_horse_thief": 22, "t0_poison_wine": 33,
	"road_scout": 26, "team": 0, "young_peasant": 14, "dark_envoy": 47, "t1_shadow_vendor": 16,
	"t1_child": 32, "t1_tiezhu": 33, "t1_liubei": 34, "zhang_mazi": 35, "cs_zhang_mazi": 35,
	"t1_dongming": 36, "s_dongming": 36, "t1_cook": 37, "t1_medic": 38, "t1_quack": 39,
	"t1_aqing": 40, "t1_aqing_home": 40, "t1_atie": 41, "t1_atie_home": 41, "t1_courier": 42,
	"cs_farmer": 43, "young_soldier": 44, "report_scout": 45, "eunuch_guard": 46,
	"t1_priest": 47, "t1_body": 47, "t1_zhao_leave": 3, "t1_postman": 45, "t1_drill": 30,
	"road_scout_1": 26, "road_scout_2": 14, "road_scout_3": 13, "c_4": 13, "cs_thief_1": 22,
	"cs_thief_2": 14, "drill_1": 27, "drill_2": 28, "drill_3": 45, "escort_guard_1": 22,
	"escort_guard_2": 29, "escort_dart": 13, "night_watch_1": 26, "night_watch_2": 18
}
const PORTRAITS := ["portraits", "support", "chronicles"]
const MotionLibrary = preload("res://art/animation_library.gd")
const PROVISIONS := [
	"t0_hot_tea", "t0_poison_wine", "t1_millet", "t1_pot",
	"t1_campfire", "t1_water_vat", "poison_sleep_powder", "poison_weak_qi",
	"poison_five_venom", "poison_ice_toad", "revival_powder", "herbs",
	"enemy_fire_oil", "enemy_shield_slam", "seal", "proclamation"
]
const CLUES := [
	"bronze_token", "blood_scroll", "black_feather", "wine_cup", "bridle",
	"patrol_token", "broken_arrow", "perilla", "official_arrow", "spear_page",
	"iron_wedge", "black_cloak", "clock_pot", "cook_statement", "wax_note",
	"wax_boot", "sealed_letter", "zhou_report", "iron_token", "lu_letter",
	"iron_bracer", "blood_powder", "qi_pill", "antidote_pill", "wheat"
]
const ITEMS := [
	"iron_sword", "qingshuang_sword", "silver_spear", "mojia_crossbow", "han_saber",
	"cloth_robe", "xuan_mirror", "silk_vest", "general_armor", "herbal_pouch",
	"mojia_ring", "yanzhao_pendant", "jade_detox", "exp_wine", "military_scroll",
	"daoyin_basic", "yanzhao_heart", "taiping_breath", "iron_shirt", "longdan_heart",
	"taixue_qi", "silver", "exp", "bag", "records"
]
const SKILLS := [
	"basic_sword", "basic_blade", "basic_spear", "basic_needle", "pierce_cloud", "changshan_spear",
	"sweep_wind", "qingxin_heal", "acupoint_strike", "knockback_palm", "iron_bulwark", "snow_evade",
	"mechanism_bolt", "dragon_counter", "mojia_aegis", "split_mountain", "baicao_needle", "yanzhao_t_sword",
	"wangyue_cross", "chunqiu_blade", "enemy_talisman_slash", "poison_talisman", "boss_thunder_t", "yellow_heaven_wrath"
]
const BACKDROPS := {
	"final_guhong": "final_guhong", "final_qingnang": "final_qingnang",
	"final_qunxiong": "final_qunxiong", "final_canyang": "final_canyang",
	"title": "title", "winter": "inn_winter", "spring_inn": "inn_spring",
	"spring": "village", "spring_village": "village", "camp": "garrison",
	"war_camp": "garrison", "map": "atlas", "march": "march", "oil_lamp": "oil_lamp",
	"firelight": "firelight", "epilogue": "epilogue"
}
const LOCALS := {"t0_poison_wine": 0, "academy_tutor": 1, "jisheng_doctor": 2, "county_clerk": 3}
const STAGES := {
	"t0_horse_thief": "field_snow_road", "t0_daoist_duel": "field_inn_dusk",
	"t0_ambush": "field_snow_road", "t0_boss": "field_night_pines",
	"t1_road_scouts": "field_spring", "t1_changshan_raid": "field_spring",
	"t1_changshan_bandits": "field_old_shrine", "t1_guanyu_spar": "field_spring",
	"t1_camp_drill": "field_jade", "t1_camp_supply": "field_fire",
	"t1_zuofeng_escort": "field_moon", "t1_zhoucang_spar": "field_moon",
	"t1_night_scout": "field_moon", "t1_boss_zhangliang": "field_moon",
	"arena_test": "field_jade"
}

var _relics := Relics.index()
var _chapter_icons := ChapterIcons.index()
var sheets := Atlases.new()
var motion := MotionLibrary.new(sheets)


func pose(id: String, index: int) -> Texture2D:
	if index < 0 or index >= 4:
		return null
	id = Cast.identity({"id": id})
	var weapon := Armaments.pose(sheets, id, index)
	if weapon:
		return weapon
	if id in Cast.Riders.START:
		return Cast.Riders.frame(sheets, id, Cast.Riders.POSES[index])
	if id in Cast.BEASTS:
		return sheets.tile("mountain_beasts", Cast.BEASTS.find(id) * 4 + [1, 2, 3, 0][index])
	var address := Cast.slot(id)
	if not address.is_empty():
		var key := Actions.sheet(address[0], index)
		return sheets.tile(key, address[1]) if not key.is_empty() else null
	var slot: int = FACES.get(id, -1)
	var leads := [0, 1, 3, 2]
	var cast := [14, 6, 35, 32]
	if slot in leads:
		return sheets.tile("poses", leads.find(slot) * 4 + index)
	if slot in cast:
		return sheets.tile("reactions", cast.find(slot) * 4 + index)
	return null


## 同一位战将可能在枪刀和骑射之间切换。没有独立动作的招式沿用人物本身的备战和出击帧。
func skill_pose(actor: Dictionary, skill_id: String, phase: int) -> Texture2D:
	return Armaments.skill(sheets, actor.id, skill_id, phase)


func portrait(ch: Dictionary) -> Texture2D:
	if ch.has("resident"):
		return resident(ch.resident)
	var id := Cast.identity(ch)
	var special := Wardrobe.portrait(ch, id)
	if special >= 0:
		return sheets.tile(Wardrobe.SHEET, special)
	if id in Escorts.NEIGHBOURS:
		return resident(Escorts.NEIGHBOURS[id])
	if id in LOCALS or id in Cast.BEASTS:
		return sprite(ch)
	var tile := Cast.slot(id)
	if not tile.is_empty():
		return sheets.tile(tile[0] + "_faces", tile[1])
	var slot: int = FACES.get(id, 19 if id.begins_with("t") else 0)
	if slot == 31 and id != "yellow_gate_clerk":
		slot = 19
	return sheets.tile(PORTRAITS[floori(slot / 16.0)], slot % 16)


func sprite(ch: Dictionary, gesture: bool = false) -> Texture2D:
	var id := Cast.identity(ch)
	var weapon := Armaments.standing(sheets, id, gesture)
	if weapon:
		return weapon
	if id in Cast.Riders.START:
		return Cast.Riders.frame(sheets, id, Cast.Riders.IDLE if gesture else 0)
	match id:
		"t6_elder": return sheets.tile("convoy_walk", 8 + (2 if gesture else 0))
		"t6_little_girl": return sheets.tile("convoy_walk", 12 + (2 if gesture else 0))
		"t6_family": return motion.villager(1, Grid.Facing.EAST, 0, false, gesture)
	var tile := Cast.slot(id)
	if not tile.is_empty():
		return sheets.tile(tile[0] + ("_idle" if gesture else ""), tile[1])
	if id in Cast.BEASTS:
		return sheets.tile("mountain_beasts", Cast.BEASTS.find(id) * 4 + (2 if gesture else 0))
	if id in LOCALS:
		return sheets.tile("locals", LOCALS[id] * 4 + (2 if gesture else 0))
	return motion.figure(FACES.get(id, 19 if id.begins_with("t") else 0), gesture)


func resident(slot: int) -> Texture2D:
	if slot < 16:
		return sheets.tile("residents", slot)
	return motion.villager(slot, Grid.Facing.SOUTH, 0.0, false, false)


func evidence_icon(id: String, fallback: String) -> Texture2D:
	return relic(Relics.EVIDENCE[id]) if Relics.EVIDENCE.has(id) else icon_for(fallback)


func relic(key: String) -> Texture2D:
	var ref: Dictionary = _relics[key]
	return sheets.tile(ref.sheet, ref.index)


func relic_base(key: String) -> float:
	var ref: Dictionary = _relics[key]
	var image := relic(key) as AtlasTexture
	return clampf((ref.base - image.region.position.y) / image.region.size.y, 0.0, 1.0)


func icon_for(key: String) -> Texture2D:
	if key == "iron_pride":
		return sheets.image("iron_pride")
	if _chapter_icons.has(key):
		var icon: Array = _chapter_icons[key]
		return sheets.tile(icon[0], icon[1])
	var provision := PROVISIONS.find(key)
	if provision >= 0:
		return sheets.tile("provisions", provision)
	if key == "hidden_poison_dart":
		return sheets.tile("skills_extra", 0)
	if key == "rest":
		return sheets.tile("skills_extra", 1)
	var clue := CLUES.find(key)
	if clue >= 0:
		return sheets.tile("evidence", clue)
	var index := SKILLS.find(key)
	if index >= 0:
		return sheets.tile("arts", index)
	var item := ITEMS.find(key)
	return sheets.tile("icons", item if item >= 0 else 24)


func finale_key(id: String) -> String:
	var key := "final_" + id
	return key if BACKDROPS.has(key) else "epilogue"


func backdrop(key: String) -> Texture2D:
	return sheets.image(BACKDROPS.get(key, "title"))


## 战斗画面、风雪火星等表现只能从同一个选景结果派生。
static func battle_key(encounter_id: String, recon_count := -1, season := "") -> String:
	if encounter_id == "t0_daoist_duel" and season == "T1":
		return "field_inn_spring"
	var stage := Engagements.battlefield(encounter_id, recon_count)
	if not stage.is_empty() and ResourceLoader.exists("res://art/%s.png" % stage):
		return stage
	return STAGES.get(encounter_id, "field_jade")


func battle_backdrop(encounter_id: String, recon_count := -1, season := "") -> Texture2D:
	return sheets.image(battle_key(encounter_id, recon_count, season))
