extends RefCounted
## 护送队伍直行，居民侧让，牲畜再避行人。遇到横穿的牛马时居民短暂放慢脚步。

const Grid = preload("res://world/grid.gd")
const Walker = preload("res://town/walker.gd")
const SAMPLE_INTERVAL := 0.13
const LOOK_AHEAD := Grid.TILE * 1.7
const LARGE := ["ox", "horse", "white_horse", "donkey", "goat"]

var _next := 0.0
var _clear: Callable
var _nearby: Array[Dictionary] = []


func _init(clear_segment: Callable = Callable()) -> void:
	_clear = clear_segment


func update(delta: float, actors: Dictionary, visible: Rect2, animals: Array[Dictionary],
		escorts: Array[Dictionary], player: Vector2) -> void:
	_next -= delta
	if _next > 0.0 or (animals.is_empty() and escorts.is_empty()):
		return
	_next = SAMPLE_INTERVAL
	_nearby.clear()
	var street := visible.grow(LOOK_AHEAD * 1.5)
	if not escorts.is_empty():
		_make_room(actors, escorts, animals, player, street)
	for animal in animals:
		if animal.moving and animal.species in LARGE and street.has_point(animal.pos):
			_nearby.append(animal)
	if _nearby.is_empty():
		return
	for person: Walker in actors.values():
		var actor := person.view
		if not actor.walking or not street.has_point(actor.pos) or person.profile.urgent:
			continue
		var direction: Vector2 = Grid.BEARINGS[actor.facing]
		for animal in _nearby:
			if _crosses(actor.pos, direction, animal):
				person.ease_for_traffic()
				break


func _crosses(origin: Vector2, direction: Vector2, animal: Dictionary) -> bool:
	var offset: Vector2 = animal.pos - origin
	var along := offset.dot(direction)
	if along < 10.0 or along > LOOK_AHEAD or absf(offset.cross(direction)) > 32.0:
		return false
	var motion: Vector2 = Grid.BEARINGS[animal.facing]
	# 同向走远、已经从身旁经过的牲口不需要让路。
	if motion.dot(direction) > 0.5 or offset.dot(motion) > 10.0:
		return false
	return not _clear.is_valid() or _clear.call(origin, animal.pos)


## 主角和护送队伍先行，居民就近侧让。每次只让一位起步，不对全图居民作两两检测。
func _make_room(actors: Dictionary, escorts: Array[Dictionary], animals: Array[Dictionary],
		player: Vector2, street: Rect2) -> void:
	var local: Array[Walker] = []
	var blocked := PackedVector2Array([player])
	var near := street.intersection(Rect2(player - Vector2(320, 320), Vector2(640, 640)))
	for person: Walker in actors.values():
		if near.has_point(person.view.pos):
			local.append(person)
			blocked.append(person.view.pos)
			if person.aside:
				blocked.append(person.reserved_side())
	for animal in animals:
		if near.has_point(animal.pos):
			blocked.append(animal.pos)
	for escort in escorts:
		blocked.append(escort.pos)
	for escort in escorts:
		if not near.has_point(escort.pos):
			continue
		for person in local:
			if not escort.walking and not person.view.walking:
				continue
			if not person.aside and not person.focused and _pass(person, escort, blocked):
				return


func _pass(person: Walker, escort: Dictionary, blocked: PackedVector2Array) -> bool:
	var heading: Vector2 = escort.get("heading", Grid.BEARINGS[escort.facing])
	var vehicle: bool = escort.vehicle
	var width := 36.0 if vehicle else 26.0
	var extent := 122.0 if vehicle else 88.0
	if not escort.walking:
		extent = 49.0 if vehicle else 20.0
	var foot: Vector2 = person.view.pos
	var offset: Vector2 = foot - escort.pos
	if offset.dot(heading) < -width or offset.dot(heading) > extent or absf(offset.cross(heading)) > width:
		return false
	if _clear.is_valid() and not _clear.call(foot, escort.pos):
		return false
	var side := heading.orthogonal()
	if side.dot(offset) < 0.0:
		side = -side
	for normal: Vector2 in [side, -side]:
		if normal == -side and offset.dot(heading) < width:
			continue
		var goal := foot + normal * maxf(13.0, width + 9.0 - offset.dot(normal))
		if _space(goal, foot, blocked) and person.stand_aside(goal):
			return true
	return false


static func _space(point: Vector2, origin: Vector2, blocked: PackedVector2Array) -> bool:
	for place in blocked:
		if origin != place and point.distance_squared_to(place) < 27.0 * 27.0:
			return false
	return true
