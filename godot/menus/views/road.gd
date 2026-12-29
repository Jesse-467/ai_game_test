extends Control
## 一张不接收输入的山水画卷。驿路只读取画卷归一化标点，不接触地区中的位置、目标或路线。

const Ink = preload("res://ui/ink.gd")
const Grid = preload("res://world/grid.gd")
const Motion = preload("res://art/animation_library.gd")
const HOOF := Motion.SIDESTEPS

var _map: Texture2D
var _horses: Dictionary = {}
var _chart: Dictionary
var _stops: Array[String] = []
var _here := ""
var _preview := ""
var _destination := ""
var _elapsed := 0.0
var _duration := 1.0
var _progress := 0.0
var _paths: Dictionary = {}
var _facing := Grid.Facing.EAST
var _reachable: Array[String] = []


func configure(host, current: String, places: Array[String], reachable: Array[String]) -> void:
	_map = host.backdrop("map")
	_chart = host.db.TRAVEL_ART
	_here = current
	_stops = places
	_reachable = reachable
	for facing in [Grid.Facing.SOUTH, Grid.Facing.EAST, Grid.Facing.NORTH]:
		var frames: Array[Texture2D] = []
		for step in HOOF:
			frames.append(host.horse_frame(step, facing))
		_horses[facing] = frames
	resized.connect(_rebuild)
	_rebuild()


func marker(id: String) -> Dictionary:
	return _chart.locations.get(_chart.stations.get(id, ""), {})


func _point(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1]) * size


## 站点印记和驿马落脚共用原画中的位置，名签另用同条记录的 sign。
func anchor(id: String, sign := false) -> Vector2:
	var mark := marker(id)
	if mark.is_empty():
		return Vector2.ZERO
	var pair: Array = mark.sign if sign else (mark.spur[0] if mark.has("spur") else _chart.road[mark.link])
	return Vector2(pair[0], pair[1])


func _location(id: String) -> Vector2:
	return anchor(id) * size


func _rebuild() -> void:
	_paths.clear()
	if not _map or size.x <= 0.0 or size.y <= 0.0 or marker(_here).is_empty():
		return
	for id in _reachable:
		if id == _here or marker(id).is_empty():
			continue
		_paths[id] = _path(marker(_here), marker(id))
	queue_redraw()


func _path(origin: Dictionary, destination: Dictionary) -> Curve2D:
	var points := PackedVector2Array()
	for node in origin.get("spur", []):
		points.append(_point(node))
	var step := 1 if destination.link >= origin.link else -1
	for i in range(origin.link, destination.link + step, step):
		points.append(_point(_chart.road[i]))
	var turn: Array = destination.get("spur", [])
	for i in range(turn.size() - 1, -1, -1):
		points.append(_point(turn[i]))
	var curve := Curve2D.new()
	curve.bake_interval = 2
	for i in points.size():
		var before := points[maxi(0, i - 1)]
		var after := points[mini(points.size() - 1, i + 1)]
		var tangent := (after - before) / 6.0
		curve.add_point(points[i], -tangent, tangent)
	return curve


func preview(target: String) -> void:
	if _destination.is_empty() and _preview != target:
		_preview = target
		queue_redraw()


func begin(target: String) -> bool:
	if not _paths.has(target) or not _destination.is_empty():
		return false
	var path: Curve2D = _paths[target]
	if path.get_baked_length() <= 0.0:
		return false
	_destination = target
	_preview = target
	_elapsed = 0
	_progress = 0
	_duration = clampf(path.get_baked_length() / maxf(1.0, size.x) * 2.8, 1.12, 2.08)
	_facing = Grid.facing(_location(target) - _location(_here), _facing)
	return true


## 位移以弧长占比表示，窗口缩放后沿重建曲线继续。没有脱离页面周期的计时回调。
func advance(delta: float) -> bool:
	_elapsed += clampf(delta, 0, 0.10)
	var t := clampf(_elapsed / _duration, 0, 1)
	_progress = lerpf(t, smoothstep(0.0, 1.0, t), 0.48)
	queue_redraw()
	return _elapsed >= _duration + 0.14


func progress() -> float:
	return _progress


func _draw() -> void:
	if not _map:
		return
	draw_texture_rect(_map, Rect2(Vector2.ZERO, size), false)
	var path: Curve2D = _paths.get(_preview)
	if path:
		_trace(path)
	for id in _stops:
		if marker(id).is_empty():
			continue
		var spot := _location(id).round()
		var closed := id != _here and id not in _reachable
		var tint := Ink.JADE if id == _here else (Ink.MUTED if closed else Color("fff2ab"))
		draw_circle(spot, 9.0, Color("36241e"))
		draw_circle(spot, 7.0, tint)
		if closed:
			draw_line(spot - Vector2(5, 0), spot + Vector2(5, 0), Ink.DEEP, 3.0)
		else:
			draw_circle(spot, 3.0, Color("7d3c2d"))
		if id == _preview:
			draw_arc(spot, 13.0, 0, TAU, 28, Color("ffe99a"), 2.0)
	_mount(_paths.get(_destination))


func _trace(path: Curve2D) -> void:
	var length := path.get_baked_length()
	var passed := length * _progress
	var spacing := maxi(8, roundi(size.x / 78.0))
	for d in range(5, floori(length), spacing):
		var point := path.sample_baked(d, true).round()
		draw_circle(point, 3.7, Color("553625c9"))
		draw_circle(point, 2.3, Ink.JADE if d <= passed else Color("fff2ab"))


func _mount(path: Curve2D) -> void:
	var feet := _location(_here)
	var distance := 0.0
	var riding := path != null and _progress < 1.0
	if path:
		var length := path.get_baked_length()
		distance = length * _progress
		feet = path.sample_baked(distance, true)
		# 以沿路相邻两段的实际切向辨朝向。近似斜向时保留上一个轴，避免弯道来回翻面。
		var look := clampf(size.x * 0.012, 6.0, 16.0)
		var heading := path.sample_baked(minf(length, distance + look)) - path.sample_baked(maxf(0.0, distance - look))
		var bearing: Vector2 = Grid.BEARINGS[_facing]
		if heading.dot(bearing) <= 0.0 or absf(heading.cross(bearing)) > heading.dot(bearing) * 1.18:
			_facing = Grid.facing(heading, _facing)
	if riding:
		_dust(path, distance)
	var side := clampf(size.x * 0.06, 44.0, 76.0)
	var phase := fposmod(distance / (side * 1.58), 1.0)
	var frame := floori(phase * HOOF.size()) if riding else 0
	var contact := Motion.animal_contact("horse", HOOF[frame], _facing)
	var west := _facing == Grid.Facing.WEST
	var horse: Texture2D = _horses[Grid.Facing.EAST if west else _facing][frame]
	draw_set_transform(feet.round(), 0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, side * 0.35, Color("412715ad"))
	draw_set_transform(feet.round(), 0, Vector2(-1 if west else 1, 1))
	draw_texture_rect(horse, Rect2(-side * 0.5, -side * contact, side, side), false)
	draw_set_transform(Vector2.ZERO)


func _dust(path: Curve2D, distance: float) -> void:
	for i in 6:
		var age := fposmod(distance + i * 9, 54.0)
		if age > distance:
			continue
		var point := path.sample_baked(distance - age, true) - Vector2(0, age * 0.24)
		draw_circle(point.round(), 2.2, Color(1.0, 0.9, 0.6, 0.78 * (1.0 - age / 54.0)))
