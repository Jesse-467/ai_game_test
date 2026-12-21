@tool
extends RefCounted
## 洛阳旧街。西侧残井、东侧旧书肆与北宫隔火相望，剑冢入口藏在西坊废墟。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(9, 6, 79, 58), S.STONE)
	m.paint(Rect2i(44, 9, 8, 56), S.EARTH)
	m.paint(Rect2i(14, 38, 67, 9), S.EARTH)
	m.wall(Rect2i(5, 64, 40, 2))
	m.wall(Rect2i(50, 64, 40, 2))
	m.prop("landmarks", 1, 47, 65, 11, 6)
	m.mark("朱雀旧街", 47, 58, "旧日车水马龙的街心，只听得见朽木爆裂的声音。")
	_fire(m)
	_palace(m)
	_tomb(m)
	m.landmark("rig_t6_hidden_path", Rect2i(m.point("t6_hidden_path"), Vector2i.ONE), false)


static func _fire(m: District) -> void:
	m.landmark("rig_t6_water", Rect2i(30, 48, 2, 2))
	m.share_prop("t6_treatment", "t6_infirmary")
	m.landmark("rig_t6_infirmary", Rect2i(37, 47, 5, 2), true, 7)
	m.obstruction("rig_t6_clutter", Rect2i(35, 42, 4, 2), Rect2i(37, 42, 2, 2),
		"FLAG_T6_CLEARED_RUBBLE", 8)
	m.landmark("rig_t6_books", Rect2i(55, 39, 5, 2), true, 11)
	m.landmark("scroll_shelf", Rect2i(60, 41, 3, 1))
	for x in [20, 26, 34, 42, 54, 64, 72, 81]:
		m.landmark("rubble", Rect2i(x, 54, 4, 2), true, x)
		m.lamp(x + 1, 53, true)
		m.lamp(x + 2, 56, true)
		m.lamp(x + 2, 37, true)
	m.landmark("cart", Rect2i(50, 45, 2, 3))
	m.mark("旧医棚", 38, 50, "风将药香和焦糊味一同吹来，半截布幡在瓦堆里轻轻晃动。")
	m.mark("焚书坊", 57, 43, "半部抄本躺在灰烬里，竹简上的绳已被烧断。")


static func _palace(m: District) -> void:
	m.wall(Rect2i(25, 12, 49, 2))
	m.building("landmarks", 6, 38, 17, 5)
	m.building("landmarks", 6, 59, 17, 5)
	m.landmark("rubble", Rect2i(43, 18, 9, 2))
	m.landmark("rubble", Rect2i(64, 14, 5, 2))
	m.landmark("rubble", Rect2i(68, 28, 4, 2))
	# 证物躺在断垣外的原交互格。不给脚下低物另加路障，北侧石堆仍保留实际占地。
	for site: String in ["t6_yuan", "t6_map", "t6_arrow"]:
		if m.sites.has(site):
			m.scene_props[site] = true
	m.prop("landmarks", 1, 49, 25, 11, 5)
	m.landmark("altar", Rect2i(55, 24, 4, 2))
	m.lamp(41, 22, true)
	m.lamp(61, 27, true)
	m.mark("宫城遗址", 56, 28, "一段焦黑的井绳横在瓦砾上。近处，江东军士正围作一圈。")
	m.tree(24, 31, 11, 4.3)
	m.lamp(27, 31, true)
	m.mark("西城", 26, 33, "余烬渐冷，远远传来白马的低嘶。")


static func _tomb(m: District) -> void:
	var tomb: Rect2i = m.grounds.sword_tomb
	m.enclosure(tomb, Rect2i(tomb.end - Vector2i(0, 4), Vector2i(1, 4)), "FLAG_T6_TOMB_OPEN")
	m.landmark("tomb", Rect2i(9, 33, 2, 2))
	m.landmark("broken_sword", Rect2i(m.point("t6_sword_soul"), Vector2i.ONE), true, 0, "t6_sword_soul")
	m.landmark("rubble", Rect2i(17, 38, 4, 2))
	for y in [32, 39]:
		m.lamp(6, y)
		m.lamp(13, y)
