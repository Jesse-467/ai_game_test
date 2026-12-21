extends RefCounted
## 只为停留点分配间距，路人本身不构成地图碰撞。
## 优先安排所有人的初始位置，再安排工作和歇脚点，避免抢占同伴的出场位置。

const Cast = preload("res://town/cast.gd")
const Grid = preload("res://world/grid.gd")
const PublicSpace = preload("res://town/public_space.gd")
const Foreground = preload("res://town/foreground.gd")
## 斜俯视压缩南北间距，人物同列时多让一段身位。只在初次排班时使用。
const PLAYER_SPACE := Vector2(1.5, 2.4) * Grid.TILE
const PASSAGES := {
	"zhuojun_inn": [Vector2i(47, 35)],
	"changshan_village": [Vector2i(47, 12), Vector2i(47, 36), Vector2i(47, 60)],
	"guangzong_camp": [Vector2i(47, 35)]
}

var _stand: Callable
var _can_stand: Callable
var _cache: Dictionary = {}
var _occupied: Dictionary = {}
var _stops: Dictionary = {}
var _arrival := Vector2.INF
var _foreground: Foreground
var passages: Dictionary
var space: PublicSpace


func _init(map_id: String, stand: Callable, location: Dictionary, can_stand: Callable = Callable(),
		decor: Array[Rect2] = []) -> void:
	_stand = stand
	_can_stand = can_stand
	_foreground = Foreground.new(decor)
	space = PublicSpace.new(map_id, location)
	# 直接采用蓝图中的全部剧情站点，包括下一阶段才会出现的角色。
	for npc in location.get("npcs", []):
		_reserve(Vector2i(npc.x, npc.y), 2)
	if location.has("spawn"):
		_reserve(Vector2i(location.spawn.x, location.spawn.y), 2)
	for tile in PASSAGES.get(map_id, []):
		_reserve(tile, 2)
	for tile in PublicSpace.THRESHOLDS.get(map_id, []):
		_reserve(tile, 1)
	passages = _occupied.duplicate()


func plan(cast: Cast) -> Dictionary:
	# 读档、穿门与地区漫游的实际落点可能不同于主线出生格。紧凑排班也不能覆盖玩家。
	var player: Dictionary = cast.state.get("playerPos", {})
	if player.has("x") and player.has("y"):
		_arrival = Vector2(player.x, player.y)
	var paths: Dictionary = {}
	var areas: Dictionary = {}
	var stations := 0
	for person in cast.members:
		paths[person.id] = []
		areas[person.id] = space.circuit(person.places)
		stations = maxi(stations, person.places.size())
		if not person.places.is_empty():
			_assign(paths[person.id], person.places[0], areas[person.id])
	if not space.limited:
		# 保留涿郡、常山、广宗旧街逐人的站位顺序。
		for person in cast.members:
			for i in range(1, person.places.size()):
				_assign(paths[person.id], person.places[i], areas[person.id])
		return paths
	# 所有人先落实第一站，再轮流占第二、三站。小茶肆不会让靠桌的先用完其余空地。
	for i in range(1, stations):
		for person in cast.members:
			if i < person.places.size():
				_assign(paths[person.id], person.places[i], areas[person.id])
	# 狭窄厅堂允许人邻格停留，但不共用脚点，也不占门道与剧情预留格。
	for person in cast.members:
		var stops: Array = paths[person.id]
		if stops.is_empty():
			continue
		for i in range(stops.size(), person.places.size()):
			_assign(stops, person.places[i], areas[person.id], true)
		if stops.size() == 1 and person.places.size() >= 2:
			_assign(stops, Grid.cell(stops.front()), areas[person.id], true)
	return paths


func _assign(stops: Array, tile: Vector2i, area: Rect2i, compact := false) -> void:
	var stop := _place(tile, area, compact)
	if stop.is_finite():
		stops.append(stop)


func _place(tile: Vector2i, area: Rect2i, compact := false) -> Vector2:
	# 沿菱形边缘由近及远查找，拥挤区域也不会优先占用剧情点。
	var horizon := PublicSpace.CIRCUIT_MARGIN + 1 if space.limited else Grid.SIZE.x + Grid.SIZE.y
	var blocked := passages if compact else _occupied
	for radius in range(horizon):
		for dx in range(-radius, radius + 1):
			var reach := radius - absi(dx)
			for dy in ([reach] if reach == 0 else [reach, -reach]):
				var probe := tile + Vector2i(dx, dy)
				if not area.has_point(probe) or blocked.has(probe) or _stops.has(probe) or not space.allows(probe):
					continue
				var point := _at(probe)
				if point.is_finite() and _away_from_player(point) and not _foreground.covers(point):
					_stops[probe] = true
					_reserve(probe, 1)
					return point
	# 所有候选都不可用时略过这一站，不能把墙内的原始站点重新当作兜底坐标。
	return Vector2.INF


func _away_from_player(point: Vector2) -> bool:
	return not _arrival.is_finite() or ((point - _arrival) / PLAYER_SPACE).length_squared() >= 1.0


func _at(tile: Vector2i) -> Vector2:
	if not _cache.has(tile):
		var point: Vector2 = _stand.call(tile)
		# stand 可能将障碍格映射到墙另一侧。由本层的逐圈搜索决定落点，
		# 并检查所在格与整个脚掌，不能把移动后的格子当成原请求所在格。
		var valid := point.is_finite() and Grid.cell(point) == tile
		if valid and _can_stand.is_valid():
			valid = _can_stand.call(point)
		_cache[tile] = point if valid else Vector2.INF
	return _cache[tile]


func _reserve(tile: Vector2i, radius: int) -> void:
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			_occupied[tile + Vector2i(dx, dy)] = true
