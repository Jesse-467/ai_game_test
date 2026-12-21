extends RefCounted
## 每名被护送者只记录加入之后尚未走完的一段脚印。直行合并，转弯保留。
## 第一项是当前站在队列中的位置，末项是主角刚刚走过的落脚点。
const MAX_CORNERS := 256

var _path := PackedVector2Array()
var length := 0.0
var head: Vector2:
	get: return _path[0]
var tip: Vector2:
	get: return _path[-1]


func _init(origin: Vector2) -> void:
	_path.append(origin)


func record(point: Vector2) -> bool:
	if point == tip:
		return true
	if _path.size() > 1:
		var start := _path[-2]
		var old := tip - start
		var step := point - tip
		# 只合并在同一条直线上的样本。原路折返会缩短尾段，不能把回头误作又绕了一圈。
		var rounding := maxf(old.length(), step.length()) * 0.003
		if absf(old.cross(step)) <= rounding:
			length -= old.length()
			_path.resize(_path.size() - 1)
	if point != tip:
		if _path.size() >= MAX_CORNERS:
			return false
		length += point.distance_to(tip)
		_path.append(point)
	length = 0.0 if _path.size() == 1 else maxf(0.0, length)
	return true


func step(budget: float) -> Vector2:
	if _path.size() < 2 or budget <= 0.0:
		return head
	return head.move_toward(_path[1], budget)


## 车辕以一段已走过的弧长为朝向参考，轮轴仍逐个走过折点。
func sample(distance: float) -> Vector2:
	var remaining := maxf(0.0, distance)
	for index in range(1, _path.size()):
		var start := _path[index - 1]
		var span := start.distance_to(_path[index])
		if remaining <= span:
			return start.move_toward(_path[index], remaining)
		remaining -= span
	return tip


func consume(point: Vector2) -> void:
	if _path.size() < 2:
		return
	length = maxf(0.0, length - head.distance_to(point))
	if point == _path[1]:
		_path.remove_at(0)
	else:
		_path[0] = point
	if _path.size() == 1:
		length = 0.0
