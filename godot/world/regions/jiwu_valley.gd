@tool
extends RefCounted
## 己吾山林。涧水将酒棚和追兵隔开，中央留栈道，虎踪从溪东延伸至西北。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(45, 27, 5, 39), S.PATH)
	m.paint(Rect2i(42, 42, 23, 7), S.PATH)
	m.paint(Rect2i(57, 24, 8, 26), S.EARTH)
	m.paint(Rect2i(34, 24, 37, 6), S.PATH)
	m.paint(Rect2i(17, 12, 13, 8), S.EARTH)
	m.paint(Rect2i(25, 16, 10, 7), S.PATH)
	m.paint(Rect2i(32, 20, 6, 7), S.PATH)
	_ravine(m)
	_shelter(m)
	_pines(m)
	var notice := m.point("t2_wanted")
	m.landmark("notice", Rect2i(notice + Vector2i(-2, -1), Vector2i(2, 1)), true, 0, "t2_wanted")
	m.mark("入山口", notice.x, notice.y + 1, "官府的告示立在路口，最下边已经让雨水洇开了。")
	m.mark("谷底", 47, 42, "低矮的荆条被压断，碎叶间露出一角黑衣。")
	m.mark("虎涧", 24, 16, "溪水淹去半行兽印。忽然，树上的鸟全飞走了。")


static func _ravine(m: District) -> void:
	for r in [Rect2i(4, 34, 37, 5), Rect2i(4, 39, 9, 27), Rect2i(38, 33, 16, 5),
			Rect2i(50, 37, 7, 3), Rect2i(55, 38, 38, 3), Rect2i(78, 4, 6, 35)]:
		m.paint(r, S.WATER, true)
	m.bridge(Rect2i(45, 32, 5, 7))
	m.bridge(Rect2i(60, 37, 3, 5))
	m.bridge(Rect2i(76, 26, 10, 4))
	m.landmark("cart", Rect2i(50, 56, 2, 3))
	m.paint(Rect2i(53, 35, 1, 1), S.EARTH)
	m.landmark("rig_t2_log", Rect2i(53, 35, 3, 1))
	m.landmark("rig_t2_rope", Rect2i(69, 36, 1, 1))
	for x in [53, 66]:
		for y in [32, 42, 46]:
			m.landmark("rubble", Rect2i(x, y, 3, 2), true, y)
	m.mark("夹石道", 61, 39, "两岸岩石夹着一条木桥，只容几骑并过。")


static func _shelter(m: District) -> void:
	m.gallery(58, 27, 10)
	m.landmark("service", Rect2i(62, 28, 2, 1), true, District.Service.WINE, "t2_dianwei_wine")
	m.lamp(57, 29)
	m.lamp(68, 28)
	m.prop("market", 11, 65, 29, 1.2, 1.3, 1)
	m.rail(58, 25, 5)
	m.mark("溪畔酒棚", 61, 30, "架上挂着竹筒和蒲扇，桌上落着大半坛空酒。")


static func _pines(m: District) -> void:
	for row in [7, 10, 15, 21, 32, 48, 52, 58, 64]:
		for col in range(8, 91, 4):
			var at := Vector2i(col + row % 3, row)
			if m.surface(at) != S.GRASS:
				continue
			if at.x in range(15, 39) and at.y <= 22:
				continue
			if at.x in range(40, 73) and at.y >= 24 and at.y <= 52:
				continue
			m.tree(at.x, at.y, 11, m.rng.randf_range(3.5, 5.1))
	m.tree(30, 18, 11, 4.8)
	m.tree(39, 22, 9, 4.2)
	m.tree(17, 11, 10, 4.85)
