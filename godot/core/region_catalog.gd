@tool
extends RefCounted
## 编辑器、正式冒险及单场景漫游共用地区数据。剧情条目按章拆分，只在入口合并一次。
const Grounds = preload("res://core/grounds.gd")
const Store = preload("res://core/json_store.gd")
const SOURCE := "res://data/regions.json"


static func load_maps() -> Dictionary:
	var catalog := Store.read(SOURCE)
	var maps: Dictionary = catalog.MAPS
	for book in catalog.pointSources:
		var pages: Dictionary = Store.read(book).get("STORY_POINTS", {})
		for region in pages:
			if not maps.has(region):
				push_error("剧情点所属地区未登记 %s · %s" % [book, region])
				continue
			maps[region].npcs.append_array(pages[region])
	for location: Dictionary in maps.values():
		location.grounds = Grounds.for_location(location)
	return maps


static func season_for(location: Dictionary, requested: String) -> String:
	return requested if location.themes.has(requested) else location.unlockSeason


static func display_region(location: Dictionary, state: Dictionary) -> String:
	return _display(location, state, "region")


static func display_name(location: Dictionary, state: Dictionary) -> String:
	return _display(location, state, "name")


## 先找发生过的地方事件，再看时节。主界面和行脚图始终讲述同一处的近况。
static func display_description(location: Dictionary, state: Dictionary) -> String:
	var flags: Dictionary = state.get("worldFlags", {})
	var era: String = state.get("currentSeason", "")
	for entry in location.get("notices", []):
		if entry.has("season") and entry.season != era:
			continue
		if entry.has("flag") and not flags.get(entry.flag, false):
			continue
		return entry.desc
	return _display(location, state, "desc")


static func _display(location: Dictionary, state: Dictionary, field: String) -> String:
	var replacement: Dictionary = location.get("change", {})
	if replacement.has(field) and state.get("worldFlags", {}).get(replacement.flag, false):
		return replacement.get(field, location[field])
	return location.get(field, "")
