extends RefCounted
## 洛阳、颍川与北海。宫门、后巷、法场、书房和诸处潜行点一律空出。

const HERDS := {
	"luoyang": [
		["south_gate", Rect2i(48, 56, 6, 4), ["horse", "white_horse"]],
		["old_lane", Rect2i(29, 56, 6, 6), ["chicken", "chicken"]],
		["west_stall", Rect2i(12, 51, 8, 5), ["donkey", "goat"]],
		["bakery", Rect2i(22, 40, 6, 6), ["chicken", "chicken", "chicken"]],
		["caravan", Rect2i(12, 58, 7, 5), ["donkey", "ox"]],
		["west_home", Rect2i(31, 44, 7, 5), ["horse"]],
		["scholars", Rect2i(43, 48, 9, 4), ["donkey"]],
		["groom", Rect2i(36, 28, 7, 5), ["horse", "horse"]],
		["east_lane", Rect2i(64, 56, 6, 6), ["chicken", "chicken"]],
		["east_home", Rect2i(78, 51, 7, 5), ["goat", "goat"]]
	],
	"yingchuan_court": [
		["lantern", Rect2i(30, 59, 10, 6), ["donkey"]],
		["grooms", Rect2i(55, 60, 10, 6), ["horse", "horse"]]
	],
	"beihai": [
		["traders", Rect2i(52, 61, 7, 5), ["donkey", "ox"]],
		["boat_yard", Rect2i(32, 57, 10, 4), ["duck", "duck", "duck"]],
		["net", Rect2i(60, 56, 10, 4), ["goose", "goose", "duck"]],
		["timber", Rect2i(19, 57, 8, 6), ["ox", "donkey"]],
		["west_cart", Rect2i(27, 40, 8, 6), ["donkey", "horse"]],
		["east_cart", Rect2i(55, 41, 9, 6), ["horse", "horse"]],
		["port", Rect2i(63, 35, 7, 5), ["duck", "goose"]],
		["north_post", Rect2i(22, 28, 9, 5), ["horse", "donkey"]],
		["salt", Rect2i(20, 22, 9, 5), ["ox"]],
		["stalls", Rect2i(11, 15, 9, 4), ["chicken", "chicken", "chicken"]]
	]
}

const ARRIVALS := {
	"luoyang": [
		["FLAG_T4_BEIHAI_DEPART", ["messengers", Rect2i(30, 25, 5, 6), ["horse"]]]
	],
	"beihai": [
		["FLAG_T4_BEIHAI_ACCEPTED", ["spare", Rect2i(40, 36, 6, 5), ["white_horse"]]]
	]
}

const ALARMS := {
	"luoyang": [["FLAG_T4_COUP", "FLAG_T4_COMPLETED", Vector2i(49, 28), 25]],
	"yingchuan_court": [["FLAG_T4_EXECUTION_DOWN", "FLAG_T4_COURT_DONE", Vector2i(47, 53), 18]],
	"beihai": [["FLAG_T4_BEIHAI_ACCEPTED", "FLAG_T4_BEIHAI_DEPART", Vector2i(38, 33), 13]]
}
