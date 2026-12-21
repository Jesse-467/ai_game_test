@tool
extends RefCounted
## 同一座洛阳跨两幕。西市、鸿都门、武馆保留街巷尺度，入秋以后改戒严哨线并封闭旧总坛。
const District = preload("res://world/district.gd")
const S = District.Surface
const CURFEW := Rect2i(25, 33, 43, 20)
const CURFEW_GUARDS := [Vector4i(32, 45, 48, 0), Vector4i(49, 65, 39, 2)]
const RESIDENCE := Rect2i(60, 14, 28, 22)
const RESIDENCE_GUARDS := [Vector4i(64, 82, 24, 0), Vector4i(67, 79, 17, 3)]


static func post_guards(m: District) -> Array[Vector4i]:
	var book := m.point("t4_post")
	return [
		Vector4i(book.x - 4, book.x + 5, book.y + 1, 0),
		Vector4i(book.x - 3, book.x + 3, book.y - 3, 3)
	]


static func plan(m: District) -> void:
	var siege := m.season == "T5"
	m.paint(Rect2i(9, 6, 79, 59), S.STONE)
	for rect in [Rect2i(9, 33, 20, 5), Rect2i(27, 37, 5, 21), Rect2i(43, 7, 8, 58),
			Rect2i(25, 47, 40, 4), Rect2i(59, 33, 5, 24)]:
		m.paint(rect, S.PATH)
	m.wall(Rect2i(5, 64, 40, 2))
	m.wall(Rect2i(50, 64, 40, 2))
	m.prop("landmarks", 1, 47, 65, 11, 6)
	m.wall(Rect2i(6, 5, 83, 2))
	_market(m, siege)
	_scholars(m, siege)
	_alley(m)
	_clinic(m)
	if siege:
		_estate(m)
	else:
		_archive(m)


static func _market(m: District, siege: bool) -> void:
	m.mark("朱雀大街", 47, 54, "暮鼓过后，灯下只余军靴的声响。" if siege else "贩帛的、卖茶的，嗓门都要盖过街口那面大鼓。")
	m.mark("西市", 28, 51, "旧货摊的夹层里塞满铜件，齿轮缺了两颗牙。")
	m.paint(Rect2i(10, 44, 21, 12), S.EARTH)
	m.landmark("stall", Rect2i(16, 45, 4, 2), true, District.Trade.WINE)
	m.landmark("stall", Rect2i(24, 49, 4, 2), true, District.Trade.CLOTH)
	m.landmark("stall", Rect2i(30, 52, 4, 2), true, District.Trade.MEDICINE)
	m.landmark("gong", Rect2i(42, 54, 2, 1))
	m.lamp(21, 47)
	m.lamp(28, 54)
	m.lamp(44, 59)
	m.lamp(50, 59)
	m.building("borough", 2, 38, 58, 7, "永宁里")
	m.building("landmarks", 5, 59, 51, 9, "城南旧祠")
	m.tree(55, 55, 11, 4.5)
	m.tree(63, 54, 10, 4.0)
	if siege:
		m.building("camp_kit", 0, 24, 57, 7, "西凉营")
		m.lamp(20, 59, true)
		m.prop("props", 14, 27, 58, 2.4, 3.6, 1)
		m.reeds(Rect2i(35, 49, 4, 2))
		m.reeds(Rect2i(42, 46, 3, 2))
		m.reeds(Rect2i(51, 40, 3, 2))
		m.reeds(Rect2i(59, 37, 3, 2))
	else:
		m.building("borough", 0, 24, 58, 7)
		m.landmark("mechanism", Rect2i(15, 49, 2, 1), true, 1)


static func _scholars(m: District, siege: bool) -> void:
	m.building("landmarks", 0, 48, 20, 15, "北宫")
	m.prop("landmarks", 1, 49, 25, 11, 5)
	m.rail(36, 25, 4)
	m.rail(55, 25, 2)
	m.mark("北宫门", 49, 28, "宫门外停着几辆空车，马夫都已不见踪影。")
	m.building("landmarks", 3, 54, 34, 7, "鸿都门学")
	m.gallery(51, 35, 8)
	m.lamp(58, 36)
	m.mark("鸿都门", 56, 37, "看门人把坏了一角的铜砚压在书页上。")
	var tavern := Rect2i(58, 41, 3, 1)
	if siege:
		m.landmark("study_desk", tavern)
	else:
		m.landmark("service", tavern, true, District.Service.WINE, "t4_guihua_wine")
	m.building("landmarks", 3, 41, 42, 7, "王越武馆")
	m.mark("王越武馆", 43, 45, "阶前两排浅痕，是历年弟子起剑落步时踏出来的。")
	if not siege:
		_post(m)
	m.building("borough", 6, 33, 16, 7)
	m.landmark("tomb", Rect2i(30, 10, 2, 2))
	m.lamp(36, 13)
	m.lamp(27, 19)
	m.gallery(14, 9, 8)
	m.landmark("study_desk", Rect2i(15, 8, 3, 1))
	m.tree(12, 11, 11, 4.7)
	m.tree(23, 9, 10, 3.8)
	if siege:
		m.landmark("rubble", Rect2i(34, 34, 5, 2))
		m.landmark("rubble", Rect2i(39, 37, 2, 1), true, 2)
		m.mark("旧宅", 38, 38, "半扇焦门倒在阶旁，黑暗里传出几声极轻的咳嗽。")
	else:
		m.building("borough", 4, 36, 36, 7, "太学生舍")
		m.tree(33, 38, 9, 3.9)


static func _post(m: District) -> void:
	var book := m.point("t4_post")
	var stone := m.point("t4_stela_gallery")
	m.landmark("stone_classics", Rect2i(stone + Vector2i(-3, -1), Vector2i(5, 1)), true, 0, "t4_stela_gallery")
	m.landmark("study_desk", Rect2i(book + Vector2i(-1, -1), Vector2i(3, 1)), true, 0, "t4_post")
	m.gallery(book.x - 7, book.y - 5, 6)
	m.wall(Rect2i(book + Vector2i(3, -2), Vector2i(4, 1)))
	m.rail(book.x - 3, book.y + 3, 2)
	m.reeds(Rect2i(book + Vector2i(-4, 2), Vector2i(1, 2)))
	m.reeds(Rect2i(book + Vector2i(2, 2), Vector2i(3, 1)))
	m.reeds(Rect2i(book + Vector2i(-5, -2), Vector2i(2, 2)))
	m.lamp(book.x + 4, book.y - 1)
	m.mark("公车门", book.x, book.y + 2, "传吏捧着封泥未干的奏章，从驿舍檐下匆匆而过。")
	for dx in [-2, 3]:
		var grove := m.point("t4_wood") + Vector2i(dx, 1)
		m.tree(grove.x, grove.y, 9, 4.45)


static func _alley(m: District) -> void:
	m.wall(Rect2i(9, 21, 13, 1))
	m.wall(Rect2i(10, 22, 1, 14))
	m.wall(Rect2i(21, 22, 1, 9))
	m.wall(Rect2i(13, 36, 14, 1))
	m.wall(Rect2i(25, 26, 1, 7))
	m.building("borough", 1, 16, 25, 7)
	m.prop("market", 11, 17, 29, 1.6, 1.4, 1)
	m.tree(12, 31, 10, 3.5)
	m.lamp(26, 35)
	m.mark("西市背巷", 21, 33, "尽头的墙上，昨天还在的那盏灯被人取下来了。")


static func _clinic(m: District) -> void:
	m.hall(Rect2i(65, 41, 19, 10), 73, "infirmary")
	for x in [66, 70, 76, 80]:
		m.landmark("herb_cabinet", Rect2i(x, 42, 2, 1))
	m.landmark("sleeping_mat", Rect2i(66, 44, 2, 1))
	m.landmark("herbs", Rect2i(80, 47, 2, 1))
	m.landmark("night_stand", Rect2i(67, 48, 1, 1))
	m.landmark("study_desk", Rect2i(70, 46, 3, 1))
	if m.season == "T4":
		m.wall(Rect2i(74, 42, 1, 1))
		m.gate(Rect2i(74, 43, 1, 2), "FLAG_T4_CLINIC_DOOR")
		m.wall(Rect2i(74, 45, 1, 5))
	m.landmark("study_desk", Rect2i(77, 47, 3, 1))
	m.lamp(71, 51)
	m.lamp(75, 51)
	m.mark("太医署", 73, 51, "石阶上散着几片尚带药香的枯叶。")
	for x in [70, 79]:
		m.building("borough", 0, x, 59, 7)
		m.tree(x - 3, 61, 9, 3.4)


static func _archive(m: District) -> void:
	var steps := m.point("t4_egress")
	m.mark("朱雀门石阶", steps.x, steps.y, "石阶边的青苔透出水气，挑担人紧贴着宫墙走过。")
	var hall: Rect2i = m.grounds.headquarters
	var face: Rect2i = m.grounds.disguised_gate
	m.wall(Rect2i(face.position.x, hall.position.y, face.size.x, face.position.y - hall.position.y))
	m.wall(Rect2i(face.position.x, hall.end.y, hall.end.x - face.position.x + 1, 1))
	m.wall(Rect2i(hall.end.x, hall.position.y, 1, hall.size.y))
	m.gate(Rect2i(face.end.x, face.position.y, 1, face.size.y), "FLAG_T4_HQ_OPEN")
	m.wall(Rect2i(62, 28, 3, 1))
	var side: Rect2i = m.grounds.secret_library
	m.wall(Rect2i(side.position - Vector2i.ONE, Vector2i(side.size.x + 1, 1)))
	m.wall(Rect2i(side.position + Vector2i.LEFT, Vector2i.ONE))
	m.gate(Rect2i(side.position + Vector2i(-1, 1), Vector2i(1, side.size.y - 1)), "FLAG_T4_HQ_LAMP")
	m.landmark("scroll_shelf", Rect2i(80, 28, 5, 1))
	m.landmark("rig_t4_gear", Rect2i(82, 18, 3, 3), true, 1)
	var reservoir := Rect2i(64, 15, 4, 4)
	m.paint(reservoir, S.WATER, true)
	m.landmark("rig_t4_pool", reservoir, false)
	m.landmark("altar", Rect2i(62, 11, 3, 1))
	m.landmark("mechanism", Rect2i(71, 28, 2, 2))
	m.prop("landmarks", 1, 74, 15, 11, 5)
	var inner: Rect2i = m.grounds.inner_hall
	var lane := Rect2i(inner.position.x, inner.end.y, inner.size.x, 1)
	m.partition(lane, Rect2i(m.point("t4_bronze_gate") + Vector2i(-1, -3), Vector2i(3, 1)), "FLAG_T4_HALL_UNLOCKED")
	for x in [inner.position.x - 1, inner.end.x]:
		m.wall(Rect2i(x, inner.position.y, 1, inner.size.y + 1))
	m.landmark("altar", Rect2i(72, 8, 5, 1))
	m.lamp(70, 12, true)
	m.lamp(78, 12, true)
	m.mark("内堂", 74, 18, "门内没有窗，四方都传来机关的低鸣。")


static func _estate(m: District) -> void:
	var wall: Rect2i = m.grounds.mansion
	for x in [wall.position.x - 1, wall.end.x]:
		m.wall(Rect2i(x, wall.position.y, 1, wall.size.y + 1))
	var ledge := Rect2i(m.point("t5_climb") - Vector2i.ONE, Vector2i(3, 1))
	m.partition(Rect2i(wall.position.x, wall.end.y, wall.size.x, 1), ledge, "FLAG_T5_EAVES_OPEN")
	var window := m.point("t5_window")
	m.building("landmarks", 0, window.x, window.y - 1, 11, "相府书房")
	m.landmark("silhouette", Rect2i(window + Vector2i(-1, -1), Vector2i(3, 1)), false, 0, "t5_window")
	m.gallery(68, 14, 13)
	m.mark("相府书房", window.x, window.y + 2, "窗纸上映着一道烛光，檐下的铜铃却用布裹住了。")
	m.building("camp_kit", 8, 80, 27, 7)
	m.landmark("service", Rect2i(81, 29, 3, 1), true, District.Service.MEAL, "t5_kitchen")
	m.reeds(Rect2i(66, 25, 4, 2))
	m.reeds(Rect2i(72, 22, 4, 2))
	m.reeds(Rect2i(77, 18, 3, 2))
	m.reeds(Rect2i(68, 15, 3, 2))
	m.lamp(63, 23)
	m.lamp(83, 20)
	m.mark("相府外墙", 65, 34, "墙头层瓦缺了一角，暗夜里泛着水光。")
