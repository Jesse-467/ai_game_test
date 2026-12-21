@tool
extends RefCounted
## 涿郡。南北大道通县衙与津渡，东西官道连接两市与城门。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const S = District.Surface
const Inn = preload("res://world/regions/inn_plan.gd")


static func plan(m: District) -> void:
	_enclosure(m)
	_waterfront(m)
	_official_quarter(m)
	_market(m)
	_post_road(m)
	_inn(m)
	_residential(m)
	_streets(m)


static func _enclosure(m: District) -> void:
	# 南城墙只接到门墩外缘。城门楼、两墩和中间的敞口共用同一份 supports。
	var gate := m.prop("landmarks", 1, 47, 66, 12, 6.6)
	var west := gate.supports[0]
	var east := gate.supports[1]
	m.wall(Rect2i(4, 4, 88, 2))
	var sw := _flank(m, 4, 5, west.position.y)
	var se := _flank(m, 90, 90, east.position.y)
	m.wall(Rect2i(sw.end.x, west.position.y, west.position.x - sw.end.x, west.size.y))
	m.wall(Rect2i(east.end.x, east.position.y, se.position.x - east.end.x, east.size.y))
	m.mark("南门", 47, 63, "排队出城的车马等着验过传符。南下常山的路，从这里开始。")


## 东、西侧的城墙分段接到角楼基座。官道贯穿的四格不筑墙。
static func _flank(m: District, wall_x: int, tower_x: int, south_y: int) -> Rect2i:
	var start := 6
	var base := Rect2i()
	for y in [8, 30, 44, south_y]:
		base = m.prop("landmarks", 6, tower_x, y, 6.6, 5.3).footprint
		if start < 35 and base.position.y >= 39:
			m.wall(Rect2i(wall_x, start, 2, 35 - start))
			start = 39
		m.wall(Rect2i(wall_x, start, 2, base.position.y - start))
		start = base.end.y
	return base


static func _official_quarter(m: District) -> void:
	m.paint(Rect2i(36, 6, 23, 16), S.STONE)
	m.building("landmarks", 0, 47, 12, 13, "涿县县寺").destination = "zhuo_office"
	m.building("landmarks", 3, 21, 17, 9, "燕台学舍").destination = "yantai_academy"
	m.building("landmarks", 8, 34, 17, 5)
	m.building("landmarks", 5, 59, 17, 7, "宗祠")
	var gate := m.prop("landmarks", 1, 47, 21, 11, 6.4)
	m.rail(gate.supports[0].position.x - 6, 21, 3)
	m.rail(gate.supports[1].end.x, 21, 3)
	for x in [39, 55]:
		m.lamp(x, 14)
		m.tree(x, 19, 11, 4.5)
	for x in [13, 22, 32, 61, 73, 81]:
		m.building("borough", 2 if x % 2 else 0, x, 10, 5)
	m.building("borough", 6, 73, 18, 7, "常平仓")
	m.building("borough", 6, 81, 18, 5)
	for x in [70, 75, 79, 83]:
		m.prop("props", 4, x, 20, 1.85, 1.7, 1)
	m.prop("market", 4, 65, 20, 2.9, 2.5, 3)
	m.prop("market", 8, 12, 19, 2.4, 2.3, 1)
	m.mark("燕台学舍", 21, 19, "竹简里夹着一封来自太学的旧信，落款处已磨得难辨。")
	m.mark("北衙", 47, 15, "门下吏抖开一卷新告示，催各里报上逃户与缺粮的人数。")
	m.mark("常平仓", 73, 21, "车辙一道压着一道。仓曹正逐袋点验要发往冀州的谷子。")


static func _market(m: District) -> void:
	m.paint(Rect2i(10, 27, 26, 16), S.STONE)
	m.building("borough", 3, 15, 30, 7, "罗帛铺")
	m.building("borough", 5, 23, 30, 7, "济生堂").destination = "jisheng_hall"
	m.building("borough", 7, 33, 30, 7, "后院马厩")
	m.rail(31, 26, 2)
	m.rail(36, 26, 1)
	# 用木栅把客栈西侧后院马厩南侧围合，与客栈南墙齐平，防止从马厩直接穿街绕路。
	m.rail(Inn.FLOOR.position.x - 4, Inn.FRONT.position.y, 2)
	m.mark("后院马厩", 36, 32, "马槽里添了新草，木梁上挂着几副刷洗过的鞍鞯。")
	for i in 5:
		m.prop("market", [0, 1, 3, 2, 0][i], 12 + 5 * i, 34, 3.25, 3, 3)
	for i in 4:
		m.prop("market", [1, 0, 3, 2][i], 14 + i * 6, 42, 3.4, 3.2, 3)
	m.prop("market", 8, 24, 40, 2.4, 2.2, 1)
	m.prop("market", 4, 34, 40, 2.8, 2.4, 3)
	m.lamp(25, 34)
	m.lamp(24, 42)
	m.mark("西市", 26, 36, "鱼行催着往酒肆送鲜，卖布的正按匹量价。人声一直传到了城门边。")


static func _post_road(m: District) -> void:
	m.paint(Rect2i(58, 29, 26, 6), S.PATH)
	m.building("borough", 4, 60, 30, 5, "茶肆")
	m.building("borough", 7, 72, 31, 9, "东驿")
	m.building("borough", 6, 82, 31, 5)
	m.prop("market", 7, 60, 34, 3.1, 2.8, 3)
	m.prop("market", 11, 78, 32, 2, 1.8, 1)
	m.prop("props", 5, 82, 33, 2, 1.6, 1)
	m.rail(68, 34, 4)
	m.lamp(64, 34)
	m.lamp(85, 34)
	m.mark("东驿", 67, 36, "信使换马不换人。一骑才下官道，下一骑已经备好鞍。")
	m.mark("东门官道", 84, 36, "城门外松林深密，向东的车马寥落，雪泥里却有成排的脚印。")
	if m.winter:
		for x in range(60, 89, 3):
			m.tree(x, 41 + x % 2, 11, 3.9)
			if x > 78:
				m.tree(x, 34, 11, 3.4)
	else:
		m.prop("camp_kit", 3, 29, 43, 5, 2.8, 3)


static func _inn(m: District) -> void:
	# 室内与街面共享一份导航。门槛两格畅通，只有梁柱和家具占格。
	Inn.lay(m)
	m.mark("西厢侧门", Inn.SIDE.position.x - 1, Inn.SIDE.position.y, "穿过廊下的侧门，便是马厩。")
	m.prop("iso_interior", 3, 43, 30, 2.6, 2.05, 3)
	m.prop("iso_interior", 0, 43, 32, 2.0, 1.80, 1)
	m.prop("iso_interior", 1, 45, 32, 1.7, 1.56, 1)
	m.prop("iso_interior", 2, 49, 32, 2.0, 1.7, 1)
	m.prop("iso_interior", 4, 52, 30, 2.5, 2.2, 1)
	m.prop("iso_interior", 5, 51, 29, 2.8, 2.1, 1)
	m.prop("iso_interior", 7, 48, 29, 2.2, 2.25, 1)
	m.lights.append(Grid.at(52, 30))
	m.lights.append(Inn.plaque())
	var hearth := m.point("t0_hot_tea")
	if Grid.BOUNDS.has_point(hearth):
		m.lights.append(Grid.middle(hearth))
		if m.season == "T0":
			m.landmark("service", Rect2i(hearth + Vector2i.UP, Vector2i.ONE), false,
				District.Service.COUNTER_TEA, "t0_hot_tea")
	for side: float in [-1, 1]:
		m.lights.append(Inn.plaque() + Vector2.RIGHT * side * (Inn.FRONT.size.x * 0.5 + 0.55) * Grid.TILE)
	m.mark("醉雪客栈", 47, 33, "客人沾着风尘入门，围炉说着南北路上的见闻。")
	for x in [38, 56]:
		m.tree(x, 30, 9, 4.5)
		if x == 38:
			m.lamp(39, 33)
		else:
			m.lamp(x, 34)
			m.prop("props", 5, x, 32, 1.7, 1.5, 1)
	m.prop("market", 7, 42, 39, 3, 2.5, 3)


static func _residential(m: District) -> void:
	for i in 5:
		var x := 40 + i * 10
		m.building("borough", [1, 2, 5, 0, 4][i], x, 45, 7)
		m.lamp(x + 2, 46)
		m.tree(x - 4, 45, 9 if i % 2 else 11)
	for x in [13, 22, 33, 61, 73, 81]:
		m.building("borough", 0 if x % 2 else 1, x, 63, 5)
		m.prop("props", 6, x + 2, 64, 1.1, 1.1, 1)
	m.mark("里坊", 48, 47, "巷口有孩子拿树枝比划剑招，老匠人倚门看得直乐。")


static func _waterfront(m: District) -> void:
	m.paint(Rect2i(6, 53, 84, 4), S.WATER, true)
	for x in [9, 28, 47, 66, 85]:
		m.bridge(Rect2i(x - 1, 52, 3, 6))
		m.lamp(x + 2, 52)
		m.lamp(x - 2, 57)
	m.building("landmarks", 7, 20, 51, 9, "南津")
	for x in [14, 24, 39, 72, 79]:
		m.prop("market", 10, x, 55, 3.2, 2.4).shadow = false
	for x in [12, 30, 36, 43, 52, 62, 74, 82]:
		m.tree(x, 51, 10, 3.5)
		m.tree(x + 1, 58, 10, 3.3)
	m.mark("南津码头", 25, 51, "驳船靠岸，脚夫报着号子。舱底藏着一篓来自南方的青瓷。")


static func _streets(m: District) -> void:
	for y in [10, 22, 40, 50, 62]:
		for x in [7, 87]:
			m.lamp(x, y)
	for x in [11, 17, 25, 31, 38, 56, 63, 71, 79, 83]:
		m.tree(x, 22, 9 if x % 2 else 11, 3.5)
	for x in [7, 88]:
		for y in [14, 20, 28, 33, 46, 59]:
			m.tree(x, y, 11, 3.8)
	for x in [11, 26, 30, 38, 57, 68, 77, 83]:
		m.lamp(x, 26)
	if not m.winter:
		for x in [8, 36, 58, 87]:
			m.prop("props", 14, x, 39, 2.25, 3.1, 1)
