@tool
extends RefCounted
## Small-scale environmental storytelling. Clusters use the same seed whenever
## a region is revisited. They never change progression or the combat RNG.
const MapData = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Camp = preload("res://world/regions/guangzong.gd")
const S = MapData.Surface


static func dress(land: MapData, sites: Array) -> void:
	match land.id:
		"zhuojun_inn":
			_zhuo(land)
		"changshan_village":
			_village(land)
		"guangzong_camp":
			_camp(land)
	var occupied := _exclusions(land, sites)
	if land.climate != "vault":
		_verges(land, occupied)
		_tree_line(land)


static func _zhuo(m: MapData) -> void:
	# Low walls leave a sightline from the market to the western stable.
	m.rail(30, 33, 2)
	m.prop("yards", 2, 12, 31, 2.8, 2.15, 1)
	m.prop("yards", 0, 37, 28, 1.95, 1.9, 1)
	m.prop("beside", 7 if m.winter else 11, 38, 33, 1.5, 1.35)
	m.prop("yards", 12, 17, 35, 1.1, 1.1)
	m.prop("yards", 14, 14, 34, 1.3, 1.25)
	m.prop("yards", 15, 76.5, 20, 2.4, 2, 2)
	m.prop("yards", 9, 57.5, 20, 2.4, 2, 2)
	m.prop("yards", 13, 35, 45, 2.3, 2, 1)
	m.prop("yards", 8, 8, 35, 2.2, 2.2, 1)
	m.prop("yards", 1, 57.5, 41, 2.25, 2.15, 2)
	for slot in [12, 25, 32, 58, 72, 81]:
		m.prop("iso_market", 5, slot, 50, 2.45, 2.2, 1)
	if m.winter:
		for pos in [Vector2(62,34), Vector2(64,40), Vector2(67,39), Vector2(70,33),
				Vector2(76,40), Vector2(78,34), Vector2(81,40), Vector2(84,33)]:
			m.prop("beside", 4 if int(pos.x) % 2 == 0 else 5, pos.x, pos.y, 2.6, 2.8, 1)
		var pine := m.point("t0_black_arrow") + Vector2i.UP
		m.prop("beside", 6, pine.x, pine.y, 4.5, 4.9, 1)
		m.prop("beside", 7, 25, 21, 1.9, 1.8, 1)
	m.prop("iso_interior", 0, 51, 33, 1.8, 1.45, 1)
	m.prop("iso_interior", 7, 41, 29, 2.0, 2.25, 1)
	m.prop("iso_interior", 2, 47, 30, 1.85, 1.52, 1)
	m.prop("props", 6, 53, 33, 1.1, 1.18, 1)


static func _village(m: MapData) -> void:
	m.prop("yards", 14, 18, 48, 1.35, 1.12)
	m.prop("yards", 13, 37, 33, 2.25, 2.1, 1)
	m.prop("yards", 2, 21.5, 28, 2.2, 2, 2)
	m.prop("yards", 0, 53.5, 32, 2.6, 2.3, 2)
	m.prop("iso_houses", 1, 42, 31, 4.85, 3.4, 3, 2)
	m.prop("iso_market", 2, 29, 22, 2, 1.95, 1)
	m.prop("iso_market", 4, 9, 31, 2.25, 2.2, 1)
	m.tree(42, 40, 9, 4.8)
	m.tree(52, 31, 9, 4.7)
	m.rail(51, 33, 2)
	for x in [44.8, 50.5]:
		for y in [7, 17, 23, 28, 32, 40, 47, 53, 56, 64]:
			var i := m.rng.randi_range(0, 2)
			m.prop("beside", i, x, y + m.rng.randf_range(-0.5, 0.5), 1.85, 1.65)
	m.prop("beside", 12, 22, 15, 4.7, 5.1, 1)
	for x in [22, 31, 57, 63, 78]:
		m.prop("beside", 3, x, 39, 3.6, 3.4, 1)
	for p in [Vector2(78, 53), Vector2(72, 59), Vector2(73, 63), Vector2(81, 64), Vector2(84, 59)]:
		m.prop("beside", 1, p.x, p.y, 2.5, 2.2, 1)


static func _camp(m: MapData) -> void:
	m.prop("yards", 8, 50, 33, 1.7, 1.75, 1)
	m.prop("yards", 9, 37.5, 32, 2.7, 2.55, 2)
	m.prop("yards", 10, 54.5, 32, 2.8, 2.6, 2)
	m.prop("yards", 11, 51, 29, 1.9, 1.85, 1)
	m.prop("yards", 15, 42, 30, 1.35, 1.4, 1)
	m.prop("yards", 8, 72, 12, 2.3, 2.1, 1)
	m.prop("yards", 8, 51, 12, 2.3, 2.1, 1)
	m.prop("yards", 13, 16, 31, 2.35, 2.2, 1)
	m.prop("yards", 0, 19, 29, 2.3, 2.2, 1)
	m.prop("yards", 11, 35, 54, 1.7, 1.6, 1)
	m.prop("yards", 3, 70.5, 33, 2.6, 2.5, 2)
	m.prop("iso_market", 8, 64.5, 31, 2.4, 2.4, 2)
	m.prop("iso_market", 8, 51.5, 55, 2.6, 2.45, 2)
	m.prop("iso_market", 5, 49, 51, 2.3, 2.6, 1)
	m.prop("iso_market", 8, 24.5, 40, 2.45, 2.4, 2)
	for p in [Vector2(16, 15), Vector2(23, 16), Vector2(20, 28), Vector2(14, 30),
			Vector2(30, 29), Vector2(18, 34), Vector2(38, 9), Vector2(59, 28)]:
		m.prop("yards", 15, p.x, p.y, 2, 1.8, 1)
	for x in [14.5, 30.5, 38.5, 44.5, 54.5, 70.5]:
		m.prop("market", 7, x, 40, 2.7, 2.4, 2)
	m.prop("iso_camp", 1, 83, 24, 4, 3, 3, 1)
	for p in [Vector2i(15, 61), Vector2i(7, 62), Vector2i(11, 67), Vector2i(59, 54), Vector2i(65, 53),
			Vector2i(63, 58), Vector2i(69, 59), Vector2i(81, 55), Vector2i(87, 57), Vector2i(76, 23),
			Vector2i(86, 25), Vector2i(89, 16), Vector2i(82, 8)]:
		if not m.blocked[Grid.index(p)]:
			m.prop("beside", 10, p.x, p.y, 4.0, 4.4, 1)
	for p in [Vector2i(83, 54), Vector2i(86, 59), Vector2i(66, 54), Vector2i(60, 58), Vector2i(79, 23)]:
		if not m.blocked[Grid.index(p)]:
			m.prop("beside", 8, p.x, p.y, 2.25, 2.15, 1)
	for x in [50, 55, 60]:
		m.prop("beside", 11, x, 20, 1.65, 1.5)


static func _exclusions(m: MapData, sites: Array) -> Dictionary:
	var skip := {}
	for actor in sites:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				skip[Vector2i(actor.x + dx, actor.y + dy)] = true
	for room in m.rooms:
		var nw := Grid.cell(room.position) - Vector2i.ONE
		var se := Grid.cell(room.end) + Vector2i.ONE
		for y in range(nw.y, se.y):
			for x in range(nw.x, se.x):
				skip[Vector2i(x, y)] = true
	for item in m.objects:
		skip[Grid.cell(item.anchor)] = true
		if m.id == "zhuojun_inn" and not item.destination.is_empty():
			# 沿正门向南留出门槛与回到街上的落脚处。
			_exclude(skip, Rect2i(Grid.cell(item.door), Vector2i(1, 3)))
	if m.id == "guangzong_camp":
		for lane in Camp.RIDGE_LANES:
			_exclude(skip, lane)
	for feature in m.landmarks:
		_exclude(skip, feature.area)
	return skip


static func _exclude(skip: Dictionary, area: Rect2i) -> void:
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			skip[Vector2i(x, y)] = true


static func _verges(m: MapData, skip: Dictionary) -> void:
	# Irregular, non-solid clumps soften changes in the terrain without
	# encroaching on the reserved interaction zones.
	var dice := m.rng
	var options := [0, 1, 2, 0, 11] if m.climate != "war_camp" else [9, 8, 11, 8, 1]
	if m.winter:
		options = [4, 5, 5, 7, 5]
	for j in 445:
		var cell := Vector2i(dice.randi_range(4, 91), dice.randi_range(4, 67))
		if skip.has(cell) or m.surface(cell) not in [S.GRASS, S.SNOW, S.EARTH] or m.blocked[Grid.index(cell)]:
			continue
		if m.id == "guangzong_camp" and cell.x < 75 and cell.y < 45 and dice.randf() > 0.34:
			continue
		var base := dice.randf_range(0.58, 1.43)
		var pos := Vector2(cell) + Vector2(dice.randf_range(-0.3, 0.3), dice.randf_range(-0.3, 0.3))
		var kind: int = options[dice.randi_range(0, options.size() - 1)]
		var shrub := m.prop("beside", kind, pos.x, pos.y, base * 1.25, base)
		shrub.flip = dice.randf() > 0.5
		skip[cell] = true


static func _tree_line(m: MapData) -> void:
	# The map continues into dense, impassable foliage outside the walkable
	# perimeter. Even near an edge, the camera still sees a complete scene.
	for row in 5:
		for x in range(-8, 105, 3):
			if m.id == "changshan_village" and absi(x - 47) <= 3:
				continue
			for y in [-2 - 3 * row, 73 + 3 * row]:
				_grove(m, x, y)
		for y in range(-8, 80, 3):
			if absi(y - 36) <= 2:
				continue
			for x in [-2 - 3 * row, 96 + 3 * row]:
				_grove(m, x, y)


static func _grove(m: MapData, x: int, y: int) -> void:
	var tree_scale := m.rng.randf_range(4.5, 6.4)
	m.tree(x + m.rng.randf_range(-0.9, 0.9), y + m.rng.randf_range(-0.9, 0.9), 11, tree_scale, false)
