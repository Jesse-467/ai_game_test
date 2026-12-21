@tool
extends RefCounted
## 动画表只选帧，不推进游戏状态。步相以实际行程为准，停步和招呼不会引起滑步。
const Walk = preload("res://art/walking_cast.gd")
const Atlases = preload("res://art/atlases.gd")
const Grid = preload("res://world/grid.gd")
const ACTOR_HEIGHT := 71.0
const HERO_METRES := 1.72
const SUFFIX := ["a", "b", "c", "d", "e", "f"]
const SIDESTEPS := [0, 1, 0, 3]
const ANIMALS := ["chicken", "duck", "goose", "goat", "ox", "horse", "white_horse", "donkey"]
## 原始 PNG 中脚、蹄或爪的接触行。按实际裁切位置归一化，各行间的空白可以不同。
const SOLES := {
	"flock": [269,266,267,269,578,572,572,572,897,894,889,891,1204,1201,1204,1199],
	"flock_south": [288,285,284,285,584,580,585,582,912,911,915,910,1223,1223,1224,1223],
	"flock_north": [287,285,287,286,595,596,594,598,903,904,901,903,1221,1221,1221,1221],
	"herd": [269,272,275,272,595,593,595,595,907,907,910,907,1221,1221,1221,1225],
	"herd_south": [273,273,275,273,594,594,595,594,908,908,910,908,1221,1221,1222,1221],
	"herd_north": [277,278,277,277,599,598,601,598,909,908,909,908,1215,1215,1216,1215]
}
const FIGURES := ["party", "company", "players"]
## 披风、发带会使轮廓中心偏离支撑脚。用躯干的横向轴和鞋底锚定脚点。
const PIVOTS := [
	Vector2(0.66, 0.97), Vector2(0.71, 0.96), Vector2(0.65, 0.96), Vector2(0.50, 0.93)
]

var _sheets: Atlases


func _init(source: Atlases) -> void:
	_sheets = source


func hero(facing: int, frame: int) -> Texture2D:
	return _sheets.tile("journey", facing * 8 + frame)


func villager(slot: int, facing: int, stride: float, walking: bool, gesture: bool) -> Texture2D:
	var group: String = SUFFIX[floori(slot / 4.0)]
	var row := (slot % 4) * 4
	var step := floori(stride * 4.0) % 4
	if facing == Grid.Facing.NORTH or facing == Grid.Facing.SOUTH:
		var offset := row + (2 if facing == Grid.Facing.NORTH else 0)
		if walking and step % 2 == 1:
			return _sheets.tile("north_" + group, offset + int(step == 3))
		return _sheets.tile("still_" + group, offset + int(gesture and not walking))
	var column: int = SIDESTEPS[step] if walking else (2 if gesture else 0)
	return _sheets.tile("village_" + group, row + column)


func figure(slot: int, gesture: bool = false) -> Texture2D:
	var key: String = FIGURES[floori(slot / 16.0)]
	return _sheets.tile(key + "_idle" if gesture else key, slot % 16)


func walking_figure(identity: String, facing: int, cycle: float) -> AtlasTexture:
	return Walk.frame(_sheets, identity, facing, cycle)


func animal(species: String, frame: int, facing := Grid.Facing.EAST) -> Texture2D:
	var row := ANIMALS.find(species)
	return _sheets.tile(_sheet(row, facing), (row % 4) * 4 + frame)


static func _sheet(row: int, facing: int) -> String:
	var group := "flock" if row < 4 else "herd"
	match facing:
		Grid.Facing.NORTH: return group + "_north"
		Grid.Facing.SOUTH: return group + "_south"
		_: return group


static func animal_contact(species: String, frame := 0, facing := Grid.Facing.EAST) -> float:
	var row := ANIMALS.find(species)
	var atlas := _sheet(row, facing)
	var slot := (row % 4) * 4 + frame
	var rows: Array = Atlases.ROWS.get(atlas, [0, 314, 627, 941, 1254])
	var top: int = rows[row % 4]
	var bottom: int = rows[row % 4 + 1]
	return float(SOLES[atlas][slot] - top) / float(bottom - top)


static func gestures(time: float, offset: float) -> bool:
	return fposmod(time + offset, 4.4 + fposmod(offset, 2.9)) < 0.82
