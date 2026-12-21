@tool
extends RefCounted
## 药谷。溪水在北壁劈出窄口，瀑后石道与寒潭边药圃互通。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.ground_skins[S.STONE] = "old_paving"
	m.paint(Rect2i(45, 47, 5, 20), S.PATH)
	m.paint(Rect2i(25, 46, 39, 5), S.PATH)
	m.paint(Rect2i(29, 27, 8, 22), S.PATH)
	m.paint(Rect2i(58, 21, 6, 26), S.PATH)
	m.paint(Rect2i(30, 23, 37, 5), S.PATH)
	m.paint(Rect2i(39, 30, 19, 14), S.WATER, true)
	m.paint(Rect2i(45, 14, 8, 50), S.WATER, true)
	m.paint(Rect2i(48, 17, 23, 5), S.WATER, true)
	m.bridge(Rect2i(43, 46, 12, 4))
	m.bridge(Rect2i(43, 24, 12, 3))
	# 南口留出小径和石滩，溪面在桥下连续。
	m.paint(Rect2i(43, 50, 11, 17), S.GRASS)
	m.paint(Rect2i(46, 50, 3, 17), S.PATH)
	m.paint(Rect2i(49, 50, 4, 7), S.WATER, true)
	m.paint(Rect2i(50, 57, 3, 4), S.WATER, true)
	m.prop("beside", 1, 50.5, 61, 1.8, 1.46, 2)
	m.tree(43, 57, 9, 4.2)
	m.tree(53, 58, 10, 3.75)
	m.prop("beside", 11, 44, 60, 1.48, 1.4)
	m.prop("beside", 0, 51, 62, 1.83, 1.3)
	m.paint(Rect2i(45, 43, 8, 3), S.WATER, true)
	for r in [Rect2i(23, 42, 8, 4), Rect2i(28, 30, 7, 5), Rect2i(62, 39, 8, 6), Rect2i(55, 23, 4, 4)]:
		m.paint(r, S.FIELD)
	_waterfall(m)
	for x in [16, 21, 74, 80, 86]:
		for y in [25, 30, 39, 46, 53, 58]:
			m.tree(x, y + (x % 2), 10, m.rng.randf_range(3.2, 4.5))
	m.landmark("rubble", Rect2i(36, 29, 3, 2), true, -1)
	m.landmark("rubble", Rect2i(53, 21, 2, 2), true, -1)
	m.mark("寒潭", 59, 40, "雾气贴着水面浮动，青苔漫上石壁。")
	m.mark("草庐旧圃", 29, 46, "旧日药畦的分界还依稀可见，草木却早已混长在一处。")


static func _waterfall(m: District) -> void:
	# 岩脊连至谷界。水帘遮住东侧窄棱，单格扣除鞋掌后横向可移约半格。
	var curtain := Rect2i(59, 18, 5, 1)
	var ledge := curtain.end.x - 1
	m.paint(Rect2i(58, 10, 18, 6), S.STONE)
	m.paint(Rect2i(ledge, 15, 1, 8), S.STONE)
	m.cliff(Rect2i(2, 16, ledge - 2, 2))
	m.cliff(Rect2i(ledge + 1, 16, 93 - ledge, 2))
	m.cliff(Rect2i(2, 4, 92, 2))
	m.cascades.append(curtain)
	m.landmark("tomb", Rect2i(69, 8, 2, 2))
	m.gallery(68, 10, 8)
	m.tree(74, 13, 11, 4.8)
	m.mark("飞瀑", 60, 22, "白练垂下，岩边并无积水，只有一条磨平的石棱。")
