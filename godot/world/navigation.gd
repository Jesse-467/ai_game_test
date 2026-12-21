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


func clear_sight(origin: Vector2, target: Vector2) -> bool:
	var steps := maxi(1, ceili(origin.distance_to(target) / 5.0))
	var goal_cell := Grid.cell(target)
	for i in range(1, steps):
		var probe := Grid.cell(origin.lerp(target, float(i) / steps))
		if probe != goal_cell and not open(probe):
			return false
	return true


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
	var steps := maxi(1, ceili(a.distance_to(b) / 4.0))
	for i in range(1, steps + 1):
		if not can_stand(a.lerp(b, float(i) / steps)):
			return false
	return true
