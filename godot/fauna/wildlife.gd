extends RefCounted
## 街景只读 animals。脚点保持世界逻辑坐标，渲染端与人物和建筑按同一投影深度排序。
## 活动路径与姿态只活在当前地图，不占碰撞格、不写存档、不注册剧情交互。

const Ground = preload("res://fauna/ground.gd")
const PublicSpace = preload("res://town/public_space.gd")
const Habitats = preload("res://fauna/habitats.gd")
const Flock = preload("res://fauna/flock.gd")
const Stable = preload("res://fauna/stable.gd")
const Creature = preload("res://fauna/creature.gd")
const Grid = preload("res://world/grid.gd")
const Road = preload("res://fauna/road.gd")
const STEP := 1.0 / 40.0
const PLAN_INTERVAL := 0.036

var animals: Array[Dictionary] = []

var _map_id := ""
var _state: Dictionary
var _ground: Ground
var _stable: Stable
var _road := Road.new()
var _neighbors: Array[Dictionary] = []
var _flocks: Array[Flock] = []
var _joined := {}
var _plan_in := 0.0
var _notice_in := 0.0
var _progress: int


func setup(map_id: String, state: Dictionary, stand: Callable, route: Callable,
		location: Dictionary = {}, can_stand: Callable = Callable(),
		clear_segment: Callable = Callable(), decor: Array[Rect2] = [],
		people: Array[Dictionary] = []) -> void:
	animals.clear()
	_flocks.clear()
	_joined.clear()
	_map_id = PublicSpace.schedule(map_id, state)
	_state = state
	_neighbors = people
	_stable = Stable.new(_map_id, location)
	_ground = Ground.new(stand, route, location, can_stand, clear_segment, _map_id, decor, _stable.pens)
	_road = Road.new()
	_plan_in = 0.0
	_notice_in = 0.0
	for habitat in Habitats.arrivals(_map_id):
		_populate(habitat)
	_stable.populate(_state.get("worldFlags", {}), _populate)
	_changes(true)


func _populate(habitat: Array) -> Flock:
	var key: String = habitat[0]
	if _joined.has(key):
		return null
	var season: String = _state.get("currentSeason", "T0")
	var traveler: Dictionary = _state.get("playerPos", {})
	var player := Vector2(traveler.get("x", 0), traveler.get("y", 0))
	var flock := Flock.new(_map_id + "_" + key, season, habitat[1], habitat[2], _ground, player, _neighbors)
	if flock.members.is_empty():
		return null
	_joined[key] = true
	_flocks.append(flock)
	for animal in flock.members:
		animals.append(animal.view)
	return flock


func tick(delta: float, player: Vector2, visible: Rect2, people: Array[Dictionary] = [],
		escorts: Array[Dictionary] = []) -> void:
	if delta <= 0.0:
		return
	var elapsed := minf(delta, 0.2)
	_notice_in -= elapsed
	if _notice_in <= 0.0:
		_changes()
		_notice_in = 0.25
	if _flocks.is_empty():
		return
	_road.update(elapsed, player, visible, people, _flocks, _ground, escorts)
	# 对低帧率作有限分步，最快的马每次移动不超过约 4.4 个逻辑像素。
	var steps := maxi(1, ceili(elapsed / STEP))
	for i in range(steps):
		for flock in _flocks:
			flock.tick(elapsed / steps, player)
	_plan_in -= elapsed
	_plan(player, visible)


func _plan(player: Vector2, visible: Rect2) -> void:
	# 每帧至多规划一条新路。遇到玩家时优先让路，普通觅食轮流申请。
	var first: Creature
	var group: Flock
	var best := -INF
	for flock in _flocks:
		for animal in flock.members:
			if not animal.waiting or (_plan_in > 0.0 and not animal.escaping):
				continue
			var score := animal.waited + (1.7 if visible.has_point(animal.position) else 0.0)
			if animal.escaping:
				score += 16.0 - minf(4.0, player.distance_to(animal.position) / 100.0)
			if score > best:
				best = score
				first = animal
				group = flock
	if first != null:
		group.assign(first, player)
		_plan_in = PLAN_INTERVAL


func _changes(first := false) -> void:
	var flags: Dictionary = _state.get("worldFlags", {})
	var progress := hash([flags, _state.get("openedChests", {})])
	if not first:
		if _progress == progress:
			return
		_ground.invalidate()
	_progress = progress
	var previous := _flocks.size()
	var released := _stable.update(flags)
	for event in Habitats.changes(_map_id):
		if flags.get(event[0], false):
			_populate(event[1])
	if first or released or _flocks.size() != previous:
		_road.index_flocks(_flocks)
	for event in Habitats.alarms(_map_id):
		var active: bool = flags.get(event[0], false) and not flags.get(event[1], false)
		_alarm(event[0], active, Grid.middle(event[2]), event[3])
	if _map_id == "guangzong_camp":
		var fire: bool = flags.get("FLAG_T1_GRANARY_FIRE", false) and not flags.get("FLAG_T1_MOHENG_JOINED", false)
		var night: bool = flags.get("FLAG_T1_NIGHT_ALERT", false) and not flags.get("FLAG_T1_BOSS_WON", false)
		_alarm("west", fire, Grid.at(25, 33))
		_alarm("east", night, Grid.at(71, 36))


func _alarm(key: String, active: bool, source: Vector2, reach := 14) -> void:
	# 由各群记录已经响应的动静，新到场的驮队也能接到仍在持续的警情。
	for flock in _flocks:
		flock.alarm(key, active, source, reach * Grid.TILE)
