extends RefCounted
## 迷雾存档使用逻辑格子，而非相机与投影后的屏幕坐标。
## 同一区域可包含剧情人物和临时居民，按稳定的字符串标识保存所见。

const Fields = preload("res://persistence/fields.gd")
const Grid = preload("res://world/grid.gd")
const CELLS := Grid.SIZE.x * Grid.SIZE.y
const BYTES := (CELLS + 7) >> 3


static func read(value: Variant, maps: Dictionary, fields: Fields) -> Dictionary:
	var result := {}
	var source := fields.record(value, "探索记录")
	for id in source:
		if not maps.has(id):
			fields.reject("未找到探索记录所属的据点。")
			return {}
		var entry := fields.record(source[id], "据点足迹")
		var tiles = entry.get("tiles")
		if not tiles is String or not _valid_tiles(tiles):
			fields.reject("舆图足迹不完整。")
			return {}
		var actors := fields.array(entry.get("actors"), CELLS, "已见人物")
		var seen := {}
		var ids: Array[String] = []
		for actor in actors:
			var actor_id := fields.identifier(actor, "舆图人物")
			if actor_id.is_empty() or actor_id.length() > 128 or seen.has(actor_id):
				fields.reject("舆图人物记录有误。")
				return {}
			seen[actor_id] = true
			ids.append(actor_id)
		result[id] = {"tiles": tiles, "actors": ids}
	return result


static func _valid_tiles(value: String) -> bool:
	if value.length() != ceili(BYTES / 3.0) * 4:
		return false
	var raw := Marshalls.base64_to_raw(value)
	return raw.size() == BYTES and Marshalls.raw_to_base64(raw) == value
