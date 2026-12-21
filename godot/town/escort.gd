extends RefCounted
## 护送只影响街景。主角的位置、玩家操作、通行权和剧情标记均由原场景持有。
## 这里不接收目标坐标，不修改存档，也不把被护送者编入对话、战斗或巡哨。
const Grid = preload("res://world/grid.gd")
const Navigation = preload("res://world/navigation.gd")
const Roster = preload("res://town/escort/roster.gd")
const Ground = preload("res://town/escort/clearance.gd")
const Follower = preload("res://town/escort/follower.gd")
const Cargo = preload("res://town/escort/cargo.gd")
const Wagon = preload("res://town/escort/medicine_cart.gd")
const DISCONTINUITY := Grid.TILE * 0.5

var people: Array[Dictionary] = []
var _members: Array[Follower] = []
var _cart: Wagon
var _ground: Ground
var _map_id := ""
var _state: Dictionary
var _previous := Vector2.INF
var _mask := 0
var _pending := 0
var _retry := 0.0
var _standing := PackedVector2Array()


func setup(location: Dictionary, state: Dictionary, navigation: Navigation) -> void:
	_map_id = location.id
	_state = state
	_previous = Vector2.INF
	_standing = PackedVector2Array()
	_ground = null
	_cart = null
	_reset()
	if Roster.ORDER.has(_map_id):
		_ground = Ground.new(location, state, navigation)
	elif Cargo.BY_REGION.has(_map_id):
		_cart = Wagon.new(location, navigation, Cargo.BY_REGION[_map_id])


## 只观察已经出现、实际可见的站立人物。未到场的线索和巡哨不据此占位。
func watch(standing: PackedVector2Array) -> void:
	_standing = standing.duplicate()
	if _ground:
		_ground.watch(_standing)


func tick(delta: float, player: Vector2, _visible: Rect2, residents: Array[Dictionary] = [],
		animals: Array[Dictionary] = []) -> void:
	if (_ground == null and _cart == null) or delta <= 0.0 or not player.is_finite():
		return
	var continuous := _previous.is_finite() and _previous.distance_to(player) <= DISCONTINUITY
	var motion := player - _previous if continuous else Vector2.ZERO
	# 场景初入、读档或战败退回时不连线。重新按当下可站地面安置，禁止横穿两地。
	if not continuous:
		_reset()
	_previous = player
	if _cart != null:
		_cart.tick(_state, delta, player, motion, continuous, _standing, residents, animals)
		if _cart.view.is_empty():
			people.clear()
		elif people.is_empty():
			people.append(_cart.view)
		return
	var now := Roster.present(_map_id, _state)
	if now != _mask:
		_sync(now)
	_retry -= delta
	if _pending != 0 and _retry <= 0.0:
		_gather(player, continuous, residents, animals)
	if _members.is_empty():
		return
	var rank := 0
	for follower in _members:
		follower.record(player)
		follower.advance(minf(delta, 0.05), rank, _occupied(player, follower), motion)
		if not follower.waiting:
			rank += 1


func _reset() -> void:
	people.clear()
	if _cart != null:
		_cart.reset()
	_members.clear()
	_mask = 0
	_pending = 0
	_retry = 0.0


func _sync(now: int) -> void:
	_pending = (_pending | (now & ~_mask)) & now
	_mask = now
	_retry = 0.0
	# 保留先行者本人的位置、步态与脚印。新救下的人按救援次序接到队尾。
	for i in range(_members.size() - 1, -1, -1):
		if not (now & (1 << _members[i].slot)):
			_members.remove_at(i)
			people.remove_at(i)


func _gather(player: Vector2, live: bool, residents: Array[Dictionary], animals: Array[Dictionary]) -> void:
	var facing: int = _state.get("playerPos", {}).get("facing", Grid.Facing.SOUTH)
	# 仅加入队伍或重新安置时取一次周围脚点，平时的错身由当地行人与动物自行处理。
	var others := _occupied(player)
	for group in [residents, animals]:
		for actor in group:
			if player.distance_squared_to(actor.pos) < (Grid.TILE * 5.0) ** 2:
				others.append(actor.pos)
	for slot: int in Roster.ORDER[_map_id]:
		if not (_pending & (1 << slot)):
			continue
		var outside := not _ground.permitted(slot, player)
		var foot := _ground.waiting_point(slot, player, others) if outside else \
				_ground.arrival(slot, player, facing, others, live, _members.size())
		if not foot.is_finite():
			continue
		var follower := Follower.new(slot, foot, foot if outside else player, _ground)
		follower.waiting = outside
		_members.append(follower)
		people.append(follower.view)
		others.append(foot)
		_pending &= ~(1 << slot)
	_retry = 0.18


func _occupied(player: Vector2, skip: Follower = null) -> PackedVector2Array:
	var result := PackedVector2Array([player])
	for follower in _members:
		if follower != skip:
			result.append(follower.view.pos)
			var side := follower.reserved_spot()
			if side.is_finite():
				result.append(side)
	return result
