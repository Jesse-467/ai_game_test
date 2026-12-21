extends RefCounted
## 南侧的花丛、草垛等有时会盖住北侧人物。只在挑选站位时查询，不作为通行障碍。
## 按格分桶，站位附近只检查与这一格相交的物件，视距变化不触发重建。
const Grid = preload("res://world/grid.gd")

var _by_tile := {}


func _init(decor: Array[Rect2]) -> void:
	var map := Grid.bounds(Grid.BOUNDS)
	for item in decor:
		var area := item.abs().intersection(map)
		if not area.has_area():
			continue
		var start := Grid.cell(area.position)
		var end := Grid.cell(area.end).min(Grid.SIZE - Vector2i.ONE)
		for y in range(start.y, end.y + 1):
			for x in range(start.x, end.x + 1):
				var key := Grid.index(Vector2i(x, y))
				if not _by_tile.has(key):
					_by_tile[key] = []
				_by_tile[key].append(area)


func covers(point: Vector2) -> bool:
	var key := Grid.index(Grid.cell(point))
	if not _by_tile.has(key):
		return false
	for rect: Rect2 in _by_tile[key]:
		if rect.has_point(point):
			return true
	return false
