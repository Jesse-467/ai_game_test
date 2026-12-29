extends RefCounted
## 屏幕排字只接收本帧投影、排版后的控件边界与实际字高，不持有地图目标或交互状态。
## 主提示先找避开人物和门面的空位，姓名贴近本人，最后才容纳闲谈与门牌。
var frame: Rect2
var _line := 0.0
var _hud: Array[Rect2] = []
var _faces: Array[Rect2] = []
var _doors: Array[Rect2] = []
var _preferred: Array[Rect2] = []
var _ink: Array[Rect2] = []
const RAISE := [0.0, 0.56, 1.12]
const FOCUSED_RAISE := [0.0, 0.56, 1.12, 1.68, 2.24]


func begin(canvas: Control, hud: Array[Control], line_height: float) -> void:
	_line = ceilf(line_height)
	frame = Rect2(Vector2.ZERO, canvas.size).grow(-ceilf(_line * 0.42))
	_hud.clear()
	_faces.clear()
	_doors.clear()
	_preferred.clear()
	_ink.clear()
	var local := canvas.get_global_transform_with_canvas().affine_inverse()
	for part in hud:
		if not is_instance_valid(part) or not part.is_visible_in_tree():
			continue
		if part is Label and part.text.is_empty():
			continue
		var transform := local * part.get_global_transform_with_canvas()
		var bounds := transform * Rect2(Vector2.ZERO, part.size)
		if bounds.has_area() and bounds.intersects(frame):
			_hud.append(bounds.grow(ceilf(_line * 0.30)))


func protect(head: Vector2, foot: Vector2) -> void:
	var height := foot.y - head.y
	if height <= 0.0:
		return
	# 留出帽顶、面部和肩线。透视镜头下拖动物体不会改变字的尺寸。
	var half := maxf(height * 0.32, _line * 0.55)
	var bounds := Rect2(head - Vector2(half, 0.0), Vector2(half * 2.0, height * 0.68))
	if bounds.intersects(frame):
		_faces.append(bounds)


## 门洞的立体范围对姓名、招牌与气泡都保留。交谈对象的预计名签只用于优先避让。
func entrance(bounds: Rect2) -> void:
	if bounds.has_area() and bounds.intersects(frame):
		_doors.append(bounds)


func prefer_clear(bounds: Rect2) -> void:
	if bounds.has_area() and bounds.intersects(frame):
		_preferred.append(bounds)


func keep(box: Rect2, tail := false) -> void:
	var gap := ceilf(_line * (0.38 if tail else 0.15))
	_ink.append(box.grow(gap))


## 名签可以略向上让位，不能越过相邻的人头去寻找空处。
func above(head: Vector2, extent: Vector2, selected := false) -> Rect2:
	if extent.x > frame.size.x or extent.y > frame.size.y:
		return Rect2()
	var natural := head.x - extent.x * 0.5
	var x := clampf(natural, frame.position.x, frame.end.x - extent.x)
	var margin := minf(extent.x * 0.34, _line * 1.15)
	if absf(x - natural) > margin:
		return Rect2()
	var y := head.y - extent.y - ceilf(_line * 0.22)
	var levels := FOCUSED_RAISE if selected else RAISE
	for lift: float in levels:
		var rect := Rect2(Vector2(x, y - _line * lift).round(), extent)
		if frame.encloses(rect) and not _blocked(rect):
			keep(rect)
			return rect
		if not selected:
			continue
		# 有意选中的人名可略作横向避让，本人头顶仍须落在文字下方。
		for side: float in [-1.0, 1.0]:
			rect.position.x = roundf(natural + side * margin)
			if frame.encloses(rect) and not _blocked(rect):
				keep(rect)
				return rect
	return Rect2()


func _blocked(rect: Rect2) -> bool:
	for group in [_hud, _ink, _faces, _doors]:
		for obstacle: Rect2 in group:
			if rect.intersects(obstacle):
				return true
	return false


## 在障碍物上下沿和自然落点尝试排字。每一排只需线性扫描按横坐标排序的占用区。
## 退让顺序为先借预留名签位置，再借人物所在区域。任何一层都不能盖住 HUD、门洞或已落笔的字。
func bubble(anchor: Vector2, extent: Vector2, primary: bool, fallback := 0) -> Rect2:
	if extent.x > frame.size.x or extent.y > frame.size.y:
		return Rect2()
	var obstacles: Array[Rect2] = _hud.duplicate()
	obstacles.append_array(_ink)
	obstacles.append_array(_doors)
	if fallback < 2:
		obstacles.append_array(_faces)
	if fallback == 0:
		obstacles.append_array(_preferred)
	var ideal := anchor - Vector2(extent.x * 0.5, extent.y + ceilf(_line * 0.4))
	var x := clampf(ideal.x, frame.position.x, frame.end.x - extent.x)
	var natural := Rect2(Vector2(x, ideal.y).round(), extent)
	if frame.encloses(natural) and _attached(natural, anchor):
		var free := true
		for area in obstacles:
			if area.intersects(natural):
				free = false
				break
		if free:
			return natural
	var rows := PackedFloat32Array([roundf(ideal.y)])
	if primary:
		rows.append(roundf(anchor.y - extent.y * 0.5))
		rows.append(roundf(anchor.y + _line * 0.4))
		rows.append(ceilf(frame.position.y))
		rows.append(floorf(frame.end.y - extent.y))
	for area in obstacles:
		rows.append(floorf(area.position.y - extent.y))
		if primary:
			rows.append(ceilf(area.end.y))
	obstacles.sort_custom(_left_first)
	var best := INF
	var chosen := Rect2()
	for top in rows:
		if top < frame.position.y or top + extent.y > frame.end.y:
			continue
		var left := _gap(obstacles, top, extent, x)
		if not is_finite(left):
			continue
		var rect := Rect2(Vector2(left, top), extent)
		if not primary and not _attached(rect, anchor):
			continue
		var near := anchor.clamp(rect.position, rect.end)
		var cost := near.distance_to(anchor) + 0.13 * ideal.distance_to(rect.position)
		if rect.end.y > anchor.y:
			cost += _line
		if cost < best:
			best = cost
			chosen = rect
	return chosen


func _attached(rect: Rect2, anchor: Vector2) -> bool:
	var margin := minf(rect.size.x * 0.25, _line * 0.6)
	return anchor.x >= rect.position.x + margin and anchor.x <= rect.end.x - margin \
			and anchor.y >= rect.end.y and anchor.y - rect.end.y <= _line * 1.25


static func _left_first(left: Rect2, right: Rect2) -> bool:
	return left.position.x < right.position.x


func _gap(obstacles: Array[Rect2], top: float, extent: Vector2, preferred: float) -> float:
	var start := ceilf(frame.position.x)
	var chosen := INF
	var goal := roundf(preferred)
	for busy in obstacles:
		if top >= busy.end.y or top + extent.y <= busy.position.y:
			continue
		var stop := floorf(minf(frame.end.x, busy.position.x) - extent.x)
		if stop >= start:
			var left := clampf(goal, start, stop)
			if absf(left - goal) < absf(chosen - goal):
				chosen = left
		start = maxf(start, ceilf(busy.end.x))
		if start > frame.end.x - extent.x:
			return chosen
	var edge := floorf(frame.end.x - extent.x)
	if edge >= start:
		var left := clampf(goal, start, edge)
		if absf(left - goal) < absf(chosen - goal):
			chosen = left
	return chosen
