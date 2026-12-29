@tool
extends RefCounted
## 物证使用本身的名称查找原画，地点与对白共用同一组器物。脚底按源图像素测得。
const GIFTS := [
	"taixue_powder", "xuanyang_elixir", "bingxin_elixir", "longhu_elixir",
	"jiuqiao_elixir", "hugu_elixir", "xiliang_elixir", "taiqing_elixir",
	"mengde_march", "huben_bell", "wuqin_guide", "last_letter",
	"wet_files", "cracked_wax", "bribe_book", "tiger_plan"
]
const GROUPS := {
	"gifts_and_seals": GIFTS,
	"evidence_journey": [
		"canvas", "cloth_corner", "pine_cord", "jade_pestle",
		"remittance", "traveller_pass", "dark_note", "singed",
		"cloud_token", "north_plea", "governor_complaint", "needle_text",
		"jingling", "scar", "mail", "tiger_decree"
	],
	"evidence_central": [
		"violet", "blue", "milky", "clear",
		"crane", "beak", "dispatch", "ruler",
		"pouch", "opened", "lock", "wheel",
		"jade_seal", "red_arrow", "map", "broken"
	],
	"evidence_witness": [
		"catch", "musk", "cord", "whistle",
		"bucket", "collar", "saddle", "box",
		"paw", "fur", "cloud", "charm",
		"ledger", "stock", "cauldron", "letter"
	],
	"evidence_fate": [
		"edict", "treasure", "manacle", "seal",
		"documents", "disguise", "manuscript", "banner",
		"cogs", "qilin", "furnace", "oil",
		"wrap", "medicine", "hook", "zither"
	]
}
const BASES := {
	"gifts_and_seals": [299,292,289,289,609,609,603,614,907,919,919,917,1230,1221,1226,1228],
	"evidence_journey": [283,290,254,297,596,614,569,587,914,920,916,905,1212,1222,1217,1220],
	"evidence_central": [283,281,289,285,615,616,606,601,914,911,907,924,1237,1235,1232,1227],
	"evidence_witness": [288,274,280,291,601,597,607,569,909,875,869,897,1229,1221,1226,1220],
	"evidence_fate": [284,306,306,317,617,617,612,626,902,902,900,909,1209,1205,1201,1216]
}
const EVIDENCE := {
	"t2_fabric": "cloth_corner", "t2_short_cord": "pine_cord", "t7_clothes": "disguise",
	"ev_t2_canvas": "canvas", "ev_t2_money": "remittance", "ev_t2_pass": "traveller_pass",
	"ev_t2_mortar": "jade_pestle", "ev_t3_dong": "documents", "ev_t3_fragment": "singed",
	"ev_t4_traitor": "cloud_token", "ev_t4_urgent": "dark_note",
	"ev_t6_passage": "scar", "ev_t6_blade": "manuscript", "ev_t6_bell": "jingling",
	"t2_violet": "violet", "t2_blue": "blue", "t2_sweet": "clear",
	"ev_t2_oil": "cracked_wax", "ev_t2_map": "map", "ev_t2_window": "catch",
	"ev_t2_musk": "musk", "ev_t2_cloth": "cord", "ev_t2_hand": "whistle",
	"ev_t2_book": "wet_files", "ev_t2_note": "collar", "ev_t2_ledger": "ledger",
	"ev_t2_letter": "letter", "ev_t2_roster": "manuscript", "ev_t2_red": "edict",
	"ev_t2_bronze_dispatch": "dispatch", "ev_t2_decoded": "documents",
	"ev_t2_plea": "documents", "ev_t2_guojia_bag": "pouch",
	"ev_t3_edict": "tiger_decree", "ev_t3_lu_plan": "map", "ev_t3_grain": "ledger", "ev_t3_fake": "box",
	"ev_t3_accounts": "bribe_book", "ev_t3_bribe": "dark_note", "ev_t3_bag_open": "opened",
	"ev_t3_forgery": "edict", "ev_t3_pledge": "seal",
	"ev_t4_seal": "seal", "ev_t4_trace": "charm", "ev_t4_music": "zither",
	"ev_t4_revision": "documents", "ev_t4_longhu": "longhu_elixir", "ev_t4_beihai": "north_plea",
	"ev_t4_memorial": "governor_complaint", "ev_t4_tome": "map", "ev_t4_clinic": "needle_text",
	"ev_t4_ballad": "zither", "ev_t5_message": "last_letter", "ev_t5_talk": "catch", "ev_t5_snow": "hugu_elixir",
	"ev_t5_proclamation": "documents", "ev_t6_freight": "stock", "ev_t6_ledger": "ledger",
	"ev_t6_relief": "documents", "ev_t6_books": "manuscript", "ev_t6_yuan": "edict",
	"ev_t6_map": "map", "ev_t6_arrow": "red_arrow", "ev_t6_brass": "tiger_plan",
	"ev_t7_old_map": "map", "ev_t7_vault": "treasure", "ev_t7_last": "ruler",
	"ev_t7_manuscript": "manuscript"
}
## 地点器物以米记录可见高度，投影不参与积分、转向或交互位置计算。
const SITES := {
	"t2_supply_box": ["box", 0.72], "t2_oil_seal": ["oil", 0.86], "t2_window": ["catch", 0.9],
	"t2_recess": ["musk", 0.61], "t2_pillow": ["cloth_corner", 0.44], "t2_cord": ["pine_cord", 0.45], "t2_basket": ["manuscript", 0.68], "t2_book_well": ["bucket", 0.86],
	"t2_spy_body": ["collar", 0.62], "t2_herb_lock": ["lock", 0.63], "t2_warehouse": ["stock", 1.06], "t2_medicine_cart": ["stock", 1.04],
	"t2_ledger": ["box", 0.68], "t2_cauldron": ["cauldron", 1.16], "t2_scrap": ["letter", 0.52],
	"t2_rope": ["cord", 0.68], "t2_paw": ["paw", 0.86], "t2_fur": ["fur", 0.62],
	"t2_herb_violet": ["violet", 0.85], "t2_herb_blue": ["blue", 0.78],
	"t2_herb_milky": ["milky", 0.85], "t2_herb_clear": ["clear", 0.85],
	"t2_moss_box": ["box", 0.72], "t2_crane": ["crane", 1.12], "t2_iron_gate": ["wheel", 0.84],
	"t2_furnace": ["furnace", 1.22], "t2_shrine_lamp": ["qilin", 0.74],
	"t2_shrine_case": ["box", 0.81], "t2_shrine_cabinet": ["medicine", 0.62],
	"t2_roster": ["manuscript", 0.62], "t2_red_ink": ["edict", 0.6], "t2_dispatch": ["dispatch", 0.68],
	"t3_decoy": ["box", 0.89], "t3_saddle": ["saddle", 0.83], "t3_order": ["edict", 0.59],
	"t3_porridge": ["cauldron", 1.26], "t3_smoke_vessel": ["oil", 0.88], "t3_arrow_pile": ["red_arrow", 0.9],
	"t4_blood_cloud": ["cloud", 0.58], "t4_charm": ["charm", 0.56], "t4_post": ["governor_complaint", 0.66],
	"t4_pool": ["cauldron", 1.2], "t4_gear": ["cogs", 0.89], "t4_vault": ["box", 0.91],
	"t4_bronze_gate": ["wheel", 0.95], "t4_armor": ["box", 0.82], "t4_petition": ["north_plea", 0.70],
	"t5_leave": ["hook", 0.75], "t5_pill": ["hugu_elixir", 0.71], "t5_window": ["catch", 0.97],
	"t6_ledger": ["ledger", 0.71], "t6_ginseng": ["xiliang_elixir", 0.65], "t6_books": ["manuscript", 0.89],
	"t6_seal_item": ["jade_seal", 0.75], "t6_yuan": ["documents", 0.68], "t6_arrow": ["red_arrow", 0.71],
	"t6_map": ["map", 0.92], "t6_bronze_gate": ["cogs", 0.92],
	"t7_map": ["map", 0.84], "t7_crossbows": ["cogs", 1.02], "t7_lamp": ["qilin", 0.93],
	"t7_elixir": ["taiqing_elixir", 0.68], "t7_cell_gate": ["lock", 0.79], "t7_disguise": ["disguise", 0.92],
	"t7_lock_1": ["lock", 0.59], "t7_lock_2": ["lock", 0.59], "t7_lock_3": ["lock", 0.59]
}
const CUTS := {
	"T2_OIL_CURTAIN": "oil", "T2_WATCH_HAND": "whistle", "T2_DUTY_BOOK": "ledger",
	"T4_GEAR": "cogs", "T5_PILL": "hugu_elixir", "T6_GINSENG": "xiliang_elixir",
	"T7_DARKNESS": "map", "T7_LAMP": "qilin", "T7_SUBSTITUTE": "disguise",
	"T7_LOCK_1": "lock", "T7_LOCK_2": "lock", "T7_LOCK_3": "lock",
	"T2_CATCH": "catch", "T2_SCENT": "musk", "T2_BEDDING": "cord",
	"T2_BOOK": "wet_files", "T2_TAG": "collar", "T2_LOCK": "lock",
	"T2_HOARD": "stock", "T2_LEDGER": "ledger", "T2_CAULDRON": "cauldron",
	"T2_HERB_VIOLET": "violet", "T2_HERB_BLUE": "blue",
	"T2_HERB_MILKY": "milky", "T2_HERB_CLEAR": "clear",
	"T2_CRANE": "crane", "T2_BEAK": "beak", "T2_LAMP": "qilin", "T2_FURNACE": "furnace",
	"T2_SEIZE": "dispatch", "T2_WAX": "dispatch", "T2_RULER": "ruler",
	"T3_DECOY": "box", "T3_SADDLE_HINT": "saddle", "T3_SADDLE": "bribe_book",
	"T3_UNSEAL": "pouch",
	"T4_POST": "governor_complaint", "T4_DISGUISE": "disguise", "T4_HOARD": "treasure",
	"T4_POOL": "cauldron", "T4_CHAIN": "manacle", "T4_ODE": "zither", "T4_NEEDLE_CASE": "needle_text",
	"T5_CLIMB": "hook", "T5_ROPE": "cord",
	"T6_WRAP": "wrap", "T6_BOOKS": "manuscript", "T6_BANNER": "tiger_plan",
	"T7_CROSSBOW": "cogs", "T7_STOP_BOLTS": "cogs", "T7_WORKERS": "cord", "T7_VAULT": "taiqing_elixir",
	"T7_RESCUE_MASTER": "manacle", "T7_PRISON_CLOTHES": "disguise", "T7_MANUSCRIPT": "manuscript"
}

const CLOSEUPS := {
	"T5_LU": ["", "last_letter"],
	"T2_MAP_RETURN": ["map"], "T3_LU": ["", "", "", "", "", "map"],
	"T4_MUSIC": ["zither"], "T5_MARK": ["cloud_token"],
	"T4_DOCTOR_THANKS": ["", "needle_text"],
	"T2_LAST_LETTER": ["letter"], "T2_PARTING": ["", "pouch"],
	"T5_FLEE": ["hook"], "T6_JADE_SEAL": ["jade_seal"],
	"T6_REPLY_3": ["red_arrow", "map", "mail"]
}


static func closeup(part: String, beat: int) -> String:
	if part in CLOSEUPS:
		var entries: Array = CLOSEUPS[part]
		return entries[beat] if beat >= 0 and beat < entries.size() else ""
	return CUTS.get(part, "")


static func index() -> Dictionary:
	var results := {}
	for sheet in GROUPS:
		var contents: Array = GROUPS[sheet]
		for i in contents.size():
			results[contents[i]] = {"sheet": sheet, "index": i, "base": BASES[sheet][i]}
	return results
