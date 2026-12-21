extends RefCounted
## 每只动物独立管理觅食、驻足、迈步和受惊反应。字典仅向街景提供当前绘制姿态。

const Species = preload("res://fauna/species.gd")
const Gait = preload("res://fauna/gait.gd")
const Ground = preload("res://fauna/ground.gd")
const Grid = preload("res://world/grid.gd")

var view: Dictionary
var traits: Dictionary
var position: Vector2
var radius: float
var caution: float
var rng := RandomNumberGenerator.new()

var waiting := false
var waited := 0.0
var escaping := false
var scare_at := Vector2.ZERO

var _gait: Gait
var _velocity := Vector2.ZERO
var _temperament := 1.0
var _pace := 0.0
var _rest := 0.0
var _reaction := -1.0
var _cooldown := 0.0
var _aside_cooldown := 0.0
var _stalled := 0.0
var _travel_left := 0.0
var _grazing := false
var _restless := false
var _trail := PackedVector2Array()
var _next := 0


func _init(id: String, kind: String, start: Vector2, season: String) -> void:
	rng.seed = hash([id, season, "behaviour"])
	var rhythm := RandomNumberGenerator.new()
	rhythm.seed = hash([id, season, "rhythm"])
	traits = Species.traits(kind)
	var size_factor := rng.randf_range(0.87, 1.08)
	_temperament = rng.randf_range(0.87, 1.14)
	position = start
	radius = traits.foot * size_factor
	caution = traits.caution * _temperament
	view = {
		"id": id, "animal": true, "species": kind, "pos": start,
		"frame": 0, "left": rng.randf() < 0.5,
		"height": roundf(traits.height * size_factor), "bob": 0.0,
		"moving": false, "mode": "idle"
	}
	view.facing = Grid.Facing.WEST if view.left else Grid.Facing.EAST
	_gait = Gait.new(kind, rhythm, size_factor)
	_settle()
	_rest *= rng.randf_range(0.05, 0.95)


func destination() -> Vector2:
	return position if _trail.is_empty() else _trail[-1]


func distance_goal() -> float:
	return caution * 1.58 if escaping else Species.sample(rng, traits.wander)


func alertable() -> bool:
	return _cooldown <= 0.0 and _reaction < 0.0 and not escaping


func can_step_aside(player: Vector2) -> bool:
	return _aside_cooldown <= 0.0 and not waiting and alertable() \
			and position.distance_squared_to(player) > caution * caution


func step_aside(goal: Vector2) -> void:
	# 让路只走一小段，仍接受主角与剧情警情的优先惊动。
	depart(PackedVector2Array([goal]))
	_pace = lerpf(traits.pace, traits.rush, 0.46) * _temperament
	_velocity = _velocity.limit_length(_pace * 0.28)
	_aside_cooldown = rng.randf_range(1.6, 2.4)
	view.mode = "aside"


func restless(enabled: bool) -> void:
	_restless = enabled
	if enabled:
		_grazing = false
		_rest = minf(_rest, rng.randf_range(0.16, 0.48))


func startled(source: Vector2, delay: float, urgent := false) -> bool:
	if not urgent and not alertable():
		return false
	if urgent:
		# 棚火优先于先前的觅食、避人或受惊动作。先停蹄看向火源，再转身向外冲。
		_settle()
	scare_at = source
	_reaction = delay
	_cooldown = delay + rng.randf_range(1.1, 2.1)
	if _trail.is_empty():
		_grazing = false
		_gait.face(view, source - position)
	return true


func depart(trail: PackedVector2Array) -> void:
	if trail.is_empty():
		_settle()
		_rest = rng.randf_range(0.32, 0.73)
		return
	_trail = trail
	_next = 0
	_stalled = 0.0
	waiting = false
	waited = 0.0
	_grazing = false
	_pace = (traits.rush if escaping else traits.pace) * _temperament * rng.randf_range(0.87, 1.13)
	# 伙伴在目标处会合时，偏转可能使两只动物反复绕圈。给每段游走留足缓行时间后重新选点。
	_travel_left = 1.0
	var at := position
	for waypoint in trail:
		_travel_left += at.distance_to(waypoint) * 1.9 / _pace
		at = waypoint
	view.mode = "flee" if escaping else "walk"


func tick(delta: float, player: Vector2, peers: Array, ground: Ground, zone: Rect2i) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_aside_cooldown = maxf(0.0, _aside_cooldown - delta)
	if _reaction >= 0.0:
		_reaction -= delta
		if _reaction <= 0.0:
			_reaction = -1.0
			_request(true)
	var before := position
	if waiting:
		waited += delta
	elif _trail.is_empty():
		_rest -= delta
		if _rest <= 0.0 and _reaction < 0.0:
			_request(false)
	elif _travel_left <= 0.0:
		_settle()
	else:
		_travel_left -= delta
		_advance(delta, player, peers, ground, zone)
	view.pos = position
	_gait.sample(view, delta, position - before, _grazing)


func _request(flee: bool) -> void:
	_trail = PackedVector2Array()
	_velocity = Vector2.ZERO
	escaping = flee
	waiting = true
	waited = 0.0
	_grazing = false
	view.mode = "idle"


func _settle() -> void:
	_grazing = not _restless and not escaping and rng.randf() < 0.72
	_rest = Species.sample(rng, traits.pause)
	if _restless:
		_rest = rng.randf_range(0.23, 0.76)
	elif _grazing:
		_rest += Species.sample(rng, traits.dip)
		if view.species in Species.BIRDS:
			_rest += rng.randf_range(0.12, 0.7)
	elif escaping:
		_gait.face(view, scare_at - position)
		_rest *= 0.52
	elif rng.randf() < 0.20:
		_gait.face(view, Vector2.from_angle(rng.randf() * TAU))
	_trail = PackedVector2Array()
	_velocity = Vector2.ZERO
	waiting = false
	waited = 0.0
	escaping = false
	view.mode = "graze" if _grazing else "idle"


func _advance(delta: float, player: Vector2, peers: Array, ground: Ground, zone: Rect2i) -> void:
	var target := _trail[_next]
	var distance := position.distance_to(target)
	if distance <= 0.001:
		_pass_point()
		return
	var heading := position.direction_to(target)
	var nudge := _avoidance(peers, player)
	var acceleration := _pace * (6.2 if escaping else 4.2)
	var speed := _pace
	if _next == _trail.size() - 1:
		speed = minf(speed, sqrt(2.0 * acceleration * distance))
	var desired := (heading + nudge).normalized() * speed
	_velocity = _velocity.move_toward(desired, acceleration * delta)
	var proposed := position + _velocity * delta
	if _velocity.length() * delta >= distance and nudge.length_squared() < 0.01:
		proposed = target
	if not _safe(proposed, ground, zone):
		# 弧线切角时退回已验证的原路段，不将位置吸附到另一侧的地面。
		proposed = position.move_toward(target, speed * delta)
		if not _safe(proposed, ground, zone):
			_settle()
			return
		_velocity = (proposed - position) / delta
	position = proposed
	var remaining := position.distance_to(target)
	if remaining < 1.0:
		_pass_point()
	elif remaining >= distance - 0.01:
		_stalled += delta
		if _stalled > 0.45:
			_settle()
	else:
		_stalled = 0.0


func _pass_point() -> void:
	_next += 1
	if _next >= _trail.size():
		_settle()


func _safe(point: Vector2, ground: Ground, zone: Rect2i) -> bool:
	var inset := Vector2.ONE * radius
	return zone.has_point(Grid.cell(point - inset)) and zone.has_point(Grid.cell(point + inset)) \
			and ground.clear_segment(position, point, radius)


func _avoidance(peers: Array, player: Vector2) -> Vector2:
	var result := Vector2.ZERO
	var to_me := position - player
	var range_from_hero := radius + 33.0
	if to_me.length_squared() < range_from_hero * range_from_hero:
		result += to_me.normalized() * (1.0 - to_me.length() / range_from_hero) * 2.8
	for other in peers:
		if other == self:
			continue
		var gap: Vector2 = position - other.position
		var spacing: float = radius + other.radius + 12.0
		if gap.length_squared() < spacing * spacing:
			result += gap.normalized() * (1.0 - gap.length() / spacing) * 1.9
	return result.limit_length(2.0)
