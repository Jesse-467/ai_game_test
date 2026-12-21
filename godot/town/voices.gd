extends RefCounted
## 只调度镜头内的短句，点击长对白由主控独立读取。每组问答必须两人都在场。
## 优先近处与久未开口的居民。同一人说完会静默一段时间。

const Walker = preload("res://town/walker.gd")
const MAX_BUBBLES := 2
const VOICE_GAP := 27.0
const PAIR_GAP := 11.0
const PAIR_REACH := 172.0
const DURATION := 3.1
const SIGHT_INTERVAL := 0.18

var _rng: RandomNumberGenerator
var _active: Array[Walker] = []
var _expires: Dictionary = {}
var _asker: Walker
var _reply: Walker
var _clock := 0.0
var _due := 0.65
var _next_pair := 0.0
var _next_sight := 0.0
var _clear_segment: Callable
var _alternate := {}
var _player := Vector2.ZERO


func _init(random: RandomNumberGenerator, clear_segment: Callable = Callable()) -> void:
	_rng = random
	_clear_segment = clear_segment


func clear_pending() -> void:
	# 保留当前时间及居民最近发言的时间戳，剧情刷新不应重置整张地图的冷却。
	for actor in _active:
		actor.view.speech = ""
	_active.clear()
	_expires.clear()
	_asker = null
	_reply = null
	_due = maxf(_due, _clock + 0.65)


func step(delta: float, actors: Dictionary, player: Vector2, visible: Rect2) -> void:
	_clock += delta
	_player = player
	var stage := _safe_region(visible)
	_retire(stage)
	if _clock < _due:
		return
	if _reply != null:
		if _asker != null and _within_earshot(_asker, _reply, stage):
			_say(_reply, _reply.profile.exchange)
		_asker = null
		_reply = null
		_due = _clock + DURATION + 0.8
		return
	if _active.size() >= MAX_BUBBLES:
		_due = _clock + 0.35
		return
	var speaker := _choose(actors, stage, player)
	if speaker == null:
		_due = _clock + 0.65
		return
	var peer: Walker = actors.get(speaker.profile.companion)
	if _can_chat(speaker, peer, stage):
		_start_pair(speaker, peer)
	else:
		_say(speaker, _short_line(speaker))
		_due = _clock + (1.45 if speaker.profile.urgent else _rng.randf_range(2.6, 4.1))


func _short_line(actor: Walker) -> String:
	var person := actor.profile
	if person.urgent or person.alternate.is_empty():
		return person.callout
	var next: bool = _alternate.get(person.id, false)
	_alternate[person.id] = not next
	return person.alternate if next else person.callout


## 遮墙的两处场地互不传话。只在选人和轮到接话时检查，不逐帧遍历远处房舍。
func _audible(at: Vector2) -> bool:
	return not _clear_segment.is_valid() or _clear_segment.call(_player, at)


func _safe_region(visible: Rect2) -> Rect2:
	var x := minf(112.0, visible.size.x * 0.18)
	var top := minf(122.0, visible.size.y * 0.27)
	var bottom := minf(38.0, visible.size.y * 0.08)
	return visible.grow_individual(-x, -top, -x, -bottom)


func _retire(stage: Rect2) -> void:
	var check_sight := _clock >= _next_sight
	if check_sight:
		_next_sight = _clock + SIGHT_INTERVAL
	for i in range(_active.size() - 1, -1, -1):
		var actor: Walker = _active[i]
		var hidden := not stage.has_point(actor.view.pos) or not actor.can_talk()
		hidden = hidden or (check_sight and not _audible(actor.view.pos))
		if hidden and actor == _asker:
			_asker = null
			_reply = null
		if _clock >= _expires[actor.profile.id] or hidden:
			actor.view.speech = ""
			_expires.erase(actor.profile.id)
			_active.remove_at(i)


func _choose(actors: Dictionary, stage: Rect2, player: Vector2) -> Walker:
	var best: Walker
	var highest := -INF
	for id in actors:
		var person: Walker = actors[id]
		var at: Vector2 = person.view.pos
		var gap := 11.0 if person.profile.urgent else VOICE_GAP
		if not stage.has_point(at) or not person.can_talk() or _clock - person.last_voice < gap:
			continue
		if _overlaps(at) or not _audible(at):
			continue
		var score := minf(90.0, _clock - person.last_voice) * 2.0 - at.distance_to(player)
		score += _rng.randf_range(0.0, 100.0)
		if person.profile.urgent:
			score += 490.0
		elif _can_chat(person, actors.get(person.profile.companion), stage):
			score += 220.0
		if score > highest:
			highest = score
			best = person
	return best


func _overlaps(at: Vector2) -> bool:
	for actor in _active:
		var diff: Vector2 = (at - actor.view.pos).abs()
		if diff.x < 290.0 and diff.y < 100.0:
			return true
	return false


func _can_chat(a: Walker, b: Walker, stage: Rect2) -> bool:
	if a.profile.urgent or not a.profile.opens or b == null:
		return false
	if not _active.is_empty() or _clock < _next_pair:
		return false
	if _clock - b.last_voice < VOICE_GAP:
		return false
	return _within_earshot(a, b, stage)


## 接话时重查双方。转过墙角、走出画面、让路或来到门心后不再隔空搭话。
func _within_earshot(a: Walker, b: Walker, stage: Rect2) -> bool:
	var first: Vector2 = a.view.pos
	var other: Vector2 = b.view.pos
	if not a.can_talk() or not b.can_talk() or not stage.has_point(first) or not stage.has_point(other):
		return false
	var distance := other.distance_to(first)
	if distance < 50.0 or distance > PAIR_REACH or not _audible(first) or not _audible(other):
		return false
	return not _clear_segment.is_valid() or _clear_segment.call(first, other)


func _start_pair(a: Walker, b: Walker) -> void:
	var pause := DURATION * 2.0 + 0.3
	a.attend(pause, b.view.pos)
	b.attend(pause, a.view.pos)
	_say(a, a.profile.exchange)
	_asker = a
	_reply = b
	_due = _clock + DURATION + 0.1
	_next_pair = _clock + PAIR_GAP


func _say(person: Walker, words: String) -> void:
	person.last_voice = _clock
	person.view.speech = words
	_active.append(person)
	_expires[person.profile.id] = _clock + (2.4 if person.profile.urgent else DURATION)
