extends RefCounted
## 护送视图只询问通行，不调用寻路器。门闩、木栅和走廊每次迈步均以当前场地为准。
const Grid = preload("res://world/grid.gd")
const Navigation = preload("res://world/navigation.gd")
const Roster = preload("res://town/escort/roster.gd")
const PublicSpace = preload("res://town/public_space.gd")
const GATE_GAP := 28.0
const SPACE := 29.0
const FRONT := 40.0
const PROTECT := [
	"t3_huangfu", "t3_saddle", "t3_boulder", "t3_rear", "t3_outlet",
	"t4_stela_gallery", "t5_gaoshun", "t5_riders", "t5_campfire", "t5_stakes",
	"t5_cellar", "t5_pill", "t5_stream", "t5_zhangliao",
	"t6_treatment", "t6_water", "t6_clutter", "t7_warden", "t7_west", "t7_guest_exit"
]

var _navigation: Navigation
var _map_id: String
var _origins: Dictionary = {}
var _guarded := PackedVector2Array()
var _standing := PackedVector2Array()
var _flags: Dictionary
var _guest_boundary: Rect2
var _student_boundary: Rect2
var _headquarters: Rect2
var _bridge_line: Rect2
var _cellar: Rect2
var _tomb: Rect2


func _init(location: Dictionary, state: Dictionary, navigation: Navigation) -> void:
	_map_id = location.id
	_navigation = navigation
	_flags = state.worldFlags
	# 与剧情、地图共用地区表中的门槛。廷尉狱向南多留一格门心给狱卒与进出人员。
	var areas: Dictionary = location.get("grounds", {})
	if areas.has("prison"):
		var prison: Rect2i = areas.prison
		_guest_boundary = Grid.bounds(prison.grow_individual(0, 0, 0, 1)).grow(11.0)
	if areas.has("mansion"):
		_student_boundary = Grid.bounds(areas.mansion).grow(11.0)
		_headquarters = Grid.bounds(areas.headquarters).grow(11.0)
	if areas.has("defence"):
		_bridge_line = Grid.bounds(areas.defence).grow(11.0)
		_cellar = Grid.bounds(areas.cellar).grow(11.0)
	if areas.has("sword_tomb"):
		_tomb = Grid.bounds(areas.sword_tomb).grow(11.0)
	var schedule := PublicSpace.schedule(location.id, state)
	for tile: Vector2i in PublicSpace.THRESHOLDS.get(schedule, []):
		_guarded.append(Grid.middle(tile))
	for site in location.get("npcs", []):
		var point := Grid.at(site.x, site.y)
		_origins[site.id] = point
		if site.id in PROTECT:
			_guarded.append(point)


func role(slot: int) -> Dictionary:
	return Roster.role(_map_id, slot)


func outside_prison(slot: int) -> bool:
	return _map_id == "changan" and slot in [Roster.GUEST, Roster.DAUGHTER]


func watch(standing: PackedVector2Array) -> void:
	_standing = standing


func permitted(slot: int, at: Vector2) -> bool:
	if outside_prison(slot) and _guest_boundary.has_point(at):
		return false
	if slot < Roster.GUEST and _student_boundary.has_point(at):
		return false
	if slot in [Roster.FATHER, Roster.DAUGHTER] and _headquarters.has_point(at):
		return false
	if slot == Roster.CAO:
		if _bridge_line.has_point(at) or (_cellar.has_point(at) and not _flags.get("FLAG_T5_CELLAR_OPEN", false)):
			return false
	if _tomb.has_point(at) and not _flags.get("FLAG_T6_TOMB_OPEN", false):
		return false
	return true


func safe(slot: int, at: Vector2) -> bool:
	return permitted(slot, at) and _navigation.can_stand(at)


func open(slot: int, start: Vector2, end: Vector2) -> bool:
	if not safe(slot, start) or not permitted(slot, end) or not _navigation.clear_segment(start, end):
		return false
	# 主角转身及狭巷侧让会形成斜线，附加检查不能切进不同身份的禁区。
	if _map_id != "guangzong_front":
		var count := ceili(start.distance_to(end) / 5.0)
		for i in range(1, count):
			if not permitted(slot, start.lerp(end, float(i) / count)):
				return false
	return true


func away_from_posts(at: Vector2) -> bool:
	for post in _guarded:
		if at.distance_squared_to(post) < GATE_GAP * GATE_GAP:
			return false
	for person in _standing:
		if at.distance_squared_to(person) < SPACE * SPACE:
			return false
	return true


func _entry_ok(slot: int, point: Vector2, player: Vector2, others: PackedVector2Array) -> bool:
	if point.distance_to(player) < SPACE or not away_from_posts(point):
		return false
	for foot in others:
		if point.distance_to(foot) < SPACE:
			return false
	return open(slot, point, player)


## 读档或警报导致提前击退追兵时，文姬和受托女子仍在狱外等候。
## 两人优先在桌案以北的空处接应，不能从牢内向外找最近格，避免隔墙分配到另一间牢房。
func waiting_point(slot: int, player: Vector2, others: PackedVector2Array) -> Vector2:
	if not outside_prison(slot) or permitted(slot, player) or not _origins.has("t7_warden"):
		return Vector2.INF
	var door := Grid.cell(_origins.t7_warden)
	var anchor := Grid.middle(door + Vector2i(-1, 0))
	for shift in [Vector2i(-2, -1), Vector2i(0, -1), Vector2i(-2, 0),
			Vector2i(-3, -1), Vector2i(0, 2), Vector2i(1, 2)]:
		var point := Grid.middle(door + shift)
		if _entry_ok(slot, point, anchor, others):
			return point
	return Vector2.INF


## 玩家刚扶起对方时优先沿用原人的脚点；续读或救援后的集中安置只在同一侧可见地面找位置。
func arrival(slot: int, player: Vector2, facing: int, others: PackedVector2Array, live: bool, rank: int) -> Vector2:
	if not safe(slot, player):
		return Vector2.INF
	var site: Vector2 = _origins.get(role(slot).id, Vector2.INF)
	if live and site.distance_to(player) <= Grid.TILE * 1.75 and _entry_ok(slot, site, player, others):
		return site
	var rear: Vector2 = -Grid.BEARINGS[facing]
	var tangent := rear.orthogonal()
	if slot in [Roster.ZHOU, Roster.ELDER, Roster.CHILD, Roster.MOTHER]:
		# 多人同时出发，优先沿实际走向排成一列。墙边或石障阻塞时再分到同侧空处。
		var distance := Roster.gap(slot) * (rank + 1)
		var spot: Vector2 = player + rear * distance
		if _entry_ok(slot, spot, player, others):
			return spot
	for distance in [FRONT, FRONT * 1.65, FRONT * 2.25]:
		for offset in [rear, tangent, -tangent, (rear + tangent).normalized(), (rear - tangent).normalized(), -rear]:
			var foot: Vector2 = player + offset * distance
			if _entry_ok(slot, foot, player, others):
				return foot
	return Vector2.INF
