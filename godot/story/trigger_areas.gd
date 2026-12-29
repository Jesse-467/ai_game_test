extends RefCounted
## 地图发来每帧实际脚点，剧情只为越过边界的瞬间派发事件。
## 距离、视线、区域入场锁与拾物提醒均不依据鼠标、相机方向或 UI 坐标。

const Flow = preload("res://story/story_flow.gd")
const MapRules = preload("res://story/map_rules.gd")
const Leads = preload("res://story/leads.gd")
const Triggers = preload("res://story/content/triggers.gd")
const Grid = preload("res://world/grid.gd")
const Grounds = preload("res://core/grounds.gd")
const REACH := 1.5 * Grid.TILE
const RELEASE := 0.5 * Grid.TILE

var _flow: Flow
var _map: MapRules
var _anchors := {}
var _region := ""
var _inside := {}
var _hinted := {}


func _init(flow: Flow, rules: MapRules, maps: Dictionary) -> void:
	_flow = flow
	_map = rules
	for area in maps.values():
		if not area.themes.has("T0") and not area.themes.has("T1"):
			continue
		var anchors := {}
		for actor in area.npcs:
			anchors[actor.id] = Vector2i(actor.x, actor.y)
		_anchors[area.id] = anchors
	_flow.interrupted.connect(_hold_retry)


func dispose() -> void:
	if _flow != null and _flow.interrupted.is_connected(_hold_retry):
		_flow.interrupted.disconnect(_hold_retry)
	_flow = null
	_map = null


## 同一人物有时是拦路者，有时已是朋友。只按当前阶段开放主动交互。
func requires_interact(id: String) -> bool:
	match id:
		"t1_dongming":
			return _has("FLAG_T1_INVESTIGATING") and not _has("FLAG_T1_DONG_EXPOSED")
		"t1_moheng":
			return not _has("FLAG_T1_GRANARY_FIRE")
		"t1_quack":
			return _has("FLAG_T1_QUACK_EXPOSED")
		"t1_zhoucang":
			return _has("FLAG_T1_ZHOUCANG_TRUST")
		"t1_shadow", "t1_priest":
			return false
	return (
		not Triggers.PROXIMITY_RADIUS.has(id)
		and not Triggers.TRIGGER_ZONE.has(id)
		and not Triggers.AUTO_ON_ENTER.has(id)
		and id not in Triggers.VISION_CONE
	)


## 用上一帧已经站稳的脚点判定是否封场。此前在外的同版存档可自行走进，
## 不会在外侧被挡住，也不会强移角色。举证完毕立即撤掉边界，败退可整备。
func search_area() -> Rect2i:
	if _flow.state.currentMapId != "guangzong_camp" or not _has("FLAG_T1_INVESTIGATING"):
		return Rect2i()
	if _has("FLAG_T1_DONG_EXPOSED") or _has("FLAG_T1_MOHENG_JOINED"):
		return Rect2i()
	var pos: Dictionary = _flow.state.playerPos
	var current := Grid.cell(Vector2(pos.x, pos.y))
	return Grounds.GRANARY_SEARCH if Grounds.GRANARY_SEARCH.has_point(current) else Rect2i()


func approach(cell: Vector2i, foot: Vector2, can_see: Callable) -> String:
	var region: String = _flow.state.currentMapId
	var anchors: Dictionary = _anchors.get(region, {})
	if _region != region:
		_region = region
		_inside.clear()
		_hinted.clear()
		var retry: String = _flow.state.get("retryTrigger", "")
		if anchors.has(retry):
			_inside[retry] = true
		elif not retry.is_empty():
			_flow.state.erase("retryTrigger")
			_flow.refresh()
	var event := _proximity(anchors, foot, can_see)
	if not event.is_empty():
		return event
	event = _zones(anchors, cell)
	if not event.is_empty():
		return event
	_peaceful_hints(anchors, foot, can_see)
	return ""


func _has(key: String) -> bool:
	return _flow.has_flag(key)


func _hold_retry(encounter_id: String, withdrew: bool) -> void:
	var id: String = Triggers.RETRY_AT.get(encounter_id, "")
	# 两次暗察战败时会直接移走角色，撤回布阵则仍站在原地。
	if id.is_empty() or (not withdrew and id in ["ambush_scout", "t1_zhangliang"]):
		return
	# 西桌反制失手可能在客栈里直接迎敌。人仍在店内，正门无需先退出再进入。
	if id == "ambush_scout" and not _inside.has(id):
		_flow.toast("先在店里整备，出正门时当心埋伏。")
		return
	var state := _flow.state
	state.retryTrigger = id
	_inside[id] = true
	# 交锋地点可能与原本追查的案子无关，离开该地后仍应能循线折返。
	match id:
		"t0_horse_thief":
			state.storyLead = Leads.HORSE
		"t1_seed_thief":
			state.storyLead = Leads.WHEAT
		"t1_courier":
			state.storyLead = Leads.COURIER
		"t1_zhoucang":
			state.storyLead = Leads.FOREST
	_flow.toast("且退开几步，整备好再靠近。")


func _release(id: String) -> void:
	if _inside.erase(id) and _flow.state.get("retryTrigger", "") == id:
		_flow.state.erase("retryTrigger")
		_flow.refresh()


func _proximity(anchors: Dictionary, foot: Vector2, can_see: Callable) -> String:
	for id in Triggers.PROXIMITY_RADIUS:
		if not anchors.has(id):
			continue
		var target := Grid.middle(anchors[id])
		var radius: float = Triggers.PROXIMITY_RADIUS[id] * Grid.TILE
		var distance := foot.distance_squared_to(target)
		if distance > (radius + RELEASE) * (radius + RELEASE):
			_release(id)
		elif distance <= radius * radius and not _inside.has(id) and _map.visible(id):
			# 隔墙接近时不加锁，绕过遮挡的一刻仍可立刻发起演出。
			if can_see.call(foot, target):
				_inside[id] = true
				return id
	return ""


func _zones(anchors: Dictionary, cell: Vector2i) -> String:
	for id in Triggers.AUTO_ON_ENTER:
		if not anchors.has(id):
			continue
		var zone: Rect2i = Triggers.AUTO_ON_ENTER[id]
		var offset: Vector2i = cell - anchors[id]
		# 正门南行仍走两格。若刚出檐就横穿街面，越过门前空地两端也算踏入包围。
		var flanked: bool = id == "ambush_scout" and offset.y == zone.position.y - 1 \
			and (offset.x < zone.position.x or offset.x >= zone.end.x)
		if not flanked and not zone.has_point(offset):
			_release(id)
			continue
		if not _inside.has(id) and _map.visible(id):
			_inside[id] = true
			return id
	for id in Triggers.TRIGGER_ZONE:
		if not anchors.has(id):
			continue
		if not _inside_zone(cell, anchors[id], Triggers.TRIGGER_ZONE[id], id) or requires_interact(id):
			continue
		if id == "t1_zhoucang" and _map.visible("t1_shadow"):
			# 也可能由东面绕入林地，此时不会经过西面的树影气泡。
			var flags: Dictionary = _flow.state.worldFlags
			flags.FLAG_T1_SEEK_COURIER = false
			_flow.mark("FLAG_T1_FOREST_TRAIL")
			_flow.mark("FLAG_T1_ZHOU_SPOTTED")
			_flow.save()
		if _map.visible(id):
			_inside[id] = true
			return id
	return ""


## 撤回时可以退回檐下、回客栈整备。不能保持重入锁一路走出包围圈。
func retreating() -> bool:
	return _flow.state.currentMapId == "zhuojun_inn" and _flow.state.currentSeason == "T0" \
		and _flow.state.t0Stage == 1 and _flow.state.get("retryTrigger", "") == "ambush_scout"


func toward_inn(cell: Vector2i) -> bool:
	var anchor: Vector2i = _anchors.zhuojun_inn.ambush_scout
	var zone: Rect2i = Triggers.AUTO_ON_ENTER.ambush_scout
	var center := anchor.x + zone.get_center().x
	var pos: Dictionary = _flow.state.playerPos
	var here := Grid.cell(Vector2(pos.x, pos.y))
	if cell.y < anchor.y - 1 or cell.y < here.y:
		return true
	return cell.y == here.y and absi(cell.x - center) <= absi(here.x - center)


func _inside_zone(cell: Vector2i, anchor: Vector2i, rect: Rect2i, id: String) -> bool:
	if not rect.has_point(cell - anchor):
		_release(id)
		return false
	return not _inside.has(id)


func _peaceful_hints(anchors: Dictionary, foot: Vector2, can_see: Callable) -> void:
	for id in Triggers.CLUE_HINTS:
		if anchors.has(id) and _nearby(id, Grid.middle(anchors[id]), foot, REACH, can_see):
			_flow.bubble(Triggers.CLUE_HINTS[id])
			return
	if _region == "guangzong_camp" and not _has("FLAG_T1_FOREST_TRAIL"):
		if _nearby("t1_shadow", Grid.middle(anchors.t1_shadow), foot, 3.0 * Grid.TILE, can_see):
			var flags: Dictionary = _flow.state.worldFlags
			flags.FLAG_T1_SEEK_COURIER = false
			_flow.discover("FLAG_T1_FOREST_TRAIL", "墨衡　林子里有人！沿树影向东潜近，别惊动他。")


func _nearby(id: String, target: Vector2, foot: Vector2, reach: float, can_see: Callable) -> bool:
	var distance := foot.distance_squared_to(target)
	if distance > (reach + RELEASE) * (reach + RELEASE):
		_hinted.erase(id)
		return false
	if distance > reach * reach or _hinted.has(id) or not _map.visible(id):
		return false
	if not can_see.call(foot, target):
		return false
	_hinted[id] = true
	return true
