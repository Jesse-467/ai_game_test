extends RefCounted
## 只供居民使用。先沿地形给出的路线取直角，避开封街、暗门和交易位置。
## 若最近路穿过了留白区，才在这个人的工作范围内改走同街另一侧。

const Grid = preload("res://world/grid.gd")
const STEPS := [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]


static func align(path: PackedVector2Array, area: Rect2i, open: Callable, edge: Callable) -> PackedVector2Array:
	if path.size() < 2:
		return PackedVector2Array()
	var start := path[0]
	var finish := path[-1]
	var legs := PackedVector2Array([start])
	# 开阔院落一次转身抵达，避免每隔一格来回切换贴图方向。
	if _link(legs, finish, edge):
		return legs
	for i in range(1, path.size()):
		if not _link(legs, path[i], edge):
			return _detour(start, finish, area, open)
	return legs


static func _link(path: PackedVector2Array, target: Vector2, edge: Callable) -> bool:
	var at := path[-1]
	if at == target:
		return true
	if at.x == target.x or at.y == target.y:
		if not edge.call(at, target):
			return false
		path.append(target)
		return true
	var offset := (at - target).abs()
	var across := Vector2(target.x, at.y)
	var along := Vector2(at.x, target.y)
	var turns := [across, along] if offset.x >= offset.y else [along, across]
	for corner in turns:
		if edge.call(at, corner) and edge.call(corner, target):
			path.append(corner)
			path.append(target)
			return true
	return false


static func _detour(start: Vector2, finish: Vector2, area: Rect2i, open: Callable) -> PackedVector2Array:
	var first := Grid.cell(start)
	var last := Grid.cell(finish)
	var frontier: Array[Vector2i] = [first]
	var prev := {}
	prev[first] = first
	var cursor := 0
	while cursor < frontier.size():
		var tile := frontier[cursor]
		cursor += 1
		if tile == last:
			return _restore(prev, start, finish)
		for step: Vector2i in STEPS:
			var next := tile + step
			if not area.has_point(next) or prev.has(next) or not open.call(Grid.middle(next)):
				continue
			prev[next] = tile
			frontier.append(next)
	return PackedVector2Array()


static func _restore(prev: Dictionary, start: Vector2, finish: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array([finish])
	var tile := Grid.cell(finish)
	while tile != Grid.cell(start):
		tile = prev[tile]
		path.append(Grid.middle(tile))
	# 遇警时可能从半条街上折返，保留真实脚点，不把人吸附到最近格心。
	if path[-1] != start:
		path.append(start)
	path.reverse()
	return path
