extends RefCounted
## 键盘先选最近的剧情、服务或门口，没有时才选居民。
## 主动轮选保留到对象离开触及范围。指针可以独立点选，不会改变按键目标。
const Grid = preload("res://world/grid.gd")
const Rig = preload("res://world/view3d/camera_rig3d.gd")
const PointerRay = preload("res://world/view3d/pointer_ray.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Objects = preload("res://world/view/objects.gd")
const Night = preload("res://world/night_watch.gd")
const Traveler = preload("res://world/traveler.gd")

var points: Array[Dictionary] = []
var nearest: Dictionary:
	get: return _choices[_index] if _index >= 0 else {}
var candidate_count: int:
	get: return _choices.size()
var candidate_index: int:
	get: return _index + 1
var candidate_name: String:
	get: return "" if nearest.is_empty() or nearest.get("hidden", false) else nearest.name
var hovered: Dictionary = {}
var objective := ""
var _camera: Rig
var _watch: Night
var _sight: Callable
var _pick_prop: Callable
var caption_for: Callable
var _player := Vector2.ZERO
var _choices: Array[Dictionary] = []
var _index := -1
var _pinned := ""


func refresh(location: Dictionary, story, sight: Callable, watch: Night, rig: Rig, pick_prop: Callable) -> void:
	_pick_prop = pick_prop
	_camera = rig
	_watch = watch
	_sight = sight
	points.clear()
	_choices.clear()
	_index = -1
	_pinned = ""
	hovered = {}
	objective = story.objective()
	for npc in location.npcs:
		if not story.visible(npc.id):
			continue
		var actor: Dictionary = npc.duplicate()
		actor.pos = npc.get("pos", Grid.at(actor.x, actor.y))
		actor.manual = story.requires_interact(actor.id)
		actor.badge = story.badge(npc.id, npc.get("badge", ""))
		actor.objective = npc.id == objective
		points.append(actor)


## 只把看得见的常驻人物脚点传给行走层，避免将门牌、隐事和自动遇敌视作人体阻挡。
static func standing_people(sites: Array[Dictionary]) -> PackedVector2Array:
	var people := PackedVector2Array()
	for site in sites:
		if not site.get("manual", true) or site.get("hidden", false) or site.has("portal"):
			continue
		if not site.get("isSign", false) and Objects.human(site):
			people.append(site.pos)
	return people


## 同一份范围和视线条件供提示、轮选及确认使用。只枚举触手可及的对象，
## 不给自动触发点增加主动入口，也不把隐事的内部名交给提示层。
func scan(player: Vector2, people: Array[Dictionary]) -> void:
	_player = player
	var previous: String = nearest.get("id", "")
	_choices.clear()
	var service := _collect_nearby(points, previous)
	var resident := _collect_nearby(people, previous)
	_index = service if service >= 0 else resident
	if _pinned.is_empty():
		return
	for i in _choices.size():
		if _choices[i].id == _pinned:
			_index = i
			return
	_pinned = ""


## 候选按本区登记顺序排列。居民走动时保持次序，临界距离留一点余量避免名签闪烁。
func _collect_nearby(actors: Array[Dictionary], previous: String) -> int:
	var best := -1
	var score := INF
	for actor in actors:
		var distance := _player.distance_squared_to(actor.pos)
		if distance > reach(actor) ** 2 or not _visible(actor) or not _sight.call(_player, actor.pos):
			continue
		var weight := distance * (0.90 if previous == actor.id else 1.0)
		if weight < score:
			best = _choices.size()
			score = weight
		_choices.append(actor)
	return best


func cycle() -> void:
	if _choices.size() <= 1:
		return
	_index = (_index + 1) % _choices.size()
	_pinned = nearest.id


## 获得模型顶沿投影；剧情范围始终使用 actor.pos。没有独立模型时沿用普通脚点。
func prop_caption(actor: Dictionary, fallback: Vector2) -> Vector2:
	if caption_for.is_valid():
		var point: Vector2 = caption_for.call(actor.id, actor.pos)
		if point.is_finite():
			return point
	return fallback


func hit(ray: PointerRay, people: Array[Dictionary]) -> Dictionary:
	var visible := _camera.area().grow(Grid.TILE * 3)
	var selected := {}
	var best := ray.limit
	for group: Array in [points, people]:
		for actor: Dictionary in group:
			if not visible.has_point(actor.pos) or not _visible(actor):
				continue
			var depth := _depth(ray, actor)
			if depth < best and _sight.call(_player, actor.pos):
				best = depth
				selected = actor
	return selected


static func reach(_actor: Dictionary) -> float:
	return Traveler.INTERACT_DISTANCE


func _visible(actor: Dictionary) -> bool:
	if not actor.get("manual", true):
		return false
	if actor.has("resident") and _watch and _watch.restricted(actor.pos):
		return false
	if actor.get("hidden", false) and _player.distance_squared_to(actor.pos) > reach(actor) ** 2:
		return false
	if actor.get("badge") == "探寻" and _player.distance_squared_to(actor.pos) >= 155.0 * 155.0:
		return false
	return true


## 已有立像或实物时，操作脚点不再额外生成不可见的点击面。
func _depth(ray: PointerRay, actor: Dictionary) -> float:
	if ray.figures.has(actor.id):
		return ray.figures[actor.id]
	if (actor.has("portal") or actor.id in _camera.district.scene_props) and _pick_prop.is_valid():
		var picked: Variant = _pick_prop.call(actor, ray)
		if picked != null:
			return float(picked)
	if actor.has("resident") or Objects.human(actor):
		return INF
	var base := Space.to_3d(actor.pos, Space.ground_y(_camera.district, actor.pos))
	if actor.id in Objects.TRACE_SIZE:
		return ray.depth(base) if _over_trace(ray.point, actor) else INF
	# 只有尚无独立模型的调查标记允许使用脚点周围的旧拾取范围。
	var foot := _camera.project(actor.pos)
	var head := _camera.project(actor.pos, Objects.height(actor))
	var span := foot.distance_to(head)
	if span <= 0.0:
		return INF
	var radius := maxf(14.0, span * 0.48)
	var anchor := Geometry2D.get_closest_point_to_segment(
		ray.point, foot.lerp(head, 0.12), foot.lerp(head, 0.84))
	return ray.depth(base) if ray.point.distance_squared_to(anchor) <= radius * radius else INF


func _over_trace(at: Vector2, actor: Dictionary) -> bool:
	var half_extent: Vector2 = Objects.TRACE_SIZE[actor.id] * (Grid.TILE * 0.5)
	var corners := PackedVector2Array()
	for direction: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2.ONE, Vector2(-1, 1)]:
		corners.append(_camera.project(actor.pos + direction * half_extent))
	return Geometry2D.is_point_in_polygon(at, corners)


func find(id: String) -> Dictionary:
	for point in points:
		if point.id == id:
			return point
	return {}
