extends RefCounted
## 护送者的行程是一小段实际脚印。侧让只离开脚印半步，回原脚点后才继续走。
const Grid = preload("res://world/grid.gd")
const Footfall = preload("res://town/footfall.gd")
const Roster = preload("res://town/escort/roster.gd")
const Ground = preload("res://town/escort/clearance.gd")
const Trail = preload("res://town/escort/trail.gd")
const REJOIN := Grid.TILE * 3.5
const PRISON_REJOIN := Grid.TILE * 5.25

var slot: int
var view: Dictionary
var waiting := false
var _ground: Ground
var _trail: Trail
var _pace: float
var _side := Vector2.INF
var _hold := 0.0
var _stalled := 0.0


func _init(index: int, foot: Vector2, leader: Vector2, floor_plan: Ground) -> void:
	slot = index
	_ground = floor_plan
	_trail = Trail.new(foot)
	_trail.record(leader)
	var role := _ground.role(slot)
	_pace = role.pace
	view = {
		"id": "escort_" + role.id, "source_id": role.id, "name": role.name,
		"escort": true, "vehicle": false, "escort_slot": slot, "resident": role.fallback,
		"pos": foot, "facing": Grid.facing(leader - foot, Grid.Facing.SOUTH),
		"height": role.height, "phase": float(role.id.hash() % 1237) / 97.0,
		"stride": fposmod(float(index) * 0.39, 1.0), "walking": false,
		"manual": false, "speech": "", "line": ""
	}


## 女子在廷尉狱外等候。主角从同一门口折返时才续接，不能补一条横穿院墙的近路。
func record(player: Vector2) -> void:
	if player == _trail.tip:
		waiting = false
		return
	# 廷尉狱南门较宽，允许从门的另一边出来。仍须在同一侧且两点间全程可走。
	var limit := PRISON_REJOIN if _ground.outside_prison(slot) else REJOIN
	if not _ground.permitted(slot, player) or (waiting and _trail.tip.distance_to(player) > limit):
		waiting = true
		return
	if _ground.open(slot, _trail.tip, player):
		waiting = not _trail.record(player)
		return
	# Traveler 先横后纵，恰在墙角擦过时保留这一个真实折点。
	var corner := Vector2(player.x, _trail.tip.y)
	if not waiting and _ground.open(slot, _trail.tip, corner) and _ground.open(slot, corner, player):
		waiting = not (_trail.record(corner) and _trail.record(player))
	else:
		waiting = true


func advance(delta: float, rank: int, others: PackedVector2Array, motion: Vector2) -> void:
	view.walking = false
	var budget := minf(Footfall.MAX_STEP, _pace * delta)
	var at: Vector2 = view.pos
	if not _ground.safe(slot, at):
		return
	if _side.is_finite():
		_to_side(budget, others)
		return
	if _hold > 0.0:
		_hold = maxf(0.0, _hold - delta)
		return
	var distance := _trail.length - Roster.gap(slot) * (rank + 1)
	var blocked_post := distance <= 0.0 and not _ground.away_from_posts(_trail.head)
	var oncoming := _approaching(others[0], motion)
	if at != _trail.head:
		_rejoin(budget, distance, oncoming or blocked_post, others)
		return
	var step := _trail.step(minf(budget, distance))
	var blocked := not _clear(step, others)
	_stalled = _stalled + delta if blocked else 0.0
	if _yielding(oncoming, blocked_post, blocked, rank, others):
		_offer_space(motion if oncoming else step - at, others)
		if _side.is_finite():
			_to_side(budget, others)
		return
	if blocked or step == at or not _ground.open(slot, at, step):
		return
	Footfall.move(view, step)
	_trail.consume(step)


func _rejoin(budget: float, distance: float, hold: bool, others: PackedVector2Array) -> void:
	var at: Vector2 = view.pos
	if hold:
		Footfall.face(view, others[0])
		return
	var home := at.move_toward(_trail.head, budget)
	if _fits(_trail.head, others) and _clear(home, others) and _ground.open(slot, at, home):
		Footfall.move(view, home)
		return
	# 两人同时退让后，原处若仍有人，允许和脚印平行走一小步，不争同一格。
	# 侧向距离不能扩大，也不能跨拐角或隔着墙沿另一条街跟走。
	if distance < Ground.SPACE or waiting:
		return
	var step := _trail.step(budget)
	var side := at + (step - _trail.head)
	if not _clear(side, others) or not _ground.away_from_posts(side):
		return
	if not _ground.open(slot, at, side) or not _ground.open(slot, step, side):
		return
	if _ground.open(slot, _trail.head, step):
		Footfall.move(view, side)
		_trail.consume(step)


## 只用主角实际前后两帧的位移判断是否迎面折返，不给主角预设下一步。
func _approaching(player: Vector2, motion: Vector2) -> bool:
	if motion.is_zero_approx():
		return false
	var axis := motion.normalized()
	var offset := _trail.head - player
	var ahead := offset.dot(axis)
	if ahead <= 0.0 or ahead > Grid.TILE * 1.45 or absf(offset.cross(axis)) > Ground.SPACE:
		return false
	return _ground.open(slot, player, _trail.head)


func _yielding(oncoming: bool, blocked_post: bool, blocked: bool, rank: int,
		others: PackedVector2Array) -> bool:
	if oncoming or blocked_post:
		return true
	# 转弯时先收步，持续相阻才向一侧让。队尾先让，前后两人不会同时抢同一处。
	if blocked and _stalled > 0.30 - minf(rank * 0.07, 0.14):
		return true
	for foot in others:
		if _trail.head.distance_to(foot) < Ground.SPACE - 1.0:
			return true
	return false


func _clear(point: Vector2, others: PackedVector2Array) -> bool:
	var at: Vector2 = view.pos
	for foot in others:
		var distance := point.distance_squared_to(foot)
		if distance < Ground.SPACE * Ground.SPACE and distance < at.distance_squared_to(foot):
			return false
	return true


func _offer_space(motion: Vector2, others: PackedVector2Array) -> void:
	var heading := Grid.facing(motion, view.facing)
	var forward: Vector2 = Grid.BEARINGS[heading]
	var across := forward.orthogonal()
	if slot % 2 == 1:
		across = -across
	var directions := [across, -across, (across - forward).normalized(), (-across - forward).normalized()]
	for reach: float in [Ground.SPACE + 6.0, Ground.SPACE]:
		for normal: Vector2 in directions:
			var foot := _trail.head + normal * reach
			if not _ground.away_from_posts(foot) or not _ground.open(slot, _trail.head, foot):
				continue
			if _fits(foot, others):
				_side = foot
				return


func _fits(point: Vector2, others: PackedVector2Array) -> bool:
	for foot in others:
		if point.distance_to(foot) < Ground.SPACE:
			return false
	return true


func _to_side(budget: float, others: PackedVector2Array) -> void:
	var at: Vector2 = view.pos
	var next := at.move_toward(_side, budget)
	if not _clear(next, others) or not _ground.open(slot, at, next):
		_side = Vector2.INF
		return
	Footfall.move(view, next)
	if next == _side:
		_hold = 0.26
		_side = Vector2.INF


func reserved_spot() -> Vector2:
	return _side
