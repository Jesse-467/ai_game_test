@tool
extends RefCounted
## 宗祠。外院、机关前廊、东西两室和北丹房均由实体墙与门分界。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(m.grounds.temple_court, S.STONE)
	m.paint(Rect2i(12, 5, 70, 45), S.STONE)
	m.paint(Rect2i(37, 17, 26, 21), S.BOARD)
	m.paint(Rect2i(17, 26, 14, 12), S.BOARD)
	m.wall(Rect2i(2, 49, 44, 1))
	m.wall(Rect2i(49, 49, 45, 1))
	m.gate(Rect2i(46, 49, 3, 1), "FLAG_T2_SHRINE_OPEN")
	m.prop("landmarks", 1, 47, 49, 9, 4.9)
	m.landmark("tomb", Rect2i(39, 54, 2, 2))
	for x in [33, 60]:
		m.building("landmarks", 5, x, 56, 9)
		m.tree(x, 60, 11, 5.0)
	for x in [43, 51]:
		m.lamp(x, 51)
		m.lamp(x, 61)
	m.mark("颍川宗祠", 47, 58, "香灰沿着石缝散开，残碑上旧日的姓名已经模糊。")
	_gallery(m)
	_wings(m)
	_vault(m)


static func _gallery(m: District) -> void:
	m.wall(Rect2i(2, 40, 37, 9))
	m.wall(Rect2i(56, 40, 38, 9))
	m.paint(m.grounds.tiles, S.EARTH)
	m.paint(m.grounds.safe_path, S.STONE)
	for x in [41, 44, 50, 53]:
		for y in [42, 44]:
			m.landmark("rig_t2_dart_tiles", Rect2i(x, y, 1, 1), false, x + y)
	for x in [39, 55]:
		m.lamp(x, 41, true)
		m.lamp(x, 46, true)
	m.mark("石甬道", 48, 45, "铜孔间积着薄灰，几处青砖却露出磨亮的本色。")


static func _wings(m: District) -> void:
	m.wall(Rect2i(13, 22, 20, 1))
	m.wall(Rect2i(13, 23, 1, 16))
	m.wall(Rect2i(14, 38, 19, 1))
	m.wall(Rect2i(32, 23, 1, 8))
	m.wall(Rect2i(32, 35, 1, 3))
	m.landmark("rig_t2_furnace", Rect2i(18, 28, 3, 3))
	m.lamp(16, 31, true)
	m.lamp(22, 31, true)
	m.landmark("study_desk", Rect2i(25, 32, 3, 1))
	m.mark("西偏厅", 24, 33, "铜管没入砖缝，墙后的闷响一阵紧过一阵。")
	m.landmark("altar", Rect2i(45, 19, 5, 2))
	m.landmark("study_desk", Rect2i(39, 27, 4, 1))
	m.landmark("study_desk", Rect2i(52, 23, 4, 1))
	m.landmark("service", Rect2i(57, 29, 3, 1), true, District.Service.TEA, "t2_shrine_tea")
	m.gallery(38, 34, 24)
	for x in [38, 61]:
		m.lamp(x, 20)
		m.lamp(x, 31)
	m.mark("内殿", 47, 27, "一排旧卷被人翻得散乱，案头的朱墨还没干。")


static func _vault(m: District) -> void:
	var opening := Rect2i(m.point("t2_shrine_lamp") + Vector2i(-1, -2), Vector2i(3, 1))
	m.enclosure(m.grounds.vault, opening, "FLAG_T2_SHRINE_LAMP")
	m.landmark("scroll_shelf", Rect2i(58, 8, 5, 1))
	m.landmark("mechanism", Rect2i(48, 8, 2, 2), true, 2)
	m.lamp(46, 9)
	m.lamp(63, 12)
