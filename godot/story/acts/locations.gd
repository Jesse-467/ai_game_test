extends RefCounted
## 每帧只检查本地图的自动拦截，不通过点击、摄影机或任务文字猜测角色位置。
const Flow = preload("res://story/story_flow.gd")
const Grid = preload("res://world/grid.gd")
const Pages = preload("res://story/acts/pages.gd")

var _flow: Flow
var _pages: Pages
var _data := {}
var _entries := {}
var _near := {}
var _inside := {}
var _notices := {}
var _heard := {}
var _area := ""


func _init(flow: Flow, pages: Pages) -> void:
	_flow = flow
	_pages = pages
	for location in flow.db.MAPS.values():
		if not location.themes.has(flow.state.currentSeason):
			continue
		for actor in location.npcs:
			if _data.has(actor.id):
				push_error("本幕地图有重复的剧情地点编号 %s，保留首处。" % actor.id)
				continue
			_data[actor.id] = {"map": location.id, "cell": Vector2i(actor.x, actor.y)}


func dispose() -> void:
	_entries.clear()
	_pages = null
	_flow = null


func register(id: String, need: Variant, done: String, target: Variant, range_or_box: Variant) -> void:
	if not _data.has(id):
		push_error("地点表缺少 %s" % id)
		return
	if _entries.has(id):
		push_error("同一幕重复登记剧情地点 %s，保留首次登记。" % id)
		return
	var map_id: String = _data[id].map
	var auto: bool = range_or_box is Rect2i or float(range_or_box) > 0
	_entries[id] = {
		"need": need, "done": done, "target": target, "reach": range_or_box, "manual": not auto,
	}
	if auto:
		if not _near.has(map_id):
			_near[map_id] = []
		_near[map_id].append(id)


## 提示依附于已注册的点，既不发证物，也不改变交互方式。纯声景可以隔墙传来。
func notice(id: String, words: String = "", cue: String = "", tiles: float = 1.5, until: String = "") -> void:
	if not _entries.has(id):
		return
	var area: String = _data[id].map
	var nearby: Array = _notices.get_or_add(area, [])
	nearby.append({"id": id, "words": words, "cue": cue, "radius": tiles * Grid.TILE, "until": until})


func _ambient(foot: Vector2, sight: Callable) -> void:
	for item in _notices.get(_area, []):
		var id: String = item.id
		if not item.until.is_empty() and _flow.has_flag(item.until):
			continue
		var at := Grid.middle(_data[id].cell)
		var dist := foot.distance_squared_to(at)
		var radius: float = item.radius
		if dist > (radius + 2.0 * Grid.TILE) ** 2:
			_heard.erase(id)
		if dist > radius * radius or _heard.has(id) or not visible(id):
			continue
		if not item.words.is_empty() and not sight.call(foot, at):
			continue
		_heard[id] = true
		if not item.cue.is_empty():
			_flow.sound(item.cue)
		if not item.words.is_empty():
			_flow.bubble(item.words)
		return


func _met(need: Variant) -> bool:
	if need is Callable:
		return need.call()
	if need is Array:
		for key in need:
			if not _met(key):
				return false
		return true
	if need.is_empty():
		return true
	return not _flow.has_flag(need.substr(1)) if need.begins_with("!") else _flow.has_flag(need)


func local(id: String) -> bool:
	return _entries.has(id) and _data[id].map == _flow.state.currentMapId


func region_for(id: String) -> String:
	return _data[id].map if _entries.has(id) else ""


## 在登记剧情与计算退路时共用本幕蓝图的逻辑格，与镜头和人物的临时演出位置无关。
func cell_for(id: String) -> Vector2i:
	return _data[id].cell


func visible(id: String) -> bool:
	if not local(id):
		return false
	var entry: Dictionary = _entries[id]
	return (entry.done.is_empty() or not _flow.has_flag(entry.done)) and _met(entry.need)


func manual(id: String) -> bool:
	return _entries.has(id) and _entries[id].manual


## 同一个人物会从接洽变成交还、从问话变成复问。按登记次序取首个已满足的称呼。
func verbs(id: String, cases: Dictionary) -> void:
	if _entries.has(id):
		_entries[id].verbs = cases


func badge(id: String, fallback: String) -> String:
	if not local(id):
		return fallback
	var cases: Dictionary = _entries[id].get("verbs", {})
	for flag in cases:
		if _flow.has_flag(flag):
			return cases[flag]
	return fallback


func activate(id: String) -> void:
	if visible(id):
		_pages.follow(_entries[id].target)


## 连战或告警可能把人拖进远处的战斗。仅当脚下仍在同一警戒区内，才要求退出后再来。
func hold(id: String) -> bool:
	if not visible(id) or manual(id):
		return false
	var state := _flow.state
	var foot := Vector2(state.playerPos.x, state.playerPos.y)
	var center: Vector2i = _data[id].cell
	var reach = _entries[id].reach
	if reach is Rect2i:
		if not reach.has_point(Grid.cell(foot) - center):
			return false
	elif foot.distance_squared_to(Grid.middle(center)) > (float(reach) * Grid.TILE) ** 2:
		return false
	state.retryTrigger = id
	_inside[id] = true
	return true


## 火把自身会移动。撤回布阵后，巡兵绕回同一格不能当成玩家主动重入。
## 舍去取景、步态等瞬时量，只记当前地区的一个物理格，读档仍可原地整备。
func hold_patrol() -> void:
	_flow.patrol.hold(_flow.state)


func patrol_held() -> bool:
	return _flow.patrol.held()


## 换图后宿主会先建场并存档，下一帧才处理移动。第一次读取地点时就要清掉异地的重入锁。
func sync_region() -> void:
	var map_id: String = _flow.state.currentMapId
	if _area == map_id:
		return
	_flow.patrol.sync(_flow.state)
	_area = map_id
	_inside.clear()
	_heard.clear()
	var retry: String = _flow.state.get("retryTrigger", "")
	if retry.is_empty():
		return
	if retry in _near.get(map_id, []):
		_inside[retry] = true
	else:
		_flow.state.erase("retryTrigger")


func approach(cell: Vector2i, foot: Vector2, sight: Callable) -> bool:
	sync_region()
	for id in _near.get(_area, []):
		var radius = _entries[id].reach
		var step: Vector2i = _data[id].cell
		var reached := false
		var left := false
		if radius is Rect2i:
			reached = radius.has_point(cell - step)
			left = not reached
		else:
			var target := Grid.middle(step)
			var distance := foot.distance_squared_to(target)
			var limit := float(radius) * Grid.TILE
			left = distance > (limit + Grid.TILE * 0.5) ** 2
			if distance <= limit * limit and not _inside.has(id) and visible(id):
				reached = sight.call(foot, target)
		if left and _inside.erase(id) and _flow.state.get("retryTrigger", "") == id:
			_flow.state.erase("retryTrigger")
			_flow.refresh()
		if reached and not _inside.has(id) and visible(id):
			_inside[id] = true
			activate(id)
			return true
	_ambient(foot, sight)
	return false
