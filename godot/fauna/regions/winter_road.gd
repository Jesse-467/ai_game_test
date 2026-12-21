extends RefCounted
## 宵禁以后不再有成群散养的家禽。断桥两边各自成群，危险到来时只在同岸后退。
const HERDS := {
	"luoyang_curfew": [
		["west", Rect2i(11, 53, 7, 6), ["donkey"]],
		["south", Rect2i(30, 56, 7, 6), ["horse"]],
		["east", Rect2i(71, 52, 8, 5), ["ox"]]
	],
	"chenliu_bridge": [
		["west_drag", Rect2i(39, 62, 6, 4), ["donkey", "donkey"]],
		["woodland", Rect2i(22, 56, 7, 5), ["goat", "goat"]],
		["east_horses", Rect2i(70, 39, 8, 5), ["horse", "horse"]],
		["carriers", Rect2i(81, 37, 8, 6), ["ox", "donkey"]],
		["stable", Rect2i(74, 46, 9, 5), ["horse", "white_horse"]]
	]
}

const ARRIVALS := {
	"chenliu_bridge": [
		["FLAG_T5_BRIDGE_BROKEN", ["arrival", Rect2i(70, 23, 8, 6), ["horse", "horse"]]]
	]
}

const ALARMS := {
	"luoyang_curfew": [
		["FLAG_T5_STUDENTS_SAFE", "FLAG_T5_CURFEW_CLEAR", Vector2i(37, 46), 16],
		["FLAG_T5_LEFT_MANSION", "FLAG_T5_ESCORT_CAO", Vector2i(64, 52), 15]
	],
	"chenliu_bridge": [
		["FLAG_T5_BRIDGE_READY", "FLAG_T5_BRIDGE_BROKEN", Vector2i(44, 53), 14],
		["FLAG_T5_ZHANGLIAO_DOWN", "FLAG_T5_BRIDGE_BROKEN", Vector2i(58, 31), 22]
	]
}
