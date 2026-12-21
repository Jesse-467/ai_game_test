@tool
extends RefCounted
## 阳人关下。孙坚营以北为西凉前阵，西侧旧垒和东井分居阵道两旁。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(45, 9, 8, 58), S.PATH)
	m.paint(Rect2i(15, 33, 66, 7), S.PATH)
	m.paint(Rect2i(22, 19, 6, 23), S.PATH)
	m.paint(Rect2i(45, 18, 32, 6), S.EARTH)
	m.paint(Rect2i(65, 17, 6, 29), S.PATH)
	m.wall(Rect2i(7, 11, 39, 2))
	m.wall(Rect2i(52, 11, 35, 2))
	m.prop("landmarks", 1, 49, 12, 13, 6)
	for x in [11, 29, 44, 55, 74, 84]:
		m.building("landmarks", 6, x, 13, 5)
	m.building("camp_kit", 0, 47, 50, 9, "江东先锋营")
	for x in [36, 57]:
		for y in [51, 58]:
			m.building("camp_kit", 1, x, y, 5)
			m.lamp(x + 3, y, true)
	m.mark("江东营", 47, 54, "营中旗号齐整，孙坚已遣人去问各营借粮。")
	_front(m)
	_rampart(m)


static func _front(m: District) -> void:
	m.prop("camp_kit", 5, 51, 29, 11, 5)
	m.building("camp_kit", 0, 51, 20, 9, "西凉前军")
	m.prop("props", 14, 47, 22, 2.2, 3.7, 1)
	m.prop("props", 14, 55, 22, 2.2, 3.7, 1)
	# 疑兵旗落在横道南缘，保留正北一格的脚点给玩家，前营两面真旗不随之消失。
	if m.sites.has("t6_dupes"):
		var foot := m.point("t6_dupes") + Vector2i.DOWN
		m.landmark("beacon_pier", Rect2i(foot, Vector2i.ONE), true, 0, "t6_dupes")
	m.lamp(49, 25, true)
	m.lamp(53, 25, true)
	m.landmark("barricade", Rect2i(33, 30, 6, 1))
	m.landmark("barricade", Rect2i(39, 30, 6, 1))
	m.landmark("barricade", Rect2i(58, 30, 6, 1))
	m.landmark("well", Rect2i(66, 33, 2, 2), true, 0, "t6_well")
	m.landmark("cart", Rect2i(70, 35, 2, 3))
	m.rail(65, 40, 6)
	m.mark("前阵", 49, 26, "战马不安地刨着土，鹿角阵后能听见甲叶相击。")
	m.mark("营井", 67, 36, "木槽里的水还在晃动，旁边有拴马的长绳。")
	m.building("camp_kit", 3, 73, 16, 7, "陷阵营")
	m.landmark("rubble", Rect2i(70, 20, 3, 1))
	m.mark("陷阵残营", 72, 19, "帐布已经撕作裹伤的长条，火堆里只余一线青烟。")


static func _rampart(m: District) -> void:
	m.wall(Rect2i(9, 16, 16, 1))
	m.wall(Rect2i(9, 17, 1, 9))
	m.wall(Rect2i(10, 25, 11, 1))
	m.landmark("rubble", Rect2i(15, 17, 4, 2), true, 2)
	m.landmark("rubble", Rect2i(20, 17, 3, 2), true, 6)
	m.wall(Rect2i(19, 17, 1, 4))
	m.gate(Rect2i(19, 21, 1, 3), "FLAG_T6_STORE_OPEN")
	m.wall(Rect2i(19, 24, 1, 1))
	m.mark("旧垒", 24, 23, "风沙掩着旧营的木栓，石墙上还留着前朝的钉眼。")
	for x in [14, 22, 30, 66, 73, 80]:
		m.landmark("rubble", Rect2i(x, 45, 3, 2), true, x)
		m.tree(x, 57, 11, 3.8)
