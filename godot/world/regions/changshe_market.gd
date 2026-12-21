@tool
extends RefCounted
## 长社里巷，南来者先过酒旗与市口，再进北侧临时药棚。药行只留北门。
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(44, 8, 7, 59), S.STONE)
	m.paint(Rect2i(8, 33, 82, 6), S.PATH)
	m.paint(Rect2i(26, 39, 39, 17), S.STONE)
	m.paint(Rect2i(29, 17, 44, 8), S.EARTH)
	m.paint(Rect2i(68, 32, 6, 22), S.PATH)
	m.paint(Rect2i(15, 31, 5, 12), S.EARTH)
	_gate_market(m)
	_homes(m)
	_infirmary(m)
	_apothecary(m)


static func _gate_market(m: District) -> void:
	m.wall(Rect2i(6, 59, 39, 1))
	m.wall(Rect2i(50, 59, 13, 1))
	m.prop("landmarks", 1, 47, 59, 9, 5).pennant = "rice_banner"
	var market := {29: District.Trade.MEDICINE, 35: District.Trade.WINE, 56: District.Trade.PRODUCE, 62: District.Trade.CLOTH}
	for x: int in market:
		m.landmark("stall", Rect2i(x, 46, 3, 2), true, market[x])
		m.lamp(x + 2, 49)
		m.prop("props", 5, x, 49, 1.35, 1.16, 1)
	m.building("borough", 2, 40, 46, 5, "杜家酒肆")
	m.landmark("tea_service", Rect2i(40, 50, 2, 1))
	m.rail(31, 54, 5)
	m.rail(54, 54, 4)
	m.lamp(44, 56)
	m.lamp(50, 56)
	m.tree(55, 42, 9, 4.2)
	m.mark("长社南市", 41, 48, "酒香混着药味，摊前聚着一群等药的乡亲。")
	# 街心井台与北面的取样荒井是两口不同的井。直道和侠客会面的脚点留空。
	var square := m.point("t2_xu_fu")
	m.landmark("well", Rect2i(square + Vector2i(-5, -3), Vector2i(2, 2)))
	m.mark("街心", square.x, square.y, "井台边的人群忽聚忽散，石板上掉着一只草鞋。")


static func _homes(m: District) -> void:
	m.paint(Rect2i(8, 19, 15, 7), S.FIELD)
	_farm(m)
	m.rail(9, 32, 3)
	m.rail(20, 32, 2)
	m.tree(11, 31, 9, 3.8)
	m.tree(23, 29, 10, 4.3)
	m.mark("西郊", 17, 33, "泥墙修补过好几回，墙根还晾着一双小鞋。")
	for x in [29, 38, 56, 65]:
		m.building("borough", 1 + x % 4, x, 30, 7)
		m.lamp(x - 3, 32)
	m.gallery(72, 33, 6)
	m.landmark("study_desk", Rect2i(76, 32, 2, 1))
	m.mark("东亭", 74, 35, "长亭外的古道向东，一直通到陈留。")
	for y in [22, 26, 30, 40, 45]:
		m.tree(80, y, 9, 4.2)
		m.tree(84, y + 1, 11, 5.0)


static func _farm(m: District) -> void:
	var door := m.point("t2_farmhouse")
	var shed: Rect2i = m.grounds.farm
	m.hall(shed, door.x, "farm")
	m.gate(Rect2i(door + Vector2i(-1, -1), Vector2i(3, 1)), "FLAG_T2_FARM_OPEN")
	m.gates.back().site = "t2_farmhouse"
	m.gates.back().style = "wicket"
	m.scene_props["t2_farmhouse"] = true
	m.landmark("sleeping_mat", Rect2i(shed.position + Vector2i.ONE, Vector2i(3, 1)))
	m.landmark("brazier", Rect2i(shed.position + Vector2i(5, 1), Vector2i.ONE))
	m.lights.append(Grid.middle(shed.position + Vector2i(5, 1)))
	m.landmark("barrow", Rect2i(door + Vector2i(2, -5), Vector2i(1, 2)), true, 0, "t2_farm_barrow")
	m.landmark("rope_basket", Rect2i(shed.position + Vector2i(1, 4), Vector2i.ONE))
	m.mark("城西农舍", door.x, door.y - 3, "两行狭窄的车辙从土屋伸到垄上。")


static func _infirmary(m: District) -> void:
	m.landmark("rig_t2_black_well", Rect2i(m.point("t2_black_well") + Vector2i(-1, -2), Vector2i(2, 2)))
	m.building("camp_kit", 3, 42, 16, 7)
	m.building("camp_kit", 3, 49, 16, 5)
	m.gallery(40, 18, 6)
	var pot := m.point("t2_cauldron") + Vector2i.UP
	m.landmark("service", Rect2i(pot, Vector2i.ONE), true, District.Service.MEDICINE, "t2_cauldron")
	m.hall(Rect2i(54, 11, 14, 12), 61, "infirmary")
	m.landmark("herb_cabinet", Rect2i(55, 12, 4, 1))
	m.landmark("study_desk", Rect2i(64, 17, 2, 1))
	var bedside := m.point("t2_towel")
	m.landmark("sleeping_mat", Rect2i(bedside + Vector2i(-1, -2), Vector2i(3, 2)), true, 1, "t2_towel")
	m.landmark("night_stand", Rect2i(60, 14, 1, 1))
	m.landmark("screen", Rect2i(55, 17, 3, 1))
	m.landmark("herbs", Rect2i(64, 12, 3, 1))
	m.landmark("brazier", Rect2i(63, 19, 1, 1))
	m.lights.append(Grid.at(63, 19))
	m.lamp(56, 14)
	m.lamp(64, 21)
	m.mark("东药棚", 61, 19, "新草席铺在旧木榻上，一旁的药炉还生着炭火。")
	m.lamp(51, 20, true)
	m.lamp(52, 16)
	m.mark("北井", 35, 24, "井边的提桶静静搁在青石上。")
	m.mark("义诊棚", 46, 20, "捣药的木杵一声接一声，灶上药锅不曾离火。")
	for y in [10, 15, 21]:
		m.tree(27, y, 11, 4.2)
		m.tree(72, y, 10, 3.7)


static func _apothecary(m: District) -> void:
	m.paint(m.grounds.apothecary, S.BOARD)
	var entry := Rect2i(m.point("t2_herb_lock") + Vector2i(-1, 1), Vector2i(3, 1))
	m.enclosure(m.grounds.apothecary.grow_individual(0, -1, 0, 0), entry, "FLAG_T2_HERB_LOCK")
	m.lamp(69, 51)
	m.lamp(73, 51)
	m.gallery(65, 53, 5)
	# 羹案靠北墙，东侧保留战败后的退避位置，南沿仍可穿过连廊。
	var tray := m.point("t2_herb_soup") + Vector2i.UP
	m.landmark("service", Rect2i(tray, Vector2i.ONE), true, District.Service.SOUP, "t2_herb_soup")
	m.landmark("scroll_shelf", Rect2i(77, 53, 5, 1))
	m.landmark("study_desk", Rect2i(78, 59, 3, 1))
	var cargo := m.point("t2_warehouse")
	var axle := Rect2i(cargo + Vector2i.UP, Vector2i.ONE)
	m.obstruction("herb_wagon", axle, axle, "FLAG_T2_MEDICINE_LOADED", 0, "t2_warehouse")
	m.share_prop("t2_medicine_cart", "t2_warehouse")
	m.mark("万盛南库", cargo.x - 2, cargo.y + 1, "药袋码齐了，靠近仍能闻见苦味。")
	for y in [57, 59, 63]:
		m.prop("props", 4, 66, y, 1.55, 1.60, 1)
		m.prop("market", 11, 69, y, 1.5, 1.3, 1)
	m.lamp(74, 61)
	m.mark("万盛药行", 71, 50, "铜锁擦得发亮，院里一盏灯也没熄。")
