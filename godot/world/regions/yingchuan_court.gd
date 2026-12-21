@tool
extends RefCounted
## 法场从南门进。中央高台四面有弩台，外圈回廊与茶棚相通。搭档能绕台调查。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(44, 5, 7, 62), S.PATH)
	m.paint(Rect2i(20, 16, 56, 39), S.EARTH)
	m.paint(Rect2i(31, 21, 33, 21), S.STONE)
	m.paint(Rect2i(42, 27, 12, 8), S.BOARD)
	m.wall(Rect2i(16, 14, 62, 1))
	m.wall(Rect2i(16, 15, 1, 43))
	m.wall(Rect2i(78, 14, 1, 44))
	m.wall(Rect2i(17, 57, 28, 1))
	m.wall(Rect2i(50, 57, 28, 1))
	m.prop("landmarks", 1, 47, 57, 11, 4.9)
	m.building("landmarks", 0, 47, 20, 11, "颍川郡署")
	_barracks(m)
	m.landmark("cage", Rect2i(m.point("t4_prison_view") + Vector2i(-2, -2), Vector2i(4, 2)), true, 0, "t4_prison_view")
	m.landmark("study_desk", Rect2i(44, 28, 3, 1))
	m.lamp(41, 30)
	m.lamp(54, 30)
	for site in ["t4_bolt_w", "t4_bolt_e", "t4_bolt_n", "t4_bolt_s"]:
		var cell := m.point(site)
		m.landmark("rig_" + site, Rect2i(cell + Vector2i(-1, -2), Vector2i(3, 2)), true, cell.x)
		m.prop("props", 14, cell.x + 2, cell.y, 1.6, 3, 1)
	m.gallery(26, 40, 7)
	m.landmark("study_desk", Rect2i(27, 41, 3, 1))
	m.landmark("stall", Rect2i(62, 39, 5, 2), true, District.Trade.PRODUCE, "t4_court_tea")
	for x in [25, 32, 39, 54, 61, 68]:
		m.rail(x, 48, 3)
		m.lamp(x, 47)
	m.mark("法场南门", 47, 54, "门前的茶棚今日撤了长凳，来客都站着往里望。")
	m.mark("铁枷囚笼", 52, 28, "铁环在风里轻轻磕碰着。值守的捕快不时向台下张望。")
	m.mark("监斩台", 47, 33, "风卷起纸屑，台旁的铁链叮当作响。")
	m.mark("吏舍", 30, 43, "郡吏将朱笔在砚台边拨了又拨，仍旧没有落笔。")
	for x in [7, 10, 13, 82, 86, 90]:
		for y in range(8, 68, 6):
			m.tree(x, y, 10, m.rng.randf_range(3.5, 5.2))


static func _barracks(m: District) -> void:
	var locker := m.point("t4_armor")
	m.hall(Rect2i(locker + Vector2i(-8, -7), Vector2i(12, 10)), locker.x - 3, "constable")
	m.landmark("scroll_shelf", Rect2i(65, 18, 4, 1))
	m.landmark("sleeping_mat", Rect2i(71, 18, 3, 2))
	m.landmark("screen", Rect2i(70, 21, 4, 1))
	m.landmark("study_desk", Rect2i(65, 22, 3, 1))
	m.landmark("scroll_shelf", Rect2i(locker + Vector2i(-1, -1), Vector2i(3, 1)), true, 1, "t4_armor")
	m.lamp(66, 24)
	m.lamp(73, 25)
	m.mark("捕快班房", 69, 23, "墙角倚着两支断刃，几条公服腰带搭在木屏上。")
