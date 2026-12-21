extends RefCounted
## Story points stay data-driven. Nearby services take priority over townsfolk
## for keyboard interact. A deliberate mouse click may select either.
const Grid = preload("res://world/grid.gd")
const Rig = preload("res://world/view3d/camera_rig3d.gd")
const Objects = preload("res://world/view/objects.gd")
const Night = preload("res://world/night_watch.gd")
const Traveler = preload("res://world/traveler.gd")

var points: Array[Dictionary] = []
var nearest: Dictionary = {}
var hovered: Dictionary = {}
var objective := ""
var _camera: Rig
var _watch: Night
var _sight: Callable
var _pick_prop: Callable
var caption_for: Callable
var _player := Vector2.ZERO


func refresh(location: Dictionary, story, sight: Callable, watch: Night, rig: Rig, pick_prop: Callable) -> void:
	_pick_prop = pick_prop
	_camera = rig
	_watch = watch
	_sight = sight
	points.clear()
	nearest = {}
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


func update(player: Vector2, pointer: Vector2, people: Array[Dictionary], label: Dictionary = {}) -> void:
	_player = player
	nearest = _near(player, points, Traveler.INTERACT_DISTANCE)
	if nearest.is_empty():
		nearest = _near(player, people, Traveler.INTERACT_DISTANCE)
	hovered = label if not label.is_empty() else hit(pointer, people)


## 获得模型顶沿投影；剧情范围始终使用 actor.pos。没有独立模型时沿用普通脚点。
func prop_caption(actor: Dictionary, fallback: Vector2) -> Vector2:
	if caption_for.is_valid():
		var point: Vector2 = caption_for.call(actor.id, actor.pos)
		if point.is_finite():
			return point
	return fallback


func hit(point: Vector2, people: Array[Dictionary]) -> Dictionary:
	var important := _screen_near(point, points)
	if not important.is_empty():
		return important
	return _screen_near(point, people)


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


## 点击只选中实际显示的立像。身体在屏幕上的范围取自当前镜头和地面，
## 能否交互仍由脚点间的物理距离、视线决定，不提供场内移动指令。
func _screen_near(point: Vector2, actors: Array[Dictionary]) -> Dictionary:
	var found := {}
	var best := INF
	var visible := _camera.area().grow(Grid.TILE * 3)
	for actor in actors:
		if not visible.has_point(actor.pos) or not _visible(actor):
			continue
		if actor.id in _camera.district.scene_props and _pick_prop.is_valid():
			# 已有实物时，脚下交互点不再额外生成一块不可见的点击面。
			var picked: Variant = _pick_prop.call(actor.id, point)
			if picked != null:
				if picked and _sight.call(_player, actor.pos):
					return actor
				continue
		if actor.id in Objects.TRACE_SIZE:
			if _over_trace(point, actor) and _sight.call(_player, actor.pos):
				return actor
			continue
		var foot := _camera.project(actor.pos)
		var head := _camera.project(actor.pos, Objects.height(actor))
		var span := foot.distance_to(head)
		if span <= 0.0:
			continue
		var radius := maxf(14.0, span * (0.29 if Objects.human(actor) else 0.48))
		var anchor := Geometry2D.get_closest_point_to_segment(
			point, foot.lerp(head, 0.12), foot.lerp(head, 0.84))
		var dist := point.distance_squared_to(anchor)
		if dist > radius * radius:
			continue
		var score := dist + 0.08 * point.distance_squared_to(foot.lerp(head, 0.5))
		if score < best and _sight.call(_player, actor.pos):
			found = actor
			best = score
	return found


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


func _near(pos: Vector2, actors: Array[Dictionary], reach: float) -> Dictionary:
	var best := {}
	var limit := reach * reach + 0.001
	for actor in actors:
		var distance := pos.distance_squared_to(actor.pos)
		if distance < limit and _visible(actor) and _sight.call(pos, actor.pos):
			best = actor
			limit = distance
	return best
