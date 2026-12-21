@tool
extends RefCounted
## 燕台学舍。南门、墨池小桥、讲堂共用三格宽的中轴，左右另有绕池通廊。
## 门洞、室内地面和栏墙由 District.hall 一并落位。先铺地，再摆有占地的物件。

const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const S = District.Surface
const LECTURE := Rect2i(38, 19, 20, 11)
const LIBRARY := Rect2i(29, 31, 10, 10)
const SCRIPTORIUM := Rect2i(57, 31, 10, 10)
const TEA_ROOM := Rect2i(30, 45, 10, 7)
const BRIDGE := Rect2i(46, 34, 3, 7)


static func plan(m: District) -> void:
	_paths(m)
	_pond(m)
	_lecture(m)
	_library(m)
	_copy_room(m)
	_tea_room(m)
	_north_gardens(m)
	_front_court(m)


static func _paths(m: District) -> void:
	m.paint(Rect2i(29, 19, 38, 34), S.SNOW if m.winter else S.GRASS)
	m.paint(Rect2i(31, 24, 3, 6), S.PATH)
	m.paint(Rect2i(61, 24, 3, 6), S.PATH)
	m.paint(Rect2i(30, 28, 36, 3), S.STONE)
	m.paint(Rect2i(39, 31, 18, 11), S.STONE)
	m.paint(Rect2i(29, 41, 38, 4), S.STONE)
	m.paint(Rect2i(31, 52, 15, 1), S.PATH)
	m.paint(Rect2i(40, 44, 2, 9), S.PATH)
	m.paint(Rect2i(50, 47, 15, 3), S.PATH)
	m.paint(Rect2i(59, 44, 3, 5), S.PATH)
	m.paint(Rect2i(44, 44, 7, 8), S.STONE)
	m.paint(Rect2i(46, 29, 3, 24), S.STONE)
	# 长廊只遮雨，不在讲堂和两厢的门口添实体柱。
	m.gallery(39, 31, 10, true)
	m.gallery(54, 31, 10, true)
	m.gallery(29, 42, 11)
	m.gallery(56, 42, 10)


static func _pond(m: District) -> void:
	m.paint(Rect2i(44, 35, 8, 1), S.WATER, true)
	m.paint(Rect2i(42, 36, 12, 3), S.WATER, true)
	m.paint(Rect2i(43, 39, 10, 1), S.WATER, true)
	m.bridge(BRIDGE)
	for stone: Vector2 in [Vector2(42, 35), Vector2(53, 39)]:
		m.prop("furnishings", 7, stone.x, stone.y, 1.87, 1.85, 1)
	for side: int in [44, 50]:
		for y: int in [34, 40]:
			_light(m, "props", 13, side, y, 1.10, 1.27, 43)
	for edge: Vector2 in [Vector2(42.3, 36.3), Vector2(42, 38.6), Vector2(45.1, 39.3),
			Vector2(49.3, 35), Vector2(51.7, 35), Vector2(53, 36.3), Vector2(51.8, 39.3)]:
		var slot := 4 if m.winter else (1 if edge.y > 37 else 2)
		var rock := m.prop("beside", slot, edge.x, edge.y, 1.42, 1.28)
		rock.flip = edge.x > 47
		rock.shadow = false
	m.mark("墨池小桥", 47, 37, "两岸各有一方砚石。学童在石上蘸水习字，墨迹干了便再写一遍。")


static func _lecture(m: District) -> void:
	m.hall(LECTURE, 47, "lecture")
	# 北壁居中设松屏。先生 (47,22) 和研读书案 (49,23) 为剧情实体，保持四周可达。
	for x: int in [40, 43, 51, 54]:
		_shelf(m, x, 20, 3)
	m.prop("han_interior", 5, 47, 20, 3.4, 2.55, 3)
	_desk(m, 44.5, 22, true)
	var atlas := m.point("academy_books")
	m.landmark("study_desk", Rect2i(atlas + Vector2i.UP, Vector2i(2, 1)), true, 0, "academy_books")
	for x: int in [40, 55]:
		if m.winter:
			_light(m, "furnishings", 8, x, 22, 1.62, 1.48, 43)
		else:
			m.prop("han_interior", 0, x, 22, 1.92, 1.63, 1)
	for x: float in [40.5, 43.5, 51.5, 54.5]:
		for y: int in [24, 27]:
			_desk(m, x, y, false)
	for x: int in [39, 56]:
		_light(m, "furnishings", 6, x, 26, 1.20, 1.54, 68)
	for x: int in [44, 50]:
		_gate_light(m, x, 30)
	var note := "铜炉里埋着炭。先生留出一圈暖席，等早来的孩子背过昨日的书。"
	if not m.winter:
		note = "案上的墨早已磨好。先生把头两排留给清早下田的学童。"
	m.mark("燕台讲堂", 47, 24, note)
	m.mark("讲堂前阶", 47, 30, "门内松屏前坐着先生。东首摊开的一卷《山河志》可供翻阅。")


static func _library(m: District) -> void:
	m.hall(LIBRARY, 34, "library")
	for x: float in [30.5, 33.5, 36.5]:
		_shelf(m, x, 32, 2)
	for y: int in [35, 38]:
		m.prop("furnishings", 1, 30, y, 2.45, 2.30, 1, 2).flip = true
	m.prop("han_interior", 7, 37, 36, 1.95, 1.94, 1, 2).flip = true
	m.prop("han_interior", 3, 33.5, 35, 2.30, 1.93, 2)
	_desk(m, 36.5, 38, true)
	_light(m, "furnishings", 6, 31, 39, 1.09, 1.36, 60)
	m.mark("西厢藏简室", 34, 37, "架上悬着木签。一束束简牍按篇排开，最下层放着学童带来的旧书。")


static func _copy_room(m: District) -> void:
	m.hall(SCRIPTORIUM, 61, "scriptorium")
	m.prop("han_interior", 5, 59.5, 32, 2.27, 2.10, 2)
	m.prop("han_interior", 7, 62, 32, 2.0, 2.12, 1)
	_shelf(m, 64.5, 32, 2)
	_desk(m, 59.5, 35, false)
	_desk(m, 63.5, 35, true)
	_desk(m, 64.5, 38, false)
	_light(m, "furnishings", 6, 58, 38, 1.10, 1.36, 60)
	m.mark("东厢抄书室", 61, 36, "窗下两张案，一人读，一人抄。念到渡口的名字，两人都停下笔来。")


static func _tea_room(m: District) -> void:
	m.hall(TEA_ROOM, 35, "tea")
	_light(m, "han_interior", 4, 32, 46, 3.0, 2.53, 50, 3)
	m.prop("han_interior", 7, 37, 46, 2.88, 2.50, 3)
	m.prop("han_interior", 1, 32.5, 49, 2.2, 1.85, 2)
	m.prop("han_interior", 0, 37.5, 49, 2.18, 1.83, 2)
	m.prop("beside", 7 if m.winter else 11, 30, 52, 1.68, 1.41, 1)
	m.mark("煮茗小舍", 35, 48, "一锅滚水，几碗粗茶。来听书的、来送饭的，都能在这里歇一歇。")


static func _north_gardens(m: District) -> void:
	# 松亭与钟架分置两隅，庭中可从东西两侧绕回讲堂门前。
	_shelter(m, 6, 32, 23)
	_shelter(m, 7, 62, 23)
	_tree(m, 30, 20, 14, 3.9)
	_tree(m, 35, 21, 12, 3.75)
	_tree(m, 65, 20, 14, 4.1)
	_tree(m, 59, 21, 3, 3.56)
	for stone: Vector2i in [Vector2i(30, 25), Vector2i(36, 23), Vector2i(64, 25)]:
		m.prop("beside", 4 if m.winter else 1, stone.x, stone.y, 1.95, 1.67, 1)
	m.prop("han_interior", 0, 35.5, 26, 2.0, 1.55, 2)
	m.prop("furnishings", 7, 60, 26, 1.74, 1.81, 1)
	m.mark("听松亭", 32, 25, "亭中席边压着一片松针，风一过，长廊下的读书声便低了。")
	m.mark("课钟", 62, 25, "钟下的石面磨得光亮。散学时，孩子们都爱等在这里听余音。")


static func _front_court(m: District) -> void:
	for x: int in [44, 50]:
		_gate_light(m, x, 50)
		m.prop("furnishings", 7, x, 45, 1.74, 1.95, 1)
	_tree(m, 42, 48, 3, 3.95)
	_tree(m, 52, 49, 3, 4.05)
	_tree(m, 64, 51, 14, 3.88)
	_tree(m, 65, 45, 12, 3.30)
	_shelter(m, 6, 63, 48)
	for x: int in [54, 58]:
		m.prop("cloisters", 8, x, 46, 2.1, 2.21, 1)
	for plant: Vector2 in [Vector2(42.3, 45.2), Vector2(43.5, 48.1), Vector2(42.8, 50.1),
			Vector2(51.5, 46.1), Vector2(51.8, 50.8), Vector2(55.6, 45.7), Vector2(60.4, 46.3),
			Vector2(62.8, 50.7), Vector2(66.0, 49.6), Vector2(36.5, 26.5), Vector2(64.8, 26.7)]:
		var bush := m.prop("beside", 5 if m.winter else 0, plant.x, plant.y, 1.36, 1.06)
		bush.shadow = false
		bush.flip = plant.x < 47
	m.mark("燕台学舍南门", 47, 50, "石径过桥直抵讲堂。出南门，便是涿郡西北的街巷。")
	m.mark("碑前小庭", 57, 49, "碑上刻的尽是乡人姓名。出过一束柴、一篓粟的，也在其列。")


static func _tree(m: District, x: int, y: int, index: int, tall: float) -> void:
	var slot := index
	if m.winter:
		slot = 6 if index == 3 else 4
	var plant := m.prop("beside", slot, x, y, tall, tall * 0.96, 1)
	plant.flip = x > 47


static func _shelter(m: District, index: int, x: int, y: int) -> void:
	var roof := m.prop("cloisters", index, x, y, 4.35, 3.87, 3, 2)
	roof.architecture = true


static func _shelf(m: District, x: float, y: int, span: int) -> void:
	m.prop("furnishings", 1, x, y, 1.0 + span, 1.1 + span * 0.56, span)


static func _desk(m: District, x: float, y: int, lit: bool) -> void:
	var desk := m.prop("furnishings", 2 if lit else 0, x, y, 2.12, 1.78, 2)
	if lit:
		m.lights.append(desk.anchor)


static func _gate_light(m: District, x: int, y: int) -> void:
	var post := _light(m, "han_interior", 8, x, y, 1.42, 1.84, 58)
	post.flip = x > 47


static func _light(m: District, sheet: String, index: int, x: int, y: int,
		width: float, height: float, _lift: float, span := 1) -> District.Prop:
	var item := m.prop(sheet, index, x, y, width, height, span)
	m.lights.append(item.anchor)
	return item
