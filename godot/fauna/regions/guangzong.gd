extends RefCounted
## 秋雨后的河北驿站与宛城南军。辎重留在营后，水禽限于近岸。

const HERDS := {
	"guangzong_front": [
		["post", Rect2i(39, 61, 6, 4), ["horse", "donkey"]],
		["riders", Rect2i(54, 53, 7, 5), ["horse", "white_horse"]],
		["hay", Rect2i(16, 54, 7, 6), ["donkey", "horse", "horse"]],
		["rain", Rect2i(26, 42, 6, 5), ["chicken", "chicken"]],
		["south_bank", Rect2i(40, 33, 9, 4), ["duck", "duck", "goose"]],
		["army", Rect2i(65, 35, 8, 5), ["horse", "horse"]],
		["baggage", Rect2i(79, 36, 7, 6), ["ox","donkey"]],
		["east_camp", Rect2i(71, 48, 7, 3), ["chicken", "chicken"]],
		["north_bank", Rect2i(59, 25, 8, 4), ["duck", "duck"]],
		["village", Rect2i(70, 14, 9, 6), ["goat", "chicken", "chicken"]]
	],
	"wancheng": [
		["pens", Rect2i(51, 61, 8, 5), ["donkey", "ox"]],
		["supply", Rect2i(38, 59, 6, 5), ["horse", "donkey"]],
		["hearth", Rect2i(26, 52, 7, 4), ["chicken", "chicken"]],
		["west", Rect2i(11, 50, 8, 6), ["ox", "goat"]],
		["bridge", Rect2i(26, 43, 8, 4), ["duck", "duck"]],
		["iron", Rect2i(51, 48, 7, 5), ["horse", "white_horse"]],
		["east", Rect2i(69, 47, 9, 6), ["horse", "horse", "horse"]],
		["hay", Rect2i(81, 52, 7, 5), ["donkey", "ox"]]
	]
}

const ARRIVALS := {
	"guangzong_front": [
		["FLAG_LUZHI_CLEARED", ["escort", Rect2i(47, 39, 8, 5), ["horse", "horse"]]]
	],
	"wancheng": [
		["FLAG_T3_WANCHENG_WON", ["aid", Rect2i(34, 42, 7, 5), ["donkey"]]]
	]
}

const ALARMS := {
	"guangzong_front": [
		["FLAG_T3_CAGE_MET", "FLAG_T3_CONVOY_WON", Vector2i(38, 51), 18],
		["FLAG_T3_CITY_FALL", "FLAG_T3_GUANGZONG_DONE", Vector2i(36, 26), 18]
	],
	"wancheng": [
		["FLAG_T3_SUN_MET", "FLAG_T3_WANCHENG_WON", Vector2i(47, 40), 19]
	]
}
