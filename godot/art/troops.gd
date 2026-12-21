@tool
extends RefCounted
## 兵种读取真实出战角色编号。追兵、增援和被替换的卫兵按当场身份取图。
## 旧的 artId 只作兜底，避免各章共用的占位甲士覆盖实际兵种。
const VANGUARD := [
	"yellow_rider", "yellow_shield", "yellow_spear", "yellow_patrol",
	"dagger_shadow", "crossbow_shadow", "poison_physician", "flame_sorcerer",
	"sealed_guard", "black_armour", "shock_infantry", "ram_bearer",
	"stone_watch", "wood_sword", "dao_acolyte", "black_archer"
]
const COLUMNS := [
	"liang_cavalry", "wolf_horse", "mounted_archer", "dark_rider",
	"county_runner", "martial_coach", "county_captain", "spear_bailiff",
	"western_axe", "sword_student", "river_raider", "jiangdong_veteran",
	"transport_officer", "arson_captain", "torch_engineer", "western_sergeant"
]
const MOUNTED := ["t7_fanchou", "yellow_lance", "yellow_rider", "liang_cavalry", "wolf_horse", "mounted_archer", "dark_rider"]
const TITLES := {
	"t2_captain": "yellow_shield", "t2_firemaster": "flame_sorcerer", "t2_crossbow": "crossbow_shadow",
	"t2_well_chief": "shadow_agent", "t2_wang_coach": "martial_coach", "t2_officer": "county_captain",
	"t2_constable": "county_captain", "t2_heavy": "county_captain", "t2_black_chief": "transport_officer",
	"t2_brigand": "shadow_agent", "t2_fugitives": "shadow_agent", "t2_pursuit": "transport_officer",
	"t3_transport_leader": "transport_officer", "t3_warden": "yellow_shield", "t3_spear": "yellow_spear",
	"t3_oil_master": "flame_sorcerer", "t3_archer": "black_archer", "t3_rear": "liang_cavalry",
	"t4_cleaner": "shadow_agent", "t4_clinic_chief": "shadow_agent", "t4_assassin_chief": "shadow_agent",
	"t4_fireworker": "torch_engineer", "t4_clinic_dart": "dagger_shadow",
	"t4_alchemist": "poison_physician", "t4_assassin": "dagger_shadow",
	"t4_cavalry_lead": "liang_cavalry", "t4_wood": "liang_cavalry", "t4_execution": "t4_executioner",
	"t5_riders": "dark_rider", "t5_rider_lead": "dark_rider",
	"t6_arson_lead": "arson_captain", "t6_arsonists": "arson_captain", "t6_veteran": "shock_infantry",
	"t7_jail_lead": "western_sergeant", "t7_warden": "western_sergeant",
	"t7_alchemist": "poison_physician", "t7_shadow": "dagger_shadow", "t7_ironguard": "shock_infantry"
}
const GROUPS := {
	"t2_road": "yellow_rider", "t2_relief": "yellow_shield", "t2_watch": "yellow_patrol",
	"t2_spear_guard": "spear_bailiff", "t2_spear": "yellow_spear", "t2_well_blade": "dagger_shadow",
	"t2_spy": "dagger_shadow", "t2_store_toxin": "poison_physician", "t2_store_guard": "sealed_guard",
	"t2_bailiff": "county_runner", "t2_shadow": "dagger_shadow", "t2_sword_puppet": "wood_sword",
	"t3_escort": "black_armour", "t3_crossbow": "crossbow_shadow", "t3_guard": "sealed_guard",
	"t3_shadow": "dagger_shadow", "t3_auxiliary": "dagger_shadow",
	"t3_horse": "liang_cavalry", "t3_light_horse": "dark_rider", "t3_stone": "stone_watch",
	"t3_jiangdong": "jiangdong_veteran", "t4_student": "sword_student", "t4_shadow": "dagger_shadow",
	"t4_enforcer": "crossbow_shadow", "t4_jailer": "sealed_guard", "t4_county_relief": "spear_bailiff",
	"t4_archer": "black_archer", "t4_mail": "black_armour", "t4_clinic_guard": "sealed_guard",
	"t4_deadman": "dagger_shadow", "t4_gold_guard": "black_armour",
	"t5_plunder": "liang_cavalry", "t5_rider": "liang_cavalry", "t5_wolf_rider": "wolf_horse",
	"t5_guard": "shock_infantry", "t6_shock": "shock_infantry", "t6_lancer": "liang_cavalry",
	"t6_archer": "mounted_archer", "t6_axe": "western_axe", "t6_fire_shadow": "dagger_shadow",
	"t6_sailor": "river_raider", "t6_sword_echo": "t6_sword_spirit", "t6_taiji_acolyte": "dao_acolyte",
	"t7_horse": "liang_cavalry", "t7_guard": "black_armour", "t7_ram": "ram_bearer"
}


static func identity(id: String) -> String:
	if TITLES.has(id):
		return TITLES[id]
	if id in VANGUARD or id in COLUMNS or id == "yellow_lance":
		return id
	if id.begins_with("t2_road_"):
		return "yellow_rider" if id == "t2_road_lead" else "yellow_lance"
	# 单个未带序号的 t2_spy 指书童本人，t4_archer 指太史慈。后缀区分同名部下。
	var split := id.rfind("_")
	if split > 0:
		var troop := id.left(split)
		if GROUPS.has(troop):
			return GROUPS[troop]
	if id in ["t2_relief", "t4_county_relief"]:
		return GROUPS[id]
	return ""


static func slot(id: String) -> Array:
	if id == "yellow_lance":
		return ["vanguard", VANGUARD.find("yellow_rider")]
	if id in VANGUARD:
		return ["vanguard", VANGUARD.find(id)]
	if id in COLUMNS:
		return ["columns", COLUMNS.find(id)]
	return []
