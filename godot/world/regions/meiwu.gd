@tool
extends RefCounted
## 郿坞暗牢。中轴为囚室，东壁藏库，西廊接酒食值房与水道。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(2, 2, 92, 68), S.STONE)
	m.wall(Rect2i(8, 5, 78, 2))
	m.wall(Rect2i(8, 7, 2, 57))
	m.wall(Rect2i(84, 7, 2, 57))
	m.wall(Rect2i(10, 64, 74, 2))
	m.paint(Rect2i(16, 40, 63, 5), S.WATER, true)
	for x in [22, 47, 72]:
		m.bridge(Rect2i(x - 2, 39, 5, 7))
		m.lamp(x - 3, 46, true)
		m.lamp(x + 3, 38, true)
	m.wall(Rect2i(10, 50, 33, 1))
	m.wall(Rect2i(52, 50, 32, 1))
	m.landmark("mechanism", m.grounds.threshold)
	m.lamp(44, 58, true)
	m.lamp(50, 58, true)
	m.lamp(43, 63)
	m.lamp(51, 63)
	for x in [41, 52]:
		m.landmark("cage", Rect2i(x, 55, 2, 2))
		m.landmark("mechanism", Rect2i(x, 60, 2, 2), true, x)
	m.mark("郿坞地宫", 47, 56, "石板下传来极细的金铁声，墙上刻着几道旧记号。")
	m.mark("水牢", 47, 41, "水汽沿着栈桥漫上来，两侧石壁滴水不止。")
	_sides(m)
	_keep(m)


static func _sides(m: District) -> void:
	m.wall(Rect2i(29, 23, 2, 12))
	m.wall(Rect2i(60, 26, 2, 10))
	m.wall(Rect2i(65, 36, 4, 1))
	m.landmark("service", Rect2i(21, 32, 4, 1), true, District.Service.WINE, "t7_meiwu_wine")
	m.landmark("scroll_shelf", Rect2i(15, 26, 4, 1))
	m.rail(19, 36, 4)
	m.prop("market", 11, 25, 34, 1.1, 1.1, 1)
	m.mark("西值房", 23, 34, "案边留着酒渍，门外脚步一阵紧似一阵。")
	m.landmark("rig_t7_crossbows", Rect2i(71, 33, 5, 2))
	m.landmark("barricade", Rect2i(74, 30, 7, 1))
	var vault: Rect2i = m.grounds.vault
	m.wall(Rect2i(vault.position.x - 1, vault.position.y, 1, vault.size.y + 1))
	m.partition(Rect2i(vault.position.x, vault.end.y, vault.size.x, 1),
		Rect2i(vault.position.x + 2, vault.end.y, 3, 1), "FLAG_T7_VAULT_OPEN")
	m.landmark("cage", Rect2i(71, 8, 5, 2))
	m.landmark("scroll_shelf", Rect2i(63, 8, 4, 1))
	m.lamp(68, 12)
	m.lamp(77, 12)


static func _keep(m: District) -> void:
	var chamber: Rect2i = m.grounds.chamber
	for x in [chamber.position.x - 1, chamber.end.x]:
		m.wall(Rect2i(x, chamber.position.y, 1, chamber.size.y + 1))
	var door := Rect2i(m.point("t7_cell_gate") + Vector2i(-2, -3), Vector2i(5, 1))
	m.partition(Rect2i(chamber.position.x, chamber.end.y, chamber.size.x, 1), door, "FLAG_T7_CELL_OPEN")
	m.landmark("cage", Rect2i(43, 10, 7, 2))
	m.landmark("altar", Rect2i(38, 10, 3, 1))
	m.landmark("mechanism", Rect2i(51, 10, 3, 2))
	for x in [37, 53]:
		for y in [14, 20, 26, 32]:
			m.lamp(x, y, true)
	m.mark("玄铁门", 46, 25, "门后似乎有人在叩击锁链，停了片刻，又响一声。")
	m.mark("深牢", 46, 15, "火光照亮地上的剑痕。")
