extends RefCounted
## 认出朝自己过来的街坊时，就近向路的一侧挪开。过路人不会引发全群惊逃。

const Grid = preload("res://world/grid.gd")
const Ground = preload("res://fauna/ground.gd")
const Flock = preload("res://fauna/flock.gd")
const Creature = preload("res://fauna/creature.gd")
const INTERVAL := 0.11
const BLOCK := Grid.TILE * 8.0
const LOOK_AHEAD := Grid.TILE * 1.8
const PADDING := 18.0

var _passers: Array[Dictionary] = []
var _next := 0.0
var _streets: Dictionary[Vector2i, Array] = {}
var _observing := false


## 只索引动物群的活动框。行人的归属每次由当前脚点计算，不留跨街后的旧位置。
func index_flocks(flocks: Array[Flock]) -> void:
	_streets.clear()
	for flock in flocks:
		var area := flock.street()
		var start := Vector2i((area.position / BLOCK).floor())
		var limit := Vector2i((area.end / BLOCK).ceil())
		for x in range(start.x, limit.x):
			for y in range(start.y, limit.y):
				var key := Vector2i(x, y)
				if not _streets.has(key):
					_streets[key] = []
				_streets[key].append(flock)


func _observe(person: Dictionary) -> void:
	var foot: Vector2 = person.pos
	var key := Vector2i((foot / BLOCK).floor())
	if _streets.has(key):
		for flock: Flock in _streets[key]:
			flock.observe(person)


func update(delta: float, player: Vector2, visible: Rect2, people: Array[Dictionary],
		flocks: Array[Flock], ground: Ground, escorts: Array[Dictionary] = []) -> void:
	var occupied := not people.is_empty() or not escorts.is_empty()
	if not occupied and not _observing:
		return
	_next -= delta
	if _next > 0.0 and occupied:
		return
	_observing = occupied
	_next = INTERVAL if occupied else 0.0
	_passers.clear()
	for flock in flocks:
		flock.clear_observation()
	if not occupied:
		return
	var street := visible.grow(LOOK_AHEAD * 1.5)
	# 让路时车队优先。觅食选点仍按街坊、随行人的原始顺序计算。
	for escort in escorts:
		if street.has_point(escort.pos):
			_passers.append(escort)
	var visitors := _passers.size()
	for person in people:
		_observe(person)
		if person.walking and street.has_point(person.pos):
			_passers.append(person)
	for i in visitors:
		_observe(_passers[i])
	if _passers.is_empty():
		return
	for flock in flocks:
		for animal in flock.members:
			if not street.has_point(animal.position) or not animal.can_step_aside(player):
				continue
			var passer := _nearest(animal, ground)
			if not passer.is_empty():
				_give_way(animal, passer, flock, ground, player)


func _nearest(animal: Creature, ground: Ground) -> Dictionary:
	var nearest := INF
	var chosen := {}
	for person in _passers:
		var direction := _bearing(person)
		var offset: Vector2 = animal.position - person.pos
		var forward := offset.dot(direction)
		var cart: bool = person.get("vehicle", false)
		var span: float = LOOK_AHEAD + (Grid.TILE if cart else 0.0)
		if not person.walking:
			span = Grid.TILE * (1.2 if cart else 0.5)
		if forward < (-Grid.TILE * 0.6 if cart else 0.0) or forward > span or forward >= nearest:
			continue
		if absf(direction.cross(offset)) > animal.radius + _padding(person):
			continue
		if not ground.clear_segment(animal.position, person.pos, 0.0):
			continue
		nearest = forward
		chosen = person
	return chosen


func _give_way(animal: Creature, passer: Dictionary, flock: Flock, ground: Ground, player: Vector2) -> void:
	var direction := _bearing(passer)
	var side := direction.orthogonal()
	var offset: Vector2 = animal.position - passer.pos
	if offset.dot(side) < 0.0:
		side = -side
	var margin := animal.radius + _padding(passer)
	var current_target: Vector2 = animal.destination() - passer.pos
	if current_target.dot(side) > margin + 4.0:
		return
	for normal: Vector2 in [side, -side]:
		# 已到脚边时不再从人面前抢穿到另一边。
		if normal == -side and offset.dot(direction) < margin:
			continue
		var distance := maxf(16.0, margin + 10.0 - offset.dot(normal))
		var goal := animal.position + normal * distance
		if goal.distance_to(player) >= animal.radius + 33.0 and _safe(animal, goal, flock, ground):
			animal.step_aside(goal)
			return


func _safe(animal: Creature, goal: Vector2, flock: Flock, ground: Ground) -> bool:
	var edge := Vector2.ONE * animal.radius
	if not flock.zone.has_point(Grid.cell(goal + edge)) or not flock.zone.has_point(Grid.cell(goal - edge)):
		return false
	for person in _passers:
		if goal.distance_to(person.pos) < animal.radius + _padding(person):
			return false
	for peer in flock.members:
		if peer == animal:
			continue
		var space := peer.radius + animal.radius + 5.0
		if peer.position.distance_to(goal) < space or peer.destination().distance_to(goal) < space:
			return false
	return ground.clear_segment(animal.position, goal, animal.radius)


static func _bearing(person: Dictionary) -> Vector2:
	return person.get("heading", Grid.BEARINGS[person.facing])


static func _padding(person: Dictionary) -> float:
	return PADDING + (Grid.TILE * 0.25 if person.get("vehicle", false) else 0.0)
