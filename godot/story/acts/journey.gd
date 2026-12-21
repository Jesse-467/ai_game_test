extends RefCounted
## 时节和地图端口。每次换幕重组本幕台本，前幕只读取已确认的选择和所持凭据。
const Flow = preload("res://story/story_flow.gd")
const Seasons = preload("res://core/seasons.gd")
const Pages = preload("res://story/acts/pages.gd")
const Locations = preload("res://story/acts/locations.gd")
const Section = preload("res://story/acts/section.gd")
const Evidence = preload("res://story/evidence.gd")
const Travel = preload("res://story/travel_rules.gd")
const ROUTES := {
	"T1": ["FLAG_T1_ZHANGLIANG_DEFEATED", "T2"],
	"T2": ["FLAG_T2_YINGCHUAN_CLEARED", "T3"],
	"T3": ["FLAG_T3_COMPLETED", "T4"],
	"T4": ["FLAG_T4_COMPLETED", "T5"],
	"T5": ["FLAG_T5_COMPLETED", "T6"],
	"T6": ["FLAG_T6_COMPLETED", "T7"],
}
const OPENING := {
	"T2": ["changshe_outskirts", "中平元年 · 五月",
		"中平元年五月，黄巾渠帅波才拥众十万，围左中郎将皇甫嵩于长社。旌旗蔽日，豫州告急。\n\n林昭、苏清漪、赵云、墨衡携卢植荐信与颍川腰牌，四骑并肩南驰。"],
	"T3": ["guangzong_front", "中平元年 · 秋",
		"秋雨连绵，槛车南行。广宗将破，卢植却被免职押解赴京。"],
	"T4": ["luoyang", "中平六年 · 夏",
		"黄巾风波暂歇，五年磨剑，燕赵故人再入洛阳。"],
	"T5": ["luoyang", "中平六年 · 秋",
		"洛阳宫门血迹未干，董卓已率西凉铁骑长驱入京。"],
	"T6": ["suanzao", "初平元年 · 春",
		"关东十八路诸侯会盟酸枣。孙坚率长沙义军孤身北上阳人，直扑董卓主力。\n\n密报接踵而至，裴无咎麾下的暗司在盟军大营与洛阳之间频频现身。"],
	"T7": ["changan", "初平三年 · 春",
		"初平三年三月，长安。九年风霜，一行人终于循着师父的行踪来到关中。"],
}
const CHAPTERS := {
	"T2": [
		preload("res://story/acts/t2/changshe.gd"),
		preload("res://story/acts/t2/academy.gd"),
		preload("res://story/acts/t2/school_search.gd"),
		preload("res://story/acts/t2/jiwu.gd"),
		preload("res://story/acts/t2/plague.gd"),
		preload("res://story/acts/t2/shrine.gd"),
	],
	"T3": [
		preload("res://story/acts/t3/convoy.gd"),
		preload("res://story/acts/t3/taixing.gd"),
		preload("res://story/acts/t3/wancheng.gd"),
	],
	"T4": [
		preload("res://story/acts/t4/luoyang.gd"),
		preload("res://story/acts/t4/court.gd"),
		preload("res://story/acts/t4/beihai.gd"),
		preload("res://story/acts/t4/headquarters.gd"),
		preload("res://story/acts/t4/secrets.gd"),
	],
	"T5": [
		preload("res://story/acts/t5/curfew.gd"),
		preload("res://story/acts/t5/bridge.gd"),
	],
	"T6": [
		preload("res://story/acts/t6/alliance.gd"),
		preload("res://story/acts/t6/aid.gd"),
		preload("res://story/acts/t6/ruins.gd"),
		preload("res://story/acts/t6/hangu.gd"),
		preload("res://story/acts/t6/secrets.gd"),
	],
	"T7": [
		preload("res://story/acts/t7/changan.gd"),
		preload("res://story/acts/t7/meiwu.gd"),
		preload("res://story/acts/t7/jail.gd"),
		preload("res://story/acts/t7/gate.gd"),
	],
}

var _flow: Flow
var _season := ""
var _pages: Pages
var _sites: Locations
var _sections: Array[Section] = []
var _reason := ""


func _init(flow: Flow) -> void:
	_flow = flow


func dispose() -> void:
	_clear_chapter()
	_flow = null


func _clear_chapter() -> void:
	if _pages != null:
		_pages.dispose()
		_pages = null
	if _sites != null:
		_sites.dispose()
		_sites = null
	for section in _sections:
		section.dispose()
	_sections.clear()
	_season = ""
	_reason = ""


func active() -> bool:
	if _flow == null or _flow.state.currentSeason not in CHAPTERS:
		return false
	if _flow.state.currentSeason != _season:
		_clear_chapter()
		_season = _flow.state.currentSeason
		_pages = Pages.new(_flow)
		_sites = Locations.new(_flow, _pages)
		for script in CHAPTERS[_season]:
			var chapter: Section = script.new(_flow, _pages, _sites)
			chapter.install()
			_sections.append(chapter)
	_sites.sync_region()
	return true


func transition() -> void:
	var state := _flow.state
	if not _flow.pending.is_empty() or state.currentSeason not in ROUTES:
		return
	var route: Array = ROUTES[state.currentSeason]
	if not _flow.has_flag(route[0]) or not CHAPTERS.has(route[1]):
		return
	state.erase("storyLead")
	state.erase("retryTrigger")
	state.currentSeason = route[1]
	active()
	_flow.save(_season.to_lower() + "_scroll")
	_scroll()


func _scroll() -> void:
	var entry: Array = OPENING[_season]
	# 初次赴任或重看未落地的卷轴都用山河志卷首题签，不能提前道出后半幕变故。
	var chapter := Seasons.entry(_season)
	var title := String(chapter.get("openingTitle", chapter.get("title", ""))).replace("·", " · ")
	_flow.intermission(entry[1], title, entry[2], _arrive.bind(_flow.pending))


func _arrive(code: String) -> void:
	if _flow == null or code != _flow.pending:
		return
	_flow.travel(OPENING[_season][0], _season.to_lower() + "_arrival")
	_pages.resume()


func resume() -> bool:
	if _flow.pending == _season.to_lower() + "_scroll":
		_scroll()
		return true
	if _pages.resume():
		return true
	_flow.state.erase("pendingStory")
	for section in _sections:
		if section.recover_alarm() or section.recover_meal() or section.recover():
			return true
	return false


func guide() -> Array:
	var retry: String = _flow.state.get("retryTrigger", "")
	if not retry.is_empty() and _sites.visible(retry):
		return ["", "先退开几步整备，再回到此处"]
	var side: Array = []
	for section in _sections:
		if side.is_empty():
			side = section.side_guide()
		var task := section.guide()
		if not task.is_empty():
			return _regional(task) if side.is_empty() else _paired(side, task)
	if not side.is_empty():
		return _regional(side)
	return ["", "闲步山河，探访故人"]


## 封路时只给眼下能去的地方，两事同地共用一个地名。已可启程时保留具体辞行处。
func _paired(side: Array, main: Array) -> Array:
	var here := _region_of(side)
	var there := _region_of(main)
	if not here.is_empty() and not Travel.restricted_reason(_flow.state, here).is_empty():
		return _regional(main)
	var current := _regional(side)
	var reminder: String = main[1]
	if there not in ["", here, _flow.state.currentMapId]:
		if not Travel.restricted_reason(_flow.state, there).is_empty():
			return current
		if not ROUTES.has(_season) or not _flow.has_flag(ROUTES[_season][0]):
			reminder = "正事可往%s" % _flow.region_name(there)
	return [current[0], "%s\n%s" % [current[1], reminder]]


## 寻踪和潜行可以只给地区，不标出解谜所需的物件。第三项仅在这种提示中使用。
func _region_of(task: Array) -> String:
	return task[2] if task.size() > 2 else _sites.region_for(task[0])


func _regional(task: Array) -> Array:
	var area := _region_of(task)
	if area.is_empty() or area == _flow.state.currentMapId:
		return [task[0], task[1]]
	var reason := Travel.restricted_reason(_flow.state, area)
	if not reason.is_empty():
		return ["", reason]
	return [task[0], _flow.regional_hint(area, task[1])]


func pending_matters() -> PackedStringArray:
	var result := PackedStringArray()
	for section in _sections:
		section.pending_matters(result)
	return result


func visible(id: String) -> bool:
	return _sites.visible(id)


func manual(id: String) -> bool:
	return _sites.manual(id)


func badge(id: String, fallback: String) -> String:
	return _sites.badge(id, fallback)


func activate(id: String) -> void:
	_sites.activate(id)


func allows_step(cell: Vector2i) -> bool:
	for section in _sections:
		_reason = section.barred(cell)
		if not _reason.is_empty():
			return false
	return true


func deny_reason() -> String:
	return _reason


func approach(cell: Vector2i, foot: Vector2, sight: Callable, delta: float) -> bool:
	for section in _sections:
		if section.observe(cell, delta):
			return true
	return _sites.approach(cell, foot, sight)


func spotted() -> bool:
	for section in _sections:
		if section.spotted():
			return true
	return false


func status_line() -> String:
	for section in _sections:
		var text := section.status_line()
		if not text.is_empty():
			return text
	return ""


func can_open(id: String) -> bool:
	if _flow.in_battle or not _flow.pending.is_empty() or not Evidence.owns(_flow.state, id):
		return false
	for section in _sections:
		if section.can_open(id):
			return true
	return false


func open_item(id: String) -> void:
	if not can_open(id):
		return
	for section in _sections:
		if section.can_open(id):
			section.open_item(id)
			return
