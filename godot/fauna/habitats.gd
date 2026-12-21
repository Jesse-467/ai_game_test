extends RefCounted
## 各群活动框按地图格编排。河禽在岸边觅食，畜群限于田畴、厩院和草棚。
## 仅使用非剧情区域，避开客栈室内、断桥、追踪终点和东营雾脊。

const VOLUMES := [
	preload("res://fauna/regions/yingchuan.gd"),
	preload("res://fauna/regions/guangzong.gd"),
	preload("res://fauna/regions/eastern_capital.gd"),
	preload("res://fauna/regions/winter_road.gd"),
	preload("res://fauna/regions/westward.gd"),
	preload("res://fauna/regions/guanzhong.gd")
]

const HERDS := {
	"yantai_academy": [
		["pond", Rect2i(40, 31, 6, 5), ["goose", "duck"]]
	],
	"jisheng_hall": [
		["panniers", Rect2i(54, 38, 5, 4), ["donkey"]]
	],
	"zhuo_office": [
		["grain", Rect2i(58, 44, 7, 5), ["ox"]]
	],
	"zhuojun_inn": [
		["inn", Rect2i(40, 35, 5, 4), ["chicken", "chicken", "chicken"]],
		["stalls", Rect2i(12, 34, 8, 4), ["chicken", "chicken", "goat"]],
		["cloth", Rect2i(24, 35, 5, 4), ["chicken", "chicken"]],
		["west_stable", Rect2i(29, 31, 6, 3), ["donkey", "horse"]],
		["porter", Rect2i(8, 37, 6, 5), ["ox", "donkey"]],
		["post", Rect2i(68, 32, 8, 2), ["horse", "white_horse"]],
		["road", Rect2i(48, 38, 6, 4), ["horse"]],
		["mill", Rect2i(67, 19, 9, 5), ["ox", "donkey"]],
		["mill_yard", Rect2i(78, 20, 7, 5), ["chicken", "chicken", "chicken"]],
		["north", Rect2i(9, 10, 7, 6), ["goat", "goat", "goat"]],
		["academy", Rect2i(13, 18, 6, 5), ["chicken", "chicken"]],
		["south_lane", Rect2i(45, 46, 10, 5), ["chicken", "chicken", "chicken", "goat"]],
		["dock", Rect2i(20, 49, 7, 4), ["duck", "duck", "duck", "goose"]],
		["backwater", Rect2i(30, 49, 8, 4), ["goose", "goose"]],
		["boat", Rect2i(64, 57, 8, 5), ["duck", "duck", "goose"]],
		["fields", Rect2i(31, 58, 8, 4), ["ox", "goat"]],
		["cottages", Rect2i(76, 58, 6, 4), ["chicken", "chicken", "chicken"]]
	],
	"changshan_village": [
		["road", Rect2i(7, 34, 5, 5), ["chicken", "chicken", "chicken"]],
		["west", Rect2i(17, 33, 5, 4), ["duck", "duck", "chicken"]],
		["village", Rect2i(34, 33, 5, 3), ["chicken", "chicken", "chicken"]],
		["courtyard", Rect2i(14, 22, 6, 5), ["goat", "goat"]],
		["well", Rect2i(30, 25, 7, 5), ["chicken", "chicken"]],
		["creek", Rect2i(40, 25, 5, 6), ["duck", "duck", "goose", "duck"]],
		["wheel", Rect2i(50, 26, 6, 5), ["goose", "goose"]],
		["bridge_bank", Rect2i(40, 38, 5, 5), ["duck", "duck", "goose"]],
		["east", Rect2i(53, 34, 6, 4), ["chicken", "chicken"]],
		["west_field", Rect2i(11, 47, 9, 4), ["ox", "ox"]],
		["levee", Rect2i(20, 46, 7, 5), ["chicken", "chicken", "donkey"]],
		["inn", Rect2i(37, 47, 6, 5), ["horse", "donkey"]],
		["south_field", Rect2i(20, 57, 9, 5), ["goat", "goat", "goat"]],
		["ferry", Rect2i(50, 58, 6, 6), ["duck", "duck", "duck", "goose"]],
		["altar", Rect2i(62, 21, 8, 5), ["chicken", "chicken", "chicken"]],
		["slope", Rect2i(75, 43, 7, 3), ["horse", "white_horse"]],
		["peach", Rect2i(68, 48, 8, 6), ["goat", "goat", "goat"]],
		["orchard", Rect2i(80, 48, 7, 5), ["horse", "horse"]],
		["grain", Rect2i(56, 10, 7, 5), ["chicken", "chicken", "donkey"]]
	],
	"guangzong_camp": [
		# 驮队停在西营搜查桩外，其余三群各守一角，避开仓后证物与粮仓边墙。
		["west_gate", Rect2i(37, 40, 5, 4), ["donkey", "horse"]],
		["west_yard", Rect2i(15, 35, 7, 4), ["ox", "donkey"]],
		["straw", Rect2i(14, 23, 7, 3), ["chicken", "chicken", "chicken"]],
		["granary", Rect2i(31, 25, 4, 4), ["ox", "donkey"]],
		["mess", Rect2i(67, 31, 7, 5), ["chicken", "chicken", "chicken"]],
		["south_gate", Rect2i(48, 37, 6, 5), ["horse", "white_horse"]],
		["cart", Rect2i(57, 38, 6, 5), ["ox", "horse"]],
		["east", Rect2i(67, 37, 7, 4), ["donkey", "horse"]],
		["grounds", Rect2i(51, 15, 7, 7), ["horse", "horse"]],
		["riders", Rect2i(65, 12, 6, 7), ["white_horse", "horse"]],
		["west_corral", Rect2i(10, 54, 9, 4), ["horse", "white_horse", "goat"]],
		["corral", Rect2i(19, 54, 9, 4), ["horse", "white_horse"]],
		["east_corral", Rect2i(28, 54, 5, 4), ["horse", "horse"]],
		["pool", Rect2i(16, 60, 6, 6), ["duck", "duck", "goose"]],
		["pasture", Rect2i(33, 61, 8, 5), ["goat", "goat"]],
		["kettle", Rect2i(53, 54, 5, 5), ["chicken", "chicken"]],
		["families", Rect2i(69, 54, 7, 5), ["chicken", "chicken", "goat"]]
	]
}
const EVENT_HERDS := {
	"zhuojun_inn": [["FLAG_T0_HORSE_RETURNED", ["returned", Rect2i(35, 31, 4, 3), ["white_horse"]]]],
	"changshan_village": [["CLUE_CS_BLACK_CLOAK", ["mule", Rect2i(78, 61, 5, 4), ["donkey"]]]]
}


static func arrivals(map_id: String) -> Array:
	for volume in VOLUMES:
		if volume.HERDS.has(map_id):
			return volume.HERDS[map_id]
	return HERDS.get(map_id, [])


## 剧情中的失马和瘦骡归还之后才解除系留，避免与同一事件的交互贴图重叠。
static func changes(map_id: String) -> Array:
	for volume in VOLUMES:
		if volume.ARRIVALS.has(map_id):
			return volume.ARRIVALS[map_id]
	return EVENT_HERDS.get(map_id, [])


static func alarms(map_id: String) -> Array:
	for volume in VOLUMES:
		if volume.ALARMS.has(map_id):
			return volume.ALARMS[map_id]
	return []
