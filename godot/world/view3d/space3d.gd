@tool
extends RefCounted
## Logical 40px tile coordinates <-> 3D world meters (1 tile = 1.0 meter).
## +X is East (screen right), +Z is South (screen down), +Y is Up.
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const SCALE := 1.0 / float(Grid.TILE)
const TILE_METERS := 1.0
const WATER_LEVEL := -0.16
const RIVERBED := -0.38


static func to_3d(logical_pos: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(logical_pos.x * SCALE, height, logical_pos.y * SCALE)


static func to_2d(world_pos: Vector3) -> Vector2:
	return Vector2(world_pos.x * Grid.TILE, world_pos.z * Grid.TILE)


static func tile_center(cell: Vector2i, height: float = 0.0) -> Vector3:
	return Vector3(float(cell.x) + 0.5, height, float(cell.y) + 0.5)


static func rect_center(rect: Rect2i, height: float = 0.0) -> Vector3:
	return Vector3(float(rect.position.x) + float(rect.size.x) * 0.5, height,
		float(rect.position.y) + float(rect.size.y) * 0.5)


static func deck_height(ratio: float) -> float:
	return 0.06 + sin(clampf(ratio, 0.0, 1.0) * PI) * 0.22


static func bridge_arch(rect: Rect2i, tx: float, tz: float) -> float:
	if rect.size.x >= rect.size.y:
		var u := clampf((tx - float(rect.position.x)) / maxf(1.0, float(rect.size.x)), 0.0, 1.0)
		return deck_height(u)
	var v := clampf((tz - float(rect.position.y)) / maxf(1.0, float(rect.size.y)), 0.0, 1.0)
	return deck_height(v)


## 相邻旱地共享顶点。石板与木板略高于草土，软肩在同一面上缓变。
## 水域保留直立驳岸。与网格的两个三角面使用相同对角线，脚踩在哪里就取哪里的高度。
const ROW_WIDTH := Grid.SIZE.x + 1


static func bake(district: District) -> void:
	district.elevations.resize(ROW_WIDTH * (Grid.SIZE.y + 1))
	district.elevations.fill(0.0)
	for y in Grid.SIZE.y:
		for x in Grid.SIZE.x:
			var tile := Vector2i(x, y)
			var height := surface_y(district.bed(tile))
			if height <= 0.0:
				continue
			var index := y * ROW_WIDTH + x
			for delta in [0, 1, ROW_WIDTH, ROW_WIDTH + 1]:
				var key: int = index + delta
				district.elevations[key] = maxf(height, district.elevations[key])


static func corners(district: District, tile: Vector2i) -> Vector4:
	var x := clampi(tile.x, 0, Grid.SIZE.x - 1)
	var y := clampi(tile.y, 0, Grid.SIZE.y - 1)
	var key := y * ROW_WIDTH + x
	return Vector4(district.elevations[key], district.elevations[key + 1],
		district.elevations[key + ROW_WIDTH + 1], district.elevations[key + ROW_WIDTH])


static func ground_y(district: District, logical_pos: Vector2) -> float:
	if not district:
		return 0.0
	var cell := Grid.cell(logical_pos)
	if not Grid.BOUNDS.has_point(cell):
		return 0.0
	if district.surface(cell) == District.Surface.WATER:
		return surface_y(District.Surface.WATER)
	var tx := logical_pos.x * SCALE
	var tz := logical_pos.y * SCALE
	for rect: Rect2i in district.bridges:
		if tx >= float(rect.position.x) and tx <= float(rect.end.x) \
				and tz >= float(rect.position.y) and tz <= float(rect.end.y):
			return bridge_arch(rect, tx, tz)
	if district.elevations.is_empty():
		return surface_y(district.surface(cell))
	var heights := corners(district, cell)
	var u := tx - cell.x
	var v := tz - cell.y
	if v <= u:
		return (1.0 - u) * heights.x + (u - v) * heights.y + v * heights.z
	return (1.0 - v) * heights.x + u * heights.z + (v - u) * heights.w


static func surface_y(surf: int) -> float:
	match surf:
		District.Surface.WATER:
			return RIVERBED
		District.Surface.BOARD:
			return 0.04
		District.Surface.STONE, District.Surface.PATH:
			return 0.02
		_:
			return 0.0
