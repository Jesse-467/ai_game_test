extends RefCounted
## 地图持有这一模型。people 中的字典终生复用，绘制、点击与镜头由地图端处理。
## 居民只读取剧情变量，不写存档，不占用战斗和剧情所用的随机序列。

const Cast = preload("res://town/cast.gd")
const PublicSpace = preload("res://town/public_space.gd")
const Placement = preload("res://town/placement.gd")
const Walker = preload("res://town/walker.gd")
const Voices = preload("res://town/voices.gd")
const Crossings = preload("res://town/crossings.gd")
const BOOKS := {
	"zhuojun_inn": preload("res://town/content/zhuojun.gd"),
	"yantai_academy": preload("res://town/content/yantai_academy.gd"),
	"jisheng_hall": preload("res://town/content/pharmacy.gd"),
	"zhuo_office": preload("res://town/content/zhuo_office.gd"),
	"changshan_village": preload("res://town/content/changshan.gd"),
	"guangzong_camp": preload("res://town/content/guangzong.gd"),
	"changshe_outskirts": preload("res://town/content/changshe_outskirts.gd"),
	"yingchuan_academy": preload("res://town/content/yingchuan_academy.gd"),
	"changshe_market": preload("res://town/content/changshe_market.gd"),
	"jiwu_valley": preload("res://town/content/jiwu_valley.gd"),
	"herb_valley": preload("res://town/content/herb_valley.gd"),
	"yingchuan_shrine": preload("res://town/content/yingchuan_shrine.gd"),
	"guangzong_front": preload("res://town/content/guangzong_front.gd"),
	"wancheng": preload("res://town/content/wancheng.gd"),
	"luoyang": preload("res://town/content/luoyang.gd"),
	"yingchuan_court": preload("res://town/content/yingchuan_court.gd"),
	"beihai": preload("res://town/content/beihai.gd"),
	"luoyang_curfew": preload("res://town/content/luoyang_curfew.gd"),
	"chenliu_bridge": preload("res://town/content/chenliu_bridge.gd"),
	"suanzao": preload("res://town/content/suanzao.gd"),
	"yangren": preload("res://town/content/yangren.gd"),
	"luoyang_ruins": preload("res://town/content/luoyang_ruins.gd"),
	"hangu": preload("res://town/content/hangu.gd"),
	"changan": preload("res://town/content/changan.gd")
}
const SEARCH_INTERVAL := 0.075
const STORY_INTERVAL := 0.5

var people: Array[Dictionary] = []

var _map_id: String
var _state: Dictionary
var _grounds: Dictionary
var _route: Callable
var _actors: Dictionary = {}
var _voices: Voices
var _crossings := Crossings.new()
var _focused: Walker
var _motion_rng := RandomNumberGenerator.new()
var _speech_rng := RandomNumberGenerator.new()
var _search_in := 0.0
var _story_in := 0.0
var _story_hash: int


func setup(map_id: String, state: Dictionary, route: Callable, stand: Callable,
		location: Dictionary = {}, can_stand: Callable = Callable(),
		clear_segment: Callable = Callable(), decor: Array[Rect2] = []) -> void:
	people.clear()
	_actors.clear()
	_focused = null
	_map_id = PublicSpace.schedule(map_id, state)
	_state = state
	_grounds = location.get("grounds", {})
	_route = route
	_search_in = 0.0
	_story_in = STORY_INTERVAL
	_story_hash = _progress()
	_motion_rng.seed = hash([map_id, "motion"])
	_speech_rng.seed = hash([map_id, "speech"])
	_voices = Voices.new(_speech_rng, clear_segment)
	_crossings = Crossings.new(clear_segment)
	var cast := _gather()
	if cast.members.is_empty():
		return
	var placement := Placement.new(_map_id, stand, location, can_stand, decor)
	var schedules := placement.plan(cast)
	for resident in cast.members:
		var stops: Array = schedules[resident.id]
		if stops.is_empty():
			continue
		var actor := Walker.new(resident, stops, _motion_rng, placement.passages, can_stand,
				clear_segment, placement.space)
		_actors[resident.id] = actor
		people.append(actor.view)


## 近身交谈时只暂停该居民的行程，绝不替玩家走向目标。
func focus(id: String = "") -> void:
	# 玩家已选择眼前的交谈或调查，不在对话结束时重放刚才的街谈和未说出的后半句。
	if not id.is_empty() and _voices:
		_voices.clear_pending()
	var person: Walker = _actors.get(id)
	if _focused == person:
		return
	if _focused != null:
		_focused.focused = false
	_focused = person
	if _focused != null:
		_focused.focused = true


func tick(delta: float, player: Vector2, visible: Rect2, animals: Array[Dictionary] = [],
		escorts: Array[Dictionary] = []) -> void:
	if people.is_empty() or delta <= 0.0:
		return
	var dt := minf(delta, 0.2)
	_story_in -= dt
	if _story_in <= 0.0:
		refresh_story()
	_crossings.update(dt, _actors, visible, animals, escorts, player)
	_walk(dt, player, visible)
	_voices.step(dt, _actors, player, visible)


func _walk(delta: float, player: Vector2, visible: Rect2) -> void:
	# 一次至多计算一条新路径。优先处理镜头附近的人，其余人沿已缓存的路线巡游。
	_search_in -= delta
	var next: Walker
	var best := INF
	for id in _actors:
		var actor: Walker = _actors[id]
		actor.step(delta, player)
		if _search_in > 0.0 or not actor.needs_path or actor.focused or actor.aside:
			continue
		var at: Vector2 = actor.view.pos
		var score := at.distance_to(player) + (0.0 if visible.has_point(at) else 2000.0)
		if score < best:
			best = score
			next = actor
	if next != null:
		next.plan(_route)
		_search_in = SEARCH_INTERVAL


func _gather() -> Cast:
	var book := Cast.new(_map_id, _state, _grounds)
	if BOOKS.has(_map_id):
		BOOKS[_map_id].populate(book)
	return book


func _progress() -> int:
	return hash([
		_state.get("currentSeason"), _state.get("t0Stage"), _state.get("t1Stage"),
		_state.get("worldFlags", {}), _state.get("openedChests", {})
	])


## 由场景刷新与低频轮询共用。活动者不变时保留整段交谈和个人发言时钟。
func refresh_story() -> void:
	_story_in = STORY_INTERVAL
	if _actors.is_empty():
		return
	var revision := _progress()
	if _story_hash == revision:
		return
	# 援村、修水车等进展立刻反映在乡谈里，保留人物坐标和已有的路段缓存。
	_story_hash = revision
	var cast := _gather()
	var changed := false
	for resident in cast.members:
		var actor: Walker = _actors.get(resident.id)
		if actor and not actor.same_response(resident):
			actor.update_story(resident)
			changed = true
	# 与街坊无关的举证进度或拾物不打断对话，也不重置气泡计时器。
	if changed:
		_voices.clear_pending()
