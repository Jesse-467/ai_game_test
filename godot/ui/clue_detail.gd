extends RefCounted
## 证物特写由既有对白拍号驱动。剧情与消耗结果留在故事层，关闭时终止所有表现。
const Relics = preload("res://art/story_relics.gd")
const Paper = preload("res://ui/scenes/ClueDetail.tscn")
const CHESS := ["T2_CHESS", "T2_CHESS_MOVE", "T2_CHESS_SHORT"]

var _art
var _view: MarginContainer
var _picture: TextureRect
var _goban: Control
var _fade: Tween
var _key := ""


func mount(parent: Control, library) -> void:
	_art = library
	_view = Paper.instantiate()
	parent.add_child(_view)
	_picture = _view.get_node("%Picture")
	_goban = _view.get_node("%Goban")
	_view.hide()


func stage(step: Dictionary) -> void:
	var part: String = step.get("scene_part", "")
	var beat := int(step.get("beat", 0))
	var chess := part in CHESS
	var key: String = part if chess else Relics.closeup(part, beat)
	if key.is_empty():
		close()
		return
	if _key == key and _view.visible:
		return
	close()
	_key = key
	_goban.visible = chess
	_picture.visible = not chess
	if chess:
		_goban.pose(part == "T2_CHESS_MOVE")
	else:
		_picture.texture = _art.relic(key)
	_view.show()
	_view.modulate.a = 0.0
	_fade = _view.create_tween()
	_fade.tween_property(_view, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD)


func close() -> void:
	if is_instance_valid(_fade):
		_fade.kill()
	_key = ""
	_view.hide()
	_picture.texture = null
	_goban.set_process(false)
