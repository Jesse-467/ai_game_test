@tool
extends RefCounted
## 涿郡客栈的唯一平面图。每个门洞整格放行，三维门楣与门柱沿同一边界生成。
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const FLOOR := Rect2i(40, 28, 15, 7)
const FRONT := Rect2i(46, 34, 2, 1)
const SIDE := Rect2i(40, 31, 1, 2)
const WALL_HEIGHT := 2.75
const DOOR_HEIGHT := 2.15


static func lay(district: District) -> void:
	district.rooms.append(Grid.bounds(FLOOR))
	district.paint(FLOOR, District.Surface.BOARD)
	district.paint(SIDE.grow_individual(1, 0, 0, 0), District.Surface.BOARD)
	# 南、西两面墙都止于门框。门槛和室内通道从未占格，无需事后挖洞。
	var nw := FLOOR.position
	var se := FLOOR.end - Vector2i.ONE
	district.obstacle(Rect2i(nw.x, nw.y, FLOOR.size.x, 1))
	district.obstacle(Rect2i(se.x, nw.y + 1, 1, FLOOR.size.y - 2))
	district.obstacle(Rect2i(nw.x, nw.y + 1, 1, SIDE.position.y - nw.y - 1))
	district.obstacle(Rect2i(nw.x, SIDE.end.y, 1, se.y - SIDE.end.y))
	district.obstacle(Rect2i(nw.x, se.y, FRONT.position.x - nw.x, 1))
	district.obstacle(Rect2i(FRONT.end.x, se.y, FLOOR.end.x - FRONT.end.x, 1))


static func plaque() -> Vector2:
	return Grid.bounds(FRONT).get_center()
