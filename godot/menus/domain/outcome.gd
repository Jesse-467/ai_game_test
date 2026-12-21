extends RefCounted
## 领域操作的结果。只有状态变化时，菜单控制器才会刷新 HUD、存档和重绘。

var changed: bool
var notice: String
var sound: String


func _init(did_change: bool = false, message: String = "", cue: String = "") -> void:
	changed = did_change
	notice = message
	sound = cue
