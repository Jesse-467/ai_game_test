extends RefCounted
## 长社、颍川、陈留。饮水停在可站的岸边，坐骑活动范围不跨山道机关或巡哨区域。

const HERDS := {
	"changshe_outskirts": [
		["road_litter", Rect2i(8, 36, 5, 4), ["chicken", "chicken"]],
		["stubble", Rect2i(8, 21, 9, 6), ["ox", "goat"]],
		["west_reins", Rect2i(24, 18, 5, 6), ["horse", "horse"]],
		["ford", Rect2i(11, 43, 5, 4), ["duck", "duck", "goose"]],
		["low_bank", Rect2i(7, 49, 6, 6), ["ox", "chicken", "chicken"]],
		["barley", Rect2i(25, 47, 8, 5), ["donkey", "goat", "goat"]],
		["road_horses", Rect2i(46, 34, 8, 5), ["horse", "white_horse"]],
		["han_mules", Rect2i(38, 45, 7, 4), ["donkey", "ox"]],
		["mess", Rect2i(53, 51, 7, 5), ["chicken", "chicken", "chicken"]],
		["riders", Rect2i(65, 54, 10, 4), ["horse", "horse", "white_horse"]],
		["east_grass", Rect2i(78, 35, 10, 5), ["horse", "donkey"]]
	],
	"yingchuan_academy": [
		["travelers", Rect2i(53, 61, 10, 5), ["donkey", "horse"]],
		["gate", Rect2i(38, 60, 6, 5), ["chicken", "chicken"]],
		["goose_pond", Rect2i(32, 45, 11, 3), ["goose", "goose", "duck"]],
		["south_bank", Rect2i(55, 55, 9, 4), ["duck", "duck", "duck"]],
		["east_bank", Rect2i(71, 44, 8, 4), ["goose", "duck"]],
		["grove", Rect2i(18, 27, 7, 6), ["chicken", "chicken", "chicken"]],
		["bamboo", Rect2i(13, 35, 7, 5), ["goat", "goat"]]
	],
	"changshe_market": [
		["south_post", Rect2i(53, 62, 9, 5), ["horse", "donkey"]],
		["bread", Rect2i(35, 60, 9, 4), ["chicken", "chicken", "chicken"]],
		["herbs", Rect2i(25, 46, 7, 6), ["donkey", "goat"]],
		["inn", Rect2i(41, 48, 5, 5), ["chicken", "chicken"]],
		["east_cart", Rect2i(58, 48, 6, 5), ["ox", "donkey"]],
		["stage", Rect2i(61, 39, 7, 5), ["chicken", "chicken"]],
		["flour", Rect2i(34, 32, 6, 6), ["ox"]],
		["neighbors", Rect2i(25, 28, 6, 6), ["chicken", "chicken", "goat"]],
		["farmland", Rect2i(10, 20, 11, 6), ["ox", "goat", "goat"]],
		["home", Rect2i(13, 33, 8, 5), ["chicken", "chicken", "chicken"]],
		["east_road", Rect2i(70, 37, 9, 4), ["horse", "white_horse"]],
		["infirmary_cart", Rect2i(27, 17, 6, 4), ["donkey"]]
	],
	"jiwu_valley": [
		["couriers", Rect2i(52, 58, 7, 5), ["donkey", "donkey"]],
		["bamboo", Rect2i(36, 54, 9, 5), ["goat", "goat"]],
		["stream", Rect2i(28, 39, 10, 4), ["duck", "duck", "goose"]],
		["rocks", Rect2i(41, 47, 6, 5), ["chicken", "chicken"]],
		["shelter", Rect2i(67, 27, 8, 6), ["horse", "donkey"]],
		["ridge", Rect2i(49, 23, 7, 6), ["goat", "goat"]]
	],
	"herb_valley": [
		["herb_carriers", Rect2i(53, 56, 7, 5), ["donkey"]],
		["garden", Rect2i(26, 38, 8, 6), ["goat", "goat"]],
		["bridge", Rect2i(37, 44, 6, 4), ["duck", "duck"]],
		["pool", Rect2i(58, 35, 6, 5), ["goose", "duck", "duck"]],
		["meadow", Rect2i(62, 50, 8, 6), ["goat", "goat", "goat"]]
	],
	"yingchuan_shrine": [
		["south_path", Rect2i(33, 61, 9, 5), ["goat", "goat"]]
	]
}

const ARRIVALS := {
	"changshe_outskirts": [
		["FLAG_T2_BOCAI_DEFEATED", ["relay", Rect2i(58, 38, 9, 4), ["horse", "horse"]]]
	],
	"changshe_market": [
		["FLAG_T2_MEDICINE_RETURN", ["relief", Rect2i(53, 24, 7, 4), ["donkey"]]]
	],
	"jiwu_valley": [
		["FLAG_T2_DIANWEI_JOINED", ["homebound", Rect2i(45, 28, 7, 4), ["horse"]]]
	]
}

# 每行依次为起始标记、解除标记、声源格、惊动半径（格）。
const ALARMS := {
	"changshe_outskirts": [
		["FLAG_T2_FIRE_WEST", "FLAG_T2_BOCAI_DEFEATED", Vector2i(33, 21), 14],
		["FLAG_T2_FIRE_MIDDLE", "FLAG_T2_BOCAI_DEFEATED", Vector2i(48, 16), 23],
		["FLAG_T2_FIRE_EAST", "FLAG_T2_BOCAI_DEFEATED", Vector2i(68, 13), 28]
	],
	"yingchuan_academy": [["FLAG_T2_ACADEMY_ALERT", "FLAG_T2_ACADEMY_SOLVED", Vector2i(47, 25), 23]],
	"changshe_market": [
		["FLAG_T2_HERB_LOCK", "FLAG_T2_HERB_WON", Vector2i(71, 51), 15],
		["FLAG_T2_HUA_MET", "FLAG_T2_PLAGUE_CURED", Vector2i(43, 19), 16]
	],
	"jiwu_valley": [["FLAG_T2_TRAPS_STARTED", "FLAG_T2_PURSUIT_WON", Vector2i(61, 40), 18]],
	"yingchuan_shrine": [["FLAG_T2_SHRINE_OPEN", "FLAG_T2_DECODED", Vector2i(47, 51), 18]]
}
