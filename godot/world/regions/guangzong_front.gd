@tool
extends RefCounted
## 广宗秋雨。由槛车绕出驿站，沿西北湿道追上押车队。河对岸分为降卒营、帅营与太行道。
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(44, 33, 7, 33), S.PATH)
	m.paint(Rect2i(12, 33, 66, 8), S.EARTH)
	m.paint(Rect2i(17, 35, 6, 19), S.PATH)
	m.paint(Rect2i(17, 47, 37, 8), S.PATH)
	m.paint(Rect2i(27, 38, 7, 15), S.EARTH)
	m.paint(Rect2i(9, 8, 9, 29), S.PATH)
	m.paint(Rect2i(14, 23, 42, 6), S.PATH)
	m.paint(Rect2i(23, 12, 44, 18), S.EARTH)
	m.paint(Rect2i(53, 34, 34, 18), S.EARTH)
	m.paint(Rect2i(11, 7, 15, 5), S.PATH)
	m.paint(Rect2i(2, 29, 92, 4), S.WATER, true)
	for x in [14, 37, 56, 74]:
		m.bridge(Rect2i(x - 2, 28, 5, 6))
		m.lamp(x + 3, 34)
	_post(m)
	_armies(m)
	_mountain(m)


static func _post(m: District) -> void:
	m.landmark("prison_cart", Rect2i(m.point("t3_cage") + Vector2i(-2, -3), Vector2i(5, 2)))
	m.landmark("cart", Rect2i(51, 52, 2, 3))
	m.building("borough", 3, 35, 48, 7, "广宗驿")
	m.gallery(31, 49, 7)
	m.rail(26, 54, 6)
	m.tree(29, 51, 10, 4.0)
	m.landmark("study_desk", Rect2i(29, 40, 3, 1))
	m.landmark("rig_t3_rock", Rect2i(12, 46, 4, 2))
	var wine := m.point("t3_convoy_wine") + Vector2i.UP
	m.landmark("service", Rect2i(wine, Vector2i.ONE), true, District.Service.WINE, "t3_convoy_wine")
	m.prop("market", 11, 25, 50, 1.4, 1.25, 1)
	m.building("camp_kit", 1, 21, 45, 5)
	m.lamp(43, 54)
	m.lamp(34, 52)
	m.mark("囚车驿站", 47, 55, "雨水顺着槛车流到泥里，铁锁轻轻磕在车辕上。")
	m.mark("驿站西厢", 32, 51, "书佐把怀里的布包护得很紧，自己却淋了个透。")
	m.mark("风雨古道", 20, 37, "西山落石滚过道路，林中有人忙着挪动行李。")
	for x in [8, 11, 16, 22, 29, 38, 61, 70, 78, 87]:
		for y in [57, 63]:
			m.tree(x, y, 11, m.rng.randf_range(3.2, 5.5))


static func _armies(m: District) -> void:
	_command(m)
	for x in [58, 66, 74, 82]:
		m.building("camp_kit", 1, x, 46, 5)
		m.lamp(x, 48, true)
	m.rail(55, 51, 13)
	for x in [34, 42, 50]:
		m.building("camp_kit", 3, x, 12, 5)
		m.building("camp_kit", 1, x + 2, 22, 5)
	m.building("camp_kit", 7, 27, 12, 7, "监军帐")
	m.tree(32, 13, 11, 3.2)
	m.landmark("study_desk", Rect2i(25, 14, 3, 1))
	m.lamp(40, 18, true)
	var pot := m.point("t3_porridge") + Vector2i.UP
	m.landmark("service", Rect2i(pot, Vector2i.ONE), true, District.Service.POT, "t3_porridge")
	m.prop("market", 11, 45, 18, 1.32, 1.45, 1)
	m.rail(29, 23, 3)
	m.rail(41, 27, 5)
	m.mark("降卒营", 37, 26, "一角黄布挂在木栅上，几十口锅都在冒白气。")
	m.mark("粥棚", 42, 18, "盐袋沉在雨水里，伙夫把煮粥的木勺捏得发白。")


static func _command(m: District) -> void:
	var tent: Rect2i = m.grounds.command_tent
	var entrance := tent.position.x + 5
	m.hall(tent, entrance, "command")
	m.prop("props", 14, tent.position.x, tent.end.y, 2.1, 3.2, 1)
	m.lamp(entrance - 3, tent.end.y)
	m.lamp(entrance + 3, tent.end.y)
	m.landmark("war_table", Rect2i(tent.position + Vector2i(6, 2), Vector2i(4, 2)))
	m.landmark("scroll_shelf", Rect2i(tent.position + Vector2i(10, 1), Vector2i(3, 1)))
	m.landmark("gong", Rect2i(tent.position + Vector2i(1, 1), Vector2i(2, 1)))
	m.landmark("study_desk", Rect2i(tent.position + Vector2i(1, 5), Vector2i(2, 1)))
	m.landmark("brazier", Rect2i(tent.position + Vector2i(11, 5), Vector2i.ONE))
	m.lights.append(Grid.middle(tent.position + Vector2i(11, 5)))
	m.lights.append(Grid.middle(tent.position + Vector2i(4, 2)))
	m.mark("北军新营", entrance + 1, tent.end.y - 3, "军案上铺开着广宗一带的地形图，帐前的泥泞里全是马蹄印。")


static func _mountain(m: District) -> void:
	for x in [6, 8, 19, 22]:
		for y in [14, 18, 22]:
			m.tree(x, y, 11, m.rng.randf_range(4.1, 5.3))
	m.obstruction("rig_t3_boulder", Rect2i(16, 23, 3, 2), Rect2i(17, 23, 1, 2),
		"FLAG_T3_CLEARED_ESCAPE_PATH", 4)
	m.landmark("rubble", Rect2i(8, 7, 3, 4), true, 7)
	m.landmark("tomb", Rect2i(13, 6, 2, 2))
	m.mark("太行道", 13, 20, "山间的小路窄得只能容两人并肩，远处隐约听得见婴儿啼哭。")
	m.mark("北麓旧道", 22, 9, "草鞋和官靴的印子在晨雾里分成了两路。")
	m.wall(Rect2i(56, 7, 32, 2))
	for x in [61, 70, 79]:
		m.building("landmarks", 6, x, 12, 5)
		m.building("borough", 3, x + 2, 24, 7)
