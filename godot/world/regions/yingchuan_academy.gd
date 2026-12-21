@tool
extends RefCounted
## 颍川书院。西溪畔松下棋局，东院古井，讲堂后的两重门通北阁。
const District = preload("res://world/district.gd")
const S = District.Surface
const LIBRARY := Rect2i(38, 16, 20, 9)


static func plan(m: District) -> void:
	m.water_opacity = 0.57
	m.ground_skins[S.WATER] = "pebbles"
	m.paint(Rect2i(44, 6, 7, 60), S.STONE)
	m.paint(Rect2i(21, 38, 56, 5), S.PATH)
	m.paint(Rect2i(27, 26, 44, 7), S.STONE)
	m.paint(Rect2i(28, 22, 5, 19), S.PATH)
	m.paint(Rect2i(59, 14, 5, 28), S.PATH)
	m.paint(Rect2i(15, 48, 66, 7), S.WATER, true)
	for x in [27, 47, 54, 68]:
		m.bridge(Rect2i(x - 2, 47, 5, 9))
		m.lamp(x - 3, 56)
	m.wall(Rect2i(18, 10, 27, 1))
	m.wall(Rect2i(50, 10, 29, 1))
	m.prop("landmarks", 1, 47, 10, 9, 6)
	m.prop("landmarks", 1, 47, 59, 11, 6).pennant = "sunbird"
	m.rail(26, 59, 8)
	m.rail(53, 59, 8)
	m.mark("泮池", 47, 51, "桥下有锦鲤蹭过苔痕。桥上不时有学子吟诵。")
	_library(m)
	_dormitory(m)
	_court(m)
	_orchard(m)


static func _library(m: District) -> void:
	m.hall(LIBRARY, 47, "library")
	for x in [40, 44, 51, 55]:
		m.landmark("scroll_shelf", Rect2i(x, 17, 2, 1))
	var window := m.point("t2_window")
	var drawer := m.point("t2_recess")
	m.landmark("study_window", Rect2i(window + Vector2i(0, -2), Vector2i(2, 1)), true, 0, "t2_window")
	m.landmark("library_recess", Rect2i(drawer + Vector2i(-1, -2), Vector2i(3, 1)), true, 0, "t2_recess")
	for x in [41, 53]:
		m.landmark("study_desk", Rect2i(x, 21, 2, 1))
	m.lights.append(m.rooms.back().get_center())
	m.lamp(44, 25)
	m.lamp(50, 25)
	m.mark("藏书阁", 47, 22, "一卷卷竹木简依次上架，窗下散着断裂的编绳。")
	m.gallery(35, 26, 25)
	m.landmark("rig_t2_book_well", Rect2i(m.point("t2_book_well") + Vector2i(-1, -2), Vector2i(2, 2)))
	m.tree(64, 18, 9, 4.2)
	m.mark("东井", 61, 19, "绳索磨得发亮，辘轳吱呀作响。")


static func _dormitory(m: District) -> void:
	var bed := m.point("t2_pillow")
	var cord := m.point("t2_cord")
	m.hall(Rect2i(23, 16, 11, 9), 29, "dormitory")
	m.landmark("sleeping_mat", Rect2i(bed + Vector2i(-1, -2), Vector2i(3, 2)), true, 0, "t2_pillow")
	m.landmark("scroll_shelf", Rect2i(30, 17, 3, 1))
	m.landmark("study_desk", Rect2i(30, 19, 2, 1))
	m.landmark("rope_basket", Rect2i(cord + Vector2i.UP, Vector2i.ONE), true, 0, "t2_cord")
	m.landmark("screen", Rect2i(24, 21, 3, 1))
	var papers := m.point("t2_basket")
	m.landmark("book_dryer", Rect2i(papers + Vector2i.UP, Vector2i(2, 1)), true, 0, "t2_basket")
	m.lamp(27, 25)
	m.lamp(32, 25)
	m.lights.append(m.rooms.back().get_center())
	m.mark("斋舍", 29, 22, "湿衣挂在屏风上。屋角还搁着缀简的绳与晒书的篾匾。")


static func _court(m: District) -> void:
	m.hall(Rect2i(38, 34, 20, 11), 47, "lecture")
	for x in [40, 53]:
		for y in [36, 39, 42]:
			m.landmark("study_desk", Rect2i(x, y, 2, 1))
	m.landmark("study_desk", Rect2i(46, 36, 4, 1))
	m.mark("讲堂", 47, 41, "案上各搁着一卷简，席间争论正酣。")
	m.building("landmarks", 3, 69, 32, 9, "东塾")
	for x in [34, 60]:
		m.lamp(x, 32)
		m.tree(x, 37, 10, 4.0)
		m.tree(x, 44, 10, 4.5)


static func _orchard(m: District) -> void:
	m.paint(Rect2i(18, 35, 12, 10), S.STONE)
	m.landmark("chess_table", Rect2i(m.point("t2_chess") + Vector2i(-1, -2), Vector2i(3, 2)), true, 0, "t2_chess")
	m.tree(21, 38, 11, 5.2)
	m.tree(26, 36, 11, 4.6)
	m.mark("松荫", 24, 41, "棋枰上落着一枚松针。两盏茶早已凉透。")
	for x in [7, 11, 15, 79, 84, 89]:
		for y in range(8, 66, 5):
			if y not in [48, 53]:
				m.tree(x, y + (x % 3), 10, m.rng.randf_range(3.5, 5.0))
