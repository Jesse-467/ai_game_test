extends RefCounted
## 每个遭遇只指定叙事来源，不记录屏幕位置。站位从现场可行走脚点采样。
## 列顺序为交互锚、主对手、同行者、攻势、颜色、战场、可选侧翼。
const ENTRIES := {
	"t2_changshe_road": ["t2_messenger", "t2_road_lead", "zhao_yun", "spear_thrust", "gold", "field_spring", "t2_road_1"],
	"t2_grass_patrol": ["patrol", "t2_watch_1", "mo_heng", "arrow_volley", "ember", "field_straw", "t2_watch_2"],
	"t2_boss_bocai": ["t2_bocai", "t2_bocai", "cao_cao_t2", "fire_pot", "ember", "field_grassfire", "t2_captain"],
	"t2_caocao_map": ["t2_fugitives", "t2_well_chief", "zhao_yun", "slash_arc", "red", "field_moon", "t2_well_blade_1"],
	"t2_academy_spy": ["t2_spy", "t2_amu", "mo_heng", "arrow_volley", "purple", "field_academy", "t2_spy_2"],
	"t2_xushu_street": ["t2_xu_fu", "t2_wang_coach", "xu_fu_t2", "slash_arc", "blue", "field_market", "t2_constable"],
	"t2_dianwei_pursuit": ["t2_pursuit", "t2_black_chief", "dian_wei", "arrow_volley", "red", "field_gorge", "t2_heavy"],
	"t2_tiger_hunt": ["t2_tiger", "t2_tiger", "dian_wei", "claw", "gold", "field_gorge", "t2_wolf_1"],
	"t2_herb_hoarder": ["t2_drug_master", "t2_shopkeeper", "su_qingyi", "arrow_volley", "jade", "field_herbal", "t2_store_guard_1"],
	"t2_boss_yingchuan": ["t2_dispatch", "t2_judge", "mo_heng", "thunder_pillar", "purple", "field_archive", "iron_puppet"],
	"t2_side_broken_sword": ["t2_qi_yue", "t2_qiyue", "mo_heng", "slash_arc", "ice", "field_gorge", "t2_sword_puppet_1"],

	"t3_zuofeng_convoy": ["t3_convoy", "t3_transport_leader", "zhao_yun", "arrow_volley", "white", "field_rain", "t3_escort_1"],
	"t3_guangzong_mercy": ["t3_wang_ku", "t3_wangku", "zhou_cang", "slash_arc", "red", "field_moon", "t3_guard_1"],
	"t3_taihang_rear": ["t3_rear", "t3_horse_1", "zhou_cang", "spear_thrust", "ember", "field_gorge", "t3_light_horse_1"],
	"t3_side_taishan_elder": ["t3_yue_pan", "t3_yuepan", "dian_wei", "wave", "gold", "field_gorge", "t3_stone_1"],
	"t3_sunjian_spar": ["t3_sun_jian", "sun_jian_t3", "dian_wei", "slash_arc", "ember", "field_fort"],
	"t3_boss_wancheng": ["t3_han_zhong", "t3_hanzhong", "sun_jian_t3", "fire_pot", "red", "field_fort", "t3_spear"],

	"t4_shia_duel": ["t4_shi_a", "shi_a", "su_qingyi", "slash_arc", "ice", "field_academy"],
	"t4_xiaoqi_alley": ["t4_xiao_qi", "t4_cleaner", "xiao_qi", "arrow_volley", "purple", "field_alley", "t4_shadow_1"],
	"t4_mojia_rival": ["t4_gongshu", "t4_gongshu", "mo_heng", "arrow_volley", "gold", "field_market", "iron_puppet"],
	"t4_xushu_rescue": ["t4_execution", "t4_executioner", "shi_a_perm", "slash_arc", "crimson", "field_tribunal", "t4_jailer_1"],
	"t4_taishici_beihai": ["t4_wood", "t4_cavalry_lead", "taishi_ci", "arrow_volley", "gold", "field_pavilion", "t4_archer_1"],
	"t4_side_imperial_clinic": ["t4_clinic_thief", "t4_clinic_chief", "su_qingyi", "arrow_volley", "jade", "field_herbal", "t4_clinic_dart"],
	"t4_side_jingke_pavilion": ["t4_blind", "t4_assassin_chief", "shi_a_perm", "slash_arc", "white", "field_pavilion", "t4_deadman_1"],
	"t4_boss_peiwujiu_1": ["t4_pei", "pei_wujiu", "xiao_qi", "slash_arc", "purple", "field_archive", "t4_gold_guard_1"],

	"t5_curfew_patrol": ["patrol", "t5_rider_lead", "xiao_qi", "spear_thrust", "ember", "field_alley", "t5_plunder_2"],
	"t5_gaoshun_clash": ["t5_gaoshun", "gao_shun_ally", "zhao_yun", "spear_thrust", "blue", "field_moon", "western_sergeant"],
	"t5_zhangliao_duel": ["t5_zhangliao", "t5_zhangliao", "zhao_yun", "spear_thrust", "ice", "field_bridge", "t5_wolf_rider_1"],
	"t5_boss_lubu_hold": ["t5_lubu", "t5_lubu", "dian_wei", "halberd", "crimson", "field_bridge", "t5_rider_1"],

	"t6_yangren_huaxiong": ["t6_huaxiong", "t6_huaxiong", "sun_jian_t3", "slash_arc", "ember", "field_fort", "t6_lancer_1"],
	"t6_yangren_gaoshun": ["t6_gaoshun", "gao_shun_ally", "mo_heng", "spear_thrust", "gold", "field_fort", "t6_shock_1"],
	"t6_luoyang_fire": ["t6_arsonists", "t6_arson_lead", "su_qingyi", "fire_pot", "ember", "field_ruins", "t6_axe_1"],
	"t6_ganning_cameo": ["t6_gan_ning", "t6_ganning", "mo_heng", "slash_arc", "blue", "field_gorge", "t6_sailor_1"],
	"t6_side_taiji_daoist": ["t6_xuanzhen", "t6_xuanzhen", "dian_wei", "wave", "jade", "field_gorge", "t6_taiji_acolyte_1"],
	"t6_side_sword_tomb": ["t6_sword_soul", "t6_sword_spirit", "shi_a_perm", "slash_arc", "ice", "field_ruins", "t6_sword_echo_1"],
	"t6_side_han_vault": ["t6_sand_table", "t6_huben_spirit", "mo_heng", "spear_thrust", "gold", "field_archive", "iron_puppet"],

	"t7_boss_peiwujiu_final": ["t7_pei", "pei_wujiu", "su_qingyi", "slash_arc", "crimson", "field_dungeon", "iron_puppet"],
	"t7_tingwei_jailbreak": ["t7_warden", "t7_jail_lead", "xiao_qi", "spear_thrust", "blue", "field_jail_yard", "t7_guard_1"],
	"t7_boss_zhueque_final": ["t7_gate_final", "t7_fanchou", "mo_heng", "spear_thrust", "gold", "field_vermilion", "t7_ram_1"]
}


## 事件发起人和敌方主将分开登记。物证占地只用来取景，不替换成敌人。
const SOURCE_ROLES := {
	"t2_messenger": "t2_messenger", "t2_xu_fu": "companion", "t4_xiao_qi": "companion",
	"t4_blind": "musician", "t3_convoy": "t3_envoy",
	"t2_dispatch": "", "t6_sword_soul": "", "t6_sand_table": ""
}
const BYSTANDERS := {
	"t2_changshe_road": ["t2_messenger"],
	"t2_boss_bocai": ["zhao_yun"],
	"t2_xushu_street": ["t2_father", "zhao_yun"],
	"t2_tiger_hunt": ["zhao_yun"],
	"t2_herb_hoarder": ["dian_wei"],
	"t3_zuofeng_convoy": ["t3_envoy"],
	"t3_taihang_rear": ["zhao_yun"],
	"t3_boss_wancheng": ["zhao_yun"],
	"t4_shia_duel": ["t4_tutor"],
	"t4_xushu_rescue": ["su_qingyi", "zhao_yun", "dian_wei", "xu_shu"],
	"t7_tingwei_jailbreak": ["shi_a_perm"]
}


static func eyewitnesses(id: String, flags: Dictionary) -> Array[String]:
	var people: Array[String] = []
	people.assign(BYSTANDERS.get(id, []))
	if id == "t6_side_han_vault":
		people.append("xu_shu" if flags.get("FLAG_XUSHU_FREE", false) else "shi_a_perm")
	elif id == "t7_tingwei_jailbreak" and flags.get("FLAG_T7_CAI_ESCORT", false):
		people.append("t7_cai_yong")
	elif id == "t7_boss_peiwujiu_final" and flags.get("FLAG_T7_CELL_OPEN", false):
		people.append("gu_chenzhou")
	return people


static func has(id: String) -> bool:
	return ENTRIES.has(id)


static func scene(id: String) -> Dictionary:
	var row: Array = ENTRIES[id]
	return {"anchor": row[0], "enemy": row[1], "friend": row[2], "weapon": row[3],
		"tint": row[4], "wing": row[6] if row.size() > 6 else ""}


static func battlefield(id: String, recon_count := -1) -> String:
	if id in ["t2_boss_bocai", "t2_grass_patrol"] and recon_count >= 0:
		return "field_grassfire" if recon_count >= 2 else "field_straw"
	return ENTRIES[id][5] if ENTRIES.has(id) else ""
