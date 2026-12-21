extends RefCounted
## 长社药车与酸枣粮车共用。轮轴跟随脚印，前辕朝向更靠前的一段，
## 不持有交付坐标，不会控制玩家、交付货物或改变通行许可。
const Grid = preload("res://world/grid.gd")
const Navigation = preload("res://world/navigation.gd")
const Trail = preload("res://town/escort/trail.gd")
const Ground = preload("res://town/escort/cart_ground.gd")
const Cargo = preload("res://town/escort/cargo.gd")
const GAP := Grid.TILE * 1.60
const REVERSE := Grid.TILE * 0.44
const YIELD := Grid.TILE * 0.93
const SPEED := 198.0
const TURN_RATE := 6.4
const RESET_DELAY := 0.18

var view: Dictionary = {}
var _ground: Ground
var _order: Dictionary
var _origin := Vector2.INF
var _trail: Trail
var _parking := Vector2.INF
var _retry := 0.0
var _settled := false


func _init(location: Dictionary, navigation: Navigation, order: Dictionary) -> void:
	_order = order
	_ground = Ground.new(navigation)
	for item in location.get("npcs", []):
		if item.id == _order.origin:
			_origin = Grid.at(item.x, item.y)
			break


func reset() -> void:
	view = {}
	_trail = null
	_retry = 0.0
	_parking = Vector2.INF
	_settled = false


func tick(state: Dictionary, delta: float, player: Vector2, motion: Vector2, live: bool,
		standing: PackedVector2Array, residents: Array[Dictionary], animals: Array[Dictionary]) -> void:
	if not Cargo.active(_order, state):
		if not view.is_empty():
			reset()
		return
	if view.is_empty():
		_retry -= delta
		if _retry <= 0.0:
			var occupied := _neighbors(player, standing, residents, animals)
			_arrive(player, state.get("playerPos", {}).get("facing", Grid.Facing.SOUTH), live, occupied)
			_retry = RESET_DELAY
		return
	view.walking = false
	if _settled and motion.is_zero_approx():
		return
	_settled = false
	_trace(player)
	_drive(minf(delta, 0.05), player, motion)


## 当场装车尽量沿用原仓位。续读只在玩家这一侧找落脚点，车斗、辕头、连接线均须畅通。
func _arrive(player: Vector2, facing: int, live: bool, occupied: PackedVector2Array) -> void:
	var rear: Vector2 = -Grid.BEARINGS[facing]
	var side := rear.orthogonal()
	var options := PackedVector2Array()
	if live and _origin.distance_to(player) <= Grid.TILE * 2.0 and player != _origin:
		options.append(player.direction_to(_origin))
	options.append_array(PackedVector2Array([rear, side, -side, -rear, (rear + side).normalized(),
			(rear - side).normalized(), (side - rear).normalized(), (-rear - side).normalized()]))
	for offset in options:
		var anchor := _ground.fit(player + offset * GAP, -offset)
		if not anchor.is_finite() or anchor.distance_to(player) < Ground.HITCH + Grid.TILE * 0.27:
			continue
		var forward := anchor.direction_to(player)
		if not Ground.space_for_cart(anchor, forward, occupied):
			continue
		if not _ground.open(anchor, player) or _ground.fit(anchor, forward) != anchor:
			continue
		_trail = Trail.new(anchor)
		_trail.record(player)
		view = {
			"id": "escort_" + _order.id, "source_id": _order.id, "name": _order.name,
			"cargo": _order.cargo,
			"escort": true, "vehicle": true, "manual": false, "speech": "", "line": "",
			"pos": anchor, "heading": forward, "facing": Grid.facing(forward, facing),
			"walking": false, "travel": 0.0, "turn": 0.0
		}
		return


## 装车与续读只需检查辕头和车斗可能扫到的范围。行进中不让街坊变成车队的新路障。
static func _neighbors(player: Vector2, standing: PackedVector2Array, residents: Array[Dictionary],
		animals: Array[Dictionary]) -> PackedVector2Array:
	var nearby := PackedVector2Array()
	const REACH := GAP + Ground.MAX_ADJUST + Ground.HITCH + Grid.TILE
	for person in standing:
		if person.distance_squared_to(player) < REACH * REACH:
			nearby.append(person)
	for group in [residents, animals]:
		for actor in group:
			if player.distance_squared_to(actor.pos) < REACH * REACH:
				nearby.append(actor.pos)
	return nearby


func _trace(player: Vector2) -> void:
	if player == _trail.tip:
		return
	# 主角贴墙斜行时先横后纵，保留那一帧的真实转角，不用斜线切入墙角。
	if _ground.open(_trail.tip, player):
		_trail.record(player)
		return
	var corner := Vector2(player.x, _trail.tip.y)
	if _ground.open(_trail.tip, corner) and _ground.open(corner, player):
		_trail.record(corner)
		_trail.record(player)


func _drive(delta: float, player: Vector2, motion: Vector2) -> void:
	var axle: Vector2 = view.pos
	var forward: Vector2 = view.heading
	var remaining := _trail.length - GAP
	var budget := SPEED * delta
	if _maneuver(player, motion, remaining, budget, delta):
		return
	if remaining <= 0.01:
		_settled = true
		return
	var step := _trail.step(minf(remaining, budget))
	var nose := _trail.sample(GAP + step.distance_to(_trail.head))
	var aim := axle.direction_to(nose)
	if aim.is_zero_approx():
		aim = _trail.head.direction_to(step)
	# 转角先顺着前辕，空间不足时试较短的前视段或当前朝向，不移到墙后追赶。
	var clear := _roll(step, aim, budget, delta)
	if not clear:
		clear = _roll(step, _trail.head.direction_to(nose), budget, delta * 0.5)
	if not clear:
		clear = _roll(step, axle.direction_to(_trail.sample(Ground.HALF)), budget, delta)
	if not clear:
		clear = _roll(step, forward, budget, delta)
	if clear and step.distance_to(view.pos) <= Ground.MAX_ADJUST and _ground.open(step, view.pos):
		# 紧贴墙脚的连续几个脚印可能投到同一合法位置。允许沿这段收线，轮程仍只取实际位移。
		_trail.consume(step)
	elif not clear:
		# 轮轴暂未过弯时先收辕转向。原脚印保留，不能跳过拐角。
		_roll(_trail.head, aim, budget, delta)


## 短距离折返时倒车。若迎面而来，留出半边通道，待主角走过后从同一段脚印续接。
func _maneuver(player: Vector2, motion: Vector2, remaining: float, budget: float, delta: float) -> bool:
	var axle: Vector2 = view.pos
	var forward: Vector2 = view.heading
	if remaining >= 0.0:
		_parking = Vector2.INF
		return false
	if _parking.is_finite():
		var turn: float = view.turn
		if not _roll(_parking, _parking.direction_to(player), budget, delta):
			_parking = Vector2.INF
		elif not view.walking and is_equal_approx(turn, view.turn):
			_settled = true
		return true
	if motion.dot(forward) >= 0.0 or (player - axle).dot(forward) < 0.0:
		return false
	if remaining < -REVERSE:
		for side in [forward.orthogonal(), -forward.orthogonal()]:
			var target: Vector2 = _trail.head + side * YIELD
			var position := _ground.fit(target, target.direction_to(player))
			if position.is_finite() and _ground.open(_trail.head, position) \
					and _roll(position, position.direction_to(player), budget, delta):
				_parking = position
				return true
	_roll(_trail.head - forward * minf(-remaining, REVERSE), forward, budget, delta)
	return true


func _roll(ideal: Vector2, aim: Vector2, budget: float, delta: float) -> bool:
	var axle: Vector2 = view.pos
	var forward: Vector2 = view.heading
	var yaw := clampf(forward.angle_to(aim), -TURN_RATE * delta, TURN_RATE * delta)
	var heading := forward.rotated(yaw).normalized()
	var target := _ground.fit(ideal, heading)
	if not target.is_finite():
		return false
	var position := axle.move_toward(target, budget)
	if not _ground.can_roll(axle, forward, position, heading):
		return false
	var displacement := position - axle
	view.heading = heading
	view.facing = Grid.facing(heading, view.facing)
	view.pos = position
	view.walking = not displacement.is_zero_approx()
	# 行程沿轮子实际滚动方向取有符号分量。两轮在转弯中的行程差由累计偏航和轴距确定。
	view.travel += displacement.dot(forward.rotated(yaw * 0.5))
	view.turn += yaw
	return true
