@tool
extends RefCounted
## 函谷。西南溪道三折，北端为关门，东边废堡内藏军阵。三者没有场内自动寻路。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(45, 7, 7, 62), S.PATH)
	m.paint(Rect2i(26, 47, 53, 9), S.PATH)
	m.paint(Rect2i(35, 22, 28, 6), S.EARTH)
	for x in [6, 16, 26, 36, 56, 66, 76, 86]:
		m.wall(Rect2i(x, 9, 10, 2))
		m.building("landmarks", 6, x + 3, 12, 5)
	m.wall(Rect2i(52, 9, 4, 2))
	m.prop("landmarks", 1, 48, 10, 11, 6)
	for x in [43, 53]:
		for y in [14, 24, 36, 46, 58]:
			m.lamp(x, y, y == 36)
	m.mark("函谷关", 48, 14, "两壁高耸，关口仅余一线天光。")
	m.mark("南来古道", 48, 43, "缆绳上系着细细的铜铃，风里听不清它的来处。")
	m.landmark("cart", Rect2i(50, 41, 2, 3))
	for x in [30, 59]:
		for y in range(16, 40, 5):
			m.landmark("rubble", Rect2i(x, y, 4, 3), true, y + x)
			m.tree(x + 4, y, 11, m.rng.randf_range(3.9, 5.1))
	_bamboo(m)
	_fort(m)


static func _bamboo(m: District) -> void:
	m.paint(Rect2i(5, 42, 33, 24), S.GRASS)
	for wet in [Rect2i(6, 44, 32, 3), Rect2i(34, 45, 3, 6), Rect2i(27, 57, 15, 3),
			Rect2i(25, 54, 3, 6), Rect2i(9, 53, 6, 3), Rect2i(13, 55, 2, 7)]:
		m.paint(wet, S.WATER, true)
	for strip in [Rect2i(31, 52, 14, 4), Rect2i(30, 49, 4, 7), Rect2i(22, 49, 11, 4),
			Rect2i(21, 52, 4, 7), Rect2i(16, 56, 8, 4), Rect2i(15, 49, 4, 10),
			Rect2i(7, 48, 11, 5)]:
		m.paint(strip, S.PATH)
	m.paint(Rect2i(7, 48, 7, 5), S.STONE)
	for x in range(7, 42, 3):
		for y in range(43, 67, 3):
			if m.surface(Vector2i(x, y)) == S.GRASS:
				m.landmark("bamboo", Rect2i(x, y, 1, 1), true, x + y)
	m.paint(Rect2i(7, 46, 7, 1), S.EARTH)
	m.building("borough", 1, 10, 47, 5)
	m.landmark("tomb", Rect2i(7, 50, 1, 1))
	m.tree(18, 47, 11, 3.9)
	m.mark("溪旁小径", 32, 53, "溪岸绕着山石打了个弯，风过时一阵竹叶翻白。")


static func _fort(m: District) -> void:
	m.paint(Rect2i(75, 33, 16, 17), S.STONE)
	var fort: Rect2i = m.grounds.old_fort
	m.enclosure(fort, Rect2i(fort.position.x, fort.end.y, 4, 1), "FLAG_T6_VAULT_OPEN")
	m.landmark("rubble", Rect2i(70, 46, 4, 3))
	m.landmark("rubble", Rect2i(76, 53, 5, 2), true, 7)
	m.landmark("war_table", Rect2i(81, 41, 4, 2), true, 3, "t6_sand_table")
	for x in [78, 88]:
		for y in [36, 46]:
			m.lamp(x, y, true)
	m.landmark("scroll_shelf", Rect2i(80, 34, 5, 1))
