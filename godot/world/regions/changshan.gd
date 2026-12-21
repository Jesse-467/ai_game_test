@tool
extends RefCounted
## 真定村。河道分隔两岸，北、中、南三座桥是真正可通行的地形。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const S = District.Surface
const CROSSINGS := [12, 36, 60]


static func plan(m: District) -> void:
	_river(m)
	_farmland(m)
	_west_bank(m)
	_east_bank(m)
	_peach_grove(m)
	_shrine(m)
	_edge(m)


static func _river(m: District) -> void:
	for y in Grid.SIZE.y:
		var shift := roundi(sin(y * 0.22) * 1.7)
		if absi(y - 36) < 7 or absi(y - 12) < 5 or absi(y - 60) < 4:
			shift = 0
		var width := 3 + int(y > 40 and y < 54) * 2
		var left := 46 + shift
		m.paint(Rect2i(left, y, width, 1), S.WATER, true)
		if y % 3 == 0 and y not in CROSSINGS:
			m.prop("market", 13, left - 1, y, 1.6, 1.45, 1)
		if y % 5 == 0 and y not in [10, 15, 35, 60]:
			m.tree(left + width + 1, y, 10, 3.5)
	# 三格溪面加两端各一格旱岸。两头的桥肩随岸边地形通行。
	for y in CROSSINGS:
		m.bridge(Rect2i(45, y - 1, 5, 3))
		m.lamp(44, y - 2)
		m.lamp(50, y + 2)
	# 轮辐沿南北转动，占轮轴前后各一格。取楔的一侧仍在东岸原剧情脚点。
	var site := m.point("chest_waterwheel")
	var axle := site + Vector2i.LEFT
	var wheel := m.prop("market", 9, axle.x, axle.y, 3.4, 3.5)
	wheel.footprint = Rect2i(axle + Vector2i.UP, Vector2i(1, 3))
	m.obstacle(wheel.footprint)
	m.scene_props["chest_waterwheel"] = true
	m.mark("石渠水车", site.x, site.y, "渠水穿过木槽流进农田。村中一半的麦地，都靠这架水车灌溉。")
	m.mark("清溪木桥", 47, 36, "桃花落进溪水里。上游通往北坡，下游绕过村南的渡口。")
	m.mark("南渡", 46, 60, "从这儿向南就是官道，溪边还留着船夫拴缆的麻绳。")
	m.prop("market", 10, 48, 64, 3, 2.1)


static func _west_bank(m: District) -> void:
	# 翻车倒在原翻查点南侧的路肩。官道 y35–37、原脚点和田栅前的 y39 留空。
	if m.season == "T1" and Grid.BOUNDS.has_point(m.point("t1_cart")):
		var wagon := m.point("t1_cart")
		m.landmark("rig_t1_cart", Rect2i(wagon + Vector2i(-1, 1), Vector2i(3, 1)))
		m.mark("常山官道", wagon.x - 2, wagon.y + 2, "路肩上压着深深的车辙，木轴歪在一旁。")
	m.building("landmarks", 5, 21, 20, 9, "乡祠")
	m.building("borough", 5, 32, 20, 7, "青囊庐")
	m.prop("market", 2, 35, 22, 2.1, 2.0, 1)
	m.prop("market", 15, 24, 22, 2.2, 1.65)
	m.prop("market", 8, 15, 22, 2.3, 2.2, 1)
	m.landmark("service", Rect2i(m.point("t1_millet") + Vector2i.UP, Vector2i.ONE), true,
		District.Service.SOUP, "t1_millet")
	m.mark("村西祠前", 25, 23, "祠前搭了临时药棚。村人取了井水，正挨家挨户地送药。")
	m.mark("青囊庐", 31, 22, "竹匾上晒着药草，屋檐下拴了一把挡雨的蓑衣。")
	for x in [13, 21, 33, 40]:
		m.building("borough", 1 if x % 2 else 0, x, 10, 5)
		m.rail(x - 2, 14, 2)
	for x in [14, 23, 36]:
		m.building("borough", 0 if x == 23 else 1, x, 32, 7)
		m.prop("props", 6, x - 2, 33, 1.3, 1.3, 1)
		m.prop("props", 4, x + 3, 33, 1.5, 1.5, 1)
	for x in [10, 18, 27, 31, 41]:
		m.tree(x, 32, 9, 4.1)
	m.rail(39, 34, 2)
	m.prop("market", 4, 30, 39, 2.5, 2.2, 1)
	m.prop("market", 0, 34, 39, 2.9, 2.6, 3)
	m.building("borough", 7, 40, 46, 7)
	m.mark("村西驿道", 36, 36, "去广宗的行人都往村东走，有人忙着换马，有人回来接家小。")


static func _east_bank(m: District) -> void:
	m.building("landmarks", 5, 66, 18, 11, "赵氏祖祠")
	m.building("landmarks", 4, 56, 18, 5)
	m.building("borough", 6, 78, 19, 7)
	m.mark("赵氏祖祠", 66, 20, "祠门前的石阶已被行人磨亮。乡勇们商议着轮流守桥。")
	for x in [58, 72, 81]:
		m.building("borough", 0 if x == 58 else 1, x, 31, 7)
		m.tree(x + 4, 32, 9, 3.8)
		m.prop("market", 11, x + 1, 33, 2, 1.7, 1)
		m.prop("market", 15, x - 2, 32, 1.4, 1.4)
	m.building("borough", 6, 62, 9, 7, "义仓")
	m.prop("market", 4, 57, 10, 2.9, 2.3, 1)
	m.prop("market", 8, 65, 33, 2.1, 2.1, 1)
	m.prop("market", 1, 59, 39, 2.7, 2.4, 1)
	m.prop("market", 3, 55, 39, 2.7, 2.4, 1)
	for x in [55, 60, 72, 76, 81]:
		m.tree(x, 22, 9 if x != 72 else 10, 4.2)
		m.prop("market", 15, x + 1, 22, 1.4, 1.4)


static func _farmland(m: District) -> void:
	m.paint(Rect2i(23, 26, 4, 2), S.FIELD)
	for x in [11, 20, 31]:
		for y in [41, 51]:
			m.paint(Rect2i(x, y, 6, 5), S.FIELD)
			m.rail(x, y - 1, 3)
			m.rail(x, y + 5, 2)
			m.prop("market", 15, x + 5, y + 5, 1.4, 1.4)
	for x in [16, 25, 34]:
		m.building("borough", 1 if x != 25 else 6, x, 64, 5)
		m.tree(x + 3, 65, 11)
	m.prop("market", 8, 19, 47, 2, 2, 1)
	m.prop("market", 11, 23, 49, 1.9, 1.8, 1)
	m.mark("西畴", 15, 49, "垄间新苗才出土。乡老把余下的一袋种粮藏在了窖里。")


static func _peach_grove(m: District) -> void:
	var sites := m.sites.values()
	for i in 5:
		for j in 4:
			var x := roundi(53.0 + i * 7.4 + m.rng.randf_range(-0.8, 0.8))
			var y := roundi(41.0 + j * 5.25 + m.rng.randf_range(-0.4, 0.4))
			if x > 68 and y < 48:
				continue
			var tile := Vector2i(x, y)
			if m.blocked[Grid.index(tile)] or tile in sites:
				continue
			m.tree(x, y, 9 if i != 2 else 10, m.rng.randf_range(3.2, 4.5))
			if tile + Vector2i.RIGHT not in sites:
				m.prop("market", 15, x + 1.0, y + 0.2, 1.25, 1.05)
	m.building("borough", 7, 77, 42, 9, "东坡马厩")
	m.rail(72, 46, 5)
	m.mark("东坡桃林", 69, 49, "春马在树荫下吃草。路旁一坛新酿封着泥，等着守村的人回来。")
	m.building("landmarks", 4, 62, 64, 7, "望溪亭")
	m.mark("望溪亭", 62, 65, "从亭中西望，清溪三桥都能收进眼里。")


static func _edge(m: District) -> void:
	for x in range(5, 93, 4):
		if absi(47 - x) < 5:
			continue
		for y in [5, 68]:
			m.tree(x, y, 11 if x % 3 else 9, 4.5)
	for y in range(7, 68, 4):
		if absi(y - 36) < 3:
			continue
		for x in [5, 89]:
			m.prop("market", 14, x, y, 3.4, 3, 1)
			m.tree(x + 2, y, 9 if y % 3 else 11, 4.5)


static func _shrine(m: District) -> void:
	m.building("landmarks", 5, 77, 60, 7, "荒庙")
	m.prop("yards", 15, 80, 62, 2.35, 2, 1)
	m.prop("market", 13, 74, 62, 2.1, 1.9, 1)
	m.prop("props", 4, 75, 61, 1.5, 1.2, 1)
	m.prop("market", 14, 82, 60, 3.5, 3.9, 1)
	m.tree(73, 58, 11, 4.6)
	m.mark("东南荒庙", 77, 62, "门前石阶断了半边，廊下却有一堆新换的草料。")
	m.rail(30, 34, 2)
	m.rail(30, 38, 2)
	m.tree(18, 14, 11, 4.7)
