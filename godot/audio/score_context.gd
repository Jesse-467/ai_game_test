extends RefCounted
## 声音只读当前场景和短标记。无对话回调、人物引用或战斗对象进入声音状态。
const Grid = preload("res://world/grid.gd")

var state: Dictionary = {}
var region: Dictionary = {}
var season := ""
var scene := ""
var part := ""
var lead_in := ""
var talking := false
var encounter := ""
var preparation := -1
var finale := ""
var anchors := {}


func explore(current: Dictionary, location: Dictionary) -> void:
	state = current
	region = location
	season = state.currentSeason
	anchors.clear()
	for npc in region.get("npcs", []):
		anchors[npc.id] = Grid.at(npc.x, npc.y)


func dialogue(step: Dictionary) -> void:
	talking = not step.is_empty()
	scene = step.get("scene_id", "")
	part = step.get("scene_part", "")
	# 正文用 scene_id / scene_part，导演独立拍点允许只带「场次.段名.拍号」。
	var stage: String = step.get("stage_key", "")
	if not stage.is_empty():
		if scene.is_empty():
			scene = stage.get_slice(".", 0)
		if part.is_empty():
			part = stage.get_slice(".", 1).to_upper()
	lead_in = step.get("encounter_id", "")


func battle(id: String, count: int) -> void:
	encounter = id
	preparation = count
	dialogue({})


func ending(id: String) -> void:
	finale = id
	battle("", -1)


func reset() -> void:
	ending("")
	state = {}
	region = {}
	season = ""
	anchors.clear()


func has_flag(id: String) -> bool:
	return state.get("worldFlags", {}).get(id, false)


func distance_to(id: String) -> float:
	if not anchors.has(id) or not state.has("playerPos"):
		return INF
	var position: Dictionary = state.playerPos
	return Vector2(position.x, position.y).distance_to(anchors[id]) / float(Grid.TILE)
