@tool
extends RefCounted
## 广宗。营门、主帐和前哨以同一条横道连接。营外东南林下安置避乱百姓。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const S = District.Surface
const RIDGE_LANES := [Rect2i(77, 12, 16, 2), Rect2i(77, 19, 16, 2), Rect2i(77, 26, 16, 2)]


static func plan(m: District) -> void:
	# 地表和营栅各有自己的阻挡位。先标出雾脊通路，再让树根与装饰避开。
	m.paint(Rect2i(36, 25, 23, 10), S.EARTH)
	m.paint(Rect2i(49, 9, 24, 13), S.PATH)
	m.paint(Rect2i(13, 65, 7, 1), S.WATER, true)
	m.paint(Rect2i(19, 63, 3, 2), S.WATER, true)
	for lane in RIDGE_LANES:
		m.paint(lane, S.EARTH)
	_stockade(m)
	_headquarters(m)
	_supply(m)
	_north(m)
	_south(m)
	_meals(m)
	_fog_ridge(m)
	m.landmark("kiln_draft", Rect2i(m.point("t1_smoke"), Vector2i.ONE), false, 0, "t1_smoke")
	_approach(m)


static func _stockade(m: District) -> void:
	for x in [8, 75]:
		for y in range(6, 47):
			if y not in range(34, 40):
				m.prop("rail", 1, x, y, 1.4, 1.7, 1)
		for y in [9, 22, 33, 45]:
			m.building("camp_kit", 4, x, y, 3)
	for x in [9, 27, 49, 65]:
		m.rail(x, 6, 8 if x != 65 else 5)
	var gate := m.prop("camp_kit", 5, 46, 46, 10, 5.5)
	m.rail(9, 46, 8)
	_fence_to(m, 27, gate.supports[0].position.x, 46)
	_fence_to(m, gate.supports[1].end.x, 75, 46)
	m.mark("南辕门", 46, 47, "中军以南是马场和流民营。守门的士卒一边点数，一边把热粥往外递。")


## 木栅一段两格。遇到奇数长度只补末端的一格，不把栅木插进门柱。
static func _fence_to(m: District, start: int, end: int, y: int) -> void:
	m.rail(start, y, (end - start) >> 1)
	if (end - start) % 2 != 0:
		m.prop("rail", 2, end - 1, y, 1, 1.35, 1)


static func _headquarters(m: District) -> void:
	m.building("camp_kit", 0, 46, 29, 9, "北军帅帐")
	m.building("camp_kit", 1, 37, 29, 5)
	m.building("camp_kit", 1, 55, 29, 5)
	m.lamp(40, 31, true)
	m.lamp(53, 31, true)
	m.prop("findings", 14, 46, 30, 2.1, 1.9, 1)
	m.prop("props", 14, 43, 30, 2.2, 3.7, 1)
	m.prop("props", 14, 50, 30, 2.2, 3.7, 1)
	var gate := m.prop("camp_kit", 5, 47, 34, 7, 4.3)
	_fence_to(m, 36, gate.supports[0].position.x, 34)
	_fence_to(m, gate.supports[1].end.x, 59, 34)
	m.lamp(43, 35, true)
	m.lamp(51, 35, true)
	m.lamp(47, 41, true)
	m.mark("中军帅帐", 46, 32, "案上摊着一张旧舆图。卢植在广宗东面轻轻圈了一笔。")


static func _supply(m: District) -> void:
	m.building("camp_kit", 7, 15, 29, 7)
	var granary := m.building("camp_kit", 2, 25, 29, 9, "西营粮仓")
	m.landmark("granary_signal", granary.footprint, false)
	for x in [13, 17, 21, 29]:
		m.prop("props", 4, x, 31, 2, 1.7, 1)
		m.prop("market", 11, x + 1, 33, 2.2, 2, 1)
	m.prop("market", 4, 23, 32, 2.7, 2.3, 1)
	m.prop("camp_kit", 1, 32, 32, 4.4, 3, 3, 1)
	m.mark("西营粮仓", 26, 32, "粮袋上各有郡县的押记，攒了几个月的口粮，可经不起一场大火。")
	m.building("camp_kit", 6, 63, 29, 7, "军需所")
	m.building("camp_kit", 8, 70, 29, 5, "伙房")
	m.prop("props", 5, 63, 32, 2.1, 1.6, 1)
	m.prop("market", 7, 68, 33, 2.8, 2.4, 1)
	m.mark("军需所", 61, 32, "北军仓吏把要发往各部的靴履、布帛和药草一一点收。")


static func _north(m: District) -> void:
	for x in [49, 55, 61, 67, 72]:
		m.prop("props", 14, x, 10, 2.2, 3.7, 1)
	for x in [50, 72]:
		for y in [14, 18, 21]:
			m.landmark("target", Rect2i(x, y, 1, 1))
	for x in [13, 20, 27, 35, 43]:
		for y in [11, 17, 22]:
			m.building("camp_kit", 1, x, y, 5)
			m.prop("props", 5, x + 2, y + 1, 1.4, 1.25, 1)
	for x in [16, 24, 32, 48, 70]:
		m.lamp(x, 19, true)
	m.mark("东校场", 61, 15, "号鼓未响，新来的乡勇在老兵带领下列队。")
	m.prop("yards", 11, 66.5, 20, 2.2, 2.3, 2)
	m.prop("yards", 8, 60, 13, 1.55, 1.68, 1)
	m.mark("行伍营房", 21, 19, "晚风掀动帐门，士卒们在灯下替不识字的同乡读家书。")


static func _south(m: District) -> void:
	for x in [14, 23, 32]:
		m.building("camp_kit", 3, x, 53, 7)
		m.rail(x - 3, 58, 3)
		m.prop("market", 11, x - 2, 61, 2.4, 2.1, 1)
	m.mark("马场", 23, 56, "马夫在槽头添豆。驿骑往返不绝，泥地里全是新鲜的蹄印。")
	for x in [42, 51, 59, 69, 78]:
		m.building("camp_kit", 1, x, 53, 5)
		# 东南帐角让开旧兵囊，药炉北面的木箱让开游医。
		m.building("camp_kit", 8 if x == 59 else 1, 79 if x == 78 else x, 63, 5)
		m.prop("props", 4, 48 if x == 51 else x - 2, 55, 1.6, 1.4, 1)
		m.lamp(x, 58, true)
	for x in [38, 56, 64, 72, 80, 85]:
		for y in [51, 59, 66]:
			if x == 80 and y == 59:
				continue
			m.tree(x, y, 11, 4.2)
	var trunk := m.point("t1_hidden_bag") + Vector2i.UP
	m.tree(trunk.x, trunk.y, 11, 4.2)
	m.mark("营外林地", 66, 56, "松针铺满了林间小径，木叶声里偶尔夹着几声夜鸟的啼鸣。")


static func _approach(m: District) -> void:
	m.building("camp_kit", 4, 82, 32, 3, "东哨")
	m.prop("market", 7, 86, 33, 3.4, 3, 3)
	m.prop("market", 4, 18, 41, 3.1, 2.4, 3)
	for x in [13, 25, 33, 55, 61, 69]:
		m.building("camp_kit", 1, x, 44, 5)
		m.prop("props", 5, x - 2, 45, 1.6, 1.4, 1)
	for x in [10, 19, 28, 35, 58, 68, 74, 80, 87]:
		m.prop("props", 14, x, 39, 2.3, 3.5, 1)
		m.lamp(73 if x == 74 else x + 1, 40, true)
	var sites := m.sites.values()
	for x in range(80, 93, 3):
		for y in range(6, 66, 4):
			if y >= 29 and y <= 40:
				continue
			if y <= 28 and (y == 18 or (x >= 89 and y in [10, 22]) or (x <= 83 and y in [22, 26])):
				continue
			var tile := Vector2i(roundi(x + m.rng.randf_range(-0.6, 0.6)), y)
			if _in_lane(tile) or tile in sites or m.blocked[Grid.index(tile)]:
				continue
			m.tree(tile.x, tile.y, 11, m.rng.randf_range(3.5, 5.0))
	m.mark("东侧前哨", 82, 36, "前哨外尽是荒野。夜风里，连远处营火照出的影子都在摇颤。")


static func _in_lane(tile: Vector2i) -> bool:
	for lane in RIDGE_LANES:
		if lane.has_point(tile):
			return true
	return false


static func _meals(m: District) -> void:
	var fire := {"t1_pot": District.Service.POT, "t1_stove": District.Service.MEDICINE,
		"t1_campfire": District.Service.POT, "t1_water_vat": District.Service.VAT}
	for site: String in fire:
		var at := m.point(site) + Vector2i.UP
		if Grid.BOUNDS.has_point(at):
			m.landmark("service", Rect2i(at, Vector2i.ONE), true, fire[site], site)


static func _fog_ridge(m: District) -> void:
	m.building("borough", 8, 10, 63, 5, "荒坡废窑")
	m.prop("market", 13, 8, 65, 2.5, 2.2, 1)
	m.prop("market", 14, 13, 63, 2.3, 2.3, 1)
	m.mark("西南荒坡", 14, 61, "一条浅沟绕过旧砖窑，芦苇在风里簌簌响。")
	# 只占交互点北侧的石座。巡哨仍从 y=12、19 经过，灯台恰在哨道南肩。
	if m.season == "T1":
		for site: String in ["t1_lamp", "t1_incense", "t1_banner"]:
			var pedestal := m.point(site) + Vector2i.UP
			if Grid.BOUNDS.has_point(pedestal):
				m.landmark("rig_" + site, Rect2i(pedestal, Vector2i.ONE))
	for at in [Vector2i(79, 17), Vector2i(82, 14), Vector2i(87, 18), Vector2i(90, 25),
			Vector2i(84, 23), Vector2i(88, 11)]:
		m.prop("market", 13, at.x, at.y, 2.4, 2.25, 1)
	m.mark("夜雾林脊", 78, 27, "这里紧邻东营。夜间，山下的火光透过松林映到石壁上。")
