extends "res://app/ports/presentation.gd"
const Grid = preload("res://world/grid.gd")


func save_game(silent: bool = true) -> bool:
	return _session.save_game(silent)


func refresh() -> void:
	_session.refresh()


func quest_text() -> String:
	return _session.story.quest()


func travel(map_id: String) -> void:
	_session.travel(map_id)


func dine(id: String, callback: Callable) -> void:
	_session.dining.open(id, callback)


func horse_frame(index: int, facing := Grid.Facing.EAST) -> Texture2D:
	return _art.motion.animal("horse", index, facing)


## 菜单取纯场景原画。证物长卷裁用上方屋檐与景深，免使宽幅纸面只剩空地。
func painting(key: String, panorama := false) -> Texture2D:
	if key.is_empty() or not ResourceLoader.exists("res://art/%s.png" % key):
		return _art.backdrop("oil_lamp")
	var art: Texture2D = _art.sheets.image(key)
	if not panorama:
		return art
	var strip := AtlasTexture.new()
	strip.atlas = art
	strip.region = Rect2(Vector2.ZERO, art.get_size() * Vector2(1.0, 0.54))
	strip.filter_clip = true
	return strip


func can_open_evidence(id: String) -> bool:
	return _session.story.has_method("can_open_evidence") and _session.story.can_open_evidence(id)


func open_evidence(id: String) -> void:
	if can_open_evidence(id):
		_session.story.open_evidence(id)
