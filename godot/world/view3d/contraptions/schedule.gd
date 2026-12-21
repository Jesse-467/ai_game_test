@tool
extends RefCounted
## 机关、时节与剧情的唯一映射。每组 open 取全部成立，end 取任一成立。
## 到达 end 只停止其待机表现，绝不代替玩家完成机关。
const District = preload("res://world/district.gd")
const RefugeeCart = preload("res://world/view3d/contraptions/refugee_cart.gd")
const Lamp = preload("res://world/view3d/contraptions/ridge_lamp.gd")
const Censer = preload("res://world/view3d/contraptions/ridge_censer.gd")
const Banner = preload("res://world/view3d/contraptions/ridge_banner.gd")
const Changshe = preload("res://world/regions/changshe_outskirts.gd")
const GrainCart = preload("res://world/view3d/contraptions/grain_cart.gd")
const Hay = preload("res://world/view3d/contraptions/camp_hay.gd")
const Curtain = preload("res://world/view3d/contraptions/oil_curtain.gd")
const Supplies = preload("res://world/view3d/contraptions/camp_supplies.gd")
const Valley = preload("res://world/view3d/contraptions/valley.gd")
const Wheelhouse = preload("res://world/view3d/contraptions/wheelhouse.gd")
const Vapours = preload("res://world/view3d/contraptions/vapours.gd")
const Moat = preload("res://world/view3d/contraptions/moat.gd")
const Triggers = preload("res://world/view3d/contraptions/triggers.gd")
const Stakes = preload("res://world/view3d/contraptions/bridge_stakes.gd")
const Cellar = preload("res://world/view3d/contraptions/station_cellar.gd")
const Fuse = preload("res://world/view3d/contraptions/bridge_fuse.gd")
const Gatehouse = preload("res://world/view3d/contraptions/gatehouse.gd")
const Scree = preload("res://world/view3d/contraptions/scree.gd")
const Shackles = preload("res://world/view3d/contraptions/shackles.gd")
const Shelter = preload("res://world/view3d/contraptions/shelter.gd")
const Well = preload("res://world/view3d/contraptions/well.gd")
const Archive = preload("res://world/view3d/contraptions/archive.gd")
const Rubble = preload("res://world/view3d/contraptions/rubble.gd")

const CUES := {
	"T2_BOOK": "t2_book_well", "T2_DARK_NEEDLE": "t2_black_well",
	"T3_CUT_OFF": "t3_convoy", "T4_XU_VOW": "t4_chain",
	Fuse.CUE: "t5_fuse", "T7_EMBRACE": "t7_master"
}

## 仅相对真实角色锚点放置的小件。原角色仍归 Actors3D，绝不记进 scene_props。
const BESIDE_CAST := {
	"t3_convoy": Rect2i(0, -2, 3, 1),
	"t4_chain": Rect2i(-1, -1, 3, 1),
	"t7_master": Rect2i(-1, -1, 3, 1),
}

const DISTRICTS := {
	"changshan_village": {
		"season": "T1", "groups": [
			{"open": [], "end": [], "sites": {
				"t1_cart": [RefugeeCart, "CLUE_CS_CART"],
			}},
		],
	},
	"guangzong_camp": {
		"season": "T1", "groups": [
			{"open": ["FLAG_T1_NIGHT_ALERT"], "end": ["FLAG_T1_BOSS_WON", "FLAG_T1_ZHANGLIANG_DEFEATED"], "sites": {
				"t1_lamp": [Lamp, "FLAG_T1_SABOTAGE_LAMP"],
				"t1_incense": [Censer, "FLAG_T1_SABOTAGE_INCENSE"],
				"t1_banner": [Banner, "FLAG_T1_SABOTAGE_FLAG"],
			}},
		],
	},
	"changshe_outskirts": {
		"season": "T2", "groups": [
			{"open": [], "end": [], "sites": {
				"t2_cart": [GrainCart, "CLUE_T2_CART"],
			}},
			{"open": ["FLAG_T2_ROAD_CLEAR"], "end": [], "sites": {
				"t2_supply_box": [Supplies, "CLUE_T2_SUPPLIES"],
			}},
			{"open": ["FLAG_T2_ROAD_CLEAR"], "end": ["FLAG_T2_PATROL_CLEARED", "FLAG_T2_BOCAI_DEFEATED"], "sites": {
				"t2_grass_vat": [Supplies, "FLAG_T2_GRASS_VAT_SETTLED"],
			}},
			{"open": ["FLAG_T2_ROAD_CLEAR"], "end": ["FLAG_T2_BOCAI_DEFEATED"], "sites": {
				"t2_fire_west": [Hay, Changshe.FIRE_SITES.t2_fire_west],
				"t2_fire_middle": [Hay, Changshe.FIRE_SITES.t2_fire_middle],
				"t2_fire_east": [Curtain, Changshe.FIRE_SITES.t2_fire_east],
			}},
		],
	},
	"yingchuan_academy": {
		"season": "T2", "groups": [
			{"open": [], "end": [], "sites": {
				"t2_book_well": [Well, "CLUE_T2_BOOK"],
			}},
		],
	},
	"changshe_market": {
		"season": "T2", "groups": [
			{"open": [], "end": [], "sites": {
				"t2_black_well": [Well, "CLUE_T2_POISON_WELL"],
			}},
		],
	},
	"jiwu_valley": {
		"season": "T2", "groups": [
			{"open": ["FLAG_T2_TRAPS_STARTED"], "end": ["FLAG_T2_PURSUIT_WON"], "sites": {
				"t2_log": [Valley, "FLAG_T2_TRAP_LOG"],
				"t2_rope": [Valley, "FLAG_T2_TRAP_ROPE"],
			}},
		],
	},
	"yingchuan_shrine": {
		"season": "T2", "groups": [
			{"open": ["FLAG_T2_SHRINE_OPEN"], "end": [], "sites": {
				"t2_dart_tiles": [Triggers, "FLAG_T2_SHRINE_DARTS_OFF"],
				"t2_furnace": [Wheelhouse, "FLAG_T2_SHRINE_FURNACE_BROKEN"],
			}},
		],
	},
	"guangzong_front": {
		"season": "T3", "groups": [
			{"open": ["FLAG_T3_CAGE_MET"], "end": ["FLAG_T3_CONVOY_WON"], "sites": {
				"t3_rock": [Scree, "FLAG_T3_CONVOY_ROCK"],
			}},
			{"open": ["FLAG_T3_CAGE_MET", "FLAG_T3_CONVOY_ROCK"], "end": ["FLAG_T3_CONVOY_WON"], "sites": {
				"t3_convoy": [Scree, "FLAG_T3_CONVOY_WON"],
			}},
			{"open": ["FLAG_T3_BAG_OPEN"], "end": ["FLAG_T3_WANG_ROUTED", "FLAG_T3_GUANGZONG_DONE"], "sites": {
				"t3_boulder": [Scree, "FLAG_T3_CLEARED_ESCAPE_PATH"],
			}},
		],
	},
	"wancheng": {
		"season": "T3", "groups": [
			{"open": ["FLAG_T3_SUN_MET"], "end": ["FLAG_T3_WANCHENG_WON"], "sites": {
				"t3_oil_pipe": [Moat, "FLAG_T3_WANCHENG_OIL_OFF"],
				"t3_smoke_vessel": [Vapours, "CLUE_T3_SMOKE_CLEARED"],
				"t3_arrow_pile": [Moat, "FLAG_T3_WANCHENG_ARROWS_BURNED"],
			}},
		],
	},
	"yingchuan_court": {
		"season": "T4", "groups": [
			{"open": ["FLAG_T4_COURT_REACHED"], "end": ["FLAG_T4_COURT_DONE", "FLAG_T4_EXECUTION_DOWN"], "sites": {
				"t4_bolt_w": [Triggers, "FLAG_T4_BOLT_W"],
				"t4_bolt_e": [Triggers, "FLAG_T4_BOLT_E"],
				"t4_bolt_n": [Triggers, "FLAG_T4_BOLT_N"],
				"t4_bolt_s": [Triggers, "FLAG_T4_BOLT_S"],
			}},
			{"open": ["FLAG_T4_EXECUTION_DOWN"], "end": [], "sites": {
				"t4_chain": [Shackles, "FLAG_XUSHU_FREE"],
			}},
		],
	},
	"luoyang": {
		"season": "T4", "groups": [
			{"open": ["FLAG_T4_HQ_OPEN"], "end": ["FLAG_T4_PEIWUJIU_MET"], "sites": {
				"t4_gear": [Wheelhouse, "FLAG_T4_HQ_TRAPS_OFF"],
				"t4_pool": [Vapours, "FLAG_T4_HQ_POISON_BURNED"],
			}},
		],
	},
	"chenliu_bridge": {
		"season": "T5", "groups": [
			{"open": ["FLAG_T5_BRIDGE_READY"], "end": ["FLAG_T5_LUBU_HELD"], "sites": {
				"t5_stakes": [Stakes, "FLAG_T5_BRIDGE_STAKES"],
				"t5_cellar": [Cellar, "FLAG_T5_CELLAR_OPEN"],
			}},
			{"open": ["FLAG_T5_LUBU_HELD"], "end": [], "sites": {
				"t5_fuse": [Fuse, "FLAG_T5_BRIDGE_BROKEN"],
			}},
		],
	},
	"luoyang_ruins": {
		"season": "T6", "groups": [
			{"open": ["FLAG_T6_YANGREN_DONE"], "end": [], "sites": {
				"t6_infirmary": [Shelter, "FLAG_T6_MEDICAL_HUT"],
			}},
			{"open": ["FLAG_T6_MEDICAL_HUT"], "end": [], "sites": {
				"t6_water": [Well, "CLUE_T6_WATER"],
				"t6_books": [Archive, "CLUE_T6_BOOKS"],
			}},
			{"open": ["CLUE_T6_WATER"], "end": [], "sites": {
				"t6_clutter": [Rubble, "FLAG_T6_CLEARED_RUBBLE"],
			}},
			{"open": ["FLAG_T6_FIRE_SAVED", "CLUE_T6_CHAIN"], "end": [], "sites": {
				"t6_hidden_path": [Rubble, "CLUE_T6_PASSAGE"],
			}},
		],
	},
	"meiwu": {
		"season": "T7", "groups": [
			{"open": ["FLAG_T7_MEIWU_ENTERED"], "end": ["FLAG_T7_PEI_DEFEATED"], "sites": {
				"t7_crossbows": [Wheelhouse, "FLAG_T7_MEIWU_TRAPS_OFF"],
			}},
			# 石门一开就能看见锁链。解救仍须剧情确认击退裴无咎并选中扶师。
			{"open": ["FLAG_T7_CELL_OPEN"], "end": [], "sites": {
				"t7_master": [Shackles, "FLAG_T7_MASTER_RESCUED"],
			}},
		],
	},
	"changan": {
		"season": "T7", "groups": [
			{"open": ["FLAG_T7_GATE_ALERT"], "end": ["FLAG_CHANGAN_SAVED"], "sites": {
				"t7_stakes": [Gatehouse, "FLAG_T7_STAKES_FIRST"],
			}},
			{"open": ["FLAG_T7_STAKES_FIRST"], "end": ["FLAG_CHANGAN_SAVED"], "sites": {
				"t7_stakes_second": [Gatehouse, "FLAG_T7_GATE_STAKES"],
			}},
			{"open": ["FLAG_T7_GATE_ALERT", "FLAG_XUSHU_FREE"], "end": ["FLAG_CHANGAN_SAVED"], "sites": {
				"t7_form": [Gatehouse, "FLAG_T7_GATE_FORMATION"],
			}},
		],
	},
}


static func for_district(district: District) -> Dictionary:
	var chapter: Dictionary = DISTRICTS.get(district.id, {})
	var sites := {}
	if chapter.is_empty() or chapter.season != district.season:
		return sites
	for group: Dictionary in chapter.groups:
		for id: String in group.sites:
			var record: Array = group.sites[id]
			sites[id] = {"model": record[0], "flag": record[1], "open": group.open, "end": group.end}
	return sites


static func available(record: Dictionary, flags: Dictionary) -> bool:
	for key: String in record.open:
		if not flags.get(key, false):
			return false
	return true


static func retired(record: Dictionary, flags: Dictionary) -> bool:
	for key: String in record.end:
		if flags.get(key, false):
			return true
	return false
