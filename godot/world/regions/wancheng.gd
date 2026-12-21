@tool
extends RefCounted
## 南阳宛城。中轴通城门，外濠东岸另有可供摸查的水沟和窄桥。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(44, 10, 7, 55), S.PATH)
	m.paint(Rect2i(18, 42, 64, 12), S.EARTH)
	m.paint(Rect2i(20, 31, 64, 6), S.PATH)
	m.paint(Rect2i(12, 8, 73, 18), S.STONE)
	m.paint(Rect2i(4, 37, 89, 5), S.WATER, true)
	for x in [22, 47, 74]:
		m.bridge(Rect2i(x - 2, 36, 5, 7))
	m.wall(Rect2i(4, 26, 41, 2))
	m.wall(Rect2i(50, 26, 20, 2))
	m.wall(Rect2i(74, 26, 18, 2))
	m.prop("landmarks", 1, 47, 27, 11, 6)
	m.gallery(70, 26, 4)
	for x in [13, 36, 59, 86]:
		m.building("landmarks", 6, x, 28, 5)
		m.prop("props", 14, x + 2, 29, 1.9, 3.0, 1)
		m.lamp(x - 2, 30, true)
	_camp(m)
	_east(m)
	_city(m)


static func _camp(m: District) -> void:
	m.building("camp_kit", 0, 62, 46, 9, "江东行辕")
	m.landmark("service", Rect2i(36, 50, 4, 1), true, District.Service.WINE, "t3_comrades_wine")
	m.prop("market", 11, 36, 52, 1.36, 1.22, 1)
	m.lamp(43, 50, true)
	m.lamp(58, 49, true)
	m.lamp(66, 49, true)
	for x in [23, 30, 38, 55, 64, 72]:
		m.building("camp_kit", 1, x, 59, 5)
		m.rail(x - 1, 61, 2)
	for x in [15, 20, 26, 73, 79, 85]:
		m.tree(x, 63, 9, 4.5)
	m.mark("宛城南营", 40, 52, "刀旁搁着两只粗陶碗，酒坛下压着一块刻了胜负的木片。")
	m.mark("江东营", 62, 49, "水纹牙旗迎风舒展，传令兵正往来于诸帐之间。")


static func _east(m: District) -> void:
	m.paint(Rect2i(72, 29, 11, 5), S.EARTH)
	m.paint(Rect2i(59, 34, 13, 2), S.WATER, true)
	m.rail(66, 31, 5)
	m.landmark("rig_t3_oil_pipe", Rect2i(m.point("t3_oil_pipe") - Vector2i.ONE, Vector2i(2, 1)))
	m.landmark("rig_t3_smoke_vessel", Rect2i(81, 31, 1, 1))
	m.landmark("rig_t3_arrow_pile", Rect2i(62, 19, 2, 2))
	m.mark("东壕", 73, 35, "窄沟贴着墙根拐弯，水面浮着一层彩光。")
	m.landmark("rubble", Rect2i(18, 31, 6, 2), true, 2)
	m.landmark("rubble", Rect2i(23, 34, 3, 2), true, 3)
	m.mark("废屋", 21, 35, "石砖被野草顶得东歪西斜，半扇门板平躺在雨地里。")


static func _city(m: District) -> void:
	m.building("landmarks", 0, 47, 15, 11, "宛城县府")
	m.building("landmarks", 6, 37, 14, 5)
	for x in [16, 25, 60, 69, 78]:
		m.building("borough", x % 5, x, 14, 7)
		m.tree(x + 3, 17, 10, 3.6)
		m.landmark("rubble", Rect2i(x, 20, 2 if x == 60 else 3, 2), true, x)
	m.lamp(43, 20, true)
	m.lamp(51, 20, true)
	m.mark("城楼", 39, 16, "斜阳透过箭孔，远处的军旗低垂下来。")
	m.mark("县府前街", 47, 23, "军鼓渐稀，屋脊上还挂着一绺焦黑的黄布。")
