extends RefCounted
## 长安坊巷。郿坞是封闭暗牢，连同长安廷尉狱、司徒府和城门战线均不安排放养动物。
const HERDS := {
	"changan": [
		["pack", Rect2i(22, 55, 8, 6), ["donkey", "ox"]],
		["oats", Rect2i(17, 48, 8, 4), ["chicken", "chicken", "chicken"]],
		["porch", Rect2i(24, 37, 6, 7), ["donkey"]],
		["weavers", Rect2i(14, 24, 8, 5), ["goat", "goat"]],
		["back", Rect2i(25, 24, 8, 4), ["chicken", "chicken"]],
		["crafts", Rect2i(17, 13, 8, 5), ["ox"]],
		["messengers", Rect2i(52, 39, 6, 6), ["horse", "white_horse"]],
		["east", Rect2i(64, 54, 9, 6), ["horse", "donkey"]],
		["lanterns", Rect2i(76, 44, 8, 6), ["chicken", "chicken"]]
	]
}

const ARRIVALS := {
	"changan": [
		["FLAG_T7_WORKERS_FREE", ["timber", Rect2i(26, 12, 7, 5), ["donkey"]]]
	]
}

const ALARMS := {
	"changan": [
		["FLAG_T7_DONG_DEAD", "FLAG_T7_JAIL_DONE", Vector2i(47, 16), 23],
		["FLAG_T7_GATE_ALERT", "FLAG_CHANGAN_SAVED", Vector2i(48, 56), 25]
	]
}
