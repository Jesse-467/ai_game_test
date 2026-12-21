@tool
extends RefCounted
## 顺序对应每张图的四行。技能表里只写武学名称与规则，不耦合图集坐标。
const Relics = preload("res://art/story_relics.gd")
const SHEETS := {
	"gifts_and_seals": Relics.GIFTS,
	"arts_changshe": [
		"mengde_sword", "weiwu_whip", "youxia_gale", "polang_lunge",
		"elai_shatter", "halberd_cyclone", "iron_guardian", "wuqin_vitality",
		"qingnang_salvation", "tiger_roar", "tiger_pounce", "puppet_cannon",
		"dark_execution", "heifeng_cleave", "iron_comrade", "tiger_flame_blade"
	],
	"arts_luoyang": [
		"jiangdong_roar", "shadow_sword_step", "ice_toad_snipe", "venom_bloom",
		"bazhen_sword", "yuanzhi_stratagem", "sun_pierce_arrow", "twin_volley",
		"feigong_dome", "duanhan_extinction", "xianzhen_vow", "iron_pride",
		"xiaoyao_halberd", "chitu_snow", "wushuang_halberd", "xiliang_blade"
	],
	"arts_changan": [
		"jinfan_bell", "qitan_dragon_spear", "xianzhen_unbroken", "guhong_jiuzhou",
		"duanhan_final", "xiliang_charge", "reflect_iron_bell", "reflect_taishan",
		"reflect_qiankun", "dispel_break_qi", "dispel_needle_wind", "dispel_taixu",
		"buff_gallop_qi", "buff_steady_mind", "buff_war_drum", "buff_jiuzhou_banner"
	],
	"relics": [
		"dianwei_halberds", "tiger_bracer", "crossbow_string", "ghost_dart",
		"mirror_jade", "nanyang_token", "bronze_tiger", "test_hairpin",
		"imperial_needle_case", "black_iron_vest", "wenhou_pendant", "brocade_bell",
		"taiji_pendant", "chenliu_wine", "army_ration", "qingnang_upright"
	]
}


static func index() -> Dictionary:
	var entries := {}
	for key in SHEETS:
		var icons: Array = SHEETS[key]
		for slot in icons.size():
			entries[icons[slot]] = [key, slot]
	return entries
