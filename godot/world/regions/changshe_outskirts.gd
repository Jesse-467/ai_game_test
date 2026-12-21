@tool
extends RefCounted
## 长社。起点在官道西端，北面是三片互通的草营，南面为汉营与枯井。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const S = District.Surface
const CAMP := Rect2i(29, 9, 49, 25)
const TRAILS := [Vector4i(33, 46, 25, 0), Vector4i(52, 67, 18, 4)]
const FIRE_SITES := {
	"t2_fire_west": "FLAG_T2_FIRE_WEST",
	"t2_fire_middle": "FLAG_T2_FIRE_MIDDLE",
	"t2_fire_east": "FLAG_T2_FIRE_EAST"
}


static func plan(m: District) -> void:
	m.paint(Rect2i(3, 34, 89, 5), S.PATH)
	m.paint(Rect2i(17, 37, 4, 25), S.PATH)
	m.paint(Rect2i(17, 54, 44, 3), S.PATH)
	m.paint(Rect2i(44, 37, 4, 18), S.PATH)
	m.paint(Rect2i(74, 25, 9, 10), S.EARTH)
	m.paint(CAMP, S.EARTH)
	# 车辙从驿道向北弯去。拦截前，南北田埂都收束于官道。
	for r in [Rect2i(4, 18, 18, 11), Rect2i(5, 43, 10, 18), Rect2i(24, 45, 11, 8)]:
		m.paint(r, S.GRAIN)
	for line in [Rect2i(5, 30, 20, 2), Rect2i(5, 41, 20, 2)]:
		m.paint(line, S.WATER, true)
	m.bridge(Rect2i(17, 40, 3, 4))
	for x in [6, 11, 15, 19, 23, 26]:
		m.tree(x, 33, 9, 3.4)
		m.tree(x + 1, 43, 11, 3.7)
	# 车辕横倒在路北，官道中线和南侧三道始终留空。
	m.landmark("rig_t2_cart", Rect2i(m.point("t2_cart") - Vector2i.ONE, Vector2i(2, 1)))
	m.mark("长社官道", 12, 36, "辙印突然歪向田埂，半截断辕搁在泥里。")
	for name in FIRE_SITES:
		var tile := m.point(name)
		if Grid.BOUNDS.has_point(tile):
			m.landmark("rig_" + name, Rect2i(tile, Vector2i.ONE))
	m.share_prop("t2_oil_seal", "t2_fire_east")
	_west(m)
	_middle(m)
	_east(m)
	_han(m)


static func _west(m: District) -> void:
	m.building("camp_kit", 2, 36, 14, 7)
	m.building("camp_kit", 1, 40, 22, 5)
	m.rail(29, 23, 2)
	m.rail(36, 28, 3)
	m.rail(29, 30, 2)
	m.rail(31, 8, 7)
	m.prop("camp_kit", 5, 34, 30, 5, 4.2)
	m.landmark("rig_t2_supply_box", Rect2i(m.point("t2_supply_box") + Vector2i.UP, Vector2i.ONE))
	m.reeds(Rect2i(30, 26, 4, 2))
	m.reeds(Rect2i(36, 23, 2, 2))
	m.reeds(Rect2i(41, 26, 3, 2))
	m.mark("西营粮场", 33, 28, "断草挂在栅尖，守卒的脚步在横道上来来回回。")


static func _middle(m: District) -> void:
	m.building("camp_kit", 3, 49, 12, 7)
	m.building("camp_kit", 1, 57, 13, 5)
	m.rail(43, 14, 2)
	m.rail(47, 20, 2)
	m.rail(46, 29, 4)
	m.lamp(51, 27, true)
	m.landmark("rig_t2_grass_vat", Rect2i(m.point("t2_grass_vat") + Vector2i.UP, Vector2i.ONE))
	m.prop("props", 5, 53, 16, 1.6, 1.25, 1)
	m.reeds(Rect2i(44, 21, 2, 3))
	m.reeds(Rect2i(51, 19, 4, 2))
	m.reeds(Rect2i(56, 16, 3, 2))
	m.mark("中营马厩", 48, 19, "拴马桩旁积了一地草屑，马儿不时跺脚。")


static func _east(m: District) -> void:
	m.building("camp_kit", 1, 63, 15, 5)
	m.building("camp_kit", 1, 69, 23, 5)
	m.building("camp_kit", 4, 74, 14, 5)
	m.building("camp_kit", 0, 80, 24, 9, "黄巾中帐")
	m.rail(60, 9, 7)
	m.rail(61, 28, 4)
	m.reeds(Rect2i(61, 19, 3, 2))
	m.reeds(Rect2i(66, 15, 3, 2))
	# 大旗沿用中帐西南角旧旗座，不占波才亲卫脚下，也不作为新交互点。
	m.landmark("beacon_pier", Rect2i(m.point("t2_bocai") + Vector2i(-4, -3), Vector2i.ONE))
	m.lamp(83, 26, true)
	m.mark("东营帐后", 69, 15, "风声穿过帐缝，混着一丝熟悉的油气。")
	m.mark("黄巾中帐", 77, 29, "大纛下长刀林立，一人立在众军之前。")


static func _han(m: District) -> void:
	m.paint(Rect2i(37, 42, 39, 19), S.EARTH)
	m.building("camp_kit", 0, 56, 45, 9, "汉军行辕")
	for x in [42, 49, 63, 70]:
		m.building("camp_kit", 1, x, 52, 5)
		m.building("camp_kit", 3, x, 59, 5)
		m.lamp(x - 1, 54, true)
	m.prop("camp_kit", 5, 46, 42, 7, 4.2)
	m.rail(52, 60, 5)
	m.mark("汉军大营", 56, 48, "案头压着一角残图，传令骑来去匆忙。")
	m.building("borough", 1, 15, 52, 5)
	m.rail(12, 59, 3)
	m.landmark("well", Rect2i(18, 55, 2, 2), true, 0, "t2_dry_well")
	m.tree(23, 57, 10, 4.5)
	m.mark("废村", 20, 58, "旧井旁有新踩出的泥脚印。")
	for x in range(77, 91, 3):
		for y in range(43, 65, 4):
			m.tree(x + (y % 3), y, 11, m.rng.randf_range(3.1, 5.3))
