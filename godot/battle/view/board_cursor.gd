extends RefCounted
## 玩家左右对阵，零列都在各自最前。方向以屏幕为准，Tab 按阅读顺序轮换。
## 光标不更改规则。布阵可选空位，查人仅选存活角色，出招只选合法落点。

const Field = preload("res://battle/domain/field.gd")
const AXES := {
	KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT,
	KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN,
}
const NONE := Vector2i(-1, -1)
var side := ""
var point := NONE


func clear() -> void:
	side = ""
	point = NONE


func point_at(team: String, cell: Vector2i) -> void:
	side = team
	point = cell


static func _visual(team: String, cell: Vector2i) -> Vector2i:
	return Vector2i(2 - cell.x if team == "player" else 3 + cell.x, cell.y)


func _from_visual(cell: Vector2i) -> void:
	var ally := cell.x < 3
	point_at("player" if ally else "enemy", Vector2i(2 - cell.x if ally else cell.x - 3, cell.y))


func move_preparation(key: int) -> void:
	var axis: Vector2i = AXES.get(key, Vector2i.ZERO)
	var to := _visual(side, point) + axis
	_from_visual(Vector2i(posmod(to.x, 3), posmod(to.y, 3)))


## 光标与札记均按画面从上到下、从左到右跳过空位与已倒下的人。
static func living_in_order(field: Field) -> Array[Dictionary]:
	var units: Array[Dictionary] = []
	for y in 3:
		for x in 6:
			var team := "player" if x < 3 else "enemy"
			var cell := Vector2i(2 - x if x < 3 else x - 3, y)
			var unit := field.occupant(team, cell)
			if not unit.is_empty():
				units.append(unit)
	return units


func move_inspection(field: Field, key: int, reverse: bool) -> void:
	var spots: Array[Vector2i] = []
	for unit in living_in_order(field):
		spots.append(_visual(unit.side, Field.coord(unit)))
	if not spots.is_empty():
		_from_visual(_next(_visual(side, point), spots, key, reverse, 6))


func move_target(team: String, choices: Array, key: int, reverse: bool) -> void:
	if choices.is_empty():
		clear()
		return
	if side != team or point not in choices:
		point_at(team, choices[-1] if reverse else choices[0])
		return
	var heading := key
	if side == "player" and key in [KEY_LEFT, KEY_RIGHT]:
		heading = KEY_RIGHT if key == KEY_LEFT else KEY_LEFT
	point = _next(point, choices, heading, reverse, 3)


## 同向同列优先，其次取邻行近点。若这一轴仅有一个落点，允许按键沿另一轴轮换。
static func _next(origin: Vector2i, choices: Array, key: int, reverse: bool, columns: int) -> Vector2i:
	var axis: Vector2i = AXES.get(key, Vector2i.ZERO)
	var previous := reverse or axis.x < 0 or axis.y < 0
	var step := -1 if previous else 1
	var current := choices.find(origin)
	var fallback: Vector2i = choices[posmod(current + step, choices.size())]
	if key == KEY_TAB or current < 0:
		return fallback
	var best := INF
	var result := fallback
	for spot: Vector2i in choices:
		var difference := spot - origin
		var forward := difference.x * axis.x + difference.y * axis.y
		if forward == 0:
			continue
		var across := absi(difference.x * axis.y - difference.y * axis.x)
		var cost := posmod(forward, columns if axis.x else 3) + across * 4
		if forward < 0:
			cost += 12
		if cost < best:
			best = cost
			result = spot
	return result
