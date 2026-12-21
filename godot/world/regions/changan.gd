@tool
extends RefCounted
## 长安。朱雀坊客栈、茶楼、廷尉狱以主街连接，宫门与朱雀门分守南北。
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(12, 8, 74, 57), S.STONE)
	m.paint(Rect2i(45, 6, 7, 63), S.PATH)
	m.paint(Rect2i(11, 36, 56, 6), S.PATH)
	m.paint(Rect2i(14, 53, 66, 6), S.PATH)
	m.wall(Rect2i(8, 8, 2, 28))
	m.wall(Rect2i(8, 42, 2, 24))
	m.wall(Rect2i(88, 8, 2, 58))
	m.wall(Rect2i(10, 8, 78, 2))
	m.prop("landmarks", 1, 47, 12, 11, 6)
	m.building("landmarks", 0, 49, 28, 13, "司徒府")
	m.rail(39, 31, 4)
	m.rail(52, 31, 4)
	m.lamp(46, 32)
	m.lamp(52, 32)
	m.mark("北掖门", 47, 16, "门内几声铜鼓，引得街巷里的狗纷纷叫起来。")
	m.mark("司徒府", 49, 33, "门前有新换的马匹，车篷下传来压低的说话声。")
	_quarter(m)
	_prison(m)
	_gate(m)


static func _quarter(m: District) -> void:
	m.hall(Rect2i(30, 35, 14, 12), 38, "inn")
	m.landmark("feast", Rect2i(35, 38, 6, 1), true, 0, "t7_farewell_wine")
	m.landmark("counter", Rect2i(32, 42, 3, 1))
	m.landmark("counter", Rect2i(40, 44, 2, 1))
	m.landmark("brazier", Rect2i(35, 44, 1, 1))
	m.lights.append(Grid.at(35, 44))
	m.landmark("scroll_shelf", Rect2i(32, 36, 4, 1))
	var wine := m.point("t7_farewell_wine")
	m.mark("朱雀坊客栈", wine.x, wine.y + 1, "一坛新酿已经开了泥封，梨木案上摆着青釉碗。")
	m.lamp(33, 40)
	m.lamp(41, 39)
	m.landmark("stall", Rect2i(33, 49, 5, 2), true, District.Trade.PRODUCE)
	m.mark("朱雀坊", 38, 44, "小二添了一副杯筷，又将桌上的灯芯拨亮。")
	m.hall(Rect2i(58, 40, 14, 10), 65, "tea")
	m.landmark("tea_service", Rect2i(64, 42, 4, 1))
	m.landmark("tea_service", Rect2i(60, 46, 3, 1))
	m.landmark("tea_service", Rect2i(67, 47, 3, 1))
	m.mark("茶肆", 65, 45, "茶雾散开，靠窗的客人将杯盖轻轻搁下。")
	m.landmark("cart", Rect2i(14, 37, 2, 3))
	m.mark("西门", 17, 39, "城外的路伸向郿县，几队车马匆匆出城。")
	for x in [16, 25, 34]:
		m.building("borough", 4, x, 22, 7)
		m.building("borough", 1, x, 31, 7)
		m.tree(x - 1, 24, 9, 3.9)
		m.lamp(x + 2, 32)
	for x in [16, 24]:
		m.landmark("stall", Rect2i(x, 46, 4, 2), true, District.Trade.PULSE if x == 16 else District.Trade.WINE)
		m.tree(x, 52, 10, 4.5)


static func _prison(m: District) -> void:
	var yard: Rect2i = m.grounds.prison
	m.wall(Rect2i(yard.position - Vector2i(2, 1), Vector2i(2, yard.size.y + 2)))
	m.wall(Rect2i(yard.position + Vector2i.UP, Vector2i(yard.size.x, 1)))
	m.wall(Rect2i(yard.end.x, yard.position.y - 1, 1, yard.size.y + 2))
	m.wall(Rect2i(yard.position.x + 5, yard.end.y, yard.size.x - 5, 1))
	m.prop("landmarks", 1, 64, 33, 7, 4)
	m.landmark("service", Rect2i(62, 36, 3, 1), true, District.Service.MEAL, "t7_jail_wine")
	# 每开一重锁，向北走两间牢房。锁舌本身留在门前一格，始终能从外侧够到。
	m.wall(Rect2i(68, 13, 1, 15))
	m.gate(Rect2i(68, 28, 1, 5), "FLAG_T7_AID_CAI")
	var locks := ["FLAG_T7_JAIL_OUTER", "FLAG_T7_JAIL_MIDDLE", "FLAG_T7_JAIL_INNER"]
	for i in locks.size():
		var entry: Rect2i = m.grounds.jail_gates[i]
		var corridor := Rect2i(yard.position.x + 7, entry.position.y, yard.size.x - 7, 1)
		m.partition(corridor, entry, locks[i])
	m.landmark("cage", Rect2i(80, 15, 5, 1))
	m.landmark("rope_basket", Rect2i(70, 31, 1, 1), true, 0, "t7_disguise")
	m.landmark("sleeping_mat", Rect2i(75, 31, 3, 1), true, 0, "t7_substitute")
	m.landmark("screen", Rect2i(73, 31, 2, 1))
	m.reeds(Rect2i(72, 27, 2, 1))
	m.reeds(Rect2i(80, 30, 2, 1))
	m.mark("外牢", 74, 30, "风吹过狭窄的高窗，旧灯罩上满是黑灰。")
	m.landmark("cage", Rect2i(70, 18, 3, 1))
	m.landmark("cage", Rect2i(81, 23, 3, 1))
	for at in [Vector2i(66, 31), Vector2i(72, 28), Vector2i(77, 21), Vector2i(84, 18)]:
		m.lamp(at.x - 1, at.y, true)
	m.mark("廷尉狱", 65, 35, "三重铁门收押重囚，换岗的狱卒一路数着钥匙。")


static func _gate(m: District) -> void:
	m.wall(Rect2i(10, 66, 35, 2))
	m.wall(Rect2i(52, 66, 36, 2))
	m.prop("landmarks", 1, 48, 67, 15, 7).paired_lamps = false
	m.building("landmarks", 6, 41, 67, 5)
	m.building("landmarks", 6, 55, 67, 5)
	var first := m.point("t7_stakes")
	m.landmark("rig_t7_stakes", Rect2i(first + Vector2i(-3, 1), Vector2i(6, 1)))
	if m.sites.has("t7_stakes_second"):
		m.landmark("rig_t7_stakes_second", Rect2i(m.point("t7_stakes_second") + Vector2i(-3, 1), Vector2i(6, 1)))
	m.landmark("rig_t7_form", Rect2i(57, 54, 4, 2))
	for x in [43, 53]:
		m.landmark("beacon_pier", Rect2i(x, 60, 1, 1))
	m.prop("props", 14, 42, 63, 1.8, 3.8, 1)
	m.prop("props", 14, 54, 63, 1.8, 3.8, 1)
	m.scene_props["t7_epilogue"] = true
	m.mark("朱雀门", 48, 61, "城上点着一盏孤灯。风来时，灯火贴着罩壁微微发颤。")
