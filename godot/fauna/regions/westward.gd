extends RefCounted
## 军粮、前线与西迁。废都只余几头城门口的驮畜，关前溪道和旧堡留空。

const HERDS := {
	"suanzao": [
		["southern_horses", Rect2i(53, 52, 5, 5), ["horse", "horse"]],
		["visitors", Rect2i(36, 53, 6, 5), ["horse", "white_horse"]],
		["tack", Rect2i(65, 47, 7, 6), ["horse", "horse"]],
		["mess", Rect2i(28, 47, 8, 6), ["chicken", "chicken"]],
		["displaced", Rect2i(12, 48, 8, 5), ["donkey", "goat"]],
		["supply", Rect2i(13, 32, 8, 6), ["ox", "ox", "donkey"]],
		["flag", Rect2i(59, 35, 10, 6), ["horse", "white_horse"]],
		["east", Rect2i(77, 36, 9, 5), ["horse", "horse"]],
		["upper", Rect2i(64, 21, 10, 5), ["horse", "donkey"]],
		["upper_east", Rect2i(76, 28, 9, 5), ["horse", "horse"]]
	],
	"yangren": [
		["scouts", Rect2i(38, 60, 6, 5), ["horse", "white_horse"]],
		["dispatch", Rect2i(52, 59, 8, 6), ["horse"]],
		["wagons", Rect2i(25, 51, 7, 5), ["ox", "donkey"]],
		["lamps", Rect2i(31, 43, 7, 5), ["horse", "horse"]],
		["pack", Rect2i(55, 43, 7, 6), ["donkey"]],
		["stable", Rect2i(70, 48, 10, 7), ["horse", "horse", "horse"]]
	],
	"luoyang_ruins": [
		["exile", Rect2i(24, 58, 10, 5), ["donkey"]],
		["scraps", Rect2i(57, 58, 9, 5), ["ox"]]
	],
	"hangu": [
		["caravan", Rect2i(48, 56, 6, 5), ["donkey", "donkey"]],
		["fodder", Rect2i(59, 55, 8, 5), ["ox", "goat"]],
		["mounts", Rect2i(37, 28, 6, 6), ["horse", "donkey"]],
		["pass", Rect2i(51, 18, 7, 5), ["horse", "white_horse"]]
	]
}

const ARRIVALS := {
	"suanzao": [
		["FLAG_T6_GRAIN_RESTORED", ["escorts", Rect2i(27, 35, 8, 5), ["ox", "horse"]]]
	],
	"yangren": [
		["FLAG_T6_GRAIN_DELIVERED", ["food", Rect2i(25, 58, 7, 6), ["ox", "ox"]]],
		["FLAG_T6_GAOSHUN_MERCY", ["litters", Rect2i(63, 52, 7, 6), ["donkey"]]]
	],
	"luoyang_ruins": [
		["FLAG_T6_FIRE_SAVED", ["relief", Rect2i(63, 43, 8, 6), ["donkey"]]]
	]
}

const ALARMS := {
	"suanzao": [
		["FLAG_T6_CAO_RETURNED", "FLAG_T6_ALLIANCE_DONE", Vector2i(54, 40), 16]
	],
	"yangren": [
		["FLAG_T6_SUN_MET", "FLAG_T6_HUAXIONG_DOWN", Vector2i(47, 39), 18]
	],
	"luoyang_ruins": [
		["FLAG_T6_MEDICAL_HUT", "FLAG_T6_FIRE_SAVED", Vector2i(41, 50), 21]
	]
}
