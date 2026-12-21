extends RefCounted
## 主卷与同名传承独立落盘。回看不触发写入，手工补记只重试缺失的一份。
const Saves = preload("res://persistence/saves.gd")

var chronicle_saved := false
var heirloom_saved := false
var complete: bool:
	get: return chronicle_saved and heirloom_saved


func review(state: Dictionary, saves: Saves) -> void:
	# 载入的终卷可能来自完好的备份，保留主卷供玩家自行处理。
	chronicle_saved = true
	heirloom_saved = saves.has_legacy(state)


func preserve(state: Dictionary, saves: Saves) -> void:
	if not chronicle_saved:
		chronicle_saved = saves.save_game(state)
		if not chronicle_saved:
			push_warning(saves.error_detail)
	if not heirloom_saved:
		heirloom_saved = saves.save_legacy(state)
		if not heirloom_saved:
			push_warning(saves.error_detail)
