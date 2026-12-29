extends RefCounted
## 地区表给出有效时节，剧情提供已经知道的去处与临时限制。
## 看过的旧地可以查阅，跨区行程必须同时满足三个条件。

const Travel = preload("res://story/travel_rules.gd")
const Thresholds = preload("res://core/thresholds.gd")

var _maps: Dictionary
var _order: Dictionary = {}
var _seasons: Dictionary = {}


func _init(catalog: Dictionary) -> void:
	_maps = catalog.MAPS
	for season in catalog.TIMELINE:
		_order[season.id] = _order.size()
		_seasons[season.id] = season


func era(season: String) -> String:
	return _seasons.get(season, {}).get("era", "")


func year(season: String) -> String:
	return _seasons.get(season, {}).get("year", "")


func compare_season(left: String, right: String) -> int:
	return int(_order.get(left, -1)) - int(_order.get(right, -1))


## 取景兼容用的冬季主题不能作为到访记录。涿郡冬春共用地形，春日回访只据本季实证。
func recorded(state: Dictionary, id: String, season: String) -> bool:
	if not _maps.has(id) or is_interior(id) or season not in _maps[id].themes:
		return false
	if compare_season(season, _maps[id].unlockSeason) < 0 or compare_season(season, state.currentSeason) > 0:
		return false
	if state.currentMapId == id and state.currentSeason == season:
		return true
	var footprints: Dictionary = state.get("exploration", {})
	if id == "zhuojun_inn" and season == "T1":
		if state.worldFlags.get("FLAG_T1_ZHUO_VISITED", false) or \
				(state.currentSeason == "T1" and is_interior(state.currentMapId)):
			return true
		var seen: Array = footprints.get(id, {}).get("actors", [])
		return "t1_liubei" in seen or "t1_guanyu" in seen or state.worldFlags.get("FLAG_T1_LIUBEI_MEETING", false)
	return footprints.has(id)


func last_visit(state: Dictionary, id: String) -> String:
	var latest := ""
	for season in _seasons:
		if recorded(state, id, season):
			latest = season
	return latest


## 附院在本地各自保存脚点和探索记录，不列入风物、驿路或跨城旅行。
func is_interior(id: String) -> bool:
	return not String(_maps.get(id, {}).get("parentMap", "")).is_empty()


func can_unroll(state: Dictionary) -> bool:
	return state.get("pendingStory", "").is_empty() and not is_interior(state.currentMapId)


static func restricted_reason(state: Dictionary, target_id: String) -> String:
	if state.currentSeason != "T1":
		return Travel.restricted_reason(state, target_id)
	var flags: Dictionary = state.worldFlags
	if target_id != "changshan_village" and not flags.get("FLAG_T1_ZHAOYUN_JOINED", false):
		return "赵云尚未辞乡" if flags.get("FLAG_T1_BRIDGE_SAVED", false) else "村中乡亲尚待援手"
	if target_id != "guangzong_camp":
		if flags.get("FLAG_T1_GRANARY_FIRE", false) and not flags.get("FLAG_T1_MOHENG_JOINED", false):
			return "西仓火急，暂不可远行"
		if flags.get("FLAG_T1_NIGHT_ALERT", false) and not flags.get("FLAG_T1_BOSS_WON", false):
			return "夜袭未退，暂不可远行"
	return ""


func current(state: Dictionary, id: String) -> bool:
	if not _maps.has(id) or not _maps[id].themes.has(state.currentSeason):
		return false
	if is_interior(id) and not Thresholds.may_cross(state):
		return false
	var required: String = _maps[id].unlockSeason
	if not _order.has(required) or compare_season(state.currentSeason, required) < 0:
		return false
	if state.currentSeason == "T1" and id == "guangzong_camp" and not state.worldFlags.get("FLAG_T1_ZHAOYUN_JOINED", false):
		return false
	return Travel.visible(state, id)


func stops(state: Dictionary) -> Array[String]:
	var result: Array[String] = []
	if not can_unroll(state):
		return result
	for id in _maps:
		if not is_interior(id) and (state.currentMapId == id or current(state, id)):
			result.append(id)
	return result


func past(state: Dictionary) -> Array[String]:
	var result: Array[String] = []
	if not can_unroll(state):
		return result
	var by_season := {}
	for id in state.get("exploration", {}):
		if id == state.currentMapId or current(state, id):
			continue
		var visit := last_visit(state, id)
		if visit.is_empty():
			continue
		if not by_season.has(visit):
			by_season[visit] = []
		by_season[visit].append(id)
	var eras := _seasons.keys()
	eras.reverse()
	for season in eras:
		result.append_array(by_season.get(season, []))
	return result


func accessible(state: Dictionary, id: String) -> bool:
	return can_unroll(state) and not is_interior(id) and current(state, id) and restricted_reason(state, id).is_empty()


func can_travel(state: Dictionary, id: String) -> bool:
	return state.currentMapId != id and accessible(state, id)
