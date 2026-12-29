extends RefCounted
## 只为这次打开的证物袋编目。可拆阅由剧情现场决定，画册仅提供年代和原画。
const Evidence = preload("res://story/evidence.gd")
const ALL := "all"
const SEASON := "season"
const OPEN := "open"

var records := {}
var _all: Array[Dictionary] = []
var _season: Array[Dictionary] = []
var _open: Array[Dictionary] = []


func _init(db: Dictionary, state: Dictionary, can_open: Callable) -> void:
	var origins := _origins(db.ARCHIVE_ART)
	_all = Evidence.collect(state)
	_all.reverse()
	for item in _all:
		# collect 返回随行札记的副本。筛选信息不进入证物表和行程存档。
		var origin: Dictionary = origins.get(item.id, {})
		item.season = origin.get("season", "")
		item.scene = origin.get("scene", "oil_lamp")
		item.openable = can_open.call(item.id)
		records[item.id] = item
		if item.season == state.currentSeason:
			_season.append(item)
		if item.openable:
			_open.append(item)


static func _origins(art: Dictionary) -> Dictionary:
	var result := {}
	for season in art:
		for entry in art[season]:
			for id in entry.get("proof", []):
				if not result.has(id):
					result[id] = {"season": season, "scene": entry.scene}
	return result


func count(filter: String) -> int:
	return entries(filter).size()


func entries(filter: String) -> Array[Dictionary]:
	match filter:
		SEASON: return _season
		OPEN: return _open
		_: return _all


func available(filter: String) -> bool:
	match filter:
		SEASON: return not _season.is_empty() and _season.size() < _all.size()
		OPEN: return not _open.is_empty()
		_: return filter == ALL


func selection(filter: String, previous: String) -> Dictionary:
	var shown := entries(filter)
	if shown.is_empty():
		return {}
	for item in shown:
		if item.id == previous:
			return item
	return shown.front()
