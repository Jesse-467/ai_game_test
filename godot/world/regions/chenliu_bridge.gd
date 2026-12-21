@tool
extends RefCounted
## 陈留断桥。东西两岸全长隔水，五格宽的桥身连接两条驿道，无法从河滩抄过战场。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(43, 27, 8, 40), S.PATH)
	m.paint(Rect2i(11, 29, 78, 5), S.STONE)
	m.paint(Rect2i(18, 43, 32, 6), S.PATH)
	m.paint(Rect2i(22, 21, 5, 28), S.PATH)
	m.paint(Rect2i(52, 0, 14, 72), S.WATER, true)
	m.paint(Rect2i(7, 18, 46, 6), S.WATER, true)
	m.bridge(m.grounds.deck, m.grounds.breakaway, "FLAG_T5_BRIDGE_BROKEN")
	m.bridge(Rect2i(35, 17, 4, 8))
	_west(m)
	_bridgehead(m)
	_east(m)


static func _west(m: District) -> void:
	m.hall(Rect2i(13, 40, 15, 11), 23, "station")
	m.landmark("scroll_shelf", Rect2i(14, 41, 3, 1))
	m.landmark("rubble", Rect2i(18, 43, 3, 2))
	_cellar(m)
	m.landmark("study_desk", Rect2i(24, 43, 2, 1))
	m.tree(11, 45, 11, 4.1)
	m.tree(19, 53, 11, 4.7)
	m.lamp(26, 51)
	m.mark("废驿", 23, 50, "大半屋瓦已经破碎，雪从缺口落在地板上。")
	m.landmark("cart", Rect2i(39, 50, 2, 3))
	m.lamp(42, 53, true)
	m.rail(42, 55, 2)
	m.mark("驿道火堆", 44, 54, "孤火上方的雪花还没落地便化成了水。")
	m.landmark("rubble", Rect2i(19, 24, 4, 2))
	m.rail(27, 25, 3)
	var stream := m.point("t5_stream")
	m.landmark("river_dip", Rect2i(stream + Vector2i.UP, Vector2i.ONE), false, 0, "t5_stream")
	m.mark("上游浅湾", stream.x + 1, stream.y + 1, "水草间有被马齿扯断的新茬。")
	for x in [7, 12, 17, 20, 30, 34, 38]:
		for y in [8, 13, 36, 56, 61]:
			m.tree(x, y + x % 2, 11, m.rng.randf_range(3.1, 5.2))


## 板缝在东侧地板，门洞在地窖东墙。复用原来的通行口，木板由机关层接管。
static func _cellar(m: District) -> void:
	var cellar: Rect2i = m.grounds.cellar
	var boards := m.point("t5_cellar")
	var gate := Rect2i(cellar.end.x, boards.y - 1, 1, 3)
	var north := cellar.position.y - 1
	m.wall(Rect2i(gate.position.x, north, 1, gate.position.y - north))
	m.wall(Rect2i(cellar.position.x, north, cellar.size.x, 1))
	m.wall(Rect2i(gate.position.x, gate.end.y, 1, cellar.end.y - gate.end.y))
	m.clearable(gate, "FLAG_T5_CELLAR_OPEN")
	var span := gate.grow_individual(1, 0, 0, 0).merge(Rect2i(boards, Vector2i.ONE))
	m.landmark("rig_t5_cellar", span, false)


static func _bridgehead(m: District) -> void:
	for y in [27, 35]:
		m.lamp(51, y)
		m.lamp(67, y)
	m.landmark("rig_t5_stakes", Rect2i(m.point("t5_stakes") + Vector2i(-2, -1), Vector2i(4, 1)))
	# 火绳只落在东岸、干燥桥肩。水上断段唯一的控制权仍交给 bridge()。
	var shoulder := Vector2i(m.grounds.breakaway.end.x, m.grounds.deck.position.y)
	var cord := Rect2i(shoulder, Vector2i.ONE).merge(Rect2i(m.point("t5_fuse"), Vector2i.ONE))
	m.landmark("rig_t5_fuse", cord, false)
	m.landmark("rubble", Rect2i(47, 27, 3, 1))
	m.tree(50, 25, 11, 4.1)
	m.mark("陈留桥头", 50, 31, "绳索绷得笔直，木板在冷风中作响。")
	m.mark("雪夜长桥", 58, 31, "河谷间回荡的马蹄声，一阵紧过一阵。")


static func _east(m: District) -> void:
	m.paint(Rect2i(69, 30, 20, 10), S.EARTH)
	m.building("camp_kit", 0, 79, 29, 9, "义军行营")
	m.landmark("feast", Rect2i(77, 32, 5, 1))
	m.lamp(75, 34, true)
	m.lamp(83, 34, true)
	m.mark("陈留东营", 79, 35, "一坛封好的酒摆在案旁，纸上墨迹还没干透。")
	for x in [71, 78, 85]:
		for y in [19, 45, 52]:
			m.building("camp_kit", 1, x, y, 5)
			m.tree(x + 3, y, 11, 4.2)
