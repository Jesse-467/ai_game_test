extends RefCounted
## 移动哨兵没有固定的触发区。撤阵只保留玩家原来站着的格，转身和灯火经过都不解除。
## 归档字段按地区区分，跨图在首次刷新时清理，避免重新回到相同坐标时误获豁免。
const Grid = preload("res://world/grid.gd")
const PREFIX := "patrol_wait_"
var _map_id := ""
var _key := ""
var _tile := -1


func sync(state: Dictionary) -> void:
	if _map_id == state.currentMapId:
		return
	_release(state)
	_map_id = state.currentMapId
	_key = PREFIX + _map_id
	_tile = int(state.get("storyData", {}).get(_key, -1))


func hold(state: Dictionary) -> void:
	sync(state)
	var foot := Vector2(state.playerPos.x, state.playerPos.y)
	_tile = Grid.index(Grid.cell(foot))
	var data: Dictionary = state.get("storyData", {})
	data[_key] = _tile
	state.storyData = data


func held() -> bool:
	return _tile >= 0


func advance(state: Dictionary, cell: Vector2i) -> void:
	sync(state)
	if held() and Grid.index(cell) != _tile:
		_release(state)


func _release(state: Dictionary) -> void:
	if held():
		state.get("storyData", {}).erase(_key)
		_tile = -1
