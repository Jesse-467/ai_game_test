extends RefCounted
## 居民按停留点循环。每条动线首次走到时再寻路，之后复用该段路径。
## 对话或迎客仅暂停游程，恢复时从原有路段继续，不切格或瞬移。

const Resident = preload("res://town/resident.gd")
const Grid = preload("res://world/grid.gd")
const PublicSpace = preload("res://town/public_space.gd")
const Footpath = preload("res://town/footpath.gd")
const Footfall = preload("res://town/footfall.gd")
const GREET_RANGE := 84.0
const LEAVE_RANGE := 146.0

var profile: Resident
var view: Dictionary
var needs_path := false
var focused := false
var last_voice := -60.0
var aside: bool:
	get: return _edge_spot.is_finite()

var _stops: PackedVector2Array
var _legs: Dictionary = {}
var _from := 0
var _to := 1
var _path := PackedVector2Array()
var _cursor := 0
var _speed: float
var _wait: float
var _pause := 0.0
var _near := false
var _yield_for := 0.0
var _yield_reset := 0.0
var _edge_spot := Vector2.INF
var _leave_from := Vector2.INF
var _linger := 0.0
var _returning := false
var _rng: RandomNumberGenerator
var _passages: Dictionary
var _can_stand: Callable
var _clear_segment: Callable
var _space: PublicSpace
var _circuit := Grid.BOUNDS


func _init(person: Resident, positions: Array, random: RandomNumberGenerator, passages: Dictionary,
		can_stand: Callable = Callable(), clear_segment: Callable = Callable(), space: PublicSpace = null) -> void:
	profile = person
	_stops = PackedVector2Array(positions)
	_rng = random
	_passages = passages
	_can_stand = can_stand
	_clear_segment = clear_segment
	_space = space
	if _space:
		_circuit = _space.circuit(person.places)
	_from = _first_station()
	_to = _next_station(_from)
	_speed = person.speed() * _rng.randf_range(0.9, 1.1)
	_wait = _rng.randf_range(0.1, person.rest() + 1.0)
	view = {
		"id": person.id, "name": person.name, "title": person.title, "sprite": person.sprite,
		"zone": person.zone, "resident": person.sprite, "pos": _stops[_from],
		"facing": Grid.Facing.EAST if person.opens else Grid.Facing.WEST,
		"stride": 0.0, "phase": float(person.id.hash() % 1237) / 97.0,
		"walking": false, "speech": "", "line": person.line
	}


func same_response(person: Resident) -> bool:
	return profile.urgent == person.urgent and profile.shelter == person.shelter \
			and profile.callout == person.callout and profile.line == person.line \
			and profile.exchange == person.exchange and profile.opens == person.opens \
			and profile.alternate == person.alternate


func update_story(person: Resident) -> void:
	var divert := person.shelter != profile.shelter
	if (person.urgent and not profile.urgent) or divert:
		_wait = minf(_wait, 0.4)
	if person.urgent and not profile.urgent and person.callout != profile.callout:
		last_voice = -60.0
	_pause = 0.0
	profile = person
	view.line = person.line
	view.speech = ""
	if divert and _stops.size() > 1:
		# 受惊时不再折回暴露的摊位，从当前脚点转向后两处照应点。只切换目标，不瞬移。
		_path = PackedVector2Array()
		needs_path = false
		view.walking = false
		_to = _first_station()
		if _stops[_to] == view.pos:
			_to = _next_station(_to)


func _first_station() -> int:
	if not profile.shelter or _stops.size() <= 1:
		return 0
	# 狭窄院落若仅余一处避险位，就原地等候，不折返最先的街面。
	return maxi(1, _stops.size() - 2)


func _next_station(at: int) -> int:
	var first := _first_station()
	return at + 1 if at >= first and at + 1 < _stops.size() else first


## 行走时即使经过剧情站点外沿，也不在头顶提示与关键入口前驻足闲聊。
func can_talk() -> bool:
	return not focused and not aside and not _passages.has(Grid.cell(view.pos))


func attend(seconds: float, focus: Vector2) -> void:
	_pause = maxf(_pause, seconds)
	view.walking = false
	_face(focus)


## 行人永不因动物而停下或放弃路线，缩一步之后有一段稳定直行时间。
func ease_for_traffic() -> void:
	if _yield_reset <= 0.0 and _pause <= 0.0 and not focused:
		_yield_for = 0.36
		_yield_reset = 1.55


func reserved_side() -> Vector2:
	return _edge_spot


## 暂离当前行程半步。保留原脚点和路线游标，真正走回原处后才继续巡游。
func stand_aside(spot: Vector2) -> bool:
	if aside or focused or _yield_reset > 0.0 or _passages.has(Grid.cell(spot)):
		return false
	var foot: Vector2 = view.pos
	if not _edge_open(foot, spot) or not _edge_open(spot, foot):
		return false
	_edge_spot = spot
	_leave_from = foot
	_linger = 0.72
	_returning = false
	_pause = 0.0
	_near = true
	return true


func _aside_step(delta: float) -> void:
	var at: Vector2 = view.pos
	if at == _edge_spot and not _returning:
		_linger -= delta
		view.walking = false
		if _linger > 0.0:
			return
		_returning = true
	var goal := _leave_from if _returning else _edge_spot
	var next := at.move_toward(goal, minf(Footfall.MAX_STEP, delta * 82.0))
	if not _edge_open(at, next):
		# 动态门禁改变了可行区域，留在原地，从此刻的合法脚点重新接续日程。
		_edge_spot = Vector2.INF
		_path = PackedVector2Array()
		needs_path = true
		view.walking = false
		return
	Footfall.move(view, next)
	if _returning and next == _leave_from:
		_edge_spot = Vector2.INF
		_yield_reset = 1.10


func step(delta: float, player: Vector2) -> void:
	_yield_for = maxf(0.0, _yield_for - delta)
	_yield_reset = maxf(0.0, _yield_reset - delta)
	if focused:
		view.walking = false
		_face(player)
		return
	if aside:
		_aside_step(delta)
		return
	var at: Vector2 = view.pos
	var distance := at.distance_squared_to(player)
	if not _near and distance < GREET_RANGE * GREET_RANGE:
		_near = not _clear_segment.is_valid() or _clear_segment.call(at, player)
		if _near and not profile.urgent and _pause <= 0.0 and distance > 22.0 * 22.0 and can_talk():
			attend(2.2, player)
	elif distance > LEAVE_RANGE * LEAVE_RANGE:
		_near = false
	if _pause > 0.0:
		_pause -= delta
		return
	if not _path.is_empty():
		_walk(delta)
		return
	if _stops.size() < 2 or needs_path:
		return
	if _from == _to and at == _stops[_to]:
		return
	_wait -= delta * (3.5 if profile.urgent else 1.0)
	if _wait <= 0.0:
		var edge := Vector2i(_from, _to)
		var cached: PackedVector2Array = _legs.get(edge, PackedVector2Array())
		if _valid_leg(cached, at, _stops[_to]):
			_begin(cached)
		else:
			_legs.erase(edge)
			needs_path = true


func plan(route: Callable) -> void:
	needs_path = false
	var start: Vector2 = view.pos
	var goal := _stops[_to]
	if not _walkable(start) or not _walkable(goal):
		_skip_stop()
		return
	if start == goal:
		_arrive()
		return
	var path := _route_between(start, goal, route)
	if not _valid_leg(path, start, goal):
		_skip_stop()
		return
	# 半途遇阻后的路线只适用于当前脚点，不能覆盖完整的站间缓存。
	if start == _stops[_from]:
		_legs[Vector2i(_from, _to)] = path
		if _stops.size() == 2:
			var back := path.duplicate()
			back.reverse()
			if _valid_leg(back, goal, start):
				_legs[Vector2i(_to, _from)] = back
	_begin(path)


func _route_between(start: Vector2, goal: Vector2, route: Callable) -> PackedVector2Array:
	# 导航可能省略首格。缓存统一包含真实起点与终点，按正反两个方向分别检查。
	var waypoints: PackedVector2Array = route.call(start, goal)
	if waypoints.is_empty() or waypoints[-1] != goal:
		return PackedVector2Array()
	var path := PackedVector2Array([start])
	for point in waypoints:
		if point != path[-1]:
			path.append(point)
	if _space and _space.limited:
		return Footpath.align(path, _circuit, _walkable, _edge_open)
	return path


func _walkable(at: Vector2) -> bool:
	if not at.is_finite() or not _circuit.has_point(Grid.cell(at)):
		return false
	if _space and not _space.fits(at, _circuit):
		return false
	return not _can_stand.is_valid() or _can_stand.call(at)


func _edge_open(start: Vector2, end: Vector2) -> bool:
	if not end.is_finite() or not _circuit.has_point(Grid.cell(end)):
		return false
	if _space and not _space.covers(start, end, _circuit):
		return false
	# 两种整段查询都包含终点。起步处仍由行走、换站或复用路线的一方单独核对。
	if _clear_segment.is_valid():
		return _clear_segment.call(start, end)
	return not _can_stand.is_valid() or _can_stand.call(end)


func _valid_leg(path: PackedVector2Array, start: Vector2, goal: Vector2) -> bool:
	if path.size() < 2 or path[0] != start or path[-1] != goal or not _walkable(start):
		return false
	for i in range(1, path.size()):
		if not _edge_open(path[i - 1], path[i]):
			return false
	return true


func _skip_stop() -> void:
	_to = _next_station(_to)
	# 两站往返时若在途中断路，允许循新路线返回上一站，不能一直在墙角等终点开放。
	if _to == _from and view.pos == _stops[_from]:
		_to = _next_station(_to)
	_wait = _rng.randf_range(8.0, 13.0)
	view.walking = false


func _begin(path: PackedVector2Array) -> void:
	_path = path
	_cursor = 1


func _walk(delta: float) -> void:
	# 每帧最多走到当前折点。禁止跨过一个拐角再直接把帧末位置画到墙另一侧。
	var pace := 1.55 if profile.urgent else lerpf(1.0, 0.52, smoothstep(0.0, 0.25, _yield_for))
	var budget := minf(Footfall.MAX_STEP, delta * _speed * pace)
	var at: Vector2 = view.pos
	var goal := _path[_cursor]
	var next := at.move_toward(goal, budget)
	if not _walkable(at) or not _edge_open(at, next):
		# 途中遇到新障碍时留在最后确认的脚点，下一次调度从这里重新申请路线。
		_legs.erase(Vector2i(_from, _to))
		_legs.erase(Vector2i(_to, _from))
		_path = PackedVector2Array()
		view.walking = false
		needs_path = true
		return
	Footfall.move(view, next)
	if next == goal:
		_cursor += 1
	if _cursor == _path.size():
		_arrive()


func _arrive() -> void:
	_from = _to
	_to = _next_station(_from)
	_path = PackedVector2Array()
	view.walking = false
	_wait = profile.rest() * _rng.randf_range(0.72, 1.35)
	if _from == 0:
		_wait += 1.8


func _face(target: Vector2) -> void:
	Footfall.face(view, target)
