@tool
extends RefCounted
## 酸枣。十八路营旗围绕盟坛，军需和饥民所在的西营另有一条小路通往私库。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(7, 34, 82, 6), S.PATH)
	m.paint(Rect2i(45, 7, 5, 61), S.PATH)
	m.paint(Rect2i(20, 18, 13, 19), S.EARTH)
	m.paint(Rect2i(39, 42, 19, 8), S.BOARD)
	m.paint(Rect2i(37, 51, 35, 5), S.PATH)
	m.prop("camp_kit", 5, 47, 60, 9, 4.5)
	m.prop("camp_kit", 5, 62, 51, 7, 4)
	m.rail(19, 60, 12)
	m.rail(52, 60, 15)
	_council(m)
	_store(m)
	_banners(m)


static func _council(m: District) -> void:
	m.building("camp_kit", 0, 47, 33, 13, "诸侯盟帐")
	m.landmark("altar", Rect2i(45, 35, 5, 2))
	m.landmark("gong", Rect2i(55, 38, 2, 1))
	for x in [40, 45, 50, 55]:
		var table := Rect2i(x, 45, 3, 1)
		if x == 45:
			m.landmark("service", table, true, District.Service.MEAL, "t6_lords")
		else:
			m.landmark("study_desk", table)
		m.prop("market", 11, x, 48, 1.1, 1.2, 1)
	for x in [37, 59]:
		for y in [39, 48]:
			m.lamp(x, y, true)
	m.mark("盟坛", 47, 40, "火光照着盟书，帐前的旗帜却各朝一面。")
	m.mark("诸侯夜宴", 47, 47, "席间杯盏未凉，争论调兵运粮的声音已越过幔帐。")
	m.mark("南行辕门", 62, 53, "马夫给最后几匹战马勒紧鞍带，阳人的军报又到了。")


static func _store(m: District) -> void:
	m.building("camp_kit", 2, 29, 17, 9, "粮秣库")
	m.landmark("study_desk", Rect2i(30, 18, 3, 1))
	m.landmark("cart", Rect2i(22, 30, 2, 3))
	m.rail(18, 27, 3)
	m.rail(28, 27, 3)
	for y in [18, 22, 25]:
		m.prop("props", 4, 18, y, 1.25, 1.3, 1)
		m.prop("market", 11, 34, y, 1.2, 1.3, 1)
	m.lamp(24, 24)
	m.mark("西营粮道", 24, 33, "车辙陷进湿土。索粮的乡民在车旁等了许久。")
	m.mark("私库", 28, 21, "账房的窗户还亮着，算筹被拨得劈啪作响。")


static func _banners(m: District) -> void:
	for x in [10, 18, 26, 34, 64, 72, 80, 88]:
		for y in [45, 55]:
			m.building("camp_kit", 1 if y == 45 else 3, x, y, 5)
			m.prop("props", 14, x + 2, y + 1, 2.0, 3.4, 1)
	for x in [43, 54]:
		m.building("camp_kit", 4, x, 58, 5)
		m.prop("props", 14, x, 59, 2.1, 3.7, 1)
	for x in [53, 62, 71, 80]:
		for y in [11, 19, 27]:
			m.building("camp_kit", 1, x, y, 5)
			m.lamp(x + 2, y + 1, true)
