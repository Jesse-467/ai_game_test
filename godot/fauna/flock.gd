extends RefCounted
## 同群共享一块缓慢变化的觅食地，每只动物独立选点。遇人惊动时按距离先后响应。

const Grid = preload("res://world/grid.gd")
const Ground = preload("res://fauna/ground.gd")
const Creature = preload("res://fauna/creature.gd")
const Species = preload("res://fauna/species.gd")
const SOCIAL_RANGE := 132.0
const DESTINATIONS := 14

var members: Array[Creature] = []
var zone: Rect2i:
	set(bounds):
		zone = bounds
		_street = Grid.bounds(zone).grow(Grid.TILE * 3.0)
var _ground: Ground
var _cells: Array[Vector2i]
var _rng := RandomNumberGenerator.new()
var _feeding := Vector2.ZERO
var _shift_in := 0.0
var _alarms: Dictionary = {}
var _street: Rect2
var _nearby := PackedVector2Array()


func _init(herd_id: String, season: String, bounds: Rect2i, kinds: Array, ground: Ground,
		player: Vector2, people: Array[Dictionary] = []) -> void:
	_ground = ground
	zone = bounds
	for person in people:
		observe(person)
	_rng.seed = hash([herd_id, season])
	_cells = _ground.meadow(zone)
	if _cells.is_empty():
		return
	_shift_patch()
	for i in range(kinds.size()):
		var kind: String = kinds[i]
		var start := _arrival(Species.traits(kind).foot, player)
		if start != Vector2.INF:
			var id := "animal_%s_%d" % [herd_id, i]
			members.append(Creature.new(id, kind, start, season))


func _shift_patch() -> void:
	_feeding = Grid.middle(_cells[_rng.randi_range(0, _cells.size() - 1)])
	_shift_in = _rng.randf_range(7.0, 14.0)


func street() -> Rect2:
	return _street


func clear_observation() -> void:
	_nearby.clear()


## 街区只用于筛选。本群仍按自己的实际活动范围辨认附近脚点。
func observe(person: Dictionary) -> void:
	if not _street.has_point(person.pos):
		return
	_nearby.append(person.pos)
	if person.get("vehicle", false):
		_nearby.append(person.pos + person.heading * Grid.TILE * 0.86)


func _over_people(at: Vector2, radius: float) -> float:
	var amount := 0.0
	for foot in _nearby:
		if at.distance_squared_to(foot) < (radius + 15.0) ** 2:
			return INF
		amount += maxf(_overlap(at, foot, radius + 12.0), _behind_person(at, foot, radius))
	return amount


## 俯视时人后两格的小鸭会只露头顶。落脚和觅食尽量往两侧错开，仍允许经过与受惊逃开。
static func _behind_person(at: Vector2, foot: Vector2, radius: float) -> float:
	var delta := foot - at
	if delta.y <= 0.0 or delta.y >= Grid.TILE * 2.75:
		return 0.0
	var width := Grid.TILE * 0.65 + radius
	var across := maxf(0.0, 1.0 - absf(delta.x) / width)
	return across * (1.0 - smoothstep(Grid.TILE * 2.0, Grid.TILE * 2.75, delta.y))


func _arrival(radius: float, player: Vector2) -> Vector2:
	var best := Vector2.INF
	var highest := -INF
	for cell in _cells:
		var at := Grid.middle(cell)
		if not _ground.fits(at, radius) or _ground.foreground.covers(at):
			continue
		# 小厩里可能没有远处空地。即使所有候选都靠近存档落脚点，也不能占用主角脚掌。
		var distance := player.distance_to(at)
		if distance < radius + 15.0:
			continue
		var score := -at.distance_to(_feeding) * 0.36 + _rng.randf_range(0.0, 41.0)
		score -= _over_people(at, radius) * 220.0
		if distance < 75.0:
			score -= 250.0 + (75.0 - distance) * 3.0
		else:
			score -= _behind_person(at, player, radius) * 220.0
		for peer in members:
			var balance := _spacing(at, peer.position, radius + peer.radius)
			if balance < 0.0:
				score = -INF
				break
			score += minf(34, balance) * 0.37
			score -= _overlap(at, peer.position, radius + peer.radius) * 165.0
		if score > highest:
			highest = score
			best = at
	return best


## 仅比较逻辑脚点。相机高度与缩放不会改变觅食间距。
static func _spacing(a: Vector2, b: Vector2, minimum: float) -> float:
	return a.distance_to(b) - minimum


## 正北斜俯视时，前后相邻两匹驮畜的脚点虽不相交，身形却可能完全叠住。
## 优先左右错开，并给前后方向多留一点空隙。狭处仍能通过，不改变蹄爪碰撞半径。
static func _overlap(a: Vector2, b: Vector2, feet: float) -> float:
	var span := feet + 6.0
	var gap := (a - b).abs()
	return maxf(0.0, 1.0 - gap.x / (2.0 * span)) * maxf(0.0, 1.0 - gap.y / (3.25 * span))


func tick(delta: float, player: Vector2) -> void:
	if members.is_empty():
		return
	_shift_in -= delta
	if _shift_in <= 0.0:
		_shift_patch()
	_watch(player)
	for animal in members:
		animal.tick(delta, player, members, _ground, zone)


func _watch(player: Vector2) -> void:
	for animal in members:
		var distance := animal.position.distance_squared_to(player)
		if distance >= animal.caution * animal.caution or not animal.alertable():
			continue
		if not _ground.clear_segment(animal.position, player, 0.0):
			continue
		if not animal.startled(player, animal.rng.randf_range(0.02, 0.10)):
			continue
		# 视线被墙挡住时，隔壁院落不会跟着整群跳起。
		for other in members:
			if other == animal or not other.alertable():
				continue
			var gap := animal.position.distance_to(other.position)
			if gap <= SOCIAL_RANGE and _ground.clear_segment(animal.position, other.position, 0.0):
				other.startled(player, gap / 490.0 + other.rng.randf_range(0.02, 0.16))


func alarm(key: String, active: bool, source: Vector2, reach: float) -> void:
	if not active:
		_alarms.erase(key)
		return
	if _alarms.has(key):
		return
	for animal in members:
		var gap := animal.position.distance_to(source)
		if gap < reach:
			_alarms[key] = {"source": source, "range": reach}
			animal.startled(source, 0.05 + gap / 730.0 + animal.rng.randf_range(0.0, 0.24))


## 放开缰绳时仅更换目标地与允许奔驰的范围。下一步仍经原寻路队列与逐段脚点检查。
func scatter(refuge: Rect2i, source: Vector2) -> void:
	var clear := _ground.meadow(refuge)
	if clear.is_empty():
		return
	zone = zone.merge(refuge)
	_cells = clear
	_shift_patch()
	for animal in members:
		animal.startled(source, animal.rng.randf_range(0.06, 0.26), true)


func assign(animal: Creature, player: Vector2) -> void:
	# 打散候选点，只尝试评分最优的一处，避免密集调用寻路器。
	var best := Vector2.INF
	var quality := -INF
	var distance := animal.distance_goal()
	var count := mini(DESTINATIONS, _cells.size())
	var start := animal.rng.randi_range(0, _cells.size() - 1)
	for i in range(count):
		var index := (start + floori(i * _cells.size() / float(count))) % _cells.size()
		var at := _jitter(_cells[index], animal)
		var score := _desirability(animal, at, player, distance)
		if score > quality:
			quality = score
			best = at
	if best == Vector2.INF:
		animal.depart(PackedVector2Array())
		return
	var path := _ground.trail(animal.position, best, zone, animal.radius)
	animal.depart(path)


func _jitter(cell: Vector2i, animal: Creature) -> Vector2:
	var span := 18.0 - animal.radius
	return Grid.middle(cell) + Vector2(animal.rng.randf_range(-span, span),
			animal.rng.randf_range(-span, span))


func _desirability(animal: Creature, at: Vector2, player: Vector2, wanted: float) -> float:
	var length := at.distance_to(animal.position)
	if length < 13.0:
		return -INF
	var score := -absf(length - wanted) * 0.72 + animal.rng.randf_range(-9.0, 9.0)
	if animal.escaping:
		var away := at.distance_to(animal.scare_at) - animal.position.distance_to(animal.scare_at)
		if away <= 6.0:
			return -INF
		score += minf(away, wanted) * 1.4
	else:
		score -= at.distance_to(_feeding) * animal.traits.reach
		if _ground.foreground.covers(at):
			score -= 120.0
		score -= _over_people(at, animal.radius) * 85.0
		if at.distance_to(player) < animal.caution:
			score -= 180.0
		else:
			score -= _behind_person(at, player, animal.radius) * 85.0
		# 第一声惊动后仍留在自己的活动框内，警情解除前偏向较远的一头。
		for alarm_id in _alarms:
			var hazard: Dictionary = _alarms[alarm_id]
			score -= maxf(0.0, hazard.range - at.distance_to(hazard.source)) * 0.68
	for peer in members:
		if peer == animal:
			continue
		var gap := _spacing(at, peer.destination(), animal.radius + peer.radius + 6)
		if gap < 0.0:
			return -INF
		score -= maxf(16.0 - gap, 0.0) * 2.0
		if not animal.escaping:
			score -= _overlap(at, peer.destination(), animal.radius + peer.radius) * 65.0
	return score
