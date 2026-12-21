extends RefCounted
## 时节顺序与年号共用山河志年表。将显示文字与剧情许可分开，行脚入口仍由故事决定。
static var _timeline: Dictionary = {}


static func configure(records: Array) -> void:
	_timeline = {}
	for record in records:
		_timeline[record.id] = record


static func era(season: String) -> String:
	return _timeline.get(season, {}).get("era", "")


static func current_era(state: Dictionary) -> String:
	if state.currentSeason == "T7" and state.get("worldFlags", {}).get("FLAG_T7_JAIL_DONE", false):
		return "初平三年·夏初"
	return era(state.currentSeason)


static func entry(season: String) -> Dictionary:
	return _timeline.get(season, {})


static func previous(season: String) -> String:
	var order := _timeline.keys()
	var index := order.find(season)
	return order[index - 1] if index > 0 else ""


static func is_scroll(state: Dictionary) -> bool:
	var id: String = state.currentSeason
	var code := String(state.get("pendingStory", ""))
	return (id == "T1" and code == "spring_scroll") or code == id.to_lower() + "_scroll"


static func map_season(state: Dictionary) -> String:
	if is_scroll(state):
		return previous(state.currentSeason)
	return state.currentSeason
