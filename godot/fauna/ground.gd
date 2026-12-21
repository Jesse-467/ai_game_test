extends RefCounted
## 借用本地导航的公开查询，不改动碰撞层。一个地区共用一份通行格缓存。

const Grid = preload("res://world/grid.gd")
const PublicSpace = preload("res://town/public_space.gd")
const Foreground = preload("res://town/foreground.gd")
const SIDES := [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
const SAMPLE_STEP := 4.0

var _stand: Callable
var _route: Callable
var _can_stand: Callable
var _clear_segment: Callable
var _reserved: Dictionary = {}
var _open := {}
var _space: PublicSpace
var foreground: Foreground


func _init(stand: Callable, route: Callable, location: Dictionary = {},
		can_stand: Callable = Callable(), clear_segment: Callable = Callable(),
		schedule: String = "", decor: Array[Rect2] = [], pens: Array[Rect2i] = []) -> void:
	_stand = stand
	_route = route
	_can_stand = can_stand
	_clear_segment = clear_segment
	var id: String = schedule if not schedule.is_empty() else location.get("id", "")
	_space = PublicSpace.new(id, location, pens)
	foreground = Foreground.new(decor)
	for tile in PublicSpace.THRESHOLDS.get(id, []):
		_reserved[tile] = true
		if id == "zhuojun_inn":
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					_reserved[tile + Vector2i(dx, dy)] = true
	for npc in location.get("npcs", []):
		_reserved[Vector2i(npc.x, npc.y)] = true


## 地图门禁或宝箱状态变化后清除地格缓存。移动中的每一步还会实时检查脚掌。
func invalidate() -> void:
	_open.clear()


func walkable(tile: Vector2i) -> bool:
	if not Grid.BOUNDS.has_point(tile) or _reserved.has(tile) or not _space.allows(tile):
		return false
	if not _open.has(tile):
		# 障碍格的 stand 会返回邻近地面的中心，因此必须核对返回坐标。
		var resolved: Vector2 = _stand.call(tile)
		_open[tile] = Grid.cell(resolved) == tile
	return _open[tile]


## 取活动框内最大的相连地面，避免中心刚好是围栏包住的小孤岛。
func meadow(zone: Rect2i) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var known := {}
	for y in range(zone.position.y, zone.end.y):
		for x in range(zone.position.x, zone.end.x):
			var tile := Vector2i(x, y)
			if known.has(tile) or not walkable(tile):
				continue
			var connected := _flood(zone, tile, known)
			if connected.size() > best.size():
				best = connected
	return best


func _flood(zone: Rect2i, root: Vector2i, known: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [root]
	known[root] = true
	var cursor := 0
	while cursor < cells.size():
		for offset in SIDES:
			var next: Vector2i = cells[cursor] + offset
			if not zone.has_point(next) or known.has(next) or not walkable(next):
				continue
			known[next] = true
			cells.append(next)
		cursor += 1
	return cells


## 只对足部占地判定，树冠、飞檐和投影由呈现层处理。
func fits(point: Vector2, radius: float) -> bool:
	return (not _can_stand.is_valid() or _can_stand.call(point)) and _footprint(point, radius)


func _footprint(point: Vector2, radius: float) -> bool:
	var inset := Vector2.ONE * radius
	var low := Grid.cell(point - inset)
	var high := Grid.cell(point + inset)
	if low == high:
		return walkable(low)
	return walkable(low) and walkable(high) and walkable(Vector2i(low.x, high.y)) \
			and walkable(Vector2i(high.x, low.y))


func clear_segment(a: Vector2, b: Vector2, radius: float) -> bool:
	# Navigation.clear_segment 已按同一采样间距逐点核过脚掌。
	# 仍须逐点核蹄爪宽度、禁地和居民预留格，只有缺少整段查询时才另问脚掌。
	var checked := _clear_segment.is_valid()
	if checked and not _clear_segment.call(a, b):
		return false
	var steps := maxi(1, ceili(a.distance_to(b) / SAMPLE_STEP))
	for step in range(1, steps + 1):
		var at := a.lerp(b, float(step) / steps)
		if not checked and _can_stand.is_valid() and not _can_stand.call(at):
			return false
		if not _footprint(at, radius):
			return false
	return true


func trail(start: Vector2, target: Vector2, zone: Rect2i, radius: float) -> PackedVector2Array:
	if clear_segment(start, target, radius):
		return PackedVector2Array([target])
	var path: PackedVector2Array = _route.call(start, target)
	if path.is_empty() or not path[-1].is_equal_approx(target):
		return PackedVector2Array()
	# 只在活动框内绕行，遇到必须绕院墙出门的目标则重新择地。
	for point in path:
		if not zone.has_point(Grid.cell(point)):
			return PackedVector2Array()
	var result := PackedVector2Array()
	var here := start
	var first := 0
	while first < path.size():
		var last := mini(first + 3, path.size() - 1)
		while last >= first and not clear_segment(here, path[last], radius):
			last -= 1
		if last < first:
			return PackedVector2Array()
		here = path[last]
		result.append(here)
		first = last + 1
	return result
