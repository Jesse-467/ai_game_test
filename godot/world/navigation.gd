extends RefCounted
## Residents and wildlife use routes. Player input only queries collisions.
## Restrict diagonals at walls so a route remains valid for a character's feet.
const Grid = preload("res://world/grid.gd")
## 扩大足底北向余量，避免角色贴墙行走时贴图或身体边缘穿入北侧墙体。
const FOOT := [Vector2(-11, -11), Vector2(11, -11), Vector2(-11, 10), Vector2(11, 10)]

var _map := AStarGrid2D.new()


func _init(mask: PackedByteArray) -> void:
	_map.region = Grid.BOUNDS
	_map.cell_size = Vector2.ONE * Grid.TILE
	_map.offset = Grid.CENTER
	_map.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_map.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_map.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_map.update()
	for y in Grid.SIZE.y:
		for x in Grid.SIZE.x:
			var tile := Vector2i(x, y)
			if mask[Grid.index(tile)] != 0:
				_map.set_point_solid(tile)


func open(tile: Vector2i) -> bool:
	return Grid.BOUNDS.has_point(tile) and not _map.is_point_solid(tile)


func set_obstacle(tile: Vector2i, blocked: bool) -> void:
	if Grid.BOUNDS.has_point(tile):
		_map.set_point_solid(tile, blocked)


func stand(tile: Vector2i) -> Vector2:
	return Grid.middle(nearest(tile))


func nearest(tile: Vector2i) -> Vector2i:
	var start := tile.clamp(Vector2i.ZERO, Grid.SIZE - Vector2i.ONE)
	if open(start):
		return start
	# Resolve a blocked spawn or a stop to the nearest walkable cell.
	for distance in range(1, maxi(Grid.SIZE.x, Grid.SIZE.y)):
		for dx in range(-distance, distance + 1):
			var dy := distance - absi(dx)
			for sign_y in [1, -1]:
				var next := start + Vector2i(dx, sign_y * dy)
				if open(next):
					return next
	return start


func can_stand(point: Vector2) -> bool:
	for corner in FOOT:
		if not open(Grid.cell(point + corner)):
			return false
	return true


## 交互指向的末格本身可以是箱、门或被查验的物品，途中仍然不能穿墙。
func clear_sight(origin: Vector2, target: Vector2) -> bool:
	return _span(origin, target, true) >= 1.0


## 巡灯的尽头停在第一个遮挡物的近沿，避免光面向下钻进水床或伸入墙内。
func light_tip(origin: Vector2, target: Vector2, cover: Callable) -> Vector2:
	var extent := _span(origin, target, false, cover)
	if extent >= 1.0:
		return target
	return origin.lerp(target, extent).move_toward(origin, 0.025)


## 沿线段依次跨过格边，返回通视部分占全程的比例。步长采样会跳过尖角处的薄墙。
## 射线正穿格角时，单侧擦边可见，两侧封闭则不能从对角缝隙看过去。
func _span(origin: Vector2, target: Vector2, include_end: bool,
		cover: Callable = Callable()) -> float:
	var cell := Grid.cell(origin)
	var goal := Grid.cell(target)
	if cell == goal:
		return 1.0
	var direction := (goal - cell).sign()
	var ray := target - origin
	var tx := INF
	var ty := INF
	var stride_x := 0.0
	var stride_y := 0.0
	if direction.x != 0:
		var edge_x := (cell.x + int(direction.x > 0)) * Grid.TILE
		tx = (edge_x - origin.x) / ray.x
		stride_x = Grid.TILE / absf(ray.x)
	if direction.y != 0:
		var edge_y := (cell.y + int(direction.y > 0)) * Grid.TILE
		ty = (edge_y - origin.y) / ray.y
		stride_y = Grid.TILE / absf(ray.y)
	while cell != goal:
		var cross_x := cell.x != goal.x
		var cross_y := cell.y != goal.y
		var limit: float
		if cross_x and cross_y and is_equal_approx(tx, ty):
			limit = minf(tx, ty)
			if _blocked(cell + Vector2i(direction.x, 0), cover) and _blocked(cell + Vector2i(0, direction.y), cover):
				return limit
			cell += direction
			tx += stride_x
			ty += stride_y
		elif cross_x and (not cross_y or tx < ty):
			limit = tx
			cell.x += direction.x
			tx += stride_x
		else:
			limit = ty
			cell.y += direction.y
			ty += stride_y
		if cell == goal and include_end:
			break
		if _blocked(cell, cover):
			return limit
	return 1.0


func _blocked(tile: Vector2i, cover: Callable) -> bool:
	return not open(tile) or (cover.is_valid() and cover.call(Grid.middle(tile)))


func route(origin: Vector2, goal: Vector2) -> PackedVector2Array:
	var start := nearest(Grid.cell(origin))
	var end := nearest(Grid.cell(goal))
	var path := _map.get_point_path(start, end)
	if path.is_empty():
		return path
	if path.size() > 1 and clear_segment(origin, path[1]):
		path.remove_at(0)
	if can_stand(goal):
		if path.size() == 1 and clear_segment(origin, goal):
			path[0] = goal
		elif path[-1].distance_squared_to(goal) > 1.0:
			path.append(goal)
	return path


func clear_segment(a: Vector2, b: Vector2) -> bool:
	if not can_stand(b):
		return false
	# 与玩家落脚共用足底轮廓。即使捷径只擦过一小段墙角，居民也不能抄过去。
	for corner: Vector2 in FOOT:
		if not clear_sight(a + corner, b + corner):
			return false
	return true
