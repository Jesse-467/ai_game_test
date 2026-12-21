@tool
extends RefCounted
## 固定人物脚下的小范围留白。只判定本次按键是否更靠近，不给玩家设置目的地。
const Grid = preload("res://world/grid.gd")
const Navigation = preload("res://world/navigation.gd")
const GAP := Grid.TILE * 0.727
const AROUND := [
	Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN,
	Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)
]

var _anchors := PackedVector2Array()


func watch(people: PackedVector2Array, nav: Navigation) -> void:
	_anchors.clear()
	for point in people:
		# 狭道、机关与门槛仍以蓝图为准。身边八格都能绕过时才留出脚下间距。
		var tile := Grid.cell(point)
		if _open_space(nav, tile):
			_anchors.append(point)


func admits(before: Vector2, after: Vector2) -> bool:
	for foot in _anchors:
		var gap := after.distance_squared_to(foot)
		if gap < GAP * GAP and gap < before.distance_squared_to(foot):
			return false
	return true


static func _open_space(nav: Navigation, tile: Vector2i) -> bool:
	if not nav.open(tile):
		return false
	for offset: Vector2i in AROUND:
		if not nav.open(tile + offset):
			return false
	return true


## 仅在独立漫游选择第一次落脚点。忽略主线的出生与读档逻辑，避免和地标上的常驻者重合。
static func vista(nav: Navigation, target: Vector2i, people: PackedVector2Array) -> Vector2:
	var first := nav.stand(target)
	if _room(first, people):
		return first
	for radius: int in [1, 2, 3]:
		for offset: Vector2i in AROUND:
			var next := first + Vector2(offset) * (Grid.TILE * radius)
			if _room(next, people) and nav.clear_segment(first, next):
				return next
	return first


static func _room(at: Vector2, people: PackedVector2Array) -> bool:
	for foot in people:
		var gap := (foot - at).abs()
		if gap.x < Grid.TILE * 1.18 and gap.y < Grid.TILE * 2.06:
			return false
	return true
