extends RefCounted
const Limits = preload("res://core/limits.gd")
## 进度与地理约束。坐标直接存放大地图的世界像素，入口不对存档做位移。

const Thresholds = preload("res://core/thresholds.gd")
const Seasons = preload("res://core/seasons.gd")
const Legacy = preload("res://core/legacy.gd")
const Fields = preload("res://persistence/fields.gd")
const Grid = preload("res://world/grid.gd")
const Triggers = preload("res://story/content/triggers.gd")
const Leads = preload("res://story/leads.gd")

var _fields: Fields
var _maps: Dictionary


func _init(catalogue: Dictionary, fields: Fields) -> void:
	_fields = fields
	_maps = catalogue.MAPS


func restore(source: Dictionary, state: Dictionary) -> void:
	var season := _fields.identifier(source.get("currentSeason"), "时节")
	var id := _fields.identifier(source.get("currentMapId"), "据点")
	if Seasons.entry(season).is_empty():
		_fields.reject("存档时节缺失或尚未开放。")
		return
	var map_season := Seasons.map_season(source)
	if not _maps.has(id) or not _maps[id].themes.has(map_season) or (map_season == "T0" and _maps[id].unlockSeason != "T0"):
		_fields.reject("存档据点与当前时节不符。")
		return
	state.currentSeason = season
	state.currentMapId = id
	state.playerPos = _position(source.get("playerPos"))
	state.worldFlags = _fields.switches(source.get("worldFlags"), "", "改命录", Limits.FLAGS)
	state.openedChests = _fields.switches(source.get("openedChests"), "chest_", "机关")
	state.t0Stage = _fields.integer(source.get("t0Stage"), 0, 4, "序章进度")
	state.t1Stage = _fields.integer(source.get("t1Stage"), 0, 2, "第一幕进度")
	if _maps[id].has("parentMap") and not Thresholds.unlocked(state):
		_fields.reject("此处院落尚未开放。")
		return
	_chapter_fields(source, state)
	_check_progress(state)
	if source.has("storyLead"):
		var lead := _fields.identifier(source.storyLead, "追查线索")
		if lead not in Leads.ALL:
			_fields.reject("追查中的线索记录有误。")
			return
		state.storyLead = lead
	if source.has("retryTrigger"):
		var retry := _fields.identifier(source.retryTrigger, "待重新靠近的地点")
		var known := Triggers.RETRY_AT.values().has(retry)
		if season not in ["T0", "T1"]:
			known = _maps[id].npcs.any(func(site): return site.id == retry)
		if not known:
			_fields.reject("待重新靠近的地点记录有误。")
			return
		state.retryTrigger = retry
	if source.has("pendingStory"):
		var scene := _fields.identifier(source.pendingStory, "待续剧情")
		if scene.length() > 64 or not scene.is_valid_ascii_identifier():
			_fields.reject("存档中的待续剧情无效。")
			return
		state.pendingStory = scene


func _chapter_fields(source: Dictionary, state: Dictionary) -> void:
	if source.has("lineup"):
		var company := {}
		for member in state.party:
			company[member.id] = true
		state.lineup = _fields.ids(source.lineup, company, "上阵名册")
		if state.lineup.size() > Limits.LINEUP:
			_fields.reject("同时上阵的侠客不可超过五人。")
	if source.has("storyData"):
		var values := _fields.record(source.storyData, "行程")
		if values.size() > Limits.STORY_VALUES:
			_fields.reject("行程中的记录过多。")
			return
		state.storyData = {}
		for key in values:
			if key.length() > 96 or not key.is_valid_ascii_identifier():
				_fields.reject("行程记录有误。")
				return
			state.storyData[key] = _fields.integer(values[key], -2147483648, 2147483647, "行程")
	if source.has("endingId"):
		var ending := _fields.identifier(source.endingId, "终卷")
		if ending not in Legacy.ENDINGS or state.currentSeason != "T7":
			_fields.reject("终卷与当前时节不符。")
			return
		state.endingId = ending


func _position(value: Variant) -> Dictionary:
	var point := _fields.record(value, "行脚位置")
	return {
		"x": _fields.number(point.get("x"), 0, Grid.EXTENT.x, "横坐标"),
		"y": _fields.number(point.get("y"), 0, Grid.EXTENT.y, "纵坐标"),
		"facing": _fields.integer(point.get("facing", 0), 0, 3, "朝向"),
		"walkFrame": _fields.integer(point.get("walkFrame"), 0, 7, "步态"),
		"animTimer": _fields.number(point.get("animTimer"), 0.0, 1.0e10, "步时"),
	}


func _check_progress(state: Dictionary) -> void:
	var members := {}
	for person in state.party:
		members[person.id] = true
	var winter: bool = state.currentSeason == "T0"
	var later: bool = state.currentSeason not in ["T0", "T1"]
	if (not winter and state.t0Stage != 4) or (winter and state.t1Stage != 0) or (later and state.t1Stage != 2):
		_fields.reject("存档的章节与时节不符。")
	if members.has("shi_a") != (winter and state.t0Stage >= 3):
		_fields.reject("史阿的同行记录与当前章节不符。")
	if winter and (members.has("zhao_yun") or members.has("mo_heng")):
		_fields.reject("队伍记录与当前时节不符。")
	var left: bool = state.worldFlags.get("FLAG_T6_ZHAOYUN_LEFT", false)
	if left and (state.currentSeason not in ["T6", "T7"] or members.has("zhao_yun")):
		_fields.reject("赵云的去留记录与当前行程不符。")
	var events := {
		"FLAG_T0_HELPED_SHIA": state.t0Stage == 4,
		"FLAG_T1_LUZHI_WARNING": state.t1Stage >= 1,
		"FLAG_T1_ZHANGLIANG_DEFEATED": state.t1Stage == 2,
		"FLAG_T1_BRIDGE_SAVED": members.has("zhao_yun") or left,
		"FLAG_T1_MOHENG_JOINED": members.has("mo_heng"),
	}
	for flag in events:
		if state.worldFlags.get(flag, false) != events[flag]:
			_fields.reject("存档的改命记录与队伍或剧情进度不符。")
	if state.worldFlags.get("FLAG_T1_ZHAOYUN_JOINED", false) and not members.has("zhao_yun") and not left:
		_fields.reject("赵云辞乡后缺少同行记录。")
